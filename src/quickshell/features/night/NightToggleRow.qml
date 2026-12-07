import QtQuick
import "../../"
import "."

NightRow {
    id: root
    used: 48
    Item {
        id: sw
        anchors.right: parent.right
        width: 48; height: 50
        readonly property bool on: root.src.checked
        Rectangle { x: 4; width: 40; height: 3; radius: 1.5; anchors.verticalCenter: parent.verticalCenter; color: Night.hair }
        Rectangle {
            x: 4; width: 40; height: 3; radius: 1.5; anchors.verticalCenter: parent.verticalCenter
            opacity: sw.on ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 300 } }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.alpha(Night.accent, 0) }
                GradientStop { position: 1; color: Night.accent }
            }
        }
        NightStar {
            size: 18
            lit: sw.on
            x: (sw.on ? 41 : 7) - width / 2; anchors.verticalCenter: parent.verticalCenter
            opacity: sw.on ? 1 : area.containsMouse ? 0.8 : 0.5
            scale: sw.on ? 1.1 : 0.6
            rotation: sw.on ? 90 : 0
            Behavior on x { NumberAnimation { duration: 450; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
            Behavior on scale { NumberAnimation { duration: 450; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
            Behavior on rotation { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 300 } }
        }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.src.toggled(!root.src.checked) }
}
