import QtQuick
import Quickshell.Io

// "Go to folder" logic of the Claude panel (the view is StudioGoToFolder.qml).
// Claude Code cannot change folder inside a conversation, so going to a folder starts a new session there (like
// /exit, cd, claude). While Claude is working nothing is cut off: the folder waits for the next session.
// Auto cd on: the folder is remembered (store.savedCwd) for every new session and the next time the panel opens.
// Auto cd off: it is used for this session only; the next one starts in the default folder again.
Item {
    id: nav
    visible: false

    required property var store
    property var terminal: null              // ClaudeTerminal
    property string query: ""
    property string pendingCwd: ""           // chosen while Claude was working: the next session starts there
    property bool notFound: false            // the typed path is not a folder
    property bool cwdChecked: false          // the start folder exists (a remembered one may be gone): start the session
    property var dirs: []                    // folders under home, relative to it (bridge.py dirs)
    property bool dirsLoaded: false
    property bool restarting: false          // our own restart: not a session that ended by itself

    readonly property var suggestions: {
        let q = query.trim().toLowerCase();
        if (q === "" || !dirsLoaded) return [];
        const homeL = store.home.toLowerCase();
        if (q === "~" || q === homeL) return [];
        const isPath = q.indexOf("/") >= 0;
        if (q.indexOf(homeL + "/") === 0) q = q.substring(homeL.length + 1);
        else if (q.indexOf("~/") === 0) q = q.substring(2);
        const scored = [];
        for (const d of dirs) {
            const dl = d.toLowerCase();
            const name = dl.substring(dl.lastIndexOf("/") + 1);
            let s = -1;
            if (isPath) s = dl.indexOf(q) === 0 ? 0 : (dl.indexOf(q) > 0 ? 2 : -1);
            else s = name === q ? 0 : (name.indexOf(q) === 0 ? 1 : (name.indexOf(q) > 0 ? 2 : (dl.indexOf(q) >= 0 ? 3 : -1)));
            if (s >= 0) scored.push({ s: s, d: d, depth: d.split("/").length });
        }
        scored.sort((a, b) => a.s - b.s || a.depth - b.depth || a.d.length - b.d.length);
        return scored.slice(0, 6).map(x => {
            const i = x.d.lastIndexOf("/");
            return { path: store.home + "/" + x.d, name: x.d.substring(i + 1), parent: i < 0 ? "~" : "~/" + x.d.substring(0, i) };
        });
    }

    onQueryChanged: notFound = false

    function loadDirs() { if (!dirsLoaded && !dirsProc.running) dirsProc.running = true; }

    // go to an absolute path that is known to be a folder
    function go(path) {
        query = "";
        if (store.autoCd) store.savedCwd = path;
        if (store.agentRunning) {
            pendingCwd = path === store.cwd ? "" : path;
            return;
        }
        pendingCwd = "";
        if (path === store.cwd) { if (terminal) terminal.focusTerminal(); return; }
        store.launchArgs = [];
        store.cwd = path;
        if (terminal) {
            restarting = true;
            restartGuard.restart();
            terminal.restart();
            terminal.focusTerminal();
        }
    }
    // typed text with no suggestion picked: check it first
    function submit(text) {
        const t = text.trim();
        if (t === "") return;
        checkProc.command = ["python3", "-I", store.bridgeScript, "isdir", t];
        checkProc.running = true;
    }
    function setAutoCd(on) {
        store.autoCd = on;
        store.savedCwd = on ? (pendingCwd || store.cwd) : "";
    }
    // the session ended by itself (/exit, a crash): pick the folder the next one starts in
    function sessionEnded() {
        if (restarting) return;
        if (pendingCwd !== "") { store.cwd = pendingCwd; pendingCwd = ""; }
        else if (!store.autoCd) store.cwd = store.defaultCwd;
    }

    // a remembered folder may be gone since: fall back to the default before the first session starts
    function checkStart() {
        if (cwdChecked || !store.prefsLoaded) return;
        if (store.cwd === store.defaultCwd) { cwdChecked = true; return; }
        startProc.command = ["python3", "-I", store.bridgeScript, "isdir", store.cwd];
        startProc.running = true;
    }
    Component.onCompleted: checkStart()
    Connections {
        target: nav.store
        function onPrefsLoadedChanged() { nav.checkStart(); }
    }
    Connections {
        target: nav.terminal
        ignoreUnknownSignals: true
        function onFinished() { nav.sessionEnded(); }
    }
    Timer { id: restartGuard; interval: 1500; onTriggered: nav.restarting = false }

    Process {
        id: dirsProc
        command: ["python3", "-I", nav.store.bridgeScript, "dirs"]
        stdout: StdioCollector {
            onStreamFinished: { try { nav.dirs = JSON.parse(text) || []; } catch (e) {} nav.dirsLoaded = true; }
        }
    }
    // bridge.py isdir prints the absolute path only when it is a folder
    Process {
        id: checkProc
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim();
                if (p !== "") nav.go(p);
                else nav.notFound = true;
            }
        }
    }
    Process {
        id: startProc
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "") { nav.store.cwd = nav.store.defaultCwd; nav.store.savedCwd = ""; }
                nav.cwdChecked = true;
            }
        }
    }
}
