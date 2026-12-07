import QtQuick
import Quickshell.Io
import "../../"
import "../panel/pages" as Pages
import "."

// The User page in the night looks: a greeting, and the ways to leave. Those that end the session are held, not clicked.
Column {
    id: page
    property var hub
    property bool active: false
    property date now: new Date()
    property string up: ""
    property string hint: ""
    readonly property string greeting: {
        const h = now.getHours();
        return h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 17 ? "Good afternoon" : h < 22 ? "Good evening" : "Good night";
    }
    function read() { now = new Date(); uptime.reload(); }
    onActiveChanged: if (active) read(); else hint = ""
    Component.onCompleted: read()
    Timer { interval: 30000; repeat: true; running: page.active; onTriggered: page.read() }
    FileView {
        id: uptime
        path: "/proc/uptime"
        onLoaded: {
            const sec = parseFloat(text().split(" ")[0]) || 0, d = Math.floor(sec / 86400), h = Math.floor(sec % 86400 / 3600), m = Math.floor(sec % 3600 / 60);
            const many = (n, w) => n + " " + w + (n === 1 ? "" : "s");
            page.up = d > 0 ? many(d, "day") + " " + many(h, "hour") : h > 0 ? many(h, "hour") + " " + many(m, "minute") : many(m, "minute");
        }
    }
    Pages.PowerActions { id: power }

    NightRise {
        height: 136
        NightNum { width: parent.width; size: page.greeting.length > 12 ? 54 : 62; text: page.greeting + ","; height: 68 }
        NightNum { y: 64; width: parent.width; size: page.greeting.length > 12 ? 54 : 62; text: SystemInfo.username; height: 72 }
    }
    NightRise {
        turn: 1; height: 26
        NightText { width: parent.width; text: page.hint !== "" ? page.hint : Qt.formatDate(page.now, "dddd, MMMM d") + ". Up " + page.up + "."; color: page.hint !== "" ? Night.accent : Night.sub }
    }
    Item { width: 1; height: 48 }
    NightRise {
        turn: 2; height: 96
        Row {
            width: parent.width
            spacing: (width - 5 * 76) / 4
            Repeater {
                model: power.list
                Item {
                    id: act
                    required property var modelData
                    property real held: 0
                    width: 76; height: 96
                    Rectangle {
                        id: ring
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: area.containsMouse ? 0 : 4
                        width: 58; height: 58; radius: 29
                        color: "transparent"
                        border.width: 1; border.color: area.containsMouse ? Night.accent : Night.hair
                        Behavior on y { NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
                        Behavior on border.color { ColorAnimation { duration: 200 } }
                        Rectangle { anchors.centerIn: parent; width: 58 * act.held; height: width; radius: width / 2; color: Qt.alpha(Night.accent, 0.45) }
                        NightIcon { anchors.centerIn: parent; text: act.modelData.icon; font.pixelSize: 22; color: area.containsMouse ? Night.text : Night.sub }
                    }
                    NightText { anchors.bottom: parent.bottom; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: act.modelData.name; font.pixelSize: 13; color: area.containsMouse ? Night.text : Night.sub }
                    NumberAnimation { id: hold; target: act; property: "held"; to: 1; duration: 1100; onFinished: { act.held = 0; power.run(act.modelData.id); } }
                    NumberAnimation { id: ease; target: act; property: "held"; to: 0; duration: 250; easing.type: Easing.OutCubic }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: page.hint = act.modelData.danger ? "Hold to " + act.modelData.name.toLowerCase() : ""
                        onExited: { page.hint = ""; drop(); }
                        onPressed: if (act.modelData.danger) { ease.stop(); hold.start(); }
                        onReleased: drop()
                        onCanceled: drop()
                        onClicked: if (!act.modelData.danger) power.run(act.modelData.id)
                        function drop() { if (hold.running) { hold.stop(); ease.start(); } }
                    }
                    Connections { target: page; function onActiveChanged() { hold.stop(); act.held = 0; } }
                }
            }
        }
    }
}
