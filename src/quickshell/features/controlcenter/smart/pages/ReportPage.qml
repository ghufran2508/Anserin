import QtQuick
import Quickshell
import Quickshell.Io
import ".."
import "../../../../"
import "report"
import "report/ReportHelper.js" as RH

// 11. REPORT — Clean Weekly Report reader (1B + 2A + 3A: minimal outside list, airy boxed detail view)
Column {
    id: page
    property var app: null
    spacing: 11

    readonly property string rootDir: Caching.anserinDir ? Caching.anserinDir.replace(/\/src\/?$/, "") : ""
    readonly property color _baseTile: app ? app.cTile : "#1e222a"
    readonly property color tileBg: (app && app.liquidGlass)
        ? Qt.rgba(_baseTile.r, _baseTile.g, _baseTile.b, app.darkMode ? 0.56 : 0.68)
        : _baseTile
    property var allWeeks: []
    property bool loaded: false

    readonly property var lastWeek: allWeeks.length > 0 ? allWeeks[0] : null
    property int pickedWeekIdx: 0
    readonly property var pickedWeek: (pickedWeekIdx >= 0 && pickedWeekIdx < allWeeks.length) ? allWeeks[pickedWeekIdx] : lastWeek

    property var openWeek: null
    property var openEntry: null

    FileView {
        id: reportsFile
        path: page.rootDir !== "" ? (page.rootDir + "/reports/reports.json") : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            page.allWeeks = RH.parseWeeks(text());
            page.loaded = true;
            if (page.pickedWeekIdx >= page.allWeeks.length) page.pickedWeekIdx = 0;
        }
        onLoadFailed: {
            page.allWeeks = [];
            page.loaded = true;
        }
    }

    SpringVal { id: repSlide; target: 0.0; stiffness: 320; damping: 0.68; eps: 0.2 }

    function openEntryDetail(w, entry) {
        openWeek = w;
        openEntry = entry;
        repSlide.snapAndGo(26, 0);
        if (page.app) {
            page.app.scrollToTop();
            page.app.sfx.playClick();
        }
    }

    function closeEntryDetail() {
        openEntry = null;
        openWeek = null;
        repSlide.snapAndGo(-22, 0);
        if (page.app) {
            page.app.scrollToTop();
            page.app.sfx.playClick();
        }
    }

    // ==================== LIST VIEW (Clean & Uncluttered) ====================
    Column {
        visible: page.openEntry === null
        width: parent.width
        spacing: 11
        transform: Translate { x: repSlide.value }

        SCard {
            app: page.app
            visible: page.loaded && page.allWeeks.length === 0
            title: "Weekly reports"
            icon: "󰈙"
            statusText: "Empty"

            Rectangle {
                width: parent.width
                height: emptyTxt.implicitHeight + 24
                radius: 13
                color: page.tileBg
                border.width: 1
                border.color: page.app && page.app.darkMode ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0, 0, 0, 0.07)
                Text {
                    id: emptyTxt
                    anchors.centerIn: parent
                    width: parent.width - 24
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: "No weekly reports available yet."
                    font.family: page.app ? page.app.uiFont : "Noto Sans"
                    font.pixelSize: 12
                    color: page.app ? page.app.cSub : "#8f98a6"
                }
            }
        }

        // Last Report card (compact Week strip + short one-line topic rows, no body text outside)
        SCard {
            app: page.app
            visible: page.lastWeek !== null
            title: "Last report"
            icon: "󰓎"
            statusText: page.lastWeek
                ? ((page.lastWeek.label || ("Week " + page.lastWeek.week)) + ", ★ " + RH.formatScore(page.lastWeek.score, page.lastWeek.maxScore))
                : ""

            ReportWeekBanner {
                app: page.app
                weekData: page.lastWeek
            }

            Repeater {
                model: page.lastWeek ? (page.lastWeek.entries || []) : []
                ReportEntryCard {
                    required property var modelData
                    app: page.app
                    entryData: modelData
                    emphasized: true
                    onClicked: page.openEntryDetail(page.lastWeek, modelData)
                }
            }
        }

        // Report History card (collapsible, starts collapsed by default; preserves expanded state across Back)
        ReportHistoryCard {
            id: historyCard
            app: page.app
            visible: page.allWeeks.length > 0
            title: "Report history"
            icon: "󰋚"
            weekCount: page.allWeeks.length
            expandedStatusText: page.pickedWeek
                ? ((page.pickedWeek.label || ("Week " + page.pickedWeek.week)) + ", ★ " + RH.formatScore(page.pickedWeek.score, page.pickedWeek.maxScore))
                : ""

            Flickable {
                width: parent.width
                height: 32
                contentWidth: weekChipRow.implicitWidth
                clip: true
                flickableDirection: Flickable.HorizontalFlick
                boundsBehavior: Flickable.StopAtBounds

                Row {
                    id: weekChipRow
                    spacing: 6

                    Repeater {
                        model: page.allWeeks
                        Rectangle {
                            id: wChip
                            required property var modelData
                            required property int index
                            readonly property bool on: page.pickedWeekIdx === index
                            readonly property color chipTier: RH.scoreColor(modelData.score, modelData.maxScore)

                            height: 28
                            width: chipInner.implicitWidth + 20
                            radius: 14
                            readonly property bool night: page.app ? page.app.night : false
                            color: night ? Qt.rgba(1, 1, 1, on ? 0.10 : 0) : on ? (page.app ? page.app.cAccent : "#a5c8ff") : page.tileBg
                            border.width: on || night ? 0 : 1
                            border.color: page.app ? Qt.rgba(page.app.cAccent.r, page.app.cAccent.g, page.app.cAccent.b, 0.22) : Qt.rgba(1, 1, 1, 0.16)
                            Behavior on color { ColorAnimation { duration: 140 } }

                            Row {
                                id: chipInner
                                anchors.centerIn: parent
                                spacing: 6
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: wChip.modelData.label || ("Week " + wChip.modelData.week)
                                    font.family: page.app ? page.app.uiFont : "Noto Sans"
                                    font.pixelSize: 10
                                    font.bold: wChip.on
                                    color: wChip.on && !wChip.night ? (page.app ? page.app.cOnAccent : "#0b0e14") : (page.app ? page.app.cText : "#e8ecf2")
                                }
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: 16
                                    width: chipScTxt.implicitWidth + 9
                                    radius: 8
                                    color: wChip.on && !wChip.night
                                        ? Qt.rgba(0, 0, 0, 0.22)
                                        : Qt.rgba(wChip.chipTier.r, wChip.chipTier.g, wChip.chipTier.b, page.app && !page.app.darkMode ? 0.22 : 0.18)
                                    Text {
                                        id: chipScTxt
                                        anchors.centerIn: parent
                                        text: RH.formatScoreShort(wChip.modelData.score)
                                        font.family: page.app ? page.app.uiFont : "Noto Sans"
                                        font.pixelSize: 9
                                        font.bold: true
                                        color: wChip.on && !wChip.night
                                            ? (page.app ? page.app.cOnAccent : "#0b0e14")
                                            : (page.app && !page.app.darkMode ? Qt.darker(wChip.chipTier, 1.45) : wChip.chipTier)
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    page.pickedWeekIdx = wChip.index;
                                    if (page.app) page.app.sfx.playSwitch();
                                }
                            }
                        }
                    }
                }
            }

            ReportWeekBanner {
                app: page.app
                weekData: page.pickedWeek
            }

            Repeater {
                model: page.pickedWeek ? (page.pickedWeek.entries || []) : []
                ReportEntryCard {
                    required property var modelData
                    app: page.app
                    entryData: modelData
                    emphasized: false
                    onClicked: page.openEntryDetail(page.pickedWeek, modelData)
                }
            }
        }
    }

    // ==================== FULL REPORT DETAIL VIEW ====================
    ReportDetailView {
        visible: page.openEntry !== null
        width: parent.width
        app: page.app
        weekData: page.openWeek
        entryData: page.openEntry
        transform: Translate { x: repSlide.value }
        onBackRequested: page.closeEntryDetail()
    }
}
