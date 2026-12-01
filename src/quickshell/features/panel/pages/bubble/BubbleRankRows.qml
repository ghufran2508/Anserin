import QtQuick
import "."
import "BubbleLogic.js" as B

// Ranked process/app list rows with optional bar and click-to-open navigation.
Column {
    id: ranks
    property var pageRef
    property var shellRef
    property var rows: []
    width: parent ? parent.width : 0
    Repeater {
        model: ranks.rows.length
        Item {
            id: rankRow
            required property int index
            readonly property var it: ranks.rows[index] || ({ name: "" })
            readonly property bool bar: it.frac !== undefined
            readonly property real nameW: bar ? Math.min(160, width * 0.36) : width - 16
            width: ranks.width; height: 30
            Rectangle {
                x: -8; width: parent.width + 16; height: parent.height; radius: 10
                color: Qt.alpha(ranks.pageRef.fg, rankMa.containsMouse && rankRow.it.id ? 0.08 : 0)
                Behavior on color { ColorAnimation { duration: 120 } }
            }
            Text {
                width: rankRow.nameW; anchors.verticalCenter: parent.verticalCenter; text: rankRow.it.name; elide: Text.ElideRight
                font.family: ranks.shellRef.fMono; font.pixelSize: 13; color: ranks.pageRef.fg
            }
            Rectangle {
                visible: rankRow.bar
                x: rankRow.nameW + 14; anchors.verticalCenter: parent.verticalCenter
                width: Math.max(0, parent.width - x - rankVal.implicitWidth - 14); height: 4; radius: 2; color: Qt.alpha(ranks.pageRef.fg, 0.1)
                Rectangle {
                    width: parent.width * B.clamp(rankRow.it.frac || 0, 0, 1); height: 4; radius: 2; color: ranks.pageRef.fgAccent
                    Behavior on width { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
                }
            }
            BubbleFlowText {
                id: rankVal; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; target: rankRow.it.val || ""
                font.family: ranks.shellRef.fMono; font.pixelSize: 13; color: ranks.pageRef.fg
            }
            MouseArea {
                id: rankMa; anchors.fill: parent; hoverEnabled: true; enabled: !!rankRow.it.id
                cursorShape: Qt.PointingHandCursor; onClicked: ranks.pageRef.openId(rankRow.it.id)
            }
        }
    }
}
