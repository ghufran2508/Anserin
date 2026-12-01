import QtQuick
import QtQuick.Effects
import "../../"

// Behind the Music bar's mini control: three small blurred orbs drifting (Minimal's Orbs, mini sized) and the
// Acoustic Silk light wave (assets/shaders/audio/acoustic_field.frag, Minimal's Wave) following 8 Cava bands.
// Its frame clock runs only while `running` (the mini control open) and something moves; Cava itself is
// subscribed by MusicBar while the bar shows and plays.
Item {
    id: bd

    property bool running: false
    property bool playing: false
    property color accent: ThemeBackend.mauve
    property real waveLift: 0    // px the light wave sits higher than the shader's own spot (its lines run at 56-72 % height)
    readonly property color accentAlt: Qt.lighter(accent, 1.24)

    property real time: 0.4
    property real orbit: 0.6
    property real smoothPlaying: 0
    property var bands: [0, 0, 0, 0, 0, 0, 0, 0]
    readonly property real bass: bands[0] * 0.6 + bands[1] * 0.4
    readonly property real mid: (bands[2] + bands[3] + bands[4]) / 3
    readonly property real treble: (bands[5] + bands[6] + bands[7]) / 3

    FrameAnimation {
        running: bd.running && bd.visible && (bd.playing || bd.smoothPlaying > 0.004 || bd.bass > 0.004)
        onTriggered: {
            const dt = Math.min(0.033, Math.max(0.004, frameTime));
            bd.time += dt * (bd.playing ? 1.0 : 0.25);
            if (bd.playing) bd.orbit += dt * 0.22;
            const goal = bd.playing ? 1 : 0;
            bd.smoothPlaying += (goal - bd.smoothPlaying) * Math.min(1, dt * 6.5);
            if (Math.abs(goal - bd.smoothPlaying) < 0.002) bd.smoothPlaying = goal;
            const raw = Cava.barLevels;
            const len = (raw && raw.length !== undefined) ? raw.length : 0;
            const next = bd.bands.slice();
            for (let i = 0; i < 8; i++) {
                const idx = len > 0 ? Math.min(len - 1, Math.floor((i / 8) * len)) : 0;
                const v = len > 0 && bd.playing ? Number(raw[idx] || 0) : 0;
                next[i] += (v - next[i]) * Math.min(1, dt * (v > next[i] ? 18 : 9));
                if (next[i] < 0.001) next[i] = 0;
            }
            bd.bands = next;
        }
    }

    // mini orbs, blurred together
    Item {
        id: orbs
        anchors.fill: parent
        visible: false
        layer.enabled: bd.visible
        readonly property real boost: bd.playing ? 1.0 : 0.45
        Repeater {
            model: [
                { sz: 0.62, cx: 0.30, cy: 0.40, ax: 0.18, ay: 0.20, k: 1.00, p: 0.0, a: 0.17 },
                { sz: 0.70, cx: 0.70, cy: 0.62, ax: -0.20, ay: 0.18, k: 0.63, p: 1.9, a: 0.14 },
                { sz: 0.48, cx: 0.52, cy: 0.80, ax: 0.15, ay: 0.12, k: 0.51, p: 3.6, a: 0.11 }
            ]
            Rectangle {
                required property var modelData
                width: bd.height * modelData.sz * 1.6
                height: width
                radius: width / 2
                x: bd.width * (modelData.cx + modelData.ax * Math.cos(bd.orbit * modelData.k + modelData.p)) - width / 2
                y: bd.height * (modelData.cy + modelData.ay * Math.sin(bd.orbit * modelData.k * 0.8 + modelData.p)) - height / 2
                scale: 1 + bd.bass * 0.08
                color: modelData.p > 1 ? bd.accentAlt : bd.accent
                opacity: modelData.a * orbs.boost
                Behavior on opacity { NumberAnimation { duration: 600 } }
            }
        }
    }
    MultiEffect {
        anchors.fill: parent
        source: orbs
        blurEnabled: true
        blur: 1.0
        blurMax: 48
        autoPaddingEnabled: false
    }

    // Acoustic Silk light wave
    ShaderEffect {
        x: 0
        y: -bd.waveLift
        width: parent.width
        height: parent.height
        visible: bd.running
        opacity: 0.7    // quieter than Minimal's, so the lyrics on top stay easy to read
        blending: true
        fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/audio/acoustic_field.frag.qsb"
        property vector2d itemSize: Qt.vector2d(width, height)
        property real time: bd.time
        property real playing: bd.smoothPlaying
        property real bass: bd.bass
        property real mid: bd.mid
        property real treble: bd.treble
        property real isLight: 0
        property real isGlass: 0
        property color accentColor: bd.accent
        property color accentAlt: bd.accentAlt
        property vector4d bands0: Qt.vector4d(bd.bands[0], bd.bands[1], bd.bands[2], bd.bands[3])
        property vector4d bands1: Qt.vector4d(bd.bands[4], bd.bands[5], bd.bands[6], bd.bands[7])
    }
}
