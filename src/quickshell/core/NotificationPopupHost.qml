import QtQuick
import "../"
import "../features/notifications" as Notifs

// Mount NotificationPopups PanelWindow only while active popups exist (+ short grace for dismiss animation).
Item {
    id: osdPopups
    property bool wantOpen: NotificationManager.activePopupsModel.count > 0
    property bool keepAlive: false
    Component.onCompleted: if (wantOpen) keepAlive = true

    onWantOpenChanged: {
        if (wantOpen) {
            notifUnloadTimer.stop();
            keepAlive = true;
        } else if (keepAlive) {
            notifUnloadTimer.restart();
        }
    }

    Timer {
        id: notifUnloadTimer
        interval: 1200
        repeat: false
        onTriggered: {
            if (!osdPopups.wantOpen) {
                osdPopups.keepAlive = false;
                Qt.callLater(function() {
                    gc();
                    if (typeof Sounds !== "undefined") Sounds.trimMemory();
                });
            }
        }
    }

    Loader {
        active: osdPopups.wantOpen || osdPopups.keepAlive
        sourceComponent: Notifs.NotificationPopups {}
    }
}
