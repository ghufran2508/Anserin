import QtQuick

// Lightweight foreground space atmosphere over the loop video (zero custom shaders):
// 20 deterministic star-dust dots in two parallax tiers + an occasional subtle shooting star.
// All timers and loop animations stop immediately when `active` becomes false.
Item {
    id: root
    property bool active: false
    property real px: 0
    property real py: 0
    readonly property real k: width / 1920

    readonly property var dustModel: [
        { x: 0.06, y: 0.14, s: 2.2, a: 0.55, c: "#fff5dc", tier: 1, ph: 0.1 },
        { x: 0.18, y: 0.42, s: 1.8, a: 0.42, c: "#d8ecff", tier: 1, ph: 0.4 },
        { x: 0.12, y: 0.72, s: 2.4, a: 0.48, c: "#ffffff", tier: 1, ph: 0.7 },
        { x: 0.26, y: 0.88, s: 2.0, a: 0.40, c: "#cfe6ff", tier: 1, ph: 0.2 },
        { x: 0.34, y: 0.11, s: 2.2, a: 0.50, c: "#ffffff", tier: 1, ph: 0.8 },
        { x: 0.62, y: 0.09, s: 1.9, a: 0.46, c: "#d6ebff", tier: 1, ph: 0.5 },
        { x: 0.78, y: 0.26, s: 2.3, a: 0.52, c: "#ffffff", tier: 1, ph: 0.3 },
        { x: 0.88, y: 0.44, s: 2.0, a: 0.44, c: "#cfe6ff", tier: 1, ph: 0.9 },
        { x: 0.82, y: 0.66, s: 2.5, a: 0.50, c: "#fff3d6", tier: 1, ph: 0.6 },
        { x: 0.93, y: 0.74, s: 1.8, a: 0.42, c: "#ffffff", tier: 1, ph: 0.15 },
        { x: 0.09, y: 0.56, s: 3.0, a: 0.36, c: "#e6f2ff", tier: 2, ph: 0.25 },
        { x: 0.21, y: 0.28, s: 2.8, a: 0.38, c: "#fff2cf", tier: 2, ph: 0.55 },
        { x: 0.05, y: 0.86, s: 3.2, a: 0.32, c: "#d4eaff", tier: 2, ph: 0.85 },
        { x: 0.43, y: 0.06, s: 2.6, a: 0.34, c: "#ffffff", tier: 2, ph: 0.35 },
        { x: 0.71, y: 0.38, s: 2.8, a: 0.36, c: "#d8eeff", tier: 2, ph: 0.65 },
        { x: 0.91, y: 0.22, s: 3.0, a: 0.40, c: "#ffffff", tier: 2, ph: 0.05 },
        { x: 0.76, y: 0.54, s: 2.6, a: 0.30, c: "#ffeec9", tier: 2, ph: 0.45 },
        { x: 0.95, y: 0.58, s: 3.2, a: 0.34, c: "#d8ecff", tier: 2, ph: 0.75 },
        { x: 0.68, y: 0.86, s: 2.8, a: 0.32, c: "#ffffff", tier: 2, ph: 0.95 },
        { x: 0.29, y: 0.64, s: 2.4, a: 0.28, c: "#e0f0ff", tier: 2, ph: 0.12 }
    ]

    property real dustPhase: 0
    NumberAnimation {
        target: root
        property: "dustPhase"
        from: 0
        to: Math.PI * 2
        duration: 7200
        loops: Animation.Infinite
        running: root.active
    }

    Item {
        anchors.fill: parent
        opacity: root.active ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 1100; easing.type: Easing.InOutSine } }

        Item {
            anchors.fill: parent
            transform: Translate { x: -root.px * 33 * root.k; y: -root.py * 23 * root.k }
            Repeater {
                model: root.dustModel
                Rectangle {
                    required property var modelData
                    visible: modelData.tier === 1
                    x: Math.round(modelData.x * root.width)
                    y: Math.round(modelData.y * root.height)
                    width: Math.max(1.5, modelData.s * root.k)
                    height: width
                    radius: width / 2
                    color: modelData.c
                    opacity: modelData.a * (0.65 + 0.35 * Math.sin(root.dustPhase + modelData.ph * Math.PI * 2))
                }
            }
        }

        Item {
            anchors.fill: parent
            transform: Translate { x: -root.px * 48 * root.k; y: -root.py * 34 * root.k }
            Repeater {
                model: root.dustModel
                Item {
                    required property var modelData
                    visible: modelData.tier === 2
                    x: Math.round(modelData.x * root.width)
                    y: Math.round(modelData.y * root.height)
                    readonly property real sz: Math.max(2, modelData.s * root.k)
                    readonly property real pulse: 0.62 + 0.38 * Math.sin(root.dustPhase * 0.85 + modelData.ph * Math.PI * 2)
                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.sz * 3.2
                        height: width
                        radius: width / 2
                        color: modelData.c
                        opacity: modelData.a * 0.24 * parent.pulse
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.sz
                        height: width
                        radius: width / 2
                        color: modelData.c
                        opacity: modelData.a * parent.pulse
                    }
                }
            }
        }
    }

    readonly property var meteorTracks: [
        { sx: 0.72, sy: 0.07, ex: 0.97, ey: 0.28, len: 145, dur: 760 },
        { sx: 0.64, sy: 0.16, ex: 0.92, ey: 0.36, len: 125, dur: 680 },
        { sx: 0.04, sy: 0.60, ex: 0.26, ey: 0.78, len: 115, dur: 720 },
        { sx: 0.78, sy: 0.44, ex: 0.98, ey: 0.62, len: 130, dur: 700 }
    ]
    property int meteorIdx: 0
    property real meteorT: 0
    property bool meteorRunning: false

    readonly property var curTrack: meteorTracks[meteorIdx % meteorTracks.length]
    readonly property real mDx: (curTrack.ex - curTrack.sx) * root.width
    readonly property real mDy: (curTrack.ey - curTrack.sy) * root.height
    readonly property real mAngle: Math.atan2(mDy, mDx) * 180 / Math.PI

    Item {
        visible: root.meteorRunning && root.active
        x: curTrack.sx * root.width + mDx * root.meteorT - root.px * 26 * root.k
        y: curTrack.sy * root.height + mDy * root.meteorT - root.py * 18 * root.k
        rotation: root.mAngle
        opacity: Math.sin(Math.PI * root.meteorT) * 0.88

        Rectangle {
            readonly property real tailLen: curTrack.len * root.k * (0.45 + 0.55 * Math.sin(Math.PI * root.meteorT))
            x: -tailLen
            y: -1
            width: tailLen
            height: Math.max(1.5, 2 * root.k)
            radius: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.rgba(0.75, 0.90, 1.0, 0.0) }
                GradientStop { position: 0.68; color: Qt.rgba(0.84, 0.95, 1.0, 0.58) }
                GradientStop { position: 1.0; color: "#ffffff" }
            }
        }
        Rectangle {
            readonly property real hd: Math.max(3, 4 * root.k)
            x: -hd / 2; y: -hd / 2; width: hd; height: hd; radius: hd / 2
            color: "#ffffff"
        }
    }

    SequentialAnimation {
        id: meteorAnim
        onStarted: root.meteorRunning = true
        onStopped: { root.meteorRunning = false; root.meteorT = 0; }
        NumberAnimation {
            target: root
            property: "meteorT"
            from: 0
            to: 1
            duration: root.curTrack.dur
            easing.type: Easing.OutQuad
        }
    }

    Timer {
        running: root.active
        repeat: false
        interval: 3400
        onRunningChanged: {
            if (running) interval = 3400;
            else meteorAnim.stop();
        }
        onTriggered: {
            root.meteorIdx = (root.meteorIdx + 1) % root.meteorTracks.length;
            meteorAnim.restart();
            interval = 9500 + ((root.meteorIdx * 2311) % 4000);
            restart();
        }
    }
}
