import QtQuick
import Quickshell
import "../../"
import "."

// The launcher in the night looks: one large line to type in, Applications as a constellation (NightConstellation),
// Files as a list, Emojis as a grid. `host` is LauncherContent, which searches and opens.
Item {
    id: root
    property var host
    property var apps
    property var emoji
    readonly property bool typing: field.activeFocus
    readonly property bool isApps: host.currentTabIndex === 0
    readonly property bool faces: host.currentTabIndex === 2
    property int at: 0
    function find() {
        at = 0;
        if (faces) host.filterEmojis(field.text);
        else if (host.currentTabIndex === 1) host.filterFiles(field.text);
        else host.filterApps(field.text);
    }
    function move(d) {
        if (isApps) { stars.stepSelection(d); return; }
        const n = faces ? emoji.count : apps.count;
        if (n <= 0) return;
        at = Math.max(0, Math.min(n - 1, at + d));
        if (faces) grid.positionViewAtIndex(at, GridView.Contain);
        else list.positionViewAtIndex(at, ListView.Contain);
    }
    function go(i) {
        if (faces) host.activateEmoji(i);
        else host.activateIndex(i);
    }
    function iconOf(m) {
        const ic = m.icon || "";
        if (m.fontIcon || ic === "") return "";
        if (/^(file|image|https?):/.test(ic)) return ic;
        if (ic[0] === "/") return "file://" + ic;
        const base = ic.replace(/\.(png|svg|xpm|ico)$/i, ""), p = Quickshell.iconPath(ic, true) || Quickshell.iconPath(base, true);
        return p ? (p[0] === "/" ? "file://" + p : p) : "";
    }

    Connections {
        target: root.host
        function onActiveChanged() {
            if (root.host.active) {
                if (field.text !== "") field.text = "";
                root.at = 0;
                stars.resetPage();
            } else {
                field.focus = false;
            }
        }
        function onCurrentTabIndexChanged() { Qt.callLater(root.find); }
    }

    TextInput {
        id: field
        width: parent.width - (field.text !== "" ? 40 : 0); height: 64
        verticalAlignment: TextInput.AlignVCenter
        font.family: Night.font; font.pixelSize: 36; font.weight: Font.Medium; font.letterSpacing: -0.7
        color: Night.text; selectionColor: Qt.alpha(Night.accent, 0.4); selectedTextColor: Night.text
        clip: true
        selectByMouse: true
        onTextEdited: root.find()
        Keys.onDownPressed: root.move(root.faces ? 7 : 1)
        Keys.onUpPressed: root.move(root.faces ? -7 : -1)
        Keys.onLeftPressed: (e) => { if (field.text === "" && (root.faces || root.isApps)) root.move(-1); else e.accepted = false; }
        Keys.onRightPressed: (e) => { if (field.text === "" && (root.faces || root.isApps)) root.move(1); else e.accepted = false; }
        Keys.onTabPressed: root.host.currentTabIndex = (root.host.currentTabIndex + 1) % 3
        Keys.onBacktabPressed: root.host.currentTabIndex = (root.host.currentTabIndex + 2) % 3
        Keys.onReturnPressed: if (root.isApps) stars.launchCurrent(); else root.go(root.at)
        Keys.onEnterPressed: if (root.isApps) stars.launchCurrent(); else root.go(root.at)
        Keys.onEscapePressed: {
            if (field.text !== "") { field.text = ""; root.find(); }
            else root.host.closeLauncher();
        }
        HoverHandler { cursorShape: Qt.IBeamCursor }
        NightText {
            anchors.fill: parent; verticalAlignment: Text.AlignVCenter
            visible: field.text === ""
            text: ["Open anything", "Find a file", "Find an emoji"][root.host.currentTabIndex]
            font.pixelSize: 36; weight: Font.Medium; font.letterSpacing: -0.7; color: Night.dim
        }
    }
    NightButton {
        visible: field.text !== ""
        anchors.right: parent.right; y: 12
        width: 40; height: 40
        icon: "󰅖"
        onClicked: { field.text = ""; root.find(); field.forceActiveFocus(); }
    }
    Rectangle { y: 68; width: parent.width; height: 1; color: field.activeFocus ? Night.accent : Night.hair; Behavior on color { ColorAnimation { duration: 200 } } }
    NightPageTabs {
        y: 74
        names: [root.host.tabAppsTitle, root.host.tabFilesTitle, root.host.tabEmojisTitle]
        current: root.host.currentTabIndex
        onPicked: (i) => root.host.currentTabIndex = i
    }

    NightConstellation {
        id: stars
        y: 122
        visible: root.isApps
        active: root.isApps && root.host.active
        apps: root.apps
        query: field.text
        onPicked: (idx) => root.go(idx)
        onFocusField: field.forceActiveFocus()
    }

    ListView {
        id: list
        visible: root.host.currentTabIndex === 1
        x: -12; y: 124; width: parent.width + 24; height: parent.height - y
        clip: true
        model: visible ? root.apps : null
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
        y: 126; width: parent.width; height: parent.height - y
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
