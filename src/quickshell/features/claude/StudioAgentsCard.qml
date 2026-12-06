import QtQuick
import QtQuick.Layouts
import "StudioTheme.js" as Th

// AGENTS card at the bottom of the Studio's right rail: the panel's agents (Claude, Antigravity), each with its logo,
// name and a glowing dot for its state. The header folds the list: open, the card grows upward (over Tasks); closed,
// only the header stays, with the agents' dots beside the title. Picking the other agent asks the panel to switch.
Rectangle {
    id: card
    property string agent: "claude"         // the rail's agent: the card's own colours
    property var agents: []                 // [{ id, name, running, attention, started }]
    property bool open: false
    signal toggled()
    signal picked(string agentId)

    readonly property real headerH: 44
    readonly property real rowH: 50
    implicitHeight: headerH + (open ? agents.length * rowH + 10 : 0)
    Behavior on implicitHeight { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

    radius: 10
    color: Th.c(card.agent, "#0F0C0B")
    border.width: 1
    border.color: Th.c(card.agent, "#22FFFFFF")
    clip: true

    // the state of an agent, as words and as its dot
    function stateText(a) {
        if (a.attention) return "Waiting for you";
        if (a.running) return "Working…";
        return a.started ? "Idle" : "Not started";
    }

    // ---- header: title, the dots while folded, chevron ----
    Item {
        id: header
        width: parent.width
        height: card.headerH
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 14
            spacing: 8
            Text {
                text: "AGENTS"
                font.family: "Google Sans"
                font.pixelSize: 13
                font.weight: Font.Medium
                font.letterSpacing: 1.2
                color: Th.c(card.agent, "#FAF4EC")
            }
            Row {
                spacing: 5
                opacity: card.open ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 180 } }
                Repeater {
                    model: card.agents
                    delegate: Rectangle {
                        required property var modelData
                        width: 7; height: 7; radius: 3.5
                        anchors.verticalCenter: parent.verticalCenter
                        color: modelData.running || modelData.attention ? Th.c(modelData.id, "#FFAA7A") : "transparent"
                        border.width: 1
                        border.color: modelData.started ? Th.c(modelData.id, "#E2774A") : Th.c(card.agent, "#6E645C")
                    }
                }
            }
            Item { Layout.fillWidth: true }
            Text {
                text: "▴"
                font.pixelSize: 12
                color: headMa.containsMouse ? Th.c(card.agent, "#FFAA7A") : Th.c(card.agent, "#8E8379")
                rotation: card.open ? 180 : 0
                Behavior on rotation { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            }
        }
        MouseArea {
            id: headMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: card.toggled()
        }
    }

    // ---- the agents ----
    Column {
        y: card.headerH
        x: 8
        width: parent.width - 16
        opacity: card.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Repeater {
            model: card.agents
            delegate: Rectangle {
                id: row
                required property var modelData
                readonly property bool current: modelData.id === card.agent
                width: parent.width
                height: card.rowH
                radius: 8
                color: current ? Th.c(modelData.id, "#1CE2774A") : (rowMa.containsMouse ? Th.c(card.agent, "#12FFFFFF") : "transparent")
                border.width: current ? 1 : 0
                border.color: Th.c(modelData.id, "#44E2774A")

                // logo
                Item {
                    id: logo
                    x: 10
                    width: 24; height: 24
                    anchors.verticalCenter: parent.verticalCenter
                    ClaudeLogo {
                        visible: row.modelData.id === "claude"
                        anchors.centerIn: parent
                        size: 20
                        color: "#E2774A"
                    }
                    Image {
                        visible: row.modelData.id === "antigravity"
                        anchors.fill: parent
                        source: "../antigravity/assets/antigravity-mark.png"
                        sourceSize: Qt.size(48, 48)
                        smooth: true; mipmap: true
                    }
                }
                Column {
                    anchors.left: logo.right
                    anchors.leftMargin: 10
                    anchors.right: dot.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1
                    Text {
                        text: row.modelData.name
                        font.family: "Google Sans"
                        font.pixelSize: 13
                        font.weight: row.current ? Font.DemiBold : Font.Medium
                        color: Th.c(card.agent, "#FAF4EC")
                    }
                    Text {
                        text: card.stateText(row.modelData) + (row.current ? "  ·  open" : "")
                        font.family: "Google Sans"
                        font.pixelSize: 10
                        color: row.modelData.running || row.modelData.attention ? Th.c(row.modelData.id, "#FFAA7A") : Th.c(card.agent, "#8E8379")
                    }
                }

                // the glowing dot: breathes while the agent works, solid when idle, a ring before it started
                Item {
                    id: dot
                    width: 22; height: 22
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    readonly property bool lit: row.modelData.running || row.modelData.attention
                    Image {
                        id: glow
                        anchors.centerIn: parent
                        width: 26; height: 26
                        source: row.modelData.id === "antigravity" ? "../antigravity/assets/glow-orb-blue.svg" : "assets/glow-orb.svg"
                        sourceSize: Qt.size(32, 32)
                        visible: dot.lit
                        opacity: 0.5
                        SequentialAnimation on opacity {
                            running: dot.lit && card.open && card.visible
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.95; duration: 700; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 0.35; duration: 700; easing.type: Easing.InOutSine }
                        }
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: 8; height: 8; radius: 4
                        color: dot.lit ? Th.c(row.modelData.id, "#FFD7BE")
                             : (row.modelData.started ? Th.c(row.modelData.id, "#E2774A") : "transparent")
                        border.width: row.modelData.started || dot.lit ? 0 : 1
                        border.color: Th.c(card.agent, "#6E645C")
                    }
                }

                MouseArea {
                    id: rowMa
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: card.open && !row.current
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.picked(row.modelData.id)
                }
            }
        }
    }
}
