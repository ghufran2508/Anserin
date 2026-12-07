import QtQuick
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
        textureSize: Qt.size(Math.max(1, Math.round(width * 0.5)), Math.max(1, Math.round(height * 0.5)))
    }
    Timer {
        interval: 220; repeat: true
        running: root.running && root.visible && !root.calm
        onTriggered: { sky.time += 0.22; shot.scheduleUpdate(); root.ticked(sky.time); }
    }
    onVisibleChanged: if (visible) shot.scheduleUpdate()
}
