import QtQuick
import "../../"
import "."

// A switch swells as it comes on, and shrinks as it goes off; either way it settles where it was.
Item {
    id: root
    property Item target
    function play(on) { grow.stop(); shrink.stop(); target.scale = Qt.binding(() => root.k); if (on) grow.start(); else shrink.start(); }
    property real k: 1
    SequentialAnimation {
        id: grow
        NumberAnimation { target: root; property: "k"; to: 1.75; duration: 160; easing.type: Easing.InOutSine }
        NumberAnimation { target: root; property: "k"; to: 0.88; duration: 160; easing.type: Easing.InOutSine }
        NumberAnimation { target: root; property: "k"; to: 1.12; duration: 160; easing.type: Easing.InOutSine }
        NumberAnimation { target: root; property: "k"; to: 1; duration: 200; easing.type: Easing.InOutSine }
    }
    SequentialAnimation {
        id: shrink
        NumberAnimation { target: root; property: "k"; to: 0.3; duration: 150; easing.type: Easing.InOutSine }
        NumberAnimation { target: root; property: "k"; to: 1.12; duration: 170; easing.type: Easing.InOutSine }
        NumberAnimation { target: root; property: "k"; to: 1; duration: 200; easing.type: Easing.InOutSine }
    }
}
