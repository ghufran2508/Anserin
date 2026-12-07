import QtQuick
import QtQuick.Shapes
import "../../"
import "."

// A constellation's picture: the animal's outline, as on an old star chart, and the lines between its stars, drawn one
// after another each time `playing` starts. Its own units; `scale` sizes it. The stars are the look's own buttons.
Item {
    id: root
    property string outline: ""
    property string detail: ""
    property var points: []              // [[x, y]]
    property var bones: []               // [[from, to]], into points
    property var lit: null               // one bool a bone; without it all are lit alike
    property bool playing: true
    property real clock: 0               // ms since it began
    transformOrigin: Item.TopLeft
    onPlayingChanged: if (playing) play.restart()
    NumberAnimation { id: play; target: root; property: "clock"; from: 0; to: 1800; duration: 1800; running: root.playing }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        opacity: Math.max(0, Math.min(1, (root.clock - 500) / 1200))
        ShapePath { fillColor: Qt.alpha(Night.accent, 0.025); strokeColor: Qt.alpha(Night.pale, 0.34); strokeWidth: 0.7; PathSvg { path: root.outline } }
        ShapePath { fillColor: "transparent"; strokeColor: Qt.alpha(Night.pale, 0.2); strokeWidth: 0.7; PathSvg { path: root.detail } }
    }
    Repeater {
        model: root.bones
        Rectangle {
            required property var modelData
            required property int index
            readonly property var a: root.points[modelData[0]]
            readonly property var b: root.points[modelData[1]]
            readonly property bool on: root.lit !== null && root.lit[index] === true
            readonly property real t: Math.max(0, Math.min(1, (root.clock - 150 - 60 * index) / 900))
            x: a[0]; y: a[1] - height / 2
            width: Math.hypot(b[0] - a[0], b[1] - a[1]) * (1 - Math.pow(1 - t, 4))
            height: (on ? 1.6 : 1.1) / Math.max(0.1, root.scale)
            transformOrigin: Item.Left
            rotation: Math.atan2(b[1] - a[1], b[0] - a[0]) * 180 / Math.PI
            color: Night.pale
            antialiasing: true
            opacity: root.lit === null ? 0.7 : on ? 0.95 : 0.22
            Behavior on opacity { NumberAnimation { duration: 500 } }
        }
    }
}
