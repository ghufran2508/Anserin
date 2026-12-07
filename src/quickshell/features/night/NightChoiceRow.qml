import QtQuick
import "../../"
import "."

// The choices stand beside the name, or below it when they do not fit there.
NightRow {
    id: root
    readonly property real wants: 50 + (beside ? 0 : pills.implicitHeight - 4)
    readonly property bool beside: measure.width + nameSize.width + 16 <= width
    used: beside ? measure.width : 0
    TextMetrics { id: nameSize; font.family: Night.font; font.pixelSize: 15; text: root.src ? root.src.title : "" }
    Row {
        id: measure
        visible: false
        Repeater { model: root.src ? root.src.options : []; NightButton { required property var modelData; text: String(modelData) } }
    }
    Flow {
        id: pills
        x: root.beside ? root.width - measure.width : 0
        y: root.beside ? 6 : 42
        width: root.beside ? measure.width + 1 : root.width
        Repeater {
            model: root.src ? root.src.options : []
            NightButton {
                required property var modelData
                required property int index
                text: String(modelData)
                width: Math.min(implicitWidth, pills.width)
                on: root.src.isSelected(index, text)
                onClicked: { if (root.src.multi) root.src.multiToggled(text); else root.src.picked(index); }
            }
        }
    }
}
