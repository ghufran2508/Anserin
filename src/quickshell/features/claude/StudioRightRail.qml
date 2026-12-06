pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

// Right Rail of ClaudeStudioView, in the Antigravity panel's card style (a box per topic, plain white title,
// thin bars), in Claude's colours:
// - Usage: current session + current week plan limits (hidden until Claude's first answer)
// - Model: Model & Effort slide-down rows (StudioModelEffortAccordion)
// - Context: context window used, one bar (used | free | autocompact buffer)
// - Tasks: Claude's task checklist, filling the rest of the rail
Rectangle {
    id: rail

    property bool agentRunning: false
    property var modelOptions: []
    property var effortOptions: []
    property int modelIndex: 0
    property int effortIndex: 2
    property string modelLabel: ""
    property string effortLabel: ""

    // plan limits come from the session's statusLine once Claude has answered; rows stay hidden until then
    property bool sessionLimitKnown: false
    property bool weekLimitKnown: false
    property var checklist: []            // [{ id, text, status: pending | in_progress | completed }]
    readonly property int doneCount: checklist.filter(t => t.status === "completed").length
    property real sessionUsedPct: 0.00
    property string sessionResetText: "Resets 8:29am (Asia/Bangkok)"
    property real weekUsedPct: 0.99
    property string weekResetText: "Resets Nov 20, 9:59pm (Asia/Bangkok)"
    property real contextUsedPct: 0.03
    property real contextBufferPct: 0.033
    property string contextSummaryText: "28.4k / 1m tokens"
    property string contextFreeText: "938.6k free, 33k autocompact"

    signal modelPicked(int index)
    signal effortPicked(int index)

    radius: 16
    color: "#151210"
    border.color: "#24FFFFFF"
    border.width: 1
    clip: true

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12

        // ---- Usage ----
        Rectangle {
            Layout.fillWidth: true
            radius: 10
            color: "#0F0C0B"
            border.width: 1
            border.color: "#22FFFFFF"
            Layout.preferredHeight: usageCol.implicitHeight + 28
            ColumnLayout {
                id: usageCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14; leftMargin: 16; rightMargin: 16 }
                spacing: 10
                Text { text: "Usage"; font.family: "Google Sans"; font.pixelSize: 15; font.weight: Font.Medium; color: "#FAF4EC" }
                Text {
                    visible: !rail.sessionLimitKnown && !rail.weekLimitKnown
                    Layout.fillWidth: true
                    text: "Plan limits show up after Claude's first answer"
                    font.family: "Google Sans"
                    font.pixelSize: 11
                    color: "#8E8379"
                    wrapMode: Text.WordWrap
                }
                Repeater {
                    model: [
                        { show: rail.sessionLimitKnown, name: "Current session", pct: rail.sessionUsedPct, reset: rail.sessionResetText },
                        { show: rail.weekLimitKnown, name: "Current week", pct: rail.weekUsedPct, reset: rail.weekResetText }
                    ]
                    delegate: ColumnLayout {
                        id: limitRow
                        required property var modelData
                        visible: modelData.show
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            text: limitRow.modelData.name + "   " + Math.round(limitRow.modelData.pct * 100) + "% used"
                            font.family: "Google Sans"
                            font.pixelSize: 11
                            color: "#B8ADA2"
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 4
                            radius: 2
                            color: "#2A2421"
                            Rectangle {
                                width: Math.round(parent.width * Math.max(0, Math.min(1, limitRow.modelData.pct)))
                                height: parent.height
                                radius: 2
                                color: limitRow.modelData.pct >= 0.85 ? "#FF6B5E" : "#E2774A"
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: limitRow.modelData.reset
                            font.family: "Google Sans"
                            font.pixelSize: 10
                            color: "#7E746B"
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }

        // ---- Model ----
        Rectangle {
            Layout.fillWidth: true
            radius: 10
            color: "#0F0C0B"
            border.width: 1
            border.color: "#22FFFFFF"
            Layout.preferredHeight: modelCol.implicitHeight + 26
            ColumnLayout {
                id: modelCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14; leftMargin: 10; rightMargin: 10 }
                spacing: 6
                Text { text: "Model"; font.family: "Google Sans"; font.pixelSize: 15; font.weight: Font.Medium; color: "#FAF4EC"; Layout.leftMargin: 6 }
                StudioModelEffortAccordion {
                    Layout.fillWidth: true
                    modelOptions: rail.modelOptions
                    effortOptions: rail.effortOptions
                    modelIndex: rail.modelIndex
                    effortIndex: rail.effortIndex
                    modelLabel: rail.modelLabel
                    effortLabel: rail.effortLabel
                    onModelPicked: function(idx) { rail.modelPicked(idx) }
                    onEffortPicked: function(idx) { rail.effortPicked(idx) }
                }
            }
        }

        // ---- Context ----
        Rectangle {
            Layout.fillWidth: true
            radius: 10
            color: "#0F0C0B"
            border.width: 1
            border.color: "#22FFFFFF"
            Layout.preferredHeight: ctxCol.implicitHeight + 28
            ColumnLayout {
                id: ctxCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14; leftMargin: 16; rightMargin: 16 }
                spacing: 6
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Context"; font.family: "Google Sans"; font.pixelSize: 15; font.weight: Font.Medium; color: "#FAF4EC" }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: Math.round(rail.contextUsedPct * 100) + "%"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        color: "#FFAA7A"
                    }
                }
                Text {
                    text: rail.contextSummaryText
                    font.family: "Google Sans"
                    font.pixelSize: 13
                    color: "#E8DFD5"
                }
                // used | free | autocompact buffer
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 4
                    radius: 2
                    color: "#2A2421"
                    clip: true
                    Rectangle {
                        width: rail.contextUsedPct > 0 ? Math.max(4, Math.round(parent.width * rail.contextUsedPct)) : 0
                        height: parent.height
                        radius: 2
                        color: "#E2774A"
                    }
                    Rectangle {
                        visible: rail.contextBufferPct > 0
                        anchors.right: parent.right
                        width: Math.max(4, Math.round(parent.width * rail.contextBufferPct))
                        height: parent.height
                        radius: 2
                        color: "#5E554E"
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: rail.contextFreeText
                    font.family: "Google Sans"
                    font.pixelSize: 10
                    color: "#7E746B"
                    elide: Text.ElideRight
                }
            }
        }

        // ---- Tasks ----
        Rectangle {
            Layout.fillWidth: true
            radius: 10
            color: "#0F0C0B"
            border.width: 1
            border.color: "#22FFFFFF"
            Layout.fillHeight: true
            Layout.minimumHeight: 132
            clip: true
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                anchors.leftMargin: 16
                anchors.rightMargin: 14
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Tasks"; font.family: "Google Sans"; font.pixelSize: 15; font.weight: Font.Medium; color: "#FAF4EC" }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: rail.agentRunning ? "● Active" : (rail.checklist.length ? rail.doneCount + " / " + rail.checklist.length + " done" : "")
                        font.family: "Google Sans"
                        font.pixelSize: 11
                        color: rail.agentRunning ? "#FFAA7A" : "#8E8379"
                    }
                }
                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: checkCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: checkCol
                        width: parent.width
                        spacing: 4

                        Text {
                            visible: rail.checklist.length === 0
                            Layout.fillWidth: true
                            text: rail.agentRunning ? "Claude is working…" : "Claude's task list shows up here"
                            font.family: "Google Sans"
                            font.pixelSize: 12
                            color: "#8E8379"
                            wrapMode: Text.WordWrap
                        }

                        Repeater {
                            model: rail.checklist.map(t => t.status === "completed"
                                ? { mark: "✓", label: t.text, col: "#92CF94" }
                                : (t.status === "in_progress"
                                    ? { mark: "●", label: t.text, col: "#FFAA7A" }
                                    : { mark: "○", label: t.text, col: "#C8BEB4" }))
                            delegate: RowLayout {
                                id: chkRow
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredHeight: 26
                                spacing: 8
                                Text {
                                    text: chkRow.modelData.mark
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 11
                                    color: chkRow.modelData.col
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: chkRow.modelData.label
                                    font.family: "Google Sans"
                                    font.pixelSize: 13
                                    color: chkRow.modelData.col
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
