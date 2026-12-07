import QtQuick
import "../../"
import "."

// One shortcut of the Keybind page: `src` is the KeybindTile, which records the keys and takes the clicks.
NightRow {
    id: root
    property var parts: []
    readonly property bool mine: src.editable && src.kind !== "info"
    used: side.width + (back.visible ? back.width + 4 : 0)
    NightText {
        id: side
        anchors.right: back.visible ? back.left : parent.right; anchors.rightMargin: back.visible ? 4 : 0
        height: 50; width: Math.min(implicitWidth, root.width * 0.6)
        horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
        text: root.src.listening && root.parts.length === 0 ? "Press the new keys, Esc cancels" : root.parts.map(k => k.length > 1 ? k[0] + k.slice(1).toLowerCase() : k).join(" + ")
        color: root.src.listening ? Night.accent : !root.mine ? Night.dim : over.hovered ? Night.accent : Night.sub
        Behavior on color { ColorAnimation { duration: 200 } }
    }
    NightButton {
        id: back
        visible: root.src.changed && root.mine && !root.src.listening
        anchors.right: parent.right; anchors.rightMargin: -8; y: 6; hug: 9
        icon: "󰑓"
        onClicked: { root.src.stop(); if (root.src.store) root.src.store.resetKeys(root.src.kind, root.src.bindId, root.src.title); }
    }
    HoverHandler { id: over }
}
