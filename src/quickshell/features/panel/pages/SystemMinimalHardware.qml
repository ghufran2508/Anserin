import QtQuick
import QtQuick.Layouts
import "../../../"
import "."

// Elevated Hardware Column (Memory / Processor / Graphics):
// - Glowing halo ring behind each real SystemMiniArc
// - Real static_bar.frag.qsb paired with a luminous energy tip beacon tracking the live fill fraction
ColumnLayout {
    id: hw
    required property var sys
    spacing: 8

    readonly property color cpuTint: sys.cAccent
    readonly property real sparkLevel: sys.perfProfile === 2 ? 1.18 : (sys.perfProfile === 0 ? 0.55 : 0.88)

    // ── 1. MEMORY ──
    ColumnLayout {
        Layout.fillWidth: true; Layout.fillHeight: true; spacing: 5
        RowLayout {
            Layout.fillWidth: true; Layout.fillHeight: false; spacing: 10
            Item {
                width: 40; height: 40
                Rectangle {
                    anchors.centerIn: parent; width: 42; height: 42; radius: 21
                    color: Qt.alpha(sys.cAccent2, sys.isLight ? 0.14 : 0.16)
                }
                SystemMiniArc { anchors.centerIn: parent; frac: sys.ramVal; col: sys.cAccent2 }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 1
                Text { text: "Memory"; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.DemiBold; color: ThemeBackend.subtext1 }
                Text { text: sys.f ? sys.f.ramSub : "—"; font.family: ThemeBackend.fontFamily; font.pixelSize: 13; font.weight: Font.Bold; color: ThemeBackend.text; elide: Text.ElideRight; Layout.fillWidth: true }
            }
        }
        Item {
            Layout.fillWidth: true; Layout.preferredHeight: 16; Layout.maximumHeight: 16
            ShaderEffect {
                anchors.fill: parent
                visible: sys.visible && sys.doorProg < 0.98
                property color accentColor: sys.cAccent2
                property color trackColor: sys.cSurf1
                property vector2d itemSize: Qt.vector2d(Math.max(1, width), Math.max(1, height))
                property real time: sys.vfxT
                property real fillFrac: sys.animRam
                property real intensity: hw.sparkLevel
                property real lightMode: sys.isLight ? 1.0 : 0.0
                fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/vfx/static_bar.frag.qsb"
            }
            // Soft glowing head beacon at bar tip
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, Math.min(parent.width - width, parent.width * sys.animRam - width * 0.5))
                width: 14; height: 14; radius: 7
                color: Qt.alpha(sys.cAccent2, sys.isLight ? 0.25 : 0.34)
            }
        }
    }

    Rectangle { Layout.fillWidth: true; height: 1; color: Qt.alpha(sys.cOutline, 0.7) }

    // ── 2. PROCESSOR ──
    ColumnLayout {
        Layout.fillWidth: true; Layout.fillHeight: true; spacing: 5
        RowLayout {
            Layout.fillWidth: true; Layout.fillHeight: false; spacing: 10
            Item {
                width: 40; height: 40
                Rectangle {
                    anchors.centerIn: parent; width: 42; height: 42; radius: 21
                    color: Qt.alpha(hw.cpuTint, sys.isLight ? 0.14 : 0.16)
                }
                SystemMiniArc { anchors.centerIn: parent; frac: sys.cpuVal; col: hw.cpuTint }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 1
                Text { text: "Processor"; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.DemiBold; color: ThemeBackend.subtext1 }
                Text { text: (sys.f && sys.f.cpuSubShort && sys.f.cpuSubShort !== "—") ? sys.f.cpuSubShort : ("CPU " + sys.cpuGhz.toFixed(2) + " GHz"); font.family: ThemeBackend.fontFamily; font.pixelSize: 13; font.weight: Font.Bold; color: ThemeBackend.text; elide: Text.ElideRight; Layout.fillWidth: true }
            }
        }
        Item {
            Layout.fillWidth: true; Layout.preferredHeight: 16; Layout.maximumHeight: 16
            ShaderEffect {
                anchors.fill: parent
                visible: sys.visible && sys.doorProg < 0.98
                property color accentColor: hw.cpuTint
                property color trackColor: sys.cSurf1
                property vector2d itemSize: Qt.vector2d(Math.max(1, width), Math.max(1, height))
                property real time: sys.vfxT + 1.9
                property real fillFrac: sys.animCpu
                property real intensity: hw.sparkLevel
                property real lightMode: sys.isLight ? 1.0 : 0.0
                fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/vfx/static_bar.frag.qsb"
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, Math.min(parent.width - width, parent.width * sys.animCpu - width * 0.5))
                width: 14; height: 14; radius: 7
                color: Qt.alpha(hw.cpuTint, sys.isLight ? 0.25 : 0.34)
            }
        }
    }

    Rectangle { Layout.fillWidth: true; height: 1; color: Qt.alpha(sys.cOutline, 0.7) }

    // ── 3. GRAPHICS ──
    ColumnLayout {
        Layout.fillWidth: true; Layout.fillHeight: true; spacing: 5
        RowLayout {
            Layout.fillWidth: true; Layout.fillHeight: false; spacing: 10
            Item {
                width: 40; height: 40
                Rectangle {
                    anchors.centerIn: parent; width: 42; height: 42; radius: 21
                    color: Qt.alpha(hw.cpuTint, sys.isLight ? 0.14 : 0.16)
                }
                SystemMiniArc { anchors.centerIn: parent; frac: sys.gpuVal; col: hw.cpuTint }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 1
                Text { text: "Graphics"; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.DemiBold; color: ThemeBackend.subtext1 }
                Text { text: sys.f ? String(sys.f.gpuName || "GPU").replace(/\(.*?\)|Corporation|Graphics/gi, "").replace(/\s+/g, " ").trim() : "GPU"; font.family: ThemeBackend.fontFamily; font.pixelSize: 13; font.weight: Font.Bold; color: ThemeBackend.text; elide: Text.ElideRight; Layout.fillWidth: true }
                Text { text: (sys.f ? sys.f.vramText : "Shared") + ", " + sys.gpuTemp + "°C"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; color: ThemeBackend.subtext0; elide: Text.ElideRight; Layout.fillWidth: true }
            }
        }
        Item {
            Layout.fillWidth: true; Layout.preferredHeight: 16; Layout.maximumHeight: 16
            ShaderEffect {
                anchors.fill: parent
                visible: sys.visible && sys.doorProg < 0.98
                property color accentColor: hw.cpuTint
                property color trackColor: sys.cSurf1
                property vector2d itemSize: Qt.vector2d(Math.max(1, width), Math.max(1, height))
                property real time: sys.vfxT + 3.7
                property real fillFrac: sys.animGpu
                property real intensity: hw.sparkLevel
                property real lightMode: sys.isLight ? 1.0 : 0.0
                fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/vfx/static_bar.frag.qsb"
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, Math.min(parent.width - width, parent.width * sys.animGpu - width * 0.5))
                width: 14; height: 14; radius: 7
                color: Qt.alpha(hw.cpuTint, sys.isLight ? 0.25 : 0.34)
            }
        }
    }
}
