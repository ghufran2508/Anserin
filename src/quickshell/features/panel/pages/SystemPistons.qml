import QtQuick
import "../../../"

// Elevated 8-Cylinder Precision CPU Engine (pure Qt Scene Graph, zero per-frame Canvas CPU cost):
// - Deep translucent cylinder sleeves with luminous top combustion glow that warms & intensifies with core load
// - Pulsing spark injector dot at top of each cylinder
// - Dual-specular machined piston head with compression rings + glowing crank journal
Item {
    id: eng
    required property var sys

    readonly property int n: 8
    readonly property real gap: 7
    readonly property real cylW: Math.max(6, (width - gap * (n - 1)) / n)
    readonly property real cylTop: 5
    readonly property real cylH: Math.max(24, height - 16)
    readonly property real crankY: cylTop + cylH + 5
    readonly property real pistonH: 19
    readonly property real travel: cylH - pistonH - 10

    // Glowing crank rail
    Rectangle {
        x: 4; y: eng.crankY - 1
        width: eng.width - 8; height: 2; radius: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.alpha(eng.sys.cAccent, 0.15) }
            GradientStop { position: 0.5; color: Qt.alpha(eng.sys.cAccent, 0.45) }
            GradientStop { position: 1.0; color: Qt.alpha(eng.sys.cAccent, 0.15) }
        }
    }

    Repeater {
        model: eng.n
        Item {
            id: cyl
            required property int index
            readonly property real v: Number(eng.sys.coreShown[index] || 0)
            readonly property color hot: v > 0.72 ? eng.sys.cRed : (v > 0.50 ? eng.sys.cPeach : eng.sys.cAccent)
            readonly property real pY: eng.cylTop + 5 + (1 - v) * eng.travel
            readonly property real strokePhase: eng.sys.vfxT * (3.2 + v * 7.5) + index * 1.15
            readonly property real crankOff: Math.sin(strokePhase) * 4.2
            readonly property real sparkGlow: Math.pow(Math.max(0.0, Math.sin(strokePhase)), 4.0) * (0.35 + v * 0.65)
            readonly property real cx: eng.cylW * 0.5

            x: index * (eng.cylW + eng.gap)
            width: eng.cylW
            height: eng.height

            // Machined glass cylinder sleeve
            Rectangle {
                y: eng.cylTop
                width: parent.width
                height: eng.cylH
                radius: 7
                color: Qt.alpha(ThemeBackend.crust, eng.sys.isLight ? 0.36 : 0.78)
                border.width: 1
                border.color: Qt.alpha(cyl.hot, 0.22 + cyl.v * 0.32)
            }

            // Injector cap + pulsing spark aura at cylinder head
            Rectangle {
                x: cyl.cx - 5; y: eng.cylTop - 2.5
                width: 10; height: 3.5; radius: 1.5
                color: Qt.alpha(cyl.hot, 0.65 + cyl.sparkGlow * 0.35)
            }
            Rectangle {
                x: cyl.cx - 8; y: eng.cylTop - 1
                width: 16; height: 14; radius: 7
                color: Qt.alpha(cyl.hot, (0.14 + cyl.sparkGlow * 0.36) * (eng.sys.isLight ? 0.7 : 1.0))
            }

            // Luminous combustion chamber gradient above piston
            Rectangle {
                x: 2; y: eng.cylTop + 2
                width: parent.width - 4
                height: Math.max(6, cyl.pY - eng.cylTop)
                radius: 5
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.alpha(cyl.hot, 0.28 + cyl.v * 0.50 + cyl.sparkGlow * 0.16) }
                    GradientStop { position: 0.55; color: Qt.alpha(cyl.hot, 0.12 + cyl.v * 0.26) }
                    GradientStop { position: 1.0; color: Qt.alpha(cyl.hot, 0.03 + cyl.v * 0.10) }
                }
            }

            // Connecting rod
            Rectangle {
                readonly property real x0: cyl.cx
                readonly property real y0: cyl.pY + eng.pistonH * 0.68
                readonly property real x1: cyl.cx + cyl.crankOff
                readonly property real y1: eng.crankY
                readonly property real len: Math.hypot(x1 - x0, y1 - y0)
                x: x0 - width * 0.5; y: y0
                width: 3.0; height: len; radius: 1.5
                transformOrigin: Item.Top
                rotation: -Math.atan2(x1 - x0, y1 - y0) * 180 / Math.PI
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.alpha(cyl.hot, 0.72) }
                    GradientStop { position: 1.0; color: Qt.alpha(ThemeBackend.subtext0, 0.55) }
                }
            }

            // Crank journal with soft accent halo
            Rectangle {
                x: cyl.cx + cyl.crankOff - 5; y: eng.crankY - 5
                width: 10; height: 10; radius: 5
                color: Qt.alpha(cyl.hot, 0.18)
            }
            Rectangle {
                x: cyl.cx + cyl.crankOff - 3; y: eng.crankY - 3
                width: 6; height: 6; radius: 3
                color: eng.sys.cSurf2
                border.width: 1.3
                border.color: Qt.alpha(cyl.hot, 0.90)
            }

            // Dual-sheen metallic piston head with top specular crown
            Rectangle {
                x: 2; y: cyl.pY
                width: parent.width - 4
                height: eng.pistonH
                radius: 4
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: eng.sys.cSurf2 }
                    GradientStop { position: 0.35; color: Qt.lighter(cyl.hot, eng.sys.isLight ? 1.05 : 1.18) }
                    GradientStop { position: 0.65; color: cyl.hot }
                    GradientStop { position: 1.0; color: eng.sys.cSurf2 }
                }
                // Crisp glowing crown rim
                Rectangle {
                    x: 2; y: 1; width: parent.width - 4; height: 1.5; radius: 0.75
                    color: Qt.rgba(1, 1, 1, eng.sys.isLight ? 0.55 : 0.65)
                }
                // Compression rings
                Rectangle { x: 1; y: 5; width: parent.width - 2; height: 1.4; color: Qt.alpha(ThemeBackend.base, 0.72) }
                Rectangle { x: 1; y: 8.5; width: parent.width - 2; height: 1.4; color: Qt.alpha(ThemeBackend.base, 0.72) }
                // Wrist pin
                Rectangle {
                    x: parent.width * 0.5 - 2.4; y: 13.5 - 2.4
                    width: 4.8; height: 4.8; radius: 2.4
                    color: ThemeBackend.base
                    border.width: 0.8
                    border.color: Qt.alpha(cyl.hot, 0.6)
                }
            }
        }
    }
}
