#!/usr/bin/env python3
"""Antigravity side of the Agents panel, like claude-panel/bridge.py: agy's hooks report the panel's session as it
happens; agy's own databases in ~/.gemini/antigravity-cli are only read (a resumed conversation's history, titles).

  bridge.py hook
      An agy hook (hook.sh runs it only for the session the panel started, ANSERIN_AGY_RUN set by launch.sh): reads
      the hook's JSON on stdin, appends one compact line to $ANSERIN_AGY_RUN/events.jsonl, answers {} (allow nothing,
      change nothing: agy goes on as if there were no hook).
  bridge.py watch <run_dir> [conversation_id]
      Runs while the panel's agy session lives: follows <run_dir>/events.jsonl and prints one JSON line whenever the
      session's state changes: {"id", "title", "running", "edits": [{path, created, adds, dels, lines}],
      "steps": [{text, status}]}. A conversation seen for the first time (a resumed one) is read from its database once.
  bridge.py install-hooks <hook.sh>
      Adds the panel's named hook ("anserin-agents-panel") to agy's user hooks (~/.gemini/config/hooks.json), keeping
      every other hook; the first time it changes an existing file, a copy is kept as hooks.json.before-anserin.
  bridge.py conversations <cwd>
      The newest conversations of that folder: [{id, title, mtime, steps}] (for Resume).
"""
import ast
import json
import os
import sqlite3
import sys
import time
from datetime import datetime

ROOT = os.path.expanduser("~/.gemini/antigravity-cli")
HOOKS = os.path.expanduser("~/.gemini/config/hooks.json")
HOOK_NAME = "anserin-agents-panel"
HOOK_EVENTS = ("SessionStart", "PreInvocation", "PostToolUse", "Stop")
SUMMARIES = os.path.join(ROOT, "conversation_summaries.db")
TOOLS = {"edit_file", "write_file", "update_steps"}
MAX_LINES = 400


def db(path):
    c = sqlite3.connect("file:%s?mode=ro" % path, uri=True, timeout=2)
    c.execute("pragma query_only = 1")
    return c


def mtime_ms(text):
    # "2026-12-02 18:17:18.759284373+00:00" (nanoseconds; Python takes microseconds)
    try:
        date, rest = text.split(".", 1) if "." in text else (text[:19], text[19:])
        frac, tz = rest[:6], rest.lstrip("0123456789")
        return int(datetime.fromisoformat("%s.%s%s" % (date, frac.ljust(6, "0"), tz or "+00:00")).timestamp() * 1000)
    except (ValueError, IndexError):
        return 0


def in_folder(uris, cwd):
    try:
        return any(u == "file://" + cwd or u.rstrip("/") == "file://" + cwd.rstrip("/") for u in json.loads(uris))
    except (ValueError, TypeError):
        return False


# ---------- protobuf: just enough to find tool calls ----------
def varint(b, i):
    r = s = 0
    while True:
        x = b[i]
        i += 1
        r |= (x & 0x7F) << s
        s += 7
        if x < 0x80:
            return r, i


def fields(b):
    i, n, out = 0, len(b), []
    try:
        while i < n:
            key, i = varint(b, i)
            f, t = key >> 3, key & 7
            if f == 0:
                return None
            if t == 0:
                _, i = varint(b, i)
            elif t == 1:
                i += 8
            elif t == 5:
                i += 4
            elif t == 2:
                ln, i = varint(b, i)
                if i + ln > n:
                    return None
                out.append(b[i:i + ln])
                i += ln
            else:
                return None
        return out
    except IndexError:
        return None


def calls(b, depth=0, found=None):
    """[(tool name, args)] in one step's metadata: a message holding a known tool name and a JSON object string."""
    found = [] if found is None else found
    fs = fields(b)
    if fs is None or depth > 12:
        return found
    name = args = None
    for v in fs:
        if v in (b"edit_file", b"write_file", b"update_steps"):
            name = v.decode()
        elif v[:2] == b'{"':
            try:
                args = json.loads(v.decode("utf-8"))
            except ValueError:
                pass
    if name and isinstance(args, dict):
        found.append((name, args))
    else:
        for v in fs:
            if len(v) > 2:
                calls(v, depth + 1, found)
    return found


def diff_lines(old, new):
    out = [{"num": "", "kind": "del", "code": l} for l in old.split("\n")] if old else []
    out += [{"num": str(i + 1), "kind": "add", "code": l} for i, l in enumerate(new.split("\n"))] if new else []
    return out[:MAX_LINES]


