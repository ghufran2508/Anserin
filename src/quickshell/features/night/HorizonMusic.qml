import QtQuick
import "../../"
import "."

// The Music page in the night looks: the cover is a planet and the song its ring (drag along it). Another song is flown to.
// Under it the words, the equalizer and the sound.
Item {
    id: page
    property var hub
    property bool active: false
    property rect frame: Qt.rect(0, 0, 0, 0)   // the window round it, in its own coordinates; none: on the open sky
    property int tab: 0
    implicitWidth: 428; implicitHeight: rows.height
    readonly property var player: MprisController.activePlayer
    readonly property real total: player && player.lengthSupported ? player.length : 0
    readonly property bool playing: MprisController.isPlaying

    // ---------- where the song is ----------
    property real part: 0                // 0..1, as shown on the ring
    property bool pulling: false
    property real held: 0                // just after a jump, until the player says the same
    property double heldAt: 0
    property int sec: 0
    function now() {
        if (Date.now() - heldAt < 1300) return held + (playing ? (Date.now() - heldAt) / 1000 : 0);
        return player ? player.position : 0;
    }
    function jump(to) {
        if (!player || !player.canSeek || total <= 0) return;
        to = Math.max(0, Math.min(total - 0.5, to));
        held = to; heldAt = Date.now();
        if (Lyrics.player === player) Lyrics.noteSeek(to);
        player.position = to;
        MprisController.livePosition = to;
    }
    function clock(s) { s = Math.max(0, Math.floor(s)); const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), x = String(s % 60).padStart(2, "0"); return h > 0 ? h + ":" + String(m).padStart(2, "0") + ":" + x : m + ":" + x; }

    // ---------- what moves by itself (in-place bands: zero per-frame array allocation on Lyrics tab) ----------
    property real dawn: 0
    property real play: 0
    property var _bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property var bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    NumberAnimation { id: rise; target: page; property: "dawn"; from: 0; to: 1; duration: 1500; easing.type: Easing.OutCubic }
    function tick(dt) {
        if (!holding) {
            const to = total > 0 ? Math.max(0, Math.min(0.9999, now() / total)) : 0, d = to - part;
            if (!pulling) part = Math.abs(d) < 0.004 ? to : part + d * Math.min(1, dt * 6);
            sec = Math.floor(pulling ? part * total : now());
        }
        play += ((playing ? 1 : 0) - play) * Math.min(1, dt * 5);
        const l = Cava.barLevels, k = Math.min(1, dt * 9), B = _bands, hasCava = playing && l.length >= 64;
        for (let i = 0; i < 16; i++) {
            const raw = hasCava ? (l[i * 4] + l[i * 4 + 1] + l[i * 4 + 2] + l[i * 4 + 3]) * 0.25 : 0;
            B[i] += (Math.pow(Math.max(0, Math.min(1, raw)), 0.8) * 0.95 + 0.015 - B[i]) * k;
        }
        planet.uBandA = Qt.vector4d(B[0], B[1], B[2], B[3]);
        planet.uBandB = Qt.vector4d(B[4], B[5], B[6], B[7]);
        planet.uBandC = Qt.vector4d(B[8], B[9], B[10], B[11]);
        planet.uBandD = Qt.vector4d(B[12], B[13], B[14], B[15]);
        planet.uR = 112 * (1 + 0.022 * Math.max(0, (B[0] + B[1]) * 0.5 - 0.25) * play);
        if (tab === 1 || tab === 2) bands = B.slice();
    }
    property bool hearingCava: false
    property bool hearingLyrics: false
    function listen() {
        const wantCava = active && playing;
        const wantLyrics = active && tab === 0;
        if (hearingCava !== wantCava) {
            hearingCava = wantCava;
            if (wantCava) Cava.registerConsumer(); else Cava.unregisterConsumer();
        }
        if (hearingLyrics !== wantLyrics) {
            hearingLyrics = wantLyrics;
            if (wantLyrics) Lyrics.subscribe(); else Lyrics.unsubscribe();
        }
    }
    onPlayingChanged: {
        listen();
        if (!holding && (!player || song === Night.songSeen)) displayPlaying = playing;
        if (!active) return;
        // Extend settle window if player briefly drops to Paused (e.g. Chromium fallback tab), shorten once Playing resumes
        if (landSettle.running) {
            landSettle.interval = (departWasPlaying && !playing) ? 950 : 260;
            landSettle.restart();
        } else if (soon.running) {
            soon.interval = (autoWasPlaying && !playing) ? 950 : 280;
            soon.restart();
        }
    }
    onTabChanged: listen()
    onActiveChanged: {
        listen();
        if (active) {
            rise.restart();
            syncNow();
        } else {
            pulling = false;
            soon.stop(); landSettle.stop(); late.stop(); prevRetry.stop();
            again = false; asked = 0; holding = false;
            departFromSong = ""; departWasPlaying = false; autoWasPlaying = false;
        }
    }
    Component.onCompleted: {
        listen();
        if (active) { rise.restart(); syncNow(); }
        else { syncDisplay(); }
    }
    Component.onDestruction: {
        if (hearingCava) Cava.unregisterConsumer();
        if (hearingLyrics) Lyrics.unsubscribe();
    }

    // ---------- from song to song ----------
    readonly property string song: player ? MprisController.plainTitle(MprisController.trackTitle) : ""
    readonly property string art: MprisController.artUrl
    readonly property string liveTitle: player ? MprisController.trackTitle || "Unknown song" : "Nothing playing"
    readonly property string liveArtist: player ? MprisController.trackArtist : "Start a song and it shows up here"
    property string displayTitle: ""
    property string displayArtist: ""
    property real displayTotal: 0
    property bool displayPlaying: false
    property bool holding: false         // keep previous song metadata & lyrics until the next song settles
    property string cover: Night.coverSeen
    property double asked: 0             // Previous or Next was pressed, and which
    property int want: 1
    property bool again: false           // it changed once more on the way
    property string prevSnapSong: ""
    property string departFromSong: ""
    property bool departWasPlaying: false
    property bool autoWasPlaying: false
    function syncDisplay() {
        displayTitle = liveTitle;
        displayArtist = liveArtist;
        displayTotal = total;
        displayPlaying = playing;
    }
    function releaseHold() {
        holding = false;
        syncDisplay();
    }
    function syncNow() {
        soon.stop(); landSettle.stop(); late.stop(); prevRetry.stop();
        again = false; asked = 0;
        departFromSong = ""; departWasPlaying = false; autoWasPlaying = false;
        holding = false;
        Night.songSeen = song;
        if (song !== "") arrive();
        syncDisplay();
    }
    onLiveTitleChanged: if (!holding && (!player || song === Night.songSeen)) displayTitle = liveTitle
    onLiveArtistChanged: if (!holding && (!player || song === Night.songSeen)) displayArtist = liveArtist
    onTotalChanged: if (!holding && (!player || song === Night.songSeen)) displayTotal = total
    function goPrev() {
        if (!player || !player.canGoPrevious) return;
        const pos = now();
        asked = Date.now(); want = -1;
        prevSnapSong = song;
        if (!flight.going) {
            departFromSong = song;
            departWasPlaying = playing;
        }
        holding = true;
        prevRetry.stop(); soon.stop(); landSettle.stop();
        player.previous();
        flight.depart(-1, cover);
        // Some MPRIS players rewind to 0:00 on the first Previous when > 2s in -> fire a 2nd Previous only if it actually rewound
        if (pos > 2.0) prevRetry.restart();
    }
    function goNext() {
        if (!player || !player.canGoNext) return;
        asked = Date.now(); want = 1;
        if (!flight.going) {
            departFromSong = song;
            departWasPlaying = playing;
        }
        holding = true;
        prevRetry.stop(); soon.stop(); landSettle.stop();
        player.next();
        flight.depart(1, cover);
    }
    Timer {
        id: prevRetry
        interval: 280
        onTriggered: {
            if (page.active && page.player && page.player.canGoPrevious && page.song === page.prevSnapSong && page.now() < 2.0) {
                page.player.previous();
            }
        }
    }
    onSongChanged: look()
    onArtChanged: {
        if (!active || art === "" || song === "") return;
        if (flight.going) {
            if (!flight.waitingForTrack && song === Night.songSeen) {
                flight.cover(art);
                if (flight.landingStarted) arrive();
            }
        } else if (!holding) {
            late.restart();
        }
    }
    // it may come before the name of its song does
    Timer { id: late; interval: 420; onTriggered: if (page.active && !flight.going && !soon.running && !landSettle.running && page.song === Night.songSeen) page.arrive() }
    function arrive() { cover = art; Night.coverSeen = art; }
    function scheduleLand() {
        landSettle.interval = (departWasPlaying && !playing) ? 950 : 260;
        landSettle.restart();
    }
    // between two songs a player may say nothing for a moment (or flash a paused background browser tab)
    function look() {
        if (!active || song === "") return;
        if (flight.going && !flight.landingStarted) {
            if (song !== departFromSong) prevRetry.stop();
            scheduleLand();
            return;
        }
        if (flight.going && flight.landingStarted) {
            // Late correction from the same Next/Prev switch (e.g. slow network): update landing target in place, no 2nd flight
            if (Date.now() - asked < 3500) {
                Night.songSeen = song;
                flight.cover(art);
                arrive();
                releaseHold();
                return;
            }
            if (song !== Night.songSeen) again = true;
            return;
        }
        if (Night.songSeen === "" || Night.songSeen === song) {
            soon.stop();
            Night.songSeen = song;
            arrive();
            releaseHold();
            return;
        }
        prevRetry.stop();
        if (!soon.running) {
            autoWasPlaying = playing || play > 0.5;
            holding = true;
        }
        soon.interval = (autoWasPlaying && !playing) ? 950 : 280;
        soon.restart();
    }
    Timer {
        id: landSettle                   // wait for transient browser tab / metadata bursts to settle before landing once
        interval: 260
        onTriggered: {
            if (!page.active || !flight.going || flight.landingStarted || page.song === "") return;
            Night.songSeen = page.song;
            page.releaseHold();
            flight.land(page.art);
        }
    }
    Timer {
        id: soon                         // debounce for spontaneous track changes (e.g. autoplay)
        interval: 280
        onTriggered: {
            if (!page.active || page.song === "") { page.releaseHold(); return; }
            if (page.song === Night.songSeen) { page.releaseHold(); return; }
            if (flight.going) {
                if (!flight.landingStarted) {
                    Night.songSeen = page.song;
                    page.releaseHold();
                    flight.land(page.art);
                } else {
                    page.again = true;
                }
                return;
            }
            const dir = Date.now() - page.asked < 6000 ? page.want : 1;
            page.asked = 0;
            Night.songSeen = page.song;
            page.releaseHold();
            flight.go(dir, page.cover, page.art);
        }
    }

    NightFlight {
        id: flight
        frame: page.frame
        active: page.active
        play: page.play
        onArriving: {
            if (!page.active) return;
            if (page.holding) page.releaseHold();
            if (page.cover !== page.art) page.arrive();
        }
        onLanded: {
            if (!page.active) return;
            if (page.holding) page.releaseHold();
            page.arrive();
            if (page.again) { page.again = false; page.look(); }
        }
    }
    NightCover { id: worn; art: page.cover }
    NightPicture {
        x: -42; y: -40; width: 512; height: 432
        quality: 0.78; beat: 16
        running: page.active && !flight.away
        opacity: flight.away ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: flight.away ? 160 : 260 } }
        onTicked: (dt) => { planet.time += dt; page.tick(dt); }
        ShaderEffect {
            id: planet
            property vector2d size: Qt.vector2d(width, height)
            property color accent: Night.accent
            property real time: 0
            property vector2d uC: Qt.vector2d(256, 216)
            property vector4d uBandA: Qt.vector4d(0, 0, 0, 0)
            property vector4d uBandB: Qt.vector4d(0, 0, 0, 0)
            property vector4d uBandC: Qt.vector4d(0, 0, 0, 0)
            property vector4d uBandD: Qt.vector4d(0, 0, 0, 0)
            property real uR: 112
            property real uPart: page.part
            property real uIn: page.dawn
            property real uPlay: page.play
            property var uPic: worn.texture
            fragmentShader: Night.shaders + "saturn.frag.qsb"
        }
    }
    Timer { interval: 16; repeat: true; running: page.active && flight.away; onTriggered: page.tick(0.016) }

    Column {
        id: rows
        width: 428
        Item {
            width: 428; height: 358
            NightText { anchors.bottom: parent.bottom; text: page.clock(page.sec); font.pixelSize: 13; color: Night.sub; font.features: ({ "tnum": 1 }); visible: page.displayTotal > 0 }
            NightText { anchors.bottom: parent.bottom; anchors.right: parent.right; text: page.clock(page.displayTotal); font.pixelSize: 13; color: Night.sub; font.features: ({ "tnum": 1 }); visible: page.displayTotal > 0 }
            MouseArea {
                id: ring
                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                property bool on: false
                // the ring lies tilted round (214, 176); the planet itself does nothing
                function flat(e) { const x = e.x - 214, y = e.y - 176; return Qt.point(0.9689 * x - 0.2474 * y, (0.2474 * x + 0.9689 * y) / 0.34); }
                function holds(e) { const p = flat(e), r = Math.hypot(p.x, p.y) / 112; return (r > 1.1 && r < 2.1) || Math.hypot(e.x - 214, e.y - 176) > 112; }
                function pull(e) { const p = flat(e); page.part = (Math.atan2(p.y, p.x) / 2 / Math.PI + 1.75) % 1; }
                enabled: page.total > 0 && Boolean(page.player && page.player.canSeek)
                cursorShape: enabled && on ? Qt.PointingHandCursor : Qt.ArrowCursor
                onPressed: (e) => { if (!holds(e)) { e.accepted = false; return; } page.pulling = true; pull(e); }
                onPositionChanged: (e) => { on = holds(e); if (page.pulling) pull(e); }
                onReleased: { if (page.pulling) { page.jump(page.part * page.total); page.pulling = false; } }
                onCanceled: page.pulling = false
            }
        }
        Item { width: 1; height: 6 }
        NightRise {
            turn: 1; height: 60
            Item {
                width: 248; height: 60
                clip: true
                NightNum {
                    width: 248; size: 34; height: 40; ends: implicitWidth > 248 ? 34 : 0
                    elide: Text.ElideNone
                    font.letterSpacing: -1
                    text: page.displayTitle
                }
                NightText { y: 39; width: 240; text: page.displayArtist; color: Night.sub }
            }
            Row {
                anchors.right: parent.right
                spacing: 8
                enabled: page.player !== null
                opacity: enabled ? 1 : 0.4
                NightButton { y: 6; width: 48; height: 48; icon: "󰒮"; onClicked: page.goPrev() }
                Rectangle {
                    width: 60; height: 60; radius: 30
                    color: playArea.containsMouse ? "#ffffff" : Night.text
                    scale: playArea.pressed ? 0.9 : playArea.containsMouse ? 1.05 : 1
                    Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.spring } }
                    NightIcon { anchors.centerIn: parent; text: page.displayPlaying ? "󰏤" : "󰐊"; font.pixelSize: 27; color: Night.ink }
                    MouseArea { id: playArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { MprisController.togglePlaying(page.player); Night.burst(playArea, 30, 30, 7, 110, 6, 26); } }
                }
                NightButton { y: 6; width: 48; height: 48; icon: "󰒭"; onClicked: page.goNext() }
            }
        }
        NightRise { turn: 2; height: 50; NightPageTabs { y: 10; names: ["Lyrics", "Equalizer", "Audio"]; current: page.tab; onPicked: (i) => page.tab = i } }
        NightRise {
            turn: 3; height: 190
            Repeater {
                model: [words, eq, sound]
                Loader {
                    id: pane
                    required property var modelData
                    required property int index
                    readonly property bool on: page.tab === index
                    property bool used: false
                    onOnChanged: if (on) used = true
                    Component.onCompleted: used = on
                    active: used
                    sourceComponent: modelData
                    x: on ? 0 : index < page.tab ? -18 : 18
                    opacity: on ? 1 : 0
                    visible: opacity > 0
                    enabled: on
                    Behavior on x { NumberAnimation { duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: Night.out } }
                    Behavior on opacity { NumberAnimation { duration: 300 } }
                    width: 428; height: 190
                }
            }
        }
    }
    Component { id: words; NightLyrics { active: page.active && page.tab === 0; hold: page.holding; clock: page.now; onSeek: (s) => page.jump(s) } }
    Component { id: eq; NightSea { active: page.active && page.tab === 1; bands: page.bands; play: page.play } }
    Component { id: sound; NightSound { active: page.active && page.tab === 2; bands: page.bands; play: page.play } }
}
