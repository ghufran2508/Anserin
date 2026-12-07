import QtQuick
import Quickshell
import "../../"
import "."

// One app's line in NightNotes: its newest message, and the rest of them once open.
Item {
    id: root
    required property int index
    required property string groupKey
    required property string displayName
    required property string icon
    required property string itemsJson
    property bool clearing: false
    readonly property var items: { try { return JSON.parse(itemsJson); } catch (e) { return []; } }
    readonly property var first: items[0] || ({})
    property bool open: false
    readonly property bool more: items.length > 1
    property real drag: 0
    property bool going: false

    height: column.implicitHeight + 26
    opacity: 1 - Math.min(1, Math.abs(drag) / 260)
    transform: Translate { x: root.drag }
    Behavior on height { NumberAnimation { duration: 400; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.out } }
    clip: true

    function ago(ts) {
        const s = (Date.now() - ts) / 1000;
        if (s < 60) return "now";
        if (s < 3600) return Math.floor(s / 60) + " min";
        const d = new Date(ts), time = Qt.formatDateTime(d, DateTime.is12Hour ? "h:mm AP" : "HH:mm");
        return d.toDateString() === new Date().toDateString() ? time : Qt.formatDateTime(d, "ddd ") + time;
    }
    function plain(t) { return String(t || "").replace(/<[^>]*>/g, "").replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').trim(); }
    function live(it) { return NotificationManager.liveNotifs ? NotificationManager.liveNotifs[it.uid] : null; }
    function actionsOf(it) { try { return (it.actionsJson ? JSON.parse(it.actionsJson) : []).filter(a => a.id !== "default" && a.text); } catch (e) { return []; } }
    function act(it, id) {
        const n = live(it), list = n && n.actions ? n.actions : [];
        for (let i = 0; i < list.length; i++) if (list[i].identifier === id) { list[i].invoke(); break; }
        NotificationManager.dismissNotification(it.uid);
    }
    // what a press does: a picture's folder, or the app's own default
    function enter(it) {
        NotificationManager.markAsRead(it.uid);
        const app = String(it.appName || "").toLowerCase().trim(), n = live(it);
        if (app === "screenshot" || app === "screen recorder") {
            const p = String((n && (n.image || n.appIcon)) || it.imagePath || it.image || it.iconPath || "").replace(/^file:\/\//, "");
            if (p.startsWith("/")) { FileManager.openFolder(p.substring(0, p.lastIndexOf("/")), false); NotificationManager.dismissNotification(it.uid); return; }
        }
        const list = n && n.actions ? n.actions : [];
        let main = null;
        for (let i = 0; i < list.length; i++) if (list[i].identifier === "default") main = list[i];
        if (main || list.length) (main || list[0]).invoke(); else root.open = !root.open;
    }
    function press() {
        if (!more) { enter(first); return; }
        open = !open;
        if (open) NotificationManager.markGroupRead(groupKey);
    }

    Rectangle { width: parent.width; height: 1; color: Night.hair }
    NumberAnimation { id: back; target: root; property: "drag"; to: 0; duration: 300; easing.type: Easing.OutCubic }
    NumberAnimation { id: leave; target: root; property: "drag"; duration: 240; easing.type: Easing.OutQuad; onFinished: if (!root.clearing) NotificationManager.dismissGroup(root.groupKey) }
    function goAway(dir) {
        going = true;
        Night.fx(root, 13, 28, (l, x, y) => l.comet(x, y, x + (dir >= 0 ? 360 : -360), y - 70, x + dir * 160, y + 26, 520, 12));
        leave.to = dir * 280;
        leave.restart();
    }
    onClearingChanged: if (clearing) clearWait.restart()
    Timer { id: clearWait; interval: Math.min(root.index, 6) * 70 + 1; onTriggered: root.goAway(1) }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        property real x0: 0
        property bool moved: false
        function pos(e) { return mapToItem(root.parent, e.x, e.y).x; }
        onPressed: (e) => { x0 = pos(e); moved = false; back.stop(); }
        onPositionChanged: (e) => {
            if (!pressed || root.going) return;
            const d = pos(e) - x0;
            if (!moved && Math.abs(d) > 6) { moved = true; preventStealing = true; }
            if (moved) root.drag = d;
        }
        onReleased: {
            preventStealing = false;
            if (root.going) return;
            if (!moved) root.press();
            else if (Math.abs(root.drag) > 80) root.goAway(Math.sign(root.drag));
            else back.restart();
        }
        onCanceled: { preventStealing = false; if (!root.going) back.restart(); }
    }

    readonly property string glyph: {
        const app = String(first.appName || "").toLowerCase().trim(), img = String(first.image || "");
        if (app === "weather" || /weather-kind-/.test(img)) return "󰖕";
        if (/battery-kind-/.test(img)) return "󰁻";
        if (app === "screenshot" || app === "screen recorder") return "󰹑";
        return appIcon.status === Image.Ready ? "" : "󰂚";
    }
    Image {
        id: appIcon
        y: 15; width: 26; height: 26
        visible: root.glyph === ""
        sourceSize: Qt.size(52, 52)
        fillMode: Image.PreserveAspectFit
        source: {
            const i = root.icon || root.first.iconPath || "";
            return i === "" ? "" : /^(file|image|https?):/.test(i) ? i : i.startsWith("/") ? "file://" + i : Quickshell.iconPath(i, true);
        }
    }
    NightIcon { y: 13; width: 26; height: 30; visible: root.glyph !== ""; text: root.glyph; color: Night.accent }

    Column {
        id: column
        x: 42; y: 13; width: parent.width - 42
        spacing: 12
        Repeater {
            model: root.open ? root.items : root.items.slice(0, 1)
            Item {
                id: one
                required property var modelData
                required property int index
                readonly property var acts: root.open || !root.more ? root.actionsOf(modelData) : []
                width: column.width - (root.more && index === 0 ? 34 : 0)
                height: text.implicitHeight
                MouseArea { anchors.fill: parent; enabled: root.open && root.more; cursorShape: Qt.PointingHandCursor; onClicked: root.enter(one.modelData) }
                Column {
                    id: text
                    width: parent.width
                    Item {
                        width: parent.width; height: title.implicitHeight
                        NightText { id: title; width: parent.width - when.implicitWidth - 10; text: root.plain(one.modelData.summary) || root.displayName; weight: Font.Medium }
                        NightText { id: when; anchors.right: parent.right; anchors.baseline: title.baseline; text: (one.index === 0 ? root.displayName + ", " : "") + root.ago(one.modelData.timestamp); font.pixelSize: 13; color: Night.sub }
                    }
                    NightText {
                        width: parent.width; visible: text !== ""
                        text: root.plain(one.modelData.body)
                        font.pixelSize: 14; color: Night.sub
                        wrapMode: Text.Wrap; maximumLineCount: root.open ? 12 : 2
                    }
                    Row {
                        visible: one.acts.length > 0
                        topPadding: 8; spacing: 6
                        Repeater {
                            model: one.acts.slice(0, 3)
                            NightButton { required property var modelData; implicitHeight: 32; solid: true; text: modelData.text; textSize: 13; onClicked: root.act(one.modelData, modelData.id) }
                        }
                    }
                }
            }
        }
    }
    Rectangle {
        anchors.right: parent.right; y: 14
        width: Math.max(26, n.implicitWidth + 14); height: 26; radius: 13
        visible: root.more
        color: Qt.rgba(1, 1, 1, 0.1)
        opacity: root.open ? 0 : 1; scale: root.open ? 0.6 : 1
        Behavior on opacity { NumberAnimation { duration: 250 } }
        Behavior on scale { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
        NightText { id: n; anchors.centerIn: parent; text: root.items.length; font.pixelSize: 13 }
    }
}
