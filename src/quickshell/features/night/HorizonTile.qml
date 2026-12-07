import QtQuick
import "../../"
import "."

// A switch of the Horizon Control Center: a wide one with its name on it, or a round one with its name below.
Item {
    id: root
    property string icon: ""
    property string name: ""
    property string note: ""
    property bool on: false
    property bool wide: false
    signal clicked()
    signal rightClicked()
    implicitHeight: wide ? 80 : 76

    ShaderEffect {
        id: face
        width: root.wide ? parent.width : 54; height: root.wide ? 80 : 54
        anchors.horizontalCenter: parent.horizontalCenter
        property vector2d size: Qt.vector2d(width, height)
        property color accent: Night.accent
        property vector2d sun: root.wide ? Qt.vector2d(0.76, 0.68) : Qt.vector2d(0.5, 0.85)
        property real radius: root.wide ? 22 : 27
        property real plate: area.containsMouse ? 0.08 : 0.05
        property real rise: root.on ? 1 : 0
        Behavior on rise { NumberAnimation { duration: 850; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.out } }
        Behavior on plate { NumberAnimation { duration: 200 } }
        fragmentShader: Night.shaders + "face.frag.qsb"
        scale: area.pressed ? 0.94 : area.containsMouse ? (root.wide ? 1.02 : 1.07) : 1
        Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }

        NightIcon {
            x: root.wide ? 18 : 0; width: root.wide ? implicitWidth : parent.width; height: parent.height
            text: root.icon
            color: root.on ? "#ffffff" : area.containsMouse ? Night.text : Night.sub
        }
        Column {
            visible: root.wide
            x: 56; width: parent.width - x - 12
            anchors.verticalCenter: parent.verticalCenter
            NightText { width: parent.width; text: root.name; weight: Font.Medium; color: root.on || area.containsMouse ? Night.text : Night.sub; style: Text.Raised; styleColor: Qt.rgba(0.02, 0.03, 0.05, 0.45) }
            NightText { width: parent.width; text: root.note; font.pixelSize: 13; color: root.on ? Night.text : Night.sub; style: Text.Raised; styleColor: Qt.rgba(0.02, 0.03, 0.05, 0.45) }
        }
    }
    NightText {
        visible: !root.wide
        y: 61; width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: root.on && root.note !== "" ? root.note : root.name
        font.pixelSize: 12
        color: root.on && root.note !== "" ? Night.accent : root.on || area.containsMouse ? Night.text : Night.sub
        Behavior on color { ColorAnimation { duration: 250 } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: (e) => { if (e.button === Qt.RightButton) root.rightClicked(); else root.clicked(); }
    }
}
