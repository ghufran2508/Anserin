import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../../"
import "../../../ui/expressive"
import "."

// System Minimal's top right: the hardware card (memory, processor, graphics: SystemMinimalHardware) in front, and
// behind it the top eight processes, shown when the hardware card slides down (sys.doorProg).
Item {
    id: rightSlot
    required property var sys
    clip: true

    // Behind (z: 0): Top 8 Processes
    Rectangle {
        anchors.fill: parent
        z: 0; radius: 20
        color: sys.cCard; border.width: 1; border.color: sys.cOutline
        scale: 0.86 + 0.14 * sys.doorProg
        opacity: Math.min(1.0, sys.doorProg * 1.35)
        visible: sys.doorProg > 0.01

        ColumnLayout {
            anchors.fill: parent; anchors.margins: 12; spacing: 7
            RowLayout {
                Layout.fillWidth: true
                Text { text: "Top 8 processes"; font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: Font.Bold; color: ThemeBackend.text }
                Item { Layout.fillWidth: true }
                Rectangle {
                    width: 20; height: 20; radius: 10; color: sys.cSurf1
                    Text { anchors.centerIn: parent; text: "✕"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: ThemeBackend.subtext0 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Sounds.playSfx("reusables/clickbutton/click.wav", 0.65); sys.procsExpanded = false; } }
                }
            }
            Item {
                id: top8Host
                Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                readonly property real rowGap: 4
                readonly property real rowH: Math.max(20, (height - rowGap * 7) / 8)
                Repeater {
                    model: sys.procItems.length
                    Rectangle {
                        id: r8
                        required property int index
                        readonly property var itemData: sys.procItems[index]
                        x: 0; width: top8Host.width; height: top8Host.rowH
                        y: index * (top8Host.rowH + top8Host.rowGap)
                        radius: 8; color: Qt.alpha(sys.cSurf1, 0.50); clip: true
                        Rectangle {
                            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                            width: parent.width * sys.parseProcMetric(r8.itemData)
                            radius: 8
                            color: Qt.alpha(r8.index === 0 ? sys.cAccent : sys.cAccent2, sys.isLight ? 0.22 : 0.18)
                        }
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 6
                            Text { text: r8.itemData ? (r8.itemData.name || "process") : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: r8.index === 0 ? Font.Bold : Font.Medium; color: ThemeBackend.text; Layout.fillWidth: true; elide: Text.ElideRight }
                            Text { text: r8.itemData ? (r8.itemData.val || "—") : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: sys.procSort === 0 ? sys.cAccent : sys.cAccent2 }
                        }
                    }
                }
            }
        }
    }

    // Front (z: 10): Hardware Card (Memory / Processor / Graphics)
    Rectangle {
        x: 0
        y: sys.doorProg * rightSlot.height
        width: rightSlot.width
        height: rightSlot.height
        z: 10; radius: 20
        color: sys.cCard
        border.width: 1; border.color: sys.cOutline
        visible: sys.doorProg < 0.995
        clip: true

        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.leftMargin: 18; anchors.rightMargin: 18; height: 1
            color: sys.isLight ? Qt.rgba(1, 1, 1, 0.65) : Qt.rgba(1, 1, 1, 0.09)
        }

        SystemMinimalHardware {
            sys: rightSlot.sys
            anchors.fill: parent
            anchors.margins: 12
        }
    }
}
