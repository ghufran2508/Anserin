import QtQuick
import "ReportHelper.js" as RH

// Clean Week header strip with integrated score badge (compact outside view — no extra data clutter).
Rectangle {
    id: banner
    property var app: null
    property var weekData: null

    readonly property real scoreVal: weekData ? (Number(weekData.score) || 0) : 0
    readonly property real maxVal: weekData ? (Number(weekData.maxScore) || 10) : 10
    readonly property color tierColor: RH.scoreColor(scoreVal, maxVal)
    readonly property string weekLabel: weekData ? (weekData.label || ("Week " + weekData.week)) : ""
    readonly property string dateRange: weekData ? (weekData.dateRange || weekData.date || "") : ""
    readonly property string gradeText: weekData ? (weekData.grade || "") : ""
    readonly property color _baseTile: app ? app.cTile : "#1e222a"
    readonly property color tileBg: (app && app.liquidGlass)
        ? Qt.rgba(_baseTile.r, _baseTile.g, _baseTile.b, app.darkMode ? 0.56 : 0.68)
        : _baseTile

    width: parent ? parent.width : 400
    height: Math.max(leftRow.implicitHeight, scorePill.height) + 22
    radius: 14
    readonly property bool night: app ? app.night : false
    color: night ? "transparent" : banner.tileBg
    border.width: night ? 0 : 1
    border.color: app ? Qt.rgba(app.cAccent.r, app.cAccent.g, app.cAccent.b, 0.26) : Qt.rgba(1, 1, 1, 0.1)

    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: banner.night ? 0 : 12
        anchors.rightMargin: banner.night ? 0 : 12
        height: Math.max(leftRow.implicitHeight, scorePill.height)

        Row {
            id: leftRow
            anchors.left: parent.left
            anchors.right: scorePill.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Rectangle {
                id: iconBox
                visible: !banner.night
                width: 34
                height: 34
                radius: 11
                anchors.verticalCenter: parent.verticalCenter
                color: banner.app ? Qt.rgba(banner.app.cAccent.r, banner.app.cAccent.g, banner.app.cAccent.b, 0.16) : Qt.rgba(1, 1, 1, 0.1)
                border.width: 1
                border.color: banner.app ? Qt.rgba(banner.app.cAccent.r, banner.app.cAccent.g, banner.app.cAccent.b, 0.28) : "transparent"
                Text {
                    anchors.centerIn: parent
                    text: "󰈙"
                    font.family: banner.app ? banner.app.iconFont : "Symbols Nerd Font Mono"
                    font.pixelSize: 16
                    color: banner.app ? banner.app.cAccent : "#a5c8ff"
                }
            }

            Column {
                width: Math.max(40, leftRow.width - (banner.night ? 0 : iconBox.width + leftRow.spacing))
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: banner.weekLabel
                    font.family: banner.app ? banner.app.uiFont : "Noto Sans"
                    font.pixelSize: banner.app ? banner.app.fz(14) : 14
                    font.bold: !banner.night
                    color: banner.app ? banner.app.cText : "#e8ecf2"
                }
                Text {
                    visible: banner.dateRange !== "" || banner.gradeText !== ""
                    width: parent.width
                    elide: Text.ElideRight
                    text: banner.dateRange + (banner.dateRange !== "" && banner.gradeText !== "" ? (", " + banner.gradeText) : banner.gradeText)
                    font.family: banner.app ? banner.app.uiFont : "Noto Sans"
                    font.pixelSize: banner.app ? banner.app.fz(10) : 10
                    color: banner.app ? banner.app.cSub : "#8f98a6"
                }
            }
        }

        // Score pill inside the week strip
        Rectangle {
            id: scorePill
            readonly property bool bare: banner.night
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 30
            width: scoreRow.implicitWidth + (bare ? 0 : 20)
            radius: 15
            color: bare ? "transparent" : Qt.rgba(banner.tierColor.r, banner.tierColor.g, banner.tierColor.b, banner.app && !banner.app.darkMode ? 0.22 : 0.18)
            border.width: bare ? 0 : 1.2
            border.color: Qt.rgba(banner.tierColor.r, banner.tierColor.g, banner.tierColor.b, 0.65)

            Row {
                id: scoreRow
                anchors.centerIn: parent
                spacing: 5
                Text {
                    text: "★"
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: banner.app ? banner.app.uiFont : "Noto Sans"
                    font.pixelSize: banner.app ? banner.app.fz(11) : 11
                    color: banner.app && !banner.app.darkMode ? Qt.darker(banner.tierColor, 1.45) : banner.tierColor
                }
                Text {
                    text: RH.formatScore(banner.scoreVal, banner.maxVal)
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: banner.app ? banner.app.uiFont : "Noto Sans"
                    font.pixelSize: banner.app ? banner.app.fz(12) : 12
                    font.bold: true
                    color: banner.app && !banner.app.darkMode ? Qt.darker(banner.tierColor, 1.55) : banner.tierColor
                }
            }
        }
    }
}
