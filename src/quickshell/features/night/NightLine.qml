import QtQuick
import "../../"
import "."

// A fact: its name, its value, and (with `part`, 0..1) how much of it is in use.
Item {
    id: root
    property string name: ""
    property string value: ""
    property real part: -1
    property string mid: ""              // a word between them
    property bool glides: false          // its part already moves smoothly
    width: parent ? parent.width : 0
    height: part >= 0 ? 48 : 40
    NightText { anchors.verticalCenter: parent.verticalCenter; width: root.mid === "" ? parent.width * 0.5 : 110; text: root.name; color: root.mid === "" ? Night.sub : Night.text }
    NightText { visible: root.mid !== ""; x: 110; width: parent.width - 220; anchors.verticalCenter: parent.verticalCenter; text: root.mid; color: Night.sub }
    NightText { anchors.right: parent.right; width: root.mid === "" ? parent.width * 0.55 : 110; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: root.value; weight: Font.Medium }
    Rectangle {
        visible: root.part >= 0
        anchors.bottom: parent.bottom
        width: parent.width; height: 2; radius: 1; color: Night.hair
        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, root.part)); height: 2; radius: 1
            Behavior on width { enabled: !root.glides; NumberAnimation { duration: 900; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.out } }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.alpha(Night.accent, 0.2) }
                GradientStop { position: 1; color: Night.accent }
            }
        }
    }
}
