import QtQuick
import "../../"
import "."

// The time, large, with the day beside it.
Item {
    id: root
    property int size: 76
    height: size
    NightNum { x: -4; size: root.size; text: DateTime.hour + ":" + DateTime.minute }
    Column {
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.bottomMargin: root.size > 90 ? 14 : 8
        NightText { anchors.right: parent.right; text: DateTime.dayName + (DateTime.amPm !== "" ? ", " + DateTime.amPm : ""); weight: Font.Medium }
        NightText { anchors.right: parent.right; text: DateTime.month + " " + parseInt(DateTime.day); color: Night.sub }
    }
}
