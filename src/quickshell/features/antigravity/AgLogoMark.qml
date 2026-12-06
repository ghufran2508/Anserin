import QtQuick
import QtQuick.Shapes
import QtQuick.Effects

// The Antigravity mark (assets/antigravity-mark.png: rendered from LobeHub's antigravity-color.svg, MIT; outline from
// their mono antigravity.svg), drawn in the ways the intro needs:
// - draw (0..1): its outline traced like a pen, in the mark's own colours, glowing;
// - fill (0..1): colour rises inside the outline from the bottom like liquid, with a moving wave on top;
// - glow (0..1): a soft bloom of the filled mark.
// Everything is a pure function of these numbers (and wavePhase), so a timeline can scrub it.
Item {
    id: mark

    property real draw: 1
    property real fill: 1
    property real glow: 0
    property real wavePhase: 0
    property real lineWidth: 2.4          // outline width in screen pixels
    property real outlineFade: 1          // outline opacity (it hides under the full fill)

    implicitWidth: 128
    implicitHeight: 128

    readonly property real k: width / 24
    // the outside edge in the art's 24 x 24 units: from the right foot up over the dome, down to the left foot,
    // then along the inner arch back
    readonly property var segs: [
        [21.751, 22.607, 23.091, 23.612, 25.101, 22.942, 23.259, 21.099], [23.259, 21.099, 17.73, 15.74, 18.904, 1, 12.037, 1],
        [12.037, 1, 5.17, 1, 6.342, 15.74, 0.815, 21.1], [0.815, 21.1, -1.195, 23.109, 0.982, 23.611, 2.322, 22.606],
        [2.322, 22.606, 7.514, 19.089, 7.179, 12.892, 12.037, 12.892], [12.037, 12.892, 16.894, 12.892, 16.559, 19.089, 21.751, 22.607]
    ]
    // where each piece starts, as a fraction of the outline's length
    readonly property var segStart: [0, 0.05, 0.332, 0.614, 0.666, 0.833, 1]
    readonly property string outlinePath: {
        let p = "M 21.751 22.607";
        for (const s of segs) p += " C " + s.slice(2).join(" ");
        return p + " Z";
    }

    // colour along the outline (fraction of its length), sampled from the mark just inside its edge
    readonly property var stops: [
        [0.00, "#3687FD"], [0.10, "#438AFC"], [0.15, "#6886E6"], [0.20, "#CC5A71"], [0.25, "#EE4E46"], [0.30, "#DF673D"],
        [0.35, "#B8B339"], [0.40, "#9FBF46"], [0.45, "#74BE72"], [0.50, "#46A9A6"], [0.55, "#2D8EE3"], [0.70, "#2E89F5"],
        [0.85, "#3A86FB"], [1.00, "#3687FD"]
    ]
    function colorAt(f) {
        for (let i = 1; i < stops.length; i++) {
            if (f <= stops[i][0]) {
                const a = stops[i - 1], b = stops[i];
                const u = (f - a[0]) / Math.max(0.0001, b[0] - a[0]);
                return Qt.tint(a[1], Qt.alpha(b[1], u));
            }
        }
        return stops[stops.length - 1][1];
    }

    // points on the outline (in this item's pixels) with their colour, for effects that start from the mark
    function outlinePoints(n) {
        const out = [];
        for (let i = 0; i < n; i++) {
            const f = (i + 0.5) / n;
            let si = 0;
            while (si < segs.length - 1 && f >= segStart[si + 1]) si++;
            const u = (f - segStart[si]) / (segStart[si + 1] - segStart[si]), c = segs[si], v = 1 - u;
            const x = v * v * v * c[0] + 3 * v * v * u * c[2] + 3 * v * u * u * c[4] + u * u * u * c[6];
            const y = v * v * v * c[1] + 3 * v * v * u * c[3] + 3 * v * u * u * c[5] + u * u * u * c[7];
            out.push({ x: x * k, y: y * k, color: colorAt(f) });
        }
        return out;
    }

    // ---- glow behind everything (soft blue bloom) ----
    Shape {
        anchors.centerIn: parent
        width: mark.width * 2.6
        height: width
        opacity: mark.glow
        visible: opacity > 0.01
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: mark.width * 1.3; centerY: mark.width * 1.3
                centerRadius: mark.width * 1.3
                focalX: centerX; focalY: centerY
                GradientStop { position: 0.0; color: "#AA6FA3FF" }
                GradientStop { position: 0.35; color: "#403186FF" }
                GradientStop { position: 1.0; color: "#003186FF" }
            }
            PathRectangle { x: 0; y: 0; width: mark.width * 2.6; height: mark.width * 2.6 }
        }
    }

    // ---- the filled mark ----
    Image {
        id: fillArt
        anchors.fill: parent
        visible: false
        source: "assets/antigravity-mark.png"
        sourceSize: Qt.size(Math.max(64, Math.ceil(mark.width * 2)), Math.max(64, Math.ceil(mark.height * 2)))
        smooth: true
        mipmap: true
    }

    // the liquid: everything under a wavy line that rises from below the mark to above it
    Item {
        id: liquid
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"
                fillColor: "white"
                PathPolyline {
                    path: {
                        const pts = [];
                        const n = 28;
                        const surf = mark.fill >= 0.999 ? -mark.height * 0.3 : (0.03 + (1 - mark.fill) * 0.96) * mark.height;
                        const amp = 0.025 * mark.width * Math.sin(Math.PI * Math.min(1, mark.fill * 1.15));
                        for (let i = 0; i <= n; i++) {
                            const x = mark.width * i / n;
                            pts.push(Qt.point(x, surf + amp * Math.sin(i / n * Math.PI * 3.2 + mark.wavePhase)
                                                 + amp * 0.5 * Math.sin(i / n * Math.PI * 7.0 - mark.wavePhase * 1.7)));
                        }
                        pts.push(Qt.point(mark.width, mark.height + 4));
                        pts.push(Qt.point(0, mark.height + 4));
                        return pts;
                    }
                }
            }
        }
    }

    MultiEffect {
        anchors.fill: parent
        source: fillArt
        visible: mark.fill > 0.001
        maskEnabled: true
        maskSource: liquid
        maskThresholdMin: 0.5
        maskSpreadAtMin: 0.2
    }

    // bloom of the filled mark itself
    MultiEffect {
        anchors.fill: parent
        source: fillArt
        visible: mark.glow > 0.01 && mark.fill > 0.05
        opacity: mark.glow * 0.9
        blurEnabled: true
        blur: 1.0
        blurMax: 48
        autoPaddingEnabled: true
    }

    // ---- the outline, drawn as a pen in the mark's colours ----
    // one short piece per colour step, each a trimmed copy of the same outline (Shapes have no stroke gradient)
    Item {
        id: outline
        anchors.fill: parent
        visible: mark.draw > 0.001 && mark.outlineFade > 0.01
        opacity: mark.outlineFade
        Repeater {
            model: 24
            delegate: Shape {
                id: seg
                required property int index
                readonly property real a: index / 24
                readonly property real b: (index + 1) / 24 + 0.003
                visible: mark.draw > a
                width: 24; height: 24
                scale: mark.k
                transformOrigin: Item.TopLeft
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: mark.colorAt((seg.index + 0.5) / 24)
                    strokeWidth: mark.lineWidth / Math.max(0.01, mark.k)
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    fillColor: "transparent"
                    trim.start: seg.a
                    trim.end: Math.max(seg.a + 0.0001, Math.min(seg.b, mark.draw))
                    PathSvg { path: mark.outlinePath }
                }
            }
        }
        // the pen: a short bright stretch of line just behind the tip (no round dot), gone once the outline is closed
        Shape {
            readonly property real a: Math.min(1, mark.draw * 12) * Math.min(1, (1 - mark.draw) * 14)
            visible: mark.draw > 0.002 && mark.draw < 0.998
            opacity: a
            width: 24; height: 24
            scale: mark.k
            transformOrigin: Item.TopLeft
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Qt.tint(mark.colorAt(mark.draw), "#B3FFFFFF")
                strokeWidth: mark.lineWidth * 1.5 / Math.max(0.01, mark.k)
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                fillColor: "transparent"
                trim.start: Math.max(0, mark.draw - 0.075)
                trim.end: Math.max(Math.max(0, mark.draw - 0.075) + 0.0001, mark.draw)
                PathSvg { path: mark.outlinePath }
            }
        }
    }

    // a soft glow of the line while it is drawn
    MultiEffect {
        anchors.fill: parent
        source: outline
        visible: outline.visible
        opacity: 0.75 * mark.outlineFade
        blurEnabled: true
        blur: 0.7
        blurMax: 24
        autoPaddingEnabled: true
    }
}
