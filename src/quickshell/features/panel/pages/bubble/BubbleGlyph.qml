import QtQuick
import QtQuick.Shapes

// Slowly turning geometric shape beside a BubbleMonitor detail page title.
Item {
    id: glyph
    property string kind: ""
    property color color: "transparent"
    width: 14; height: 14
    readonly property string path: {
        const c = 7, poly = (n, r, a0, sy) => {
            let d = "";
            for (let i = 0; i < n; i++) {
                const a = a0 + i * 2 * Math.PI / n;
                d += (i ? " L" : "M") + (c + Math.cos(a) * r).toFixed(2) + "," + (c + Math.sin(a) * r * (sy || 1)).toFixed(2);
            }
            return d + " Z";
        };
        if (kind === "cpu") return poly(4, 7.6, Math.PI / 4);
        if (kind === "mem") return poly(6, 7, 0);
        if (kind === "temp") return poly(3, 7.6, -Math.PI / 2);
        if (kind === "net") return "M7,0 L11.5,7 L7,14 L2.5,7 Z";
        if (kind === "disk") return poly(5, 7.2, -Math.PI / 2);
        if (kind === "app") {
            let d = "";
            for (let i = 0; i < 8; i++) {
                const a = -Math.PI / 2 + i * Math.PI / 4, r = i % 2 ? 2.6 : 7;
                d += (i ? " L" : "M") + (c + Math.cos(a) * r).toFixed(2) + "," + (c + Math.sin(a) * r).toFixed(2);
            }
            return d + " Z";
        }
        return "M5,0 L9,0 L9,5 L14,5 L14,9 L9,9 L9,14 L5,14 L5,9 L0,9 L0,5 L5,5 Z";
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: glyph.color; strokeWidth: 1; joinStyle: ShapePath.RoundJoin; fillColor: glyph.color; PathSvg { path: glyph.path } }
    }
    RotationAnimation on rotation { running: glyph.visible; loops: Animation.Infinite; from: 0; to: 360; duration: 8000 }
}
