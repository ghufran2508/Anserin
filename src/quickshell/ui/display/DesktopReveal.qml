import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../"

// One window per screen above everything (ThemeReveal.qml drives it). It takes a still picture of its screen,
// shows it while the desktop underneath changes, then a circle cut into it (centred on ThemeReveal's origin, in
// global coordinates, so one circle crosses every screen) shows the new look. Clicks pass through. Loaded only
// while a reveal runs; its namespace has no open/close animation (config/terminal/desktop-profile.lua).
Variants {
    model: Quickshell.screens

    PanelWindow {
        id: win
        required property var modelData
        screen: modelData

        WlrLayershell.namespace: "anserin-theme-reveal"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        focusable: false
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        mask: Region {}

        property bool reported: false
        function report(ok) {
            if (reported) return;
            reported = true;
            ThemeReveal.screenCaptured(win.modelData.name, ok);
        }

        ScreencopyView {
            id: shot
            anchors.fill: parent
            captureSource: win.modelData
            // live until the first frame is in (live starts the capture cleanly); the picture is then frozen in
            // snapSource, and the stream stops once the picture covers the screen
            live: !ThemeReveal.covering
            paintCursor: false
            onHasContentChanged: if (hasContent) settle.restart()
        }
        // one frame for the texture to be in place before the picture is used
        Timer { id: settle; interval: 16; onTriggered: { snapSource.scheduleUpdate(); win.report(true); } }
        Timer { interval: 600; running: true; onTriggered: win.report(shot.hasContent) }

        ShaderEffectSource {
            id: snapSource
            sourceItem: shot
            live: false
            hideSource: true
            visible: false
        }

        ShaderEffect {
            anchors.fill: parent
            visible: ThemeReveal.covering && shot.hasContent
            fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/transitions/circle_reveal.frag.qsb"
            property variant oldSnap: snapSource
            property color rimColor: ThemeBackend.mauve
            property vector2d itemSize: Qt.vector2d(Math.max(1, width), Math.max(1, height))
            property vector2d centerPx: Qt.vector2d(ThemeReveal.originX - win.modelData.x, ThemeReveal.originY - win.modelData.y)
            property real radiusPx: ThemeReveal.radius
            property real featherPx: 1.6
        }
    }
}
