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
        NightText { anchors.verticalCenter: parent.verticalCenter; text: "Notifications"; weight: Font.Medium }
        Row {
            anchors.right: parent.right; anchors.rightMargin: -7
            NightButton { hug: 7; height: 40; icon: root.silent ? "󰂛" : "󰂚"; text: "Silent"; textSize: 15; on: root.silent; onClicked: root.flipSilent() }
            NightButton { hug: 7; height: 40; text: "Clear"; textSize: 15; visible: !root.empty; onClicked: root.clear() }
        }
    }

    ListView {
        id: list
        y: 40; width: parent.width; height: parent.height - y
        clip: true
        model: NotificationManager.groupedHistory
        boundsBehavior: Flickable.StopAtBounds
        bottomMargin: 30
        layer.enabled: contentHeight > height
        layer.effect: ShaderEffect {
            property real head: 0
            property real foot: 40 / Math.max(1, height)
            fragmentShader: Night.shaders + "fade.frag.qsb"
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
        DuckNest { anchors.horizontalCenter: parent.horizontalCenter; width: 148; height: 111; labelFont: Night.font; playing: visible && root.empty }
        NightText { anchors.horizontalCenter: parent.horizontalCenter; text: "All quiet"; color: Night.sub }
    }
}
