import QtQuick
import "../../"
import "."

// The frame of the settings in the night looks: the categories on their thread, and the open one's title and parts.
// `app` is SmartControl, which keeps where it is (catIdx, subIdx) and opens what is picked.
Item {
    id: root
    property var app
    readonly property real side: app.thread ? 160 : 0     // where the settings themselves start

    NightThread {
        visible: root.app.thread
        y: 10; width: 136
        names: root.app.categories
        current: root.app.catIdx
        gap: Math.min(48, (root.height - 20) / Math.max(1, root.app.categories.length))
        onPicked: (i) => root.app.selectCategory(i, true)
        NightWheel {
            onStepped: (d) => {
                const n = root.app.categories.length;
                if (n > 0) root.app.selectCategory((root.app.catIdx + d + n) % n, false);
            }
        }
    }
    Item {
        x: root.side; width: root.width - x; height: 56
        NightText { anchors.verticalCenter: parent.verticalCenter; width: parent.width - subs.width - 10; text: root.app.curCat.name; font.pixelSize: 34; weight: Font.Medium; font.letterSpacing: -0.7 }
        Row {
            id: subs
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Repeater {
                model: root.app.curCat.subtabs
                NightButton { required property var modelData; required property int index; hug: 14; text: modelData.name; on: index === root.app.subIdx; onClicked: root.app.selectSub(index) }
            }
        }
    }
}
