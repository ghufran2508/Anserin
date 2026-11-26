import QtQuick
import "."

// Chart legend row (dot + gliding label) for BubbleMonitor detail pages.
Row {
    id: legend
    property var pageRef
    property var shellRef
    property var items: []
    spacing: 18
    Repeater {
        model: legend.items.length
        Row {
            required property int index
            readonly property var it: legend.items[index] || ({ t: "", a: 1 })
            spacing: 7
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 8; height: 8; radius: 4
                color: parent.it.a === 1 ? legend.pageRef.fgAccent : Qt.alpha(legend.pageRef.fg, parent.it.a)
            }
            BubbleFlowText { target: parent.it.t; font.family: legend.shellRef.fMono; font.pixelSize: 12; color: legend.pageRef.fg }
        }
    }
}
