import QtQuick
import "../../"

// 1240ms GPU Circular Cutout Theme Reveal Overlay (zero idle GPU cost when inactive).
// Captures the host's OLD theme into an offscreen ShaderEffectSource right before ThemeBackend
// commits new colors, then sweeps a razor-smooth expanding circular cutout across the surface.
Item {
    id: reveal

    required property Item sourceItem
    property bool hostActive: true

    property bool active: false
    property real cx: width * 0.5
    property real cy: height * 0.5
    property real rad: 0
    property real maxRad: 1200

    visible: active
    z: 999

    ShaderEffectSource {
        id: oldSnap
        sourceItem: reveal.sourceItem
        live: false
        hideSource: false
        visible: false
        smooth: true
    }

    ShaderEffect {
        anchors.fill: parent
        visible: reveal.active
        fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/transitions/circle_reveal.frag.qsb"

        property variant oldSnap: oldSnap
        property color rimColor: ThemeBackend.mauve
        property vector2d itemSize: Qt.vector2d(Math.max(1, width), Math.max(1, height))
        property vector2d centerPx: Qt.vector2d(reveal.cx, reveal.cy)
        property real radiusPx: reveal.rad
        property real featherPx: 1.6
    }

    NumberAnimation {
        id: sweepAnim
        target: reveal
        property: "rad"
        from: 0
        to: reveal.maxRad
        duration: 1240
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.22, 0.0, 0.12, 1.0, 1.0, 1.0]
        onFinished: reveal.active = false
    }

    Connections {
        target: ThemeBackend
        function onThemeRevealCapture(gx, gy) {
            if (!reveal.hostActive || !reveal.sourceItem || reveal.width < 8 || reveal.height < 8) return;
            sweepAnim.stop();
            let lx = reveal.width * 0.5;
            let ly = reveal.height * 0.5;
            if (gx >= 0 && gy >= 0) {
                const pt = reveal.mapFromItem(null, gx, gy);
                lx = Math.max(0, Math.min(reveal.width, pt.x));
                ly = Math.max(0, Math.min(reveal.height, pt.y));
            }
            reveal.cx = lx;
            reveal.cy = ly;
            const dx = Math.max(lx, reveal.width - lx);
            const dy = Math.max(ly, reveal.height - ly);
            reveal.maxRad = Math.hypot(dx, dy) + 28;
            reveal.rad = 0;
            reveal.active = true;
            oldSnap.scheduleUpdate();
        }
        function onThemeRevealSweep() {
            if (!reveal.active) return;
            sweepAnim.restart();
        }
    }
}
