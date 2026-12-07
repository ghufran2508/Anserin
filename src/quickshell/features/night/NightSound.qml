import QtQuick
import QtQuick.Shapes
import Quickshell.Services.Mpris
import "../../"
import "."

// How loud is a star on its way across the sky; under it, where the sound goes to and where it comes from.
Item {
    id: root
    property bool active: false
    property var bands: []
    property real play: 0
    readonly property var sink: Audio.defaultSink
    readonly property bool there: Boolean(sink && sink.audio)
    readonly property bool mute: there && sink.audio.muted
    readonly property real volume: there ? Math.min(1, sink.audio.volume) : 0
    width: 428; height: 190
    function set(v) { if (!there) return; if (mute) Audio.toggleMute(sink); Audio.setVolume(sink, Math.max(0, Math.min(1, v)) * 100); }
    function spot(t) { return Qt.point(14 + 400 * t, (1 - t) * (1 - t) * 90 - 100 * t * (1 - t) + t * t * 90); }
    function line(to) { const out = []; for (let i = 0; i <= 40; i++) out.push(spot(to * i / 40)); return out; }
    readonly property var all: line(1)
    NightKnob { id: knob; visible: root.active; px: 400; to: root.mute ? 0 : root.volume; grip: area.pressed }
    readonly property real shown: Math.max(0, Math.min(1, knob.at))

    // the music hums under it
    Repeater {
        model: 3
        Shape {
            required property int index
            readonly property real loud: root.mute || root.bands.length < 12 ? 0 : root.bands[index * 4] * root.play
            width: 428; height: 100
            y: 10 + index * 13 - loud * 6
            opacity: loud * 0.55
            visible: opacity > 0.01
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: Night.accent; strokeWidth: 1.5; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathPolyline { path: root.all } }
        }
    }
    Shape {
        width: 428; height: 100
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: Qt.rgba(1, 1, 1, 0.2); strokeWidth: 2; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathPolyline { path: root.all } }
        ShapePath { strokeColor: root.shown < 0.004 ? "transparent" : Qt.tint(Night.accent, Qt.rgba(1, 1, 1, 0.25)); strokeWidth: 3; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathPolyline { path: root.line(Math.max(0.002, root.shown)) } }
    }
    NightStar {
        readonly property point p: root.spot(Math.max(-0.02, Math.min(1.02, knob.at)))
        size: 24
        x: p.x - width / 2; y: p.y - height / 2
        rotation: Math.atan2(-280 * (1 - root.shown) + 280 * root.shown, 400) * 57.3 * 0.6 + knob.lean
        scale: area.pressed ? 1.25 : 1
        Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
    }
    MouseArea {
        id: area
        width: 428; height: 104
        enabled: root.there
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        property int notch: -1
        function at(e) {
            root.set((e.x - 14) / 400);
            const n = Math.round((e.x - 14) / 20);
            if (notch >= 0 && n !== notch) { Sounds.playSfx("reusables/draggable/tick.wav", 0.6); const p = root.spot(root.shown); Night.dust(root, p.x, p.y, 26); }
            notch = n;
        }
        onPressed: (e) => { notch = -1; at(e); }
        onPositionChanged: (e) => { if (pressed) at(e); }
    }
    WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: (e) => { if (e.y < 104) root.set(root.volume + (e.angleDelta.y > 0 ? 0.04 : -0.04)); } }
    Item {
        x: 144; y: 42; width: 140; height: 52
        Row {
            anchors.centerIn: parent
            spacing: 10
            NightIcon { id: icon; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 24; color: root.mute ? Night.sub : Night.accent; text: root.mute ? "\u{F075F}" : root.volume > 0.5 ? "\u{F057E}" : root.volume > 0 ? "\u{F0580}" : "\u{F057F}" }
            NightText { anchors.verticalCenter: parent.verticalCenter; text: Math.round(root.shown * 100); font.pixelSize: 44; font.letterSpacing: -1.3; font.features: ({ "tnum": 1 }); weight: Font.Medium }
        }
        NightSwell { id: swell; target: icon }
        MouseArea { anchors.fill: parent; enabled: root.there; cursorShape: Qt.PointingHandCursor; onClicked: { swell.play(root.mute); Audio.toggleMute(root.sink); Sounds.playSfx("reusables/toggle/sfx.wav"); } }
    }

    readonly property var outs: Audio.outputs || []
    readonly property var players: Mpris.players.values.filter(p => p.canControl)
    Repeater {
        model: [{ head: "Plays on" }, { head: "Comes from" }]
        Item {
            id: side
            required property var modelData
            required property int index
            readonly property bool out: index === 0
            x: index * 226; y: 104; width: 202; height: 88
            NightText { text: side.modelData.head; font.pixelSize: 13; color: Night.sub }
            ListView {
                id: list
                y: 20; width: parent.width; height: 68
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: side.out ? root.outs : root.players
                delegate: Item {
                    id: one
                    required property var modelData
                    readonly property bool on: side.out ? root.sink === modelData : MprisController.activePlayer === modelData
                    readonly property string name: side.out ? Audio.getNodeName(modelData) : modelData.identity || modelData.dbusName
                    width: list.width; height: 34
                    NightIcon { width: 26; height: 34; horizontalAlignment: Text.AlignLeft; font.pixelSize: 18; color: one.on ? Night.accent : pick.containsMouse ? Night.text : Night.sub; text: !side.out ? "\u{F075A}" : /head|buds|airpods|wh-/i.test(one.name) ? "\u{F02CB}" : /hdmi|display|monitor/i.test(one.name) ? "\u{F0379}" : "\u{F04C3}" }
                    NightText { x: 26; width: parent.width - 48; anchors.verticalCenter: parent.verticalCenter; text: one.name; weight: Font.Medium; color: one.on || pick.containsMouse ? Night.text : Night.sub }
                    NightStar { size: 14; x: parent.width - 10 - width / 2; anchors.verticalCenter: parent.verticalCenter; scale: one.on ? 1 : 0; Behavior on scale { NumberAnimation { duration: 600; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } } }
                    MouseArea {
                        id: pick
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { if (one.on) return; if (side.out) Audio.setDefaultOutput(one.modelData); else MprisController.controlledPlayerId = one.modelData.dbusName; Sounds.playSfx("reusables/iconbutton/click.wav"); }
                    }
                }
            }
            NightText { y: 26; visible: list.count === 0; text: "Nothing yet"; color: Night.dim }
        }
    }
}
