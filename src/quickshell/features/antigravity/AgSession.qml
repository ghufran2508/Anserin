import QtQuick
import Quickshell
import Quickshell.Io

// One Antigravity (agy) session of the panel (a tab, AgentTabs): its hooks write events.jsonl in its run folder, which
// bridge.py watch follows: running/idle, title, edited files, step list.
Item {
    id: session
    visible: false

    required property var store              // AgStore
    required property int key
    required property int number             // "Terminal 2"
    property string cwd: ""
    property string pendingCwd: ""           // a folder chosen while it was working: the next session starts there
    property var launchArgs: []              // extra agy arguments for the next start (Resume)
    property bool started: false             // its terminal runs (StudioTerminals)
    property bool closing: false

    // the first session uses the panel's own run folder, the others a folder in it
    readonly property string runDir: store.runDir + (key === 1 ? "" : "/tab-" + key)
    readonly property var command: ["ANSERIN_AGY_RUN=" + runDir, "bash", store.launchScript].concat(launchArgs)

    property bool agentRunning: false
    readonly property bool needsAttention: false     // agy has no hook for its permission prompts
    readonly property string attentionText: ""
    property string sessionId: ""             // the conversation id once agy has made it
    property string sessionTitle: ""
    property var editedFiles: []
    property var checklist: []
    property string watchId: ""               // a resumed conversation: shown (its history) before agy's first event
    readonly property bool sessionLive: watchProc.running

    onAgentRunningChanged: if (!agentRunning) { store.refreshLists(); store.refreshUsage(); }

    // the terminal started agy: follow its events (a resumed conversation by its id); launchArgs are used up
    function sessionStarted() {
        watchId = launchArgs.length > 1 && launchArgs[0] === "--conversation" ? launchArgs[1] : "";
        launchArgs = [];
        sessionId = ""; sessionTitle = ""; editedFiles = []; checklist = []; agentRunning = false;
        watchProc.running = false;
        Qt.callLater(() => { if (session.store.active && !session.closing) watchProc.running = true; });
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
            id: e.path, name: store.baseName(e.path), path: store.shortPath(e.path), badge: e.created ? "A" : "M",
            adds: e.adds, dels: e.dels, lines: e.lines || [],
            summary: "+" + e.adds + " / -" + e.dels
        }));
        checklist = (d.steps || []).map((s, i) => ({ id: "step-" + i, text: s.text, status: s.status }));
    }
    Process {
        id: watchProc
        command: ["python3", "-I", session.store.agBridge, "watch", session.runDir].concat(session.watchId ? [session.watchId] : [])
        stdout: SplitParser { onRead: data => session.applyWatch(data) }
    }
    Connections {
        target: session.store
        function onActiveChanged() { if (!session.store.active) watchProc.running = false; }
    }

    // launch.sh writes agy's PID: stop it by that PID, checked first
    function stop() {
        watchProc.running = false;
        Quickshell.execDetached(["bash", "-c",
            'f="$1/agy.pid"; [ -f "$f" ] || exit 0; p=$(cat "$f"); case "$p" in ""|*[!0-9]*) exit 0;; esac; '
            + 'tr "\\0" " " < "/proc/$p/cmdline" 2>/dev/null | grep -q "agy" && kill -TERM "$p"; rm -f "$f"', "_", runDir]);
    }
    Timer { interval: 5000; running: session.closing; onTriggered: session.store.tabs.remove(session.key) }
}
