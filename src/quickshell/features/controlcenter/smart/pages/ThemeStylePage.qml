import QtQuick
import QtQuick.Layouts
import ".."
import "../../../../"
import "../../../guide/theme"

// 4C. THEME -> STYLE (WallpaperLayoutCards). A new wallpaper comes in with the whole-desktop theme circle
// (ThemeReveal), so there is no transition to pick here.
Column {
    id: page
    property var app: null
    spacing: 11

    readonly property int wpLayoutIdx: Config.getSetting("theme.wallpaperStyle", "original") === "grid" ? 1 : 0

    SCard {
        app: page.app
        title: "Wallpaper"; icon: "󰸉"; statusText: page.wpLayoutIdx === 0 ? "CAROUSEL" : "GRID"
        WallpaperLayoutCards { width: parent.width; rootObj: page.app.shim }
    }
}
