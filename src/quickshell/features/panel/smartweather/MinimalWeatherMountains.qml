import QtQuick

// Minimal Weather's mountain ranges and pine forest, drawn in front of the sky, the Sun/Moon and their rays. All of
// the light lives in shaders/mountain_cinematic.frag (blue haze on the far ranges, warm light on the slopes facing the
// Sun or Moon and cool shadow on the others, a rim along the crests, glowing valley mist, moonlight). Its crests are
// the shared skyline in shaders/ridge_common.glsl, so the sky shaders hide the Sun or Moon exactly behind them.
// The shader only redraws when one of its inputs changes.
ShaderEffect {
    property real vfxTime: 0
    property real daylight: 1.0
    property real golden: 0.0
    property real sunWeight: 1.0
    property real bodyNormX: 0.5
    property real bodyNormY: 0.3
    property real bodyVis: 1.0
    property real mistAmt: 0.2
    property real weatherDim: 1.0       // 1 clear .. 0.18 heavy storm
    property real lightPower: 1.0       // the Sun 1, the Moon by its lit fraction
    property color skyMid: "#488fd0"
    property color skyLow: "#a6d0eb"
    property color groundCol: "#0b1420"
    property color bodyCol: "#fff2cc"

    readonly property vector2d itemSize: Qt.vector2d(Math.max(1, width), Math.max(1, height))
    readonly property vector2d bodyPos: Qt.vector2d(bodyNormX, bodyNormY)

    blending: true
    fragmentShader: Qt.resolvedUrl("shaders/mountain_cinematic.frag.qsb")
}
