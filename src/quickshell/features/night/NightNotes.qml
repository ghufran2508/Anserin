import QtQuick
import "../../"
import "../pet"
import "."

// What has come in, one line per app (NotificationManager); an app's others unfold under it. A drag to the side puts a
// line away, a press opens it, as in the Control Center's own notification box.
Item {
    id: root
    property bool silent: Boolean(Config.rawSettings && Config.rawSettings.notifications && Config.rawSettings.notifications.dnd)
    readonly property bool empty: list.count === 0
    property bool clearing: false

    Connections {
        target: Config
        function onSettingsLoaded() { const n = Config.getSetting("notifications", {}); root.silent = Boolean(n && n.dnd); }
    }
    function flipSilent() {
        silent = !silent;
        const n = Config.getSetting("notifications", {});
        Config.setSetting("notifications", Object.assign({}, typeof n === "object" && n !== null ? n : {}, { dnd: silent }));
    }
    // the lines go one after another, then the list is really cleared
    function clear() {
        if (clearing || empty) return;
        clearing = true;
        clearTimer.interval = Math.min(list.count, 6) * 70 + 320;
        clearTimer.restart();
    }
    Timer { id: clearTimer; onTriggered: { NotificationManager.clearNotifications(); root.clearing = false; } }

    Item {
        id: head
        width: parent.width; height: 40
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            NightStar {
                visible: Night.horizon.headerStars > 0.01
                opacity: Night.horizon.headerStars
                size: 8
                accent: Night.shadeMain
                anchors.verticalCenter: parent.verticalCenter
            }
            NightText { anchors.verticalCenter: parent.verticalCenter; text: "Notifications"; weight: Font.Medium }
        }
        Row {
            anchors.right: parent.right; anchors.rightMargin: -7
            NightButton {
                id: hushBtn
                hug: 7; height: 40; icon: root.silent ? "󰂛" : "󰂚"; text: "Silent"; textSize: 15; on: root.silent
                onClicked: { hushShake.restart(); root.flipSilent(); }
                SequentialAnimation {
                    id: hushShake
                    NumberAnimation { target: hushBtn; property: "rotation"; to: 12; duration: 110; easing.type: Easing.OutQuad }
                    NumberAnimation { target: hushBtn; property: "rotation"; to: -10; duration: 140; easing.type: Easing.InOutQuad }
                    NumberAnimation { target: hushBtn; property: "rotation"; to: 6; duration: 120; easing.type: Easing.InOutQuad }
                    NumberAnimation { target: hushBtn; property: "rotation"; to: 0; duration: 130; easing.type: Easing.OutQuad }
                }
            }
            NightButton { hug: 7; height: 40; text: "Clear"; textSize: 15; visible: !root.empty; onClicked: root.clear() }
        }
    }

    ListView {
        id: list
        y: 40; width: parent.width; height: parent.height - y
        clip: true
        model: NotificationManager.groupedHistory
        boundsBehavior: Flickable.StopAtBounds
        flickDeceleration: 3400
        maximumFlickVelocity: 4000
        bottomMargin: 30
        property real scrollGoal: 0
        NumberAnimation { id: smoothScroll; target: list; property: "contentY"; duration: 220; easing.type: Easing.OutCubic }
        onMovementStarted: smoothScroll.stop()
        WheelHandler {
            target: null
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: (e) => {
                const maxY = Math.max(0, list.contentHeight - list.height);
                if (maxY <= 0) return;
                const hasPx = e.pixelDelta && e.pixelDelta.y !== 0;
                const ay = e.angleDelta ? e.angleDelta.y : 0;
                const discrete = !hasPx || (Math.abs(ay) >= 120 && Math.abs(ay) % 120 === 0);
                if (discrete) {
                    const base = smoothScroll.running ? list.scrollGoal : list.contentY;
                    list.scrollGoal = Math.max(0, Math.min(maxY, base - (ay / 120) * 140));
                    smoothScroll.stop();
                    smoothScroll.to = list.scrollGoal;
                    smoothScroll.start();
                } else {
                    smoothScroll.stop();
                    list.contentY = Math.max(0, Math.min(maxY, list.contentY - e.pixelDelta.y));
                    list.scrollGoal = list.contentY;
                }
                e.accepted = true;
            }
        }
        remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 200 } }
        displaced: Transition { NumberAnimation { property: "y"; duration: 350; easing.type: Easing.OutCubic } }
        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 250 } }
        delegate: NightNote { width: list.width; clearing: root.clearing }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 52; spacing: 6
        opacity: root.empty ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 500 } }
        Item {
            id: duckHop
            anchors.horizontalCenter: parent.horizontalCenter
            width: 148; height: 111
            property real hopY: 0
            transform: Translate { y: duckHop.hopY }
            DuckNest { anchors.fill: parent; labelFont: Night.font; playing: visible && root.empty }
            SequentialAnimation {
                id: duckBounce
                ParallelAnimation {
                    NumberAnimation { target: duckHop; property: "hopY"; to: -26; duration: 180; easing.type: Easing.OutQuad }
                    NumberAnimation { target: duckHop; property: "scale"; to: 1.06; duration: 180; easing.type: Easing.OutQuad }
                }
                ParallelAnimation {
                    NumberAnimation { target: duckHop; property: "hopY"; to: 0; duration: 200; easing.type: Easing.InQuad }
                    NumberAnimation { target: duckHop; property: "scale"; to: 0.94; duration: 200; easing.type: Easing.InQuad }
                }
                ParallelAnimation {
                    NumberAnimation { target: duckHop; property: "hopY"; to: -9; duration: 130; easing.type: Easing.OutQuad }
                    NumberAnimation { target: duckHop; property: "scale"; to: 1.02; duration: 130; easing.type: Easing.OutQuad }
                }
                ParallelAnimation {
                    NumberAnimation { target: duckHop; property: "hopY"; to: 0; duration: 150; easing.type: Easing.OutBounce }
                    NumberAnimation { target: duckHop; property: "scale"; to: 1; duration: 150; easing.type: Easing.OutQuad }
                }
            }
            MouseArea {
                anchors.fill: parent; enabled: root.empty; cursorShape: Qt.PointingHandCursor
                onClicked: { duckBounce.restart(); Night.burst(duckHop, 74, 55, 8, 130, 7); }
            }
        }
        NightText { anchors.horizontalCenter: parent.horizontalCenter; text: "All quiet"; color: Night.sub }
    }
}
