import QtQuick
import "../../"
import "."

// A switch of the Moon Control Center: a small moon on its ring, first light rising in it as it turns on.
Item {
    id: root
    property var desk                    // NightSwitches
    required property int index
    readonly property bool on: desk.on(index)
    width: 46; height: 46

    ShaderEffect {
        anchors.fill: parent
        property vector2d size: Qt.vector2d(width, height)
        property color accent: Night.accent
        property vector2d sun: Qt.vector2d(0.5, 0.85)
        property real radius: 23
        property real plate: area.containsMouse ? 0.10 : 0.06
        property real rise: root.on ? 1 : 0
        Behavior on rise { NumberAnimation { duration: 850; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.out } }
        fragmentShader: Night.shaders + "face.frag.qsb"
        scale: area.pressed ? 0.94 : area.containsMouse ? 1.1 : 1
        Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
        NightIcon { anchors.fill: parent; text: root.desk.icons[root.index]; color: root.on ? "#ffffff" : area.containsMouse ? Night.text : Night.sub }
    }
    Column {
        id: words
        readonly property color ink: root.on || area.containsMouse ? Night.text : Night.sub
        anchors.right: parent.left; anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        NightText { anchors.right: parent.right; text: root.desk.names[root.index]; weight: Font.Medium; color: words.ink }
        NightText { anchors.right: parent.right; visible: text !== ""; width: Math.min(implicitWidth, 130); text: root.desk.note(root.index); font.pixelSize: 13; color: words.ink }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        anchors.leftMargin: -14 - words.width
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: (e) => { if (e.button === Qt.RightButton) root.desk.more(root.index); else root.desk.press(root.index); }
    }
}
