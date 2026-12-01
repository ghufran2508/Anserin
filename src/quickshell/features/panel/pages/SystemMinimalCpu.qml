import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../../"
import "../../../ui/expressive"
import "."

// System Minimal's CPU card (top left): load and clock, temperature, and one piston per core (SystemPistons) over a
// slow field that warms with load and heat (system_energy.frag).
Rectangle {
    id: cpuHero
    required property var sys
    radius: 20
    color: sys.cHero
    border.width: 1
    border.color: sys.cHeroEdge
    clip: true

    Rectangle { id: heroMask; anchors.fill: parent; radius: 20; visible: false; layer.enabled: true }

    // the field behind the pistons, warmer with load and heat
    ShaderEffect {
        anchors.fill: parent
        visible: sys.visible
        blending: true
        layer.enabled: visible
        layer.effect: MultiEffect { maskEnabled: true; maskSource: heroMask }
        fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/vfx/system_energy.frag.qsb"

        property vector2d itemSize: Qt.vector2d(Math.max(1, width), Math.max(1, height))
        property real time: sys.vfxT
        property real cpuLoad: sys.animCpu
        property real thermal: sys.thermalNorm
        property real isLight: sys.isLight ? 1.0 : 0.0
        property color accentColor: sys.cAccent
        property color warmColor: sys.cPeach
    }

    // Top specular glass highlight
    Rectangle {
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
        anchors.leftMargin: 18; anchors.rightMargin: 18; height: 1
        color: Qt.alpha(sys.cAccent, sys.isLight ? 0.45 : 0.55)
    }

    ColumnLayout {
        anchors.fill: parent; anchors.margins: 14; spacing: 8

        RowLayout {
            Layout.fillWidth: true; spacing: 8
            Column {
                spacing: 0
                Text { text: "CPU"; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.DemiBold; color: ThemeBackend.subtext1 }
                Row {
                    spacing: 8
                    Text {
                        id: cpuBig
                        text: Math.round(sys.animCpu * 100) + "%"
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: 32
                        font.weight: Font.Bold
                        color: ThemeBackend.text
                    }
                    Text {
                        anchors.baseline: cpuBig.baseline
                        text: sys.cpuGhz.toFixed(2) + " GHz"
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        color: sys.cAccent
                    }
                }
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                height: 24; width: tmpRow.implicitWidth + 16; radius: 12
                readonly property color tc: sys.cpuTemp > 68 ? sys.cRed : (sys.cpuTemp > 58 ? sys.cPeach : sys.cAccent)
                color: Qt.alpha(tc, 0.18)
                border.width: 1; border.color: Qt.alpha(tc, 0.40)
                Row {
                    id: tmpRow; anchors.centerIn: parent; spacing: 4
                    Text { text: "󰔏"; font.family: ThemeBackend.iconFont; font.pixelSize: 11; color: parent.parent.tc }
                    Text { text: sys.cpuTemp + "°C"; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: sys.cpuTemp > 68 ? sys.cRed : ThemeBackend.text }
                }
            }
        }

        SystemPistons {
            sys: cpuHero.sys
            Layout.fillWidth: true
            Layout.fillHeight: true
        }

        RowLayout {
            Layout.fillWidth: true; Layout.preferredHeight: 11; Layout.maximumHeight: 11; spacing: 7
            Repeater {
                model: 8
                Text {
                    required property int index
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: String(index + 1)
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: 8
                    font.weight: Font.Medium
                    color: ThemeBackend.subtext1
                }
            }
        }
    }
}
