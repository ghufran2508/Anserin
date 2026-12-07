import QtQuick
import "../../"
import "."

NightRow {
    id: root
    readonly property bool waiting: src.listening && src.peakList.length === 0
    used: Math.min(keys.implicitWidth, width * 0.6)
    NightText {
        id: keys
        anchors.right: parent.right; height: 50; width: root.used
        horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter
        text: root.waiting ? "Hold the keys, Esc cancels" : root.src.keyParts.map(k => k.length > 1 ? k[0] + k.slice(1).toLowerCase() : k).join(" + ")
        color: root.src.listening || area.containsMouse ? Night.accent : Night.sub
        Behavior on color { ColorAnimation { duration: 200 } }
    }
    MouseArea {
        id: area
        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        onClicked: { if (!root.src.listening) root.src.arm(); else if (root.src.peakList.length > 0) root.src.commitPeak(); else root.src.cancel(); }
    }
}
