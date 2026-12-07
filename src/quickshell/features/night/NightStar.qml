import QtQuick
import "../../"
import "."

// A four-pointed star with its light. `size` is the star, tip to tip.
ShaderEffect {
    id: root
    property real size: 14
    property bool lit: true              // with its light round it
    property color accent: lit ? Night.accent : Qt.alpha(Night.accent, 0)
    property real star: 1
    property real px: 1 / Math.max(1, width * scale)
    property real reach: size / width
    width: size * 2; height: width
    fragmentShader: Night.shaders + "glow.frag.qsb"
}
