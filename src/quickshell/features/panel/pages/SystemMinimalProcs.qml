import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../../"
import "../../../ui/expressive"
import "."

// System Minimal's busiest processes (bottom left), by CPU or RAM. The handle at its top slides the hardware card
// away to show the top eight (sys.procsExpanded).
Rectangle {
    id: procs
    required property var sys
    radius: 20
    color: sys.cCard
    border.width: 1; border.color: sys.cOutline
    clip: true

    Rectangle {
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
        anchors.leftMargin: 18; anchors.rightMargin: 18; height: 1
        color: sys.isLight ? Qt.rgba(1, 1, 1, 0.65) : Qt.rgba(1, 1, 1, 0.09)
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.bottomMargin: 10; anchors.topMargin: 20
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            Text { text: "Top processes"; font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: Font.Bold; color: ThemeBackend.text }
            Item { Layout.fillWidth: true }
            Rectangle {
                height: 20; width: 78; radius: 10; color: sys.cSurf1
                Rectangle {
                    y: 2; width: 37; height: 16; radius: 8
                    x: 2 + sys.procSort * 37
                    Behavior on x { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                    color: sys.cAccentCont
                }
                Row {
                    anchors.fill: parent; anchors.margins: 2
                    Repeater {
                        model: ["CPU", "RAM"]
                        Item {
                            required property string modelData; required property int index
                            width: 37; height: 16
                            Text { anchors.centerIn: parent; text: modelData; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: sys.procSort === index ? sys.cAccent : ThemeBackend.subtext1 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (sys.procSort !== index) { Sounds.playSfx("reusables/draggable/tick.wav", 0.55); sys.procSort = index; } } }
                        }
                    }
                }
            }
        }

        Item {
            id: leftProcHost
            Layout.fillWidth: true; Layout.fillHeight: true; clip: true
            readonly property real rowGap: 5
            readonly property real rowH: Math.max(22, (height - rowGap * 3) / 4)

            Repeater {
                model: Math.min(4, sys.procItems.length)
                Rectangle {
                    id: lpRow
                    required property int index
                    readonly property var itemData: sys.procItems[index]
                    readonly property real targetFrac: sys.parseProcMetric(itemData)
                    readonly property color rCol: index === 0 ? sys.cAccent : sys.cAccent2

                    x: 0; width: leftProcHost.width; height: leftProcHost.rowH
                    y: index * (leftProcHost.rowH + leftProcHost.rowGap)
                    radius: 9; color: Qt.alpha(sys.cSurf1, 0.52); clip: true

                    Rectangle {
                        anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                        width: parent.width * lpRow.targetFrac
                        Behavior on width { SpringAnimation { spring: 6.5; damping: 0.58 } }
                        radius: 9
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Qt.alpha(lpRow.rCol, sys.isLight ? 0.14 : 0.12) }
                            GradientStop { position: 1.0; color: Qt.alpha(lpRow.rCol, sys.isLight ? 0.28 : 0.24) }
                        }
                        // Subtle luminous bottom hairline (never cuts across process text)
                        Rectangle {
                            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                            height: 1.5; radius: 1
                            color: Qt.alpha(lpRow.rCol, 0.50)
                            visible: parent.width > 8
                        }
                    }

                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 9; anchors.rightMargin: 9; spacing: 7
                        Rectangle { width: 5; height: 5; radius: 2.5; color: lpRow.rCol }
                        Text { text: lpRow.itemData ? (lpRow.itemData.name || "process") : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: lpRow.index === 0 ? Font.Bold : Font.Medium; color: ThemeBackend.text; Layout.fillWidth: true; elide: Text.ElideRight }
                        Text { text: lpRow.itemData && lpRow.itemData.threads ? (lpRow.itemData.threads + "t") : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; color: ThemeBackend.subtext1 }
                        Text { text: lpRow.itemData ? (lpRow.itemData.val || "—") : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: sys.procSort === 0 ? sys.cAccent : sys.cAccent2; Layout.preferredWidth: 44; horizontalAlignment: Text.AlignRight }
                    }
                }
            }
        }
    }

    // Vault shutter handle
    Item {
        x: 0; y: 3; width: parent.width; height: 16; z: 30
        Rectangle {
            anchors.centerIn: parent
            width: handleMa.containsMouse || sys.procsExpanded ? 62 : 44
            height: 4; radius: 2
            Behavior on width { SpringAnimation { spring: 10; damping: 0.5 } }
            color: sys.procsExpanded || handleMa.containsMouse ? sys.cAccent : Qt.alpha(ThemeBackend.subtext1, 0.50)
        }
        MouseArea {
            id: handleMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: { Sounds.playSfx("reusables/switch/sfx.wav", 0.65); sys.procsExpanded = !sys.procsExpanded; }
        }
    }
}
