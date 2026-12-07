import QtQuick
import "../../"
import "."

NightRow {
    id: root
    used: row.width
    Row {
        id: row
        anchors.right: parent.right; anchors.rightMargin: -8
        height: 50
        spacing: 2
        NightButton { anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; icon: "󰍴"; enabled: root.src.value > root.src.from; onClicked: root.src.changed(Math.max(root.src.from, root.src.value - root.src.step)) }
        NightText { height: 50; width: Math.max(56, implicitWidth + 12); horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: root.src.valueText; weight: Font.Medium }
        NightButton { anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; icon: "󰐕"; enabled: root.src.value < root.src.to; onClicked: root.src.changed(Math.min(root.src.to, root.src.value + root.src.step)) }
    }
}
