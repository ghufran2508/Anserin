import QtQuick

// The wheel or a swipe, one step at a time: 1 down, -1 up. Discrete mouse wheel steps immediately (matching PanelSideWheel).
Item {
    id: root
    anchors.fill: parent
    signal stepped(int d)
    property real wheelAcc: 0
    property double lastTouch: 0

    function scrolled(e, horizontal) {
        const x = e.angleDelta.x, y = e.angleDelta.y;
        if (horizontal !== (Math.abs(x) >= Math.abs(y))) return;
        const d = horizontal ? x : y;
        if (d === 0) return;
        // Discrete mouse wheel notches (multiples of 120): immediate response, zero artificial delay
        if (!swipeIdle.running && Math.abs(d) % 120 === 0) {
            stepped(d < 0 ? 1 : -1);
            e.accepted = true;
            return;
        }
        // Smooth touchpad / virtual pointer deltas: accumulate crisply
        const now = Date.now();
        if (now - lastTouch > 350) wheelAcc = 0;
        lastTouch = now;
        const locked = swipeIdle.locked;
        swipeIdle.restart();
        if (locked) { e.accepted = true; return; }
        wheelAcc += d;
        if (Math.abs(wheelAcc) < 60) { e.accepted = true; return; }
        stepped(wheelAcc < 0 ? 1 : -1);
        wheelAcc = 0;
        swipeIdle.locked = true;
        e.accepted = true;
    }

    Timer {
        id: swipeIdle
        property bool locked: false
        interval: 160
        onTriggered: { locked = false; root.wheelAcc = 0; }
    }
    WheelHandler {
        enabled: root.enabled
        orientation: Qt.Vertical
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (e) => root.scrolled(e, false)
    }
    WheelHandler {
        enabled: root.enabled
        orientation: Qt.Horizontal
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (e) => root.scrolled(e, true)
    }
}
