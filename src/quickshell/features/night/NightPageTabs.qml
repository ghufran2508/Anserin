import QtQuick
import "../../"
import "."

// The words a page's lower part is chosen with; the line runs under the one in use.
Row {
    id: root
    property var names: []
    property int current: 0
    signal picked(int index)
    spacing: 22
    height: 40
    Repeater {
        model: root.names
        Item {
            id: tab
            required property string modelData
            required property int index
            readonly property bool on: index === root.current
            width: label.implicitWidth; height: 40
            NightText { id: label; anchors.verticalCenter: parent.verticalCenter; text: tab.modelData; color: tab.on || area.containsMouse ? Night.text : Night.sub; Behavior on color { ColorAnimation { duration: 200 } } }
            Rectangle {
                y: 33; width: parent.width; height: 2; radius: 1
                color: Night.accent
                transform: Scale { xScale: tab.on ? 1 : 0; Behavior on xScale { NumberAnimation { duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.out } } }
            }
            MouseArea {
                id: area
                anchors.fill: parent; anchors.leftMargin: -10; anchors.rightMargin: -10
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: if (!tab.on) { root.picked(tab.index); Sounds.playSfx("reusables/iconbutton/click.wav"); }
            }
        }
    }
}
