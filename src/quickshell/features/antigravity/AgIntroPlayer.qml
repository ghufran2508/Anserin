import QtQuick

// Plays the Antigravity intro (AgIntro) once inside the Agents panel's card: its own clock, its sound cues, and the
// reveal of the Studio underneath (the owner shows the Studio from `revealing` on). A click skips to the end.
Item {
    id: player

    property real t: 0
    property bool playing: false
    property string userName: ""
    property var frameRects: []
    property var frameDetails: []
    property real cardRadius: 22
    property url revealShader: ""
    property var studio: null              // the Studio being revealed (ClaudeStudioView): its boxes become the wireframe
    property bool wanted: false            // it will play soon: made piece by piece until then, and kept only while it plays
    readonly property var intro: introLoader.item
    readonly property bool revealing: intro !== null && t >= intro.tReveal
    readonly property bool done: intro === null || t >= intro.endT
    property real lastT: -1

    signal sfxRequested(string file, real volume)
    signal finished()

    function play() { lastT = -1; t = 0; playing = true; frameTimer.restart(); }   // also finishes making it

    // the wireframe follows the real Studio's boxes, measured once it has settled (well before the lines fly)
    function measure() {
        if (!studio) { if (playing) frameTimer.restart(); return; }
        const rects = studio.frameBoxes(player), det = [];
        for (let i = 0; i < rects.length; i++) {
            const q = rects[i], n = q.h > 300 ? 6 : 2;
            for (let k = 0; k < n; k++)
                det.push({ x1: q.x + 16, y1: q.y + 34 + k * Math.min(40, (q.h - 50) / n),
                           x2: q.x + 16 + (q.w - 32) * (0.35 + 0.5 * ((i * 7 + k * 3) % 5) / 5), y2: 0, rect: i });
        }
        frameRects = rects;
        frameDetails = det;
    }
    Timer { id: frameTimer; interval: 700; onTriggered: player.measure() }
    function skip() { if (playing) { t = intro.endT; playing = false; finished(); } }
    function reset() { playing = false; t = 0; lastT = -1; }

    visible: playing && !done
    FrameAnimation {
        running: player.playing
        onTriggered: {
            // a slow frame never jumps a beat (sounds and hits stay in step)
            const intro = player.intro;
            const nt = Math.min(intro.endT, player.t + Math.min(50, frameTime * 1000));
            for (const c of intro.cues)
                if (player.lastT < c.at && nt >= c.at) player.sfxRequested(c.file, c.vol);
            player.lastT = nt;
            player.t = nt;
            if (player.done) { player.playing = false; player.finished(); }
        }
    }

    Loader {
        id: introLoader
        anchors.fill: parent
        active: player.wanted || player.playing
        asynchronous: !player.playing
        sourceComponent: Component {
            AgIntro {
                t: player.t
                userName: player.userName
                frameRects: player.frameRects
                frameDetails: player.frameDetails
                cardRadius: player.cardRadius
                revealShader: player.revealShader.toString() !== "" ? player.revealShader : Qt.resolvedUrl("../../../assets/shaders/transitions/ag_hits_reveal.frag.qsb")
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: player.playing && !player.revealing
        cursorShape: Qt.PointingHandCursor
        onClicked: player.skip()
    }
}
