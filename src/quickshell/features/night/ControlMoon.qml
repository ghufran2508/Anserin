import QtQuick
import QtQuick.Shapes
import "../../"
import "."

// The Control Center's Moon look: the moon fills as the screen gets brighter, the levels are rings round it and the
// switches ride outside them; in the Control tab the categories do. What it shows and does is ControlCenter's (ctrl, actions).
Item {
    id: view
    property var ctrl
    property var closeSeq
    property var actions
    property string edge: "right"
    readonly property bool hovered: hover.hovered
    readonly property Item nightFx: sparks
    readonly property bool shortcutListening: settings.listening
    readonly property bool control: ctrl.page === "control"
    readonly property real mid: height / 2
    readonly property real hubX: stage.width + 36       // the middle of the moon, just past the edge
    readonly property var rings: [334, 374, 414]
    readonly property real span: 1.16                   // how much of a ring a level runs along, in radians
    function at(r, a) { return Qt.point(hubX - Math.cos(a) * r, mid - Math.sin(a) * r); }

    NightSwitches { id: switches; ctrl: view.ctrl; actions: view.actions }
    property real rise: 0                // it comes in from the edge
    NumberAnimation { target: view; property: "rise"; from: 0; to: 1; duration: 1000; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.out; running: view.ctrl.visible }

    // the categories, turned to the open one
    readonly property var app: settings.item
    readonly property var cats: app ? app.categories : []
    readonly property int cat: app ? app.catIdx : 0
    property real turnTo: 0
    property real turn: turnTo
    property double lastTurnMs: 0
    property int turnMs: 320
    onTurnToChanged: {
        const now = Date.now(), dt = now - lastTurnMs;
        lastTurnMs = now;
        turnMs = dt < 140 ? 120 : dt < 280 ? 200 : 320;
    }
    Behavior on turn { NumberAnimation { duration: view.turnMs; easing.type: Easing.OutCubic } }
    function away(i) { const n = Math.max(1, cats.length), d = ((i % n) + n) % n; return d > n / 2 ? d - n : d; }
    // the settings are made anew each time the Control tab opens, on their first category
    function follow() { if (view && typeof view.away === "function" && app) turnTo += away(cat - Math.round(turnTo)); }
    onCatChanged: Qt.callLater(follow)
    onAppChanged: Qt.callLater(follow)

    opacity: ctrl.introStar
    NightVeil { anchors.fill: parent; edge: view.edge; ends: true; running: view.ctrl.visible; calm: view.ctrl.introStar < 1 || view.rise < 1 || view.turn !== view.turnTo }
    MouseArea { anchors.fill: parent; onClicked: masterWindow.switchWidget("hidden", "") }

    Item {
        id: stage
        x: view.edge === "right" ? parent.width - width : 0
        width: Math.min(1180, parent.width); height: parent.height
        HoverHandler { id: hover }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }   // a press on the sky stays in it

        NightOrb {
            name: "moon"
            x: view.hubX - 350 + 300 * (1 - view.rise); y: view.mid - 350
            width: 320; height: 700
            centre: Qt.point(350, 350)
            radius: 280
            level: switches.value("bri") / 100
            turn: view.turn * 0.3
        }
        NightTabs { x: 120; y: Math.max(10, view.mid - 350); width: 390; ctrl: view.ctrl }

        Item {
            id: overview
            anchors.fill: parent
            opacity: view.control ? 0 : 1
            visible: opacity > 0
            enabled: !view.control
            Behavior on opacity { NumberAnimation { duration: 280 } }
            NightClock { x: 120; y: view.mid - 290; width: 390; size: 104 }
            NightNotes { x: 120; y: view.mid - 150; width: 390; height: 440 }

            MouseArea {
                id: ringArea
                x: view.hubX - 440; y: view.mid - 270
                width: stage.width - x; height: 540
                hoverEnabled: true
                preventStealing: true
                property int hot: -1                    // the ring under the pointer
                property int held: -1
                property int notch: -1
                property int hitEnd: -1
                property double dustyAt: 0
                cursorShape: hot >= 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                function polar(e) { const dx = view.hubX - (x + e.x), dy = view.mid - (y + e.y); return { r: Math.hypot(dx, dy), a: Math.atan2(dy, dx) }; }
                function ringAt(e) { const p = polar(e); return Math.abs(p.a) > view.span / 2 + 0.04 ? -1 : view.rings.findIndex(r => Math.abs(r - p.r) < 18); }
                function set(i, v) {
                    v = Math.max(0, Math.min(1, v));
                    const n = Math.round(v * 20);
                    if (notch >= 0 && n !== notch) Sounds.playSfx("reusables/draggable/tick.wav", 0.6);
                    notch = n;
                    switches.apply(switches.levels[i], v * 100);
                    const now = Date.now(), pt = view.at(view.rings[i], (v - 0.5) * view.span);
                    if (held >= 0 && now - dustyAt >= 24) { dustyAt = now; Night.dust(stage, pt.x, pt.y, 24); }
                    const end = v <= 0.005 ? 0 : v >= 0.995 ? 1 : -1;
                    if (end >= 0 && hitEnd !== end) {
                        Night.burst(stage, pt.x, pt.y, 9, 120, 6);
                        if (end === 1) Sounds.playSfx("reusables/draggable/lock.wav", 0.65);
                    }
                    hitEnd = end;
                }
                function drop() { if (held < 0) return; const id = switches.levels[held]; held = -1; notch = -1; hitEnd = -1; view.actions.release(id); }
                onPressed: (e) => { held = ringAt(e); if (held < 0) return; notch = -1; view.actions.hold(switches.levels[held]); set(held, polar(e).a / view.span + 0.5); }
                onPositionChanged: (e) => { if (held >= 0) set(held, polar(e).a / view.span + 0.5); else hot = ringAt(e); }
                onReleased: drop()
                onCanceled: drop()
                onExited: hot = -1
                onWheel: (e) => {
                    const i = ringAt(e);
                    if (i < 0 || e.angleDelta.y === 0) { e.accepted = false; return; }
                    notch = -1;
                    set(i, switches.value(switches.levels[i]) / 100 + Math.sign(e.angleDelta.y) * 0.04);
                    view.actions.release(switches.levels[i]);
                }
            }
            Repeater {
                model: 3
                Item {
                    id: ring
                    required property int index
                    readonly property string level: switches.levels[index]
                    readonly property real r: view.rings[index]
                    readonly property real v: Math.max(0, Math.min(1, switches.value(level) / 100))
                    readonly property bool hot: ringArea.held === index || (ringArea.held < 0 && ringArea.hot === index)
                    readonly property point tip: view.at(r, (v - 0.5) * view.span)
                    readonly property point end: view.at(r, -view.span / 2 - 0.085 + index * 0.006)
                    anchors.fill: parent
                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeColor: ring.hot ? Qt.rgba(225 / 255, 234 / 255, 238 / 255, 0.32) : Night.hair; strokeWidth: 2; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                            PathAngleArc { centerX: view.hubX; centerY: view.mid; radiusX: ring.r; radiusY: ring.r; startAngle: 180 - view.span * 90 / Math.PI; sweepAngle: view.span * 180 / Math.PI }
                        }
                        ShapePath {
                            strokeColor: Night.pale; strokeWidth: ring.hot ? 5 : 3; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                            PathAngleArc { centerX: view.hubX; centerY: view.mid; radiusX: ring.r; radiusY: ring.r; startAngle: 180 - view.span * 90 / Math.PI; sweepAngle: Math.max(0.01, ring.v * view.span * 180 / Math.PI) }
                        }
                    }
                    NightStar {
                        size: 26
                        x: ring.tip.x - width / 2; y: ring.tip.y - height / 2
                        scale: ringArea.held === ring.index ? 1.25 : 1
                        Behavior on scale { NumberAnimation { duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
                    }
                    Item {
                        x: ring.end.x - 22; y: ring.end.y - 14
                        width: 40; height: 46
                        NightIcon { id: ringIc; width: parent.width; height: 24; text: switches.icon(ring.level); font.pixelSize: 18; color: endArea.containsMouse ? Night.text : Night.sub }
                        NightSwell { id: ringSwell; target: ringIc }
                        NightText { y: 26; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Math.round(ring.v * 100); font.pixelSize: 12; weight: Font.Medium; color: endArea.containsMouse ? Night.text : Night.sub; font.features: ({ "tnum": 1 }) }
                        MouseArea {
                            id: endArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { if (ring.level !== "bri") ringSwell.play(ring.v <= 0); switches.flip(ring.level); }
                        }
                    }
                }
            }
            Repeater {
                model: 7
                MoonSwitch {
                    readonly property point p: view.at(496, (3 - index) * 0.218)
                    x: p.x - 23; y: p.y - 23
                    desk: switches
                }
            }
        }

        Item {
            x: 640; width: parent.width - x; height: parent.height
            visible: view.control
            NightWheel { onStepped: (d) => { if (view.app) { const n = view.cats.length; view.app.selectCategory((view.cat + d + n) % n, false); } } }
        }
        Repeater {
            model: view.control ? view.cats : []
            Item {
                id: name
                required property var modelData
                required property int index
                readonly property real off: view.away(index - view.turn)
                readonly property bool on: index === view.cat
                readonly property point p: view.at(336, -off * 0.24)
                x: p.x - width; y: p.y - 24
                width: row.implicitWidth; height: 48
                opacity: Math.max(0, 1 - Math.abs(off) * 0.2)
                visible: opacity > 0.02
                enabled: opacity > 0.15
                Row {
                    id: row
                    height: 48
                    spacing: 14
                    NightText { anchors.verticalCenter: parent.verticalCenter; text: name.modelData.name; font.pixelSize: name.on ? 17 : 15; weight: name.on ? Font.DemiBold : Font.Normal; color: name.on ? "#ffffff" : area.containsMouse ? Night.text : Night.sub }
                    NightIcon { anchors.verticalCenter: parent.verticalCenter; text: name.modelData.icon; color: name.on ? "#ffffff" : area.containsMouse ? Night.text : Night.sub }
                }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (view.app) view.app.selectCategory(name.index, true) }
            }
        }
        NightSettings {
            id: settings
            x: 120; y: Math.max(64, view.mid - 296)
            width: 480; height: Math.min(640, parent.height - y - 60)
            thread: false
            ctrl: view.ctrl
            closeSeq: view.closeSeq
        }
    }
    NightFx { id: sparks }
}
