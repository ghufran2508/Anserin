import QtQuick
import QtQuick.Layouts
import "../../../"

Item {
    id: eqStage
    property var stageRef: null

    enabled: (stageRef && stageRef.host) ? stageRef.host.manualEqEnabled : false
    opacity: (stageRef && stageRef.eqOpen) ? (stageRef.host.introControls * (enabled ? 1.0 : 0.45)) : 0.0
    visible: opacity > 0.01
    y: (stageRef && stageRef.eqOpen) ? 0 : 14
    Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    Behavior on y { SpringAnimation { spring: 4.2; damping: 0.36 } }

    property int activeBand: -1
    property bool dragging: false
    readonly property real pL: 24
    readonly property real pR: 6
    readonly property real pT: 16
    readonly property real pB: 22
    readonly property real pW: Math.max(10, width - pL - pR)
    readonly property real pH: Math.max(10, height - pT - pB)
    readonly property real zY: pT + pH * 0.5
    function bx(i) { return pL + (pW / 10.0) * (i + 0.5); }
    function by(db) { return zY - (db / 12.0) * (pH * 0.43); }

    Text { x: 0; y: eqStage.pT - 5; text: "+12"; font.family: ThemeBackend.fontFamily; font.pixelSize: 8; font.weight: Font.Light; color: eqStage.stageRef ? eqStage.stageRef.inkMuted : ThemeBackend.subtext0 }
    Text { x: 4; y: eqStage.zY - 5; text: "0";   font.family: ThemeBackend.fontFamily; font.pixelSize: 8; font.weight: Font.Light; color: eqStage.stageRef ? eqStage.stageRef.inkMuted : ThemeBackend.subtext0 }
    Text { x: 0; y: eqStage.pT + eqStage.pH - 6; text: "-12"; font.family: ThemeBackend.fontFamily; font.pixelSize: 8; font.weight: Font.Light; color: eqStage.stageRef ? eqStage.stageRef.inkMuted : ThemeBackend.subtext0 }

    // Compiled Qt 6 GPU Fragment Shader (Liquid Mercury Wave + Ghost Line + Ball-Impact Cascade)
    ShaderEffect {
        id: eqShader
        anchors.fill: parent
        visible: eqStage.stageRef ? (eqStage.stageRef.active && eqStage.stageRef.eqOpen && eqStage.visible) : false
        blending: true
        fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/vfx/smart_eq_vfx.frag.qsb"

        property vector2d itemSize: Qt.vector2d(width, height)
        property real time: eqStage.stageRef ? eqStage.stageRef.shaderTime : 0
        property real playing: (eqStage.stageRef && eqStage.stageRef.playing) ? 1.0 : 0.0
        property real activeBand: eqStage.activeBand
        property real dragPulse: eqStage.stageRef ? eqStage.stageRef.dragPulse : 0
        property real cascadeProgress: eqStage.stageRef ? eqStage.stageRef.cascadeProgress : 0
        property real cascadeFade: eqStage.stageRef ? eqStage.stageRef.cascadeFade : 0
        property real cascadeActive: (eqStage.stageRef && eqStage.stageRef.cascadeActive) ? 1.0 : 0.0
        property real showGhost: (eqStage.stageRef && (eqStage.stageRef.eqPending || eqStage.stageRef.cascadeActive)) ? 1.0 : 0.0
        property color accentColor: eqStage.stageRef ? eqStage.stageRef.accent : ThemeBackend.mauve
        property vector4d bands0:  eqStage.stageRef ? Qt.vector4d(eqStage.stageRef.eqShown[0], eqStage.stageRef.eqShown[1], eqStage.stageRef.eqShown[2], eqStage.stageRef.eqShown[3]) : Qt.vector4d(0,0,0,0)
        property vector4d bands1:  eqStage.stageRef ? Qt.vector4d(eqStage.stageRef.eqShown[4], eqStage.stageRef.eqShown[5], eqStage.stageRef.eqShown[6], eqStage.stageRef.eqShown[7]) : Qt.vector4d(0,0,0,0)
        property vector4d bands2:  eqStage.stageRef ? Qt.vector4d(eqStage.stageRef.eqShown[8], eqStage.stageRef.eqShown[9], eqStage.pL, eqStage.pR) : Qt.vector4d(0,0,eqStage.pL,eqStage.pR)
        property vector4d target0: eqStage.stageRef ? Qt.vector4d(eqStage.stageRef.eqGains[0], eqStage.stageRef.eqGains[1], eqStage.stageRef.eqGains[2], eqStage.stageRef.eqGains[3]) : Qt.vector4d(0,0,0,0)
        property vector4d target1: eqStage.stageRef ? Qt.vector4d(eqStage.stageRef.eqGains[4], eqStage.stageRef.eqGains[5], eqStage.stageRef.eqGains[6], eqStage.stageRef.eqGains[7]) : Qt.vector4d(0,0,0,0)
        property vector4d target2: eqStage.stageRef ? Qt.vector4d(eqStage.stageRef.eqGains[8], eqStage.stageRef.eqGains[9], eqStage.pT, eqStage.pB) : Qt.vector4d(0,0,eqStage.pT,eqStage.pB)
        property vector4d start0:  eqStage.stageRef ? Qt.vector4d(eqStage.stageRef.cascadeStart[0], eqStage.stageRef.cascadeStart[1], eqStage.stageRef.cascadeStart[2], eqStage.stageRef.cascadeStart[3]) : Qt.vector4d(0,0,0,0)
        property vector4d start1:  eqStage.stageRef ? Qt.vector4d(eqStage.stageRef.cascadeStart[4], eqStage.stageRef.cascadeStart[5], eqStage.stageRef.cascadeStart[6], eqStage.stageRef.cascadeStart[7]) : Qt.vector4d(0,0,0,0)
        property vector4d start2:  eqStage.stageRef ? Qt.vector4d(eqStage.stageRef.cascadeStart[8], eqStage.stageRef.cascadeStart[9], eqStage.stageRef.rippleBand, eqStage.stageRef.rippleAge) : Qt.vector4d(0,0,-1,0)
    }

    // Live floating dB badge above dragged ghost marker
    Rectangle {
        visible: eqStage.dragging && eqStage.activeBand >= 0 && eqStage.stageRef
        x: eqStage.activeBand >= 0 ? Math.max(eqStage.pL, Math.min(eqStage.width - width, eqStage.bx(eqStage.activeBand) - width * 0.5)) : 0
        y: (eqStage.activeBand >= 0 && eqStage.stageRef) ? Math.max(0, eqStage.by(eqStage.stageRef.eqGains[eqStage.activeBand]) - 30) : 0
        height: 20; width: dbTxt.implicitWidth + 12; radius: 10
        color: eqStage.stageRef ? eqStage.stageRef.accent : ThemeBackend.mauve
        Text {
            id: dbTxt; anchors.centerIn: parent
            readonly property int val: (eqStage.activeBand >= 0 && eqStage.stageRef) ? Math.round(eqStage.stageRef.eqGains[eqStage.activeBand]) : 0
            text: (val > 0 ? "+" : "") + val + " dB"
            font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.bold: true; color: eqStage.stageRef ? eqStage.stageRef.onAccent : ThemeBackend.crust
        }
    }

    // Frequency labels (31 .. 16k)
    Repeater {
        model: eqStage.stageRef ? eqStage.stageRef.freqLabels : []
        Text {
            required property var modelData; required property int index
            x: eqStage.bx(index) - width * 0.5
            y: eqStage.height - 16
            text: modelData
            font.family: ThemeBackend.fontFamily; font.pixelSize: 9
            font.weight: index === eqStage.activeBand ? Font.DemiBold : Font.Light
            color: eqStage.stageRef ? (index === eqStage.activeBand ? eqStage.stageRef.ink : eqStage.stageRef.inkMuted) : ThemeBackend.text
        }
    }

    // Direct hover + drag interaction across all 10 frequency bands
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.SizeVerCursor
        property var touchedBands: ({})
        function bandAt(mx) { return Math.max(0, Math.min(9, Math.floor(((mx - eqStage.pL) / eqStage.pW) * 10))); }
        function updateBand(mx, my, playSfx) {
            if (!eqStage.stageRef) return;
            const b = bandAt(mx);
            const db = Math.max(-12, Math.min(12, Math.round(((eqStage.zY - my) / (eqStage.pH * 0.43)) * 12)));
            eqStage.activeBand = b;
            if (Math.round(eqStage.stageRef.eqGains[b]) !== db) {
                const nxt = eqStage.stageRef.eqGains.slice();
                nxt[b] = db;
                eqStage.stageRef.eqGains = nxt;
                touchedBands[b] = db;
                if (eqStage.stageRef.host && eqStage.stageRef.host.eqData && !eqStage.stageRef.host.eqData.pending) {
                    const tmp = Object.assign({}, eqStage.stageRef.host.eqData);
                    tmp["b" + (b + 1)] = db;
                    tmp.preset = "Custom";
                    tmp.pending = true;
                    eqStage.stageRef.host.eqData = tmp;
                }
                if (playSfx) Sounds.playSfx("reusables/draggable/tick.wav", 0.55);
            }
        }
        function flushTouched() {
            if (eqStage.stageRef && eqStage.stageRef.host) {
                for (const k in touchedBands) eqStage.stageRef.host.setEqBand(parseInt(k) + 1, touchedBands[k]);
            }
            touchedBands = ({});
        }
        onPressed: (e) => {
            if (eqStage.stageRef) eqStage.stageRef.presetMenuOpen = false;
            touchedBands = ({});
            eqStage.dragging = true;
            updateBand(e.x, e.y, true);
        }
        onPositionChanged: (e) => {
            if (pressed) updateBand(e.x, e.y, false);
            else eqStage.activeBand = bandAt(e.x);
        }
        onReleased: { eqStage.dragging = false; flushTouched(); }
        onCanceled: { eqStage.dragging = false; flushTouched(); }
        onExited: if (!pressed) eqStage.activeBand = -1
    }

    // Quick 2x4 Preset Popover (opens when clicking preset name in bottom bar)
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 6
        width: parent.width; height: 92; radius: 16
        color: Qt.rgba(0.07, 0.09, 0.13, 0.96)
        border.width: 1; border.color: eqStage.stageRef ? eqStage.stageRef.hairline : ThemeBackend.surface2
        opacity: (eqStage.stageRef && eqStage.stageRef.eqOpen && eqStage.stageRef.presetMenuOpen) ? 1.0 : 0.0
        scale: (eqStage.stageRef && eqStage.stageRef.eqOpen && eqStage.stageRef.presetMenuOpen) ? 1.0 : 0.94
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 160 } }
        Behavior on scale { SpringAnimation { spring: 5.0; damping: 0.38 } }

        GridLayout {
            anchors.fill: parent; anchors.margins: 8
            columns: 4; columnSpacing: 6; rowSpacing: 6
            Repeater {
                model: eqStage.stageRef ? eqStage.stageRef.presets : []
                Rectangle {
                    required property var modelData; required property int index
                    readonly property bool cur: eqStage.stageRef ? (!eqStage.stageRef.customPreset && index === eqStage.stageRef.presetIdx) : false
                    Layout.fillWidth: true; Layout.fillHeight: true; radius: 10
                    color: cur ? eqStage.stageRef.accent : (pmMa.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(1, 1, 1, 0.04))
                    Text {
                        anchors.centerIn: parent
                        text: I18n.t("music.presets." + modelData.name.toLowerCase(), modelData.name)
                        font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.bold: cur
                        color: cur ? eqStage.stageRef.onAccent : (eqStage.stageRef ? eqStage.stageRef.inkSoft : ThemeBackend.text)
                    }
                    MouseArea {
                        id: pmMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { if (eqStage.stageRef) eqStage.stageRef.pickPreset(index); }
                    }
                }
            }
        }
    }
}
