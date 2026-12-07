import QtQuick
import Quickshell.Widgets
import "../../"
import "../panel" as Panel
import "../controlcenter" as Control
import "."

// Edit panel's picture of one look: the look itself on the user's own wallpaper, small. The owners below stand in for
// BlankPanel and ControlCenter; LookEditor lays a MouseArea over it, so nothing in here can be pressed.
ClippingRectangle {
    id: root
    property string panel: "hub"
    property string look: "default"
    property size full: Qt.size(1600, 900)   // the screen
    property bool live: true                 // in front: the sky moves
    readonly property string picture: {
        Wallpaper.screenWallpaperPaths;
        const p = String(Wallpaper.getWallpaperPath(Night.editScreen) || Wallpaper.getWallpaperPath("")).replace(/^file:\/\//, "");
        return p === "" || /\.(mp4|mkv|mov|webm)$/i.test(p) ? "" : "file://" + p;
    }
    color: ThemeBackend.crust

    Image { anchors.fill: parent; source: root.picture; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 1280 }
    Item {
        width: root.full.width; height: root.full.height
        scale: root.width / Math.max(1, width)
        transformOrigin: Item.TopLeft
        Loader {
            readonly property bool own: root.look === "default"
            readonly property bool hub: root.panel === "hub"
            width: own ? Scaler.s(hub ? 717 : 540) : !hub && root.look === "horizon" ? 720 : Night.wide(root.look, parent.width)
            height: own ? Math.min(parent.height, Scaler.s(hub ? 693 : 824)) : parent.height
            x: hub ? 0 : parent.width - width
            y: (parent.height - height) / 2
            asynchronous: true
            opacity: status === Loader.Ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 250 } }
            sourceComponent: (hub ? { default: hubDefault, horizon: hubHorizon, goose: hubGoose, planet: hubPlanet } : { default: controlDefault, horizon: controlHorizon, fox: controlFox, moon: controlMoon })[root.look]
        }
        // the workspaces, where the Hub keeps them
        Column {
            visible: root.panel === "hub"
            x: 14; anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Repeater {
                model: 8
                Rectangle { required property int index; width: 16; height: index === 0 ? 36 : 16; radius: 8; color: index === 0 ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.text, 0.14) }
            }
        }
    }

    Component { id: hubDefault; Panel.HubDefaultView { root: hubOwner } }
    Component { id: hubHorizon; HubHorizon { hub: hubOwner } }
    Component { id: hubGoose; HubGoose { hub: hubOwner } }
    Component { id: hubPlanet; HubPlanet { hub: hubOwner } }
    Component { id: controlDefault; Control.ControlDefaultView { ctrl: controlOwner; actions: noActions } }
    Component { id: controlHorizon; ControlHorizon { ctrl: controlOwner; actions: noActions } }
    Component { id: controlFox; ControlFox { ctrl: controlOwner; actions: noActions } }
    Component { id: controlMoon; ControlMoon { ctrl: controlOwner; actions: noActions } }

    Item {
        id: hubOwner
        visible: root.live
        function s(v) { return Scaler.s(v); }
        readonly property bool darkMode: !ThemeBackend.isLightTheme
        readonly property color cAccent: ThemeBackend.mauve
        readonly property color cAccent2: ThemeBackend.peach
        readonly property color cOnAccent: 0.2126 * cAccent.r + 0.7152 * cAccent.g + 0.0722 * cAccent.b > 0.52 ? "#0b0e14" : "#ffffff"
        readonly property real introContent: 1
        readonly property real contentShown: 1
        readonly property bool awaitingUnfold: false
        readonly property bool built: true
        // the User page: the lightest one, and the same in every look
        readonly property var order: PanelLayout.order.indexOf("user") >= 0 ? PanelLayout.order : ["user"].concat(PanelLayout.order)
        readonly property int page: order.indexOf("user")
        readonly property real pagePos: page
        readonly property int prevPage: page
        readonly property bool pageSliding: false
        readonly property bool pagesShown: true
        readonly property var visitedPages: ({})
        readonly property string screenName: Night.editScreen
        readonly property bool fileMode: false
        readonly property real fileT: 0
        readonly property string filePath: ""
        readonly property var filePlaces: [0, 1, 2, 3, 4].map(() => ({ glyph: "", path: "-" }))
        readonly property var crumbs: noList
        readonly property var drives: noList
        property bool launcherTyping: false
        property bool pageTyping: false
        function pageOf(id) { return order.indexOf(id); }
        function devIndexOfMount(p) { return -1; }
        ListModel { id: noList }
    }
    Item {
        id: controlOwner
        visible: root.live
        function s(v) { return Scaler.s(v); }
        readonly property string page: "overview"
        property string requestedSettings: ""
        readonly property bool levelsActive: false
        readonly property bool darkMode: !ThemeBackend.isLightTheme
        readonly property color cAccent: hubOwner.cAccent
        readonly property color cAccent2: hubOwner.cAccent2
        readonly property color cOnAccent: hubOwner.cOnAccent
        readonly property real introContent: 1
        readonly property real introStar: 1
        readonly property real introTop: 1
        readonly property real introSliders: 1
        readonly property real introQuickActions: 1
        readonly property real introNotifs: 1
        readonly property real pageFade: 1
        readonly property real slideDistance: 0
        readonly property real rowSlideDistance: 0
        readonly property real boxRadius: Math.min(ThemeBackend.borderRadius, s(20))
        readonly property real cardRadius: Math.min(ThemeBackend.borderRadius, s(14))
        readonly property var speaker: Audio.defaultSink ? Audio.defaultSink.audio : null
        readonly property var mic: Audio.defaultSource ? Audio.defaultSource.audio : null
        property real volLevel: speaker ? Math.round(speaker.volume * 100) : 0
        property real micLevel: mic ? Math.round(mic.volume * 100) : 0
        property real briLevel: OsdController.brightnessInitialized ? OsdController.sysBrightness : 60
        readonly property bool sysMuted: Boolean(speaker && speaker.muted)
        readonly property bool sysMicMuted: Boolean(mic && mic.muted)
        readonly property bool wifiRadioEnabled: true
        readonly property bool btRadioEnabled: true
        readonly property bool airplaneOn: false
        readonly property bool isRecording: false
        readonly property string recTimeText: ""
    }
    Control.ControlActions { id: noActions; ctrl: controlOwner }
}
