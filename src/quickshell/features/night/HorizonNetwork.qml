import QtQuick
import Quickshell
import Quickshell.Io
import "../../"
import "../network/orbit" as Net
import "."

// The Network page in the night looks: northern lights as tall and bright as the signal, the network in use in words
// under them, the others as stars in a list. The one that is picked flies up to the lights. What it shows and does is
// NetworkStore's.
Item {
    id: page
    property var hub
    property bool active: false
    property rect frame: Qt.rect(0, 0, 0, 0)   // the window round it, in its own coordinates; none: on the open sky
    property var corners: [0, 0, 0, 0]
    property bool preview: false
    implicitWidth: 428; implicitHeight: 620
    Net.NetworkStore { id: store; live: page.active && !page.preview }
    readonly property bool bt: store.activeMode === "bt"
    readonly property bool on: store.currentPower
    readonly property var now: on ? store.activeConnection : null
    property bool typing: false
    onTypingChanged: if (hub) hub.pageTyping = typing
    Component.onDestruction: if (hub && typing) hub.pageTyping = false

    // ---------- the list: what is there keeps its place ----------
    property var ids: []
    readonly property var shownList: on ? store.currentList.filter(x => !now || x.id !== now.id) : []
    function entry(id) { return store.currentList.find(x => x.id === id) || null; }
    function order() {
        const have = shownList.map(x => x.id), kept = ids.filter(id => have.indexOf(id) >= 0), out = kept.concat(have.filter(id => kept.indexOf(id) < 0));
        if (JSON.stringify(out) !== JSON.stringify(ids)) ids = out;
    }
    onShownListChanged: { order(); judge(); }
    Component.onCompleted: { order(); if (active) freshen(); }

    // ---------- joining one ----------
    property string busy: ""             // the one on its way
    property string busyName: ""
    property string wrong: ""            // why the last password was not taken
    property bool sure: false            // Forget was pressed once
    readonly property bool asked: store.passwordPromptId !== ""
    onAskedChanged: if (!asked) { wrong = ""; typing = false; }
    Timer { id: unsure; interval: 2600; onTriggered: page.sure = false }
    onNowChanged: { sure = false; judge(); }
    function want(id) {
        if (busy !== "" || preview) return;
        const x = entry(id);
        if (!x) return;
        wrong = "";
        if (x.connected) { if (bt) store.focusedBtMac = x.mac; return; }
        if (!bt && x.locked && !x.saved) { Sounds.playSfx("reusables/dropdown/click.wav", 0.4); store.passwordPromptId = store.passwordPromptId === id ? "" : id; return; }
        store.passwordPromptId = "";
        go(x);
        store.startConnect(id);
    }
    function join(id, password) {
        const x = entry(id);
        if (!x || busy !== "") return;
        if (password.length < 8) { wrong = "At least 8 characters"; return; }
        store.passwordPromptId = "";
        go(x);
        store.submitPassword(id, password);
    }
    function go(x) {
        busy = x.id; busyName = x.name;
        began = Date.now();
        Sounds.playSfx("network/silk_drag.wav", 0.5);
        const i = ids.indexOf(x.id), row = i >= 0 ? list.itemAtIndex(i) : null, s = row && row.child ? row.child.star : null;
        const p = s ? s.mapToItem(page, s.width / 2, s.height / 2) : Qt.point(14, 400);
        flyer.fly(p, Qt.point(236, 104));
    }
    property double began: 0
    function arrived() { return bt ? store.btDevices.some(d => d.id === busy && d.connected) : store.nets_realConnected() === busy; }
    // it ends once the star is there and the network has said yes or no
    function judge() {
        if (busy === "" || (!flyer.there && flyer.going)) return;
        if (arrived()) {
            busy = "";
            flyer.end();
            lights.hitAt = Qt.vector2d(236 - lights.x, 104 - lights.y); lights.hit = 0; flash.restart(); lights.flare = 0.12;
            const a = lights.x, b = lights.x + lights.width;
            Night.fx(page, 236, 104, (l, x, y) => l.spread(x, y, x + a - 236, x + b - 236));
            Sounds.playSfx("network/connect.wav", 0.72);
        } else if (store.connectingId === "" && store.pskId === "" && Date.now() - began > 1500) {
            busy = "";
            flyer.fail();
        }
    }
    Timer { interval: 400; repeat: true; running: page.active && page.busy !== ""; onTriggered: page.judge() }
    Connections {
        target: store
        function onPasswordChecked(id, ok) {
            if (ok) { page.judge(); return; }
            if (page.busy === id) { page.busy = ""; flyer.fail(); }
            if (page.active && page.on && !page.bt) { store.passwordPromptId = id; page.wrong = "That password did not work"; Sounds.playSfx("network/error.wav"); }
        }
        function onActiveModeChanged() { page.ids = []; page.order(); lights.sig *= 0.3; page.busy = ""; flyer.end(); }
    }
    function freshen() { if (!preview) { store.readLink(); store.readProfiles(); } }
    onActiveChanged: if (active) Qt.callLater(freshen); else { store.passwordPromptId = ""; busy = ""; flyer.end(); sure = false; }

    // ---------- how fast it is ----------
    property real down: 0
    property real up: 0
    property var last: null
    FileView { id: rx; path: store.wifiIface !== "" ? "/sys/class/net/" + store.wifiIface + "/statistics/rx_bytes" : ""; blockLoading: true; printErrors: false }
    FileView { id: tx; path: store.wifiIface !== "" ? "/sys/class/net/" + store.wifiIface + "/statistics/tx_bytes" : ""; blockLoading: true; printErrors: false }
    Timer {
        interval: 1500; repeat: true; triggeredOnStart: true
        running: page.active && !page.bt && page.now !== null
        onRunningChanged: if (!running) page.last = null
        onTriggered: {
            rx.reload(); tx.reload();
            const r = Number(rx.text()), s = Number(tx.text()), t = Date.now(), l = page.last;
            if (l && t > l[2]) { page.down = Math.max(0, r - l[0]) / (t - l[2]) / 1000; page.up = Math.max(0, s - l[1]) / (t - l[2]) / 1000; }
            page.last = [r, s, t];
        }
    }
    function speed(v) { return v < 9.95 ? v.toFixed(1) : String(Math.round(v)); }

    Item {
        id: lights
        readonly property bool framed: page.frame.width > 0
        x: framed ? page.frame.x : -152; y: framed ? page.frame.y : -170
        width: framed ? page.frame.width : 732; height: framed ? Math.min(Math.max(520, 208 - y + 220), page.frame.height) : 560
        property real sig: 0
        property real flare: 0
        property real hit: 1
        property vector2d hitAt: Qt.vector2d(0, 0)
        property real dawn: 0
        readonly property real goal: !page.on ? 0 : (page.now ? 0.25 + 0.75 * page.now.sig / 100 : 0.12) * (page.busy !== "" ? 0.55 : 1)
        NumberAnimation on dawn { to: 1; duration: 1500; easing.type: Easing.OutCubic }
        NumberAnimation { id: flash; target: lights; property: "hit"; from: 0; to: 1; duration: 1900 }
        NightPicture {
            anchors.fill: parent
            quality: 0.65; beat: 16
            running: page.active
            onTicked: (dt) => { sky.time += dt; lights.sig += (lights.goal - lights.sig) * Math.min(1, dt * 2.2); lights.flare += -lights.flare * Math.min(1, dt * 1.5); }
            ShaderEffect {
                id: sky
                property vector2d size: Qt.vector2d(width, height)
                property color accent: Night.accent
                property real time: 0
                property vector2d uHitAt: lights.hitAt
                property vector4d uEdge: lights.framed ? Qt.vector4d(60, 30, 30, 90) : Qt.vector4d(140, 60, 150, 90)
                property vector4d uRound: Qt.vector4d(page.corners[0], page.corners[1], page.corners[2], page.corners[3])
                property real uSig: lights.sig
                property real uFlare: lights.flare
                property real uIn: lights.dawn
                property real uFoot: 208 - lights.y
                property real uHit: lights.hit
                fragmentShader: Night.shaders + "aurora.frag.qsb"
            }
        }
    }

    NightPageTabs { names: ["Wi-Fi", "Bluetooth"]; current: page.bt ? 1 : 0; onPicked: (i) => { if (!page.preview) store.setMode(i === 1 ? "bt" : "wifi"); } }
    NightOnOff { x: 428 - 122; y: -2; on: page.on; busy: store.isPowerPending; onToggled: if (!page.preview) store.togglePower() }

    readonly property string head: !on ? (bt ? "Bluetooth" : "Wi-Fi") + " is off" : busy !== "" ? busyName : now ? now.name : "Not connected"
    NightRise {
        y: 200; height: 130
        NightNum {
            width: 428; size: 50; height: 58; text: page.head
            elide: Text.ElideNone; clip: true; ends: implicitWidth > 428 ? 40 : 0
            font.letterSpacing: -1.5
        }
        NightText {
            y: 58; color: Night.sub
            text: !page.on ? "Turn it on to see what is around" : page.busy !== "" ? "Connecting" : !page.now ? "Pick one below"
                : ["Connected", page.bt ? (page.now.battery >= 0 ? page.now.battery + "% battery" : "") : page.now.band].filter(x => x).join(", ")
        }
        Row {
            y: 86; height: 44; spacing: 18
            visible: page.now !== null && !page.bt && page.busy === ""
            Repeater {
                model: [{ icon: "\u{F0045}", up: false }, { icon: "\u{F005D}", up: true }]
                Row {
                    id: spd
                    required property var modelData
                    height: 44; spacing: 6
                    NightIcon { anchors.verticalCenter: parent.verticalCenter; text: spd.modelData.icon; font.pixelSize: 16; color: Night.accent }
                    NightText { anchors.verticalCenter: parent.verticalCenter; width: 30; horizontalAlignment: Text.AlignRight; text: page.speed(spd.modelData.up ? page.up : page.down); font.pixelSize: 14; weight: Font.Medium; font.features: ({ "tnum": 1 }) }
                    NightText { anchors.verticalCenter: parent.verticalCenter; text: "MB/s"; font.pixelSize: 14; color: Night.sub }
                }
            }
        }
        Row {
            anchors.right: parent.right; anchors.rightMargin: -9; y: 86
            visible: page.now !== null && page.busy === ""
            NightButton { height: 44; hug: 9; textSize: 15; text: "Disconnect"; onClicked: if (!page.preview) store.disconnectItem(page.now.id, true) }
            NightButton {
                height: 44; hug: 9; textSize: 15
                text: page.sure ? "Press again" : page.bt ? "Unpair" : "Forget"
                onClicked: { if (page.preview) return; if (page.sure) { page.sure = false; store.forgetActive(); } else { page.sure = true; unsure.restart(); } }
            }
        }
    }
    ListView {
        id: list
        x: -12; y: 338; width: 452; height: 282
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickDeceleration: 3400
        maximumFlickVelocity: 4000
        model: ScriptModel { values: page.ids }
        property real scrollGoal: 0
        NumberAnimation { id: smoothScroll; target: list; property: "contentY"; duration: 220; easing.type: Easing.OutCubic }
        onMovementStarted: smoothScroll.stop()
        WheelHandler {
            target: null
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: (e) => {
                const maxY = Math.max(0, list.contentHeight - list.height);
                if (maxY <= 0) return;
                const hasPx = e.pixelDelta && e.pixelDelta.y !== 0;
                const ay = e.angleDelta ? e.angleDelta.y : 0;
                const discrete = !hasPx || (Math.abs(ay) >= 120 && Math.abs(ay) % 120 === 0);
                if (discrete) {
                    const base = smoothScroll.running ? list.scrollGoal : list.contentY;
                    list.scrollGoal = Math.max(0, Math.min(maxY, base - (ay / 120) * 140));
                    smoothScroll.stop();
                    smoothScroll.to = list.scrollGoal;
                    smoothScroll.start();
                } else {
                    smoothScroll.stop();
                    list.contentY = Math.max(0, Math.min(maxY, list.contentY - e.pixelDelta.y));
                    list.scrollGoal = list.contentY;
                }
                e.accepted = true;
            }
        }
        add: Transition { NumberAnimation { properties: "opacity"; from: 0; to: 1; duration: 350 } }
        remove: Transition { NumberAnimation { properties: "opacity"; to: 0; duration: 200 } }
        displaced: Transition { NumberAnimation { properties: "y"; duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.out } }
        delegate: Item {
            id: slot
            required property string modelData
            property alias child: net
            width: list.width; height: net.height
            NightNetRow {
                id: net
                width: parent.width
                it: page.entry(slot.modelData)
                bt: page.bt
                asking: store.passwordPromptId === slot.modelData
                gone: page.busy === slot.modelData
                wrong: asking ? page.wrong : ""
                onTypingChanged: page.typing = typing
                onPicked: page.want(slot.modelData)
                onJoined: (p) => page.join(slot.modelData, p)
                onDropped: { store.passwordPromptId = ""; page.wrong = ""; }
            }
        }
    }
    NightFlyer { id: flyer; anchors.fill: parent; z: 5; onLanded: page.judge() }
}
