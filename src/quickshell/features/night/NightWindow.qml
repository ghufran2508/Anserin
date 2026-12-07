import QtQuick
import "../../"
import "."

// A tall window of night joined to one screen edge, opening as a star. What it holds goes on the part of it that is on
// the screen; the window itself runs 40 px past the edge, so that end's corners are never seen.
Item {
    id: root
    property string edge: "left"
    property real open: 1                // 0 closed, 1 open
    property real seed: 2.3
    property bool running: true
    property bool calm: false
    default property alias content: inner.data
    readonly property bool hovered: hover.hovered
    readonly property real beyond: 40
    readonly property real pad: 36       // its light

    HoverHandler { id: hover }
    Item {
        anchors.fill: parent; anchors.margins: -root.pad
        visible: root.open > 0.001
        layer.enabled: root.open > 0.001 && root.open < 0.999
        layer.smooth: true
        layer.effect: ShaderEffect {
            property vector2d size: Qt.vector2d(width, height)
            property color accent: Night.accent
            property real open: root.open
            fragmentShader: Night.shaders + "iris.frag.qsb"
        }
        NightSky {
            anchors.fill: parent; anchors.margins: root.pad
            anchors.leftMargin: root.edge === "left" ? root.pad - root.beyond : root.pad
            anchors.rightMargin: root.edge === "right" ? root.pad - root.beyond : root.pad
            seed: root.seed
            running: root.running && root.visible
            calm: root.calm || root.open < 0.999
        }
        Item {
            id: inner
            anchors.fill: parent; anchors.margins: root.pad
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }   // a press on the night stays in it
        }
    }
}
