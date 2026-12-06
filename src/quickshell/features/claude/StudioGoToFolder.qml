import QtQuick
import "StudioTheme.js" as Th

// "Go to folder" box at the bottom of the Claude panel's left pane (logic: StudioFolderNav.qml).
// Type a folder name: folders with a close name show in a layer above the box; Enter or a click goes there.
// A path (~/x/y, /x/y) works too. Up/Down pick, Esc clears and gives the keys back to the terminal.
Rectangle {
    id: box
    property string agent: "claude"         // "claude" | "antigravity": colours and names (StudioTheme.js)

    required property var nav
    required property var store
    property int sel: 0
    readonly property var list: nav.suggestions
    readonly property bool listOpen: input.activeFocus && list.length > 0

    onListChanged: sel = 0
    implicitHeight: 112
    radius: 10
    color: Th.c(box.agent, "#0F0C0B")
    border.width: 1
    border.color: input.activeFocus ? Th.c(box.agent, "#55E2774A") : Th.c(box.agent, "#22FFFFFF")

    function focusInput() { input.forceActiveFocus(); }
    function pick(i) {
        if (i >= 0 && i < list.length) box.nav.go(list[i].path);
        else box.nav.submit(input.text);
    }

    // ---- header: title + Auto cd switch ----
    Text {
        x: 12; y: 10
        text: "Go to folder"
        font.family: "Google Sans"; font.pixelSize: 13; font.weight: Font.Medium
        color: Th.c(box.agent, "#FAF4EC")
    }
    Row {
        anchors.right: parent.right; anchors.rightMargin: 12; y: 11
        spacing: 6
        Text {
            text: "Auto cd"
            font.family: "Google Sans"; font.pixelSize: 11
            color: box.store.autoCd ? Th.c(box.agent, "#FFAA7A") : Th.c(box.agent, "#8E8379")
            anchors.verticalCenter: parent.verticalCenter
        }
        Rectangle {
            width: 26; height: 14; radius: 7
            anchors.verticalCenter: parent.verticalCenter
            color: box.store.autoCd ? Th.c(box.agent, "#E2774A") : Th.c(box.agent, "#2E2825")
            Behavior on color { ColorAnimation { duration: 160 } }
            Rectangle {
                width: 10; height: 10; radius: 5; y: 2
                x: box.store.autoCd ? 14 : 2
                color: Th.c(box.agent, "#FAF4EC")
                Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            }
        }
    }
    MouseArea {
        anchors.right: parent.right; y: 4
        width: 92; height: 26
        cursorShape: Qt.PointingHandCursor
        onClicked: box.nav.setAutoCd(!box.store.autoCd)
    }

    // ---- where the session is (and where the next one will be) ----
    Row {
        x: 12; y: 34
        width: parent.width - 24
        spacing: 6
        Text { text: "󰉋"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; color: Th.c(box.agent, "#C98A64") }
        Text {
            width: parent.width - 20
            text: box.nav.pendingCwd !== ""
                ? box.store.shortPath(box.store.cwd) + "  →  " + box.store.shortPath(box.nav.pendingCwd)
                : box.store.shortPath(box.store.cwd)
            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
            color: Th.c(box.agent, "#D6CDC3")
            elide: Text.ElideMiddle
        }
    }
    Text {
        x: 12; y: 49
        visible: box.nav.pendingCwd !== "" || box.nav.notFound
        text: box.nav.notFound ? "No such folder" : "Next session · " + Th.name(box.agent) + " is working"
        font.family: "Google Sans"; font.pixelSize: 10
        color: box.nav.notFound ? Th.c(box.agent, "#E57C74") : Th.c(box.agent, "#FFAA7A")
    }

    // ---- the field ----
    Rectangle {
        id: field
        x: 12; y: 64
        width: parent.width - 24; height: 36; radius: 9
        color: Th.c(box.agent, "#0A0807")
        border.width: 1
        border.color: input.activeFocus ? Th.c(box.agent, "#88E2774A") : Th.c(box.agent, "#33E2774A")
        Text {
            id: prompt
            x: 11; anchors.verticalCenter: parent.verticalCenter
            text: "cd"
            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; font.weight: Font.Bold
            color: Th.c(box.agent, "#E2774A")
        }
        TextInput {
            id: input
            x: 36; width: parent.width - 46
            anchors.verticalCenter: parent.verticalCenter
            font.family: "Google Sans"; font.pixelSize: 13
            color: Th.c(box.agent, "#FAF4EC")
            selectionColor: Th.c(box.agent, "#66E2774A")
            clip: true
            onTextChanged: box.nav.query = text
            onActiveFocusChanged: if (activeFocus) box.nav.loadDirs()
            Keys.onUpPressed: box.sel = Math.max(0, box.sel - 1)
            Keys.onDownPressed: box.sel = Math.min(box.list.length - 1, box.sel + 1)
            Keys.onReturnPressed: box.pick(box.list.length ? box.sel : -1)
            Keys.onEnterPressed: box.pick(box.list.length ? box.sel : -1)
            Keys.onEscapePressed: { text = ""; if (box.nav.terminal) box.nav.terminal.focusTerminal(); }
            Connections {
                target: box.nav
                function onQueryChanged() { if (box.nav.query === "" && input.text !== "") input.text = ""; }
            }
            Text {
                visible: input.text === ""
                anchors.verticalCenter: parent.verticalCenter
                text: "type a folder name…"
                font: input.font
                color: Th.c(box.agent, "#6E645C")
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onClicked: input.forceActiveFocus()
        }
    }

    // ---- the layer of close folders, above the box ----
    Rectangle {
        id: layer
        visible: box.listOpen
        width: parent.width
        height: listCol.implicitHeight + 12
        y: -height - 8
        radius: 10
        color: Th.c(box.agent, "#16120F")
        border.width: 1
        border.color: Th.c(box.agent, "#3AE2774A")
        opacity: box.listOpen ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }
        Column {
            id: listCol
            x: 6; y: 6
            width: parent.width - 12
            Repeater {
                model: box.list
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    width: listCol.width; height: 38; radius: 7
                    color: index === box.sel ? Th.c(box.agent, "#26E2774A") : (rowMa.containsMouse ? Th.c(box.agent, "#12FFFFFF") : "transparent")
                    Text {
                        x: 10; y: 5
                        text: "󰉋"
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12
                        color: row.index === box.sel ? Th.c(box.agent, "#FFAA7A") : Th.c(box.agent, "#C98A64")
                    }
                    Text {
                        x: 30; y: 3; width: parent.width - 40
                        text: row.modelData.name
                        font.family: "Google Sans"; font.pixelSize: 13
                        color: Th.c(box.agent, "#FAF4EC")
                        elide: Text.ElideRight
                    }
                    Text {
                        x: 30; y: 20; width: parent.width - 40
                        text: row.modelData.parent
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
                        color: Th.c(box.agent, "#8E8379")
                        elide: Text.ElideMiddle
                    }
                    MouseArea {
                        id: rowMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: box.pick(row.index)
                    }
                }
            }
        }
    }
}
