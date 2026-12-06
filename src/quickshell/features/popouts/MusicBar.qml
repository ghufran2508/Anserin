import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import "../../"

// Floating Music Bar overlay (enabled from Control → Panel → Music → "Music bar").
// - Sits 2 px from the screen frame (top or bottom), so it never merges with the frame or covers windows more
//   than it must.
// - Shows only for music: a playing track with an artist, plus an album or found lyrics (videos such as TikTok
//   have neither). Pausing or closing the player slides it straight into the frame.
// - Pointing at its spot on the frame edge always brings it out, until the pointer leaves.
// - Auto hide (Control → Panel → Music, off by default) keeps it hidden even while music plays, until pointed at.
// - Clicking the capsule opens the mini control (MusicBarMini, Minimal Music laid out horizontally); moving the
//   pointer off it shrinks it straight back to the capsule.
// The window is a fixed transparent layer surface; a Region mask makes only the capsule (or the open mini control)
// take pointer input, so clicks elsewhere pass through.
PanelWindow {
    id: win

    signal openMusicRequested()   // kept for Shell.qml; the capsule now opens the mini control instead

    readonly property string barPos: Config.getSetting("panel.musicBar.position", "top") === "bottom" ? "bottom" : "top"
    readonly property bool atTop: barPos === "top"
    readonly property var player: MprisController.activePlayer
    readonly property bool hasSong: player !== null && String(player.trackTitle || "").trim() !== ""
    readonly property bool isPlaying: player ? (player.playbackState === MprisPlaybackState.Playing || player.isPlaying) : false
    readonly property bool hasArtist: player !== null && String(player.trackArtist || "").trim() !== ""
    readonly property bool hasAlbum: player !== null && String(player.trackAlbum || "").trim() !== ""
    readonly property real maxCapsuleWidth: Math.min(Scaler.s(500), (win.screen ? win.screen.width * 0.46 : Scaler.s(500)))
    readonly property real miniWidth: Math.min(Scaler.s(540), (win.screen ? win.screen.width * 0.5 : Scaler.s(540)))
    readonly property real edgeGap: ScreenEdges.modern ? 2 : 6
    readonly property real edge: ScreenEdges.thickness
    readonly property bool autoHide: Config.getSetting("panel.musicBar.autoHide", false) === true

    // music, not a video: held 1.2 s when it drops, so a song change (lyrics still loading) does not flicker it
    readonly property bool musicNow: hasSong && hasArtist && (hasAlbum || Lyrics.hasLyrics)
    property bool musicLatched: musicNow
    onMusicNowChanged: {
        if (musicNow) { musicHold.stop(); musicLatched = true; }
        else musicHold.restart();
    }
    Timer { id: musicHold; interval: 1200; onTriggered: win.musicLatched = win.musicNow }

    // pointing at the bar or its spot on the frame edge, held 350 ms so crossing between them is calm
    readonly property bool hoverIn: barHover.hovered
    property bool peekLatched: false
    onHoverInChanged: {
        if (hoverIn) { peekHide.stop(); peekLatched = true; }
        else peekHide.restart();
    }
    Timer { id: peekHide; interval: 350; onTriggered: win.peekLatched = win.hoverIn }

    property bool expanded: false
    readonly property bool shown: expanded || peekLatched || (!autoHide && musicLatched && isPlaying)

    property real showT: shown ? 1.0 : 0.0
    Behavior on showT { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

    // while a player has a track the window stays mapped (only the edge strip takes input while hidden), so
    // pointing at the edge can reveal it
    visible: hasSong || shown || showT > 0.01
    color: "transparent"

    WlrLayershell.namespace: "anserin-music-bar"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    // input only on the open mini control, or the capsule's pill (+ its edge strip), or just the
    // strip. pillHit stands still where the pill rests: a Region does not follow the slide's Translate, so the
    // capsule's own item would leave the input area stuck where the slide started
    mask: Region {
        item: win.expanded ? miniHost : (win.shown ? pillHit : hotStrip)
        regions: win.shown && !win.expanded ? [stripRegion] : []
    }
    property Region stripRegion: Region { item: hotStrip; intersection: Intersection.Combine }

    anchors {
        top: atTop
        bottom: !atTop
    }
    // the window covers the frame edge too (for the strip); the bar itself is drawn inside, below the frame
    margins {
        top: 0
        bottom: 0
    }

    implicitWidth: Math.max(maxCapsuleWidth, miniWidth) + Scaler.s(24)
    // at the bottom the mini control grows upward from the pill, which sits above the capsule's wave
    implicitHeight: edge + Math.max(capsule.height, mini.panelHeight + (atTop ? 0 : capsule.height - capsule.pillHeight)) + edgeGap * 2

    // Lyrics also decide whether a track counts as music, so they stay subscribed while an artist's track plays
    property bool lyricsSub: false
    property bool cavaSub: false
    function syncSubs() {
        const wantLyrics = (win.hasSong && win.hasArtist && win.isPlaying) || win.expanded;
        if (wantLyrics !== lyricsSub) {
            lyricsSub = wantLyrics;
            if (wantLyrics) Lyrics.subscribe();
            else Lyrics.unsubscribe();
        }
        const wantCava = win.visible && win.shown && win.isPlaying;
        if (wantCava !== cavaSub) {
            cavaSub = wantCava;
            if (wantCava) Cava.registerConsumer();
            else Cava.unregisterConsumer();
        }
    }
    onVisibleChanged: syncSubs()
    onHasSongChanged: syncSubs()
    onHasArtistChanged: syncSubs()
    onIsPlayingChanged: syncSubs()
    onShownChanged: { if (!shown) expanded = false; syncSubs(); }
    onExpandedChanged: syncSubs()
    Component.onCompleted: syncSubs()
    Component.onDestruction: {
        if (lyricsSub) { lyricsSub = false; Lyrics.unsubscribe(); }
        if (cavaSub) { cavaSub = false; Cava.unregisterConsumer(); }
    }

    Item {
        anchors.fill: parent

        HoverHandler { id: barHover }

        Item {
            id: pillHit
            anchors.horizontalCenter: parent.horizontalCenter
            width: capsule.width
            height: capsule.pillHeight
            y: win.atTop ? win.edge + win.edgeGap : parent.height - win.edge - win.edgeGap - capsule.height
        }

        // the frame edge spot that reveals the hidden bar
        Item {
            id: hotStrip
            anchors.horizontalCenter: parent.horizontalCenter
            width: capsule.width
            height: win.edge + Scaler.s(6)
            y: win.atTop ? 0 : parent.height - height
        }

        // everything is drawn inside the frame; hiding slides it under the frame edge, where this clips it
        Item {
            id: clipBox
            y: win.atTop ? win.edge : 0
            width: parent.width
            height: parent.height - win.edge
            clip: true

            Item {
                id: content
                anchors.fill: parent
                // hiding slides it into the frame edge (clipBox clips it there)
                transform: Translate {
                    y: (1 - win.showT) * (win.atTop ? -1 : 1) * (win.edgeGap + capsule.height)
                }

                MusicBarCapsule {
                    id: capsule
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: win.atTop ? win.edgeGap : parent.height - height - win.edgeGap
                    liveActive: win.visible && win.shown && !win.expanded
                    maxWidth: win.maxCapsuleWidth
                    waveHeight: Scaler.s(22)
                    opacity: 1 - Math.min(1, miniHost.openT * 4)
                    onOpenMusicRequested: win.expanded = true
                }

                // the mini control grows out of the capsule's pill (downward at the top, upward at the bottom);
                // openT 0 → 1 drives the size, and at 0 it is gone so the capsule shows again
                Item {
                    id: miniHost
                    property real openT: win.expanded ? 1 : 0
                    Behavior on openT { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
                    readonly property real pillTop: capsule.y
                    readonly property real pillBottom: capsule.y + capsule.pillHeight
                    visible: openT > 0.001
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: capsule.width + (win.miniWidth - capsule.width) * openT
                    height: capsule.pillHeight + (mini.panelHeight - capsule.pillHeight) * openT
                    y: win.atTop ? pillTop : pillBottom - height
                    clip: true

                    MusicBarMini {
                        id: mini
                        anchors.fill: parent
                        player: win.player
                        panelWidth: win.miniWidth
                        open: win.expanded && miniHost.openT > 0.99
                        onPointerLeft: win.expanded = false
                    }
                }
            }
        }
    }
}
