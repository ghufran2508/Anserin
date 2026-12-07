import QtQuick
import "ReportHelper.js" as RH

// Spacious, clean boxed report detail view (2A + 3A):
// No redundant Week/date inside; Call Duck with chest logo + Reviewer header + clean standalone boxes.
Column {
    id: detail
    property var app: null
    property var weekData: null
    property var entryData: null
    signal backRequested()

    readonly property var tInfo: RH.tagInfo(entryData ? entryData.tag : "improved")
    readonly property real scoreVal: entryData && entryData.score !== undefined
        ? Number(entryData.score)
        : (weekData ? (Number(weekData.score) || 0) : 0)
    readonly property real maxVal: weekData ? (Number(weekData.maxScore) || 10) : 10
    readonly property color scoreCol: RH.scoreColor(scoreVal, maxVal)
    readonly property string reviewerName: (weekData && weekData.reviewer) ? String(weekData.reviewer) : "Antigravity + Sub-agents"
    readonly property string reviewerLogo: (weekData && weekData.reviewerLogo) ? String(weekData.reviewerLogo) : "antigravity"
    readonly property var sectionList: (entryData && entryData.sections && entryData.sections.length !== undefined) ? entryData.sections : []
    readonly property var metricsList: (weekData && weekData.metrics && weekData.metrics.length !== undefined) ? weekData.metrics : []
    readonly property real cardRadius: app ? Math.max(14, app.cornerRadius) : 16
    readonly property color cardBorder: app && app.darkMode ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.07)
    readonly property color _baseCard: app ? app.cCard : "#12151b"
    readonly property color _baseTileHov: app ? app.cTileHov : "#282c36"
    readonly property color cardBg: (app && app.liquidGlass)
        ? Qt.rgba(_baseCard.r, _baseCard.g, _baseCard.b, app.darkMode ? 0.44 : 0.58)
        : _baseCard
    readonly property color backHoverBg: (app && app.liquidGlass)
        ? Qt.rgba(_baseTileHov.r, _baseTileHov.g, _baseTileHov.b, app.darkMode ? 0.56 : 0.68)
        : _baseTileHov

    width: parent ? parent.width : 400
    spacing: 12

    // Top Back button + Score & Tag pills (no redundant Week or date)
    Item {
        width: parent.width
        height: 32

        Rectangle {
            height: 30
            width: backR.implicitWidth + 22
            radius: 15
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            color: backMa.containsMouse ? detail.backHoverBg : detail.cardBg
            border.width: 1
            border.color: detail.app ? Qt.rgba(detail.app.cAccent.r, detail.app.cAccent.g, detail.app.cAccent.b, backMa.containsMouse ? 0.50 : 0.24) : Qt.rgba(1, 1, 1, 0.2)
            Behavior on color { ColorAnimation { duration: 140 } }

            Row {
                id: backR
                anchors.centerIn: parent
                spacing: 6
                Text {
                    text: "󰁍"
                    font.family: detail.app ? detail.app.iconFont : "Symbols Nerd Font Mono"
                    font.pixelSize: 13
                    color: detail.app ? detail.app.cText : "#e8ecf2"
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: "Back"
                    font.family: detail.app ? detail.app.uiFont : "Noto Sans"
                    font.pixelSize: detail.app ? detail.app.fz(11) : 11
                    font.bold: true
                    color: detail.app ? detail.app.cText : "#e8ecf2"
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea {
                id: backMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: detail.backRequested()
            }
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Rectangle {
                height: 24
                width: scPillTxt.implicitWidth + 16
                radius: 12
                color: Qt.rgba(detail.scoreCol.r, detail.scoreCol.g, detail.scoreCol.b, detail.app && !detail.app.darkMode ? 0.20 : 0.16)
                border.width: 1
                border.color: Qt.rgba(detail.scoreCol.r, detail.scoreCol.g, detail.scoreCol.b, 0.55)
                Text {
                    id: scPillTxt
                    anchors.centerIn: parent
                    text: "★ " + RH.formatScore(detail.scoreVal, detail.maxVal)
                    font.family: detail.app ? detail.app.uiFont : "Noto Sans"
                    font.pixelSize: detail.app ? detail.app.fz(10) : 10
                    font.bold: true
                    color: detail.app && !detail.app.darkMode ? Qt.darker(detail.scoreCol, 1.50) : detail.scoreCol
                }
            }

            Rectangle {
                height: 24
                width: detTagT.implicitWidth + 16
                radius: 12
                color: detail.tInfo.color
                Text {
                    id: detTagT
                    anchors.centerIn: parent
                    text: detail.tInfo.name
                    font.family: detail.app ? detail.app.uiFont : "Noto Sans"
                    font.pixelSize: detail.app ? detail.app.fz(10) : 10
                    font.bold: true
                    color: "#0b0e14"
                }
            }
        }
    }

    // Reviewer Hero Card: Call Duck with chest emblem + "Report by ..." + clean overview
    Rectangle {
        width: parent.width
        height: Math.max(duckBadge.height, heroTextCol.implicitHeight) + 28
        radius: detail.cardRadius
        color: detail.app && detail.app.night ? "transparent" : detail.cardBg
        border.width: detail.app && detail.app.night ? 0 : 1
        border.color: detail.cardBorder

        Item {
            anchors.fill: parent
            anchors.margins: 14

            ReportDuckBadge {
                id: duckBadge
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 82
                height: 78
                reviewerLogo: detail.reviewerLogo
            }

            Column {
                id: heroTextCol
                anchors.left: duckBadge.right
                anchors.leftMargin: 12
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5

                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: "Report by " + detail.reviewerName
                    font.family: detail.app ? detail.app.uiFont : "Noto Sans"
                    font.pixelSize: detail.app ? detail.app.fz(14) : 14
                    font.bold: true
                    color: detail.app ? detail.app.cText : "#e8ecf2"
                }

                Text {
                    visible: !!(detail.entryData && detail.entryData.summary)
                    width: parent.width
                    wrapMode: Text.WordWrap
                    lineHeight: 1.40
                    text: detail.entryData ? (detail.entryData.summary || "") : ""
                    font.family: detail.app ? detail.app.uiFont : "Noto Sans"
                    font.pixelSize: detail.app ? detail.app.fz(11) : 11
                    color: detail.app ? detail.app.cSub : "#8f98a6"
                }
            }
        }
    }

    // Compact 4-pillar score box (kept cleanly inside Detail View instead of cluttering outside)
    Rectangle {
        visible: detail.metricsList.length > 0
        width: parent.width
        height: metricGrid.implicitHeight + 22
        radius: detail.cardRadius
        color: detail.app && detail.app.night ? "transparent" : detail.cardBg
        border.width: detail.app && detail.app.night ? 0 : 1
        border.color: detail.cardBorder

        Grid {
            id: metricGrid
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 11
            columns: 2
            columnSpacing: 10
            rowSpacing: 8

            Repeater {
                model: detail.metricsList
                Column {
                    id: mItem
                    required property var modelData
                    readonly property real mScore: Number(modelData.score) || 0
                    readonly property real mMax: Number(modelData.max) || 10
                    readonly property real mRatio: Math.max(0, Math.min(1, mScore / mMax))
                    readonly property color mColor: RH.scoreColor(mScore, mMax)

                    width: (metricGrid.width - 10) / 2
                    spacing: 5

                    Item {
                        width: parent.width
                        height: 15
                        Text {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: mItem.modelData.label || ""
                            font.family: detail.app ? detail.app.uiFont : "Noto Sans"
                            font.pixelSize: detail.app ? detail.app.fz(10) : 10
                            font.weight: Font.Medium
                            color: detail.app ? detail.app.cSub : "#8f98a6"
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: RH.formatScore(mItem.mScore, mItem.mMax)
                            font.family: detail.app ? detail.app.uiFont : "Noto Sans"
                            font.pixelSize: detail.app ? detail.app.fz(10) : 10
                            font.bold: true
                            color: detail.app && !detail.app.darkMode ? Qt.darker(mItem.mColor, 1.45) : mItem.mColor
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 5
                        radius: 2.5
                        color: detail.app && !detail.app.darkMode ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.08)
                        Rectangle {
                            width: parent.width * mItem.mRatio
                            height: parent.height
                            radius: 2.5
                            color: mItem.mColor
                        }
                    }
                }
            }
        }
    }

    // Standalone clean content boxes (flat, airy — no heavy box-inside-box nesting)
    Repeater {
        model: detail.sectionList
        Rectangle {
            id: secBox
            required property var modelData
            readonly property var secTone: RH.tagInfo(modelData.tone || (detail.entryData ? detail.entryData.tag : "improved"))
            readonly property color secColor: secTone.color
            readonly property var bulletItems: (modelData.items && modelData.items.length !== undefined) ? modelData.items : []

            width: detail.width
            height: secCol.implicitHeight + 26
            radius: detail.cardRadius
            color: detail.cardBg
            border.width: detail.app && detail.app.night ? 0 : 1
            border.color: Qt.rgba(secColor.r, secColor.g, secColor.b, detail.app && !detail.app.darkMode ? 0.34 : 0.24)

            Column {
                id: secCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 13
                spacing: 9

                Item {
                    width: parent.width
                    height: Math.max(secTitle.implicitHeight, 20)

                    Text {
                        id: secTitle
                        anchors.left: parent.left
                        anchors.right: secBadge.visible ? secBadge.left : parent.right
                        anchors.rightMargin: secBadge.visible ? 8 : 0
                        anchors.verticalCenter: parent.verticalCenter
                        wrapMode: Text.WordWrap
                        text: secBox.modelData.title || ""
                        font.family: detail.app ? detail.app.uiFont : "Noto Sans"
                        font.pixelSize: detail.app ? detail.app.fz(12) : 12
                        font.bold: true
                        color: detail.app ? detail.app.cText : "#e8ecf2"
                    }

                    Rectangle {
                        id: secBadge
                        visible: !!(secBox.modelData.badge && secBox.modelData.badge !== "")
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        height: 18
                        width: secBadgeTxt.implicitWidth + 12
                        radius: 9
                        color: Qt.rgba(secBox.secColor.r, secBox.secColor.g, secBox.secColor.b, detail.app && !detail.app.darkMode ? 0.22 : 0.16)
                        border.width: 1
                        border.color: Qt.rgba(secBox.secColor.r, secBox.secColor.g, secBox.secColor.b, 0.45)

                        Text {
                            id: secBadgeTxt
                            anchors.centerIn: parent
                            text: secBox.modelData.badge || ""
                            font.family: detail.app ? detail.app.uiFont : "Noto Sans"
                            font.pixelSize: detail.app ? detail.app.fz(9) : 9
                            font.bold: true
                            color: detail.app && !detail.app.darkMode ? Qt.darker(secBox.secColor, 1.45) : secBox.secColor
                        }
                    }
                }

                Column {
                    width: parent.width
                    spacing: 7
                    Repeater {
                        model: secBox.bulletItems
                        Row {
                            id: bRow
                            required property var modelData
                            width: parent.width
                            spacing: 9
                            Text {
                                id: bulletGlyph
                                text: "✦"
                                topPadding: 2
                                font.family: detail.app ? detail.app.uiFont : "Noto Sans"
                                font.pixelSize: detail.app ? detail.app.fz(9) : 9
                                color: detail.app && !detail.app.darkMode ? Qt.darker(secBox.secColor, 1.35) : secBox.secColor
                            }
                            Text {
                                width: Math.max(40, bRow.width - bulletGlyph.implicitWidth - bRow.spacing)
                                wrapMode: Text.WordWrap
                                lineHeight: 1.42
                                text: String(bRow.modelData || "")
                                font.family: detail.app ? detail.app.uiFont : "Noto Sans"
                                font.pixelSize: detail.app ? detail.app.fz(12) : 12
                                color: detail.app ? detail.app.cText : "#e8ecf2"
                            }
                        }
                    }
                }
            }
        }
    }
}
