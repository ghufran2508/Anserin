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
        NightButton { anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; icon: "󰍴"; enabled: root.src.value > root.src.from; onClicked: { valPop.restart(); root.src.changed(Math.max(root.src.from, root.src.value - root.src.step)); } }
        NightText {
            id: valTxt
            height: 50; width: Math.max(56, implicitWidth + 12)
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            text: root.src.valueText; weight: Font.Medium
            SequentialAnimation {
                id: valPop
                NumberAnimation { target: valTxt; property: "scale"; from: 1; to: 1.35; duration: 110; easing.type: Easing.OutQuad }
                NumberAnimation { target: valTxt; property: "scale"; to: 1; duration: 160; easing.type: Easing.OutCubic }
            }
        }
        NightButton { anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; icon: "󰐕"; enabled: root.src.value < root.src.to; onClicked: { valPop.restart(); root.src.changed(Math.min(root.src.to, root.src.value + root.src.step)); } }
    }
}
