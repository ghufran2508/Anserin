import QtQuick

// A value that follows `target` like a physical spring (mass 1): F = -k(x - target) - c·v. Runs a frame
// animation only while it moves, so a resting control costs nothing.
Item {
    id: sp
    visible: false
    property real target: 0
    property real value: 0
    property real velocity: 0
    property string token: "spatialDefault"
    property real eps: 0.001
    readonly property bool moving: fa.running
    property bool _ready: false
    Component.onCompleted: { value = isFinite(target) ? target : 0; _ready = true }
    onTargetChanged: if (_ready) { if (isFinite(target)) fa.running = true; else fa.running = false; }
    // jumps to v (default: the target) without moving; never assigns target, so a bound target keeps its binding
    function snap(v) {
        fa.running = false;
        const next = v === undefined ? target : v;
        value = isFinite(next) ? next : 0;
        velocity = 0;
    }
    // puts it at v (still) and lets it spring from there to the target, which may be where it already points
    function startFrom(v) {
        value = isFinite(v) ? v : target;
        velocity = 0;
        fa.running = isFinite(target) && Math.abs(value - target) >= eps;
    }
    FrameAnimation {
        id: fa
        onTriggered: {
            if (!isFinite(sp.target)) { running = false; return; }
            const dt = Math.min(frameTime, 0.05);
            const n = Math.max(1, Math.ceil(dt / 0.003));
            const h = dt / n;
            const k = ExMotion.stiffness(sp.token), c = 2 * ExMotion.damping(sp.token) * Math.sqrt(k);
            let x = isFinite(sp.value) ? sp.value : sp.target;
            let v = isFinite(sp.velocity) ? sp.velocity : 0;
            for (let i = 0; i < n; i++) { const a = -k * (x - sp.target) - c * v; v += a * h; x += v * h; }
            if (!isFinite(x) || !isFinite(v)) { x = sp.target; v = 0; running = false; }
            else if (Math.abs(x - sp.target) < sp.eps && Math.abs(v) < sp.eps * 10) { x = sp.target; v = 0; running = false; }
            sp.velocity = v; sp.value = x;
        }
    }
}
