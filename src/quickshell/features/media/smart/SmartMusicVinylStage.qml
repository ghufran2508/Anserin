import QtQuick
import QtQuick.Effects
import "../../../"
import "../../../ui/expressive"

// Right Architectural Vinyl Disc (340 x 340) + Interactive Glowing Progress Arc (R = 178):
// - Drag/click the curved left semicircle arc to seek (shows floating frosted time preview badge).
// - Click inside the vinyl disc to play/pause with tactile spring compression.
// - Features smooth analog inertia spin, concentric micro-grooves, fixed studio specular sheen,
//   and subtle Cava bass-reactive halo behind the record.
Item {
    id: vinyl

    property var st: null
    width: 396
    height: 396

    readonly property real discSize: 340
    readonly property real discRadius: 170
    readonly property real arcRadius: 179
    readonly property real cx: width * 0.5
    readonly property real cy: height * 0.5

    property bool arcHovered: false
    property bool arcDragging: false
    property bool discHovered: false
    property bool discPressed: false
    property real scrubFrac: 0.0

    readonly property real shownFrac: arcDragging ? scrubFrac : (st ? st.progressFrac : 0.0)
    // Angle along left semicircle: top (-PI/2) -> left (-PI) -> bottom (-3*PI/2 == +PI/2)
    readonly property real headAngle: -Math.PI * 0.5 - Math.PI * shownFrac
    readonly property real headX: cx + Math.cos(headAngle) * arcRadius
    readonly property real headY: cy + Math.sin(headAngle) * arcRadius

    readonly property color arcColor: st ? st.accent : ThemeBackend.mauve
    readonly property color trackColor: st
        ? (st.isLight ? Qt.rgba(0.10, 0.14, 0.22, 0.14) : Qt.rgba(1, 1, 1, 0.14))
        : Qt.rgba(1, 1, 1, 0.14)

    function fracFromPoint(mx, my) {
        const dx = mx - cx;
        const dy = my - cy;
        // Reflect X so left semicircle spans [-PI/2 .. +PI/2] smoothly with zero branch-cut jump
        const ang = Math.atan2(dy, -dx);
        return Math.max(0.0, Math.min(1.0, (ang + Math.PI * 0.5) / Math.PI));
    }

    function hitRegion(mx, my) {
        const dx = mx - cx;
        const dy = my - cy;
        const dist = Math.hypot(dx, dy);
        if (dist >= 164 && dist <= 202 && dx <= 16) return "arc";
        if (dist < 164) return "disc";
        return "none";
    }

    // 1. Interactive Glowing Semicircle Progress Arc
    Canvas {
        id: arcCanvas
        anchors.fill: parent
        readonly property real shown: vinyl.shownFrac
        readonly property bool hi: vinyl.arcHovered || vinyl.arcDragging
        readonly property real energy: vinyl.st && vinyl.st.playing ? vinyl.st.bassEnergy : 0.0
        readonly property string colKey: vinyl.arcColor.toString() + "|" + vinyl.trackColor.toString() + "|" + (vinyl.st ? vinyl.st.isLight : false)
        onShownChanged: requestPaint()
        onHiChanged: requestPaint()
        onEnergyChanged: requestPaint()
        onColKeyChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const cx = vinyl.cx;
            const cy = vinyl.cy;
            const R = vinyl.arcRadius;
            const ac = vinyl.arcColor;
            const light = Boolean(vinyl.st && vinyl.st.isLight);

            // Base full circular hairline rail
            ctx.beginPath();
            ctx.arc(cx, cy, R, 0, Math.PI * 2);
            ctx.lineWidth = hi ? 2.0 : 1.3;
            ctx.strokeStyle = vinyl.trackColor;
            ctx.stroke();

            // Subtle quarter tick marks along the left interactive semicircle (0%, 25%, 50%, 75%, 100%)
            for (let i = 0; i <= 4; i++) {
                const a = -Math.PI * 0.5 - Math.PI * (i / 4.0);
                const r0 = R - 3.5;
                const r1 = R + 3.5;
                ctx.beginPath();
                ctx.moveTo(cx + Math.cos(a) * r0, cy + Math.sin(a) * r0);
                ctx.lineTo(cx + Math.cos(a) * r1, cy + Math.sin(a) * r1);
                ctx.lineWidth = 1.0;
                ctx.strokeStyle = Qt.rgba(ac.r, ac.g, ac.b, hi ? 0.42 : 0.16);
                ctx.stroke();
            }

            if (shown > 0.002) {
                const startA = -Math.PI * 0.5;
                const endA = startA - Math.PI * shown;

                // Soft luminous outer bloom along the active progress arc
                ctx.save();
                ctx.beginPath();
                ctx.arc(cx, cy, R, startA, endA, true);
                ctx.lineWidth = (hi ? 10.5 : 7.0) + energy * 2.4;
                ctx.lineCap = "round";
                ctx.strokeStyle = Qt.rgba(ac.r, ac.g, ac.b, (light ? 0.16 : 0.24) + (hi ? 0.12 : 0.0) + energy * 0.10);
                ctx.stroke();

                // Crisp core progress arc
                ctx.beginPath();
                ctx.arc(cx, cy, R, startA, endA, true);
                ctx.lineWidth = hi ? 3.8 : 2.6;
                ctx.lineCap = "round";
                ctx.strokeStyle = ac;
                ctx.stroke();
                ctx.restore();
            }

            // Luminous head bead at current playback / scrub angle
            const hx = vinyl.headX;
            const hy = vinyl.headY;
            const beadR = vinyl.arcDragging ? 6.2 : (hi ? 5.2 : (3.6 + energy * 0.9));

            const bg = ctx.createRadialGradient(hx, hy, 0.5, hx, hy, beadR * 3.1);
            bg.addColorStop(0.0, Qt.rgba(ac.r, ac.g, ac.b, hi ? 0.65 : 0.42));
            bg.addColorStop(1.0, Qt.rgba(ac.r, ac.g, ac.b, 0.0));
            ctx.fillStyle = bg;
            ctx.beginPath();
            ctx.arc(hx, hy, beadR * 3.1, 0, Math.PI * 2);
            ctx.fill();

            ctx.beginPath();
            ctx.arc(hx, hy, beadR, 0, Math.PI * 2);
            ctx.fillStyle = light ? ac : "#ffffff";
            ctx.fill();

            ctx.beginPath();
            ctx.arc(hx, hy, Math.max(1.5, beadR - 1.6), 0, Math.PI * 2);
            ctx.fillStyle = light ? "#ffffff" : ac;
            ctx.fill();
        }
    }

    // 3. Sculpted Spinning Vinyl Disc (340 x 340) with bass breath + tactile press spring
    Item {
        id: discShell
        anchors.centerIn: parent
        width: vinyl.discSize
        height: vinyl.discSize
        scale: (vinyl.discPressed ? 0.965 : 1.0) + (vinyl.st && vinyl.st.playing ? vinyl.st.bassEnergy * 0.016 : 0.0)
        Behavior on scale { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }

        // Rotating vinyl art & grooves driven by smooth inertia angle
        Item {
            id: rotatingDisc
            anchors.fill: parent
            rotation: vinyl.st ? vinyl.st.discAngle : 0

            Rectangle {
                anchors.fill: parent
                radius: vinyl.discRadius
                antialiasing: true
                color: vinyl.st && vinyl.st.isLight ? "#dde4ef" : "#0e121a"
            }
            Rectangle { id: discMask; anchors.fill: parent; radius: vinyl.discRadius; antialiasing: true; visible: false; layer.enabled: true; layer.smooth: true }

            Image {
                id: coverImg
                anchors.fill: parent
                visible: false
                source: vinyl.st ? vinyl.st.cover : ""
                sourceSize.width: 512
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                retainWhileLoading: true
                smooth: true
            }
            MultiEffect {
                anchors.fill: parent
                source: coverImg
                maskEnabled: true
                maskSource: discMask
                visible: coverImg.status === Image.Ready
            }

            // Calm fallback emblem when no art is loaded
            Text {
                visible: coverImg.status !== Image.Ready
                anchors.centerIn: parent
                text: "󰎈"
                font.family: ThemeBackend.iconFont
                font.pixelSize: 64
                color: vinyl.st ? vinyl.st.inkMuted : Qt.rgba(1, 1, 1, 0.18)
            }

            // Subtle vinyl darkening vignette & fine concentric analog micro-grooves
            Repeater {
                model: [314, 286, 256, 224, 190, 154, 118]
                Rectangle {
                    required property int modelData
                    anchors.centerIn: parent
                    width: modelData; height: modelData; radius: modelData * 0.5
                    color: "transparent"
                    border.width: 1
                    border.color: vinyl.st && vinyl.st.isLight ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.08)
                }
            }
        }

        // Fixed studio optical specular sheen (stays steady under light while grooves spin beneath!)
        Item {
            anchors.fill: parent
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: discMask }

            Rectangle {
                anchors.centerIn: parent
                width: vinyl.discSize * 1.15
                height: 62
                rotation: -36
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.0) }
                    GradientStop { position: 0.5; color: vinyl.st && vinyl.st.isLight ? Qt.rgba(1, 1, 1, 0.24) : Qt.rgba(1, 1, 1, 0.13) }
                    GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
                }
            }
            Rectangle {
                anchors.centerIn: parent
                width: vinyl.discSize * 1.15
                height: 28
                rotation: 54
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.0) }
                    GradientStop { position: 0.5; color: vinyl.st && vinyl.st.isLight ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.07) }
                    GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
                }
            }
        }

        // Outer glass bevel rim
        Rectangle {
            anchors.fill: parent
            radius: vinyl.discRadius
            color: "transparent"
            border.width: 1.6
            border.color: vinyl.st && vinyl.st.isLight ? Qt.rgba(0.10, 0.14, 0.24, 0.22) : Qt.rgba(1, 1, 1, 0.26)
        }

        // Sculpted center spindle hub
        Rectangle {
            anchors.centerIn: parent
            width: 62; height: 62; radius: 31
            color: vinyl.st ? vinyl.st.cPageBg : "#080b10"
            border.width: 2
            border.color: vinyl.arcColor

            Rectangle {
                anchors.centerIn: parent
                width: 16; height: 16; radius: 8
                color: vinyl.st && vinyl.st.isLight ? Qt.rgba(0.10, 0.14, 0.24, 0.14) : Qt.rgba(1, 1, 1, 0.12)
                border.width: 1
                border.color: Qt.rgba(vinyl.arcColor.r, vinyl.arcColor.g, vinyl.arcColor.b, 0.55)
            }
        }
    }

    // 4. Floating Scrub Timestamp Pill (tracks left of the arc thumb, only while the arc is being dragged)
    Rectangle {
        id: scrubPill
        readonly property bool shown: vinyl.arcDragging && Boolean(vinyl.st && vinyl.st.canSeek)
        x: Math.max(-96, vinyl.headX - width - 16)
        y: Math.max(8, Math.min(vinyl.height - height - 8, vinyl.headY - height * 0.5))
        width: scrubLbl.implicitWidth + 16
        height: 24
        radius: 12
        color: vinyl.st ? vinyl.st.popoverBg : Qt.rgba(0.07, 0.09, 0.13, 0.94)
        border.width: 1
        border.color: Qt.rgba(vinyl.arcColor.r, vinyl.arcColor.g, vinyl.arcColor.b, 0.55)
        opacity: shown ? 1.0 : 0.0
        scale: shown ? 1.0 : 0.88
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 130 } }
        Behavior on scale { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }

        Text {
            id: scrubLbl
            anchors.centerIn: parent
            text: vinyl.st ? vinyl.st.formatTime(vinyl.shownFrac * vinyl.st.duration) : "00:00"
            font.family: ThemeBackend.fontFamily
            font.pixelSize: 11
            font.weight: Font.DemiBold
            color: vinyl.st ? vinyl.st.ink : "#ffffff"
        }
    }

    // 5. Unified Arc-Scrub + Disc-Play/Pause Interaction Layer
    MouseArea {
        id: hitArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: (vinyl.arcHovered || vinyl.arcDragging || vinyl.discHovered) ? Qt.PointingHandCursor : Qt.ArrowCursor

        onPositionChanged: (e) => {
            if (vinyl.arcDragging) {
                vinyl.scrubFrac = vinyl.fracFromPoint(e.x, e.y);
                return;
            }
            const r = vinyl.hitRegion(e.x, e.y);
            vinyl.arcHovered = (r === "arc") && Boolean(vinyl.st && vinyl.st.canSeek);
            vinyl.discHovered = (r === "disc");
        }
        onExited: {
            if (!vinyl.arcDragging) {
                vinyl.arcHovered = false;
                vinyl.discHovered = false;
            }
        }
        onPressed: (e) => {
            const r = vinyl.hitRegion(e.x, e.y);
            if (r === "arc" && vinyl.st && vinyl.st.canSeek) {
                vinyl.arcDragging = true;
                vinyl.arcHovered = true;
                vinyl.scrubFrac = vinyl.fracFromPoint(e.x, e.y);
                Sounds.playSfx("reusables/draggable/tick.wav", 0.55);
            } else if (r === "disc") {
                vinyl.discPressed = true;
            } else {
                e.accepted = false;
            }
        }
        onReleased: (e) => {
            if (vinyl.arcDragging) {
                const f = vinyl.fracFromPoint(e.x, e.y);
                vinyl.arcDragging = false;
                if (vinyl.st) vinyl.st.seekTo(f * vinyl.st.duration);
                Sounds.playSfx("reusables/clickbutton/click.wav", 0.7);
            } else if (vinyl.discPressed) {
                vinyl.discPressed = false;
                if (vinyl.hitRegion(e.x, e.y) === "disc" && vinyl.st) vinyl.st.togglePlay();
            }
        }
        onCanceled: {
            vinyl.arcDragging = false;
            vinyl.discPressed = false;
        }
    }
}
