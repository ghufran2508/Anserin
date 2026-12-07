import QtQuick
import "../../"
import "."

// The Control Center's Fox look: the seven switches are the stars of a fox, and the lines between those that are on
// light up. What it shows and does is ControlCenter's (ctrl, actions).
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
    readonly property var stars: [[136, 12], [64, 130], [420, 134], [224, 134], [303, 240], [132, 362], [226, 364]]
    readonly property var sides: ["r", "l", "t", "r", "r", "l", "b"]
    readonly property var bones: [[1, 0], [0, 3], [3, 4], [4, 2], [3, 5], [4, 6]]
    readonly property real mid: height / 2
    readonly property real k: Math.max(0.6, Math.min(1.12, (height - 330) / 400))
    readonly property real fx: 632
    readonly property real fy: mid - 375 * k / 2 - 96

    NightSwitches { id: switches; ctrl: view.ctrl; actions: view.actions }
    opacity: ctrl.introStar
    NightVeil { anchors.fill: parent; edge: view.edge; running: view.ctrl.visible; calm: view.ctrl.introStar < 1 }
    MouseArea { anchors.fill: parent; onClicked: masterWindow.switchWidget("hidden", "") }

    Item {
        id: stage
        x: view.edge === "right" ? parent.width - width : 0
        width: Math.min(1180, parent.width); height: parent.height
        HoverHandler { id: hover }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: (e) => {
                if (view.control || e.button !== Qt.LeftButton) return;
                const q = [];
                for (let i = 0; i < foxStars.count; i++) {
                    const it = foxStars.itemAt(i);
                    if (!it) continue;
                    const p = it.mapToItem(stage, 24, 24);
                    q.push({ idx: i, at: Date.now() + Math.hypot(p.x - e.x, p.y - e.y) * 0.9 });
                }
                view.waveQueue = q;
            }
        }

        NightTabs {
            x: view.control ? parent.width - 60 - width : 120
            Behavior on x { enabled: view.ctrl.visible; NumberAnimation { duration: 550; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.out } }
            y: Math.max(10, view.mid - 350); width: 390
            ctrl: view.ctrl
        }
        Item {
            anchors.fill: parent
            opacity: view.control ? 0 : 1
            visible: opacity > 0
            enabled: !view.control
            Behavior on opacity { NumberAnimation { duration: 280 } }
            NightClock { x: 120; y: view.mid - 290; width: 390; size: 104 }
            NightNotes { x: 120; y: view.mid - 150; width: 390; height: 440 }
            NightFigure {
                x: view.fx; y: view.fy; scale: view.k
                width: 440; height: 375
                playing: view.ctrl.visible
                points: view.stars
                bones: view.bones
                lit: view.bones.map(b => switches.on(b[0]) && switches.on(b[1]))
                outline: "M62 128C78 112 96 100 112 90C116 66 122 36 136 10C148 26 158 44 164 62C172 44 184 26 200 14C206 40 206 66 202 88C214 104 222 118 226 134C262 156 292 196 304 244C310 270 312 296 308 318C336 322 362 308 372 280C384 246 372 214 392 176C402 156 412 148 420 132C436 172 440 226 424 276C408 330 364 362 300 364C270 366 240 366 214 364C218 354 214 346 204 342C190 350 180 358 172 364L118 364C116 352 124 344 140 342C142 300 136 262 138 226C126 206 124 188 132 168C112 160 92 152 78 146C68 144 60 138 62 128Z"
                detail: "M122 106C128 102 136 102 142 106M132 168C150 176 170 172 184 160M300 320C254 314 218 328 206 342M172 362C166 324 164 290 174 252M392 182C406 190 422 194 434 188M372 280C392 270 408 250 414 226M138 226C150 236 160 238 172 234M146 44C150 54 154 62 158 70M190 44C192 56 194 68 194 78"
            }
            Repeater {
                id: foxStars
                model: view.stars
                FoxSwitch {
                    required property var modelData
                    x: view.fx + modelData[0] * view.k - 24; y: view.fy + modelData[1] * view.k - 24
                    desk: switches
                    side: view.sides[index]
                    onLitUp: (i) => {
                        for (let b = 0; b < view.bones.length; b++) {
                            const bone = view.bones[b];
                            if (bone[0] !== i && bone[1] !== i) continue;
                            const o = bone[0] === i ? bone[1] : bone[0];
                            if (!switches.on(o)) continue;
                            const a = foxStars.itemAt(i), c = foxStars.itemAt(o);
                            if (a && c) Night.comet(a, 24, 24, c, 24, 24, 480, 10, 0, (l, x, y) => l.burst(x, y, 5, 70, 5));
                        }
                    }
                }
            }
            NightLevels { x: 620; y: view.fy + 375 * view.k + 52; width: Math.min(480, parent.width - x - 40); desk: switches }
        }
        NightSettings {
            id: settings
            x: parent.width - 60 - width; y: Math.max(64, view.mid - 296)
            width: 628; height: Math.min(680, parent.height - y - 60)
            ctrl: view.ctrl
            closeSeq: view.closeSeq
        }
    }
    property var waveQueue: []
    Connections { target: view.ctrl; function onVisibleChanged() { if (!view.ctrl.visible) view.waveQueue = []; } }
    Timer {
        interval: 24; repeat: true
        running: view.waveQueue.length > 0 && view.ctrl.visible && !view.control
        onTriggered: {
            const now = Date.now(), left = [];
            for (let i = 0; i < view.waveQueue.length; i++) {
                const w = view.waveQueue[i];
                if (now >= w.at) { const it = foxStars.itemAt(w.idx); if (it) it.pulse(); }
                else left.push(w);
            }
            view.waveQueue = left;
        }
    }
    NightFx { id: sparks }
}
