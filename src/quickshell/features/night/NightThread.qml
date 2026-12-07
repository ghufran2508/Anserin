import QtQuick
import "../../"
import "."

// Names hung on a thread, with a star that runs along it to the one in use. names: [{ id, name }]
Item {
    id: root
    property var names: []
    property int current: 0
    property real gap: 53.5
    property int textSize: 15
    signal picked(int index)
    signal rightPicked(int index, Item rowItem)
    width: 140
    height: names.length * gap

    Rectangle { x: 8; y: root.gap / 2; width: 1; height: Math.max(0, (root.names.length - 1) * root.gap); color: Night.hair }
    Repeater {
        model: root.names
        Item {
            id: row
            required property var modelData
            required property int index
            readonly property bool on: index === root.current
            y: index * root.gap
            width: root.width; height: root.gap
            Rectangle { x: 6; anchors.verticalCenter: parent.verticalCenter; width: 5; height: 5; radius: 2.5; color: "#aeb9bf" }
            NightText {
                x: 32; width: parent.width - x; anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.name
                font.pixelSize: root.textSize
                color: row.on || area.containsMouse ? Night.text : Night.sub
                Behavior on color { ColorAnimation { duration: 250 } }
            }
            MouseArea {
                id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: (e) => { if (e.button === Qt.RightButton) root.rightPicked(row.index, row); else root.picked(row.index); }
            }
        }
    }
    property double lastMoveMs: 0
    property int starMs: 220
    onCurrentChanged: {
        const now = Date.now(), dt = now - lastMoveMs;
        lastMoveMs = now;
        starMs = dt < 130 ? 85 : dt < 280 ? 140 : 220;
    }
    NightStar {
        size: 14
        x: 8.5 - width / 2
        y: (root.current + 0.5) * root.gap - height / 2
        visible: root.current >= 0 && root.current < root.names.length
        Behavior on y { NumberAnimation { duration: root.starMs; easing.type: Easing.OutCubic } }
    }
}
