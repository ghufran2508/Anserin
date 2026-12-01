import QtQuick
import "../../../"

Item {
    id: nodeItem
    property var hostView: null
    required property int index
    required property string uid
    required property string name
    required property string subtitle
    required property int sig
    required property string icon
    required property bool locked
    required property bool saved
    required property bool connected
    required property string lockState
    required property bool isBt
    required property real nx
    required property real ny
    required property real nScale
    required property real nOpacity

    readonly property bool isHovered: hostView ? (!hostView.interactionLocked && hostView.hoveredId === uid) : false
    readonly property bool isSelected: hostView ? (hostView.drawerNodeId === uid || hostView.actionTargetId === uid) : false
    readonly property bool showGlassPill: isHovered || isSelected

    property real hoverBoost: (isHovered || isSelected) ? 1.07 : 1.0
    Behavior on hoverBoost { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

    x: nx
    y: ny
    width: 1; height: 1
    z: showGlassPill ? 32 : (connected ? 20 : 14)
    scale: nScale * (hostView ? hostView.nodeZoomComp : 1.0) * hoverBoost
    opacity: nOpacity
    visible: nOpacity > 0.02

    // Soft atmospheric star glow behind node anchor
    Rectangle {
        x: -width * 0.5; y: -height * 0.5
        width: (nodeItem.connected || nodeItem.showGlassPill) ? 28 : 18
        height: width; radius: width * 0.5
        color: {
            if (nodeItem.lockState === "error") return Qt.alpha(ThemeBackend.red, 0.32);
            if (nodeItem.lockState === "unlocked") return Qt.alpha(ThemeBackend.green, 0.32);
            if (nodeItem.connected) return Qt.rgba(0.96, 0.78, 0.48, 0.32);
            if (nodeItem.showGlassPill) return Qt.rgba(1.0, 0.94, 0.80, 0.26);
            return Qt.rgba(1.0, 1.0, 1.0, 0.14);
        }
    }

    // Crisp luminous star core dot
    Rectangle {
        x: -width * 0.5; y: -height * 0.5
        width: (nodeItem.connected || nodeItem.showGlassPill) ? 9.5 : 7.0
        height: width; radius: width * 0.5
        color: {
            if (nodeItem.lockState === "error") return ThemeBackend.red;
            if (nodeItem.lockState === "unlocked") return ThemeBackend.green;
            if (nodeItem.connected && nodeItem.hostView) return nodeItem.hostView.goldBright;
            return "#ffffff";
        }
        border.width: nodeItem.connected ? 1.2 : 0
        border.color: nodeItem.hostView ? nodeItem.hostView.goldAccent : "#f5c278"
    }

    // Clean upright minimal label + translucent obsidian glass pill on hover/focus
    Rectangle {
        id: labelPill
        anchors.horizontalCenter: parent.horizontalCenter
        y: 9
        width: labelCol.implicitWidth + (nodeItem.showGlassPill ? 18 : 10)
        height: labelCol.implicitHeight + (nodeItem.showGlassPill ? 10 : 4)
        radius: 8
        color: nodeItem.showGlassPill ? Qt.rgba(0.05, 0.05, 0.07, 0.88) : "transparent"
        border.width: nodeItem.showGlassPill ? 1 : 0
        border.color: {
            if (nodeItem.lockState === "error") return ThemeBackend.red;
            if (nodeItem.lockState === "unlocked") return ThemeBackend.green;
            if (nodeItem.connected || nodeItem.isSelected) return Qt.rgba(0.96, 0.82, 0.56, 0.65);
            return Qt.rgba(1.0, 1.0, 1.0, 0.30);
        }
        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on border.color { ColorAnimation { duration: 150 } }

        Column {
            id: labelCol
            anchors.centerIn: parent
            spacing: 1

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 4

                Text {
                    visible: nodeItem.isBt || nodeItem.lockState !== "none"
                    anchors.verticalCenter: parent.verticalCenter
                    text: {
                        if (nodeItem.isBt) return nodeItem.icon !== "" ? nodeItem.icon : "󰂯";
                        if (nodeItem.lockState === "unlocked" || nodeItem.lockState === "saved") return "󰌿";
                        return "󰌾";
                    }
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: 10
                    color: {
                        if (nodeItem.lockState === "error") return ThemeBackend.red;
                        if (nodeItem.lockState === "unlocked") return ThemeBackend.green;
                        if (nodeItem.connected && nodeItem.hostView) return nodeItem.hostView.goldAccent;
                        return Qt.rgba(0.88, 0.90, 0.95, 0.82);
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: nodeItem.name
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: 13
                    font.weight: (nodeItem.connected || nodeItem.showGlassPill) ? Font.DemiBold : Font.Medium
                    color: (nodeItem.connected && nodeItem.hostView) ? nodeItem.hostView.goldBright : "#f5f6fa"
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: nodeItem.subtitle
                font.family: ThemeBackend.fontFamily
                font.pixelSize: 10
                color: nodeItem.connected
                    ? Qt.rgba(0.95, 0.82, 0.58, 0.86)
                    : Qt.rgba(0.76, 0.78, 0.84, 0.72)
            }
        }
    }

    MouseArea {
        x: -Math.max(26, labelPill.width * 0.5)
        y: -15
        width: Math.max(52, labelPill.width)
        height: labelPill.height + 26
        hoverEnabled: nodeItem.hostView ? !nodeItem.hostView.interactionLocked : false
        enabled: nodeItem.hostView ? (nodeItem.hostView.active && nodeItem.hostView.entranceReady && !nodeItem.hostView.interactionLocked && nodeItem.nOpacity > 0.14) : false
        cursorShape: (nodeItem.hostView && nodeItem.hostView.interactionLocked) ? Qt.ArrowCursor : Qt.PointingHandCursor
        onEntered: {
            if (!nodeItem.hostView || nodeItem.hostView.interactionLocked) return;
            nodeItem.hostView.hoveredId = nodeItem.uid;
            if (nodeItem.hostView.store) nodeItem.hostView.store.playHoverProfile();
        }
        onExited: {
            if (nodeItem.hostView && nodeItem.hostView.hoveredId === nodeItem.uid) nodeItem.hostView.hoveredId = "";
        }
        onClicked: { if (nodeItem.hostView) nodeItem.hostView.triggerNodeClick(nodeItem.uid); }
    }
}
