import QtQuick
import "../../"
import "."

// A level on a thread: a star slides along it. `value` is 0..1; `moved` asks for another, the owner sets it.
Item {
    id: root
    property real value: 0
    property real step: 0.04
    property bool wheel: true            // false: the wheel only moves it with Shift (inside a page that scrolls)
    property color tone: Night.accent
    readonly property bool dragging: area.pressed
    signal pressed()
    signal moved(real v)
    signal released()
    signal stepped()                     // for the tick: every twentieth of the way
    signal lockedFull()                  // hit 100% during drag
    property int notch: -1
    property bool hitFull: false
    function move(v) {
        v = Math.max(0, Math.min(1, v));
        const n = Math.round(v * 20);
        if (notch >= 0 && n !== notch) stepped();
        notch = n;
        if (v >= 0.995 && !hitFull) { hitFull = true; lockedFull(); }
        else if (v < 0.96) hitFull = false;
        moved(v);
    }
    implicitHeight: 44

    readonly property real shown: Math.max(0, Math.min(1, knob.at))
    readonly property real starAmt: Night.horizon.starSliders
    readonly property real railH: 2.5 + starAmt * 2.5
    NightKnob { id: knob; visible: root.visible; to: Math.max(0, Math.min(1, root.value)); px: root.width; grip: area.pressed }
    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: root.railH; radius: height / 2; color: Night.hair }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width * root.shown; height: root.railH; radius: height / 2
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha(root.tone, 0.22 + root.starAmt * 0.28) }
            GradientStop { position: 0.82; color: root.tone }
            GradientStop { position: 1; color: Night.paleOf(root.tone) }
        }
    }
    NightStar {
        size: 13 + root.starAmt * 4
        accent: root.tone
        x: root.width * Math.max(-0.02, Math.min(1.02, knob.at)) - width / 2; rotation: knob.lean; anchors.verticalCenter: parent.verticalCenter
        scale: area.pressed ? 1.9 : area.containsMouse ? 1.35 : 1
        Behavior on scale { NumberAnimation { duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        function at(x) { root.move(x / width); Night.dust(root, root.width * root.shown, root.height / 2, 26); }
        onPressed: (e) => { root.hitFull = root.value >= 0.995; root.pressed(); at(e.x); }
        onPositionChanged: (e) => { if (pressed) at(e.x); }
        onReleased: { root.notch = -1; root.released(); }
        onCanceled: { root.notch = -1; root.released(); }
        onWheel: (e) => {
            if (!root.wheel && !(e.modifiers & Qt.ShiftModifier)) { e.accepted = false; return; }
            const d = e.angleDelta.y || e.angleDelta.x;
            if (d) { root.move(Math.max(0, Math.min(1, root.value)) + Math.sign(d) * root.step); root.released(); }
        }
    }
}
