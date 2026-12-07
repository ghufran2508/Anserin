import QtQuick
import "../../"
import "."

// One line of the settings: its name at the left, what sets it at the right (NightToggleRow and the others). `src` is
// the settings tile it stands in for; the tile keeps its values and signals.
Item {
    id: root
    property var src
    property alias title: name.text
    property real used: 0                // the width its control takes at the right
    anchors.fill: parent
    NightText {
        id: name
        y: 0; height: 50
        width: root.width - root.used - 16
        verticalAlignment: Text.AlignVCenter
        text: root.src ? root.src.title : ""
    }
}
