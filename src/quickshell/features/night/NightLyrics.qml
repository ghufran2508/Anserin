import QtQuick
import "../../"
import "."

// The words of the song (Lyrics), the sung line filling as it is sung and a comet winding round the words as it goes, over
// them and behind. Scrolled, the comet stays where it was; a moment later the words come back to it. A line pressed is
// asked for (`seek`, in the player's time).
Item {
    id: box
    property bool active: false
    property bool hold: false            // freeze lyrics during planet-change warp until the new song settles
    property var clock: () => 0          // the player's time now
    property var rows: []                // [{ start, text, ws: [{ x, w, t, end }], wide }]
    property int row: -1
    property real sung: 0                // how far along the row it is, in px
    property real scroll: 0
    property bool roaming: false
    property real roamTo: 0
    property double roamUntil: 0
    signal seek(real sec)
    width: 428; height: 190

    FontMetrics { id: metrics; font: sample.font }
    NightText { id: sample; visible: false; font.pixelSize: 21; weight: Font.Medium; font.letterSpacing: -0.2 }
    Connections { target: Lyrics; function onKaraokeLinesChanged() { if (!box.hold) box.lay(); } }
    onHoldChanged: if (!hold) lay()
    Component.onCompleted: lay()

    // a piece too long for a row is cut between letters, never before a mark above or below one or after a vowel that leads
    function letters(p) {
        const out = [];
        let part = "";
        for (const ch of p.w) {
            if (part !== "" && !/[ะ-ฺๅ-๎̀-ͯ]/.test(ch) && !/[เ-ไ]$/.test(part)) { out.push(part); part = ""; }
            part += ch;
        }
        out.push(part);
        const n = p.w.length;
        let c = 0;
        return out.map(w => { const t = p.t + (p.end - p.t) * c / n; c += w.length; return { w: w, t: t, end: p.t + (p.end - p.t) * c / n }; });
    }
    function lay() {
        const out = [], width = s => metrics.advanceWidth(s);
        for (const l of Lyrics.karaokeLines) {
            const text = String(l.text || "").trim();
            let cur = 0;
            const from = l.words.map(w => { const i = text.indexOf(w.w, cur); if (i >= 0) cur = i + w.w.length; return i; }), whole = from.every(i => i >= 0);
            let parts = l.words.map((w, j) => ({ w: whole ? text.slice(from[j], j + 1 < from.length ? from[j + 1] : text.length) : w.w + " ", t: w.t, end: Math.max(w.t + 0.05, w.end) }));
            parts = [].concat(...parts.map(p => width(p.w.trim()) > 420 ? letters(p) : [p]));
            let r = null;
            for (const p of parts) {
                if (!r || (r.text !== "" && width((r.text + p.w).replace(/\s+$/, "")) > 424)) { r = { start: r ? p.t : l.start, text: "", ws: [], wide: 0 }; out.push(r); }
                const x = width(r.text);
                r.text += p.w;
                r.wide = width(r.text.replace(/\s+$/, ""));
                r.ws.push({ x: x, w: width(r.text) - x, t: p.t, end: p.end });
            }
        }
        rows = out;
        row = -1; scroll = 0; roaming = false;
        comet.row = -2; comet.hold = null; comet.home = null;
        for (let i = 0; i < trail.count; i++) if (trail.itemAt(i)) trail.itemAt(i).born = 0;
    }
    function along(r, t) {
        if (t <= r.ws[0].t) return 0;
        for (const p of r.ws) if (t < p.end) return p.x + p.w * Math.max(0, (t - p.t) / (p.end - p.t));
        return r.wide;
    }
    function roam(dy) {
        if (!rows.length) return;
        if (!roaming) { roaming = true; roamTo = scroll; }
        roamTo = Math.max(0, Math.min((rows.length - 1) * 42, roamTo + dy));
        roamUntil = Date.now() + 1500;
    }

    FrameAnimation {
        running: box.active && box.visible && !box.hold && box.rows.length > 0
                 && (MprisController.isPlaying || box.roaming || Math.abs(box.scroll - Math.max(0, box.row) * 42) > 0.5 || comet.ret !== null)
        onTriggered: box.step(Math.min(0.05, Math.max(0.001, frameTime)))
    }
    function step(dt) {
        const now = clock() + Lyrics.lead;
        let i = row >= 0 && row < rows.length && rows[row].start <= now ? row : -1;
        while (i + 1 < rows.length && rows[i + 1].start <= now) i++;
        row = i;
        if (roaming && Date.now() > roamUntil && !hand.pressed) roaming = false;
        const at = Math.max(0, i), goal = roaming ? roamTo : at * 42, d = goal - scroll;
        scroll = Math.abs(d) < 0.3 || (!roaming && Math.abs(d) > 900) ? goal : scroll + d * Math.min(1, dt * (roaming ? 14 : 7));
        sung = i < 0 ? 0 : along(rows[i], now);
        comet.fly(i < 0 ? -14 : sung - 2, 61 + at * 42 - scroll, i, dt, roaming);
    }

    // ---------- the comet ----------
    QtObject {
        id: comet
        property int row: -2
        property var hold: null          // where it waits while the words are scrolled
        property var home: null          // the height of the row it winds round
        property var ret: null           // on its way to another row
        property real x: -14
        property real y: 61
        property real z: 1               // above the words, or behind them
        property real ph: 0
        property int next: 0
        property real lx: 0
        property real ly: 0
        property bool laid: false
        function fly(tx, ty, to, dt, held) {
            const ms = Date.now();
            if (held) { if (!hold) hold = [x, home !== null ? home : ty]; to = row; tx = hold[0]; ty = hold[1]; }
            else if (hold) { hold = null; row = -3; }
            if (to !== row) {
                if (row !== -2) ret = { t0: ms, x: x, y: y, ms: Math.max(320, Math.min(620, 240 + Math.hypot(x - tx, y - ty) * 0.55)) };
                else { x = tx; y = ty; laid = false; }
                row = to;
            }
            if (ret) {
                const k = Math.min(1, (ms - ret.t0) / ret.ms), u = k * k * (3 - 2 * k), m = 1 - u, b = (p, q, r, e) => m * m * m * p + 3 * m * m * u * q + 3 * m * u * u * r + u * u * u * e;
                x = b(ret.x, ret.x + 54, tx - 64, tx); y = b(ret.y, ret.y + 46, ty + 40, ty);
                z = Math.cos(u * Math.PI * 2) - (u > 0.12 && u < 0.88 ? 0.6 : 0);
                if (k >= 1) { ret = null; ph = 0; z = 1; }
            } else {
                if (held) tx += 30 * Math.sin(ph * 0.5);
                const v = (tx - x) * Math.min(1, dt * 16);
                x += v; ph += Math.abs(v) / 74 * 6.283 + dt * 1.5;
                y += (ty + Math.sin(ph) * 23 - y) * Math.min(1, dt * 22);
                z = Math.cos(ph);
            }
            if (!held) home = ty;
            if (!trail.itemAt(next)) return;
            // its tail is where it has been
            const len = Math.hypot(x - lx, y - ly);
            if (!laid) { laid = true; lx = x; ly = y; }
            else if (len > 1.2) {
                const it = trail.itemAt(next);
                next = (next + 1) % trail.count;
                it.x = lx; it.y = ly; it.width = len + 0.6; it.turn = Math.atan2(y - ly, x - lx) * 57.2958; it.front = z >= 0; it.born = ms;
                lx = x; ly = y;
            }
            for (let i = 0; i < trail.count; i++) { const it = trail.itemAt(i); if (it) it.age(ms); }
            if (Math.random() < dt * 16) Night.fx(box, x, y, (l, a, b) => l.dust(a, b, 10, 0.7));
        }
    }
    Repeater {
        id: trail
        model: 64
        Item {
            id: bit
            property double born: 0
            property bool front: true
            property real turn: 0
            property real left_: 0       // what is left of it
            visible: left_ > 0
            z: front ? 2 : 0
            height: 1
            transform: Rotation { angle: bit.turn }
            opacity: Math.pow(left_, 1.6) * (front ? 1 : 0.5)
            function age(ms) { left_ = Math.max(0, 1 - (ms - born) / 1050); }
            Rectangle { y: -height / 2; width: parent.width; height: 11 * bit.left_; color: Night.accent; opacity: 0.10; antialiasing: true }
            Rectangle { y: -height / 2; width: parent.width; height: 0.6 + 3.2 * bit.left_; color: Qt.tint(Night.accent, Qt.rgba(1, 1, 1, 0.8 * bit.left_)); antialiasing: true }
        }
    }
    NightStar {
        visible: box.rows.length > 0 && comet.row !== -2
        x: comet.x - width / 2; y: comet.y - height / 2
        z: comet.z >= 0 ? 2 : 0
        size: 23
        scale: 1 + comet.z * 0.22
    }

    // ---------- the words (clip + per-line edge fade: zero outer FBO re-upload at 60 FPS) ----------
    Item {
        anchors.fill: parent
        z: 1
        clip: true
        Repeater {
            model: box.rows
            NightText {
                id: line
                required property var modelData
                required property int index
                readonly property bool on: index === box.row
                y: 40 + index * 42 - box.scroll; height: 42
                visible: y > -42 && y < 190
                opacity: Math.max(0, Math.min(1, Math.min((y + 26) / 48, (194 - y) / 56)))
                verticalAlignment: Text.AlignVCenter
                text: modelData.text
                elide: Text.ElideNone
                font: sample.font
                color: on ? "#ffffff" : hand.over === index ? Night.sub : Night.dim
                layer.enabled: on
                layer.effect: ShaderEffect {
                    property var source
                    property color accent: Night.accent
                    property real wide: width
                    property real k: box.sung
                    fragmentShader: Night.shaders + "sung.frag.qsb"
                }
            }
        }
    }
    MouseArea {
        id: hand
        anchors.fill: parent
        z: 3
        hoverEnabled: true
        preventStealing: true
        property real from: 0
        property bool moved: false
        property int over: -1
        function rowAt(e) { const i = Math.floor((e.y - 40 + box.scroll) / 42), r = box.rows[i]; return r && e.x <= r.wide + 8 ? i : -1; }
        cursorShape: pressed && moved ? Qt.ClosedHandCursor : over >= 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPressed: (e) => { from = e.y; moved = false; }
        onPositionChanged: (e) => {
            over = rowAt(e);
            if (!pressed || (!moved && Math.abs(e.y - from) < 5)) return;
            moved = true;
            box.roam(from - e.y);
            from = e.y;
        }
        onExited: over = -1
        onReleased: (e) => { const i = rowAt(e); if (!moved && i >= 0) { box.roaming = false; box.seek(Math.max(0, box.rows[i].start - Lyrics.lead)); } }
        onWheel: (e) => { if (box.rows.length) box.roam(-Math.sign(e.angleDelta.y) * Math.min(84, Math.abs(e.angleDelta.y) * 0.7)); }
    }
    NightText {
        y: 46
        visible: box.rows.length === 0
        color: Night.sub
        text: !MprisController.activePlayer ? "Nothing is playing" : Lyrics.loading ? "Looking for the words" : "No words for this song"
    }
}
