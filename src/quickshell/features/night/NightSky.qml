import QtQuick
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
    readonly property real pad: 36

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
        textureSize: Qt.size(Math.max(1, Math.round(width * 0.8)), Math.max(1, Math.round(height * 0.8)))
    }
    Timer {
        interval: 140; repeat: true
        running: root.running && root.visible && !root.calm
        onTriggered: { sky.time += 0.14; shot.scheduleUpdate(); }
    }
    onVisibleChanged: if (visible) shot.scheduleUpdate()
}
