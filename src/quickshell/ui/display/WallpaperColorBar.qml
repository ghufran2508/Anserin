import QtQuick
import "../../"

// The left panel's Wallpaper page colour choice: Select Wallpaper's colour groups as one bar, each colour blending
// into the next. A click on a colour's part sends picked(name); a light frame sits on the current colour and slides
// when it changes. Same inputs as WallpaperColorRow (`colors` { name, hex }, `current`, `active`, `scaler`).
Item {
    id: bar
    readonly property var groups: [
        { name: "Red", hex: "#FF4500" }, { name: "Orange", hex: "#FFA500" }, { name: "Yellow", hex: "#FFD700" },
        { name: "Green", hex: "#32CD32" }, { name: "Blue", hex: "#1E90FF" }, { name: "Purple", hex: "#8A2BE2" },
        { name: "Pink", hex: "#FF69B4" }, { name: "Brown", hex: "#8B5A2B" }, { name: "Black", hex: "#181818" },
        { name: "Gray", hex: "#A9A9A9" }, { name: "White", hex: "#F0F0F0" }
    ]
    property var colors: groups
    property string current: ""
    property bool active: true
    property var scaler: function(v) { return v; }
    signal picked(string name)

    readonly property real cell: scaler(34)
    readonly property int count: Math.max(1, colors.length)
    readonly property real segW: width / count
    readonly property real cornerR: Math.min(ThemeBackend.borderRadius, height / 2)
    readonly property int currentIdx: colors.findIndex(c => c.name === current)
    readonly property int hoverIdx: hover.hovered && active ? Math.max(0, Math.min(count - 1, Math.floor(hover.point.position.x / segW))) : -1
    height: cell

    // the blend: each colour sits at the middle of its part, the ends hold the first and last colour
    Gradient { id: blend; orientation: Gradient.Horizontal }
    Component { id: stopComp; GradientStop {} }
    function rebuild() {
        const old = blend.stops;
        const stops = [];
        for (let i = 0; i < colors.length; i++)
            stops.push(stopComp.createObject(blend, { position: (i + 0.5) / colors.length, color: colors[i].hex }));
        if (colors.length > 0) {
            stops.unshift(stopComp.createObject(blend, { position: 0, color: colors[0].hex }));
            stops.push(stopComp.createObject(blend, { position: 1, color: colors[colors.length - 1].hex }));
        }
        blend.stops = stops;
        for (let i = 0; i < old.length; i++) old[i].destroy();
    }
    onColorsChanged: rebuild()
    Component.onCompleted: rebuild()

    Rectangle {
        anchors.fill: parent
        radius: bar.cornerR
        gradient: blend
        border.color: ThemeBackend.surface1
        border.width: 1
    }

    // the colour under the mouse
    Rectangle {
        x: Math.max(0, bar.hoverIdx) * bar.segW
        width: bar.segW; height: bar.height
        radius: bar.cornerR
        color: "transparent"
        border.color: Qt.alpha(ThemeBackend.text, 0.45)
        border.width: 1
        opacity: bar.hoverIdx >= 0 && bar.hoverIdx !== bar.currentIdx ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
    }

    // the current colour
    Rectangle {
        objectName: "wallpaper-color-current"
        x: Math.max(0, bar.currentIdx) * bar.segW
        width: bar.segW; height: bar.height
        radius: bar.cornerR
        color: Qt.rgba(1, 1, 1, 0.12)
        border.color: ThemeBackend.text
        border.width: bar.scaler(1.5)
        opacity: bar.currentIdx >= 0 ? 1 : 0
        Behavior on x { NumberAnimation { duration: 280; easing.type: Easing.OutQuint } }
        Behavior on opacity { NumberAnimation { duration: 200 } }
    }

    HoverHandler { id: hover; cursorShape: bar.active ? Qt.PointingHandCursor : Qt.ArrowCursor }
    TapHandler {
        enabled: bar.active
        onTapped: (ev) => {
            const i = Math.max(0, Math.min(bar.count - 1, Math.floor(ev.position.x / bar.segW)));
            if (bar.colors[i]) bar.picked(bar.colors[i].name);
        }
    }
}
