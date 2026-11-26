import QtQuick
import "."

// Two-column key/value facts grid for BubbleMonitor detail pages.
Grid {
    id: facts
    property var pageRef
    property var shellRef
    property var items: []
    property int valSize: 17
    width: parent ? parent.width : 0
    columns: 2
    rowSpacing: 14
    columnSpacing: 12
    Repeater {
        model: facts.items.length
        Column {
            required property int index
            readonly property var it: facts.items[index] || ({ lbl: "", val: "" })
            width: (facts.width - facts.columnSpacing) / 2
            spacing: 3
            Text { width: parent.width; elide: Text.ElideRight; text: parent.it.lbl; font.family: facts.shellRef.fMono; font.pixelSize: 12; color: Qt.alpha(facts.pageRef.fg, 0.62) }
            BubbleFlowText { width: parent.width; elide: Text.ElideRight; target: parent.it.val; font.family: facts.shellRef.fMono; font.pixelSize: facts.valSize; font.weight: Font.Medium; color: facts.pageRef.fg }
        }
    }
}
