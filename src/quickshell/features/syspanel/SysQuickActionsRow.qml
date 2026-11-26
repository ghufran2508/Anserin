import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import "../../"
import "."

// Quick toggle buttons row (Night Light, Keep Awake, Wi-Fi, Bluetooth, Airplane) for SystemPanel.
Item {
    id: quickActionsBox
    property var panel
    property var closeSeq

    function refreshTiles() {
        nightLightBtn.updateState();
        coffeeBtn.updateState();
    }

    z: 5
    Layout.fillWidth: true
    Layout.preferredHeight: panel.s(73)
    Layout.maximumHeight: panel.s(73)
    opacity: panel.introQuickActions
    transform: Translate { x: (quickActionsBox.panel.isLeftAnchored ? -quickActionsBox.panel.rowSlideDistance : quickActionsBox.panel.rowSlideDistance) * (1.0 - quickActionsBox.panel.introQuickActions) }

    RowLayout {
        anchors.fill: parent
        spacing: quickActionsBox.panel.s(6)

        SysQuickBtn {
            id: nightLightBtn
            panel: quickActionsBox.panel
            iconText: "󰖔"
            activeColor: ThemeBackend.peach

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
                enabled: quickActionsBox.panel.visible
                ignoreUnknownSignals: true
                function onSettingsLoaded() { nightLightBtn.updateState(); }
            }
            Connections {
                target: typeof BlueLight !== "undefined" ? BlueLight : null
                enabled: quickActionsBox.panel.visible
                ignoreUnknownSignals: true
                function onSettingsChanged() { nightLightBtn.updateState(); }
            }

            onLeftClicked: {
                Sounds.playSfx("system/quick_click.wav");
                let target = !nightLightBtn.isActive;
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
                quickActionsBox.closeSeq.start();
                Quickshell.execDetached(["bash", Caching.anserinDir + "/scripts/qs_manager.sh", "toggle", "guide", "display"]);
            }
        }

        SysQuickBtn {
            id: coffeeBtn
            panel: quickActionsBox.panel
            activeColor: Qt.tint(ThemeBackend.peach, "#5c3016")
            isActive: Caffeine.enabled
            readonly property bool showsTime: isActive && isHovered && !Caffeine.forever
            iconText: showsTime ? Caffeine.remainingTimeString : "󰅶"
            customFontSize: showsTime ? quickActionsBox.panel.s(12) : 0
            customFontFamily: showsTime ? ThemeBackend.fontFamily : ""
            function updateState() { Caffeine.updateRemaining(); }
            onLeftClicked: {
                Sounds.playSfx("system/quick_click.wav");
                Caffeine.toggle();
            }
            onRightClicked: {
                Sounds.playSfx("system/quick_click.wav");
                Caffeine.extend();
            }
        }

        SysQuickBtn {
            panel: quickActionsBox.panel
            iconText: isActive ? "󰤨" : "󰤮"
            activeColor: ThemeBackend.blue
            isActive: quickActionsBox.panel.wifiRadioEnabled
            onLeftClicked: {
                Sounds.playSfx("system/quick_click.wav");
                Networking.wifiEnabled = !Networking.wifiEnabled;
            }
            onRightClicked: {
                quickActionsBox.closeSeq.start();
                Quickshell.execDetached(["bash", Caching.anserinDir + "/scripts/qs_manager.sh", "toggle", "network", "wifi"]);
            }
        }

        SysQuickBtn {
            panel: quickActionsBox.panel
            iconText: isActive ? "󰂯" : "󰂲"
            activeColor: ThemeBackend.mauve
            isActive: quickActionsBox.panel.btRadioEnabled
            onLeftClicked: {
                Sounds.playSfx("system/quick_click.wav");
                if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled;
            }
            onRightClicked: {
                quickActionsBox.closeSeq.start();
                Quickshell.execDetached(["bash", Caching.anserinDir + "/scripts/qs_manager.sh", "toggle", "network", "bt"]);
            }
        }

        SysQuickBtn {
            panel: quickActionsBox.panel
            iconText: "󰀝"
            activeColor: ThemeBackend.red
            isActive: !quickActionsBox.panel.wifiRadioEnabled && !quickActionsBox.panel.btRadioEnabled
            onLeftClicked: {
                Sounds.playSfx("system/quick_click.wav");
                let enableAirplane = !isActive;
                if (enableAirplane) {
                    quickActionsBox.panel.btStateBeforeAirplane = quickActionsBox.panel.btRadioEnabled;
                    quickActionsBox.panel.wifiStateBeforeAirplane = quickActionsBox.panel.wifiRadioEnabled;
                    Networking.wifiEnabled = false;
                    if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = false;
                } else {
                    let restoreWifi = quickActionsBox.panel.wifiStateBeforeAirplane;
                    let restoreBt = quickActionsBox.panel.btStateBeforeAirplane;
                    if (!restoreWifi && !restoreBt) restoreWifi = true;
                    Networking.wifiEnabled = restoreWifi;
                    if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = restoreBt;
                }
            }
        }
    }
}
