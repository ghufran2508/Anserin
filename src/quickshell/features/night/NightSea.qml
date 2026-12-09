import QtQuick
import Quickshell
import Quickshell.Io
import "../../"
import "."

// The equalizer is a sea at night, and its ten bands are stars afloat on it. Lift one and the water comes up with it; let
// go and it drops in, splashes, and the ripples rock the others. A preset comes in as one wave that sets each star down as
// it passes. The music (`bands`) moves the water. What is set here is the shell's own equalizer (equalizer.sh).
Item {
    id: sea
    property bool active: false
    property var bands: []               // 16, 0..1
    property real play: 0
    width: 428; height: 190

    // ---------- the equalizer ----------
    readonly property var presets: [["Flat", [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]], ["Bass", [5, 7, 5, 2, 1, 0, 0, 0, 1, 2]], ["Treble", [-2, -1, 0, 1, 2, 3, 4, 5, 6, 6]], ["Vocal", [-2, -1, 1, 3, 5, 5, 4, 2, 1, 0]], ["Pop", [2, 4, 2, 0, 1, 2, 4, 2, 1, 2]], ["Rock", [5, 4, 2, -1, -2, -1, 2, 4, 5, 6]], ["Jazz", [3, 3, 1, 1, 1, 1, 2, 1, 2, 3]], ["Classic", [0, 1, 2, 2, 2, 2, 1, 2, 3, 4]]]
    readonly property var hz: ["31", "63", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
    readonly property bool dynamic: AudioProcessor.dynamicEq      // it sets the bands itself
    property var gain: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property string preset: ""
    property double wrote: 0
    property var waiting: []             // asked for before the audio processor was up
    FileView {
        id: file
        path: sea.active ? Caching.runDir + "/music/eq_state.json" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: sea.read(text())
        onLoadFailed: if (sea.active && !first.running) first.running = true      // it is made by its first use
    }
    Process { id: first; command: ["bash", Caching.qsDir + "/features/media/equalizer.sh", "get"]; onExited: (code) => { if (code === 0) file.reload(); } }
    function read(text) {
        if (Date.now() - wrote < 1800 || drag >= 0) return;
        try {
            const d = JSON.parse(text), g = [];
            for (let i = 1; i <= 10; i++) g.push(Math.max(-12, Math.min(12, Number(d["b" + i]) || 0)));
            gain = g; next = null;
            preset = String(d.preset || "");
        } catch (e) {}
    }
    function run(args) {
        wrote = Date.now();
        AudioProcessor.initialize();
        if (!AudioProcessor.ready) { waiting = waiting.concat([args]); return; }
        // equalizer.sh execs equalizer.py "$@": each entry is one equalizer command whose words are split
        // (preset names and numbers only) and run in order, like the old "&&" chain; no string building
        Quickshell.execDetached(["bash", "-c",
            'p="$0"; for c in "$@"; do bash "$p" $c || exit 1; done',
            Caching.qsDir + "/features/media/equalizer.sh"].concat(args));
    }
    Connections { target: AudioProcessor; function onReadyChanged() { if (AudioProcessor.ready) late.restart(); } }
    Timer { id: late; interval: 700; onTriggered: { const w = sea.waiting; sea.waiting = []; for (const a of w) sea.run(a); } }
    function pick(i) {
        next = presets[i][1]; front = -20;
        preset = presets[i][0];
        run(["preset " + presets[i][0]]);
        Sounds.playSfx("musicpopup/eq/eq_sweep_bed.wav", 0.62);
    }
    function keep(i) {
        preset = "Custom";
        run(["set_band " + (i + 1) + " " + gain[i], "apply"]);
    }
    function set(i, v) { const g = gain.slice(); g[i] = Math.max(-12, Math.min(12, v)); gain = g; }

    // ---------- the water: 64 heights over 500 px, each pulled to where it belongs and by its neighbours ----------
    readonly property int n: 64
    readonly property real dx: 500 / 63
    readonly property real px: 4.7       // one dB
    property var h: []
    property var v: []
    property var next: null              // a preset on its way, and where its wave is
    property real front: 0
    property int drag: -1
    property int over: -1
    property real time: 0
    property var lean: []
    property var leanV: []
    property var drops: []
    Component.onCompleted: { const z = []; for (let j = 0; j < n; j++) z.push(0); h = z; v = z.slice(); lean = z.slice(0, 10); leanV = z.slice(0, 10); }
    function sx(i) { return 50 + i * 44.4; }
    function at(x) { const f = Math.max(0, Math.min(n - 1.001, x / dx)), i = Math.floor(f); return h[i] + (h[i + 1] - h[i]) * (f - i); }
    function curve(x) {
        const f = (x - 50) / 44.4, i = Math.floor(f), t = f - i, p = j => gain[Math.max(0, Math.min(9, j))], a = p(i - 1), b = p(i), c = p(i + 1), d = p(i + 2);
        return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
    }
    function push(x, s, w) { for (let j = 0; j < n; j++) { const d = (j * dx - x) / 4 / w; v[j] += s * Math.exp(-d * d); } }
    function splash(x, y, big) {
        for (let i = 0; i < 6 + big * 10; i++) {
            const a = -Math.PI / 2 + (Math.random() - 0.5) * 1.7, s = (50 + Math.random() * 90) * (0.6 + big * 0.6);
            drops.push({ x: x, y: y, vx: Math.cos(a) * s, vy: Math.sin(a) * s, r: 0.7 + Math.random() * 1.3, t: 0 });
        }
    }
    FrameAnimation { running: sea.active && sea.visible; onTriggered: sea.step(Math.min(0.034, Math.max(0.001, frameTime))) }
    function step(dt) {
        time += dt;
        if (next) {
            const was = front;
            front += dt * 520;
            for (let i = 0; i < 10; i++) if (sx(i) > was && sx(i) <= front) { const up = next[i] - gain[i]; set(i, next[i]); Sounds.playSfx("musicpopup/eq/harp_" + (up > 0 ? "up" : up < 0 ? "dn" : "still") + "_" + i + ".wav", up === 0 ? 0.72 : 0.9); }
            push(front, 1500 * dt, 4.5);
            if (front > 560) next = null;
        }
        const s = time, goal = [], H = h, V = v;
        for (let j = 0; j < n; j++) {
            const x = j * dx, f = Math.min(14.99, x / 500 * 15), i = Math.floor(f), loud = bands.length > 15 ? bands[i] + (bands[i + 1] - bands[i]) * (f - i) : 0;
            goal.push(curve(x) * px + 1.9 * Math.sin(x * 0.034 + s * 1.2) + 1.1 * Math.sin(x * 0.083 - s * 1.9) + play * 11 * Math.max(0, loud - 0.12) * Math.sin(x * 0.16 - s * 6.5));
        }
        const q = dt / 4;
        for (let m = 0; m < 4; m++) {
            for (let j = 0; j < n; j++) {
                const l = Math.max(0, j - 1), r = Math.min(n - 1, j + 1), o = H[j] - goal[j], e = drag < 0 ? 0 : Math.exp(-Math.pow((j * dx - sx(drag)) / 24, 2));
                V[j] += (914 * (H[l] - goal[l] - 2 * o + H[r] - goal[r]) - (70 + 700 * e) * o - (3.2 + 34 * e) * V[j]) * q;
            }
            for (let j = 0; j < n; j++) H[j] += V[j] * q;
        }
        const M = k => Qt.matrix4x4(H[k], H[k + 1], H[k + 2], H[k + 3], H[k + 4], H[k + 5], H[k + 6], H[k + 7], H[k + 8], H[k + 9], H[k + 10], H[k + 11], H[k + 12], H[k + 13], H[k + 14], H[k + 15]);
        water.m0 = M(0); water.m1 = M(16); water.m2 = M(32); water.m3 = M(48);
        for (let i = 0; i < 10; i++) {     // the stars ride it, and lean as it slopes
            const x = sx(i), slope = Math.atan2(at(x - 7) - at(x + 7), 14) * 57.3;
            leanV[i] += ((slope * 0.9 - lean[i]) * 160 - leanV[i] * 7) * dt;
            lean[i] += leanV[i] * dt;
            const st = stars.itemAt(i);
            st.py = 72 - at(x) - 2; st.turn = lean[i];
        }
        const kept = [];
        for (const p of drops) {
            p.t += dt; p.vy += 420 * dt; p.x += p.vx * dt; p.y += p.vy * dt;
            if (p.vy > 0 && p.y > 72 - at(Math.max(0, Math.min(500, p.x)))) { push(p.x, -16 * p.r, 1.6); continue; }
            if (p.t < 2) kept.push(p);
        }
        drops = kept;
        for (let i = 0; i < spray.count; i++) { const d = spray.itemAt(i), p = kept[i]; d.visible = Boolean(p); if (p) { d.x = p.x - p.r; d.y = p.y - p.r; d.width = d.height = p.r * 2; } }
    }

    Item {
        x: -36; width: 500; height: 154
        enabled: !sea.dynamic
        ShaderEffect {
            id: water
            anchors.fill: parent
            property vector2d size: Qt.vector2d(width, height)
            property color accent: Night.accent
            property real time: sea.time
            property real hot: sea.over
            property real held: sea.drag
            property matrix4x4 m0: Qt.matrix4x4(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
            property matrix4x4 m1: m0
            property matrix4x4 m2: m0
            property matrix4x4 m3: m0
            mesh: GridMesh { resolution: Qt.size(126, 1) }
            vertexShader: Night.shaders + "sea.vert.qsb"
            fragmentShader: Night.shaders + "sea.frag.qsb"
        }
        Repeater {
            id: stars
            model: 10
            Item {
                id: star
                required property int index
                property real py: 70
                property real turn: 0
                readonly property bool held: sea.drag === index
                readonly property bool hot: held || (sea.over === index && sea.drag < 0)
                x: sea.sx(index)
                NightStar {
                    size: 18
                    x: -width / 2; y: star.py - height / 2
                    rotation: star.turn
                    scale: star.held ? 1.45 : star.hot ? 1.15 : 0.92
                    Behavior on scale { NumberAnimation { duration: 180 } }
                }
                NightText { x: -width / 2; y: 136; text: sea.hz[star.index]; font.pixelSize: 12; weight: star.held ? Font.DemiBold : Font.Normal; color: star.hot || sea.over === star.index ? Night.text : Night.dim }
                NightText { visible: star.hot; x: -width / 2; y: Math.max(0, star.py - 32); text: { const d = Math.round(sea.gain[star.index] * 2) / 2; return (d > 0 ? "+" : d < 0 ? "−" : "") + Math.abs(d); } font.pixelSize: 13; weight: Font.DemiBold }
            }
        }
        Repeater { id: spray; model: 24; Rectangle { visible: false; radius: width / 2; color: Night.pale } }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true
            cursorShape: Qt.SizeVerCursor
            function band(x) { return Math.max(0, Math.min(9, Math.round((x - 50) / 44.4))); }
            function lift(e) { sea.set(sea.drag, Math.max(-12, Math.min(12, (72 - e.y) / sea.px))); sea.wrote = Date.now(); }
            onPressed: (e) => { sea.next = null; sea.drag = band(e.x); lift(e); }
            onPositionChanged: (e) => { sea.over = band(e.x); if (sea.drag >= 0) lift(e); }
            onExited: sea.over = -1
            onReleased: drop()
            onCanceled: drop()
            function drop() {
                const i = sea.drag;
                if (i < 0) return;
                sea.set(i, Math.round(sea.gain[i] * 2) / 2);
                sea.splash(sea.sx(i), 72 - sea.at(sea.sx(i)), Math.min(1, Math.abs(sea.gain[i]) / 9));
                sea.push(sea.sx(i), -230, 4);
                sea.drag = -1;
                sea.keep(i);
                Sounds.playSfx("musicpopup/eq/harp_still_" + i + ".wav", 0.72);
            }
            onWheel: (e) => {
                const i = band(e.x), up = e.angleDelta.y > 0;
                sea.set(i, Math.round(sea.gain[i]) + (up ? 1 : -1));
                sea.push(sea.sx(i), up ? 120 : -120, 4);
                sea.wrote = Date.now();
                turned.band = i; turned.restart();
            }
            Timer { id: turned; property int band: 0; interval: 350; onTriggered: sea.keep(band) }
        }
    }
    Row {
        x: -8; y: 154; width: 444
        spacing: 0
        visible: !sea.dynamic
        Repeater {
            model: sea.presets
            NightButton { required property var modelData; required property int index; height: 36; hug: 10.6; text: modelData[0]; on: sea.preset === modelData[0]; plain: true; onClicked: sea.pick(index) }
        }
    }
    NightText { y: 164; visible: sea.dynamic; text: "Dynamic EQ is on and sets this by itself"; color: Night.sub; font.pixelSize: 14 }
}
