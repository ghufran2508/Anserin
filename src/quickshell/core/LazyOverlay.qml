import QtQuick
import "../"

// Lazy overlay host: mounts heavy full-screen PanelWindows only while open + a short grace period for close
// animations and rapid re-opens, then destroys them and trims freed heap pages back to the OS.
Item {
    id: host
    property bool wantOpen: false
    property string sourceUrl: ""
    property int graceMs: 1500
    property bool keepAlive: false
    Component.onCompleted: if (wantOpen) keepAlive = true

    onWantOpenChanged: {
        if (wantOpen) {
            unloadTimer.stop();
            keepAlive = true;
        } else if (keepAlive) {
            unloadTimer.restart();
        }
    }

    Timer {
        id: unloadTimer
        interval: host.graceMs
        repeat: false
        onTriggered: {
            if (!host.wantOpen) {
                host.keepAlive = false;
                Qt.callLater(function() {
                    gc();
                    if (typeof Sounds !== "undefined") Sounds.trimMemory();
                });
            }
        }
    }

    Loader {
        active: host.wantOpen || host.keepAlive
        source: active ? host.sourceUrl : ""
    }
}