def parse_steps(v):
    if isinstance(v, str):
        try:
            v = json.loads(v)
        except ValueError:
            try:
                v = ast.literal_eval(v)
            except (ValueError, SyntaxError):
                return None
    if not isinstance(v, list):
        return None
    status = {"done": "completed", "completed": "completed", "in_progress": "in_progress", "doing": "in_progress"}
    return [{"text": str(s.get("title") or s.get("text") or ""), "status": status.get(str(s.get("status")), "pending")}
            for s in v if isinstance(s, dict)]


class Conversation:
    """Reads one conversation's steps as they come (only the new ones each time)."""

    def __init__(self, cid):
        self.cid, self.last, self.edits, self.order, self.steps = cid, -1, {}, [], []

    def apply(self, name, a):
        """One tool call (from the database, or from a hook: its args, or the hook's precounted edit)."""
        if name == "update_steps":
            s = parse_steps(a.get("steps"))
            if s is not None:
                self.steps = s
            return
        p = a.get("Path") or a.get("TargetFile") or ""
        if not p:
            return
        if name == "write_file":
            old, new, created = "", a.get("Content") or "", str(a.get("Append")) != "True"
        else:
            old, new, created = a.get("Target") or "", a.get("Replacement") or "", False
        e = self.edits.get(p)
        if e is None:
            e = self.edits[p] = {"path": p, "created": created, "adds": 0, "dels": 0, "lines": []}
        else:
            self.order.remove(p)
        self.order.insert(0, p)
        e["adds"] += len(new.split("\n")) if new else 0
        e["dels"] += len(old.split("\n")) if old else 0
        if e["lines"]:
            e["lines"].append({"num": "", "kind": "ctx", "code": "···"})
        e["lines"] = (e["lines"] + diff_lines(old, new))[-MAX_LINES:]

    def read(self):
        path = os.path.join(ROOT, "conversations", self.cid + ".db")
        if not os.path.exists(path):
            return False
        try:
            c = db(path)
            rows = c.execute("select idx, metadata from steps where idx > ? and metadata is not null order by idx",
                             (self.last,)).fetchall()
            c.close()
        except sqlite3.Error:
            return False
        changed = False
        for idx, meta in rows:
            self.last = max(self.last, idx)
            for name, a in calls(bytes(meta)):
                changed = True
                self.apply(name, a)
        return changed


def title_of(cid):
    try:
        c = db(SUMMARIES)
        r = c.execute("select title from conversation_summaries where conversation_id = ?", (cid,)).fetchone()
        c.close()
        return (r[0] or "") if r else ""
    except sqlite3.Error:
        return ""


def clip(text, n):
    """The first n lines of a long text, plus its full line count (an edit's lines are counted in the hook)."""
    lines = text.split("\n") if text else []
    return "\n".join(lines[:n]), len(lines)


def cmd_hook():
    raw = sys.stdin.read()
    print("{}", flush=True)
    run = os.environ.get("ANSERIN_AGY_RUN") or ""
    try:
        d = json.loads(raw)
    except ValueError:
        return
    if not run or not os.path.isdir(run):
        return
    e = d.get("hookEventName") or ""
    ev = {"e": e, "cid": d.get("conversationId") or "", "ts": int(time.time() * 1000)}
    if e == "Stop":
        ev["idle"] = d.get("fullyIdle") is not False
    elif e == "PostToolUse":
        call = d.get("toolCall") or {}
        name, a = call.get("name") or "", call.get("args") or {}
        if name not in TOOLS or not isinstance(a, dict) or d.get("error"):
            return
        ev.update(step=d.get("stepIdx") if isinstance(d.get("stepIdx"), int) else -1, tool=name)
        if name == "update_steps":
            ev["args"] = {"steps": a.get("steps")}
        else:
            keep = {k: a.get(k) for k in ("Path", "TargetFile", "Append") if k in a}
            for k in ("Content", "Target", "Replacement"):
                if k in a:
                    keep[k], keep[k + "Lines"] = clip(str(a.get(k) or ""), MAX_LINES)
            ev["args"] = keep
    elif e not in HOOK_EVENTS:
        return
    line = (json.dumps(ev, separators=(",", ":")) + "\n").encode()
    # one write() on an O_APPEND file: lines from hooks at the same time never interleave
    fd = os.open(os.path.join(run, "events.jsonl"), os.O_WRONLY | os.O_APPEND | os.O_CREAT, 0o600)
    try:
        os.write(fd, line)
    finally:
        os.close(fd)


