import QtQuick
import Quickshell.Widgets
import "../../"
import "../launcher" as Launcher
import "."

// Horizon as a style of one module (Edit module): its page on a piece of the night, in any panel.
ClippingRectangle {
    id: root
    property var hub: null
    property string module: "user"
    property bool active: false
    property bool preview: false         // Edit module: it only looks
    property real previewHour: -1        // Edit module's preview time for the Weather page (-1 = live)
    property string previewSky: ""       // Edit module's preview sky for the Weather page ("" = the hour's own)
    property alias nightFx: fx
    readonly property var pages: ({ user: user, weather: weather, system: system, music: music, timer: timer, network: network, launcher: launcher, wallpaper: wallpaper })
    readonly property bool fluid: module === "wallpaper"
    radius: ThemeBackend.clampedBorderRadius
    color: Night.ink
    NightSky { anchors.fill: parent; seed: root.module === "user" ? 2.3 : 5.1; quality: 0.9; running: root.active && root.visible; calm: true }
    Loader {
        id: page
        readonly property real rawScale: root.fluid ? 1 : (item ? Math.min(1.2, (root.width - 28) / 428, (root.height - 24) / Math.max(1, item.implicitHeight)) : 1)
        // Snap near-1.0 scales to exact 1.0 so fonts and hairlines sit crisply on the pixel grid
        scale: (rawScale >= 0.94 && rawScale <= 1.06) ? 1 : rawScale
        width: root.fluid ? Math.min(452, root.width - 20) : 428
        height: root.fluid ? Math.max(100, root.height - 20) : (item ? item.implicitHeight : 0)
        x: Math.round((root.width - width) / 2)
        y: root.fluid ? 10 : Math.round((root.height - height) / 2 - root.height * 0.02)
        sourceComponent: root.pages[root.module] || null
        // all of the piece, in the page's own coordinates
        readonly property rect frame: Qt.rect(width / 2 - root.width / 2 / scale, height / 2 - root.height * 0.48 / scale, root.width / scale, root.height / scale)
    }
    NightFx { id: fx }
    Component { id: user; HorizonUser { hub: root.hub; width: 428; active: root.active } }
    Component { id: weather; HorizonWeather { hub: root.hub; width: 428; active: root.active; frame: page.frame; testHour: root.previewHour; skyOverride: root.previewSky } }
    Component { id: system; HorizonSystem { hub: root.hub; width: 428; active: root.active } }
    Component { id: music; HorizonMusic { hub: root.hub; width: 428; active: root.active; frame: page.frame } }
    Component { id: network; HorizonNetwork { hub: root.hub; width: 428; active: root.active; preview: root.preview; frame: page.frame } }
    Component { id: timer; HorizonTimer { hub: root.hub; width: 428; active: root.active && !root.preview } }
    Component {
        id: launcher
        Launcher.LauncherContent {
            implicitWidth: 428; implicitHeight: 604
            night: true
            autoFocus: false
            active: root.active || root.preview
            onSearchFocusedChanged: if (root.hub) root.hub.launcherTyping = searchFocused
            onCloseRequested: if (root.hub) root.hub.closePanel()
        }
    }
    Component {
        id: wallpaper
        HorizonWallpaper {
            hub: root.hub
            active: root.active
            preview: root.preview
        }
    }
}
