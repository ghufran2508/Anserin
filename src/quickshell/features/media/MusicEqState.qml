import QtQuick
import "../../"

// The 10-band equalizer state the Minimal and Smart Music styles draw: gains read from MusicPopup's eqData
// (eq_state.json), presets and band edits sent through equalizer.sh, and the liquid-mercury springs + preset
// cascade (with harp sounds). `step(dt)` is driven by the style's own frame clock; `st` needs `host`, `active`.
QtObject {
    id: eq

    required property var st
    readonly property var host: st ? st.host : null

    readonly property var presets: [
        { name: "Flat",    gains: [ 0,  0,  0,  0,  0,  0,  0,  0,  0,  0] },
        { name: "Bass",    gains: [ 5,  7,  5,  2,  1,  0,  0,  0,  1,  2] },
        { name: "Treble",  gains: [-2, -1,  0,  1,  2,  3,  4,  5,  6,  6] },
        { name: "Vocal",   gains: [-2, -1,  1,  3,  5,  5,  4,  2,  1,  0] },
        { name: "Pop",     gains: [ 2,  4,  2,  0,  1,  2,  4,  2,  1,  2] },
        { name: "Rock",    gains: [ 5,  4,  2, -1, -2, -1,  2,  4,  5,  6] },
        { name: "Jazz",    gains: [ 3,  3,  1,  1,  1,  1,  2,  1,  2,  3] },
        { name: "Classic", gains: [ 0,  1,  2,  2,  2,  2,  1,  2,  3,  4] }
    ]
    readonly property var freqLabels: ["31", "63", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]

    property var gains:        [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property var shown:        [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property var liveTarget:   [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property var vel:          [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property var cascadeStart: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property var cascadeGoal:  [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property var bandHitFired: [false, false, false, false, false, false, false, false, false, false]
    property string presetName: "Flat"
    property bool pending: false
    property bool dragging: false
    property real cascadeProgress: -2.0
    property real cascadeFade: 0.0
    property bool cascadeActive: false
    property real dragPulse: 0.0
    property real rippleBand: -1.0
    property real rippleAge: 1.0
    property real lastWrite: 0
    property bool needsSpring: false
    readonly property bool settling: cascadeActive || dragging || rippleAge < 0.999 || dragPulse > 0.005 || needsSpring

    readonly property int presetIdx: {
        for (let i = 0; i < presets.length; i++) if (presets[i].name === presetName) return i;
        return 0;
    }

    function playSweepBed() { Sounds.playSfx("musicpopup/eq/eq_sweep_bed.wav", 0.62); }
    function playBand(bandIdx, dir) {
        if (bandIdx < 0 || bandIdx > 9) return;
        if (dir > 0) Sounds.playSfx("musicpopup/eq/harp_up_" + bandIdx + ".wav", 0.90);
        else if (dir < 0) Sounds.playSfx("musicpopup/eq/harp_dn_" + bandIdx + ".wav", 0.90);
        else Sounds.playSfx("musicpopup/eq/harp_still_" + bandIdx + ".wav", 0.72);
    }
    function run(args) {
        AudioProcessor.initialize();
        host.execCmd(Caching.qsDir + "/features/media/equalizer.sh " + args);
    }

    // snap: jump straight to the file's gains (on open) instead of springing to them
    function syncFromFile(snap) {
        const d = host ? host.eqData : null;
        if (!d) return;
        if (Date.now() - lastWrite < 1800) return;
        const g = [];
        for (let i = 1; i <= 10; i++) g.push(Number(d["b" + i]) || 0);
        gains = g;
        presetName = d.preset ? String(d.preset) : "Flat";
        pending = Boolean(d.pending);
        if (!cascadeActive && !dragging) {
            liveTarget = g.slice();
            if (snap) { shown = g.slice(); vel = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]; }
        }
    }
    property Connections hostEq: Connections {
        target: eq.host
        function onEqDataChanged() { if (eq.st.active) eq.syncFromFile(false); }
    }

    function launchCascade(fromG, toG) {
        cascadeAnim.stop();
        cascadeStart = fromG.slice();
        cascadeGoal = toG.slice();
        gains = toG.slice();
        bandHitFired = [false, false, false, false, false, false, false, false, false, false];
        cascadeFade = 0.0;
        cascadeProgress = -1.0;
        cascadeActive = true;
        playSweepBed();
        cascadeAnim.restart();
    }
    function pickPreset(i) {
        const p = presets[(i + presets.length) % presets.length];
        presetName = p.name;
        pending = false;
        lastWrite = Date.now();
        launchCascade(shown.slice(), p.gains.slice());
        run("preset " + p.name);
    }
    function setBand(bandIdx, db) {
        const nxt = gains.slice();
        nxt[bandIdx] = Math.max(-12, Math.min(12, Math.round(db)));
        gains = nxt;
        presetName = "Custom";
        pending = true;
        lastWrite = Date.now();
    }
    function commitBand(bandIdx, db) { run("set_band " + (bandIdx + 1) + " " + Math.round(db)); }
    function save() {
        if (!pending) return;
        pending = false;
        lastWrite = Date.now();
        launchCascade(shown.slice(), gains.slice());
        run("apply");
    }

    property SequentialAnimation cascadeAnim: SequentialAnimation {
        NumberAnimation { target: eq; property: "cascadeProgress"; from: -1.0; to: 10.0; duration: 650; easing.type: Easing.OutSine }
        PauseAnimation { duration: 150 }
        NumberAnimation { target: eq; property: "cascadeFade"; from: 0.0; to: 1.0; duration: 800; easing.type: Easing.OutQuad }
        ScriptAction {
            script: {
                eq.cascadeActive = false;
                eq.cascadeProgress = -2.0;
                eq.cascadeFade = 0.0;
                eq.liveTarget = eq.cascadeGoal.slice();
            }
        }
    }

    function step(dt) {
        if (cascadeActive) {
            let hitAny = false;
            const nLive = liveTarget.slice();
            const nVel = vel.slice();
            const nFired = bandHitFired.slice();
            for (let i = 0; i < 10; i++) {
                if (!nFired[i] && cascadeProgress >= i) {
                    nFired[i] = true;
                    const delta = cascadeGoal[i] - cascadeStart[i];
                    const dir = delta > 0.25 ? 1 : (delta < -0.25 ? -1 : 0);
                    nLive[i] = cascadeGoal[i];
                    if (dir !== 0) {
                        nVel[i] += dir * (18.0 + Math.abs(delta) * 4.5);
                        rippleBand = i;
                        rippleAge = 0.01;
                    }
                    playBand(i, dir);
                    hitAny = true;
                }
            }
            if (hitAny) { bandHitFired = nFired; liveTarget = nLive; vel = nVel; }
        }

        let moved = false;
        const nShown = shown.slice();
        const nV = vel.slice();
        const k = 220.0, d = 15.0;
        for (let i = 0; i < 10; i++) {
            const diff = liveTarget[i] - nShown[i];
            if (Math.abs(diff) > 0.004 || Math.abs(nV[i]) > 0.004) {
                nV[i] += (diff * k - nV[i] * d) * dt;
                nShown[i] += nV[i] * dt;
                moved = true;
            } else if (nShown[i] !== liveTarget[i]) {
                nShown[i] = liveTarget[i];
                nV[i] = 0;
            }
        }
        needsSpring = moved;
        if (moved) { shown = nShown; vel = nV; }
        if (rippleAge < 1.0) rippleAge = Math.min(1.0, rippleAge + dt * 1.45);
        const dpGoal = dragging ? 1.0 : 0.0;
        dragPulse += (dpGoal - dragPulse) * Math.min(1.0, dt * 12.0);
        if (Math.abs(dpGoal - dragPulse) < 0.002) dragPulse = dpGoal;
    }
}
