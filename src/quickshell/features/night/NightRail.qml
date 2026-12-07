import QtQuick
import "../../"
import "."

// A level on a thread: a star slides along it. `value` is 0..1; `moved` asks for another, the owner sets it.
Item {
    id: root
    property real value: 0
    property real step: 0.04
    property bool wheel: true            // false: the wheel only moves it with Shift (inside a page that scrolls)
    readonly property bool dragging: area.pressed
    signal moved(real v)
    signal released()
    signal stepped()                     // for the tick: every twentieth of the way
    property int notch: -1
    function move(v) {
        v = Math.max(0, Math.min(1, v));
        const n = Math.round(v * 20);
        if (notch >= 0 && n !== notch) stepped();
        notch = n;
        moved(v);
    }
    implicitHeight: 44

    readonly property real shown: Math.max(0, Math.min(1, value))
    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 3; radius: 1.5; color: Night.hair }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width * root.shown; height: 3; radius: 1.5
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha(Night.accent, 0.18) }
            GradientStop { position: 1; color: Night.pale }
        }
    }
    NightStar {
        size: 14
        x: root.width * root.shown - width / 2; anchors.verticalCenter: parent.verticalCenter
        scale: area.pressed ? 1.9 : area.containsMouse ? 1.35 : 1
        Behavior on scale { NumberAnimation { duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        function at(x) { root.move(x / width); }
        onPressed: (e) => at(e.x)
        onPositionChanged: (e) => { if (pressed) at(e.x); }
        onReleased: root.released()
        onCanceled: root.released()
        onWheel: (e) => {
            if (!root.wheel && !(e.modifiers & Qt.ShiftModifier)) { e.accepted = false; return; }
            const d = e.angleDelta.y || e.angleDelta.x;
            if (d) { root.move(root.shown + Math.sign(d) * root.step); root.released(); }
        }
    }
}
