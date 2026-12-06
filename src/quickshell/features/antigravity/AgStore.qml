import QtQuick
import Quickshell
import Quickshell.Io

// The Agents panel's live data for Antigravity (the agy CLI), in the same shape as ClaudeStore, so the shared Studio
// panes (features/claude/Studio*.qml) draw it unchanged. Like Claude's, the session reports itself through hooks:
//   antigravity-panel/hook.sh            agy's hook (bridge.py install-hooks adds it to ~/.gemini/config/hooks.json;
//                                        only the session launch.sh started reports) → $XDG_RUNTIME_DIR/anserin/antigravity/events.jsonl
//   antigravity-panel/bridge.py watch    follows events.jsonl: running/idle, title, edited files, step list
//   antigravity-panel/bridge.py conversations   the folder's conversations (Sessions pane, Resume)
//   agy models / agy usage --json        the model list and plan limits (network: only while the panel is open);
//                                        "Please sign in" from agy usage = signed out (the sign-in lives in the keyring)
//   agy's settings.json "model"           the current model and effort (agy saves it when /model or /effort is typed)
// Like Claude's, the panel's buttons type agy's own commands into its terminal (Model → /model <id>, Effort → /effort).
// Pins, pane toggles and Auto cd are kept in ~/.local/state/anserin/antigravity-panel.json.
Item {
    id: store
    visible: false

    readonly property string defaultCwd: Quickshell.env("ANSERIN_AGY_CWD") || Quickshell.env("HOME") || "/"
    property string cwd: defaultCwd
    property bool autoCd: false
    property string savedCwd: ""
    property var launchArgs: []               // extra agy arguments for the next start (Resume)
    property bool active: true
    readonly property string home: Quickshell.env("HOME") || ""
    readonly property string runDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/anserin/antigravity"
    readonly property string srcDir: {
        const env = Quickshell.env("ANSERIN_DIR");
        if (env) return env;
        const d = Quickshell.shellDir ? Quickshell.shellDir.toString().replace(/^file:\/\//, "") : "";
        return d.replace(/\/quickshell(\/features\/antigravity|\/features\/claude)?\/?$/, "");
    }
    readonly property string scriptDir: srcDir + "/scripts/antigravity-panel"
    readonly property string launchScript: scriptDir + "/launch.sh"
    readonly property string agBridge: scriptDir + "/bridge.py"
    readonly property string bridgeScript: srcDir + "/scripts/claude-panel/bridge.py"   // folders (dirs / isdir / files)
    readonly property string statePath: home + "/.local/state/anserin/antigravity-panel.json"
    readonly property string agyDir: home + "/.gemini/antigravity-cli"

    // ---------- pane toggles + pins ----------
    property bool showEditedFiles: true
    property bool showWorkspaceFiles: true
    property bool showCommandSearch: true
    property bool showCommandDesc: true
    property bool showSessions: true
    property string commandFilter: ""
    property var pinnedCommands: ["/model", "/diff", "/tasks", "/usage"]
    property bool prefsLoaded: false

    onShowEditedFilesChanged: savePrefs()
    onShowWorkspaceFilesChanged: savePrefs()
    onShowCommandSearchChanged: savePrefs()
    onShowCommandDescChanged: savePrefs()
    onShowSessionsChanged: savePrefs()
    onPinnedCommandsChanged: savePrefs()
    onAutoCdChanged: savePrefs()
    onSavedCwdChanged: savePrefs()

    function savePrefs() {
        if (!prefsLoaded) return;
        prefsFile.setText(JSON.stringify({
            pinnedCommands: pinnedCommands, showEditedFiles: showEditedFiles, showWorkspaceFiles: showWorkspaceFiles,
            showCommandSearch: showCommandSearch, showCommandDesc: showCommandDesc, showSessions: showSessions,
            autoCd: autoCd, savedCwd: savedCwd, signedIn: authChecked ? loggedIn : undefined
        }, null, 2) + "\n");
    }
    FileView {
        id: prefsFile
        path: store.statePath
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                if (Array.isArray(d.pinnedCommands)) store.pinnedCommands = d.pinnedCommands.filter(c => typeof c === "string");
                for (const k of ["showEditedFiles", "showWorkspaceFiles", "showCommandSearch", "showCommandDesc", "showSessions"])
                    if (typeof d[k] === "boolean") store[k] = d[k];
                if (typeof d.autoCd === "boolean") store.autoCd = d.autoCd;
                if (typeof d.savedCwd === "string") store.savedCwd = d.savedCwd;
                if (store.autoCd && store.savedCwd !== "") store.cwd = store.savedCwd;
                // the last sign-in answer: agy usage takes seconds, so the panel opens with it and checks behind
                if (typeof d.signedIn === "boolean") { store.loggedIn = d.signedIn; store.authChecked = true; }
            } catch (e) {}
            store.prefsLoaded = true;
        }
        onLoadFailed: store.prefsLoaded = true
    }
    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", home + "/.local/state/anserin"])

    // ---------- the session (hooks → events.jsonl → bridge.py watch) ----------
    property bool agentRunning: false
    property bool needsAttention: false       // agy has no hook for its permission prompts: never set
    property string attentionText: ""
    property string sessionId: ""             // the conversation id once agy has made it
    property string sessionTitle: ""
    property var editedFiles: []
    property var checklist: []
    property string watchId: ""               // a resumed conversation: shown (its history) before agy's first event
    readonly property bool sessionLive: watchProc.running

    // the terminal started agy: follow its events (a resumed conversation by its id); launchArgs are used up
    function sessionStarted() {
        watchId = launchArgs.length > 1 && launchArgs[0] === "--conversation" ? launchArgs[1] : "";
        launchArgs = [];
        sessionId = ""; sessionTitle = ""; editedFiles = []; checklist = []; agentRunning = false;
        watchProc.running = false;
        Qt.callLater(() => { if (store.active) watchProc.running = true; });
    }
    function sessionStopped() {
        watchProc.running = false;
        agentRunning = false;
    }
    function applyWatch(line) {
        let d;
        try { d = JSON.parse(line); } catch (e) { return; }
        sessionId = d.id || "";
        sessionTitle = d.title || "";
        agentRunning = d.running === true;
        editedFiles = (d.edits || []).map(e => ({
            id: e.path, name: baseName(e.path), path: shortPath(e.path), badge: e.created ? "A" : "M",
            adds: e.adds, dels: e.dels, lines: e.lines || [],
            summary: "+" + e.adds + " / -" + e.dels
        }));
        checklist = (d.steps || []).map((s, i) => ({ id: "step-" + i, text: s.text, status: s.status }));
    }
    Process {
        id: watchProc
        command: ["python3", "-I", store.agBridge, "watch", store.runDir].concat(store.watchId ? [store.watchId] : [])
        stdout: SplitParser { onRead: data => store.applyWatch(data) }
    }
    onActiveChanged: if (!active) watchProc.running = false
    onAgentRunningChanged: if (!agentRunning) { refreshLists(); usageProc.refresh(); }

    // ---------- model / effort (agy models: "<id>\t<Name> (<Effort>)") ----------
    property var models: [
        { id: "gemini-4-neon-high", family: "Gemini 4 Neon", effort: "High" },
        { id: "gemini-4-carbon-high", family: "Gemini 4 Carbon", effort: "High" },
        { id: "gemini-4-hydrogen-high", family: "Gemini 4 Hydrogen", effort: "High" },
        { id: "claude-opus-5-5-high", family: "Claude Opus 5.5", effort: "High" },
        { id: "claude-sonnet-5-5-high", family: "Claude Sonnet 5.5", effort: "High" }
    ]
    Process {
        id: modelsProc
        command: ["agy", "models"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of text.split("\n")) {
                    const m = /^(\S+)\t(.+?) \(([^)]+)\)\s*$/.exec(line);
                    if (m && m[2].indexOf("Orchestrator") < 0) out.push({ id: m[1], family: m[2], effort: m[3] });
                }
                if (out.length) store.models = out;
            }
        }
    }
    readonly property var families: { const f = []; for (const m of models) if (f.indexOf(m.family) < 0) f.push(m.family); return f; }
    readonly property var effortOrder: ["Low", "Medium", "High", "XHigh"]
    readonly property var effortNotes: ({ Low: "Quick responses", Medium: "Balanced depth", High: "Thorough", XHigh: "Extra thorough" })
    // agy's current model (its settings.json "model", a display name like "Gemini 4 Neon (High)"): agy writes it
    // when /model or /effort is typed, so the card follows what agy itself uses
    property string agyDefault: ""
    FileView {
        id: agySettings
        path: store.agyDir + "/settings.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { store.agyDefault = String(JSON.parse(text()).model || ""); } catch (e) {} }
    }
    readonly property var currentModel: {
        const r = /^(.+?) \(([^)]+)\)$/.exec(agyDefault);
        if (r) for (const m of models) if (m.family === r[1] && m.effort === r[2]) return m;
        return models.length ? models[0] : null;
    }
    readonly property var modelOptions: families.map(f => ({ name: f, slug: f, note: f.indexOf("Gemini") === 0 ? "Gemini" : "Claude via Antigravity" }))
    readonly property var effortOptions: {
        const fam = currentModel ? currentModel.family : "";
        return effortOrder.filter(e => models.some(m => m.family === fam && m.effort === e))
            .map(e => ({ name: e, slug: e, note: effortNotes[e] || "" }));
    }
    readonly property int modelIndex: currentModel ? Math.max(0, families.indexOf(currentModel.family)) : 0
    readonly property int effortIndex: { const i = effortOptions.findIndex(o => currentModel && o.slug === currentModel.effort); return i < 0 ? 0 : i; }
    readonly property string modelName: currentModel ? currentModel.family : ""
    readonly property string effortLevel: currentModel ? currentModel.effort.toLowerCase() : ""
    function modelFor(family, effort) {
        let best = null;
        for (const m of models) if (m.family === family) {
            if (m.effort === effort) return m.id;
            if (!best || m.effort === "High") best = m.id;
        }
        return best;
    }
    // the commands the Model card types (agy's ids carry the effort: the family keeps the current one when it has it)
    function modelCommand(idx) {
        const id = modelFor(families[idx], currentModel ? currentModel.effort : "High");
        return id ? "/model " + id : "/model";
    }
    function effortCommand(idx) { return "/effort " + String(effortOptions[idx].slug).toLowerCase(); }
    readonly property string cliVersion: ""
    // Claude-only parts of the rail (its Context card and session/week limits): agy has its own usageRows
    readonly property var limitSession: null
    readonly property var limitWeek: null
    readonly property real contextUsedPct: 0
    readonly property string contextSummaryText: ""
    readonly property string contextFreeText: ""

    // ---------- plan limits (agy usage --json: groups of buckets with remaining_fraction and reset_time) ----------
    // counted down, as agy's own /usage does: what is left, and how long until it is full again
    property var limits: []                   // [{ name, left (0..1), resetAt (ms, 0 = none) }]
    property real now: Date.now()
    readonly property var usageRows: limits.map(l => ({
        name: l.name, pct: l.left, low: l.left <= 0.15, value: (l.left * 100).toFixed(2) + "% left", reset: resetLabel(l)
    }))
    readonly property bool usageKnown: limits.length > 0
    Timer {
        interval: 30000; repeat: true
        running: store.active && store.usageKnown
        onTriggered: {
            const before = store.now;
            store.now = Date.now();
            if (store.limits.some(l => l.resetAt > before && l.resetAt <= store.now)) usageProc.refresh();
        }
    }
    Process {
        id: usageProc
        function refresh() { if (store.active && !running) running = true; }
        command: ["agy", "usage", "--json"]
        onExited: code => { if (code !== 0) store.authChecked = true; }   // agy missing or failing: not a sign-in question
        stderr: StdioCollector { onStreamFinished: if (/please sign in|not logged in/i.test(text)) { store.loggedIn = false; store.authChecked = true; } }
        stdout: StdioCollector {
            onStreamFinished: {
                // signed out, agy answers "Error: Please sign in to view account usage…" (no JSON)
                if (/please sign in|not logged in/i.test(text)) { store.loggedIn = false; store.authChecked = true; return; }
                let data;
                try { data = JSON.parse(text).command; } catch (e) { store.authChecked = true; return; }
                const groups = (data && data.data && data.data.groups) || [];
                store.loggedIn = true;
                store.authChecked = true;
                const rows = [];
                for (const g of groups) for (const b of g.buckets || []) {
                    if (typeof b.remaining_fraction !== "number") continue;
                    const t = new Date(b.reset_time || 0).getTime();
                    rows.push({
                        name: String(g.name || "").replace(/ models$/i, "") + " · " + (b.window === "weekly" ? "Week" : "5 hours"),
                        left: Math.max(0, Math.min(1, b.remaining_fraction)), resetAt: t > 0 ? t : 0
                    });
                }
                store.now = Date.now();
                store.limits = rows;
            }
        }
    }
    Timer { interval: 300000; repeat: true; running: store.active; onTriggered: usageProc.refresh() }
    function resetLabel(l) {
        if (l.resetAt === 0 || l.left >= 1) return "Quota available";
        const m = Math.floor((l.resetAt - now) / 60000);
        if (m < 1) return "Refreshes in less than a minute";
        const d = Math.floor(m / 1440), h = Math.floor(m % 1440 / 60);
        return "Refreshes in " + (d ? d + "d " : "") + (d || h ? h + "h " : "") + m % 60 + "m";
    }

    // ---------- sign-in: agy keeps it in the system keyring; signed out, agy itself asks how to sign in ----------
    property bool loggedIn: true
    property bool authChecked: false          // known: from agy usage, or remembered from last time (prefs)
    onLoggedInChanged: savePrefs()
    onAuthCheckedChanged: savePrefs()
    property string loginUrl: ""
    readonly property bool loginRunning: false
    function checkAuth() { usageProc.refresh(); }
    Timer { interval: 3000; repeat: true; running: store.active && store.authChecked && !store.loggedIn; onTriggered: store.checkAuth() }
    function startLogin() {}
    function openUrl(url) { if (url) Quickshell.execDetached(["xdg-open", url]); }
    readonly property string userName: Quickshell.env("USER") || "there"

    // ---------- commands (agy's own slash commands) ----------
    // agy takes typed text letter by letter and draws its / menu and lists on the way, which flash by; a paste goes in
    // whole, so a button's command shows its result at once
    function typed(text) { return "\x1b[200~" + text + "\x1b[201~"; }
    readonly property var builtinCommands: [
        { cmd: "/clear", cat: "Session", desc: "Start a fresh conversation" },
        { cmd: "/diff", cat: "Session", desc: "Uncommitted changes in the workspace" },
        { cmd: "/artifact", cat: "Session", desc: "Open the conversation's artifacts" },
        { cmd: "/tasks", cat: "Workflow", desc: "Background tasks" },
        { cmd: "/agents", cat: "Workflow", desc: "Subagents" },
        { cmd: "/skills", cat: "Workflow", desc: "Skills" },
        { cmd: "/usage", cat: "Usage", desc: "Plan limits" },
        { cmd: "/credits", cat: "Usage", desc: "Credits" },
        { cmd: "/model", cat: "Config", desc: "Switch the model" },
        { cmd: "/effort", cat: "Config", desc: "Set the effort level" },
        { cmd: "/permissions", cat: "Config", desc: "Tool permissions" },
        { cmd: "/workspace", cat: "Config", desc: "Workspace folders" },
        { cmd: "/theme", cat: "Config", desc: "Terminal theme" },
        { cmd: "/hooks", cat: "Tools", desc: "Hooks" },
        { cmd: "/help", cat: "Tools", desc: "All commands and keys" }
    ]
    readonly property var allCommands: builtinCommands

    // ---------- conversations of this folder (Sessions pane) ----------
    property var recentSessions: []
    Process {
        id: sessionsProc
        command: ["python3", "-I", store.agBridge, "conversations", store.cwd]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    store.recentSessions = (JSON.parse(text) || []).map(s => ({
                        id: s.id, title: s.title, time: store.ago(s.mtime), cwd: store.cwd, dir: s.steps + " steps", model: ""
                    }));
                } catch (e) {}
            }
        }
    }
    function resumeArgs(id) { return ["--conversation", id]; }
    function ago(ms) {
        const s = Math.max(0, (Date.now() - ms) / 1000);
        if (s < 60) return "just now";
        if (s < 3600) return Math.round(s / 60) + "m ago";
        if (s < 86400) return Math.round(s / 3600) + "h ago";
        return Math.round(s / 86400) + "d ago";
    }
    function refreshLists() { if (active && !sessionsProc.running) sessionsProc.running = true; }
    onCwdChanged: { refreshLists(); if (active) workspaceProc.running = true; }
    onSessionIdChanged: refreshLists()

    // ---------- workspace files ----------
    readonly property var workspaceCandidates: ["AGENTS.md", "GEMINI.md", "README.md", ".agents/AGENTS.md"]
    property var workspaceFiles: []
    Process {
        id: workspaceProc
        command: ["python3", "-I", store.bridgeScript, "files", store.cwd].concat(store.workspaceCandidates)
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    store.workspaceFiles = (JSON.parse(text) || []).map(f => ({
                        id: f.path, name: f.name, path: store.shortPath(f.path), badge: "doc",
                        summary: f.total + " lines", lines: f.lines
                    }));
                } catch (e) {}
            }
        }
    }
    // the panel opened (or this agent was first shown): read what is cheap now, ask agy for models and limits
    function wake() {
        if (!hooksProc.running) hooksProc.running = true;
        checkAuth(); refreshLists(); workspaceProc.running = true;
        if (!modelsProc.running) modelsProc.running = true;
    }
    Timer { interval: 10; running: store.active; onTriggered: store.wake() }

    // the panel's hook in agy's user hooks.json (kept up to date each time; other hooks are left as they are)
    Process { id: hooksProc; command: ["python3", "-I", store.agBridge, "install-hooks", store.scriptDir + "/hook.sh"] }

    // ---------- the session process: launch.sh writes agy's PID; stop it by that PID, checked first ----------
    function stopSession() {
        watchProc.running = false;
        Quickshell.execDetached(["bash", "-c",
            'f="$1/agy.pid"; [ -f "$f" ] || exit 0; p=$(cat "$f"); case "$p" in ""|*[!0-9]*) exit 0;; esac; '
            + 'tr "\\0" " " < "/proc/$p/cmdline" 2>/dev/null | grep -q "agy" && kill -TERM "$p"; rm -f "$f"', "_", runDir]);
    }

    // ---------- helpers + the API the panes use (same as ClaudeStore) ----------
    function shortPath(p) {
        if (home && p === home) return "~";
        return home && p.indexOf(home + "/") === 0 ? "~" + p.substring(home.length) : p;
    }
    function baseName(p) { const i = p.lastIndexOf("/"); return i >= 0 ? p.substring(i + 1) : p; }
    function allFiles() { return editedFiles.concat(workspaceFiles); }
    function fileById(fileId) {
        const list = allFiles();
        for (let i = 0; i < list.length; i++) if (list[i].id === fileId) return list[i];
        return null;
    }
    function isPinned(cmdName) { return pinnedCommands.indexOf(cmdName) !== -1; }
    function togglePin(cmdName) {
        const next = pinnedCommands.slice();
        const idx = next.indexOf(cmdName);
        if (idx >= 0) next.splice(idx, 1); else next.push(cmdName);
        pinnedCommands = next;
    }
    function reorderPinnedCommand(fromIdx, toIdx) {
        if (fromIdx < 0 || toIdx < 0 || fromIdx >= pinnedCommands.length || toIdx >= pinnedCommands.length || fromIdx === toIdx) return;
        const next = pinnedCommands.slice();
        const moved = next.splice(fromIdx, 1)[0];
        next.splice(toIdx, 0, moved);
        pinnedCommands = next;
    }
    function matchesQuery(cmdObj, query) {
        const q = (query || "").trim().toLowerCase();
        if (q === "") return true;
        return cmdObj.cmd.toLowerCase().indexOf(q) !== -1 || cmdObj.cat.toLowerCase().indexOf(q) !== -1
            || (cmdObj.desc || "").toLowerCase().indexOf(q) !== -1;
    }
    function commandByName(cmdName) {
        for (let i = 0; i < allCommands.length; i++) if (allCommands[i].cmd === cmdName) return allCommands[i];
        return null;
    }
    function starredCommandObjects(query, pinnedList) {
        const out = [];
        for (let i = 0; i < pinnedList.length; i++) {
            const obj = commandByName(pinnedList[i]);
            if (obj && matchesQuery(obj, query)) out.push(obj);
        }
        return out;
    }
    function unstarredCommandObjects(query, pinnedList) {
        return allCommands.filter(obj => pinnedList.indexOf(obj.cmd) === -1 && matchesQuery(obj, query));
    }
}
