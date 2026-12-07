import QtQuick
import Quickshell.Bluetooth
import Quickshell.Networking
import "../../"
import "."

// The Control Center's seven switches and three levels, for the night looks to draw. What they do is ControlCenter's
// (ctrl) and ControlActions' (actions).
QtObject {
    id: root
    property var ctrl
    property var actions

    readonly property string wifiName: {
        const dev = Networking.devices.values.find(d => d && d.type === DeviceType.Wifi);
        const net = dev && dev.networks ? dev.networks.values.find(n => n && n.connected) : null;
        return net ? net.name : "";
    }
    readonly property string bluetoothName: {
        const d = Bluetooth.devices.values.find(x => x && x.connected);
        return d ? (d.name || d.deviceName || "") : "";
    }
    readonly property var names: ["Wi-Fi", "Bluetooth", "Airplane", "Night light", "Awake", "Capture", "Record"]
    readonly property var icons: ["\u{F05A9}", "\u{F00AF}", "\u{F001D}", "\u{F0594}", "\u{F0176}", "\u{F0E51}", "\u{F0EC2}"]
    function on(i) { return [ctrl.wifiRadioEnabled, ctrl.btRadioEnabled, ctrl.airplaneOn, actions.nightLight, Caffeine.enabled, false, ctrl.isRecording][i] === true; }
    function note(i) {
        switch (i) {
        case 0: return !on(0) ? "Off" : wifiName || "On";
        case 1: return !on(1) ? "Off" : bluetoothName || "On";
        case 4: return !on(4) ? "Off" : Caffeine.forever ? "On" : Caffeine.remainingTimeString || "On";
        case 5: return "";
        case 6: return on(6) ? ctrl.recTimeText : "Screen";
        }
        return on(i) ? "On" : "Off";
    }
    function press(i) {
        switch (i) {
        case 0: actions.flipWifi(); break;
        case 1: actions.flipBluetooth(); break;
        case 2: actions.flipAirplane(); break;
        case 3: actions.flipNightLight(); break;
        case 4: actions.flipAwake(); break;
        case 5: actions.capture(); break;
        case 6: actions.flipRecording(); break;
        }
    }
    // the right button
    function more(i) { if (i < 2) actions.openNetwork(); else if (i === 3) actions.openNightLight(); else if (i === 4) actions.extendAwake(); }

    // bri, vol, mic
    readonly property var levels: ["bri", "vol", "mic"]
    function muted(id) { return id === "vol" ? ctrl.sysMuted === true : id === "mic" ? ctrl.sysMicMuted === true : false; }
    function value(id) { return muted(id) ? 0 : id === "bri" ? ctrl.briLevel : id === "vol" ? ctrl.volLevel : ctrl.micLevel; }
    function icon(id) { return id === "bri" ? "\u{F00DF}" : id === "vol" ? (muted(id) ? "\u{F075F}" : "\u{F057E}") : (muted(id) ? "\u{F036D}" : "\u{F036C}"); }
    function apply(id, v) { if (id === "bri") ctrl.applyBrightness(v); else if (id === "vol") ctrl.applyVolume(v); else ctrl.applyMic(v); }
    function flip(id) { if (id === "bri") actions.flipBrightness(); else if (id === "vol") actions.flipVolume(); else actions.flipMic(); }
}
