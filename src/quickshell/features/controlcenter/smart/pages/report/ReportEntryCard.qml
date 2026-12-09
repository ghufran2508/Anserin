import QtQuick
import "ReportHelper.js" as RH

// Clean one-line clickable topic row (1B: short title + tag + score, zero description outside).
Rectangle {
    id: card
    property var app: null
    property var entryData: null
    property bool emphasized: true
    signal clicked()

    readonly property var tInfo: RH.tagInfo(entryData ? entryData.tag : "improved")
    readonly property bool hasScore: entryData !== null && entryData !== undefined && entryData.score !== undefined && entryData.score !== null
    readonly property real scoreVal: hasScore ? Number(entryData.score) : 0
    readonly property color scoreCol: RH.scoreColor(scoreVal, 10)
    readonly property color _baseTile: app ? app.cTile : "#1e222a"
    readonly property color _baseTileHov: app ? app.cTileHov : "#282c36"
    readonly property color tileBg: (app && app.liquidGlass)
        ? Qt.rgba(_baseTile.r, _baseTile.g, _baseTile.b, app.darkMode ? 0.56 : 0.68)
        : _baseTile
    readonly property color tileHovBg: (app && app.liquidGlass)
        ? Qt.rgba(_baseTileHov.r, _baseTileHov.g, _baseTileHov.b, app.darkMode ? 0.56 : 0.68)
        : _baseTileHov

    width: parent ? parent.width : 400
    height: 44
    radius: 13
    readonly property bool night: app ? app.night : false
    color: night ? "transparent" : ma.containsMouse ? card.tileHovBg : card.tileBg
    border.width: night ? 0 : 1
    border.color: app
        ? Qt.rgba(app.cAccent.r, app.cAccent.g, app.cAccent.b, ma.containsMouse ? 0.45 : (emphasized ? 0.20 : 0.14))
        : Qt.rgba(1, 1, 1, 0.12)
    scale: ma.pressed ? 0.985 : 1.0

    Behavior on color { ColorAnimation { duration: 140 } }
    Behavior on scale { SpringAnimation { spring: 6.5; damping: 0.42 } }

    Item {
        anchors.fill: parent
        anchors.leftMargin: card.night ? 0 : 11
        anchors.rightMargin: card.night ? 0 : 10

        Rectangle {
            id: tagPill
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            height: 20
            // the night looks keep the plain tag with a clearer accent outline and the theme's pale text, so it reads
            width: tagTxt.implicitWidth + (card.night ? 8 : 13)
            radius: 10
            color: card.night ? "transparent" : card.tInfo.color
            border.width: card.night ? 1 : 0
            border.color: card.night && card.app ? Qt.rgba(card.app.cAccent.r, card.app.cAccent.g, card.app.cAccent.b, 0.80) : "transparent"
            Text {
                id: tagTxt
                anchors.centerIn: parent
                text: card.tInfo.name
                font.family: card.app ? card.app.uiFont : "Noto Sans"
                font.pixelSize: card.app ? card.app.fz(9) : 9
                font.bold: !card.night
                color: card.night ? card.app.cAccent2 : "#0b0e14"
            }
        }

        Text {
            anchors.left: tagPill.right
            anchors.leftMargin: 9
            anchors.right: rightRow.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: card.entryData ? (card.entryData.title || "") : ""
            font.family: card.app ? card.app.uiFont : "Noto Sans"
            font.pixelSize: card.app ? card.app.fz(12) : 12
            font.weight: card.emphasized ? Font.DemiBold : Font.Medium
            color: card.app ? card.app.cText : "#e8ecf2"
        }

        Row {
            id: rightRow
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Rectangle {
                visible: card.hasScore
                height: 19
                width: scTxt.implicitWidth + 12
                radius: 9.5
                anchors.verticalCenter: parent.verticalCenter
                // default pill in every look (the score would otherwise lose its chip in the night looks)
                color: Qt.rgba(card.scoreCol.r, card.scoreCol.g, card.scoreCol.b, card.app && !card.app.darkMode ? 0.20 : 0.16)
                border.width: 1
                border.color: Qt.rgba(card.scoreCol.r, card.scoreCol.g, card.scoreCol.b, 0.50)
                Text {
                    id: scTxt
                    anchors.centerIn: parent
                    text: "★ " + RH.formatScoreShort(card.scoreVal)
                    font.family: card.app ? card.app.uiFont : "Noto Sans"
                    font.pixelSize: card.app ? card.app.fz(9) : 9
                    font.bold: true
                    color: card.app && !card.app.darkMode ? Qt.darker(card.scoreCol, 1.45) : card.scoreCol
                }
            }

            Text {
                text: "󰅂"
                anchors.verticalCenter: parent.verticalCenter
                font.family: card.app ? card.app.iconFont : "Symbols Nerd Font Mono"
                font.pixelSize: 13
                color: ma.containsMouse && card.app ? card.app.cAccent : (card.app ? card.app.cSub : "#8f98a6")
            }
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.clicked()
    }
}
