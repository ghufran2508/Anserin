import QtQuick
import "../../../"
import ".."
import "../../launcher" as Launcher
import "../../night" as NightLooks

// Lazy-loaded host for BlankPanel's Launcher page (Classic / Horizon).
Item {
    id: host
    property var panel: null
    property bool active: false

    readonly property string style: PanelLayout.style("launcher")

    Loader {
        anchors.fill: parent
        active: host.style === "classic"
        visible: active
        asynchronous: true
        sourceComponent: Launcher.LauncherContent {
            active: host.active && host.style === "classic"
            autoFocus: false
            onSearchFocusedChanged: if (host.panel) host.panel.launcherTyping = searchFocused
            onCloseRequested: {
                if (typeof masterWindow !== "undefined" && masterWindow.switchWidget) masterWindow.switchWidget("hidden", "");
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: host.style === "horizon"
        visible: active
        sourceComponent: NightLooks.HorizonModule {
            module: "launcher"
            hub: host.panel
            active: host.active && host.style === "horizon"
        }
    }
}
