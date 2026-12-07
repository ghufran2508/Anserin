import QtQuick
import "../../"
import "."

NightRow {
    id: root
    used: root.src.interactive ? go.width : Math.min(fact.implicitWidth, width * 0.65)
    NightButton { id: go; visible: root.src.interactive; anchors.right: parent.right; y: 6; solid: true; hug: 16; text: root.src.actionText; onClicked: root.src.triggered() }
    NightText { id: fact; visible: !root.src.interactive; anchors.right: parent.right; width: root.used; height: 50; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; text: root.src.actionText; weight: Font.Medium }
    MouseArea { anchors.fill: parent; z: -1; enabled: root.src.interactive; cursorShape: Qt.PointingHandCursor; onClicked: root.src.triggered() }
}
