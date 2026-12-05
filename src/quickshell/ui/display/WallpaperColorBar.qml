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

    // the blend: each colour sits at the middle of its part, the ends hold the first and last colour.
    // The stops are declared (not made in code) so they cannot be lost; room for up to 11 colours.
    function hexAt(i) { return colors.length > 0 ? colors[Math.max(0, Math.min(colors.length - 1, i))].hex : "transparent"; }
    function posAt(i) { return i < colors.length ? (i + 0.5) / count : 1; }
    Gradient {
        id: blend
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: bar.hexAt(0) }
        GradientStop { position: bar.posAt(0); color: bar.hexAt(0) }
        GradientStop { position: bar.posAt(1); color: bar.hexAt(1) }
        GradientStop { position: bar.posAt(2); color: bar.hexAt(2) }
        GradientStop { position: bar.posAt(3); color: bar.hexAt(3) }
        GradientStop { position: bar.posAt(4); color: bar.hexAt(4) }
        GradientStop { position: bar.posAt(5); color: bar.hexAt(5) }
        GradientStop { position: bar.posAt(6); color: bar.hexAt(6) }
        GradientStop { position: bar.posAt(7); color: bar.hexAt(7) }
        GradientStop { position: bar.posAt(8); color: bar.hexAt(8) }
        GradientStop { position: bar.posAt(9); color: bar.hexAt(9) }
        GradientStop { position: bar.posAt(10); color: bar.hexAt(10) }
        GradientStop { position: 1; color: bar.hexAt(bar.colors.length - 1) }
    }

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
