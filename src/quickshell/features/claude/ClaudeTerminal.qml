import QtQuick
import "StudioTheme.js" as Th

// Holds the panel's terminal. ClaudeTerminalView.qml imports qmltermwidget; when that module is missing the Loader
// fails alone and this shows how to install it, so the rest of the panel still works.
Item {
    id: root
    property string agent: "claude"         // "claude" | "antigravity": colours and names (StudioTheme.js)

    property string program: "bash"
    property var args: []
    property string workDir: ""
    property string colorScheme: ""
    property bool autoStart: false
    readonly property bool available: loader.status === Loader.Ready && loader.item !== null
    readonly property bool started: available && loader.item.started
    readonly property int shellPid: available ? loader.item.shellPid : 0
    property bool ended: false            // the session ran and exited (/exit, a crash): offer a new one

    signal finished()

    function start() { if (available) { ended = false; loader.item.start(); } }
    // a fresh terminal (the old one's program has exited) running a new session
    function restart() {
        ended = false;
        loader.active = false;
        Qt.callLater(() => { loader.active = true; Qt.callLater(root.start); });
    }
    function sendText(text) { if (available) loader.item.sendText(text); }
    property bool focusWanted: false       // asked for while the terminal is being made (restart)
    function focusTerminal() {
        focusWanted = !available;
        if (available) loader.item.focusTerminal();
    }
    function shows(pattern) { return available && loader.item.shows(pattern); }
    function pressKey(key, modifiers) { if (available) loader.item.pressKey(key, modifiers); }

    onAutoStartChanged: if (autoStart && available) Qt.callLater(root.start)

    Loader {
        id: loader
        anchors.fill: parent
        source: "ClaudeTerminalView.qml"
        onLoaded: {
            item.program = Qt.binding(() => root.program);
            item.args = Qt.binding(() => root.args);
            item.workDir = Qt.binding(() => root.workDir);
            item.colorScheme = Qt.binding(() => root.colorScheme);
            item.bgColor = Qt.binding(() => Th.c(root.agent, "#0C0A09"));
            item.fgColor = Qt.binding(() => Th.c(root.agent, "#EFE6DC"));
            item.finished.connect(() => { root.ended = true; root.finished(); });
            if (root.autoStart) Qt.callLater(root.start);
            if (root.focusWanted) Qt.callLater(() => { if (root.visible) root.focusTerminal(); });
        }
    }

    // the session ended: a quiet card over the old screen with a way to start again
    Rectangle {
        visible: root.ended
        anchors.centerIn: parent
        width: endCol.implicitWidth + 40
        height: endCol.implicitHeight + 28
        radius: 14
        color: Th.c(root.agent, "#EE161210")
        border.width: 1
        border.color: Th.c(root.agent, "#4CE2774A")
        Column {
            id: endCol
            anchors.centerIn: parent
            spacing: 10
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "The " + Th.name(root.agent) + " session ended"
                font.family: "Google Sans"
                font.pixelSize: 14
                font.weight: Font.DemiBold
                color: Th.c(root.agent, "#FAF4EC")
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: newLbl.implicitWidth + 28
                height: 32
                radius: 9
                color: newMa.containsMouse ? Th.c(root.agent, "#3AE2774A") : Th.c(root.agent, "#22E2774A")
                border.width: 1
                border.color: Th.c(root.agent, "#80E2774A")
                Text {
                    id: newLbl
                    anchors.centerIn: parent
                    text: "Start a new session"
                    font.family: "Google Sans"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Th.c(root.agent, "#FFD7BE")
                }
                MouseArea {
                    id: newMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { root.restart(); root.focusTerminal(); }
                }
            }
        }
    }

    Column {
        visible: loader.status === Loader.Error
        anchors.centerIn: parent
        width: Math.min(parent.width - 40, 420)
        spacing: 10
        Text {
            width: parent.width
            text: "The terminal needs qmltermwidget"
            font.family: "Google Sans"
            font.pixelSize: 15
            font.weight: Font.DemiBold
            color: Th.c(root.agent, "#FAF4EC")
            horizontalAlignment: Text.AlignHCenter
        }
        Text {
            width: parent.width
            text: "Install it, then reopen " + Th.name(root.agent) + ":"
            font.family: "Google Sans"
            font.pixelSize: 12
            color: Th.c(root.agent, "#A99E93")
            horizontalAlignment: Text.AlignHCenter
        }
        Rectangle {
            width: parent.width
            height: 34
            radius: 9
            color: Th.c(root.agent, "#161210")
            border.width: 1
            border.color: Th.c(root.agent, "#4CE2774A")
            Text {
                anchors.centerIn: parent
                text: "sudo pacman -S qmltermwidget"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 12
                color: Th.c(root.agent, "#F2A87C")
            }
        }
    }
}
