import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../"
import "."

// A moving picture (the ShaderEffect put in it), drawn at `quality` of the screen's own dots every `beat` ms while it
// runs, and kept in between. `ticked` comes before each drawing, with the seconds since the last one.
Item {
    id: root
    default property Item scene
    property real quality: 0.72
    property int beat: 16
    property bool running: false
    signal ticked(real dt)
    function draw() { shot.scheduleUpdate(); }

    readonly property real dots: { const w = QsWindow.window, m = w && w.screen ? Hyprland.monitorFor(w.screen) : null; return m && m.scale > 0 ? m.scale : 1; }
    data: [
        ShaderEffectSource {
            id: shot
            anchors.fill: parent
            sourceItem: root.scene
            hideSource: true
            live: false
            smooth: true
            textureSize: Qt.size(Math.max(1, Math.round(width * root.dots * root.quality)), Math.max(1, Math.round(height * root.dots * root.quality)))
        },
        FrameAnimation {
            property real acc: 0
            property bool primed: false
            running: root.running && root.visible
            onRunningChanged: { acc = 0; primed = false; }
            onTriggered: {
                const dt = Math.max(0.001, Math.min(0.05, frameTime));
                // Full 60 Hz vsync lock when beat <= 18ms; tolerance prevents 30->20fps skipping on slower beats
                if (root.beat <= 18) {
                    primed = true;
                    root.ticked(dt);
                    shot.scheduleUpdate();
                    return;
                }
                acc += dt;
                const step = Math.max(0.015, root.beat / 1000 - 0.003);
                if (!primed || acc >= step) {
                    const send = primed ? acc : dt;
                    primed = true;
                    acc = 0;
                    root.ticked(send);
                    shot.scheduleUpdate();
                }
            }
        }
    ]
    onSceneChanged: if (scene) { scene.parent = root; scene.width = Qt.binding(() => root.width); scene.height = Qt.binding(() => root.height); }
    onVisibleChanged: if (visible) shot.scheduleUpdate()
    onWidthChanged: shot.scheduleUpdate()
    onHeightChanged: shot.scheduleUpdate()
}
