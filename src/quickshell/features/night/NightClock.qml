import QtQuick
import "../../"
import "."

// The time, large, with AP (top) and SS (bottom) beside it when enabled in Time & Date, and the day at the right.
Item {
    id: root
    property int size: 76
    height: size
    readonly property bool showAp: DateTime.amPm !== ""
    readonly property bool showSec: DateTime.hasSeconds && DateTime.second !== ""
    readonly property int numSize: (showAp || showSec) && size > 88 ? Math.round(size * 0.80) : size
    readonly property string hourText: {
        if (!DateTime.is12Hour) return DateTime.hour;
        const h12 = (DateTime.now.getHours() % 12) || 12;
        return DateTime.hourFormat.length >= 2 ? String(h12).padStart(2, "0") : String(h12);
    }

    Row {
        x: -4
        height: root.size
        spacing: root.numSize > 78 ? 6 : 8
        NightNum {
            id: num
            anchors.verticalCenter: parent.verticalCenter
            size: root.numSize; text: root.hourText + ":" + DateTime.minute
        }
        Column {
            visible: root.showAp || root.showSec
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.max(2, Math.round(root.numSize * 0.04))
            NightText {
                visible: root.showAp
                text: DateTime.amPm
                font.pixelSize: Math.max(13, Math.round(root.numSize * 0.21))
                weight: Font.DemiBold
                color: Night.accent
            }
            NightText {
                visible: root.showSec
                text: DateTime.second
                font.pixelSize: Math.max(14, Math.round(root.numSize * 0.24))
                weight: Font.Medium
                color: Night.sub
                font.features: ({ "tnum": 1 })
            }
        }
    }
    Column {
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.bottomMargin: root.size > 90 ? 14 : 8
        NightText { anchors.right: parent.right; text: DateTime.dayName; weight: Font.Medium }
        NightText { anchors.right: parent.right; text: DateTime.month + " " + parseInt(DateTime.day); color: Night.sub }
    }
}
