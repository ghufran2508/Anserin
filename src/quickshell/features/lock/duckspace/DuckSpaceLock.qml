import QtQuick
import Quickshell
import "../../../"
import "."

// Duck space lock screen (lockscreen.style = "duckspace"). Stages:
//   intro   - ~24 s video (scenes 1-6) with muxed SFX; one click anywhere skips into the loop (all screens).
//             Falls back immediately if media is absent.
//   ready   - scene 7: "Anserin shell" (shimmer + 4-point star) & space-glass password field appear over the 6 s loop.
//   leaving - scene 8: name fades, field folds, camera dives into the Earth for 1.5 s, cut to black.
//   reveal  - scene 9: session unlocks under the black; DuckSpaceReveal (Lock.qml) slides it up off the desktop.
FocusScope {
    id: root
    required property var surface
    required property var lockController
    required property var rootLock
    required property var pam
    required property var lockUI
    required property var suspendProcess
    required property var reloadProcess
    required property var poweroffProcess

    anchors.fill: parent
    focus: true

    property string stage: "intro"
    readonly property bool live: rootLock.locked && surface && surface.visible
    readonly property string mediaDir: Caching.stateDir + "/lock/duckspace"
    // Play audio on only one monitor when multiple screens are attached
    readonly property bool isPrimaryScreen: !Quickshell.screens || Quickshell.screens.length === 0
                                            || (surface && surface.screen === Quickshell.screens[0])
    readonly property bool soundEnabled: isPrimaryScreen && Config.getSetting("lockscreen.duckspaceSound", true)
    readonly property bool musicEnabled: isPrimaryScreen && Config.getSetting("lockscreen.duckspaceMusic", true)

    property real titleT: 0
    property real fieldT: 0
    property real diveT: 0
    property real blackT: 0
    property bool uiStarted: false
    property bool loopAudioStarted: false

    // Smooth parallax during ready stage; frozen when leaving/diving
    property real px: 0
    property real py: 0
    property real pz: 0
    Behavior on px { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
    Behavior on py { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
    Behavior on pz { NumberAnimation { duration: 1200; easing.type: Easing.InOutSine } }

    readonly property bool followPhase: stage === "intro" || stage === "ready"
    Binding {
        target: root; property: "px"; when: root.followPhase
        value: root.stage === "ready" && hov.hovered && root.width > 0 ? (hov.point.position.x / root.width - 0.5) * 2 : 0
    }
    Binding {
        target: root; property: "py"; when: root.followPhase
        value: root.stage === "ready" && hov.hovered && root.height > 0 ? (hov.point.position.y / root.height - 0.5) * 2 : 0
    }
    Binding {
        target: root; property: "pz"; when: root.followPhase
        value: root.stage === "ready" ? 1 : 0
    }

    // Audio fade levels & Sounds (native PipeWire SfxEngine) handles
    readonly property real musicLevel: 0.4
    property real bedVol: (stage === "intro" || stage === "ready") ? 1 : 0
    property real musicVol: (stage === "ready" && loopAudioStarted && musicEnabled) ? musicLevel : 0
    Behavior on bedVol { NumberAnimation { duration: 600 } }
    Behavior on musicVol { NumberAnimation { duration: 1800; easing.type: Easing.InOutSine } }

    property int bedHandle: -1
    property int musicHandle: -1
    property int titleHandle: -1
    property int diveHandle: -1

    onBedVolChanged: if (bedHandle !== -1) Sounds.setHandleVolume(bedHandle, bedVol)
    onMusicVolChanged: if (musicHandle !== -1) Sounds.setHandleVolume(musicHandle, musicVol)
    onSoundEnabledChanged: {
        if (soundEnabled) preloadAudio();
        else {
            if (bedHandle !== -1) { Sounds.stopSfx(bedHandle); bedHandle = -1; }
            if (titleHandle !== -1) { Sounds.stopSfx(titleHandle); titleHandle = -1; }
            if (diveHandle !== -1) { Sounds.stopSfx(diveHandle); diveHandle = -1; }
        }
    }
    onMusicEnabledChanged: {
        if (musicEnabled) preloadAudio();
        else if (musicHandle !== -1) { Sounds.stopSfx(musicHandle); musicHandle = -1; }
    }

    function preloadAudio() {
        if (backdrop.usingFallback) return;
        if (soundEnabled) {
            Sounds.preload(root.mediaDir + "/sfx_title.wav");
            Sounds.preload(root.mediaDir + "/sfx_loop.wav");
            Sounds.preload(root.mediaDir + "/sfx_dive.wav");
        }
        if (musicEnabled) Sounds.preload(root.mediaDir + "/music_space_lofi.wav");
    }

    function stopAllAudio() {
        if (bedHandle !== -1) { Sounds.stopSfx(bedHandle); bedHandle = -1; }
        if (musicHandle !== -1) { Sounds.stopSfx(musicHandle); musicHandle = -1; }
        if (titleHandle !== -1) { Sounds.stopSfx(titleHandle); titleHandle = -1; }
        if (diveHandle !== -1) { Sounds.stopSfx(diveHandle); diveHandle = -1; }
    }

    function enterReady() {
        if (uiStarted || stage === "leaving" || stage === "reveal") return;
        uiStarted = true;
        watchdog.stop();
        stage = "ready";
        if (soundEnabled && !backdrop.usingFallback) {
            if (titleHandle !== -1) Sounds.stopSfx(titleHandle);
            titleHandle = Sounds.playRaw(root.mediaDir + "/sfx_title.wav", 1.0, false);
        }
        uiAnim.restart();
        restoreFocus();
    }

    // One click anywhere during the intro (any screen) jumps straight to scene 7 over the loop
    function skipIntro() {
        if (stage !== "intro" || !live) return;
        backdrop.skipIntro();   // emits titleReady -> enterReady, loopStarted -> startLoopAudio
        enterReady();           // no-op unless the backdrop had nothing to skip
    }

    function startLoopAudio() {
        if (loopAudioStarted || stage === "leaving" || stage === "reveal" || backdrop.usingFallback) return;
        loopAudioStarted = true;
        if (soundEnabled) {
            if (bedHandle !== -1) Sounds.stopSfx(bedHandle);
            bedHandle = Sounds.playRaw(root.mediaDir + "/sfx_loop.wav", root.bedVol, true, 1.0);
        }
        if (musicEnabled) {
            if (musicHandle !== -1) Sounds.stopSfx(musicHandle);
            musicHandle = Sounds.playRaw(root.mediaDir + "/music_space_lofi.wav", root.musicVol, true, root.musicLevel);
        }
    }

    function restoreFocus() {
        if (!rootLock.locked || stage === "leaving" || stage === "reveal") return;
        if (stage === "ready") {
            if (!password.hasFocus) password.forceInputFocus();
        } else if (!root.activeFocus) {
            root.forceActiveFocus();
        }
    }

    function submit(text) {
        if (stage !== "ready") return;
        if (text.length > 0 && pam.responseRequired && !lockUI.authenticating) {
            lockUI.authenticating = true;
            lockUI.statusText = I18n.t("lock.status.authenticating");
            lockUI.failed = false;
            pam.respond(text);
        }
    }

    // Keys before scene 7 are swallowed (only a click skips the intro); Escape clears field afterwards
    Keys.onPressed: (event) => {
        if (stage === "ready") {
            if (event.key === Qt.Key_Escape && power.open) {
                power.open = false;
            } else if (event.key === Qt.Key_Escape) {
                password.clear();
                password.reveal = false;
            } else if (event.text.length > 0 && event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter
                       && event.key !== Qt.Key_Tab && event.key !== Qt.Key_Backspace && password.inputEnabled) {
                restoreFocus();
                password.insertText(event.text);
            }
        }
        event.accepted = true;
        restoreFocus();
    }

    Item {
        id: world
        anchors.fill: parent

        Rectangle { anchors.fill: parent; color: "black" }

        DuckSpaceBackdrop {
            id: backdrop
            anchors.fill: parent
            mediaDir: root.mediaDir
            live: root.live && root.stage !== "reveal"
            audioEnabled: root.soundEnabled && root.stage !== "leaving" && root.stage !== "reveal"
            audioVolume: root.bedVol
            px: root.px
            py: root.py
            pz: root.pz
            dive: root.diveT
            onTitleReady: root.enterReady()
            onLoopStarted: root.startLoopAudio()
        }

        DuckSpaceSpaceFx {
            anchors.fill: parent
            active: root.live && root.stage === "ready"
            px: root.px
            py: root.py
            visible: root.diveT <= 0 && root.blackT < 1
        }

        DuckSpaceTitle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: Scaler.s(64)
            anchors.topMargin: Scaler.s(48)
            reveal: root.titleT
            live: root.live && root.stage === "ready"
        }

        DuckSpacePassword {
            id: password
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 0.8 - height / 2)
            open: root.fieldT
            live: root.live && root.stage === "ready"
            failed: root.lockUI.failed
            busy: root.lockUI.authenticating
            unlocking: root.stage === "leaving" || root.stage === "reveal"
            onSubmitted: (text) => root.submit(text)
            onEdited: {
                if (root.lockUI.failed) {
                    root.lockUI.failed = false;
                    root.lockUI.statusText = I18n.t("lock.status.enter_pin");
                }
            }
            Keys.onEscapePressed: {
                if (power.open) power.open = false;
                else { clear(); reveal = false; }
            }
        }

        DuckSpacePower {
            id: power
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: Scaler.s(48)
            anchors.bottomMargin: Scaler.s(44)
            visible: opacity > 0
            opacity: Math.max(0, Math.min(1, root.fieldT))
            enabled: root.stage === "ready"
            onRun: (id) => {
                if (id === "suspend") root.suspendProcess.running = true;
                else if (id === "reboot") root.reloadProcess.running = true;
                else if (id === "poweroff") root.poweroffProcess.running = true;
                root.restoreFocus();
            }
        }

        DuckSpaceSkip {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: Scaler.s(48)
            anchors.bottomMargin: Scaler.s(49)
            shown: root.stage === "intro"
        }

        // Click anywhere (any button) during the intro = skip
        MouseArea {
            anchors.fill: parent
            enabled: root.stage === "intro" && root.live
            acceptedButtons: Qt.AllButtons
            onPressed: root.lockController.duckSkipRev++
        }

        Rectangle {
            anchors.fill: parent
            color: "black"
            opacity: root.blackT
            visible: opacity > 0
        }

        HoverHandler { id: hov }
    }

    // Same black cover as LockScreen while the session starts (lock.startup)
    Rectangle {
        z: 10000
        anchors.fill: parent
        color: "black"
        opacity: root.lockController.startupFade ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { enabled: !root.lockController.startupFade; NumberAnimation { duration: 400 } }
    }

    // Failsafe watchdog: if the intro video ever stalls or fails to fire position signals, reveal password box anyway
    Timer {
        id: watchdog
        interval: 28000
        running: root.live && root.stage === "intro"
        onTriggered: root.enterReady()
    }

    ParallelAnimation {
        id: uiAnim
        NumberAnimation { target: root; property: "titleT"; from: 0; to: 1; duration: 1100; easing.type: Easing.Linear }
        SequentialAnimation {
            PauseAnimation { duration: 250 }
            NumberAnimation { target: root; property: "fieldT"; from: 0; to: 1; duration: 700; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
        }
        onFinished: root.restoreFocus()
    }

    SequentialAnimation {
        id: leaveAnim
        ScriptAction {
            script: {
                root.stage = "leaving";
                uiAnim.stop();
                watchdog.stop();
                if (root.soundEnabled && !backdrop.usingFallback) {
                    if (root.diveHandle !== -1) Sounds.stopSfx(root.diveHandle);
                    root.diveHandle = Sounds.playRaw(root.mediaDir + "/sfx_dive.wav", 1.0, false);
                }
                root.lockController.duckRevealGo = false;
                root.lockController.duckRevealActive = true;
            }
        }
        ParallelAnimation {
            NumberAnimation { target: root; property: "titleT"; to: 0; duration: 420; easing.type: Easing.InCubic }
            NumberAnimation { target: root; property: "fieldT"; to: 0; duration: 380; easing.type: Easing.InBack }
        }
        NumberAnimation { target: root; property: "diveT"; to: 1; duration: 1500; easing.type: Easing.InExpo }
        PropertyAction { target: root; property: "blackT"; value: 1 }
        ScriptAction {
            script: {
                root.stage = "reveal";
                backdrop.stopAll();
                root.stopAllAudio();
            }
        }
        PauseAnimation { duration: 120 }
        ScriptAction {
            script: {
                const ctl = root.lockController;
                ctl.completeUnlock();
                ctl.duckRevealGo = true;
            }
        }
    }

    Connections {
        target: root.lockController
        function onIsUnlockingChanged() {
            if (root.lockController.isUnlocking && !leaveAnim.running) leaveAnim.start();
        }
        function onResumeRevisionChanged() { root.restoreFocus(); }
        function onDuckSkipRevChanged() { root.skipIntro(); }
    }

    Connections {
        target: root.lockUI
        function onAuthenticatingChanged() { if (!root.lockUI.authenticating) Qt.callLater(root.restoreFocus); }
    }

    Connections {
        target: root.surface
        function onVisibleChanged() { if (root.surface.visible) root.restoreFocus(); }
    }

    Connections {
        target: Sounds
        function onCoreChanged() { if (Sounds.core) root.preloadAudio(); }
    }

    onActiveFocusChanged: if (!activeFocus) Qt.callLater(restoreFocus)

    Component.onCompleted: {
        preloadAudio();
        restoreFocus();
    }
    Component.onDestruction: {
        watchdog.stop();
        backdrop.stopAll();
        stopAllAudio();
    }
}
