import QtQuick
import Quickshell
import "../../"
import "."

// The launcher in the night looks: one large line to type in, what it finds below. `host` is LauncherContent, which
// searches and opens (apps and emoji are its two models).
Item {
    id: root
    property var host
    property var apps
    property var emoji
    readonly property bool typing: field.activeFocus
    readonly property bool faces: host.currentTabIndex === 2
    property int at: 0
    function find() { at = 0; if (faces) host.filterEmojis(field.text); else if (host.currentTabIndex === 1) host.filterFiles(field.text); else host.filterApps(field.text); }
    function move(d) { const n = faces ? emoji.count : apps.count; at = Math.max(0, Math.min(n - 1, at + d)); if (faces) grid.positionViewAtIndex(at, GridView.Contain); else list.positionViewAtIndex(at, ListView.Contain); }
    function go(i) { if (faces) host.activateEmoji(i); else host.activateIndex(i); }
    function iconOf(m) {
        const ic = m.icon || "";
        if (m.fontIcon || ic === "") return "";
        if (/^(file|image|https?):/.test(ic)) return ic;
        if (ic[0] === "/") return "file://" + ic;
        const base = ic.replace(/\.(png|svg|xpm|ico)$/i, ""), p = Quickshell.iconPath(ic, true) || Quickshell.iconPath(base, true);
        return p ? (p[0] === "/" ? "file://" + p : p) : "image://icon/" + base;
    }

    TextInput {
        id: field
        width: parent.width; height: 64
        verticalAlignment: TextInput.AlignVCenter
        font.family: Night.font; font.pixelSize: 36; font.weight: Font.Medium; font.letterSpacing: -0.7
        color: Night.text; selectionColor: Qt.alpha(Night.accent, 0.4); selectedTextColor: Night.text
        clip: true
        selectByMouse: true
        onTextEdited: root.find()
        Keys.onDownPressed: root.move(root.faces ? 7 : 1)
        Keys.onUpPressed: root.move(root.faces ? -7 : -1)
        Keys.onLeftPressed: (e) => { if (root.faces) root.move(-1); else e.accepted = false; }
        Keys.onRightPressed: (e) => { if (root.faces) root.move(1); else e.accepted = false; }
        Keys.onTabPressed: root.host.currentTabIndex = (root.host.currentTabIndex + 1) % 3
        Keys.onBacktabPressed: root.host.currentTabIndex = (root.host.currentTabIndex + 2) % 3
        Keys.onReturnPressed: root.go(root.at)
        Keys.onEnterPressed: root.go(root.at)
        Keys.onEscapePressed: root.host.closeLauncher()
        HoverHandler { cursorShape: Qt.IBeamCursor }
        NightText {
            anchors.fill: parent; verticalAlignment: Text.AlignVCenter
            visible: field.text === ""
            text: ["Open anything", "Find a file", "Find an emoji"][root.host.currentTabIndex]
            font.pixelSize: 36; weight: Font.Medium; font.letterSpacing: -0.7; color: Night.dim
        }
    }
    Rectangle { y: 68; width: parent.width; height: 1; color: field.activeFocus ? Night.accent : Night.hair; Behavior on color { ColorAnimation { duration: 200 } } }
    Row {
        y: 80; x: -13; spacing: 4
        Repeater {
            model: [root.host.tabAppsTitle, root.host.tabFilesTitle, root.host.tabEmojisTitle]
            NightButton { required property string modelData; required property int index; text: modelData; on: index === root.host.currentTabIndex; onClicked: root.host.currentTabIndex = index }
        }
    }
    Connections { target: root.host; function onCurrentTabIndexChanged() { Qt.callLater(root.find); } }

    ListView {
        id: list
        visible: !root.faces
        x: -12; y: 128; width: parent.width + 24; height: parent.height - y
        clip: true
        model: root.faces ? null : root.apps
        boundsBehavior: Flickable.StopAtBounds
        reuseItems: true
        bottomMargin: 70
        delegate: Item {
            id: row
            required property int index
            required property var model
            width: list.width; height: 62
            Rectangle { anchors.fill: parent; anchors.bottomMargin: 4; radius: 14; color: Qt.rgba(1, 1, 1, rowArea.containsMouse ? 0.07 : field.activeFocus && row.index === root.at ? 0.10 : 0); Behavior on color { ColorAnimation { duration: 150 } } }
            Image { id: pic; x: 12; y: 9; width: 40; height: 40; source: root.iconOf(row.model); sourceSize: Qt.size(80, 80); fillMode: Image.PreserveAspectFit; mipmap: true; asynchronous: true }
            NightIcon { visible: pic.status !== Image.Ready && pic.status !== Image.Loading; x: 12; y: 9; width: 40; height: 40; text: row.model.fontIcon || "󰵆"; font.pixelSize: 26; color: Night.accent }
            NightText { id: name; x: 68; y: 0; height: 58; width: Math.min(implicitWidth, (list.width - 92) * 0.62); verticalAlignment: Text.AlignVCenter; text: row.model.name || ""; font.pixelSize: 16; weight: Font.Medium }
            NightText { anchors.right: parent.right; anchors.rightMargin: 14; height: 58; width: Math.max(0, parent.width - 82 - name.width - 14); horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; text: row.model.description || ""; font.pixelSize: 13; color: Night.sub }
            MouseArea { id: rowArea; anchors.fill: parent; anchors.bottomMargin: 4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.go(row.index) }
        }
    }
    GridView {
        id: grid
        visible: root.faces
        y: 132; width: parent.width; height: parent.height - y
        clip: true
        cellWidth: width / 7; cellHeight: cellWidth
        model: root.faces ? root.emoji : null
        boundsBehavior: Flickable.StopAtBounds
        delegate: Item {
            id: face
            required property int index
            required property var model
            width: grid.cellWidth; height: grid.cellHeight
            Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 14; color: Qt.rgba(1, 1, 1, faceArea.containsMouse ? 0.08 : field.activeFocus && face.index === root.at ? 0.12 : 0) }
            Text { anchors.centerIn: parent; text: face.model.emoji || ""; font.pixelSize: 27 }
            MouseArea { id: faceArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.go(face.index) }
        }
    }
}
