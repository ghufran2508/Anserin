import QtQuick
import Quickshell
import Quickshell.Io

// The Claude Panel's live data, with the same shape the Studio panes were designed against (StudioMockData).
// What belongs to one session (a tab) comes from ClaudeSession; the rest from here:
//   bridge.py sessions / commands   recent sessions of the folder and its slash commands
// Pins and pane toggles are kept in ~/.local/state/anserin/claude-panel.json.
Item {
    id: store
    visible: false

    // the folder the session starts in: $ANSERIN_CLAUDE_CWD, else home (Claude asks there to trust it each time)
    readonly property string defaultCwd: Quickshell.env("ANSERIN_CLAUDE_CWD") || Quickshell.env("HOME") || "/"
    readonly property string cwd: session ? session.cwd : startCwd
    // "Go to folder" (StudioFolderNav): with Auto cd on, new sessions (and the next panel) start in savedCwd
    property bool autoCd: false
    property string savedCwd: ""
    readonly property string startCwd: autoCd && savedCwd !== "" ? savedCwd : defaultCwd
    property bool active: true              // read files / run lists only while the panel exists
    readonly property string home: Quickshell.env("HOME") || ""
    readonly property string runDir: (Quickshell.env("ANSERIN_CLAUDE_RUN")
        || ((Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/anserin/claude"))
    // $ANSERIN_DIR (<repo>/src) is set for the shell and the previews; Quickshell may serve QML from its own copy
    readonly property string srcDir: {
        const env = Quickshell.env("ANSERIN_DIR");
        if (env) return env;
        const d = Quickshell.shellDir ? Quickshell.shellDir.toString().replace(/^file:\/\//, "") : "";
        return d.replace(/\/quickshell(\/features\/claude|\/claude)?\/?$/, "");
    }
    readonly property string scriptDir: srcDir + "/scripts/claude-panel"
    readonly property string launchScript: scriptDir + "/launch.sh"
    readonly property string bridgeScript: scriptDir + "/bridge.py"
    readonly property string statePath: home + "/.local/state/anserin/claude-panel.json"

    // ---------- pane toggles + pins (kept between sessions) ----------
    property bool showEditedFiles: true
    property bool showWorkspaceFiles: true
    property bool showCommandSearch: true
    property bool showCommandDesc: true
    property bool showSessions: true
    property string commandFilter: ""
    property var pinnedCommands: [ "/compact", "/plan", "/context", "/usage" ]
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
            autoCd: autoCd, savedCwd: savedCwd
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
                // a folder that is gone falls back to the default (StudioFolderNav checks it before the session starts)
                if (store.session && !store.session.started) store.session.cwd = store.startCwd;
            } catch (e) {}
            store.prefsLoaded = true;
        }
        onLoadFailed: store.prefsLoaded = true
    }
    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", home + "/.local/state/anserin"]);
        tabs.add(startCwd);
    }

    // ---------- model / effort ----------
    readonly property var modelOptions: [
        { name: "Opus 5.5", slug: "claude-opus-5-5", note: "Deep reasoning" },
        { name: "Sonnet 5.5", slug: "claude-sonnet-5-5", note: "Fast daily driver" },
        { name: "Haiku 5.5", slug: "claude-haiku-5-5", note: "Instant & light" },
        { name: "Fable 5.2", slug: "claude-fable-5-2", note: "Most capable" }
    ]
    readonly property var effortOptions: [
        { name: "Low", slug: "low", note: "Quick responses" },
        { name: "Medium", slug: "medium", note: "Balanced depth" },
        { name: "High", slug: "high", note: "Thorough" },
        { name: "XHigh", slug: "xhigh", note: "Extra thorough" },
        { name: "Max", slug: "max", note: "Everything it has" }
    ]

    // ---------- live session state ----------
    // (the current tab's session, AgentTabs + ClaudeSession)
    readonly property alias tabs: agentTabs
    readonly property var session: agentTabs.current
    AgentTabs { id: agentTabs; owner: store; session: Component { ClaudeSession {} } }
    readonly property var status: session ? session.status : ({})
    readonly property bool agentRunning: session !== null && session.agentRunning
    readonly property bool needsAttention: session !== null && session.needsAttention
    readonly property string attentionText: session ? session.attentionText : ""
    readonly property string sessionId: session ? session.sessionId : ""
    readonly property var editedFiles: session ? session.editedFiles : []
    readonly property var checklist: session ? session.checklist : []

    readonly property string modelId: (status.model && status.model.id) || ""
    readonly property string modelName: (status.model && status.model.display_name) || ""
    readonly property string effortLevel: (status.effort && status.effort.level) || ""
    readonly property string cliVersion: status.version ? "v" + status.version : ""
    readonly property int modelIndex: {
        for (let i = 0; i < modelOptions.length; i++)
            if (modelId && modelId.indexOf(modelOptions[i].slug) === 0) return i;
        return -1;
    }
    readonly property int effortIndex: {
        for (let i = 0; i < effortOptions.length; i++) if (effortOptions[i].slug === effortLevel) return i;
        return -1;
    }
    readonly property var contextWindow: status.context_window || null
    readonly property real contextUsedPct: contextWindow && contextWindow.used_percentage !== null
        && contextWindow.used_percentage !== undefined ? contextWindow.used_percentage / 100 : 0
    readonly property string contextSummaryText: {
        if (!contextWindow) return "No session yet";
        const used = (contextWindow.current_usage && contextWindow.current_usage.input_tokens !== undefined)
            ? usageTokens(contextWindow.current_usage) : 0;
        return fmtTokens(used) + " / " + fmtTokens(contextWindow.context_window_size || 0) + " tokens";
    }
    readonly property string contextFreeText: {
        if (!contextWindow || contextWindow.remaining_percentage === null || contextWindow.remaining_percentage === undefined)
            return "Updates after Claude's first answer";
        return Math.round(contextWindow.remaining_percentage) + "% free";
    }
    // plan limits (statusLine `rate_limits`, only sent for subscription plans once Claude has answered): the newest
    // any session got, as they are the same for all
    property var rateLimits: null
    readonly property var limitSession: limitOf(["five_hour", "session"])
    readonly property var limitWeek: limitOf(["seven_day", "weekly_all", "weekly"])

    function usageTokens(u) {
        return (u.input_tokens || 0) + (u.cache_creation_input_tokens || 0) + (u.cache_read_input_tokens || 0);
    }
    function fmtTokens(n) {
        if (n >= 1000000) return (n / 1000000).toFixed(n % 1000000 === 0 ? 0 : 1) + "m";
        if (n >= 1000) return (n / 1000).toFixed(1) + "k";
        return String(n);
    }
    function limitOf(keys) {
        const rl = rateLimits;
        if (!rl || typeof rl !== "object") return null;
        let v = null;
        for (const k of keys) if (rl[k]) { v = rl[k]; break; }
        if (!v && Array.isArray(rl.limits)) {
            for (const row of rl.limits) if (keys.indexOf(row.kind) >= 0 || keys.indexOf(row.group) >= 0) { v = row; break; }
        }
        if (!v || typeof v !== "object") return null;
        let pct = v.used_percentage !== undefined ? v.used_percentage : (v.utilization !== undefined ? v.utilization : null);
        if (pct === null || pct === undefined) return null;
        if (pct > 1.0001) pct = pct / 100;
        const reset = v.resets_at !== undefined ? v.resets_at : null;
        return { pct: Math.max(0, Math.min(1, pct)), resetText: resetLabel(reset) };
    }
    function resetLabel(r) {
        if (r === null || r === undefined || r === "") return "";
        const d = typeof r === "number" ? new Date(r < 1e12 ? r * 1000 : r) : new Date(r);
        if (isNaN(d.getTime())) return "";
        const sameDay = d.toDateString() === new Date().toDateString();
        return "Resets " + (sameDay ? Qt.formatTime(d, "h:mmap") : Qt.formatDateTime(d, "MMM d, h:mmap"));
    }

    function shortPath(p) {
        if (home && p === home) return "~";
        return home && p.indexOf(home + "/") === 0 ? "~" + p.substring(home.length) : p;
    }
    function baseName(p) {
        const i = p.lastIndexOf("/");
        return i >= 0 ? p.substring(i + 1) : p;
    }

    // ---------- commands ----------
    readonly property var builtinCommands: [
        { cmd: "/compact", cat: "Session", desc: "Free up context by summarizing the conversation" },
        { cmd: "/clear", cat: "Session", desc: "Start a fresh conversation" },
        { cmd: "/resume", cat: "Session", desc: "Resume a previous session" },
        { cmd: "/rename", cat: "Session", desc: "Rename the current conversation" },
        { cmd: "/rewind", cat: "Session", desc: "Go back to an earlier point" },
        { cmd: "/export", cat: "Session", desc: "Export the conversation" },
        { cmd: "/plan", cat: "Workflow", desc: "Plan before editing" },
        { cmd: "/review", cat: "Workflow", desc: "Review the current changes" },
        { cmd: "/init", cat: "Workflow", desc: "Write a CLAUDE.md for this project" },
        { cmd: "/context", cat: "Usage", desc: "Show what fills the context" },
        { cmd: "/usage", cat: "Usage", desc: "Session cost, plan usage and activity" },
        { cmd: "/model", cat: "Config", desc: "Switch the model" },
        { cmd: "/effort", cat: "Config", desc: "Set the model's effort level" },
        { cmd: "/memory", cat: "Config", desc: "Edit Claude's memory files" },
        { cmd: "/permissions", cat: "Config", desc: "Manage tool permissions" },
        { cmd: "/agents", cat: "Tools", desc: "Manage subagents" },
        { cmd: "/hooks", cat: "Tools", desc: "Manage hooks" },
        { cmd: "/mcp", cat: "Tools", desc: "Manage MCP servers" },
        { cmd: "/doctor", cat: "Tools", desc: "Check the installation" }
    ]
    property var customCommands: []
    readonly property var allCommands: builtinCommands.concat(customCommands)

    Process {
        id: commandsProc
        command: ["python3", "-I", store.bridgeScript, "commands", store.cwd]
        stdout: StdioCollector {
            onStreamFinished: { try { store.customCommands = JSON.parse(text) || []; } catch (e) {} }
        }
    }

    // ---------- sessions ----------
    property var recentSessions: []
    Process {
        id: sessionsProc
        command: ["python3", "-I", store.bridgeScript, "sessions"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const list = JSON.parse(text) || [];
                    store.recentSessions = list.map(s => ({
                        id: s.id, title: s.title, time: store.ago(s.mtime), cwd: s.cwd, dir: store.shortPath(s.cwd),
                        model: store.prettyModel(s.model)
                    }));
                } catch (e) {}
            }
        }
    }
    function ago(ms) {
        const s = Math.max(0, (Date.now() - ms) / 1000);
        if (s < 60) return "just now";
        if (s < 3600) return Math.round(s / 60) + "m ago";
        if (s < 86400) return Math.round(s / 3600) + "h ago";
        return Math.round(s / 86400) + "d ago";
    }
    function prettyModel(id) {
        for (const m of modelOptions) if (id && id.indexOf(m.slug) === 0) return m.name;
        return id || "";
    }
    function refreshLists() {
        if (!active) return;
        if (!commandsProc.running) commandsProc.running = true;
        if (!sessionsProc.running) sessionsProc.running = true;
    }
    onActiveChanged: { refreshLists(); if (active) workspaceProc.running = true; }
    onCwdChanged: { refreshLists(); if (active) workspaceProc.running = true; }
    // a session that just ended or started shows up in the list
    onSessionIdChanged: refreshLists()

    // ---------- workspace files: the folder's instruction files, read on demand ----------
    readonly property var workspaceCandidates: ["CLAUDE.md", "AGENTS.md", "README.md", ".claude/CLAUDE.md", home + "/.claude/CLAUDE.md"]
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
    Timer { interval: 10; running: store.active; onTriggered: { store.checkAuth(); store.refreshLists(); workspaceProc.running = true; } }

    // ---------- who is signed in: the name Claude calls them (claude.ai profile), else the login name ----------
    property string accountName: ""
    readonly property string userName: accountName !== "" ? accountName : (Quickshell.env("USER") || "there")
    FileView {
        id: accountFile
        // Claude Code keeps the signed-in account here; read when the panel opens and after a sign-in (not watched:
        // Claude Code rewrites this file often)
        path: store.home + "/.claude.json"
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                const acc = JSON.parse(text()).oauthAccount || {};
                store.accountName = String(acc.displayName || "").trim();
            } catch (e) { store.accountName = ""; }
        }
        onLoadFailed: store.accountName = ""
    }

    // ---------- sign-in: `claude auth status` / `claude auth login` ----------
    property bool loggedIn: true             // assumed until the first check answers, so a signed-in user never sees a flash
    property bool authChecked: false
    property string loginUrl: ""
    readonly property bool loginRunning: loginProc.running
    Process {
        id: authProc
        command: ["claude", "auth", "status", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { store.loggedIn = JSON.parse(text).loggedIn === true; } catch (e) {}
                store.authChecked = true;
            }
        }
    }
    function checkAuth() { if (active && !authProc.running) authProc.running = true; }
    Timer {     // while signed out, look every 3 s whether the browser sign-in finished
        interval: 3000; repeat: true
        running: store.active && store.authChecked && !store.loggedIn
        onTriggered: store.checkAuth()
    }
    function startLogin() {
        if (loginProc.running) return;
        loginUrl = "";
        loginProc.running = true;
    }
    function stopLogin() { if (loginProc.running) loginProc.signal(15); }
    function takeUrl(line) {
        const m = /https:\/\/\S+/.exec(line);
        if (m && store.loginUrl === "") store.loginUrl = m[0];
    }
    Process {
        id: loginProc
        command: ["claude", "auth", "login"]
        stdout: SplitParser { onRead: data => store.takeUrl(data) }
        stderr: SplitParser { onRead: data => store.takeUrl(data) }
        onExited: store.checkAuth()
    }
    onLoggedInChanged: { if (loggedIn) stopLogin(); accountFile.reload(); }
    function openUrl(url) { if (url) Quickshell.execDetached(["xdg-open", url]); }

    function stopSession() { tabs.stopAll(); }
    Component.onDestruction: stopLogin()

    // ---------- the API the panes use (same as StudioMockData) ----------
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
