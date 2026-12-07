import QtQuick
import "../../"
import "."

// A star on its way from one place to another, by the near way with a little bend in it, its tail where it has just been.
// Once there it waits, circling, until it is told how it ended.
Item {
    id: root
    property point from: Qt.point(0, 0)
    property point to: Qt.point(0, 0)
    property real bend: 0.16             // how far it goes off the straight way, as a share of it
    property int ms: 1050
    property bool going: false
    property bool there: false
    property real t: 0                   // seconds
    property real left_: 1               // it fades when it comes to nothing
    signal landed()
    function fly(a, b) { from = a; to = b; t = 0; left_ = 1; there = false; fading.stop(); going = true; }
    function end() { going = there = false; }
    function fail() { if (going) fading.restart(); }
    onVisibleChanged: if (!visible) end()
    SequentialAnimation { id: fading; NumberAnimation { target: root; property: "left_"; to: 0; duration: 350 } ScriptAction { script: root.end() } }

    function at(s) {
        const u0 = Math.max(0, Math.min(1, s * 1000 / ms)), u = 0.34 * u0 + 0.66 * Math.pow(u0, 2.6), m = 1 - u, dx = to.x - from.x, dy = to.y - from.y;
        const cx = (from.x + to.x) / 2 - dy * bend, cy = (from.y + to.y) / 2 + dx * bend, w = Math.max(0, s - ms / 1000), k = Math.min(1, w * 1.4);
        return [m * m * from.x + 2 * m * u * cx + u * u * to.x + 15 * k * Math.sin(w * 4.2), m * m * from.y + 2 * m * u * cy + u * u * to.y + 7 * k * Math.sin(w * 8.4)];
    }
    FrameAnimation { running: root.going && root.visible; onTriggered: root.step(Math.min(0.05, frameTime)) }
    function step(dt) {
        t += dt;
        const n = tail.count;
        let a = at(Math.max(0, t - 0.36));
        for (let i = 0; i < n; i++) {
            const b = at(Math.max(0, t - 0.36 * (1 - (i + 1) / n))), s = tail.itemAt(i), dx = b[0] - a[0], dy = b[1] - a[1];
            if (s) { s.x = a[0]; s.y = a[1]; s.width = Math.hypot(dx, dy) + 0.5; s.turn = Math.atan2(dy, dx) * 57.2958; }
            a = b;
        }
        head.x = a[0] - head.width / 2; head.y = a[1] - head.height / 2;
        if (Math.random() < 0.45) Night.fx(root, a[0], a[1], (l, x, y) => l.dust(x, y, 18, 0.8 * left_));
        if (!there && t * 1000 >= ms) { there = true; landed(); }
    }
    Item {
        visible: root.going
        opacity: root.left_
        Repeater {
            id: tail
            model: 24
            Item {
                id: bit
                required property int index
                readonly property real k: (index + 1) / 24
                property real turn: 0
                height: 1
                transform: Rotation { angle: bit.turn }
                Rectangle { y: -height / 2; width: parent.width; height: 9 * Math.pow(bit.k, 1.3); color: Night.accent; opacity: 0.10 * bit.k; antialiasing: true }
                Rectangle { y: -height / 2; width: parent.width; height: 3.4 * Math.pow(bit.k, 1.3); color: Qt.tint(Night.accent, Qt.rgba(1, 1, 1, 0.8 * bit.k)); opacity: 0.9 * Math.pow(bit.k, 2.2); antialiasing: true }
            }
        }
        NightStar { id: head; size: 28; rotation: root.t * 90 }
    }
}
