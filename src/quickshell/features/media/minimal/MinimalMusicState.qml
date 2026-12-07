import QtQuick
import "../../../"
import ".."

// State for the Minimal Music style: the player, seek position, theme colours, Cava spectrum and the one
// frame clock the stage draws from. The player, its switching, Lyrics and the lyrics picker come from
// MusicPopup (`host`), so Minimal follows the same player as the other styles. Everything stops while closed.
Item {
    id: st
    visible: false

    required property Item host
    property bool active: false
    property int currentTab: 0          // 0 Lyrics, 1 Equalizer, 2 Audio
    readonly property alias eq: eqState

    // ---------- Edit module → Music: Minimal (panel.music) ----------
    readonly property var music: PanelLayout.music
    readonly property bool showBgOrbs: music.minimalBackground !== "plain"
    readonly property bool showBars: music.minimalBars !== false
    readonly property bool showWave: music.minimalWave !== false

    // ---------- Theme ----------
    readonly property bool isLight: ThemeBackend.isLightTheme
    readonly property bool isGlass: ThemeBackend.liquidGlass

    function readableTint(c) {
        if (!c) return "#81d3dd";
        const lum = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
        if (!isLight && lum < 0.34) return Qt.lighter(c, 1.55);
        if (isLight && lum > 0.62) return Qt.darker(c, 1.48);
        return c;
    }

    readonly property color cBase: ThemeBackend.base
    readonly property color cMantle: ThemeBackend.mantle
    readonly property color cSurface0: ThemeBackend.surface0
    readonly property color cSurface1: ThemeBackend.surface1
    readonly property color cSurface2: ThemeBackend.surface2
    readonly property color cText: ThemeBackend.text
    readonly property color cSubtext: ThemeBackend.subtext0
    readonly property color cMuted: ThemeBackend.subtext1

    readonly property color cAccent: readableTint(ThemeBackend.mauve)
    readonly property color cAccentAlt: isLight ? Qt.darker(cAccent, 1.28) : Qt.lighter(cAccent, 1.24)
    readonly property color cAccentSoft: Qt.rgba(cAccent.r, cAccent.g, cAccent.b, isLight ? 0.16 : 0.20)
    readonly property color cOnAccent: (0.2126 * cAccent.r + 0.7152 * cAccent.g + 0.0722 * cAccent.b) > 0.52 ? "#0a1014" : "#ffffff"

    readonly property color cPageBg: isGlass ? Qt.rgba(cBase.r, cBase.g, cBase.b, isLight ? 0.62 : 0.48) : cBase
    readonly property color cCardBg: isGlass
        ? Qt.rgba(cSurface0.r, cSurface0.g, cSurface0.b, isLight ? 0.58 : 0.44)
        : (showBgOrbs ? Qt.rgba(cSurface0.r, cSurface0.g, cSurface0.b, isLight ? 0.78 : 0.76) : cSurface0)
    readonly property color cBorder: Qt.rgba(cSurface2.r, cSurface2.g, cSurface2.b, isLight ? 0.65 : 0.45)

    // ---------- Player (MusicPopup's) ----------
    readonly property var realPlayers: host ? host.playerList : []
    readonly property var realPlayer: host ? host.targetPlayer : null
    readonly property bool hasTrack: realPlayer !== null

    function fileUrl(path) { return path ? (path.startsWith("file://") || path.startsWith("http") ? path : "file://" + path) : ""; }
    function plainTitle(t) { return String(t || "").replace(/^\(\d+\)\s*/, "").replace(/\s+-\s+YouTube$/, "").trim(); }

    readonly property bool playing: Boolean(realPlayer && realPlayer.isPlaying)
    readonly property string title: realPlayer && realPlayer.trackTitle ? plainTitle(realPlayer.trackTitle) : I18n.t("music.nothing_playing")
    readonly property string artist: realPlayer ? String(realPlayer.trackArtist || "").trim() : ""
    readonly property string sourceName: realPlayer ? (realPlayer.identity || realPlayer.desktopEntry || "Media") : "No player"
    readonly property string coverUrl: hasTrack && host ? fileUrl(host.activeArtUrl) : ""

    // seekPosition drives the seek line, position the time text; both come from the player. After a seek the
    // player can still report the old spot for a moment, so readings are held until it reaches the new one.
    property real position: 0
    property real seekPosition: 0
    property real seekTarget: -1
    property real seekHoldUntil: 0
    readonly property real duration: realPlayer ? Math.max(0, Number(realPlayer.length || 0)) : 0
    readonly property real progress: duration > 0 ? Math.max(0, Math.min(1, position / duration)) : 0
    readonly property bool canSeek: Boolean(realPlayer && realPlayer.canSeek && duration > 0)
    readonly property bool canPrev: Boolean(realPlayer && realPlayer.canGoPrevious)
    readonly property bool canNext: Boolean(realPlayer && realPlayer.canGoNext)

    function readPosition() {
        if (!realPlayer) { position = 0; seekPosition = 0; return; }
        const p = Math.max(0, Number(realPlayer.position || 0));
        if (seekTarget >= 0 && Date.now() < seekHoldUntil && Math.abs(p - seekTarget) > 1.5) return;
        seekTarget = -1;
        position = p;
        seekPosition = p;
    }

    function formatTime(sec) {
        sec = Math.max(0, Math.floor(sec || 0));
        const m = Math.floor(sec / 60);
        const s = sec % 60;
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s;
    }

    // ---------- Playback ----------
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
        position = clamped;
        seekPosition = clamped;
    }
    function selectRealPlayer(idx) {
        if (!host || idx < 0 || idx >= realPlayers.length) return;
        host.selectPlayerByIndex(idx);
        Sounds.playSfx("reusables/iconbutton/click.wav");
    }
    function cycleSource() {
        if (realPlayers.length < 2) return;
        let idx = 0;
        for (let i = 0; i < realPlayers.length; i++) if (realPlayers[i] === realPlayer) { idx = i; break; }
        selectRealPlayer((idx + 1) % realPlayers.length);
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

    // ---------- Tabs ↔ MusicPopup's section (0 Equalizer, 1 Lyrics, 2 Audio; it subscribes Lyrics on 1) ----------
    function tabFromHost() { return [1, 0, 2][host.sectionIndex] ?? 0; }
    onCurrentTabChanged: {
        if (currentTab === 1) eqState.needsSpring = true;
        const want = [1, 0, 2][currentTab];
        if (host && host.sectionIndex !== want) host.sectionIndex = want;
    }
    Connections {
        target: st.host
        function onSectionIndexChanged() {
            const t = st.tabFromHost();
            if (t !== st.currentTab) st.currentTab = t;
        }
    }

    // ---------- Volume ----------
    readonly property real volumePct: Audio.defaultSink && Audio.defaultSink.audio ? Math.round(Audio.defaultSink.audio.volume * 100) : 0
    readonly property bool muted: Boolean(Audio.defaultSink && Audio.defaultSink.audio && Audio.defaultSink.audio.muted)
    readonly property string deviceName: Audio.defaultSink ? Audio.getNodeName(Audio.defaultSink) : "Speaker"
    readonly property string deviceIcon: {
        const n = deviceName.toLowerCase();
        if (muted) return "󰖁";
        if (n.indexOf("headphone") >= 0 || n.indexOf("headset") >= 0 || n.indexOf("buds") >= 0 || n.indexOf("airpods") >= 0) return "󰋋";
        if (n.indexOf("hdmi") >= 0 || n.indexOf("display") >= 0) return "󰡁";
        return "󰓃";
    }
    function setMasterVolume(pct) {
        if (!Audio.defaultSink) return;
        const clamped = Math.max(0, Math.min(100, Math.round(pct)));
        if (clamped > 0 && muted) Audio.toggleMute(Audio.defaultSink);
        Audio.setVolume(Audio.defaultSink, clamped);
    }
    function stepVolume(delta) {
        setMasterVolume(volumePct + delta);
        Sounds.playSfx("reusables/draggable/tick.wav", 0.55);
    }
    function toggleMute() {
        if (!Audio.defaultSink) return;
        Audio.toggleMute(Audio.defaultSink);
        Sounds.playSfx("reusables/toggle/sfx.wav");
    }

    // ---------- Cava (only while something draws from it) ----------
    readonly property bool visualsOn: showWave || showBars || showBgOrbs
    property bool cavaSub: false
    function syncCava() {
        const want = active && hasTrack && visualsOn;
        if (want && !cavaSub) { cavaSub = true; Cava.registerConsumer(); }
        else if (!want && cavaSub) { cavaSub = false; Cava.unregisterConsumer(); }
    }
    onVisualsOnChanged: syncCava()
    onHasTrackChanged: syncCava()
    onActiveChanged: {
        syncCava();
        if (active) {
            currentTab = tabFromHost();
            readPosition();
            eqState.syncFromFile(true);
        }
    }
    Component.onCompleted: {
        currentTab = tabFromHost();
        readPosition();
        syncCava();
        eqState.syncFromFile(true);
    }
    Component.onDestruction: if (cavaSub) { cavaSub = false; Cava.unregisterConsumer(); }

    MusicEqState { id: eqState; st: st }

    // ---------- One frame clock: shader time, play envelope, 8 + 20 band spectrum, EQ springs ----------
    property real shaderTime: 0.4
    property real orbitTime: 0.6
    property real smoothPlaying: playing ? 1.0 : 0.0
    property real bassEnergy: 0.0
    property real midEnergy: 0.0
    property real trebleEnergy: 0.0
    property var bands8: [0, 0, 0, 0, 0, 0, 0, 0]
    property var bars20: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]

    readonly property bool engineNeeded: active && (((visualsOn || currentTab === 1) && (playing || smoothPlaying > 0.004 || bassEnergy > 0.004))
                                                    || (currentTab === 1 && eqState.settling))

    FrameAnimation {
        running: st.engineNeeded
        onTriggered: {
            const dt = Math.min(0.033, Math.max(0.004, frameTime));
            st.shaderTime += dt * (st.playing ? 1.0 : 0.25);
            if (st.playing && st.showBgOrbs) st.orbitTime += dt * 0.22;

            const playGoal = st.playing ? 1.0 : 0.0;
            st.smoothPlaying += (playGoal - st.smoothPlaying) * Math.min(1.0, dt * 6.5);
            if (Math.abs(playGoal - st.smoothPlaying) < 0.002) st.smoothPlaying = playGoal;

            const next8 = st.bands8.slice();
            const next20 = st.bars20.slice();
            const raw = st.cavaSub ? Cava.barLevels : null;
            const len = (raw && raw.length !== undefined) ? raw.length : 0;
            for (let i = 0; i < 8; i++) {
                const idx = len > 0 ? Math.min(len - 1, Math.floor((i / 8.0) * len)) : 0;
                const v = len > 0 && st.playing ? Number(raw[idx] || 0) : 0;
                next8[i] += (v - next8[i]) * Math.min(1.0, dt * (v > next8[i] ? 18.0 : 9.0));
                if (next8[i] < 0.001) next8[i] = 0;
            }
            for (let j = 0; j < 20; j++) {
                const idx = len > 0 ? Math.min(len - 1, Math.floor((j / 20.0) * len)) : 0;
                const v = len > 0 && st.playing ? Number(raw[idx] || 0) : 0;
                next20[j] += (v - next20[j]) * Math.min(1.0, dt * (v > next20[j] ? 20.0 : 10.0));
                if (next20[j] < 0.001) next20[j] = 0;
            }
            st.bands8 = next8;
            st.bars20 = next20;
            st.bassEnergy = next8[0] * 0.6 + next8[1] * 0.4;
            st.midEnergy = (next8[2] + next8[3] + next8[4]) / 3.0;
            st.trebleEnergy = (next8[5] + next8[6] + next8[7]) / 3.0;

            eqState.step(dt);
        }
    }
}
