import QtQuick
import Quickshell
import Quickshell.Io

// One Claude Code session of the panel (a tab, AgentTabs). Everything comes from the session itself, never its screen:
//   events.jsonl  its hooks (bridge.py hook): running/idle, attention, edited files, checklist
//   status.json   its statusLine input (bridge.py status): model, effort, version, context window, plan limits
Item {
    id: session
    visible: false

    required property var store              // ClaudeStore
    required property int key
    required property int number             // "Terminal 2"
    property string cwd: ""
    property string pendingCwd: ""           // a folder chosen while it was working: the next session starts there
    property var launchArgs: []              // extra claude arguments for the next start (Resume); cleared once it started
    property bool started: false             // its terminal runs (StudioTerminals)
    property bool closing: false

    // the first session uses the panel's own run folder, the others a folder in it
    readonly property string runDir: store.runDir + (key === 1 ? "" : "/tab-" + key)
    readonly property var command: ["ANSERIN_CLAUDE_RUN=" + runDir, "bash", store.launchScript].concat(launchArgs)

    property var status: ({})
    property bool agentRunning: false
    property bool needsAttention: false      // e.g. Claude waits for a permission answer
    property string attentionText: ""
    property string sessionId: ""
    property bool sessionLive: false         // SessionStart seen and no SessionEnd after it
    property var editedFiles: []
    property var checklist: []               // [{ id, text, status: pending | in_progress | completed }]

    onSessionIdChanged: if (sessionId !== "") launchArgs = []
    onAgentRunningChanged: if (!agentRunning) store.refreshLists()

    // Rebuilds everything from the session's events (a session's file stays small: only these events are kept)
    function applyEvents(text) {
        const files = {}, order = [];
        let running = false, attention = false, attnText = "", sid = "", live = false;
        let tasks = [];
        const lines = text.split("\n");
        for (const line of lines) {
            if (!line) continue;
            let ev;
            try { ev = JSON.parse(line); } catch (e) { continue; }
            switch (ev.e) {
            case "SessionStart": sid = ev.sid; live = true; break;
            case "UserPromptSubmit": running = true; attention = false; break;
            case "Stop": case "StopFailure": running = false; attention = false; break;
            case "SessionEnd": running = false; attention = false; live = false; break;
            case "Notification":
                if (ev.kind !== "idle_prompt") { attention = true; attnText = ev.msg || ""; }
                break;
            case "edit": {
                attention = false;
                let f = files[ev.path];
                if (!f) {
                    f = files[ev.path] = { id: ev.path, name: store.baseName(ev.path), path: store.shortPath(ev.path),
                                           badge: ev.created ? "A" : "M", adds: 0, dels: 0, edits: 0, lines: [] };
                    order.push(ev.path);
                }
                f.adds += ev.adds || 0; f.dels += ev.dels || 0; f.edits += 1;
                if (f.lines.length) f.lines.push({ num: "", kind: "ctx", code: "···" });
                f.lines = f.lines.concat(ev.lines || []);
                if (f.lines.length > 1200) f.lines = f.lines.slice(f.lines.length - 1200);
                f.summary = "+" + f.adds + " / -" + f.dels + ", " + f.edits + (f.edits === 1 ? " edit" : " edits");
                // newest first
                order.splice(order.indexOf(ev.path), 1); order.unshift(ev.path);
                break;
            }
            case "todos":
                tasks = (ev.todos || []).map((t, i) => ({ id: "todo-" + i, text: t.text, status: t.status }));
                break;
            case "TaskCreated":
                if (!tasks.some(t => t.id === ev.id)) tasks.push({ id: ev.id, text: ev.text, status: "pending" });
                break;
            case "taskUpdate":
                tasks = tasks.map(t => t.id === ev.id ? { id: t.id, text: ev.text || t.text, status: ev.status || t.status } : t);
                break;
            case "TaskCompleted":
                tasks = tasks.map(t => t.id === ev.id ? { id: t.id, text: t.text, status: "completed" } : t);
                break;
            }
        }
        editedFiles = order.map(p => files[p]);
        checklist = tasks;
        agentRunning = running && live;
        needsAttention = attention && live;
        attentionText = attnText;
        sessionId = sid;
        sessionLive = live;
    }

    FileView {
        id: eventsFile
        path: session.store.active ? session.runDir + "/events.jsonl" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: session.applyEvents(text())
        onLoadFailed: session.applyEvents("")
    }
    property string statusText: ""
    function applyStatus(text) {
        if (text === statusText) return;
        statusText = text;
        try { status = JSON.parse(text); } catch (e) { return; }
        if (started && status.rate_limits) store.rateLimits = status.rate_limits;   // not a file an earlier panel left
    }
    FileView {
        id: statusFile
        path: session.store.active ? session.runDir + "/status.json" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: session.applyStatus(text())
        onLoadFailed: { session.statusText = ""; session.status = ({}); }
    }
    // status.json is replaced whole on each update (a file watch can lose a replaced file) and the run folder may not
    // exist before the session starts: read again every 2 s while the panel exists (a ~2 KB file)
    Timer {
        interval: 2000; repeat: true
        running: session.store.active && !session.closing
        onTriggered: { statusFile.reload(); if (!eventsFile.loaded) eventsFile.reload(); }
    }

    // launch.sh execs claude and writes its PID: stop it by that PID, checked first
    function stop() {
        Quickshell.execDetached(["bash", "-c",
            'f="$1/claude.pid"; [ -f "$f" ] || exit 0; p=$(cat "$f"); case "$p" in ""|*[!0-9]*) exit 0;; esac; '
            + 'tr "\\0" " " < "/proc/$p/cmdline" 2>/dev/null | grep -qE "(^| )claude --settings $1/settings.json" && kill -TERM "$p"; '
            + 'rm -f "$f"', "_", runDir]);
    }
    Timer { interval: 5000; running: session.closing; onTriggered: session.store.tabs.remove(session.key) }
}
