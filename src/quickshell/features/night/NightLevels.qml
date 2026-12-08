import QtQuick
import "../../"
import "."

// The three levels on their threads.
Column {
    id: root
    property var desk                    // NightSwitches
    Repeater {
        model: root.desk.levels
        Item {
            id: level
            required property string modelData
            readonly property real value: root.desk.value(modelData)
            readonly property color railTone: modelData === "bri" ? Night.shadeWarm : modelData === "vol" ? Night.shadeDusk : Night.shadeMint
            width: root.width; height: 44
            NightIcon {
                id: ic
                width: 24; height: 44
                horizontalAlignment: Text.AlignLeft
                text: root.desk.icon(level.modelData)
                color: iconArea.containsMouse ? Night.text : Qt.alpha(level.railTone, 0.88)
                MouseArea {
                    id: iconArea
                    anchors.fill: parent; anchors.leftMargin: -8; anchors.rightMargin: -4
                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (level.modelData !== "bri") swell.play(level.value <= 0);
                        root.desk.flip(level.modelData);
                    }
                }
            }
            NightSwell { id: swell; target: ic }
            NightRail {
                x: 34; width: parent.width - 72; height: 44
                tone: level.railTone
                value: level.value / 100
                onPressed: root.desk.actions.hold(level.modelData)
                onMoved: (v) => root.desk.apply(level.modelData, v * 100)
                onReleased: root.desk.actions.release(level.modelData)
                onStepped: Sounds.playSfx("reusables/draggable/tick.wav", 0.6)
                onLockedFull: Sounds.playSfx("reusables/draggable/lock.wav", 0.65)
            }
            NightText {
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                text: Math.round(level.value); font.pixelSize: 14; color: Night.sub; font.features: ({ "tnum": 1 })
            }
        }
    }
}
