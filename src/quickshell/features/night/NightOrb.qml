import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../"
import "."

// A ball in the sky, the part of it that is on the screen: `name` is its shader ("planet" or "moon"). It is drawn again
// only when something about it changes.
Item {
    id: root
    property string name: "planet"
    property point centre
    property real radius: 300
    property real turn: 0
    property real level: 1
    property real time: 0
    readonly property real dots: { const w = QsWindow.window, m = w && w.screen ? Hyprland.monitorFor(w.screen) : null; return m && m.scale > 0 ? m.scale : 1; }

    ShaderEffect {
        id: ball
        anchors.fill: parent
        property vector2d size: Qt.vector2d(width, height)
        property vector2d centre: Qt.vector2d(root.centre.x, root.centre.y)
        property color accent: Night.accent
        property real radius: root.radius
        property real turn: root.turn
        property real level: root.level
        property real time: root.time
        fragmentShader: Night.shaders + root.name + ".frag.qsb"
        onSizeChanged: shot.scheduleUpdate()
        onCentreChanged: shot.scheduleUpdate()
        onAccentChanged: shot.scheduleUpdate()
        onTurnChanged: shot.scheduleUpdate()
        onLevelChanged: shot.scheduleUpdate()
        onTimeChanged: shot.scheduleUpdate()
    }
    ShaderEffectSource {
        id: shot
        anchors.fill: parent
        sourceItem: ball
        hideSource: true
        live: false
        smooth: true
        textureSize: Qt.size(Math.max(1, Math.round(width * root.dots)), Math.max(1, Math.round(height * root.dots)))
    }
    onVisibleChanged: if (visible) shot.scheduleUpdate()
}
