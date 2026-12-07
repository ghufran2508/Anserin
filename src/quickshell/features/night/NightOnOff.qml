import QtQuick
import "../../"
import "."

// The star on its line that every switch of these looks is, larger and white, with its word before it.
Item {
    id: root
    property bool on: false
    property bool busy: false
    signal toggled()
    width: 122; height: 44
    onOnChanged: swell.play(on)
    Rectangle { x: -22; y: -6; width: 170; height: 56; radius: 28; color: Qt.rgba(3 / 255, 6 / 255, 9 / 255, 0.34) }
    NightText { width: 38; height: 44; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; text: root.on ? "On" : "Off"; font.pixelSize: 16; weight: Font.Medium; color: "#ffffff"; opacity: root.on || area.containsMouse ? 1 : 0.72 }
    Rectangle { x: 54; y: 20; width: 62; height: 4; radius: 2; color: Qt.rgba(1, 1, 1, 0.42) }
    Rectangle {
        x: 54; y: 20; width: 62; height: 4; radius: 2
        opacity: root.on ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 300 } }
        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.5) } GradientStop { position: 1; color: "#ffffff" } }
    }
    Item {
        id: knob
        width: 48; height: 48; y: -2
        x: (root.on ? 116 : 56) - 24
        Behavior on x { NumberAnimation { duration: 450; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
        NightStar {
            anchors.centerIn: parent
            size: 24
            lit: root.on
            opacity: root.busy ? 0.6 : root.on ? 1 : 0.85
            scale: root.on ? 1.3 : 0.75
            Behavior on scale { NumberAnimation { duration: 450; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
        }
    }
    NightSwell { id: swell; target: knob }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.toggled() }
}
