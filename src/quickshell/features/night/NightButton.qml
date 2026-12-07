import QtQuick
import "../../"
import "."

// A word or an icon to press, with no plate until the pointer is on it. `solid` gives it one; `on` marks the chosen one.
Item {
    id: root
    property string text: ""
    property string icon: ""
    property bool solid: false
    property bool on: false
    property int textSize: 14
    property bool plain: false           // a word of a row of them: no plate when chosen
    property real hug: 13                // room either side of the word
    readonly property bool hovered: area.containsMouse
    signal clicked()
    implicitWidth: row.implicitWidth + hug * 2
    implicitHeight: 38
    width: implicitWidth; height: implicitHeight
    opacity: enabled ? 1 : 0.35

    Rectangle {
        anchors.fill: parent; radius: height / 2
        color: root.solid && root.hovered ? Night.text : Qt.rgba(1, 1, 1, (root.on && !root.plain) || root.solid ? 0.10 : root.hovered && root.text === "" ? 0.08 : 0)
        Behavior on color { ColorAnimation { duration: 200 } }
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
        scale: area.pressed ? 0.94 : 1
        Behavior on scale { NumberAnimation { duration: 150 } }
        NightIcon {
            visible: root.icon !== ""; anchors.verticalCenter: parent.verticalCenter
            text: root.icon; font.pixelSize: root.text === "" ? 20 : 17
            color: root.solid && root.hovered ? Night.ink : root.on || root.hovered ? Night.text : Night.sub
        }
        NightText {
            visible: root.text !== ""; anchors.verticalCenter: parent.verticalCenter
            text: root.text; font.pixelSize: root.textSize
            color: root.plain && root.on ? Night.accent : root.solid ? (root.hovered ? Night.ink : Night.text) : root.on || root.hovered ? Night.text : Night.sub
            Behavior on color { ColorAnimation { duration: 200 } }
        }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: (e) => { Night.burst(area, e.x, e.y, 6, 90, 5); root.clicked(); } }
}
