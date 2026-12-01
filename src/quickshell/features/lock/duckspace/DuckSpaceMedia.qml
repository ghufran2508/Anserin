import QtQuick
import Quickshell.Io
import "../../../"

// Manages the optional Duck space media pack (~16 MB) stored in ~/.local/state/anserin/lock/duckspace/.
// Instantiated only when the Lock screen Settings page is open; releases processes cleanly on destruction.
QtObject {
    id: root

    property bool checked: false
    property bool ready: false
    property bool busy: false
    property string phase: "idle"        // idle | downloading | verifying | extracting | error
    property real progress: 0            // 0..1
    property string doneMb: "0.0"
    property string totalMb: "102.0"
    property string speedMb: "0.0"
    property string installedSizeText: ""
    property string errorText: ""
    readonly property string packSizeLabel: "~102 MB"

    signal installed()
    signal removed()

    readonly property string scriptPath: Caching.anserinDir + "/scripts/duckspace-media.sh"

    function formatBytes(b) {
        const n = Number(b) || 0;
        if (n <= 0) return "";
        return (n / (1024 * 1024)).toFixed(1) + " MB";
    }

    function check() {
        if (busy) return;
        statusProc.running = false;
        statusProc.running = true;
    }

    function install() {
        if (busy) return;
        errorText = "";
        progress = 0;
        doneMb = "0.0";
        totalMb = "102.0";
        speedMb = "0.0";
        phase = "downloading";
        busy = true;
        installProc.running = false;
        installProc.running = true;
    }

    function cancel() {
        if (!busy) return;
        installProc.running = false;
        busy = false;
        phase = "idle";
        progress = 0;
        errorText = "";
    }

    function remove() {
        if (busy) return;
        errorText = "";
        removeProc.running = false;
        removeProc.running = true;
    }

    readonly property Process statusProc: Process {
        command: ["bash", root.scriptPath, "status"]
        stdout: SplitParser {
            onRead: (line) => {
                const parts = line.trim().split(/\s+/);
                if (parts[0] === "READY") {
                    root.ready = true;
                    root.installedSizeText = root.formatBytes(parts[1]);
                } else if (parts[0] === "MISSING") {
                    root.ready = false;
                    root.installedSizeText = "";
                }
                root.checked = true;
            }
        }
    }

    readonly property Process installProc: Process {
        command: ["bash", root.scriptPath, "install"]
        stdout: SplitParser {
            onRead: (line) => {
                const s = line.trim();
                if (!s) return;
                const p = s.split(/\s+/);
                if (p[0] === "PHASE") {
                    root.phase = p[1] || "downloading";
                    if (p[1] === "downloading" && p[2]) root.totalMb = p[2];
                } else if (p[0] === "PROGRESS") {
                    root.phase = "downloading";
                    const pct = Math.max(0, Math.min(100, Number(p[1]) || 0));
                    root.progress = pct / 100.0;
                    if (p[2]) root.doneMb = p[2];
                    if (p[3]) root.totalMb = p[3];
                    if (p[4]) root.speedMb = p[4];
                } else if (p[0] === "DONE") {
                    root.progress = 1.0;
                    root.ready = true;
                    root.installedSizeText = root.formatBytes(p[1]);
                    root.phase = "idle";
                    root.busy = false;
                    root.errorText = "";
                    root.installed();
                } else if (p[0] === "ERROR") {
                    root.phase = "error";
                    root.errorText = s.slice(6).trim() || "Download failed";
                    root.busy = false;
                }
            }
        }
        onExited: (code) => {
            if (root.busy) {
                root.busy = false;
                if (code !== 0 && root.phase !== "error") {
                    root.phase = "error";
                    root.errorText = "Download interrupted";
                }
            }
        }
    }

    readonly property Process removeProc: Process {
        command: ["bash", root.scriptPath, "remove"]
        onExited: {
            root.ready = false;
            root.installedSizeText = "";
            root.progress = 0;
            root.phase = "idle";
            root.removed();
        }
    }

    Component.onCompleted: check()
    Component.onDestruction: {
        statusProc.running = false;
        installProc.running = false;
        removeProc.running = false;
    }
}
