pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../../"

// Streams global cursor coordinates from Hyprland ONLY while at least one consumer (e.g. Toy -> Eyes widget)
// is visible on screen. Stops its watcher process completely when subscribers === 0.
Scope {
    id: root

    property real cursorX: 0
    property real cursorY: 0
    property bool hasPosition: false
    property int subscribers: 0

    function acquire() { subscribers++; }
    function release() { subscribers = Math.max(0, subscribers - 1); }

    Process {
        id: coreWatcher
        running: root.subscribers > 0 && CoreTools.core
        command: [CoreTools.coreBin, "watch", "cursor"]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.trim().split(/\s+/);
                if (parts.length < 2) return;
                const nx = parseFloat(parts[0]);
                const ny = parseFloat(parts[1]);
                if (!isNaN(nx) && !isNaN(ny)) {
                    root.cursorX = nx;
                    root.cursorY = ny;
                    root.hasPosition = true;
                }
            }
        }
    }

    // Fallback when anserin-core is unavailable (no C++ toolchain): polls only while subscribed
    Timer {
        interval: 60
        repeat: true
        running: root.subscribers > 0 && CoreTools.ready && !CoreTools.core
        onTriggered: if (!fallbackPoll.running) fallbackPoll.running = true
    }
    Process {
        id: fallbackPoll
        command: ["hyprctl", "cursorpos"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = this.text.trim().split(",");
                if (parts.length < 2) return;
                const nx = parseFloat(parts[0]);
                const ny = parseFloat(parts[1]);
                if (!isNaN(nx) && !isNaN(ny)) {
                    root.cursorX = nx;
                    root.cursorY = ny;
                    root.hasPosition = true;
                }
            }
        }
    }
}
