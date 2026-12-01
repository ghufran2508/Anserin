import QtQuick
import "../../"
import "../../ui"

Switch {
    id: bottomSwitch
    property var hostWin: null

    function s(v) { return hostWin ? hostWin.s(v) : Scaler.s(v); }

    anchors.bottom: parent ? parent.bottom : undefined
    anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
    anchors.bottomMargin: s(18)
    implicitWidth: s(320)
    implicitHeight: s(42)
    opacity: hostWin ? hostWin.easeOut(hostWin.animWin(hostWin.introState, 0.25, 0.50)) : 1.0
    scale: hostWin ? (0.9 + 0.1 * hostWin.easeBack(hostWin.animWin(hostWin.introState, 0.25, 0.50))) : 1.0
    transform: Translate { y: bottomSwitch.hostWin ? ((1 - bottomSwitch.hostWin.easeOut(bottomSwitch.hostWin.animWin(bottomSwitch.hostWin.introState, 0.25, 0.50))) * bottomSwitch.s(26)) : 0 }
    fontPixelSize: s(14)
    cornerRadius: ThemeBackend.borderRadius
    accentColor: hostWin ? hostWin.activeColor : ThemeBackend.mauve
    baseColor: "#1affffff"
    textColor: ThemeBackend.text
    activeTextColor: ThemeBackend.crust
    switchSound: "network/switch.wav"
    visible: hostWin ? (hostWin.visible && availableModes.length > 0) : false
    enabled: hostWin ? hostWin.visible : false

    readonly property var availableModes: {
        let m = [];
        if (!hostWin) return m;
        if (hostWin.ethPresent) m.push({ mode: "eth", label: "󰈀  " + (I18n.t("network.tabs.ethernet") || "Ethernet") });
        if (hostWin.wifiPresent) m.push({ mode: "wifi", label: "󰤨  " + (I18n.t("network.tabs.wifi") || "Wi-Fi") });
        if (hostWin.btPresent) m.push({ mode: "bt", label: "󰂯 " + (I18n.t("network.tabs.bluetooth") || "Bluetooth") });
        return m;
    }

    options: {
        let opts = [];
        for (let i = 0; i < availableModes.length; i++) {
            if (availableModes[i] && availableModes[i].label) opts.push(availableModes[i].label);
        }
        return opts;
    }

    Binding on currentIndex {
        value: {
            let modes = bottomSwitch.availableModes;
            if (!bottomSwitch.hostWin) return 0;
            for (let i = 0; i < modes.length; i++) {
                if (modes[i] && modes[i].mode === bottomSwitch.hostWin.activeMode) return i;
            }
            return 0;
        }
    }

    onToggled: val => {
        if (!hostWin) return;
        if (hostWin.pendingWifiId !== "") { hostWin.pendingWifiId = ""; hostWin.pendingWifiSsid = ""; }
        let modes = bottomSwitch.availableModes;
        if (!modes || modes.length === 0) return;
        let chosen = "";
        if (typeof val === "number") {
            if (val >= 0 && val < modes.length && modes[val]) chosen = modes[val].mode;
        } else if (typeof val === "string") {
            for (let i = 0; i < modes.length; i++) {
                if (modes[i] && (modes[i].label === val || modes[i].mode === val)) { chosen = modes[i].mode; break; }
            }
        }
        if (chosen && chosen !== "" && hostWin.activeMode !== chosen) {
            hostWin.switchActiveMode(chosen);
        }
    }
}
