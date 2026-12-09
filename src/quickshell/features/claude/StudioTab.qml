import QtQuick
import "StudioTheme.js" as Th

// One tab of the Studio's tab bar (StudioTabBar): a session's terminal or an opened file.
Rectangle {
    id: tab
    property string agent: "claude"         // colours (StudioTheme.js)
    property bool selected: false
    property string mark: ""
    property color markColor: Th.c(agent, "#8E8379")
    property string label: ""
    property string status: ""              // "" | "running" | "attention": the dot before the name
    property bool closable: false
    property bool askClose: false           // closing would stop work: the first click on × only asks
    property bool asking: false

    signal clicked()
    signal closeRequested()

    implicitWidth: row.implicitWidth + 22
    color: selected ? Th.c(tab.agent, "#0C0A09") : (ma.containsMouse ? Th.c(tab.agent, "#15FFFFFF") : "transparent")

    Timer { interval: 3000; running: tab.asking; onTriggered: tab.asking = false }

    Rectangle {
        visible: tab.selected
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 2
        color: Th.c(tab.agent, "#E2774A")
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tab.clicked()
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7

        Text {
            text: tab.mark
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 11
            font.weight: Font.Bold
            color: tab.markColor
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            width: Math.min(implicitWidth, 130)
            text: tab.label
            font.family: "Google Sans"
            font.pixelSize: 12
            font.weight: tab.selected ? Font.DemiBold : Font.Medium
            color: tab.selected ? Th.c(tab.agent, "#FAF4EC") : Th.c(tab.agent, "#B5ABA0")
            elide: Text.ElideRight
            anchors.verticalCenter: parent.verticalCenter
        }
        // working: a filled dot; waiting for an answer: a bright ring
        Rectangle {
            visible: tab.status !== ""
            width: 7; height: 7; radius: 3.5
            color: tab.status === "running" ? Th.c(tab.agent, "#E2774A") : "transparent"
            border.width: tab.status === "attention" ? 2 : 0
            border.color: Th.c(tab.agent, "#FFD7BE")
            anchors.verticalCenter: parent.verticalCenter
        }
        Rectangle {
            visible: tab.closable
            width: tab.asking ? askLbl.implicitWidth + 12 : 16
            height: 16
            radius: 8
            color: tab.asking ? "#40FF6B5E" : (closeMa.containsMouse ? Th.c(tab.agent, "#32FFFFFF") : "transparent")
            anchors.verticalCenter: parent.verticalCenter
            Text {
                id: askLbl
                anchors.centerIn: parent
                text: tab.asking ? "Stop it?" : "✕"
                font.family: "Google Sans"
                font.pixelSize: tab.asking ? 10 : 9
                color: tab.asking ? "#FF9A90" : (closeMa.containsMouse ? Th.c(tab.agent, "#FAF4EC") : Th.c(tab.agent, "#8E8379"))
            }
            MouseArea {
                id: closeMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (tab.askClose && !tab.asking) { tab.asking = true; return; }
                    tab.asking = false;
                    tab.closeRequested();
                }
            }
        }
    }
}
