import QtQuick

// The wheel or a swipe, one step at a time: 1 down, -1 up.
WheelHandler {
    property double last: 0
    property real sum: 0
    signal stepped(int d)
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: (e) => {
        const now = Date.now();
        if (now - last > 400) sum = 0;
        sum += e.angleDelta.y;
        if (now - last < 170 || Math.abs(sum) < 60) return;
        const d = sum < 0 ? 1 : -1;
        sum = 0; last = now;
        stepped(d);
    }
}
