import QtQuick

// Wheel & touchpad swipe stepper over BlankPanel's right sidebar.
Item {
    id: sideWheel
    property var panelHost

    property real wheelAcc: 0
    function step(dir) {
        if (panelHost.fileMode) panelHost.stepPlace(dir);
        else panelHost.setPage(panelHost.page + dir, true);
    }
    function scrolled(e, horizontal) {
        const x = e.angleDelta.x, y = e.angleDelta.y;
        if (horizontal !== (Math.abs(x) >= Math.abs(y))) return;
        const d = horizontal ? x : y;
        if (d === 0) return;
        if (!swipeIdle.running && Math.abs(d) % 120 === 0) { step(d < 0 ? 1 : -1); return; }
        if (Math.abs(d) >= 120) return;
        const locked = swipeIdle.locked;
        swipeIdle.restart();
        if (locked) return;
        wheelAcc += d;
        if (Math.abs(wheelAcc) < 120) return;
        step(wheelAcc < 0 ? 1 : -1);
        wheelAcc = 0;
        swipeIdle.locked = true;
    }

    Timer {
        id: swipeIdle
        property bool locked: false
        interval: 220
        onTriggered: { locked = false; sideWheel.wheelAcc = 0; }
    }
    WheelHandler {
        orientation: Qt.Vertical
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (e) => sideWheel.scrolled(e, false)
    }
    WheelHandler {
        orientation: Qt.Horizontal
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (e) => sideWheel.scrolled(e, true)
    }
}
