import QtQuick
import Quickshell
import Quickshell.Io
import "../../"
import "../panel/pages" as Pages
import "NightHours.js" as Hours
import "."

// The User page in the night looks: the picture before the star of the hour, a greeting, and the ways to leave. Those
// that end the session are held, not clicked.
Item {
    id: page
    property var hub
    property bool active: false
    property date now: new Date()
    property string up: ""
    property string hint: ""
    property bool open: false            // on the open sky, not in a window
    implicitWidth: 428; implicitHeight: rows.height
    property real dawn: 0                // its light comes up
    property real orbitAng: 0            // sweeps 1 full orbit to a fresh random resting angle on each open
    property real lastStopAng: 0
    NumberAnimation { id: rise; target: page; property: "dawn"; from: 0; to: 1; duration: 1500; easing.type: Easing.OutCubic }
    NumberAnimation { id: orbitAnim; target: page; property: "orbitAng"; duration: 2050; easing.type: Easing.OutCubic }
    function launchOrbit() {
        let stop = Math.random() * 2 * Math.PI;
        if (Math.abs(Math.atan2(Math.sin(stop - lastStopAng), Math.cos(stop - lastStopAng))) < 1.2) {
            stop = (stop + 2.1 + Math.random() * 2.0) % (2 * Math.PI);
        }
        lastStopAng = stop;
        orbitAnim.stop();
        orbitAnim.from = stop - 2 * Math.PI;
        orbitAnim.to = stop;
        orbitAnim.start();
    }
    readonly property string greeting: {
        const h = now.getHours();
        return h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 17 ? "Good afternoon" : h < 22 ? "Good evening" : "Good night";
    }
    function read() { now = new Date(); uptime.reload(); }
    onActiveChanged: if (active) { read(); rise.restart(); launchOrbit(); } else { hint = ""; orbitAnim.stop(); blackHole.abortAll(); }
    Component.onCompleted: { read(); if (active) { rise.restart(); launchOrbit(); } }
    Timer { interval: 30000; repeat: true; running: page.active; onTriggered: page.read() }
    FileView {
        id: uptime
        path: "/proc/uptime"
        onLoaded: {
            const sec = parseFloat(text().split(" ")[0]) || 0, d = Math.floor(sec / 86400), h = Math.floor(sec % 86400 / 3600), m = Math.floor(sec % 3600 / 60);
            const many = (n, w) => n + " " + w + (n === 1 ? "" : "s");
            page.up = d > 0 ? many(d, "day") + " " + many(h, "hour") : h > 0 ? many(h, "hour") + " " + many(m, "minute") : many(m, "minute");
        }
    }
    Pages.PowerActions { id: power }
    NightBlackHole {
        id: blackHole
        targetScreen: QsWindow.window ? QsWindow.window.screen : null
        onTriggered: (actionId) => power.run(actionId)
    }
    readonly property real pull: Math.pow(blackHole.charge, 1.35)
    readonly property real collapseScale: Math.max(0.28, 1 - pull * 0.42 - blackHole.explode * 0.45)
    property point collapsePivot: Qt.point(214, 520)

    Item {
        id: body
        width: page.width; height: page.height
        opacity: Math.max(0, 1 - Math.pow(blackHole.charge, 2.2) * 0.48 - blackHole.explode * 1.1)
        transform: [
            Translate { x: blackHole.shakeX; y: blackHole.shakeY },
            Scale {
                origin.x: page.collapsePivot.x; origin.y: page.collapsePivot.y
                xScale: page.collapseScale; yScale: page.collapseScale
            },
            Rotation {
                origin.x: page.collapsePivot.x; origin.y: page.collapsePivot.y
                angle: -(page.pull * 4.5 + blackHole.explode * 10)
            }
        ]

        Pages.Avatar { x: 188; y: 32; width: 208; height: 208; ring: 0; opacity: Math.min(1, page.dawn * 2) }
        NightPicture {
            x: -220; y: -70; width: page.open ? 900 : 684; height: 480
            quality: 0.65; beat: 16
            running: page.active
            onTicked: (dt) => light.time += dt
            ShaderEffect {
                id: light
                readonly property real hour: page.now.getHours() + page.now.getMinutes() / 60
                readonly property var sun: Hours.light(hour, [Night.accent.r, Night.accent.g, Night.accent.b])
                property vector2d size: Qt.vector2d(width, height)
                property color accent: Night.accent
                property real time: 0
                property vector2d uC: Qt.vector2d(512, 206)
                property color uSun: Qt.rgba(sun[0], sun[1], sun[2], 1)
                property real uR: 104
                property real uAng: page.orbitAng
                property real uIn: page.dawn
                property real uEnd: page.open ? 190 : 30
                fragmentShader: Night.shaders + "eclipse.frag.qsb"
            }
        }
        Column {
            id: rows
            width: 428
            Item { width: 1; height: 282 }
            NightRise {
                height: 136
                NightNum { width: parent.width; size: page.greeting.length > 12 ? 54 : 62; text: page.greeting + ","; height: 68 }
                NightNum { y: 64; width: parent.width; size: page.greeting.length > 12 ? 54 : 62; text: SystemInfo.username; height: 72 }
            }
            NightRise {
                turn: 1; height: 26
                NightText { width: parent.width; text: page.hint !== "" ? page.hint : "Up " + page.up; color: page.hint !== "" ? Night.accent : Night.sub }
            }
            Item { width: 1; height: 40 }
            NightRise {
                turn: 2; height: 96
                Row {
                    width: parent.width
                    spacing: (width - 5 * 76) / 4
                    Repeater {
                        model: power.list
                        Item {
                            id: act
                            required property var modelData
                            readonly property bool holdingMe: blackHole.open && blackHole.pendingAction === act.modelData.id && (blackHole.phase === "holding" || blackHole.phase === "releasing")
                            readonly property real held: holdingMe ? blackHole.charge : 0
                            width: 76; height: 96
                            Rectangle {
                                id: ring
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: area.containsMouse ? 0 : 4
                                width: 58; height: 58; radius: 29
                                color: "transparent"
                                border.width: 1; border.color: act.holdingMe ? "#ffffff" : area.containsMouse ? Night.accent : Night.hair
                                Behavior on y { NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
                                Behavior on border.color { ColorAnimation { duration: 200 } }
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 58 * act.held; height: width; radius: width / 2
                                    color: "#000000"
                                    border.width: act.held > 0.05 ? 1.5 : 0
                                    border.color: Qt.tint(Night.accent, Qt.rgba(1, 0.65, 0.25, act.held))
                                }
                                NightIcon { anchors.centerIn: parent; text: act.modelData.icon; font.pixelSize: 22; color: area.containsMouse || act.holdingMe ? Night.text : Night.sub }
                            }
                            NightText { anchors.bottom: parent.bottom; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: act.modelData.name; font.pixelSize: 13; color: area.containsMouse || act.holdingMe ? Night.text : Night.sub }
                            MouseArea {
                                id: area
                                anchors.fill: parent
                                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onEntered: if (!blackHole.open) page.hint = act.modelData.danger ? "Hold to " + act.modelData.name.toLowerCase() : ""
                                onExited: if (!pressed && !act.holdingMe) page.hint = ""
                                onPressed: {
                                    if (!act.modelData.danger) return;
                                    const pt = ring.mapToItem(null, ring.width / 2, ring.height / 2);
                                    const localPt = ring.mapToItem(page, ring.width / 2, ring.height / 2);
                                    page.collapsePivot = localPt;
                                    page.hint = "Hold to " + act.modelData.name.toLowerCase() + "…";
                                    blackHole.begin(pt.x, pt.y, act.modelData.id);
                                }
                                onReleased: if (act.holdingMe) { blackHole.cancel(); page.hint = ""; }
                                onCanceled: if (act.holdingMe) { blackHole.cancel(); page.hint = ""; }
                                onClicked: if (!act.modelData.danger) power.run(act.modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }
}
