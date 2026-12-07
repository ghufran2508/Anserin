import QtQuick
import "../../"
import "."

// Eight stars that draw the chosen look's sign. fly() throws them, one by one, to where the next sign is; each lands and
// bounces until it rests. Nothing runs once they have.
Item {
    id: root
    property var at: []                  // where each one is
    property var from: []
    property var to: []
    property var turn: []
    property var lines: []
    property real gap: 70
    property real flight: 460
    readonly property real rest: 900
    property bool small: false           // only a hop on the spot
    property real t: 0

    function place(points) { clock.running = false; at = points; lines = []; }
    function fly(points, joins, hop) {
        const start = at.length === points.length ? at : points;
        const down = points[0][1] >= start[0][1], order = [], who = start.map((_, i) => i);
        who.sort((a, b) => (down ? -1 : 1) * (start[a][1] - start[b][1])).forEach((i, k) => order[i] = k);
        small = hop === true; gap = small ? 45 : 70; flight = small ? 300 : 460;
        from = start.map(p => p.slice()); to = points; turn = order; lines = joins; t = 0;
        clock.running = true;
    }
    function unit(x) { return Math.max(0, Math.min(1, x)); }
    function mix(a, b, k) { return a + (b - a) * k; }
    FrameAnimation {
        id: clock
        running: false
        onTriggered: {
            root.t += Math.min(50, frameTime * 1000);
            if (root.t >= root.gap * 7 + root.flight + root.rest) running = false;
            root.step();
        }
    }
    function step() {
        const now = [];
        for (let i = 0; i < to.length; i++) {
            const a = from[i], b = to[i], since = t - turn[i] * gap, u = unit(since / flight), v = u * u * (3 - 2 * u), far = Math.abs(b[1] - a[1]);
            const h = small ? 13 : 26 + far * 0.18, side = small ? 0 : 34 + far * 0.12;
            const after = u === 1 ? unit((since - flight) / rest) : 1, left = (1 - after) * (1 - after);
            const boing = Math.abs(Math.sin(after * Math.PI * 3)) * (small ? 5 : 15) * left, flat = Math.max(0, Math.cos(after * Math.PI * 6)) * 0.45 * left;
            const x = mix(a[0], b[0], v) - 4 * side * v * (1 - v), y = mix(a[1], b[1], v) - 4 * h * v * (1 - v) - boing;
            now.push([x, y]);
            const s = stars.itemAt(i);
            if (s) { s.flatX = 1 + flat; s.flatY = 1 - flat; s.rotation = v * 180; }
        }
        at = now;
    }
    // how much of a line is drawn: it grows once both of its stars are down
    function grown(l) { return clock.running ? unit((t - Math.max(turn[l[0]], turn[l[1]]) * gap - flight) / 260) : 1; }

    Repeater {
        model: root.lines.length
        Rectangle {
            required property int index
            readonly property var l: root.lines[index] || [0, 0]
            readonly property var a: root.at[l[0]] || [0, 0]
            readonly property var b: root.at[l[1]] || [0, 0]
            x: a[0]; y: a[1] - 0.5
            height: 1
            width: Math.hypot(b[0] - a[0], b[1] - a[1]) * root.grown(l)
            color: Night.accent; opacity: 0.6
            transformOrigin: Item.Left
            rotation: Math.atan2(b[1] - a[1], b[0] - a[0]) * 180 / Math.PI
            antialiasing: true
        }
    }
    Repeater {
        id: stars
        model: 8
        NightStar {
            id: star
            required property int index
            property real flatX: 1
            property real flatY: 1
            size: 12
            x: root.at[index] ? root.at[index][0] - width / 2 : 0
            y: root.at[index] ? root.at[index][1] - height / 2 : 0
            visible: root.at.length === 8
            transform: Scale { origin.x: star.width / 2; origin.y: star.height / 2; xScale: star.flatX; yScale: star.flatY }
        }
    }
}
