import QtQuick

// Processes / Apps segmented pill option for BubbleMonitor.
Item {
    id: seg
    property var pageRef
    property var shellRef
    property string label: ""
    property string value: ""
    readonly property bool on: pageRef ? pageRef.mode === value : false
    width: segText.implicitWidth + 28; height: 32
    Text {
        id: segText; anchors.centerIn: parent; text: seg.label
        font.family: seg.shellRef.fMono; font.pixelSize: 12
        color: seg.on || segMa.containsMouse ? seg.shellRef.cText : seg.shellRef.cMuted
        Behavior on color { ColorAnimation { duration: 200 } }
    }
    MouseArea { id: segMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: seg.pageRef.mode = seg.value }
}
