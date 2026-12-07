import QtQuick
import "../../../"
import ".."

// State for the Smart Music style: palette (Mirror / Theme tone, Dark / Light / Liquid Glass from the theme),
// the player, cover, seek position, volume, Cava energy, vinyl inertia, orb drift and the equalizer.
// The player, its switching, Lyrics (subscribed while MusicPopup's section is Lyrics) and the lyrics picker come
// from MusicPopup (`host`), so Smart follows the same player as the other styles. Everything stops while closed.
Item {
    id: st
    visible: false

    required property Item host
    property bool active: false
    property bool presetMenuOpen: false
    readonly property alias eq: eqState

    // Equalizer page open = MusicPopup's section 0 (Lyrics is 1)
    readonly property bool eqOpen: host ? host.sectionIndex === 0 : false
    onEqOpenChanged: { presetMenuOpen = false; if (eqOpen) eqState.needsSpring = true; }
    function toggleEq() {
        presetMenuOpen = false;
        if (host) host.sectionIndex = eqOpen ? 1 : 0;
        Sounds.playSfx("reusables/iconbutton/click.wav");
    }

    // ---------- Palette and background (Edit module → Music: Smart → Tone, Background) ----------
    readonly property bool showBgOrbs: !(PanelLayout.music && PanelLayout.music.m5Background === "plain")
    readonly property bool isLight: ThemeBackend.isLightTheme
    readonly property bool isGlass: ThemeBackend.liquidGlass
    readonly property bool toneTheme: Boolean(PanelLayout.music && PanelLayout.music.m5Tone === "theme")

    function readableTint(c) {
        if (!c) return "#81d3dd";
        const lum = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
        if (!isLight && lum < 0.34) return Qt.lighter(c, 1.55);
        if (isLight && lum > 0.62) return Qt.darker(c, 1.48);
        return c;
    }

    readonly property color cBase: ThemeBackend.base
    readonly property color cAccentRaw: readableTint(ThemeBackend.mauve)
    readonly property color cAccentAlt: isLight ? Qt.darker(cAccentRaw, 1.24) : Qt.lighter(cAccentRaw, 1.26)
    readonly property color cMirrorInk: isLight ? "#151a24" : "#ffffff"
    readonly property color cPageBg: isGlass ? Qt.rgba(cBase.r, cBase.g, cBase.b, isLight ? 0.58 : 0.46) : cBase
    readonly property color cOutline: Qt.rgba(ThemeBackend.surface2.r, ThemeBackend.surface2.g, ThemeBackend.surface2.b, isLight ? 0.58 : 0.40)

    readonly property color ink: toneTheme
        ? (isLight ? Qt.tint(ThemeBackend.text, Qt.rgba(cAccentRaw.r, cAccentRaw.g, cAccentRaw.b, 0.14))
                   : Qt.tint("#ffffff", Qt.rgba(cAccentRaw.r, cAccentRaw.g, cAccentRaw.b, 0.18)))
        : cMirrorInk
    readonly property color inkSoft: Qt.rgba(ink.r, ink.g, ink.b, isLight ? 0.76 : 0.74)
    readonly property color inkMuted: Qt.rgba(ink.r, ink.g, ink.b, isLight ? 0.50 : 0.46)
    readonly property color hairline: toneTheme
        ? Qt.rgba(cAccentRaw.r, cAccentRaw.g, cAccentRaw.b, isLight ? 0.28 : 0.26)
        : Qt.rgba(ink.r, ink.g, ink.b, isLight ? 0.18 : 0.16)
    readonly property color accent: toneTheme ? cAccentRaw : cMirrorInk
    readonly property color onAccent: (0.2126 * accent.r + 0.7152 * accent.g + 0.0722 * accent.b) > 0.52 ? "#0a0e14" : "#ffffff"
    readonly property color surfaceTint: isLight ? Qt.rgba(0.08, 0.12, 0.20, 0.06) : Qt.rgba(1.0, 1.0, 1.0, 0.06)
    readonly property color surfaceHover: isLight ? Qt.rgba(0.08, 0.12, 0.20, 0.12) : Qt.rgba(1.0, 1.0, 1.0, 0.12)
    readonly property color popoverBg: isLight ? Qt.rgba(0.95, 0.97, 0.99, 0.95) : Qt.rgba(0.08, 0.10, 0.14, 0.94)

    readonly property color orbColor1: toneTheme
        ? cAccentRaw
        : Qt.tint(cAccentRaw, isLight ? Qt.rgba(0.35, 0.45, 0.65, 0.35) : Qt.rgba(0.65, 0.78, 1.0, 0.35))
    readonly property color orbColor2: toneTheme ? cAccentAlt : Qt.tint(ThemeBackend.blue || cAccentAlt, Qt.rgba(0.55, 0.68, 0.92, 0.35))
    readonly property color orbColor3: Qt.tint(orbColor1, Qt.rgba(orbColor2.r, orbColor2.g, orbColor2.b, 0.45))

    // ---------- Player (MusicPopup's) ----------
    readonly property var realPlayers: host ? host.playerList : []
    readonly property var realPlayer: host ? host.targetPlayer : null
    readonly property bool hasTrack: realPlayer !== null

    function fileUrl(path) { return path ? (path.startsWith("file://") || path.startsWith("http") ? path : "file://" + path) : ""; }
    function plainTitle(t) { return String(t || "").replace(/^\(\d+\)\s*/, "").replace(/\s+-\s+YouTube$/, "").trim(); }

    readonly property bool playing: Boolean(realPlayer && realPlayer.isPlaying)
    readonly property string trackTitle: realPlayer && realPlayer.trackTitle ? plainTitle(realPlayer.trackTitle) : I18n.t("music.nothing_playing")
    readonly property string trackSub: {
        if (!realPlayer) return "";
        const a = String(realPlayer.trackArtist || "").trim();
        const b = String(realPlayer.trackAlbum || "").trim();
        if (a && b && a !== b) return a + ", " + b;
        return a || b;
    }
    readonly property string sourceLabel: realPlayer ? (realPlayer.identity || realPlayer.desktopEntry || "Media") : I18n.t("music.offline")
    readonly property bool canCycleSource: realPlayers.length >= 2

    // cover held briefly on the same song, so a browser's seek does not flash it
    readonly property string liveCover: hasTrack && host ? fileUrl(host.activeArtUrl) : ""
    readonly property string songKey: trackTitle + "\n" + trackSub
    property string cover: ""
    property string coverSong: ""
    function takeCover() { coverHold.stop(); cover = liveCover; coverSong = songKey; }
    function weighCover() {
        if (liveCover === cover) { coverHold.stop(); return; }
        if (cover === "" || songKey !== coverSong) takeCover();
        else coverHold.restart();
    }
    onLiveCoverChanged: weighCover()
    onSongKeyChanged: weighCover()
    Timer { id: coverHold; interval: 1200; onTriggered: st.takeCover() }

    // the position, read from the player; after a seek, readings are held until the player reaches the new spot
    property real trackPos: 0
    property real seekTarget: -1
    property real seekHoldUntil: 0
    readonly property real duration: realPlayer ? Math.max(0, Number(realPlayer.length || 0)) : 0
    readonly property real progressFrac: duration > 0 ? Math.max(0, Math.min(1, trackPos / duration)) : 0
    readonly property bool canSeek: Boolean(realPlayer && realPlayer.canSeek && duration > 0)
    readonly property bool canPrev: Boolean(realPlayer && realPlayer.canGoPrevious)
    readonly property bool canNext: Boolean(realPlayer && realPlayer.canGoNext)

    function readPosition() {
        if (!realPlayer) { trackPos = 0; return; }
        const p = Math.max(0, Number(realPlayer.position || 0));
        if (seekTarget >= 0 && Date.now() < seekHoldUntil && Math.abs(p - seekTarget) > 1.5) return;
        seekTarget = -1;
        trackPos = p;
    }
    function formatTime(sec) {
        sec = Math.max(0, Math.floor(sec || 0));
        const m = Math.floor(sec / 60);
        const s = sec % 60;
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s;
    }

    // ---------- Playback & source ----------
    function togglePlay() {
        if (!realPlayer) return;
        Sounds.playSfx(playing ? "reusables/toggle/sfx.wav" : "reusables/switch/sfx.wav");
        MprisController.togglePlaying(realPlayer);
    }
    function nextTrack() {
        if (!realPlayer || !realPlayer.canGoNext) return;
        Sounds.playSfx("reusables/iconbutton/click.wav");
        realPlayer.next();
    }
    function prevTrack() {
        if (!realPlayer || !realPlayer.canGoPrevious) return;
        Sounds.playSfx("reusables/iconbutton/click.wav");
        realPlayer.previous();
    }
    function seekTo(sec) {
        if (!canSeek) return;
        const clamped = Math.max(0, Math.min(duration, sec));
        host.seekTo(clamped);
        seekTarget = clamped;
        seekHoldUntil = Date.now() + 1500;
        trackPos = clamped;
    }
    function cycleSource() {
        if (!host || realPlayers.length < 2) return;
        host.selectPlayerByIndex((host.currentPlayerIndex + 1) % realPlayers.length);
        Sounds.playSfx("reusables/iconbutton/click.wav");
    }
    function pickLyricsFile() { if (host) host.openLyricsPicker(); }

    Connections {
        target: st.realPlayer
        ignoreUnknownSignals: true
        function onPositionChanged() { if (st.active) st.readPosition(); }
    }
    // MPRIS does not push the position while playing, so it is read 4 times a second while open
    Timer {
        interval: 250
        repeat: true
        running: st.active && st.hasTrack
        onTriggered: {
            if (st.playing && typeof st.realPlayer.positionChanged === "function") st.realPlayer.positionChanged();
            else st.readPosition();
        }
    }
    onRealPlayerChanged: { seekTarget = -1; readPosition(); syncCava(); }

    // ---------- Output & volume ----------
    readonly property real volumePct: Audio.defaultSink && Audio.defaultSink.audio ? Math.round(Audio.defaultSink.audio.volume * 100) : 0
    readonly property bool outputMuted: Boolean(Audio.defaultSink && Audio.defaultSink.audio && Audio.defaultSink.audio.muted)
    readonly property string deviceName: Audio.defaultSink ? Audio.getNodeName(Audio.defaultSink) : I18n.t("music.speaker")
    readonly property string deviceIcon: {
        if (outputMuted) return "󰖁";
        const n = deviceName.toLowerCase();
        if (n.indexOf("headphone") >= 0 || n.indexOf("headset") >= 0 || n.indexOf("buds") >= 0 || n.indexOf("airpods") >= 0) return "󰋋";
        if (n.indexOf("hdmi") >= 0 || n.indexOf("display") >= 0) return "󰡁";
        return "󰓃";
    }
    function cycleOutput() {
        const list = Audio.outputs || [];
        if (list.length < 2) return;
        let idx = -1;
        for (let i = 0; i < list.length; i++) if (Audio.defaultSink && list[i].id === Audio.defaultSink.id) { idx = i; break; }
        Audio.setDefaultOutput(list[(idx + 1) % list.length]);
        Sounds.playSfx("reusables/iconbutton/click.wav");
    }
    function stepVolume(delta) {
        if (!Audio.defaultSink) return;
        const next = Math.max(0, Math.min(100, Math.round(volumePct + delta)));
        if (next > 0 && outputMuted) Audio.toggleMute(Audio.defaultSink);
        Audio.setVolume(Audio.defaultSink, next);
        Sounds.playSfx("reusables/draggable/tick.wav", 0.55);
    }

    readonly property string emptyLyricsMsg: !hasTrack ? I18n.t("music.nothing_playing")
        : (Lyrics.loading ? I18n.t("music.searching_lyrics") : I18n.t("music.no_lyrics"))

    // ---------- Cava (while open with a player) ----------
    property bool cavaSub: false
    function syncCava() {
        const want = active && hasTrack;
        if (want && !cavaSub) { cavaSub = true; Cava.registerConsumer(); }
        else if (!want && cavaSub) { cavaSub = false; Cava.unregisterConsumer(); }
    }
    onHasTrackChanged: syncCava()
    onActiveChanged: {
        syncCava();
        if (active) { readPosition(); eqState.syncFromFile(true); }
        else presetMenuOpen = false;
    }
    Component.onCompleted: { takeCover(); readPosition(); syncCava(); eqState.syncFromFile(true); }
    Component.onDestruction: if (cavaSub) { cavaSub = false; Cava.unregisterConsumer(); }

    MusicEqState { id: eqState; st: st }

    // ---------- One frame clock while open: orbs, vinyl inertia, Cava energy, EQ springs ----------
    property real orbitTime: 0.7
    property real shaderTime: 1.4
    property real discAngle: 0.0
    property real discSpeed: 0.0
    property real bassEnergy: 0.0
    property real midEnergy: 0.0
    property var bars5: [0.12, 0.20, 0.16, 0.24, 0.14]

    FrameAnimation {
        running: st.active
        onTriggered: {
            const dt = Math.min(0.033, Math.max(0.004, frameTime));
            if (st.showBgOrbs) st.orbitTime += dt * (st.playing ? 0.20 : 0.12);
            st.shaderTime += dt * (st.playing ? 1.0 : 0.32);

            // analog turntable inertia: spins up and coasts to rest
            const speedGoal = st.playing ? 25.7 : 0.0;
            st.discSpeed += (speedGoal - st.discSpeed) * Math.min(1.0, dt * (st.playing ? 4.2 : 3.2));
            if (st.discSpeed > 0.05) st.discAngle = (st.discAngle + st.discSpeed * dt) % 360.0;
            else if (!st.playing) st.discSpeed = 0.0;

            let bTarget = 0.0, mTarget = 0.0;
            const nextBars = st.bars5.slice();
            const raw = st.cavaSub ? Cava.barLevels : null;
            const len = (raw && raw.length !== undefined) ? raw.length : 0;
            if (len > 0 && st.playing) {
                const b0 = Number(raw[0] || 0);
                const b1 = Number(raw[Math.min(len - 1, 1)] || 0);
                const b2 = Number(raw[Math.min(len - 1, 2)] || 0);
                bTarget = Math.min(1.0, b0 * 0.50 + b1 * 0.35 + b2 * 0.15);
                mTarget = Math.min(1.0, (Number(raw[Math.floor(len * 0.28)] || 0) + Number(raw[Math.floor(len * 0.45)] || 0)) * 0.5);
                for (let k = 0; k < 5; k++) {
                    const idx = Math.min(len - 1, Math.floor((k / 5.0) * len * 0.75) + 1);
                    const v = Math.max(0.08, Math.min(1.0, Number(raw[idx] || 0)));
                    nextBars[k] += (v - nextBars[k]) * Math.min(1.0, dt * (v > nextBars[k] ? 18.0 : 9.0));
                }
            } else {
                for (let k = 0; k < 5; k++) nextBars[k] += (0.08 - nextBars[k]) * Math.min(1.0, dt * 8.0);
            }
            st.bassEnergy += (bTarget - st.bassEnergy) * Math.min(1.0, dt * (bTarget > st.bassEnergy ? 14.0 : 6.5));
            st.midEnergy += (mTarget - st.midEnergy) * Math.min(1.0, dt * 9.0);
            st.bars5 = nextBars;

            if (st.eqOpen || eqState.settling) eqState.step(dt);
        }
    }
}
