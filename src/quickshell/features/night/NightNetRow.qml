import QtQuick
import "../../"
import "."

// One network or device in the Network page's list: a star as bright as its signal. Asked for a password, it opens for it.
Item {
    id: row
    property var it: null                // NetworkStore's entry
    property bool bt: false
    property bool asking: false
    property bool gone: false            // its star is on its way to the lights
    property string wrong: ""
    readonly property bool typing: asking && pass.activeFocus
    readonly property Item star: spark
    signal picked()
    signal joined(string password)
    signal dropped()
    readonly property real sig: it ? it.sig / 100 : 0
    height: asking ? 78 : 50
    Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.out } }
    clip: height !== 50 && !asking
    onAskingChanged: if (asking) { pass.text = ""; pass.forceActiveFocus(); } else pass.focus = false

    Rectangle { anchors.fill: parent; radius: 16; color: Qt.rgba(1, 1, 1, row.asking ? 0.05 : area.containsMouse ? 0.06 : 0); Behavior on color { ColorAnimation { duration: 150 } } }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: row.picked() }
    NightStar {
        id: spark
        size: 22
        x: 26 - width / 2; y: 25 - height / 2
        opacity: row.gone ? 0 : 0.35 + row.sig * 0.65
        scale: area.containsMouse ? 0.6 + row.sig * 0.75 : 0.42 + row.sig * 0.68
        Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
        Behavior on opacity { enabled: !row.gone; NumberAnimation { duration: 300 } }
    }
    NightText { x: 54; y: 25 - height / 2; width: (row.asking ? 116 : row.width - 78 - more.width) ; text: row.it ? row.it.name : ""; font.pixelSize: 16; weight: Font.Medium }
    Item {
        id: more
        visible: !row.asking
        width: Math.max(words.visible ? words.implicitWidth : 0, lock.visible ? 18 : 0); height: 50
        anchors.right: parent.right; anchors.rightMargin: 12
        readonly property bool locked: Boolean(!row.bt && row.it && row.it.locked && !row.it.saved)
        NightIcon { id: lock; visible: more.locked; anchors.centerIn: parent; text: "\u{F033E}"; font.pixelSize: 16 }
        NightText {
            id: words
            visible: !more.locked
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: 13; color: Night.sub
            text: !row.it ? "" : row.bt ? (row.it.connected ? "Connected" : row.it.battery >= 0 ? row.it.battery + "% battery" : row.it.paired ? "Paired" : "New") : row.it.saved ? "Saved" : "Open"
        }
    }
    Item {
        visible: row.asking
        x: 182; y: 5; width: row.width - x - 12; height: 68
        TextInput {
            id: pass
            width: parent.width - join.width - 12; height: 40
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            echoMode: TextInput.Password
            font.family: Night.font; font.pixelSize: 15
            color: Night.text
            selectionColor: Qt.alpha(Night.accent, 0.4)
            onAccepted: row.joined(text)
            Keys.onEscapePressed: row.dropped()
            NightText { anchors.verticalCenter: parent.verticalCenter; visible: pass.text === ""; text: "Password"; color: Night.dim }
        }
        Rectangle { y: 39; width: pass.width; height: 1; color: pass.activeFocus ? Night.accent : Night.hair }
        Rectangle {
            id: join
            anchors.right: parent.right; y: 2; width: 62; height: 36; radius: 18
            color: Night.text
            NightText { anchors.centerIn: parent; text: "Join"; font.pixelSize: 14; weight: Font.DemiBold; color: Night.ink }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: row.joined(pass.text) }
        }
        NightText { y: 44; width: parent.width; text: row.wrong; font.pixelSize: 13; color: "#ffb4a6" }
    }
}
