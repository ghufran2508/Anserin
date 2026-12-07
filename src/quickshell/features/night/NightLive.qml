import QtQuick
import Quickshell.Io
import Quickshell.Networking
import "../../"
import "."

// A few words on each module of the Hub, under its name in the looks that have room for them.
Item {
    id: root
    property bool active: false
    property bool subscribed: false
    property string up: ""
    function sync() {
        if (active) { uptime.reload(); TimerState.ensureLoaded(); }
        if (active === subscribed) return;
        subscribed = active;
        if (active) SysData.subscribe(); else SysData.unsubscribe();
    }
    onActiveChanged: sync()
    Component.onCompleted: sync()
    Component.onDestruction: if (subscribed) SysData.unsubscribe()
    FileView {
        id: uptime
        path: "/proc/uptime"
        onLoaded: {
            const m = Math.floor((parseFloat(text().split(" ")[0]) || 0) / 60), h = Math.floor(m / 60);
            root.up = "Up " + (h > 47 ? Math.floor(h / 24) + " days" : h > 0 ? h + "h " + m % 60 + "m" : m + "m");
        }
    }
    readonly property string network: {
        const dev = Networking.devices.values.find(d => d && d.type === DeviceType.Wifi);
        const net = dev && dev.networks ? dev.networks.values.find(n => n && n.connected) : null;
        return net ? net.name : Networking.devices.values.some(d => d && d.connected) ? "Connected" : "Not connected";
    }
    readonly property string weather: { const n = Math.round(Number(Weather.currentTemp)); return Weather.currentTemp === "" || isNaN(n) ? "" : n + "°"; }
    function of(id) {
        switch (id) {
        case "user": return up;
        case "system": return SysData.cpu + "%" + (SysData.temp > 0 ? ", " + SysData.temp + "°C" : "");
        case "music": return MprisController.activePlayer ? MprisController.trackTitle : "";
        case "weather": return weather;
        case "network": return network;
        case "timer": return TimerState.formatTime(TimerState.activeMode === 0 ? TimerState.timerRemainingMs : TimerState.activeMode === 1 ? TimerState.swDisplayMs : TimerState.pomoRemainingMs, false);
        }
        return "";
    }
}
