import QtQuick
import QtQuick.Layouts
import "../../"

// Individual pinned application button inside Dock's GridLayout (hover cascade, drag reorder/remove, launch pop).
Item {
    id: dockButton
    property var hostWin
    property var hostContainer
    property var appsModel
    property Item overlayLayer
    required property int index
    required property string name
    required property string icon
    required property string desktop_id


    implicitWidth: hostWin.s(hostWin.dockElementSize)
    implicitHeight: hostWin.s(hostWin.dockElementSize)
    Layout.preferredWidth: hostWin.s(hostWin.dockElementSize)
    Layout.preferredHeight: hostWin.s(hostWin.dockElementSize)
    Layout.alignment: Qt.AlignCenter
    z: (dockButton.isBeingDragged || hostWin.dragSourceIndex === index) ? 99999 : Math.round(btnShape.scale * 100)

    property int itemIndex: index
    property real popScale: 1.0
    property real flashOpacity: 0.0
    property color btnColor: ThemeBackend.surface0
    property int cornerRadius: Math.round(hostWin.s(hostWin.dockElementSize) * 0.28)
    property bool isDropTarget: hostWin.dropTargetIndex === index && hostWin.dragSourceIndex !== index
    property bool isBeingDragged: btnMa.drag.active
    property int btnSize: hostWin.s(hostWin.dockElementSize)

    readonly property bool canHoverScale: !hostWin.editMode && hostWin.dragSourceIndex === -1 && !btnMa.drag.active
    readonly property real maxHoverScale: hostWin.dockHoverScaleMultiplier
    readonly property real hoverScaleDelta: Math.max(0.0, maxHoverScale - 1.0)

    property real baseHoverScale: {
        if (!canHoverScale || hostContainer.hoveredItemIndex < 0) return 1.0;
        let diff = Math.abs(dockButton.itemIndex - hostContainer.hoveredItemIndex);
        if (diff === 0) return maxHoverScale;
        if (hostWin.dockCascadeScale) {
            if (diff === 1) return 1.0 + hoverScaleDelta * 0.45;
            if (diff === 2) return 1.0 + hoverScaleDelta * 0.15;
        }
        return 1.0;
    }

    property real targetScale: {
        let s = baseHoverScale;
        if (btnMa.pressed && canHoverScale) {
            return s > 1.0 ? (s * 1.04) : 1.06;
        }
        return s;
    }

    property real animSpread: {
        if (!canHoverScale || hostContainer.hoveredItemIndex < 0) return 0.0;
        let diff = itemIndex - hostContainer.hoveredItemIndex;
        if (diff === 0) return 0.0;
        let sign = diff > 0 ? 1.0 : -1.0;
        let d = Math.abs(diff);
        let maxAllowedShift = Math.min(hostWin.s(10), dockButton.btnSize * hoverScaleDelta * 0.65);
        if (hostWin.dockCascadeScale) {
            let shift = (d === 1) ? (maxAllowedShift * 0.70) : maxAllowedShift;
            return sign * shift;
        } else {
            return (d === 1) ? (sign * maxAllowedShift * 0.45) : 0.0;
        }
    }

    property real animLift: {
        if (!canHoverScale || targetScale <= 1.0) return 0.0;
        let liftProgress = (targetScale - 1.0) / Math.max(0.01, maxHoverScale - 1.0);
        return hostWin.s(5) * Math.min(1.0, Math.max(0.0, liftProgress));
    }

    property real targetOffsetX: {
        if (hostWin.isVertical) {
            if (hostWin.dockPosition === "left") return animLift;
            if (hostWin.dockPosition === "right") return -animLift;
            return 0.0;
        } else {
            return animSpread;
        }
    }

    property real targetOffsetY: {
        if (hostWin.isVertical) {
            if (hostWin.dockPosition === "top") return animLift;
            if (hostWin.dockPosition === "bottom") return -animLift;
            return 0.0;
        } else {
            if (hostWin.dockPosition === "bottom") return -animLift;
            if (hostWin.dockPosition === "top") return animLift;
            return 0.0;
        }
    }

    property real currentOffsetX: btnMa.drag.active ? 0 : targetOffsetX
    property real currentOffsetY: btnMa.drag.active ? 0 : targetOffsetY

    Behavior on currentOffsetX {
        enabled: hostWin.initialized && !hostWin.positionChanging
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
    }
    Behavior on currentOffsetY {
        enabled: hostWin.initialized && !hostWin.positionChanging
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.fill: parent
        visible: dockButton.isBeingDragged
        radius: dockButton.cornerRadius
        color: Qt.alpha(ThemeBackend.surface0, 0.25)
        border.color: Qt.alpha(ThemeBackend.mauve, 0.5)
        border.width: 1
    }

    Rectangle {
        id: dropIndicator
        anchors.fill: parent
        anchors.margins: -hostWin.s(3)
        radius: dockButton.cornerRadius + hostWin.s(3)
        color: "transparent"
        border.color: ThemeBackend.mauve
        border.width: 2
        visible: dockButton.isDropTarget
        opacity: dockButton.isDropTarget ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 150 } }
    }

    Item {
        id: floatWrapper
        anchors.fill: !btnMa.drag.active ? parent : undefined
        width: dockButton.btnSize
        height: dockButton.btnSize
        z: btnMa.drag.active ? 999999 : 1

        transform: Translate {
            id: buttonTransform
            x: dockButton.currentOffsetX
            y: dockButton.currentOffsetY
        }

        Drag.active: btnMa.drag.active
        Drag.source: dockButton
        Drag.hotSpot.x: width / 2
        Drag.hotSpot.y: height / 2

        states: [
            State {
                when: btnMa.drag.active
                ParentChange { target: floatWrapper; parent: dockButton.overlayLayer }
                PropertyChanges {
                    target: floatWrapper
                    width: dockButton.btnSize
                    height: dockButton.btnSize
                    scale: 1.15
                    opacity: 0.92
                    z: 999999
                }
            }
        ]

        Rectangle {
            id: btnShape
            anchors.fill: parent
            radius: dockButton.cornerRadius
            clip: true
            color: btnMa.pressed ? Qt.darker(dockButton.btnColor, 1.12) : (btnMa.containsMouse ? Qt.lighter(dockButton.btnColor, 1.12) : dockButton.btnColor)

            Behavior on color { ColorAnimation { duration: 180 } }

            transformOrigin: Item.Center

            scale: dockButton.targetScale * dockButton.popScale
            Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

            SequentialAnimation {
                id: btnPopAnim
                NumberAnimation { target: dockButton; property: "popScale"; to: 1.1; duration: 110; easing.type: Easing.OutQuad }
                NumberAnimation { target: dockButton; property: "popScale"; to: 1.0; duration: 420; easing.type: Easing.OutQuint }
            }

            Image {
                id: appIcon
                anchors.fill: parent
                anchors.margins: hostWin.s(Math.round(hostWin.dockElementSize * 0.14))
                fillMode: Image.PreserveAspectFit
                asynchronous: false
                smooth: true
                mipmap: true
                property bool failedLoad: false

                visible: source !== "" && status === Image.Ready && !failedLoad

                source: {
                    let ic = dockButton.icon || "";
                    if (!ic) return "";
                    if (ic.startsWith("file://") || ic.startsWith("image://") || ic.startsWith("http://") || ic.startsWith("https://")) return ic;
                    return ic.startsWith("/") ? "file://" + ic : "image://icon/" + ic;
                }

                onStatusChanged: {
                    if (status === Image.Error) failedLoad = true;
                }
            }

            Text {
                anchors.centerIn: parent
                visible: appIcon.source === "" || appIcon.failedLoad || appIcon.status === Image.Error
                text: dockButton.name ? dockButton.name.charAt(0).toUpperCase() : "?"
                font.family: ThemeBackend.fontFamily
                font.pixelSize: hostWin.s(Math.round(hostWin.dockElementSize * 0.42))
                font.weight: Font.Bold
                color: ThemeBackend.text
            }

            Rectangle {
                anchors.fill: parent
                radius: dockButton.cornerRadius
                color: "#ffffff"
                opacity: dockButton.flashOpacity
                PropertyAnimation on opacity {
                    id: btnFlashAnim
                    to: 0
                    duration: 400
                    easing.type: Easing.OutExpo
                }
            }
        }

        MouseArea {
            id: btnMa
            anchors.fill: parent
            anchors.margins: -Math.max(hostContainer.itemSpacing / 2, (btnShape.scale - 1.0) * dockButton.btnSize / 2)
            hoverEnabled: true
            cursorShape: (hostWin.editMode || inDragHold)
                ? (drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor)
                : Qt.PointingHandCursor

            property bool inDragHold: false
            pressAndHoldInterval: 350

            drag.target: floatWrapper
            drag.axis: Drag.XAndYAxis
            drag.threshold: (hostWin.editMode || inDragHold) ? 5 : 99999

            onEntered: {
                hostContainer.cancelHoverReset();
                if (dockButton.canHoverScale) {
                    hostContainer.hoveredItemIndex = dockButton.itemIndex;
                }
            }

            onExited: {
                if (hostContainer.hoveredItemIndex === dockButton.itemIndex) {
                    hostContainer.checkHoverReset();
                }
            }

            onPressed: {
                inDragHold = false;
                if (hostWin.editMode) {
                    hostWin.dragSourceIndex = dockButton.itemIndex;
                    hostWin.dropTargetIndex = dockButton.itemIndex;
                    if (typeof Sounds !== "undefined") {
                        Sounds.playSfx("guide/barconfig/out.wav");
                    }
                }
            }

            onPressAndHold: {
                inDragHold = true;
                if (!hostWin.editMode) {
                    hostWin.setEditMode(true);
                }
                hostWin.dragSourceIndex = dockButton.itemIndex;
                hostWin.dropTargetIndex = dockButton.itemIndex;
                if (typeof Sounds !== "undefined") {
                    Sounds.playSfx("guide/barconfig/out.wav");
                }
            }

            onPositionChanged: function(mouse) {
                if ((hostWin.editMode || inDragHold) && drag.active) {
                    let pt = mapToItem(hostContainer, mouse.x, mouse.y);
                    hostWin.dropTargetIndex = hostContainer.calculateDropIndex(pt.x, pt.y);
                }
            }

            onReleased: {
                let wasHold = inDragHold;
                inDragHold = false;
                if (hostWin.editMode || wasHold) {
                    let wasDragging = drag.active;
                    floatWrapper.Drag.drop();
                    if (wasDragging) {
                        let pt = btnMa.mapToItem(hostContainer, btnMa.mouseX, btnMa.mouseY);
                        let fwPos = floatWrapper.mapToItem(hostContainer, 0, 0);
                        let completelyOutside = (fwPos.x + floatWrapper.width <= 0 || fwPos.x >= hostContainer.width ||
                                                 fwPos.y + floatWrapper.height <= 0 || fwPos.y >= hostContainer.height) ||
                                                (pt.x < -hostWin.s(16) || pt.x > hostContainer.width + hostWin.s(16) ||
                                                 pt.y < -hostWin.s(16) || pt.y > hostContainer.height + hostWin.s(16));
                        if (completelyOutside) {
                            if (typeof Sounds !== "undefined") {
                                Sounds.playSfx("guide/barconfig/in.wav");
                            }
                            if (dockButton.desktop_id && dockButton.desktop_id !== "") {
                                hostWin.removeAppByDesktopId(dockButton.desktop_id);
                            } else if (hostWin.dragSourceIndex >= 0 && hostWin.dragSourceIndex < appsModel.count) {
                                appsModel.remove(hostWin.dragSourceIndex, 1);
                                hostWin.saveApps();
                            }
                        } else if (hostWin.dragSourceIndex !== -1 && hostWin.dropTargetIndex !== -1 && hostWin.dragSourceIndex !== hostWin.dropTargetIndex) {
                            if (typeof Sounds !== "undefined") {
                                Sounds.playSfx("guide/barconfig/in.wav");
                            }
                            appsModel.move(hostWin.dragSourceIndex, hostWin.dropTargetIndex, 1);
                            hostWin.saveApps();
                        } else if (typeof Sounds !== "undefined") {
                            Sounds.playSfx("guide/barconfig/in.wav");
                        }
                    }
                    hostWin.dragSourceIndex = -1;
                    hostWin.dropTargetIndex = -1;
                    floatWrapper.x = 0;
                    floatWrapper.y = 0;
                }
            }

            onClicked: {
                if (hostWin.editMode || inDragHold || drag.active) return;
                btnPopAnim.start();
                dockButton.flashOpacity = 0.4;
                btnFlashAnim.start();
                if (typeof Sounds !== "undefined") {
                    Sounds.playSfx("reusables/iconbutton/click.wav");
                }
                hostWin.launchApp(dockButton.desktop_id);
            }
        }
    }
}
