import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import "../../"

// What the Control Center's tiles and levels do when pressed, the same in every look.
Item {
    id: root
    property var ctrl
    property var closeSeq
    property var briSync
    property var volSync
    property var micSync
    property var briThrottle
    property var recCheckProc
    visible: false

    function refresh() { updateNightLight(); Caffeine.updateRemaining(); }

    // ---------- levels ----------
    function timerOf(level) { return level === "bri" ? briSync : level === "vol" ? volSync : micSync; }
    function hold(level) { timerOf(level).stop(); }          // being dragged: the system's own value waits
    function release(level) { timerOf(level).restart(); }
    function flipBrightness() {
        briThrottle.stop();
        briThrottle.targetPct = -1;
        let target = ctrl.briLevel > 5 ? 0 : 100;
        ctrl.briLevel = target;
        ctrl.isDraggingBri = true;
        briSync.restart();
        Sounds.playSfx(target > 0 ? "reusables/switch/sfx.wav" : "reusables/toggle/sfx.wav");
        Quickshell.execDetached(["bash", Caching.qsDir + "/../scripts/brightness.sh", "set", ctrl.briToActual(target).toString()]);
    }
    function flipVolume() {
        if (!Audio.defaultSink) return;
        Sounds.playSfx(ctrl.sysMuted ? "reusables/switch/sfx.wav" : "reusables/toggle/sfx.wav");
        Audio.toggleMute(Audio.defaultSink);
    }
    function flipMic() {
        if (!Audio.defaultSource) return;
        Sounds.playSfx(ctrl.sysMicMuted ? "reusables/switch/sfx.wav" : "reusables/toggle/sfx.wav");
        Audio.toggleMute(Audio.defaultSource);
    }

    // ---------- radios ----------
    function flipWifi() {
        const next = !Networking.wifiEnabled;
        Sounds.playSfx(next ? "reusables/switch/sfx.wav" : "reusables/toggle/sfx.wav");
        Networking.wifiEnabled = next;
    }
    function flipBluetooth() {
        if (!Bluetooth.defaultAdapter) return;
        const next = !Bluetooth.defaultAdapter.enabled;
        Sounds.playSfx(next ? "reusables/switch/sfx.wav" : "reusables/toggle/sfx.wav");
        Bluetooth.defaultAdapter.enabled = next;
    }
    function openNetwork() {
        Sounds.playSfx("system/quick_click.wav");
        closeSeq.start();
        Quickshell.execDetached(["bash", Caching.anserinDir + "/scripts/qs_manager.sh", "toggle", "blankpanel", "network"]);
    }
    function flipAirplane() {
        let enableAirplane = !ctrl.airplaneOn;
        Sounds.playSfx(enableAirplane ? "reusables/switch/sfx.wav" : "reusables/toggle/sfx.wav");
        ctrl.airplaneOn = enableAirplane;
        if (enableAirplane) {
            ctrl.btStateBeforeAirplane = ctrl.btRadioEnabled;
            ctrl.wifiStateBeforeAirplane = ctrl.wifiRadioEnabled;
            Networking.wifiEnabled = false;
            if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = false;
        } else {
            let restoreWifi = ctrl.wifiStateBeforeAirplane;
            let restoreBt = ctrl.btStateBeforeAirplane;
            if (!restoreWifi && !restoreBt) restoreWifi = true;
            Networking.wifiEnabled = restoreWifi;
            if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = restoreBt;
        }
    }

    // ---------- night light ----------
    property bool nightLight: false
    function updateNightLight() { nightLight = BlueLight.isAnyEnabled(); }
    Component.onCompleted: updateNightLight()
    Connections {
        target: Config
        enabled: root.ctrl.visible
        function onSettingsLoaded() { root.updateNightLight(); }
    }
    Connections {
        target: BlueLight
        enabled: root.ctrl.visible
        ignoreUnknownSignals: true
        function onSettingsChanged() { root.updateNightLight(); }
    }
    function flipNightLight() {
        let target = !nightLight;
        Sounds.playSfx(target ? "reusables/switch/sfx.wav" : "reusables/toggle/sfx.wav");
        nightLight = target;
        let monNames = [];
        let ds = Config.getSetting("display", {"monitors": {}});
        let mons = (ds && ds.monitors) ? ds.monitors : {};
        for (let m in mons) if (monNames.indexOf(m) === -1) monNames.push(m);
        for (let i = 0; i < Quickshell.screens.length; i++) {
            let scr = Quickshell.screens[i];
            if (scr && scr.name && monNames.indexOf(scr.name) === -1) monNames.push(scr.name);
        }
        if (monNames.length > 0) {
            for (let i = 0; i < monNames.length; i++) BlueLight.setEnabled(monNames[i], target);
        } else {
            BlueLight.setEnabled("", target);
        }
        updateNightLight();
    }
    function openNightLight() {
        Sounds.playSfx("system/quick_click.wav");
        closeSeq.start();
        Quickshell.execDetached(["bash", Caching.anserinDir + "/scripts/qs_manager.sh", "toggle", "guide", "display"]);
    }

    // ---------- awake, capture, record ----------
    function flipAwake() {
        const next = !Caffeine.enabled;
        Sounds.playSfx(next ? "reusables/switch/sfx.wav" : "reusables/toggle/sfx.wav");
        Caffeine.toggle();
    }
    function extendAwake() { Sounds.playSfx("network/tick-1.wav"); Caffeine.extend(); }
    function capture() { Sounds.playSfx("system/quick_click.wav"); ctrl.launchCapture("photo"); }
    function flipRecording() {
        Sounds.playSfx(ctrl.isRecording ? "reusables/toggle/sfx.wav" : "reusables/switch/sfx.wav");
        if (ctrl.isRecording) {
            Quickshell.execDetached(["bash", Caching.anserinDir + "/scripts/screenshot.sh"]);
            recRecheck.restart();
        } else {
            ctrl.launchCapture("video");
        }
    }
    Timer { id: recRecheck; interval: 1500; onTriggered: { if (root.ctrl.recDir !== "") root.recCheckProc.running = true; } }
}
