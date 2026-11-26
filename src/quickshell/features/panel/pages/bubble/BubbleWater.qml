import QtQuick
import "../../../../"

// Water fill with rolling shader waves for BubbleMonitor CPU core bars.
ShaderEffect {
    id: water
    property var pageRef
    property real level: 0
    property bool moving: true
    property int period: 2600
    property real radius: 6
    property real fillLevel: Math.max(0.04, Math.min(1, level))
    Behavior on fillLevel { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
    property real waveAmp: fillLevel < 0.99 ? 1.6 + 1.4 * Math.sin(fillLevel * Math.PI) : 0
    property vector2d itemSize: Qt.vector2d(width, height)
    property real phase: 0
    NumberAnimation on phase { running: water.visible && water.moving; loops: Animation.Infinite; from: 0; to: Math.PI * 2; duration: water.period }
    property color color1: Qt.lighter(pageRef ? pageRef.fgAccent : ThemeBackend.mauve, 1.15)
    property color color2: pageRef ? pageRef.fgAccent : ThemeBackend.mauve
    property color backColor: Qt.alpha(pageRef ? pageRef.fgAccent : ThemeBackend.mauve, 0.35)
    fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/fluid/level_wave.frag.qsb"
}
