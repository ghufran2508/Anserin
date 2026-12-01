import QtQuick
import QtQuick.Effects
import "../../../"

// "Anserin shell" in Fredoka (rounded): "Anserin" large at weight 650, "shell" smaller and lighter on the
// same baseline. `reveal` 0..1 pops the letters in one after another; while `live`, a starlight shimmer sweeps
// across the letters with a 6 s breathing glow synced to the Sun loop, and the dot of the ı is a slowly
// spinning 4-point cosmic diamond star with a soft radial aura.
Item {
    id: root
    property real reveal: 0
    property bool live: false
    property int pixelSize: Math.round(Scaler.s(84))
    readonly property int smallSize: Math.round(pixelSize * 0.58)
    readonly property bool idleActive: root.live && root.reveal >= 0.99

    readonly property var letters: [
        { c: "A" }, { c: "n" }, { c: "s" }, { c: "e" }, { c: "r" }, { c: "ı" }, { c: "n" },
        { c: "s", small: true, gap: true }, { c: "h", small: true }, { c: "e", small: true }, { c: "l", small: true }, { c: "l", small: true }
    ]

    property real twinkle: 0
    property real starAngle: 0
    property real shimmerPos: -0.35
    property real glowBreath: 0

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    visible: reveal > 0

    FontMetrics { id: bigMetrics; font.family: bubble.name; font.pixelSize: root.pixelSize }
    FontMetrics { id: smallMetrics; font.family: bubble.name; font.pixelSize: root.smallSize }

    FontLoader {
        id: bubble
        source: "file://" + Caching.anserinDir + "/assets/fonts/Fredoka-Variable.ttf"
    }

    Row {
        id: row
        layer.enabled: root.reveal > 0
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#7cc8ff"
            shadowBlur: 0.66 + 0.16 * root.glowBreath
            shadowOpacity: Math.min(0.92, 0.48 + 0.24 * root.glowBreath)
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 0
        }

        Repeater {
            model: root.letters
            Item {
                id: slot
                required property var modelData
                required property int index
                readonly property bool small: modelData.small === true
                readonly property int gapPx: modelData.gap ? Math.round(root.pixelSize * 0.22) : 0
                readonly property real pos: index / Math.max(1, root.letters.length - 1)
                readonly property real t: Math.max(0, Math.min(1, root.reveal * (root.letters.length * 0.55 + 1) - index * 0.55))

                readonly property real rawShimmer: root.idleActive
                    ? Math.max(0, 1 - Math.abs(root.shimmerPos - pos) * 4.0) : 0
                readonly property real shimmerAmt: rawShimmer * rawShimmer * (3 - 2 * rawShimmer)
                readonly property color baseColor: small ? "#b2ccf2" : "#d8e7ff"

                TextMetrics {
                    id: tm
                    font.family: bubble.status === FontLoader.Ready ? bubble.name : ThemeBackend.fontFamily
                    font.pixelSize: slot.small ? root.smallSize : root.pixelSize
                    font.variableAxes: ({ "wght": slot.small ? 480 : 650 })
                    text: slot.modelData.c
                }

                width: Math.ceil(tm.advanceWidth) + gapPx
                height: bigMetrics.height

                Text {
                    id: letter
                    anchors.left: parent.left
                    anchors.leftMargin: slot.gapPx
                    y: slot.small ? Math.round(bigMetrics.ascent - smallMetrics.ascent) : 0
                    text: slot.modelData.c
                    font.family: bubble.status === FontLoader.Ready ? bubble.name : ThemeBackend.fontFamily
                    font.pixelSize: slot.small ? root.smallSize : root.pixelSize
                    font.variableAxes: ({ "wght": slot.small ? 480 : 650 })
                    color: Qt.rgba(
                        slot.baseColor.r + (1.0 - slot.baseColor.r) * slot.shimmerAmt,
                        slot.baseColor.g + (1.0 - slot.baseColor.g) * slot.shimmerAmt,
                        slot.baseColor.b + (1.0 - slot.baseColor.b) * slot.shimmerAmt,
                        1.0
                    )
                    opacity: slot.t * (0.86 + 0.14 * slot.shimmerAmt)
                    transform: [
                        Translate {
                            y: -Scaler.s(18) * (1 - slot.t) * (1 - slot.t)
                               - Scaler.s(3) * slot.shimmerAmt
                        },
                        Scale {
                            origin.x: letter.width / 2
                            origin.y: letter.height * 0.65
                            xScale: (0.6 + 0.4 * slot.t + 0.12 * Math.sin(Math.PI * slot.t))
                                    * (1 + 0.03 * slot.shimmerAmt)
                            yScale: xScale
                        }
                    ]

                    // 4-point cosmic diamond star above dotless ı with smooth radial glow (painted once)
                    Item {
                        visible: slot.modelData.c === "ı"
                        width: Math.round(root.pixelSize * 0.52)
                        height: width
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: Math.round(root.pixelSize * 0.01)
                        scale: (0.86 + 0.24 * root.twinkle) + 0.18 * slot.shimmerAmt
                        rotation: root.starAngle

                        Canvas {
                            anchors.fill: parent
                            opacity: Math.min(1, 0.84 + 0.16 * root.twinkle)
                            onPaint: {
                                const c = getContext("2d"), m = width / 2;
                                c.reset();
                                const g = c.createRadialGradient(m, m, 0, m, m, m);
                                g.addColorStop(0.0, "rgba(255, 248, 212, 0.72)");
                                g.addColorStop(0.32, "rgba(255, 242, 190, 0.28)");
                                g.addColorStop(0.68, "rgba(180, 224, 255, 0.08)");
                                g.addColorStop(1.0, "rgba(180, 224, 255, 0.0)");
                                c.fillStyle = g;
                                c.fillRect(0, 0, width, height);

                                const starR = m * 0.64;
                                c.beginPath();
                                for (let i = 0; i < 8; i++) {
                                    const r = (i % 2) ? starR * 0.24 : starR;
                                    const a = -Math.PI / 2 + i * Math.PI / 4;
                                    if (i === 0) c.moveTo(m + r * Math.cos(a), m + r * Math.sin(a));
                                    else c.lineTo(m + r * Math.cos(a), m + r * Math.sin(a));
                                }
                                c.closePath();
                                c.fillStyle = "#fff8d6";
                                c.fill();
                            }
                        }
                    }
                }
            }
        }
    }

    SequentialAnimation {
        running: root.live && root.reveal > 0
        loops: Animation.Infinite
        onStopped: root.twinkle = 0
        NumberAnimation { target: root; property: "twinkle"; to: 1; duration: 950; easing.type: Easing.InOutSine }
        NumberAnimation { target: root; property: "twinkle"; to: 0; duration: 1450; easing.type: Easing.InOutSine }
    }

    SequentialAnimation {
        running: root.idleActive
        loops: Animation.Infinite
        onStopped: root.shimmerPos = -0.35
        PauseAnimation { duration: 600 }
        NumberAnimation { target: root; property: "shimmerPos"; from: -0.30; to: 1.35; duration: 1550; easing.type: Easing.InOutSine }
        PauseAnimation { duration: 3850 }
    }

    SequentialAnimation {
        running: root.idleActive
        loops: Animation.Infinite
        onStopped: root.glowBreath = 0
        NumberAnimation { target: root; property: "glowBreath"; to: 1; duration: 3000; easing.type: Easing.InOutSine }
        NumberAnimation { target: root; property: "glowBreath"; to: 0; duration: 3000; easing.type: Easing.InOutSine }
    }

    NumberAnimation {
        target: root
        property: "starAngle"
        from: 0
        to: 360
        duration: 18000
        loops: Animation.Infinite
        running: root.idleActive
        onStopped: root.starAngle = 0
    }
}
