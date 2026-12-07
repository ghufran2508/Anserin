import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../"
import "."

// The night over the whole screen, behind the looks without a window. Drawn at half size a few times a second, and the
// picture kept in between; `calm` keeps it while something else moves. `ticked` lets what drifts with it draw then too.
Item {
    id: root
    property string edge: "left"
    property bool ends: false            // it ends part of the way across, and the desktop shows past it
    property bool running: visible
    property bool calm: false
    signal ticked(real seconds)
    readonly property real dots: { const w = QsWindow.window, m = w && w.screen ? Hyprland.monitorFor(w.screen) : null; return m && m.scale > 0 ? m.scale : 1; }

    // past the screen on every side: the panel comes in a little smaller and grows
    ShaderEffect {
        id: sky
        anchors.fill: parent; anchors.margins: -pad
        property real pad: 40
        property vector2d size: Qt.vector2d(width, height)
        property color accent: Night.accent
        property real time: 0
        property real fade: root.ends ? 1 : 0
        property real flip: root.edge === "right" ? 1 : 0
        fragmentShader: Night.shaders + "veil.frag.qsb"
        onSizeChanged: shot.scheduleUpdate()
        onAccentChanged: shot.scheduleUpdate()
    }
    ShaderEffectSource {
        id: shot
        anchors.fill: sky
        sourceItem: sky
        hideSource: true
        live: false
        smooth: true
        textureSize: Qt.size(Math.max(1, Math.round(width * root.dots * 0.45)), Math.max(1, Math.round(height * root.dots * 0.45)))
    }
    Timer {
        interval: 250; repeat: true
        running: root.running && root.visible && !root.calm
        onTriggered: { sky.time += 0.25; shot.scheduleUpdate(); root.ticked(sky.time); }
    }
    Item {
        id: streak
        visible: opacity > 0
        opacity: 0
        width: 120; height: 2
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
                NumberAnimation { target: streak; property: "travel"; from: 0; to: 360; duration: 900; easing.type: Easing.InOutQuad }
                SequentialAnimation {
                    NumberAnimation { target: streak; property: "opacity"; from: 0; to: 0.85; duration: 280; easing.type: Easing.OutQuad }
                    NumberAnimation { target: streak; property: "opacity"; to: 0; duration: 620; easing.type: Easing.InQuad }
                }
            }
        }
    }
    Timer {
        interval: 9000; repeat: true
        running: root.running && root.visible && !root.calm
        onTriggered: {
            interval = 7000 + Math.round(Math.random() * 11000);
            streak.x = root.width * (0.15 + Math.random() * 0.45);
            streak.y = 30 + Math.random() * Math.min(260, Math.max(40, root.height * 0.35));
            shootAnim.restart();
        }
    }
    onVisibleChanged: if (visible) shot.scheduleUpdate(); else shootAnim.stop()
}
