import QtQuick
import QtQuick.Layouts
import "../../../"
import "../../../ui/expressive"

// 10-Band Liquid Mercury GPU-Shader Equalizer Stage (Dark / Light / Liquid Glass adaptive)
Item {
    id: eqStage
    property var st: null

    property int activeBand: -1
    readonly property real pL: 24
    readonly property real pR: 6
    readonly property real pT: 16
    readonly property real pB: 22
    readonly property real pW: Math.max(10, width - pL - pR)
    readonly property real pH: Math.max(10, height - pT - pB)
    readonly property real zY: pT + pH * 0.5
    function bx(i) { return pL + (pW / 10.0) * (i + 0.5); }
    function by(db) { return zY - (db / 12.0) * (pH * 0.43); }

    Text { x: 0; y: eqStage.pT - 5; text: "+12"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Light; color: eqStage.st ? eqStage.st.inkMuted : ThemeBackend.subtext0 }
    Text { x: 4; y: eqStage.zY - 5; text: "0";   font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Light; color: eqStage.st ? eqStage.st.inkMuted : ThemeBackend.subtext0 }
    Text { x: 0; y: eqStage.pT + eqStage.pH - 6; text: "-12"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Light; color: eqStage.st ? eqStage.st.inkMuted : ThemeBackend.subtext0 }

    // Compiled Qt 6 GPU Fragment Shader (Liquid Mercury + Light Mode + Live Bass Shimmer + Ball-Impact Cascade)
    ShaderEffect {
        id: eqShader
        anchors.fill: parent
        visible: eqStage.st ? (eqStage.st.active && eqStage.st.eqOpen && eqStage.visible) : false
        blending: true
        fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/vfx/smart_eq_vfx_pro.frag.qsb"

        property vector2d itemSize: Qt.vector2d(width, height)
        property real time: eqStage.st ? eqStage.st.shaderTime : 0
        property real playing: (eqStage.st && eqStage.st.playing) ? 1.0 : 0.0
        property real activeBand: eqStage.activeBand
        property real dragPulse: eqStage.st ? eqStage.st.eq.dragPulse : 0
        property real cascadeProgress: eqStage.st ? eqStage.st.eq.cascadeProgress : 0
        property real cascadeFade: eqStage.st ? eqStage.st.eq.cascadeFade : 0
        property real cascadeActive: (eqStage.st && eqStage.st.eq.cascadeActive) ? 1.0 : 0.0
        property real showGhost: (eqStage.st && (eqStage.st.eq.pending || eqStage.st.eq.cascadeActive)) ? 1.0 : 0.0
        property real isLight: (eqStage.st && eqStage.st.isLight) ? 1.0 : 0.0
        property real bassEnergy: eqStage.st ? eqStage.st.bassEnergy : 0.0
        property color accentColor: eqStage.st ? eqStage.st.accent : ThemeBackend.mauve
        property vector4d bands0:  eqStage.st ? Qt.vector4d(eqStage.st.eq.shown[0], eqStage.st.eq.shown[1], eqStage.st.eq.shown[2], eqStage.st.eq.shown[3]) : Qt.vector4d(0,0,0,0)
        property vector4d bands1:  eqStage.st ? Qt.vector4d(eqStage.st.eq.shown[4], eqStage.st.eq.shown[5], eqStage.st.eq.shown[6], eqStage.st.eq.shown[7]) : Qt.vector4d(0,0,0,0)
        property vector4d bands2:  eqStage.st ? Qt.vector4d(eqStage.st.eq.shown[8], eqStage.st.eq.shown[9], eqStage.pL, eqStage.pR) : Qt.vector4d(0,0,eqStage.pL,eqStage.pR)
        property vector4d target0: eqStage.st ? Qt.vector4d(eqStage.st.eq.gains[0], eqStage.st.eq.gains[1], eqStage.st.eq.gains[2], eqStage.st.eq.gains[3]) : Qt.vector4d(0,0,0,0)
        property vector4d target1: eqStage.st ? Qt.vector4d(eqStage.st.eq.gains[4], eqStage.st.eq.gains[5], eqStage.st.eq.gains[6], eqStage.st.eq.gains[7]) : Qt.vector4d(0,0,0,0)
        property vector4d target2: eqStage.st ? Qt.vector4d(eqStage.st.eq.gains[8], eqStage.st.eq.gains[9], eqStage.pT, eqStage.pB) : Qt.vector4d(0,0,eqStage.pT,eqStage.pB)
        property vector4d start0:  eqStage.st ? Qt.vector4d(eqStage.st.eq.cascadeStart[0], eqStage.st.eq.cascadeStart[1], eqStage.st.eq.cascadeStart[2], eqStage.st.eq.cascadeStart[3]) : Qt.vector4d(0,0,0,0)
        property vector4d start1:  eqStage.st ? Qt.vector4d(eqStage.st.eq.cascadeStart[4], eqStage.st.eq.cascadeStart[5], eqStage.st.eq.cascadeStart[6], eqStage.st.eq.cascadeStart[7]) : Qt.vector4d(0,0,0,0)
        property vector4d start2:  eqStage.st ? Qt.vector4d(eqStage.st.eq.cascadeStart[8], eqStage.st.eq.cascadeStart[9], eqStage.st.eq.rippleBand, eqStage.st.eq.rippleAge) : Qt.vector4d(0,0,-1,0)
    }

    // Floating dB readout pill above dragged band
    Rectangle {
        visible: Boolean(eqStage.st && eqStage.st.eq.dragging && eqStage.activeBand >= 0)
        x: eqStage.activeBand >= 0 ? Math.max(eqStage.pL, Math.min(eqStage.width - width, eqStage.bx(eqStage.activeBand) - width * 0.5)) : 0
        y: (eqStage.activeBand >= 0 && eqStage.st) ? Math.max(0, eqStage.by(eqStage.st.eq.gains[eqStage.activeBand]) - 30) : 0
        height: 20; width: dbTxt.implicitWidth + 12; radius: 10
        color: eqStage.st ? eqStage.st.accent : ThemeBackend.mauve
        Text {
            id: dbTxt; anchors.centerIn: parent
            readonly property int val: (eqStage.activeBand >= 0 && eqStage.st) ? Math.round(eqStage.st.eq.gains[eqStage.activeBand]) : 0
            text: (val > 0 ? "+" : "") + val + " dB"
            font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.bold: true
            color: eqStage.st ? eqStage.st.onAccent : ThemeBackend.crust
        }
    }

    // Frequency labels (31 .. 16k)
    Repeater {
        model: eqStage.st ? eqStage.st.eq.freqLabels : []
        Text {
            required property var modelData; required property int index
            x: eqStage.bx(index) - width * 0.5
            y: eqStage.height - 16
            text: modelData
            font.family: ThemeBackend.fontFamily; font.pixelSize: 9
            font.weight: index === eqStage.activeBand ? Font.DemiBold : Font.Light
            color: eqStage.st ? (index === eqStage.activeBand ? eqStage.st.ink : eqStage.st.inkMuted) : ThemeBackend.text
        }
    }

    // Direct hover + drag across all 10 bands
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.SizeVerCursor
        property var touched: ({})
        function bandAt(mx) { return Math.max(0, Math.min(9, Math.floor(((mx - eqStage.pL) / eqStage.pW) * 10))); }
        function updateBand(mx, my, playSfx) {
            if (!eqStage.st) return;
            const b = bandAt(mx);
            const db = Math.max(-12, Math.min(12, Math.round(((eqStage.zY - my) / (eqStage.pH * 0.43)) * 12)));
            eqStage.activeBand = b;
            if (Math.round(eqStage.st.eq.gains[b]) !== db) {
                eqStage.st.eq.setBand(b, db);
                touched[b] = db;
                if (playSfx) Sounds.playSfx("reusables/draggable/tick.wav", 0.55);
            }
        }
        function flushTouched() {
            if (eqStage.st) {
                for (const k in touched) eqStage.st.eq.commitBand(parseInt(k), touched[k]);
            }
            touched = ({});
        }
        onPressed: (e) => {
            if (eqStage.st) { eqStage.st.presetMenuOpen = false; eqStage.st.eq.dragging = true; }
            touched = ({});
            updateBand(e.x, e.y, true);
        }
        onPositionChanged: (e) => {
            if (pressed) updateBand(e.x, e.y, false);
            else eqStage.activeBand = bandAt(e.x);
        }
        onReleased: { if (eqStage.st) eqStage.st.eq.dragging = false; flushTouched(); }
        onCanceled: { if (eqStage.st) eqStage.st.eq.dragging = false; flushTouched(); }
        onExited: if (!pressed) eqStage.activeBand = -1
    }

    // Adaptive 2x4 Preset Popover (Dark / Light / Glass)
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 6
        width: parent.width; height: 92; radius: 16
        color: eqStage.st ? eqStage.st.popoverBg : Qt.rgba(0.07, 0.09, 0.13, 0.95)
        border.width: 1; border.color: eqStage.st ? eqStage.st.hairline : ThemeBackend.surface2
        opacity: (eqStage.st && eqStage.st.eqOpen && eqStage.st.presetMenuOpen) ? 1.0 : 0.0
        scale: (eqStage.st && eqStage.st.eqOpen && eqStage.st.presetMenuOpen) ? 1.0 : 0.94
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 160 } }
        Behavior on scale { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }

        GridLayout {
            anchors.fill: parent; anchors.margins: 8
            columns: 4; columnSpacing: 6; rowSpacing: 6
            Repeater {
                model: eqStage.st ? eqStage.st.eq.presets : []
                Rectangle {
                    required property var modelData; required property int index
                    readonly property bool cur: eqStage.st ? (eqStage.st.eq.presetName !== "Custom" && index === eqStage.st.eq.presetIdx) : false
                    Layout.fillWidth: true; Layout.fillHeight: true; radius: 10
                    color: cur
                        ? eqStage.st.accent
                        : (pmMa.containsMouse ? (eqStage.st ? eqStage.st.surfaceHover : ThemeBackend.surface1) : (eqStage.st ? eqStage.st.surfaceTint : ThemeBackend.surface0))
                    Text {
                        anchors.centerIn: parent
                        text: I18n.t("music.presets." + modelData.name.toLowerCase(), modelData.name)
                        font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.bold: cur
                        color: cur ? eqStage.st.onAccent : (eqStage.st ? eqStage.st.inkSoft : ThemeBackend.text)
                    }
                    MouseArea {
                        id: pmMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { if (eqStage.st) eqStage.st.eq.pickPreset(index); }
                    }
                }
            }
        }
    }
}
