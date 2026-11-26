import QtQuick
import QtQuick.Shapes
import QtQuick.Window
import "../../../../"

// Toy -> Eyes: classic black-and-white cartoon eyes whose pupils continuously track the mouse cursor.
// Transparent background so the eyes float directly on the desktop. Stops tracking when hidden or fullscreen.
Item {
    id: root

    property var widgetWindow: null
    property string variant: "default"

    readonly property real minWidth: 96
    readonly property real minHeight: 60
    readonly property real minAspect: 1.2
    readonly property real maxAspect: 2.2

    readonly property bool onDesktop: widgetWindow !== null
    readonly property bool screenFullscreen: onDesktop && widgetWindow.screen ? ScreenEdges.fullscreen(widgetWindow.screen) : false
    readonly property bool trackingActive: visible && !screenFullscreen && !Config.sessionLocked

    property bool _subscribed: false
    function syncSubscription() {
        const want = root.trackingActive;
        if (want && !_subscribed) {
            _subscribed = true;
            CursorTracker.acquire();
        } else if (!want && _subscribed) {
            _subscribed = false;
            CursorTracker.release();
        }
    }
    onTrackingActiveChanged: syncSubscription()
    Component.onCompleted: syncSubscription()
    Component.onDestruction: {
        if (_subscribed) {
            _subscribed = false;
            CursorTracker.release();
        }
    }

    // Geometry: two slightly vertical ovals side by side with thick solid black outlines
    readonly property real eyeGap: Math.max(4, Math.min(width * 0.06, height * 0.10))
    readonly property real eyeW: Math.max(24, (width - eyeGap) * 0.5)
    readonly property real eyeH: Math.max(30, Math.min(height, eyeW * 1.32))
    readonly property real topY: (height - eyeH) * 0.5
    readonly property real strokeW: Math.max(4, Math.min(eyeW, eyeH) * 0.115)

    // Convert global Hyprland cursor coordinates into this widget's local coordinate frame
    readonly property real localCursorX: {
        if (!root.trackingActive || !CursorTracker.hasPosition) return width * 0.5;
        let wx = 0, wy = 0, rot = 0;
        if (root.widgetWindow) {
            const w = root.widgetWindow;
            const scr = w.screen;
            const boxW = (w.implicitWidth > 0) ? (w.implicitWidth - (w.auraMargin || 0) * 2) : root.width;
            const boxH = (w.implicitHeight > 0) ? (w.implicitHeight - (w.auraMargin || 0) * 2) : root.height;
            wx = (scr ? scr.x : 0) + w.shownX + boxW * 0.5;
            wy = (scr ? scr.y : 0) + w.shownY + boxH * 0.5;
            rot = w.wRotation || 0;
        } else {
            const win = root.Window.window;
            const scr = win && win.screen ? win.screen : null;
            const pt = root.mapToItem(null, root.width * 0.5, root.height * 0.5);
            wx = (scr ? scr.x : 0) + (win ? win.x : 0) + pt.x;
            wy = (scr ? scr.y : 0) + (win ? win.y : 0) + pt.y;
        }
        const dx = CursorTracker.cursorX - wx;
        const dy = CursorTracker.cursorY - wy;
        if (rot === 0) return root.width * 0.5 + dx;
        const rad = -rot * Math.PI / 180;
        return root.width * 0.5 + (dx * Math.cos(rad) - dy * Math.sin(rad));
    }

    readonly property real localCursorY: {
        if (!root.trackingActive || !CursorTracker.hasPosition) return height * 0.62;
        let wx = 0, wy = 0, rot = 0;
        if (root.widgetWindow) {
            const w = root.widgetWindow;
            const scr = w.screen;
            const boxW = (w.implicitWidth > 0) ? (w.implicitWidth - (w.auraMargin || 0) * 2) : root.width;
            const boxH = (w.implicitHeight > 0) ? (w.implicitHeight - (w.auraMargin || 0) * 2) : root.height;
            wx = (scr ? scr.x : 0) + w.shownX + boxW * 0.5;
            wy = (scr ? scr.y : 0) + w.shownY + boxH * 0.5;
            rot = w.wRotation || 0;
        } else {
            const win = root.Window.window;
            const scr = win && win.screen ? win.screen : null;
            const pt = root.mapToItem(null, root.width * 0.5, root.height * 0.5);
            wx = (scr ? scr.x : 0) + (win ? win.x : 0) + pt.x;
            wy = (scr ? scr.y : 0) + (win ? win.y : 0) + pt.y;
        }
        const dx = CursorTracker.cursorX - wx;
        const dy = CursorTracker.cursorY - wy;
        if (rot === 0) return root.height * 0.5 + dy;
        const rad = -rot * Math.PI / 180;
        return root.height * 0.5 + (dx * Math.sin(rad) + dy * Math.cos(rad));
    }

    Repeater {
        model: 2
        delegate: Item {
            id: eye
            required property int index
            x: index === 0 ? 0 : (root.eyeW + root.eyeGap)
            y: root.topY
            width: root.eyeW
            height: root.eyeH

            readonly property real rx: Math.max(8, (width - root.strokeW) * 0.5)
            readonly property real ry: Math.max(10, (height - root.strokeW) * 0.5)
            readonly property real pupilR: Math.max(4, Math.min(rx, ry) * 0.28)
            readonly property real marginPad: Math.max(3, root.strokeW * 0.35)
            readonly property real maxRx: Math.max(1, rx - pupilR - marginPad)
            readonly property real maxRy: Math.max(1, ry - pupilR - marginPad)

            readonly property real relX: root.localCursorX - (eye.x + eye.width * 0.5)
            readonly property real relY: root.localCursorY - (eye.y + eye.height * 0.5)
            readonly property real normDist: Math.hypot(relX / maxRx, relY / maxRy)

            readonly property real targetOffX: normDist > 1 ? (relX / normDist) : relX
            readonly property real targetOffY: normDist > 1 ? (relY / normDist) : relY

            property real offX: targetOffX
            property real offY: targetOffY
            Behavior on offX {
                enabled: root.trackingActive
                SpringAnimation { spring: 22; damping: 0.82; epsilon: 0.2 }
            }
            Behavior on offY {
                enabled: root.trackingActive
                SpringAnimation { spring: 22; damping: 0.82; epsilon: 0.2 }
            }

            // Crisp vector white oval with thick pure-black outline
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: "#ffffff"
                    strokeColor: "#000000"
                    strokeWidth: root.strokeW
                    PathAngleArc {
                        centerX: eye.width * 0.5
                        centerY: eye.height * 0.5
                        radiusX: eye.rx
                        radiusY: eye.ry
                        startAngle: 0
                        sweepAngle: 360
                    }
                }
            }

            // Solid pure-black round pupil
            Rectangle {
                width: eye.pupilR * 2
                height: eye.pupilR * 2
                radius: eye.pupilR
                color: "#000000"
                x: eye.width * 0.5 + eye.offX - eye.pupilR
                y: eye.height * 0.5 + eye.offY - eye.pupilR
            }
        }
    }
}
