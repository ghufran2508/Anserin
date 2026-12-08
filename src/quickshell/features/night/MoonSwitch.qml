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
    property bool ready: false
    Component.onCompleted: Qt.callLater(() => root.ready = true)
    onOnChanged: {
        if (!ready || !visible) return;
        if (on) {
            Night.burst(face, 23, 23, 9, 130, 7);
            Night.ring(face, 23, 23, 42, 14);
            if (index === 2) planeFly.restart(); else swell.play(true);
        } else {
            Night.gather(face, 23, 23, 8, 30);
            swell.play(false);
        }
    }

    ShaderEffect {
        id: face
        anchors.fill: parent
        property vector2d size: Qt.vector2d(width, height)
        property color accent: Night.accent
        property vector2d sun: Qt.vector2d(0.5, 0.85)
        property real radius: 23
        property real plate: area.containsMouse ? 0.10 : 0.06
        property real rise: root.on ? 1 : 0
        property real borderAmt: 0
        Behavior on rise { NumberAnimation { duration: 850; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.out } }
        fragmentShader: Night.shaders + "face.frag.qsb"
        scale: area.pressed ? 0.94 : area.containsMouse ? 1.1 : 1
        Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
        Item {
            id: icWrap
            anchors.fill: parent
            property real fx: 0
            property real fy: 0
            transform: Translate { x: icWrap.fx; y: icWrap.fy }
            NightIcon { id: ic; anchors.fill: parent; text: root.desk.icons[root.index]; color: root.on ? "#ffffff" : area.containsMouse ? Night.text : Night.sub }
        }
        NightSwell { id: swell; target: ic }
        SequentialAnimation {
            id: planeFly
            ParallelAnimation {
                NumberAnimation { target: icWrap; property: "fx"; from: 0; to: 26; duration: 320; easing.type: Easing.InOutQuad }
                NumberAnimation { target: icWrap; property: "fy"; from: 0; to: -26; duration: 320; easing.type: Easing.InOutQuad }
                NumberAnimation { target: icWrap; property: "opacity"; from: 1; to: 0; duration: 320 }
            }
            ScriptAction { script: { icWrap.fx = -26; icWrap.fy = 26; } }
            ParallelAnimation {
                NumberAnimation { target: icWrap; property: "fx"; to: 0; duration: 380; easing.type: Easing.OutQuad }
                NumberAnimation { target: icWrap; property: "fy"; to: 0; duration: 380; easing.type: Easing.OutQuad }
                NumberAnimation { target: icWrap; property: "opacity"; to: 1; duration: 380 }
            }
        }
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
