import QtQuick
import QtQuick.Shapes
import "."
import "BubbleLogic.js" as B

// Scan-dot history chart for BubbleMonitor detail pages.
Item {
    id: chart
    property var pageRef
    clip: true
    property var values: []
    property real phase: pageRef ? pageRef.phase : 0
    property real sweep: pageRef ? pageRef.sweep : 0
    property var toFrac: function(v) { return B.clamp(v, 0, 100) / 100; }
    property int span: 40
    property color lineColor: pageRef ? pageRef.fgAccent : "#cba6f7"
    readonly property int used: Math.min(span, values.length - 1)
    readonly property var comet: used >= 3
        ? B.comet(values.slice(-used), values.slice(-used - 1, -1), sweep, width, height, chart.toFrac, 0.32, 8, 14) : null
    Repeater {
        model: 8
        Shape {
            id: tailPart
            required property int index
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Qt.alpha(chart.lineColor, (tailPart.index + 1) / 8)
                strokeWidth: 2.6; fillColor: "transparent"
                capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                PathSvg { path: chart.comet ? chart.comet.segs[tailPart.index] : "M0,0" }
            }
        }
    }
    BubbleDot { pageRef: chart.pageRef; visible: !!chart.comet; color: chart.lineColor; cx: chart.comet ? chart.comet.x : 0; cy: chart.comet ? chart.comet.y : 0 }
}
