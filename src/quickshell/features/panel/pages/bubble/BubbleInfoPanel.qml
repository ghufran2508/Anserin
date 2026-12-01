import QtQuick
import "../../../../"
import "."
import "BubbleLogic.js" as B

// Sliding detail sheet hosting two cross-animating BubbleInfoPage instances.
Rectangle {
    id: infoPanel
    property var pageRef
    property var shellRef
    property var d: pageRef ? pageRef.info : null
    property bool big: shellRef ? shellRef.full : false
    property bool closable: true
    property bool moving: true
    property var oldD: null
    property bool flip: false
    property string lastKey: ""
    property var lastD: null
    property real swap: 1
    property int dir: 1

    onDChanged: {
        const k = d ? (d.id || d.kind) : "";
        if (k === "") { lastKey = ""; lastD = null; return; }
        if (lastKey !== "" && k !== lastKey) {
            oldD = lastD; flip = !flip;
            dir = pageRef ? pageRef.swapDir : 1;
            if (pageRef) pageRef.swapDir = 1;
            swapAnim.restart();
        }
        lastKey = k; lastD = d;
    }

    NumberAnimation { id: swapAnim; target: infoPanel; property: "swap"; from: 0; to: 1; duration: 460; easing.type: Easing.OutCubic }
    color: Qt.alpha(ThemeBackend.mantle, 0.96)
    clip: true

    MouseArea { anchors.fill: parent; enabled: infoPanel.closable; acceptedButtons: Qt.AllButtons; onWheel: (w) => w.accepted = true }

    Repeater {
        model: 2
        BubbleInfoPage {
            required property int index
            pageRef: infoPanel.pageRef
            shellRef: infoPanel.shellRef
            readonly property bool live: (index === 1) === infoPanel.flip
            x: 22; width: infoPanel.width - 44
            y: live ? 22 + 80 * infoPanel.dir * (1 - infoPanel.swap) : 22 - 80 * infoPanel.dir * infoPanel.swap
            opacity: live ? B.clamp((infoPanel.swap - 0.12) * 1.8, 0, 1) : B.clamp(1 - infoPanel.swap * 2.4, 0, 1)
            visible: live || infoPanel.swap < 1
            d: live ? infoPanel.d : infoPanel.oldD
            big: infoPanel.big
            moving: infoPanel.moving
        }
    }

    Rectangle {
        visible: infoPanel.closable
        anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 16
        width: 32; height: 32; radius: 16; color: xMa.containsMouse ? infoPanel.shellRef.cLine : "transparent"
        Behavior on color { ColorAnimation { duration: 140 } }
        Text { anchors.centerIn: parent; text: "󰅖"; font.family: ThemeBackend.iconFont; font.pixelSize: 14; color: infoPanel.shellRef.cText }
        MouseArea { id: xMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: infoPanel.pageRef.closeOverlay() }
    }
}
