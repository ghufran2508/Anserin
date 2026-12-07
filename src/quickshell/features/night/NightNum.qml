import QtQuick
import "../../"
import "."

// Large figures or words, lit from below.
NightText {
    id: root
    property int size: 76
    font.pixelSize: size
    weight: Font.Medium
    height: size
    verticalAlignment: Text.AlignVCenter
    font.letterSpacing: -size * 0.04
    font.features: ({ "tnum": 1 })
    layer.enabled: visible
    layer.smooth: true
    layer.effect: ShaderEffect {
        property color accent: Night.accent
        fragmentShader: Night.shaders + "dawn.frag.qsb"
    }
}
