import QtQuick
import QtMultimedia
import "../../../"

// Duck space video backdrop:
// - Plays the muxed intro video (~24 s) straight into the seamless 6 s space loop from
//   `~/.local/state/anserin/lock/duckspace/{intro,loop}.mp4` (downloaded on demand).
// - Keeps `introOut` over `loopOut` until the loop has decoded a frame (zero black flash).
// - Drifts gently against the pointer during the idle loop, then freezes during the Scene 8 dive.
// - Falls back cleanly to `src/assets/lock/duckspace/preview.jpg` and emits `titleReady()` right away
//   if the media pack is missing or fails to open, so the user can never be locked out.
Item {
    id: root
    property string mediaDir: Caching.stateDir + "/lock/duckspace"
    property bool live: false
    property bool audioEnabled: false
    property real audioVolume: 1.0
    property real px: 0
    property real py: 0
    property real pz: 0
    property real dive: 0

    property bool looping: false
    property bool usingFallback: false
    property bool titleSignaled: false
    readonly property int titleAtMs: 22400

    signal titleReady()
    signal loopStarted()

    function triggerFallback() {
        if (root.usingFallback) return;
        root.usingFallback = true;
        intro.stop();
        loop.stop();
        if (!root.titleSignaled) {
            root.titleSignaled = true;
            root.titleReady();
        }
        if (!root.looping) {
            root.looping = true;
            root.loopStarted();
        }
    }

    // Skip button: freeze the intro on its current frame (muted) and start the loop from 0 now; introOut
    // stays on top until the loop decodes a frame, then the intro stops (same hand-over as its natural end).
    property bool skipped: false
    function skipIntro() {
        if (root.usingFallback || root.looping) return;
        root.skipped = true;
        intro.pause();
        if (!root.titleSignaled) {
            root.titleSignaled = true;
            root.titleReady();
        }
        root.looping = true;
        root.loopStarted();
        loop.setPosition(0);
        loop.play();
    }

    function stopAll() {
        intro.stop();
        loop.stop();
    }

    Component.onCompleted: {
        if (root.live) intro.play();
    }
    Component.onDestruction: stopAll()

    onLiveChanged: {
        if (!live) stopAll();
        else if (!usingFallback && intro.playbackState === MediaPlayer.StoppedState && !looping) intro.play();
    }

    Item {
        id: scene
        anchors.fill: parent
        clip: true

        Rectangle { anchors.fill: parent; color: "black" }

        Item {
            id: shifted
            anchors.fill: parent
            readonly property real k: root.width / 1920
            transform: [
                Scale {
                    origin.x: shifted.width / 2
                    origin.y: shifted.height / 2
                    xScale: 1 + 0.03 * root.pz
                    yScale: 1 + 0.03 * root.pz
                },
                Translate {
                    x: -root.px * 21 * shifted.k
                    y: -root.py * 15 * shifted.k
                }
            ]

            // Static preview fallback when the optional media pack is absent or fails
            Image {
                anchors.fill: parent
                visible: root.usingFallback
                source: "file://" + Caching.anserinDir + "/assets/lock/duckspace/preview.jpg"
                fillMode: Image.PreserveAspectCrop
                asynchronous: false
            }

            VideoOutput {
                id: loopOut
                anchors.fill: parent
                visible: !root.usingFallback
                fillMode: VideoOutput.PreserveAspectCrop
            }

            VideoOutput {
                id: introOut
                anchors.fill: parent
                fillMode: VideoOutput.PreserveAspectCrop
                visible: !root.usingFallback && !(root.looping && loop.playbackState === MediaPlayer.PlayingState && loop.position > 40)
                onVisibleChanged: {
                    if (!visible && root.looping) intro.stop();
                }
            }
        }
    }

    MediaPlayer {
        id: intro
        source: "file://" + root.mediaDir + "/intro.mp4"
        videoOutput: introOut
        audioOutput: AudioOutput {
            muted: !root.audioEnabled || root.skipped
            volume: root.audioVolume
        }
        onPositionChanged: (pos) => {
            if (!root.titleSignaled && pos >= root.titleAtMs) {
                root.titleSignaled = true;
                root.titleReady();
            }
        }
        onMediaStatusChanged: {
            if (mediaStatus === MediaPlayer.EndOfMedia) {
                if (!root.titleSignaled) {
                    root.titleSignaled = true;
                    root.titleReady();
                }
                root.looping = true;
                root.loopStarted();
                loop.setPosition(0);
                loop.play();
            } else if (mediaStatus === MediaPlayer.InvalidMedia) {
                root.triggerFallback();
            }
        }
        onErrorOccurred: root.triggerFallback()
    }

    MediaPlayer {
        id: loop
        source: "file://" + root.mediaDir + "/loop.mp4"
        videoOutput: loopOut
        loops: MediaPlayer.Infinite
        onErrorOccurred: {
            if (root.looping) root.usingFallback = true;
        }
    }

    // Scene 8 unlock dive toward the center of the Earth (duck_dive.frag.qsb)
    ShaderEffectSource {
        id: snap
        anchors.fill: parent
        sourceItem: scene
        hideSource: root.dive > 0
        live: root.dive > 0
        visible: false
    }

    ShaderEffect {
        anchors.fill: parent
        visible: root.dive > 0
        property variant source: snap
        property point center: Qt.point(0.5, 0.5)
        property real zoom: 1 + 7 * Math.pow(root.dive, 2.2)
        property real blur: root.dive
        property real glow: root.dive
        fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/transitions/duck_dive.frag.qsb"
    }
}
