import QtQuick
import "../../"
import "."

// From one song to the next: in low over the top of this planet, out past it, into warp cruise if the player has not
// reported the next song yet, and straight into the next planet the moment it arrives.
Item {
    id: root
    property rect frame: Qt.rect(0, 0, 0, 0)
    property real play: 1
    property bool active: false
    property bool going: false
    property bool away: false            // it has left: the planet of the page is not seen
    property bool cruising: false        // holding in hyperspace warp while waiting for the new song/cover
    property int way: 1
    property real departP: 0             // 0..1 leaving the old planet
    property real arriveP: 0             // 0..1 approaching the new planet
    property real cruiseOffset: 0        // continuous warp star travel while cruising
    property bool waitingForTrack: false
    property bool pendingArrive: false
    property bool arrivingSent: false
    readonly property bool landingStarted: arriveAnim.running || finishPause.running
    signal arriving()                    // the other planet is nearly there
    signal landed()
    readonly property bool framed: frame.width > 0
    x: framed ? frame.x : -152; y: framed ? frame.y : -150
    width: framed ? frame.width : 732; height: framed ? Math.min(720, frame.height) : 620

    // Immediate departure on Next/Prev button click -> cruises in warp until land(to) is called
    function depart(dir, from) {
        if (going && !landingStarted && way === dir) {
            waitingForTrack = true;
            pendingArrive = false;
            coverWait.stop();
            cruiseGuard.restart();
            return;
        }
        wait.stop(); coverWait.stop(); departAnim.stop(); arriveAnim.stop(); finishPause.stop();
        way = dir;
        departP = 0; arriveP = 0; cruiseOffset = 0;
        waitingForTrack = true;
        pendingArrive = false;
        arrivingSent = false;
        cruising = false;
        if (dir > 0) { near.art = from; far.art = ""; }
        else { far.art = from; near.art = ""; }
        going = true;
        away = true;
        departAnim.start();
        cruiseGuard.restart();
    }

    // Destination song detected -> prepare its cover and launch arrival phase
    function land(to) {
        if (!going) return;
        cruiseGuard.stop();
        if (way > 0) far.art = to;
        else near.art = to;
        waitingForTrack = false;
        if (landingStarted) return;
        pendingArrive = true;
        if (!departAnim.running) beginArrive();
    }

    // One-shot flight for spontaneous track changes (e.g. autoplay)
    function go(dir, from, to) {
        wait.stop(); coverWait.stop(); departAnim.stop(); arriveAnim.stop(); finishPause.stop(); cruiseGuard.stop();
        way = dir;
        departP = 0; arriveP = 0; cruiseOffset = 0;
        waitingForTrack = false;
        pendingArrive = true;
        arrivingSent = false;
        cruising = false;
        near.art = dir > 0 ? from : to;
        far.art = dir > 0 ? to : from;
        going = true;
        if (near.ready && far.ready) { away = true; departAnim.start(); }
        else wait.restart();
    }

    function cover(art) {
        if (!going) return;
        if (way > 0) far.art = art;
        else near.art = art;
    }

    function beginArrive() {
        if (!going || arriveAnim.running) return;
        pendingArrive = false;
        arrivingSent = false;
        const target = way > 0 ? far : near;
        if (target.ready || target.art === "") {
            cruising = false;
            arriveAnim.start();
        } else {
            cruising = true;
            coverWait.restart();
        }
    }

    function stop() {
        if (!going) return;
        wait.stop(); coverWait.stop(); cruiseGuard.stop();
        departAnim.stop(); arriveAnim.stop(); finishPause.stop();
        going = away = cruising = waitingForTrack = pendingArrive = arrivingSent = false;
        departP = 0; arriveP = 0; cruiseOffset = 0;
        landed();
    }

    onActiveChanged: if (!active) stop()
    Timer { id: wait; interval: 220; onTriggered: if (root.going && !departAnim.running) { root.away = true; departAnim.start(); } }
    Timer { id: coverWait; interval: 260; onTriggered: if (root.going && !arriveAnim.running) { root.cruising = false; arriveAnim.start(); } }
    // Safety net: if player has no next/prev song and never reports a change, land back on current planet cleanly
    Timer { id: cruiseGuard; interval: 4200; onTriggered: if (root.going && root.waitingForTrack) root.land(root.way > 0 ? near.art : far.art) }

    readonly property bool ready: near.ready && far.ready
    onReadyChanged: {
        if (ready && wait.running) { wait.stop(); away = true; departAnim.start(); }
        if (coverWait.running && (way > 0 ? far.ready : near.ready)) { coverWait.stop(); cruising = false; arriveAnim.start(); }
    }

    NumberAnimation {
        id: departAnim
        target: root; property: "departP"; from: 0; to: 1
        duration: 440; easing.type: Easing.InOutQuad
        onFinished: {
            if (!root.going) return;
            if (root.pendingArrive) root.beginArrive();
            else root.cruising = true;
        }
    }
    NumberAnimation {
        id: arriveAnim
        target: root; property: "arriveP"; from: 0; to: 1
        duration: 560; easing.type: Easing.OutCubic
        onFinished: {
            if (!root.going) return;
            root.away = false;
            finishPause.restart();
        }
    }
    onArrivePChanged: {
        if (arriveP > 0.78 && arriveAnim.running && !arrivingSent) {
            arrivingSent = true;
            arriving();
        }
    }
    Timer {
        id: finishPause; interval: 280
        onTriggered: {
            root.going = false;
            root.cruising = false;
            root.arrivingSent = false;
            root.departP = 0; root.arriveP = 0; root.cruiseOffset = 0;
            root.landed();
        }
    }

    NightCover { id: near }
    NightCover { id: far }
    NightPicture {
        anchors.fill: parent
        visible: root.going
        quality: 0.72; beat: 16
        running: root.going
        onTicked: (dt) => {
            if (root.cruising) root.cruiseOffset += dt * 1.9;
        }
        ShaderEffect {
            id: view
            function sm(a, z, v) { const t = Math.max(0, Math.min(1, (v - a) / (z - a))); return t * t * (3 - 2 * t); }
            readonly property real dp: root.way > 0 ? root.departP : (1 - root.arriveP)
            readonly property real ap: root.way > 0 ? root.arriveP : (1 - root.departP)
            readonly property real cx: 214 - root.x
            readonly property real cy: 176 - root.y
            readonly property real e1: Math.pow(sm(0, 0.72, dp), 1.35)
            readonly property real e2: sm(0.55, 1.0, dp)
            readonly property real big: 112 * Math.exp(2.9 * e1)
            readonly property real crest: cy - 112 + 128 * e1 + 420 * Math.pow(e2, 1.5)
            readonly property real g: 1 - Math.pow(1 - sm(0, 1, ap), 2)
            property vector2d size: Qt.vector2d(width, height)
            property color accent: Night.accent
            property real time: 0
            property vector2d uCn: Qt.vector2d(cx - 40 * e1, crest + big)
            property vector2d uCf: Qt.vector2d(cx, cy - 62 + 62 * Math.pow(g, 1.6))
            property vector2d uVp: Qt.vector2d(cx, cy - 62)
            property real uRn: big
            property real uRf: 112 * Math.exp(-4.4 * (1 - g))
            property real uFn: (root.waitingForTrack && root.way < 0) ? 0 : (1 - sm(0.72, 1.0, dp))
            property real uFf: (root.waitingForTrack && root.way > 0) ? 0 : sm(0.0, 0.24, ap)
            property real uWarp: root.cruising ? 1.0 : Math.min(1.0, Math.max(
                root.departP > 0 && root.departP < 1 ? Math.pow(Math.sin(Math.PI * 0.5 * root.departP), 1.2) : (root.departP >= 1 && root.arriveP <= 0 ? 1.0 : 0),
                root.arriveP > 0 && root.arriveP < 1 ? Math.pow(Math.cos(Math.PI * 0.5 * root.arriveP), 1.2) : 0
            ))
            property real uGone: (root.way > 0 ? 1 : -1) * (root.departP * 0.85 + root.arriveP * 0.85 + root.cruiseOffset)
            property real uPlay: root.play
            property real uRoll: dp * 0.55
            property real uEnd: 358 - root.y + 34
            property real uOval: root.framed ? 0 : 1
            property var uPic: root.nearCover.texture
            property var uPic2: root.farCover.texture
            fragmentShader: Night.shaders + "flight.frag.qsb"
        }
    }
    readonly property Item nearCover: near
    readonly property Item farCover: far
}
