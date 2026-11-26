import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import "../../"
import "../../ui"
import "."

// Control Center Overview tab: 3 Wave Dials + 7 Quick Action Tiles + NotificationBox.
ColumnLayout {
    id: overviewTab
    property var ctrl
    property var closeSeq
    property var briSync
    property var volSync
    property var micSync
    property var briThrottle
    property var recCheckProc

    function refreshTiles() {
        nightLightBtn.updateState();
        coffeeBtn.updateState();
    }

    anchors.fill: parent
    anchors.margins: ctrl.s(4)
    visible: ctrl.page === "overview"
    opacity: ctrl.pageFade
    spacing: ctrl.s(9)

    // ---- layer 1: brightness + volume + mic (3 Expressive Wave Dials) ----
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: false
        Layout.preferredHeight: overviewTab.ctrl.s(138)
        Layout.maximumHeight: overviewTab.ctrl.s(138)
        spacing: overviewTab.ctrl.s(8)
        opacity: overviewTab.ctrl.introSliders
        transform: Translate { x: overviewTab.ctrl.rowSlideDistance * (1.0 - overviewTab.ctrl.introSliders) }

        WaveDial {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            active: overviewTab.ctrl.levelsActive
            icon: overviewTab.ctrl.briLevel > 66 ? "󰃠" : (overviewTab.ctrl.briLevel > 33 ? "󰃟" : "󰃞")
            mutedIcon: "󰃞"
            geoShape: "star6"
            accent: overviewTab.ctrl.cAccent
            accent2: overviewTab.ctrl.cAccent2
            value: overviewTab.ctrl.briLevel
            onAdjusted: (v) => overviewTab.ctrl.applyBrightness(v)
            onDragStarted: overviewTab.briSync.stop()
            onDragFinished: overviewTab.briSync.restart()
            onStepped: Sounds.playSfx("reusables/draggable/tick.wav", 0.6)
            onLockedFull: Sounds.playSfx("reusables/draggable/lock.wav")
            onClicked: {
                overviewTab.briThrottle.stop();
                overviewTab.briThrottle.targetPct = -1;
                let target = overviewTab.ctrl.briLevel > 5 ? 0 : 100;
                overviewTab.ctrl.briLevel = target;
                overviewTab.ctrl.isDraggingBri = true;
                overviewTab.briSync.restart();
                Sounds.playSfx(target > 0 ? "reusables/switch/sfx.wav" : "reusables/toggle/sfx.wav");
                Quickshell.execDetached(["bash", Caching.qsDir + "/../scripts/brightness.sh", "set", overviewTab.ctrl.briToActual(target).toString()]);
            }
        }

        WaveDial {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            active: overviewTab.ctrl.levelsActive
            icon: overviewTab.ctrl.volLevel > 50 ? "󰕾" : "󰖀"
            mutedIcon: "󰖁"
            geoShape: "clover4"
            accent: overviewTab.ctrl.cAccent
            accent2: overviewTab.ctrl.cAccent2
            muted: overviewTab.ctrl.sysMuted
            value: overviewTab.ctrl.volLevel
            onAdjusted: (v) => overviewTab.ctrl.applyVolume(v)
            onDragStarted: overviewTab.volSync.stop()
            onDragFinished: overviewTab.volSync.restart()
            onStepped: Sounds.playSfx("reusables/draggable/tick.wav", 0.6)
            onLockedFull: Sounds.playSfx("reusables/draggable/lock.wav")
            onClicked: {
                if (Audio.defaultSink) {
                    Sounds.playSfx(overviewTab.ctrl.sysMuted ? "reusables/switch/sfx.wav" : "reusables/toggle/sfx.wav");
                    Audio.toggleMute(Audio.defaultSink);
                }
            }
        }

        WaveDial {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            active: overviewTab.ctrl.levelsActive
            icon: "󰍬"
            mutedIcon: "󰍭"
            geoShape: "cookie6"
            accent: overviewTab.ctrl.cAccent
            accent2: overviewTab.ctrl.cAccent2
            muted: overviewTab.ctrl.sysMicMuted
            value: overviewTab.ctrl.micLevel
            onAdjusted: (v) => overviewTab.ctrl.applyMic(v)
            onDragStarted: overviewTab.micSync.stop()
            onDragFinished: overviewTab.micSync.restart()
            onStepped: Sounds.playSfx("reusables/draggable/tick.wav", 0.6)
            onLockedFull: Sounds.playSfx("reusables/draggable/lock.wav")
            onClicked: {
                if (Audio.defaultSource) {
                    Sounds.playSfx(overviewTab.ctrl.sysMicMuted ? "reusables/switch/sfx.wav" : "reusables/toggle/sfx.wav");
                    Audio.toggleMute(Audio.defaultSource);
                }
            }
        }
    }

    // ---- layer 2: Wi-Fi, Bluetooth (slashWhenOff: true), Airplane ----
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: false
        Layout.preferredHeight: overviewTab.ctrl.s(54)
        Layout.maximumHeight: overviewTab.ctrl.s(54)
        spacing: overviewTab.ctrl.s(8)
        opacity: overviewTab.ctrl.introQuickActions
        transform: Translate { x: overviewTab.ctrl.rowSlideDistance * (1.0 - overviewTab.ctrl.introQuickActions) }

        ControlQuickTile {
            ctrl: overviewTab.ctrl
            iconText: "󰤨"
            slashWhenOff: true
            activeColor: overviewTab.ctrl.cAccent
            activeColor2: overviewTab.ctrl.cAccent2
            isActive: overviewTab.ctrl.wifiRadioEnabled
            onLeftClicked: {
                const next = !Networking.wifiEnabled;
                Sounds.playSfx(next ? "reusables/switch/sfx.wav" : "reusables/toggle/sfx.wav");
                Networking.wifiEnabled = next;
            }
            onRightClicked: {
                Sounds.playSfx("system/quick_click.wav");
                overviewTab.closeSeq.start();
                Quickshell.execDetached(["bash", Caching.anserinDir + "/scripts/qs_manager.sh", "toggle", "blankpanel", "network"]);
            }
        }

        ControlQuickTile {
            ctrl: overviewTab.ctrl
            iconText: "󰂯"
            slashWhenOff: true
            activeColor: overviewTab.ctrl.cAccent
            activeColor2: overviewTab.ctrl.cAccent2
            isActive: overviewTab.ctrl.btRadioEnabled
            onLeftClicked: {
                if (Bluetooth.defaultAdapter) {
                    const next = !Bluetooth.defaultAdapter.enabled;
                    Sounds.playSfx(next ? "reusables/switch/sfx.wav" : "reusables/toggle/sfx.wav");
                    Bluetooth.defaultAdapter.enabled = next;
                }
            }
            onRightClicked: {
                Sounds.playSfx("system/quick_click.wav");
                overviewTab.closeSeq.start();
                Quickshell.execDetached(["bash", Caching.anserinDir + "/scripts/qs_manager.sh", "toggle", "blankpanel", "network"]);
            }
        }

        ControlQuickTile {
            ctrl: overviewTab.ctrl
            iconText: "󰀝"
            slashWhenOff: false
            activeColor: "#ff8c8c"
            activeColor2: "#ffb4a2"
            isActive: overviewTab.ctrl.airplaneOn
            onLeftClicked: {
                let enableAirplane = !isActive;
                Sounds.playSfx(enableAirplane ? "reusables/switch/sfx.wav" : "reusables/toggle/sfx.wav");
                overviewTab.ctrl.airplaneOn = enableAirplane;
                if (enableAirplane) {
                    overviewTab.ctrl.btStateBeforeAirplane = overviewTab.ctrl.btRadioEnabled;
                    overviewTab.ctrl.wifiStateBeforeAirplane = overviewTab.ctrl.wifiRadioEnabled;
                    Networking.wifiEnabled = false;
                    if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = false;
                } else {
                    let restoreWifi = overviewTab.ctrl.wifiStateBeforeAirplane;
                    let restoreBt = overviewTab.ctrl.btStateBeforeAirplane;
                    if (!restoreWifi && !restoreBt) restoreWifi = true;
                    Networking.wifiEnabled = restoreWifi;
                    if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = restoreBt;
                }
            }
        }
    }

    // ---- layer 3: Night Light, Caffeine, Screenshot, Record ----
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: false
        Layout.preferredHeight: overviewTab.ctrl.s(52)
        Layout.maximumHeight: overviewTab.ctrl.s(52)
        spacing: overviewTab.ctrl.s(8)
        opacity: overviewTab.ctrl.introQuickActions
        transform: Translate { x: overviewTab.ctrl.rowSlideDistance * (1.0 - overviewTab.ctrl.introQuickActions) }

        ControlQuickTile {
            id: nightLightBtn
            ctrl: overviewTab.ctrl
            iconText: "󰖔"
            slashWhenOff: false
            activeColor: "#f5b971"
            activeColor2: "#f79d65"

            function updateState() {
                let anyEnabled = false;
                if (typeof BlueLight !== "undefined" && typeof BlueLight.isAnyEnabled === "function") {
                    anyEnabled = BlueLight.isAnyEnabled();
                } else if (typeof Config !== "undefined") {
                    let ds = Config.getSetting("display", {"monitors": {}});
                    let mons = (ds && ds.monitors) ? ds.monitors : {};
                    for (let mName in mons) {
                        if (mons[mName] && mons[mName].enabled) { anyEnabled = true; break; }
                    }
                }
                isActive = anyEnabled;
            }

            Component.onCompleted: updateState()

            Connections {
                target: typeof Config !== "undefined" ? Config : null
                enabled: overviewTab.ctrl.visible
                ignoreUnknownSignals: true
                function onSettingsLoaded() { nightLightBtn.updateState(); }
            }
            Connections {
                target: typeof BlueLight !== "undefined" ? BlueLight : null
                enabled: overviewTab.ctrl.visible
                ignoreUnknownSignals: true
                function onSettingsChanged() { nightLightBtn.updateState(); }
            }

            onLeftClicked: {
                let target = !nightLightBtn.isActive;
                Sounds.playSfx(target ? "reusables/switch/sfx.wav" : "reusables/toggle/sfx.wav");
                nightLightBtn.isActive = target;
                let monNames = [];
                let ds = typeof Config !== "undefined" ? Config.getSetting("display", {"monitors": {}}) : {"monitors": {}};
                let mons = (ds && ds.monitors) ? ds.monitors : {};
                for (let m in mons) if (monNames.indexOf(m) === -1) monNames.push(m);
                if (typeof Quickshell !== "undefined" && Quickshell.screens) {
                    for (let i = 0; i < Quickshell.screens.length; i++) {
                        let scr = Quickshell.screens[i];
                        if (scr && scr.name && monNames.indexOf(scr.name) === -1) monNames.push(scr.name);
                    }
                }
                if (monNames.length > 0) {
                    for (let i = 0; i < monNames.length; i++) BlueLight.setEnabled(monNames[i], target);
                } else {
                    BlueLight.setEnabled("", target);
                }
                nightLightBtn.updateState();
            }

            onRightClicked: {
                Sounds.playSfx("system/quick_click.wav");
                overviewTab.closeSeq.start();
                Quickshell.execDetached(["bash", Caching.anserinDir + "/scripts/qs_manager.sh", "toggle", "guide", "display"]);
            }
        }

        ControlQuickTile {
            id: coffeeBtn
            ctrl: overviewTab.ctrl
            iconText: "󰅶"
            slashWhenOff: false
            activeColor: "#e6b87d"
            activeColor2: overviewTab.ctrl.cAccent2
            isActive: Caffeine.enabled
            readonly property bool showsTime: isActive && isHovered && !Caffeine.forever
            dynamicText: showsTime ? Caffeine.remainingTimeString : ""
            function updateState() { Caffeine.updateRemaining(); }
            onLeftClicked: {
                const next = !Caffeine.enabled;
                Sounds.playSfx(next ? "reusables/switch/sfx.wav" : "reusables/toggle/sfx.wav");
                Caffeine.toggle();
            }
            onRightClicked: {
                Sounds.playSfx("network/tick-1.wav");
                Caffeine.extend();
            }
        }

        ControlQuickTile {
            ctrl: overviewTab.ctrl
            iconText: "󰹑"
            slashWhenOff: false
            activeColor: overviewTab.ctrl.cAccent
            activeColor2: overviewTab.ctrl.cAccent2
            onLeftClicked: {
                Sounds.playSfx("system/quick_click.wav");
                overviewTab.ctrl.launchCapture("photo");
            }
        }

        ControlQuickTile {
            id: recordBtn
            ctrl: overviewTab.ctrl
            iconText: "󰑊"
            slashWhenOff: false
            isActive: overviewTab.ctrl.isRecording
            activeColor: "#ff6b6b"
            activeColor2: "#ff9e7d"
            dynamicText: isActive ? overviewTab.ctrl.recTimeText : ""
            onLeftClicked: {
                Sounds.playSfx(overviewTab.ctrl.isRecording ? "reusables/toggle/sfx.wav" : "reusables/switch/sfx.wav");
                if (overviewTab.ctrl.isRecording) {
                    Quickshell.execDetached(["bash", Caching.anserinDir + "/scripts/screenshot.sh"]);
                    recRecheck.restart();
                } else {
                    overviewTab.ctrl.launchCapture("video");
                }
            }
        }
    }

    Timer { id: recRecheck; interval: 1500; onTriggered: { if (overviewTab.ctrl.recDir !== "") overviewTab.recCheckProc.running = true; } }

    // ---- layer 4: Original NotificationBox ----
    NotificationBox {
        id: notifBox
        Layout.fillWidth: true
        Layout.fillHeight: true
        cornerRadius: overviewTab.ctrl.boxRadius
        cardRadius: overviewTab.ctrl.cardRadius
        baseColor: ThemeBackend.mantle
        borderColor: overviewTab.ctrl.darkMode ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.07)
        borderWidth: 1
        rootContext: overviewTab.ctrl
        opacity: overviewTab.ctrl.introNotifs
        transform: Translate { x: overviewTab.ctrl.rowSlideDistance * (1.0 - overviewTab.ctrl.introNotifs) }
    }
}
