import QtQuick
import Quickshell.Widgets
import "../../"
import "../panel/pages" as Pages
import "../launcher" as Launcher
import "."

// What the Hub shows, in any night look. What it is and does is BlankPanel's (hub). A page drawn for these looks is
// 428 wide; the File page, Network and a module's own page (the one Edit module picks, behind the arrows) come as they
// are and need more room (`wide`).
Item {
    id: view
    property var hub
    property bool shown: true            // false: nothing is loaded
    property bool floating: false        // on the open sky: the arrows stand over the page, not in the window's corner
    readonly property var fileItem: file.item
    readonly property string at: hub.order[hub.page] || ""
    readonly property var drawn: ({ user: user, system: system, music: music, weather: weather, launcher: apps, wallpaper: walls, timer: timer, calculator: calc })
    readonly property var full: ({ user: "pages/UserPage.qml", system: "pages/SystemPage.qml", music: "pages/MusicHostPage.qml", weather: "pages/WeatherHostPage.qml", network: "pages/NetworkHostPage.qml" })
    property var asOwn: ({})             // modules shown as their own page for now
    readonly property bool own: !drawn[at] || asOwn[at] === true
    readonly property bool wide: hub.fileMode || own || Boolean(page.item && page.item.wide)
    function letGo() { hub.launcherTyping = false; hub.pageTyping = false; }
    onShownChanged: if (!shown) letGo()
    Connections { target: view.hub; function onVisibleChanged() { if (!view.hub.visible) view.asOwn = ({}); } }

    // the places and drives, which stand where the modules do in File mode
    readonly property var places: {
        const out = [{ name: "Home" }, { name: "Downloads" }, { name: "Pictures" }, { name: "Videos" }, { name: "Trash" }].map((x, i) => ({ name: x.name, icon: hub.filePlaces[i].glyph, path: hub.filePlaces[i].path }));
        for (let i = 0; i < hub.drives.count; i++) { const d = hub.drives.get(i); if (!d.leaving && d.mount !== "") out.push({ name: d.mount === "/" ? "This disk" : d.mount.split("/").pop(), icon: d.removable ? "\u{F0553}" : "\u{F02CA}", path: d.mount }); }
        return out;
    }
    readonly property int place: {
        let at = -1, best = -1;
        places.forEach((p, i) => { if ((hub.filePath === p.path || hub.filePath.startsWith(p.path === "/" ? "/" : p.path + "/")) && p.path.length > best) { at = i; best = p.path.length; } });
        return at;
    }

    // a page of this look
    Loader {
        id: page
        readonly property bool tall: Boolean(item && item.tall)
        x: tall ? -12 : 0; width: tall ? 452 : 428
        y: item && item.tall ? 56 : Math.max(40, (view.height - height) / 2 - 22)
        height: item && item.tall ? view.height - 116 : item ? item.implicitHeight : 0
        visible: !view.hub.fileMode && !view.own
        active: view.hub.built && view.shown && !view.own
        asynchronous: true
        sourceComponent: view.drawn[view.at] || null
        // a list fades out above the ridge
        layer.enabled: tall
        layer.effect: ShaderEffect {
            property var source
            property real head: 0
            property real foot: 70 / Math.max(1, height)
            fragmentShader: Night.shaders + "fade.frag.qsb"
        }
        readonly property bool on: view.hub.visible && view.shown && visible && view.hub.introContent > 0
        // pages change in place; what a page was doing stops with it
        onSourceComponentChanged: view.letGo()
    }
    // a module's own page, and the File page, drawn by the theme
    Item {
        id: guest
        x: 0; y: Math.max(66, (view.height - height) / 2 - 12)
        width: view.hub.s(565); height: view.hub.s(525)
        readonly property bool light: (0.2126 * ThemeBackend.base.r + 0.7152 * ThemeBackend.base.g + 0.0722 * ThemeBackend.base.b) > 0.5
        visible: view.hub.fileMode || view.own
        Rectangle { anchors.fill: parent; anchors.margins: view.hub.fileMode ? -8 : 0; radius: view.hub.fileMode ? 24 : 18; color: ThemeBackend.base; visible: guest.light }
        ClippingRectangle {
            anchors.fill: parent
            radius: 18
            color: "transparent"
            Loader {
                id: module
                anchors.fill: parent
                asynchronous: true
                active: view.hub.built && view.shown && view.own && !view.hub.fileMode && view.full[view.at] !== undefined
                source: active ? Qt.resolvedUrl("../panel/" + view.full[view.at]) : ""
                opacity: status === Loader.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 280 } }
                onLoaded: {
                    if ("panel" in item) item.panel = view.hub;
                    if ("screenName" in item) item.screenName = Qt.binding(() => view.hub.screenName);
                    if ("active" in item) item.active = Qt.binding(() => view.hub.visible && !view.hub.fileMode);
                }
            }
        }
        Loader {
            id: file
            anchors.fill: parent
            asynchronous: true
            active: view.shown && (view.hub.fileMode || view.hub.fileT > 0)
            visible: view.hub.fileMode
            opacity: view.hub.fileT
            onActiveChanged: if (active) setSource(Qt.resolvedUrl("../panel/FilePage.qml"), { panel: view.hub })
            onLoaded: {
                item.active = Qt.binding(() => view.hub.visible && view.hub.fileMode);
                if (view.hub.fileMode) item.forceActiveFocus();
            }
        }
    }
    // where the File page is
    Flickable {
        visible: view.hub.fileMode
        x: -8; y: guest.y - 52; width: guest.width; height: 40
        contentWidth: crumbs.width; contentX: Math.max(0, contentWidth - width)
        clip: true; boundsBehavior: Flickable.StopAtBounds
        Row {
            id: crumbs
            Repeater {
                model: view.hub.crumbs
                NightButton { required property string label; required property string path; required property int index; hug: 9; text: (index > 0 ? "/  " : "") + label; on: false; onClicked: view.hub.fileGo(path) }
            }
        }
    }
    // the module's own page instead, or back
    NightButton {
        visible: !view.hub.fileMode && view.drawn[view.at] !== undefined && view.full[view.at] !== undefined && PanelLayout.style(view.at) !== "horizon"
        x: view.floating ? (view.wide ? guest.width : 428) - 44 : view.width - 66
        y: view.floating ? Math.max(8, (view.own ? guest.y : page.y) - 54) : 16
        width: 44; height: 44
        icon: view.own ? "󰁄" : "󰁌"
        onClicked: { const n = Object.assign({}, view.asOwn); n[view.at] = !view.own; view.asOwn = n; Sounds.playSfx("reusables/iconbutton/click.wav"); }
    }

    Component { id: user; HorizonUser { hub: view.hub; active: page.on } }
    Component { id: system; HorizonSystem { hub: view.hub; active: page.on } }
    Component { id: music; HorizonMusic { hub: view.hub; active: page.on } }
    Component { id: weather; HorizonWeather { hub: view.hub; active: page.on } }
    Component { id: timer; HorizonTimer { hub: view.hub; active: page.on } }
    Component {
        id: apps
        Launcher.LauncherContent {
            readonly property bool tall: true
            night: true
            autoFocus: false
            active: page.on
            onSearchFocusedChanged: view.hub.launcherTyping = searchFocused
            onCloseRequested: view.hub.closePanel()
        }
    }
    Component {
        id: walls
        Pages.WallpaperPage {
            readonly property bool tall: true
            panel: view.hub
            night: true
            active: page.on
        }
    }
    Component {
        id: calc
        Item {
            readonly property bool wide: Boolean(pad.item && (pad.item.advanced || pad.item.converter))
            implicitHeight: wide ? view.hub.s(500) : 560
            Rectangle { anchors.fill: pad; anchors.margins: -8; radius: 24; color: ThemeBackend.base; visible: parent.wide && guest.light }
            Loader {
                id: pad
                property var scaleFunc: v => view.hub.s(v) * (parent.wide ? (item && item.converter ? 1.1 : 0.95) : 1)
                property string activeEdge: "left"
                property bool isCurrentTarget: page.on
                width: parent.wide ? view.hub.s(551) : 428
                height: parent.height
                source: Qt.resolvedUrl("../quickactions/actions/Calculator.qml")
                onLoaded: item.night = true
            }
        }
    }
}