def cmd_watch(run, cid=""):
    path = os.path.join(run, "events.jsonl")
    conv, running, title, pos, last = None, False, "", 0, None
    start = int(time.time() * 1000) - 2000   # lines of an earlier session (before launch.sh empties the file) are skipped

    def follow(new_cid):
        nonlocal conv, title
        conv = Conversation(new_cid)
        conv.read()                        # a resumed conversation's history (a new one has none yet)
        title = title_of(new_cid)

    if cid:
        follow(cid)
    while True:
        try:
            size = os.path.getsize(path)
        except OSError:
            size = 0
        if size < pos:                     # launch.sh started a new session: the file was emptied
            pos = 0
        if size > pos:
            with open(path, "rb") as f:
                f.seek(pos)
                chunk = f.read(size - pos)
            end = chunk.rfind(b"\n") + 1      # only whole lines; the rest comes next time
            pos += end
            for raw in chunk[:end].splitlines():
                try:
                    ev = json.loads(raw)
                except ValueError:
                    continue
                if ev.get("ts", 0) < start:
                    continue
                c = ev.get("cid") or ""
                if c and (conv is None or conv.cid != c):
                    follow(c)              # the session's first conversation, a /clear or a resume
                e = ev.get("e")
                if e in ("PreInvocation", "PostToolUse"):
                    running = True
                elif e == "Stop":
                    running = not ev.get("idle", True)
                    if conv:
                        title = title_of(conv.cid) or title
                if e == "PostToolUse" and conv and ev.get("step", -1) > conv.last:
                    conv.last = ev["step"]
                    a = ev.get("args") or {}
                    conv.apply(ev.get("tool") or "", a)
                    if ev.get("tool") != "update_steps":   # the hook sent the first lines: count all of them
                        e2 = conv.edits.get(a.get("Path") or a.get("TargetFile") or "")
                        if e2:
                            for k, sign in (("Content", "adds"), ("Replacement", "adds"), ("Target", "dels")):
                                if k + "Lines" in a and a.get(k):
                                    e2[sign] += a[k + "Lines"] - len(a[k].split("\n"))
        state = {
            "id": conv.cid if conv else "", "title": title, "running": running,
            "edits": [conv.edits[p] for p in conv.order] if conv else [], "steps": conv.steps if conv else [],
        }
        text = json.dumps(state, separators=(",", ":"))
        if text != last:
            print(text, flush=True)
            last = text
        time.sleep(0.1)


def cmd_install_hooks(script):
    """Our named hook in agy's user hooks.json, every other hook kept. 0 = in place, 1 = could not (left as it was)."""
    script = os.path.abspath(script)
    want = {e: ([{"matcher": "update_steps|edit_file|write_file", "hooks": [{"command": script + " " + e, "timeout": 5}]}]
                if e == "PostToolUse" else [{"command": script + " " + e, "timeout": 5}]) for e in HOOK_EVENTS}
    if not os.path.isdir(os.path.expanduser("~/.gemini")):
        return 1                           # agy was never run here: nothing to add to yet
    cur = {}
    if os.path.exists(HOOKS):
        try:
            with open(HOOKS) as f:
                cur = json.load(f)
        except (OSError, ValueError):
            return 1                       # not ours to repair
        if not isinstance(cur, dict):
            return 1
        if cur.get(HOOK_NAME) == want:
            return 0
        keep = HOOKS + ".before-anserin"
        if not os.path.exists(keep) and HOOK_NAME not in cur:
            with open(HOOKS, "rb") as src, open(keep, "wb") as dst:
                dst.write(src.read())
    cur[HOOK_NAME] = want
    os.makedirs(os.path.dirname(HOOKS), exist_ok=True)
    tmp = HOOKS + ".anserin-tmp"
    with open(tmp, "w") as f:
        json.dump(cur, f, indent=2)
        f.write("\n")
    os.replace(tmp, HOOKS)
    return 0


def cmd_conversations(cwd):
    cwd = os.path.abspath(os.path.expanduser(cwd))
    out = []
    try:
        c = db(SUMMARIES)
        rows = c.execute("select conversation_id, title, last_modified_time, workspace_uris, step_count "
                         "from conversation_summaries where nesting_depth = 0 or nesting_depth is null "
                         "order by last_modified_time desc limit 300").fetchall()
        c.close()
    except sqlite3.Error:
        rows = []
    for cid, title, mt, uris, steps in rows:
        if in_folder(uris, cwd):
            out.append({"id": cid, "title": title or "Untitled", "mtime": mtime_ms(mt), "steps": steps})
            if len(out) >= 30:
                break
    json.dump(out, sys.stdout)


def main():
    a = sys.argv[1:]
    try:
        if a and a[0] == "hook":
            cmd_hook()
        elif a and a[0] == "watch" and len(a) >= 2:
            cmd_watch(a[1], a[2] if len(a) > 2 else "")
        elif a and a[0] == "install-hooks" and len(a) >= 2:
            return cmd_install_hooks(a[1])
        elif a and a[0] == "conversations" and len(a) >= 2:
            cmd_conversations(a[1])
        else:
            print(__doc__, file=sys.stderr)
            return 2
    except (KeyboardInterrupt, BrokenPipeError):
        pass
    return 0


if __name__ == "__main__":
    sys.exit(main())
