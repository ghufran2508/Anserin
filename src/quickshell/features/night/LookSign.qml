import QtQuick
import QtQuick.Shapes
import "../../"
import "."

// A look's sign: eight stars in a 56 x 44 box and the lines between them (LookEditor's bouncing stars draw the chosen one).
Item {
    id: root
    property string look: "default"
    property color color: Night.sub
    readonly property var signs: ({
        default: { stars: [[4, 4], [40, 4], [52, 4], [52, 40], [40, 40], [4, 40], [46, 14], [46, 24]], lines: [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 0], [1, 4]] },
        horizon: { stars: [[0, 36], [13, 36], [43, 36], [56, 36], [17, 24], [28, 18], [39, 24], [28, 4]], lines: [[0, 1], [1, 4], [4, 5], [5, 6], [6, 2], [2, 3]] },
        goose: { stars: [[54, 15], [44, 19], [34, 22], [27, 10], [9, 2], [21, 25], [4, 25], [13, 42]], lines: [[0, 1], [1, 2], [2, 3], [3, 4], [2, 5], [5, 6], [2, 7]] },
        planet: { stars: [[28, 7], [40, 16], [36, 33], [20, 33], [16, 16], [2, 32], [54, 14], [50, 38]], lines: [[0, 1], [1, 2], [2, 3], [3, 4], [4, 0], [5, 6]] },
        fox: { stars: [[18, 2], [8, 16], [52, 16], [29, 17], [39, 29], [18, 43], [29, 43], [26, 3]], lines: [[1, 0], [0, 3], [3, 4], [4, 2], [3, 5], [4, 6], [7, 3]] },
        moon: { stars: [[38, 2], [22, 6], [13, 22], [22, 38], [38, 42], [29, 13], [26, 22], [29, 31]], lines: [[0, 1], [1, 2], [2, 3], [3, 4], [4, 7], [7, 6], [6, 5], [5, 0]] }
    })
    readonly property var sign: signs[look] || signs.default
    width: 56; height: 44
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        opacity: 0.5
        ShapePath {
            strokeColor: root.color; strokeWidth: 1; fillColor: "transparent"
            PathSvg { path: root.sign.lines.map(l => "M" + root.sign.stars[l[0]].join(",") + "L" + root.sign.stars[l[1]].join(",")).join("") }
        }
    }
    Repeater {
        model: root.sign.stars
        Rectangle { required property var modelData; x: modelData[0] - 1.7; y: modelData[1] - 1.7; width: 3.4; height: 3.4; radius: 1.7; color: root.color }
    }
}
