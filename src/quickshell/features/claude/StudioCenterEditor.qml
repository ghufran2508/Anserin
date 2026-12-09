pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "StudioTheme.js" as Th

// Center Workspace shared across VS Code Studio concepts:
// - StudioTabBar: [ >_ Terminal ] [ OpenedFile.qml × ] [ + ]
// - Content slot: the sessions' real terminals (StudioTerminals)
//   OR line-numbered VS Code File/Diff Preview showing exact path & what Claude wrote.
Rectangle {
    id: center
    property string agent: "claude"         // "claude" | "antigravity": colours and names (StudioTheme.js)

    property bool agentRunning: false
    property bool cursorActive: true
    property string cliVersion: ""
    property string currentDir: "~"
    property string statusToast: ""
    required property var store
    property var nav: null             // StudioFolderNav
    property bool terminalAutoStart: false
    readonly property alias terminal: terminals.current
    property var openTabs: []          // array of file objects from StudioMockData
    property string activeTabId: "terminal" // "terminal" | <file.id>

    signal selectTab(string tabId)
    signal closeTab(string tabId)
    signal foldRequested()

    function showTerminal() {
        center.selectTab("terminal");
        Qt.callLater(() => { if (center.terminal) center.terminal.focusTerminal(); });
    }

    readonly property var activeFile: {
        if (activeTabId === "terminal") return null;
        for (let i = 0; i < openTabs.length; i++) {
            if (openTabs[i].id === activeTabId) return openTabs[i];
        }
        return null;
    }

    radius: 16
    color: Th.c(center.agent, "#0C0A09")
    border.color: Th.c(center.agent, "#44E2774A")
    border.width: 1
    clip: true

    // Subtle warm top glow
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 96
        gradient: Gradient {
            GradientStop { position: 0.0; color: Th.c(center.agent, "#1CE2774A") }
            GradientStop { position: 1.0; color: Th.c(center.agent, "#00E2774A") }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        StudioTabBar {
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            agent: center.agent
            store: center.store
            openTabs: center.openTabs
            activeTabId: center.activeTabId
            onSessionSelected: function(key) { center.store.tabs.select(key); center.showTerminal(); }
            onSessionClosed: function(key) { center.store.tabs.close(key); center.showTerminal(); }
            onSessionAdded: { center.store.tabs.add(center.store.cwd); center.showTerminal(); }
            onSelectTab: function(id) { center.selectTab(id) }
            onCloseTab: function(id) { center.closeTab(id) }
            onFoldRequested: center.foldRequested()
        }

        // TAB BODY
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            // VIEW 1: the sessions' terminals (kept alive while a file tab is shown, so no session ever stops)
            StudioTerminals {
                id: terminals
                anchors.fill: parent
                visible: center.activeFile === null
                agent: center.agent
                store: center.store
                nav: center.nav
                autoStart: center.terminalAutoStart
            }

            // VIEW 2: VS Code File / Diff Preview (shows exact path & what Claude edited)
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12
                visible: center.activeFile !== null

                // File Breadcrumb & Summary Bar
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 46
                    radius: 10
                    color: Th.c(center.agent, "#13100E")
                    border.width: 1
                    border.color: Th.c(center.agent, "#22FFFFFF")

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 10

                        Column {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                width: parent.width
                                text: center.activeFile ? center.activeFile.path : ""
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                color: Th.c(center.agent, "#F2A87C")
                                elide: Text.ElideMiddle
                            }
                            Text {
                                width: parent.width
                                text: center.activeFile ? center.activeFile.summary : ""
                                font.family: "Google Sans"
                                font.pixelSize: 11
                                color: Th.c(center.agent, "#9C9084")
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: backTermLbl.implicitWidth + 18
                            Layout.preferredHeight: 26
                            radius: 8
                            color: backTermMa.containsMouse ? Th.c(center.agent, "#28E2774A") : Th.c(center.agent, "#14FFFFFF")
                            border.width: 1
                            border.color: backTermMa.containsMouse ? Th.c(center.agent, "#68E2774A") : Th.c(center.agent, "#22FFFFFF")
                            Text {
                                id: backTermLbl
                                anchors.centerIn: parent
                                text: "Back to Terminal"
                                font.family: "Google Sans"
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: Th.c(center.agent, "#EFE6DC")
                            }
                            MouseArea {
                                id: backTermMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: center.selectTab("terminal")
                            }
                        }
                    }
                }

                // Line-numbered Diff / Code Viewer
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 12
                    color: Th.c(center.agent, "#090706")
                    border.width: 1
                    border.color: Th.c(center.agent, "#1BFFFFFF")
                    clip: true

                    Flickable {
                        anchors.fill: parent
                        anchors.margins: 10
                        contentHeight: codeCol.implicitHeight
                        clip: true

                        Column {
                            id: codeCol
                            width: parent.width
                            spacing: 3

                            Repeater {
                                model: center.activeFile ? center.activeFile.lines : []
                                delegate: Rectangle {
                                    id: lineRow
                                    required property var modelData
                                    width: codeCol.width
                                    height: 24
                                    radius: 4
                                    color: {
                                        if (modelData.kind === "add") return Th.c(center.agent, "#227DD18A");
                                        if (modelData.kind === "del") return Th.c(center.agent, "#24E06C62");
                                        return "transparent";
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        spacing: 12

                                        Text {
                                            Layout.preferredWidth: 32
                                            text: lineRow.modelData.num
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 11
                                            color: Th.c(center.agent, "#6A6058")
                                            horizontalAlignment: Text.AlignRight
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: lineRow.modelData.code
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 12
                                            color: {
                                                if (lineRow.modelData.kind === "add") return Th.c(center.agent, "#A8F0B4");
                                                if (lineRow.modelData.kind === "del") return Th.c(center.agent, "#F4A49B");
                                                return Th.c(center.agent, "#D8CEC4");
                                            }
                                            elide: Text.ElideRight
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
