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
        property bool ready: false
        Component.onCompleted: Qt.callLater(() => sw.ready = true)
        onOnChanged: if (ready && visible) { swell.play(on); sparkWait.restart(); }
        onVisibleChanged: if (!visible) sparkWait.stop()
        Timer {
            id: sparkWait
            interval: 190
            onTriggered: if (sw.visible) {
                if (sw.on) Night.burst(knob, knob.width / 2, knob.height / 2, 7, 90, 6);
                else Night.gather(knob, knob.width / 2, knob.height / 2, 6, 20);
            }
        }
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
        Item {
            id: knob
            width: 32; height: 32
            x: (sw.on ? 41 : 7) - width / 2; anchors.verticalCenter: parent.verticalCenter
            Behavior on x { NumberAnimation { duration: 450; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
            NightStar {
                anchors.centerIn: parent
                size: 18
                lit: sw.on
                opacity: sw.on ? 1 : area.containsMouse ? 0.8 : 0.5
                scale: sw.on ? 1.1 : 0.6
                Behavior on scale { NumberAnimation { duration: 450; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
                Behavior on opacity { NumberAnimation { duration: 300 } }
            }
        }
        NightSwell { id: swell; target: knob }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.src.toggled(!root.src.checked) }
}
