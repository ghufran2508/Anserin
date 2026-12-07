import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../"
import "."

// Full-screen Gargantua x Night Accent gravitational-collapse overlay for HorizonUser power holds.
// Lazy-loaded ONLY while holding / collapsing -> 0% idle CPU and 0 MB idle VRAM when unused.
Item {
    id: root
    property var targetScreen: null
    property real originX: 480
    property real originY: 620
    property int holdMs: 1100
    property int blackoutMs: 150
    property bool open: false
    // idle | holding | releasing | imploding | exploding | blackout | done
    property string phase: "idle"
    property string pendingAction: ""
    property real charge: 0              // 0..1 hold charge (drives UI collapse in HorizonUser)
    property real explode: 0             // 0..1 black singularity detonation
    property real flash: 0               // 0..1 implosion photon-ring flash
    property real radius: 0              // black event-horizon radius in px
    property bool blackout: false        // true once 100% of screen is covered in pure #000000
    property real time: 0
    property real shakeX: 0
    property real shakeY: 0
    property real phaseElapsed: 0
    property real blackoutElapsed: 0
    property int chargeSfxId: -1
    property int implodeSfxId: -1
    signal triggered(string actionId)

    function stopChargeSfx() {
        if (chargeSfxId >= 0) {
            Sounds.stopSfx(chargeSfxId);
            chargeSfxId = -1;
        }
    }
    function stopAllAudio() {
        stopChargeSfx();
        if (implodeSfxId >= 0) {
            Sounds.stopSfx(implodeSfxId);
            implodeSfxId = -1;
        }
    }

    function maxCornerDist(w, h) {
        return Math.hypot(Math.max(originX, w - originX), Math.max(originY, h - originY));
    }

    function begin(x, y, actionId) {
        if (phase === "imploding" || phase === "exploding" || phase === "blackout" || phase === "done") return;
        cleanupTimer.stop();
        stopAllAudio();
        originX = x;
        originY = y;
        pendingAction = actionId;
        charge = 0;
        explode = 0;
        flash = 0;
        radius = 22;
        blackout = false;
        phaseElapsed = 0;
        blackoutElapsed = 0;
        shakeX = 0; shakeY = 0;
        phase = "holding";
        open = true;
        chargeSfxId = Sounds.playUntilStopped("network/bh_charge_up.wav", 0.72, false);
    }

    function cancel() {
        stopChargeSfx();
        if (phase !== "holding") return;
        phase = "releasing";
        shakeX = 0; shakeY = 0;
    }

    function abortAll() {
        stopAllAudio();
        if (phase === "imploding" || phase === "exploding" || phase === "blackout") return;
        cleanupTimer.stop();
        phase = "idle";
        charge = 0; explode = 0; flash = 0; radius = 0;
        blackout = false; shakeX = 0; shakeY = 0;
        open = false;
    }
    Component.onDestruction: stopAllAudio()

    Timer {
        id: cleanupTimer
        interval: 1400
        onTriggered: {
            root.phase = "idle";
            root.charge = 0; root.explode = 0; root.flash = 0; root.radius = 0;
            root.blackout = false; root.shakeX = 0; root.shakeY = 0;
            root.open = false;
        }
    }

    FrameAnimation {
        running: root.open && root.phase !== "idle" && root.phase !== "done"
        onTriggered: {
            const dt = Math.max(0.001, Math.min(0.05, frameTime));
            root.time += dt;
            const win = overlayLoader.item;
            const sw = win && win.width > 0 ? win.width : 1600;
            const sh = win && win.height > 0 ? win.height : 900;

            if (root.phase === "holding") {
                root.charge = Math.min(1, root.charge + dt / Math.max(0.25, root.holdMs / 1000));
                root.radius = 22 + Math.pow(root.charge, 1.42) * 155;
                const amp = Math.pow(root.charge, 2.2) * 9.5;
                root.shakeX = (Math.random() - 0.5) * amp;
                root.shakeY = (Math.random() - 0.5) * amp;
                if (root.charge >= 1) {
                    root.stopAllAudio();
                    root.phase = "imploding";
                    root.phaseElapsed = 0;
                    root.implodeSfxId = Sounds.playUntilStopped("network/bh_power_off_implode.wav", 0.90, false);
                }
            } else if (root.phase === "releasing") {
                root.charge = Math.max(0, root.charge - dt * 4.2);
                root.radius = root.charge > 0.002 ? 22 + Math.pow(root.charge, 1.42) * 155 : 0;
                root.shakeX = 0; root.shakeY = 0;
                if (root.charge <= 0.001) {
                    root.charge = 0; root.radius = 0;
                    root.phase = "idle";
                    root.open = false;
                }
            } else if (root.phase === "imploding") {
                root.phaseElapsed += dt;
                const p = Math.min(1, root.phaseElapsed / 0.075);
                root.radius = 178 * (1 - 0.55 * p);
                root.flash = Math.sin(p * Math.PI);
                const amp = 13 + 9 * p;
                root.shakeX = (Math.random() - 0.5) * amp;
                root.shakeY = (Math.random() - 0.5) * amp;
                if (p >= 1) {
                    root.phase = "exploding";
                    root.phaseElapsed = 0;
                }
            } else if (root.phase === "exploding") {
                root.phaseElapsed += dt;
                const p = Math.min(1, root.phaseElapsed / 0.235);
                const ease = 1 - Math.pow(1 - p, 3.2);
                const fullR = root.maxCornerDist(sw, sh) * 1.12;
                root.radius = 75 + (fullR - 75) * ease;
                root.explode = ease;
                root.flash = Math.max(0, 1 - p * 4.0) * 0.9;
                const amp = (1 - p) * 14;
                root.shakeX = (Math.random() - 0.5) * amp;
                root.shakeY = (Math.random() - 0.5) * amp;
                if (p >= 1) {
                    // 100% black screen coverage reached -> lock pure #000000 and start exact 150ms timer!
                    root.blackout = true;
                    root.blackoutElapsed = 0;
                    root.shakeX = 0; root.shakeY = 0;
                    root.phase = "blackout";
                }
            } else if (root.phase === "blackout") {
                root.blackoutElapsed += dt;
                if (root.blackoutElapsed >= root.blackoutMs / 1000) {
                    root.phase = "done";
                    const act = root.pendingAction;
                    cleanupTimer.restart();
                    root.triggered(act);
                }
            }
        }
    }

    Loader {
        id: overlayLoader
        active: root.open
        sourceComponent: PanelWindow {
            screen: root.targetScreen || (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            WlrLayershell.namespace: "anserin-night-blackhole"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            // Click-through so pointer release/cancel ALWAYS stays with HorizonUser's MouseArea!
            mask: Region {}

            ShaderEffect {
                anchors.fill: parent
                visible: !root.blackout
                property vector2d size: Qt.vector2d(width, height)
                property color accent: Night.accent
                property vector2d center: Qt.vector2d(root.originX, root.originY)
                property real time: root.time
                property real charge: root.charge
                property real radius: root.radius
                property real explode: root.explode
                property real flash: root.flash
                fragmentShader: Night.shaders + "blackhole.frag.qsb"
            }
            Rectangle {
                anchors.fill: parent
                color: "#000000"
                visible: root.blackout
            }
        }
    }
}
