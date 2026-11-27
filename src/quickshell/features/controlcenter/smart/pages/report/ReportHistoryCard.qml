import QtQuick
import "../.."

// Collapsible card matching SmartCard styling (starts collapsed by default, smooth spring expand).
Item {
    id: card
    property var app: null
    property string title: "Report history"
    property string icon: "󰋚"
    property int weekCount: 0
    property string expandedStatusText: ""
    property bool expanded: false
    default property alias content: bodyCol.data

    readonly property real cornerRadius: app ? app.cornerRadius : 18
    readonly property bool darkMode: app ? app.darkMode : true
    readonly property bool liquidGlass: app ? app.liquidGlass : false
    readonly property color surface: app ? app.cCard : "#12151b"
    readonly property color accent: app ? app.cAccent : "#a5c8ff"
    readonly property color textColor: app ? app.cText : "#e8ecf2"
    readonly property color subColor: app ? app.cSub : "#8f98a6"
    readonly property string uiFont: app ? app.uiFont : "Noto Sans"
    readonly property string iconFont: app ? app.iconFont : "Symbols Nerd Font Mono"
    readonly property string collapsedStatusText: weekCount + (weekCount === 1 ? " WEEK" : " WEEKS")
    readonly property string activeStatusText: expanded && expandedStatusText !== "" ? expandedStatusText : collapsedStatusText

    SpringVal {
        id: openProg
        target: card.expanded ? 1.0 : 0.0
        stiffness: 340
        damping: 0.76
        eps: 0.002
    }
    Component.onCompleted: openProg.snap(card.expanded ? 1.0 : 0.0)

    readonly property real clampedProg: Math.max(0.0, Math.min(1.0, openProg.value))
    readonly property real bodyFullH: 1 + bodyCol.implicitHeight + 22
    readonly property real bodyCurrentH: Math.round(clampedProg * bodyFullH)

    width: parent ? parent.width : 480
    implicitHeight: headerRow.height + bodyCurrentH
    height: implicitHeight

    Rectangle {
        anchors.fill: parent
        radius: Math.max(12, Math.min(24, card.cornerRadius))
        color: card.liquidGlass
            ? Qt.rgba(card.surface.r, card.surface.g, card.surface.b, card.darkMode ? 0.44 : 0.58)
            : card.surface
        border.width: 1
        border.color: headerMa.containsMouse
            ? Qt.rgba(card.accent.r, card.accent.g, card.accent.b, card.darkMode ? 0.34 : 0.28)
            : (card.darkMode ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.07))
        Behavior on border.color { ColorAnimation { duration: 140 } }
    }

    // Clickable header bar
    Item {
        id: headerRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 40

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: card.icon
                font.family: card.iconFont
                font.pixelSize: 13
                color: card.accent
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: card.title.toUpperCase()
                font.family: card.uiFont
                font.pixelSize: 10
                font.weight: Font.Medium
                font.letterSpacing: 1.25
                color: headerMa.containsMouse ? card.textColor : card.subColor
                Behavior on color { ColorAnimation { duration: 140 } }
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 7

            Text {
                visible: card.activeStatusText !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: card.activeStatusText
                font.family: card.uiFont
                font.pixelSize: 10
                font.weight: Font.Light
                font.letterSpacing: 0.4
                color: Qt.rgba(card.accent.r, card.accent.g, card.accent.b, 0.88)
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "󰅀"
                font.family: card.iconFont
                font.pixelSize: 14
                color: headerMa.containsMouse ? card.accent : card.subColor
                rotation: card.clampedProg * 180
                Behavior on color { ColorAnimation { duration: 140 } }
            }
        }

        MouseArea {
            id: headerMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                card.expanded = !card.expanded;
                if (card.app) card.app.sfx.playSwitch();
            }
        }
    }

    // Smoothly expanding clipped body
    Item {
        id: bodyClip
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: headerRow.bottom
        height: card.bodyCurrentH
        clip: true
        visible: card.clampedProg > 0.005
        opacity: Math.min(1.0, card.clampedProg * 1.35)

        Rectangle {
            id: hairline
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            anchors.top: parent.top
            height: 1
            color: card.darkMode ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0, 0, 0, 0.06)
        }

        Column {
            id: bodyCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: hairline.bottom
            anchors.margins: 10
            anchors.topMargin: 11
            spacing: 9
        }
    }
}
