import QtQuick
import "../../"
import "."

// One part of a page: it comes up into place a moment after the one above it.
Item {
    id: root
    property int turn: 0
    default property alias content: inner.data
    implicitWidth: parent ? parent.width : 0
    width: implicitWidth
    implicitHeight: inner.childrenRect.height
    height: implicitHeight
    property real up: 0
    Item {
        id: inner
        width: parent.width; height: parent.height
        opacity: root.up
        transform: Translate { y: 16 * (1 - root.up) }
    }
    SequentialAnimation {
        running: true
        PauseAnimation { duration: Math.min(5, root.turn) * 50 }
        NumberAnimation { target: root; property: "up"; to: 1; duration: 550; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.out }
    }
}
