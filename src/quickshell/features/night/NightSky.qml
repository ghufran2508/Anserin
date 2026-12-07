import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../"
import "."

// The night window itself. It is drawn a few times a second, at a little over half size, and the picture kept in
// between: the smoke drifts too slowly for more to be seen. `calm` keeps the last picture while something else moves.
Item {
    id: root
    property bool running: visible
    property bool calm: false
    property real radius: 30
    property real seed: 2.3
    property real quality: 0.55
    readonly property real pad: 36
    readonly property real dots: { const w = QsWindow.window, m = w && w.screen ? Hyprland.monitorFor(w.screen) : null; return m && m.scale > 0 ? m.scale : 1; }

    ShaderEffect {
        id: sky
        anchors.fill: parent; anchors.margins: -root.pad
        property vector2d size: Qt.vector2d(width, height)
        property color accent: Night.accent
        property real time: 0
        property real pad: root.pad
        property real radius: root.radius
        property real seed: root.seed
        fragmentShader: Night.shaders + "sky.frag.qsb"
        onWidthChanged: shot.scheduleUpdate()
        onHeightChanged: shot.scheduleUpdate()
        onAccentChanged: shot.scheduleUpdate()
    }
    ShaderEffectSource {
        id: shot
        anchors.fill: sky
        sourceItem: sky
        hideSource: true
        live: false
        smooth: true
        textureSize: Qt.size(Math.max(1, Math.round(width * root.dots * root.quality)), Math.max(1, Math.round(height * root.dots * root.quality)))
    }
    Timer {
        interval: 280; repeat: true
        running: root.running && root.visible && !root.calm
        onTriggered: { sky.time += 0.28; shot.scheduleUpdate(); }
    }
    // an occasional shooting star across the open window's sky, behind the content
    Item {
        id: streak
        visible: opacity > 0
        opacity: 0
        width: 110; height: 2
        property real travel: 0
        rotation: 24
        Rectangle {
            x: streak.travel; width: parent.width; height: parent.height; radius: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0) }
                GradientStop { position: 0.7; color: Qt.alpha(Night.pale, 0.65) }
                GradientStop { position: 1; color: "#ffffff" }
            }
        }
        SequentialAnimation {
            id: shootAnim
            ParallelAnimation {
                NumberAnimation { target: streak; property: "travel"; from: 0; to: Math.max(120, root.width * 0.34); duration: 900; easing.type: Easing.InOutQuad }
                SequentialAnimation {
                    NumberAnimation { target: streak; property: "opacity"; from: 0; to: 0.9; duration: 280; easing.type: Easing.OutQuad }
                    NumberAnimation { target: streak; property: "opacity"; to: 0; duration: 620; easing.type: Easing.InQuad }
                }
            }
        }
    }
    Timer {
        id: shootTimer
        interval: 8500; repeat: true
        running: root.running && root.visible && !root.calm
        onTriggered: {
            interval = 7000 + Math.round(Math.random() * 11000);
            streak.x = root.width * (0.15 + Math.random() * 0.45);
            streak.y = 30 + Math.random() * Math.min(190, Math.max(40, root.height * 0.3));
            shootAnim.restart();
        }
    }
    onVisibleChanged: if (visible) shot.scheduleUpdate(); else shootAnim.stop()
}
