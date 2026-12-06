import QtQuick
import QtQuick.Shapes
import "AgEase.js" as E

// White wireframe of the panel's layout. Each box is drawn from its four corners at once (the points the shards hit),
// so the lines grow out of the impacts and meet in the middle of every edge; thin detail lines follow.
// rects: [{ x, y, w, h, r }] in this item's pixels. hits: the time (ms) each corner was hit, index rect * 4 + corner
// (TL, TR, BR, BL). Pure function of t.
Item {
    id: wf

    property real t: 0
    property var rects: []
    property var details: []          // [{ x1, y1, x2, y2, rect }]: drawn after their box, left to right
    property var hits: []
    property real drawMs: 780
    property color lineColor: "#F2F6FF"
    property real lineWidth: 1.4

    // the corners, where each edge starts: on the corner's arc, half way round
    readonly property var corners: {
        const out = [];
        for (let i = 0; i < rects.length; i++) {
            const q = rects[i], m = q.r * (1 - Math.SQRT1_2);
            out.push({ x: q.x + m, y: q.y + m });
            out.push({ x: q.x + q.w - m, y: q.y + m });
            out.push({ x: q.x + q.w - m, y: q.y + q.h - m });
            out.push({ x: q.x + m, y: q.y + q.h - m });
        }
        return out;
    }

    function hitAt(i) { return (hits && hits.length > i && hits[i] !== undefined) ? hits[i] : 0; }
    function edgeP(i) { return E.outCubic(E.seg(wf.t, wf.hitAt(i) + 40, wf.hitAt(i) + 40 + wf.drawMs)); }
    // when the whole box is drawn (its details start then)
    function rectDone(ri) {
        let m = 0;
        for (let c = 0; c < 4; c++) m = Math.max(m, hitAt(ri * 4 + c));
        return m + 40 + drawMs;
    }

    function edgePath(q, c) {
        const r = q.r, m = r * (1 - Math.SQRT1_2);
        const x0 = q.x, y0 = q.y, x1 = q.x + q.w, y1 = q.y + q.h;
        const a = " A " + r + " " + r + " 0 0 1 ";
        if (c === 0) return "M " + (x0 + m) + " " + (y0 + m) + a + (x0 + r) + " " + y0 + " L " + (x1 - r) + " " + y0 + a + (x1 - m) + " " + (y0 + m);
        if (c === 1) return "M " + (x1 - m) + " " + (y0 + m) + a + x1 + " " + (y0 + r) + " L " + x1 + " " + (y1 - r) + a + (x1 - m) + " " + (y1 - m);
        if (c === 2) return "M " + (x1 - m) + " " + (y1 - m) + a + (x1 - r) + " " + y1 + " L " + (x0 + r) + " " + y1 + a + (x0 + m) + " " + (y1 - m);
        return "M " + (x0 + m) + " " + (y1 - m) + a + x0 + " " + (y1 - r) + " L " + x0 + " " + (y0 + r) + a + (x0 + m) + " " + (y0 + m);
    }

    Repeater {
        model: wf.rects.length * 4
        delegate: Shape {
            id: edge
            required property int index
            readonly property real p: wf.edgeP(index)
            anchors.fill: parent
            visible: p > 0.001
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: wf.lineColor
                strokeWidth: wf.lineWidth
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                trim.start: 0
                trim.end: Math.max(0.0001, edge.p)
                PathSvg { path: wf.edgePath(wf.rects[Math.floor(edge.index / 4)], edge.index % 4) }
            }
        }
    }

    Repeater {
        model: wf.details.length
        delegate: Rectangle {
            required property int index
            readonly property var d: wf.details[index]
            readonly property real start: wf.rectDone(d.rect) - 260 + index % 5 * 45
            readonly property real p: E.outCubic(E.seg(wf.t, start, start + 420))
            visible: p > 0.001
            x: d.x1
            y: d.y1 - height / 2
            width: Math.max(0, (d.x2 - d.x1) * p)
            height: d.h || 2
            radius: height / 2
            color: wf.lineColor
            opacity: (d.o || 0.32) * Math.min(1, p * 2)
        }
    }
}
