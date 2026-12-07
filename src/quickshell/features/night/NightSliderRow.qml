import QtQuick
import "../../"
import "."

NightRow {
    id: root
    used: 186 + num.width
    NightRail {
        x: parent.width - num.width - 186; width: 170; height: 50
        wheel: false
        value: root.src.value
        step: root.src.step
        onMoved: (v) => root.src.moved(v)
        onStepped: root.src.stepped()
        onReleased: root.src.released()
    }
    NightText {
        id: num
        anchors.right: parent.right; height: 50; width: Math.max(44, implicitWidth)
        horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
        text: root.src.valueText; font.pixelSize: 14; color: Night.sub
    }
}
