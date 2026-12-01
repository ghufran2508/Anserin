import QtQuick
import QtQuick.Layouts
import "../../../"
import "../../../ui/expressive"

// Minimal Music's Equalizer page: the liquid-mercury curve (smart_eq_vfx.frag, shared with Smart) over 10 bands
// (31 Hz .. 16 kHz, -12..+12 dB) shaped by dragging up/down, and the 2 x 4 preset popover the header pill opens.
// The values and sounds live in MinimalMusicEq (st.eq).
Item {
    id: eqDeck
    property var st: null
    property bool presetMenuOpen: false

    property int activeBand: -1
    readonly property real pL: 28
    readonly property real pR: 12
    readonly property real pT: 16
    readonly property real pB: 24
    readonly property real pW: Math.max(10, shaderStage.width - pL - pR)
    readonly property real pH: Math.max(10, shaderStage.height - pT - pB)
    readonly property real zY: pT + pH * 0.5

    function bx(i) { return pL + (pW / 10.0) * (i + 0.5); }
    function by(db) { return zY - (db / 12.0) * (pH * 0.43); }

    // Sleek dark-tinted acoustic glass stage so the luminous mercury curve stays razor-sharp in Dark & Light modes
    Rectangle {
        id: shaderStage
        anchors.fill: parent
        radius: 16
        color: (eqDeck.st && eqDeck.st.isLight)
            ? Qt.rgba(0.08, 0.11, 0.14, 0.90)
            : Qt.rgba(0.04, 0.06, 0.08, eqDeck.st && eqDeck.st.isGlass ? 0.62 : 0.78)
        border.width: 1
        border.color: eqDeck.st ? eqDeck.st.cBorder : ThemeBackend.surface2
        clip: true

        // dB scale markers
        Text { x: 6;  y: eqDeck.pT - 5; text: "+12"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; color: Qt.rgba(1, 1, 1, 0.42) }
        Text { x: 11; y: eqDeck.zY - 5; text: "0";   font.family: ThemeBackend.fontFamily; font.pixelSize: 9; color: Qt.rgba(1, 1, 1, 0.42) }
        Text { x: 6;  y: eqDeck.pT + eqDeck.pH - 6; text: "-12"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; color: Qt.rgba(1, 1, 1, 0.42) }

        // Real Shell GPU Shader: Liquid Mercury Wave + Ghost Curve + Ball-Impact Cascade
        ShaderEffect {
            id: eqShader
            anchors.fill: parent
            visible: eqDeck.visible && (eqDeck.st ? eqDeck.st.active : true)
            blending: true
            fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/vfx/smart_eq_vfx.frag.qsb"

            property vector2d itemSize: Qt.vector2d(width, height)
            property real time: eqDeck.st ? eqDeck.st.shaderTime : 0
            property real playing: eqDeck.st ? eqDeck.st.smoothPlaying : 0
            property real activeBand: eqDeck.activeBand
            property real dragPulse: eqDeck.st ? eqDeck.st.eq.dragPulse : 0
            property real cascadeProgress: eqDeck.st ? eqDeck.st.eq.cascadeProgress : -2.0
            property real cascadeFade: eqDeck.st ? eqDeck.st.eq.cascadeFade : 0
            property real cascadeActive: (eqDeck.st && eqDeck.st.eq.cascadeActive) ? 1.0 : 0.0
            property real showGhost: (eqDeck.st && (eqDeck.st.eq.pending || eqDeck.st.eq.cascadeActive)) ? 1.0 : 0.0
            property color accentColor: eqDeck.st ? (eqDeck.st.isLight ? Qt.lighter(eqDeck.st.cAccent, 1.45) : eqDeck.st.cAccent) : ThemeBackend.mauve
            property vector4d bands0: eqDeck.st ? Qt.vector4d(eqDeck.st.eq.shown[0], eqDeck.st.eq.shown[1], eqDeck.st.eq.shown[2], eqDeck.st.eq.shown[3]) : Qt.vector4d(0,0,0,0)
            property vector4d bands1: eqDeck.st ? Qt.vector4d(eqDeck.st.eq.shown[4], eqDeck.st.eq.shown[5], eqDeck.st.eq.shown[6], eqDeck.st.eq.shown[7]) : Qt.vector4d(0,0,0,0)
            property vector4d bands2: eqDeck.st ? Qt.vector4d(eqDeck.st.eq.shown[8], eqDeck.st.eq.shown[9], eqDeck.pL, eqDeck.pR) : Qt.vector4d(0,0,eqDeck.pL,eqDeck.pR)
            property vector4d target0: eqDeck.st ? Qt.vector4d(eqDeck.st.eq.gains[0], eqDeck.st.eq.gains[1], eqDeck.st.eq.gains[2], eqDeck.st.eq.gains[3]) : Qt.vector4d(0,0,0,0)
            property vector4d target1: eqDeck.st ? Qt.vector4d(eqDeck.st.eq.gains[4], eqDeck.st.eq.gains[5], eqDeck.st.eq.gains[6], eqDeck.st.eq.gains[7]) : Qt.vector4d(0,0,0,0)
            property vector4d target2: eqDeck.st ? Qt.vector4d(eqDeck.st.eq.gains[8], eqDeck.st.eq.gains[9], eqDeck.pT, eqDeck.pB) : Qt.vector4d(0,0,eqDeck.pT,eqDeck.pB)
            property vector4d start0: eqDeck.st ? Qt.vector4d(eqDeck.st.eq.cascadeStart[0], eqDeck.st.eq.cascadeStart[1], eqDeck.st.eq.cascadeStart[2], eqDeck.st.eq.cascadeStart[3]) : Qt.vector4d(0,0,0,0)
            property vector4d start1: eqDeck.st ? Qt.vector4d(eqDeck.st.eq.cascadeStart[4], eqDeck.st.eq.cascadeStart[5], eqDeck.st.eq.cascadeStart[6], eqDeck.st.eq.cascadeStart[7]) : Qt.vector4d(0,0,0,0)
            property vector4d start2: eqDeck.st ? Qt.vector4d(eqDeck.st.eq.cascadeStart[8], eqDeck.st.eq.cascadeStart[9], eqDeck.st.eq.rippleBand, eqDeck.st.eq.rippleAge) : Qt.vector4d(0,0,-1,1)
        }

        // Live floating dB badge while dragging
        Rectangle {
            visible: eqDeck.st && eqDeck.st.eq.dragging && eqDeck.activeBand >= 0
            x: eqDeck.activeBand >= 0 ? Math.max(eqDeck.pL, Math.min(shaderStage.width - width - 6, eqDeck.bx(eqDeck.activeBand) - width * 0.5)) : 0
            y: (eqDeck.activeBand >= 0 && eqDeck.st) ? Math.max(6, eqDeck.by(eqDeck.st.eq.gains[eqDeck.activeBand]) - 28) : 6
            height: 20; width: dbTxt.implicitWidth + 12; radius: 10
            color: eqShader.accentColor

            Text {
                id: dbTxt
                anchors.centerIn: parent
                readonly property int val: (eqDeck.activeBand >= 0 && eqDeck.st) ? Math.round(eqDeck.st.eq.gains[eqDeck.activeBand]) : 0
                text: (val > 0 ? "+" : "") + val + " dB"
                font.family: ThemeBackend.fontFamily
                font.pixelSize: 10
                font.bold: true
                color: "#091014"
            }
        }

        // Frequency labels (31 .. 16k)
        Repeater {
            model: eqDeck.st ? eqDeck.st.eq.freqLabels : []
            Text {
                required property string modelData
                required property int index
                x: eqDeck.bx(index) - width * 0.5
                y: shaderStage.height - 17
                text: modelData
                font.family: ThemeBackend.fontFamily
                font.pixelSize: 9
                font.weight: index === eqDeck.activeBand ? Font.Bold : Font.Normal
                color: index === eqDeck.activeBand ? "#ffffff" : Qt.rgba(1, 1, 1, 0.45)
            }
        }

        // Direct vertical drag across all 10 frequency columns
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.SizeVerCursor
            property var touched: ({})

            function bandAt(mx) { return Math.max(0, Math.min(9, Math.floor(((mx - eqDeck.pL) / eqDeck.pW) * 10))); }
            function dragAt(mx, my, sfx) {
                if (!eqDeck.st) return;
                const b = bandAt(mx);
                const db = Math.max(-12, Math.min(12, Math.round(((eqDeck.zY - my) / (eqDeck.pH * 0.43)) * 12)));
                eqDeck.activeBand = b;
                if (Math.round(eqDeck.st.eq.gains[b]) !== db) {
                    eqDeck.st.eq.setBand(b, db);
                    touched[b] = db;
                    if (sfx) Sounds.playSfx("reusables/draggable/tick.wav", 0.55);
                }
            }
            function flush() {
                if (eqDeck.st) {
                    for (const k in touched) eqDeck.st.eq.commitBand(parseInt(k), touched[k]);
                }
                touched = ({});
            }

            onPressed: (e) => {
                eqDeck.presetMenuOpen = false;
                touched = ({});
                if (eqDeck.st) eqDeck.st.eq.dragging = true;
                dragAt(e.x, e.y, true);
            }
            onPositionChanged: (e) => {
                if (pressed) dragAt(e.x, e.y, false);
                else eqDeck.activeBand = bandAt(e.x);
            }
            onReleased: { if (eqDeck.st) eqDeck.st.eq.dragging = false; flush(); }
            onCanceled: { if (eqDeck.st) eqDeck.st.eq.dragging = false; flush(); }
            onExited: if (!pressed) eqDeck.activeBand = -1
        }

        // 2x4 Preset Popover (springs up inside the EQ stage)
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 8
            height: 86
            radius: 14
            color: Qt.rgba(0.06, 0.09, 0.12, 0.96)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.16)
            opacity: eqDeck.presetMenuOpen ? 1.0 : 0.0
            scale: eqDeck.presetMenuOpen ? 1.0 : 0.94
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 150 } }
            Behavior on scale { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }

            GridLayout {
                anchors.fill: parent
                anchors.margins: 8
                columns: 4
                columnSpacing: 6
                rowSpacing: 6

                Repeater {
                    model: eqDeck.st ? eqDeck.st.eq.presets : []
                    Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool cur: eqDeck.st && eqDeck.st.eq.presetName === modelData.name

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 10
                        color: cur ? eqShader.accentColor : (pmMa.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.06))

                        Text {
                            anchors.centerIn: parent
                            text: modelData.name
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: 11
                            font.weight: cur ? Font.Bold : Font.Medium
                            color: cur ? "#091014" : "#e6edf2"
                        }
                        MouseArea {
                            id: pmMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                eqDeck.presetMenuOpen = false;
                                if (eqDeck.st) eqDeck.st.eq.pickPreset(index);
                            }
                        }
                    }
                }
            }
        }
    }
}
