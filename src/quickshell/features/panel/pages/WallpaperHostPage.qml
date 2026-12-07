import QtQuick
import "../../../"
import ".."
import "../../night" as NightLooks

// Lazy-loaded host for BlankPanel's Wallpaper page (Classic / Horizon).
Item {
    id: host
    property var panel: null
    property bool active: false

    readonly property string style: PanelLayout.style("wallpaper")

    Loader {
        anchors.fill: parent
        active: host.style === "classic"
        visible: active
        asynchronous: true
        sourceComponent: WallpaperPage {
            panel: host.panel
            active: host.active && host.style === "classic"
        }
    }

    Loader {
        anchors.fill: parent
        active: host.style === "horizon"
        visible: active
        sourceComponent: NightLooks.HorizonModule {
            module: "wallpaper"
            hub: host.panel
            active: host.active && host.style === "horizon"
        }
    }
}
