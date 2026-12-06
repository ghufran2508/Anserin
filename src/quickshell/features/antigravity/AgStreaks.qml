import QtQuick
import QtQuick.Shapes
import "AgEase.js" as E

// The greeting and the mark coming apart into coloured lines of light: each line leaves a point on them, curves
// outwards and slams into one corner of the panel's layout (ring, flash, sparks in its colour).
// sources: [{ x, y, color }] where lines start; targets: the corners [{ x, y }]; centre: where they burst from.
// `hits` / `hitColors` tell the wireframe and the reveal when and in what colour each corner was hit.
// Pure function of t.
Item {
    id: sk

    property real t: 0
    property real startT: 0
    property var sources: []
    property var targets: []
    property point centre: Qt.point(0, 0)

    readonly property var lines: {
        const out = [];
        for (let i = 0; i < sources.length; i++) {
            const s = sources[i];
            out.push({ i: i, x: s.x, y: s.y, color: s.color, ang: Math.atan2(s.y - centre.y, s.x - centre.x),
                       delay: E.rand(i, 4) * 170, dur: 620 + E.rand(i, 5) * 240, kick: 120 + E.rand(i, 7) * 170,
                       tail: 0.22 + E.rand(i, 6) * 0.16, width: 1.4 + E.rand(i, 3) * 1.4 });
        }
        // hand the corners out by direction, so lines fly roughly the way they face
        const nA = targets.length;
        if (nA > 0) {
            const order = targets.map((a, i) => ({ i: i, ang: Math.atan2(a.y - centre.y, a.x - centre.x) }))
                                 .sort((p, q) => p.ang - q.ang);
            const byAng = out.slice().sort((p, q) => p.ang - q.ang);
            for (let k = 0; k < byAng.length; k++) byAng[k].target = order[Math.floor(k * nA / byAng.length)].i;
        }
        return out;
    }

    // when (ms) and in what colour each corner is first hit; corners no line goes to are hit with their neighbours
    readonly property var hits: {
        const out = targets.map(() => -1);
        for (const l of lines) {
            if (l.target === undefined) continue;
            const land = startT + l.delay + l.dur;
            if (out[l.target] < 0 || land < out[l.target]) out[l.target] = land;
        }
        for (let i = 0; i < out.length; i++) if (out[i] < 0) out[i] = startT + 760 + E.rand(i, 8) * 180;
        return out;
    }
    readonly property var hitColors: {
        const out = targets.map(() => "#DDE8FF");
        const best = targets.map(() => 1e9);
        for (const l of lines) {
            if (l.target === undefined) continue;
            const land = startT + l.delay + l.dur;
            if (land < best[l.target]) { best[l.target] = land; out[l.target] = l.color; }
        }
        return out;
    }

    Repeater {
        model: sk.lines.length
        delegate: Shape {
            id: line
            required property int index
            readonly property var l: sk.lines[index]
            readonly property var a: sk.targets[l.target] || { x: l.x, y: l.y }
            readonly property real u: E.seg(sk.t, sk.startT + l.delay, sk.startT + l.delay + l.dur)
            readonly property real e: 0.45 * E.outCubic(u) + 0.55 * E.inCubic(u)    // bursts out, then speeds in
            readonly property real kx: l.x + Math.cos(l.ang) * l.kick
            readonly property real ky: l.y + Math.sin(l.ang) * l.kick - 70
            anchors.fill: parent
            visible: u > 0 && u < 1
            preferredRendererType: Shape.CurveRenderer
            ShapePath {      // glow
                strokeColor: Qt.alpha(line.l.color, 0.22)
                strokeWidth: line.l.width * 4.5
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                trim.start: Math.max(0, line.e - line.l.tail)
                trim.end: Math.max(0.0001, line.e)
                startX: line.l.x; startY: line.l.y
                PathQuad { controlX: line.kx; controlY: line.ky; x: line.a.x; y: line.a.y }
            }
            ShapePath {      // core: coloured, white-hot at the head
                strokeColor: Qt.tint(line.l.color, Qt.rgba(1, 1, 1, 0.25))
                strokeWidth: line.l.width
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                trim.start: Math.max(0, line.e - line.l.tail)
                trim.end: Math.max(0.0001, line.e)
                startX: line.l.x; startY: line.l.y
                PathQuad { controlX: line.kx; controlY: line.ky; x: line.a.x; y: line.a.y }
            }
        }
    }

    // ---- the hit at each corner: flash, ring, sparks in the line's colour ----
    Repeater {
        model: sk.targets.length
        delegate: Item {
            id: hit
            required property int index
            readonly property real at: sk.hits[index] !== undefined ? sk.hits[index] : 0
            readonly property color tint: sk.hitColors[index] || "#DDE8FF"
            readonly property real p: E.seg(sk.t, at, at + 520)
            x: sk.targets[index].x
            y: sk.targets[index].y
            visible: sk.t >= at && p < 1

            Rectangle {      // ring
                readonly property real d: 6 + 54 * E.outCubic(hit.p)
                x: -d / 2; y: -d / 2; width: d; height: d; radius: d / 2
                color: "transparent"
                border.width: 1.6
                border.color: hit.tint
                opacity: (1 - hit.p) * 0.9
            }
            Rectangle {      // flash
                readonly property real d: 22 * (1 - E.outCubic(hit.p)) + 3
                x: -d / 2; y: -d / 2; width: d; height: d; radius: d / 2
                color: Qt.tint(hit.tint, Qt.rgba(1, 1, 1, 0.6))
                opacity: 1 - hit.p
            }
            Repeater {      // sparks
                model: 6
                delegate: Item {
                    required property int index
                    width: 0; height: 0
                    rotation: (index / 6) * 360 + E.rand(hit.index * 7 + index, 9) * 50
                    Rectangle {
                        x: 5 + 20 * E.outCubic(hit.p); y: -0.6
                        width: 3 + 16 * E.outCubic(hit.p) * (1 - hit.p); height: 1.2; radius: 0.6
                        color: hit.tint
                        opacity: (1 - hit.p) * 0.95
                    }
                }
            }
        }
    }
}
