import QtQuick

// Something that slides on a spring: it runs after `to`, goes a little past and comes back, and leans into the turn, like
// something standing loosely on its foot. `grip`: it is in the hand. `px`: how far one is, on the screen.
Item {
    id: knob
    property real to: 0
    property real px: 300
    property bool grip: false
    property real at: 0
    property real lean: 0                // degrees
    property real va: 0
    property real vl: 0
    property bool loose: false
    onToChanged: if (visible) loose = true; else rest()
    onVisibleChanged: if (!visible) rest()
    Component.onCompleted: rest()
    function rest() { loose = false; at = to; lean = va = vl = 0; }
    FrameAnimation {
        running: knob.loose && knob.visible
        onTriggered: {
            const dt = Math.min(0.033, Math.max(0.001, frameTime)) / 3, k = knob.grip ? 620 : 210, d = knob.grip ? 30 : 11;
            let x = knob.at, v = knob.va, a = knob.lean, w = knob.vl;
            for (let i = 0; i < 3; i++) {
                v += ((knob.to - x) * k - v * d) * dt; x += v * dt;
                w += ((Math.max(-40, Math.min(40, -v * knob.px * 0.07)) - a) * 210 - w * 5.5) * dt; a += w * dt;
            }
            if (Math.abs(knob.to - x) < 0.0008 && Math.abs(v) < 0.006 && Math.abs(a) < 0.25 && Math.abs(w) < 2) { knob.rest(); return; }
            knob.at = x; knob.va = v; knob.lean = a; knob.vl = w;
        }
    }
}
