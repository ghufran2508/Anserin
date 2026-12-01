import QtQuick
import QtQuick.Layouts
import ".."
import "../../../../"
import "../../../guide/theme"

// 4C. THEME -> STYLE (WallpaperLayoutCards + TransitionPreview with Replay button & Duration wave)
Column {
    id: page
    property var app: null
    spacing: 11

    readonly property int wpLayoutIdx: Config.getSetting("theme.wallpaperStyle", "original") === "grid" ? 1 : 0

    readonly property var transition: Wallpaper.transitionSettings()
    readonly property int wpFxIdx: Math.max(0, Wallpaper.transitionIds.indexOf(transition.pool[0]))
    readonly property var fxSettings: transition.effects[Wallpaper.transitionIds[wpFxIdx]] || ({})
    function setEffect(i) {
        if (Wallpaper.transitionIds[i] === transition.pool[0]) return;
        const next = Wallpaper.transitionSettings();
        next.mode = "custom";
        next.pool = [Wallpaper.transitionIds[i]];
        Config.setSetting("wallpaperTransition", next);
    }
    function updateFx(key, value) {
        const next = Wallpaper.transitionSettings();
        const id = Wallpaper.transitionIds[wpFxIdx];
        next.effects[id] = Object.assign({}, next.effects[id] || {}, ({ [key]: value }));
        Config.setSetting("wallpaperTransition", next);
    }
    property real wpDurFrac: Math.max(0, Math.min(1, ((fxSettings.duration || 1000) - 100) / 2900))
    readonly property int durMs: Math.round(100 + wpDurFrac * 2900)
    onWpFxIdxChanged: {
        durSave.stop();
        wpDurFrac = Math.max(0, Math.min(1, ((fxSettings.duration || 1000) - 100) / 2900));
    }
    Timer { id: durSave; interval: 400
            onTriggered: { const ms = Math.round(100 + page.wpDurFrac * 2900); if (ms !== page.fxSettings.duration) page.updateFx("duration", ms); } }
    readonly property string fxDirKey: wpFxIdx === 1 ? "orientation" : wpFxIdx === 2 ? "origin" : "direction"
    readonly property var fxDirValues: wpFxIdx === 1 ? ["random", "horizontal", "vertical"] : wpFxIdx === 2 ? ["random", "center"] : ["random"].concat(Wallpaper.swipeDirections)
    readonly property int wpDirIdxOpt: Math.max(0, fxDirValues.indexOf(fxSettings[fxDirKey]))
    function replayTransition() { Qt.callLater(transitionPreview.play); }

    SCard {
        app: page.app
        title: "Wallpaper"; icon: "󰸉"; statusText: page.wpLayoutIdx === 0 ? "CAROUSEL" : "GRID"
        WallpaperLayoutCards { width: parent.width; rootObj: page.app.shim }
    }

    SCard {
        app: page.app
        title: "Transition"; icon: "󰐊"; statusText: ["FADE", "WIPE", "CIRCLE", "SWIPE", "PAINT"][page.wpFxIdx]
        Rectangle {
            width: parent.width; height: transitionPreview.implicitHeight
            radius: Math.min(ThemeBackend.borderRadius, 14); color: ThemeBackend.mantle; clip: true
            border.width: 1; border.color: Qt.rgba(page.app.cAccent.r, page.app.cAccent.g, page.app.cAccent.b, 0.22)
            TransitionPreview { id: transitionPreview; anchors.fill: parent; rootObj: page.app.shim }
            Rectangle {
                anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 10
                height: 28; width: repRow.implicitWidth + 20; radius: 14
                color: repMa.containsMouse ? Qt.rgba(0, 0, 0, 0.78) : Qt.rgba(0, 0, 0, 0.62)
                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.22)
                Row {
                    id: repRow; anchors.centerIn: parent; spacing: 5
                    Text { text: "󰐊"; font.family: page.app.iconFont; font.pixelSize: 12; color: page.app.cAccent; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: "Replay"; font.family: page.app.uiFont; font.pixelSize: 10; font.bold: true; color: "#ffffff"; anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea {
                    id: repMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { page.app.sfx.playClick(); transitionPreview.play(); }
                }
            }
        }
        SChoice { app: page.app; width: parent.width; icon: "󰸉"; title: "Effect"; options: ["Fade", "Wipe", "Circle", "Swipe", "Paint"]; currentIndex: page.wpFxIdx; onPicked: (i) => { page.setEffect(i); page.replayTransition(); page.app.sfx.playSwitch(); } }
        SSlider { app: page.app; icon: "󰔛"; title: "Duration"; value: page.wpDurFrac; valueText: page.durMs + " ms"; onMoved: (v) => { page.wpDurFrac = v; durSave.restart(); } }
        SChoice {
            app: page.app
            visible: page.wpFxIdx !== 0 && page.wpFxIdx !== 4; width: parent.width
            icon: "󰁔"; title: "Direction"
            options: page.wpFxIdx === 1 ? ["Random", "Horizontal", "Vertical"]
                   : page.wpFxIdx === 2 ? ["Random", "Center"]
                   : ["Random", "Left", "Right", "Top", "Bottom"]
            currentIndex: Math.min(page.wpDirIdxOpt, options.length - 1)
            onPicked: (i) => { const v = page.fxDirValues[i]; if (v) page.updateFx(page.fxDirKey, v); page.replayTransition(); page.app.sfx.playSwitch(); }
        }
    }
}
