import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Effects
import "../../"
import "../../ui"

Item {
    id: clipDelegateWrapper

    property var hostWin: null
    property var listView: null
    property var dragCoordItem: null
    property int itemIndex: -1
    property string clipIdString: ""
    property string clipContent: ""
    property string clipType: "text"
    property bool clipPinned: false

    width: listView ? listView.width : 0
    height: clipDelegateCard.height
    z: isSelected ? 2 : 1

    property bool isSelected: listView ? (itemIndex === listView.currentIndex) : false

    scale: clipCardMa.pressed ? 0.98 : 1.0
    Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutQuint } }

    property bool itemExpanded: false
    property real itemExpandProgress: itemExpanded ? 1.0 : 0.0
    Behavior on itemExpandProgress {
        enabled: !clipCardMa.draggingV
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutQuart
            onRunningChanged: {
                if (!running && clipDelegateWrapper.isSelected && clipDelegateWrapper.listView) {
                    clipDelegateWrapper.listView.ensureVisible(clipDelegateWrapper.listView.currentIndex, true);
                }
            }
        }
    }

    onClipIdStringChanged: {
        itemExpanded = false;
        dragX = 0;
    }

    property real dragX: 0
    property bool isDismissing: false
    property real clearDelay: 0

    NumberAnimation {
        id: clearSlideAnim
        target: clipDelegateWrapper
        property: "dragX"
        to: clipDelegateWrapper.listView ? clipDelegateWrapper.listView.width * 1.2 : 600
        duration: 220
        easing.type: Easing.OutQuad
    }
    Timer {
        id: clearSlideTimer
        interval: clipDelegateWrapper.clearDelay
        onTriggered: clearSlideAnim.start()
    }
    function triggerClearSlide(delayMs) {
        clearDelay = delayMs;
        clearSlideTimer.start();
    }

    Text {
        id: textMeasure
        visible: false
        width: Math.max(10, (hostWin ? hostWin.baseLauncherWidth : 600) - (hostWin ? hostWin.s(96) : 96))
        text: clipDelegateWrapper.clipContent
        font.family: ThemeBackend.fontFamily
        font.pixelSize: hostWin ? hostWin.s(12) : 12
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
    }

    function toggleExpand() {
        if (!clipDelegateCard.canExpand) return;
        if (!itemExpanded && clipDelegateWrapper.clipType !== "image" && hostWin) {
            hostWin.fetchFullText(clipDelegateWrapper.clipIdString);
        }
        itemExpanded = !itemExpanded;
        itemExpandProgress = Qt.binding(() => itemExpanded ? 1.0 : 0.0);
    }

    onItemExpandedChanged: {
        if (itemExpanded) {
            if (listView) listView.currentIndex = itemIndex;
            if (clipDelegateWrapper.clipType !== "image" && hostWin && hostWin.expandedClipId !== clipIdString) {
                hostWin.fetchFullText(clipIdString);
            }
            if (listView) listView.ensureVisible(itemIndex, true);
        }
    }

    NumberAnimation {
        id: clipResetAnim
        target: clipDelegateWrapper
        property: "dragX"
        from: clipDelegateWrapper.dragX
        to: 0
        duration: 200
        easing.type: Easing.OutCubic
    }

    NumberAnimation {
        id: clipDismissAnim
        target: clipDelegateWrapper
        property: "dragX"
        from: clipDelegateWrapper.dragX
        to: 0
        duration: 200
        easing.type: Easing.OutQuad
        onFinished: {
            if (hostWin) hostWin.deleteClip(clipDelegateWrapper.clipIdString, clipDelegateWrapper.itemIndex);
        }
    }

    Rectangle {
        id: cardMask
        width: clipDelegateCard.width
        height: clipDelegateCard.height
        radius: clipDelegateCard.radius
        visible: false
        layer.enabled: clipDelegateCard.isImage
    }

    Rectangle {
        id: clipDelegateCard
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top

        layer.enabled: clipDelegateCard.isImage
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: cardMask
        }

        readonly property bool isImage: clipDelegateWrapper.clipType === "image"
        readonly property bool canExpand: {
            if (isImage) return true;
            let c = clipDelegateWrapper.clipContent;
            if (c.indexOf("\n") !== -1) return true;
            if (c.length > 45) return true;
            if (textMeasure.lineCount >= 2) return true;
            if (textMeasure.paintedHeight > (hostWin ? hostWin.s(18) : 18)) return true;
            return false;
        }
        readonly property real baseH: hostWin ? hostWin.s(52) : 52
        readonly property real expandedH: isImage ? (hostWin ? hostWin.s(250) : 250) : (hostWin ? hostWin.s(172) : 172)
        height: baseH + (expandedH - baseH) * clipDelegateWrapper.itemExpandProgress

        transform: Translate { x: clipDelegateWrapper.dragX }
        opacity: Math.max(0.0, 1.0 - (Math.abs(clipDelegateWrapper.dragX) / Math.max(1, clipDelegateCard.width * 0.75)))

        radius: Math.min(ThemeBackend.borderRadius, hostWin ? hostWin.s(12) : 12)
        color: {
            if (clipDelegateWrapper.isSelected) {
                return isImage ? ThemeBackend.surface0 : ThemeBackend.mauve;
            }
            return isImage ? ThemeBackend.surface0 : (clipCardMa.containsMouse ? Qt.lighter(ThemeBackend.surface1, 1.04) : ThemeBackend.surface1);
        }
        clip: true

        Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }

        Image {
            id: clipCardCropImg
            anchors.fill: parent
            source: (clipDelegateCard.isImage && clipDelegateWrapper.clipContent) ? (clipDelegateWrapper.clipContent.startsWith("file://") ? clipDelegateWrapper.clipContent : "file://" + clipDelegateWrapper.clipContent) : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            cache: false
            sourceSize: Qt.size(Math.round((hostWin ? hostWin.baseLauncherWidth : 600) * (Screen.devicePixelRatio || 1)), Math.round((hostWin ? hostWin.s(250) : 250) * (Screen.devicePixelRatio || 1)))
            visible: clipDelegateCard.isImage && opacity > 0.01
            opacity: 1.0 - (clipDelegateWrapper.itemExpandProgress * 0.85)
        }

        Image {
            id: clipCardFitImg
            anchors.fill: parent
            anchors.margins: (hostWin ? hostWin.s(6) : 6) * clipDelegateWrapper.itemExpandProgress
            source: (clipDelegateCard.isImage && clipDelegateWrapper.clipContent && clipDelegateWrapper.itemExpandProgress > 0.01) ? (clipDelegateWrapper.clipContent.startsWith("file://") ? clipDelegateWrapper.clipContent : "file://" + clipDelegateWrapper.clipContent) : ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            smooth: true
            cache: false
            sourceSize: Qt.size(Math.round((hostWin ? hostWin.baseLauncherWidth : 600) * (Screen.devicePixelRatio || 1)), Math.round((hostWin ? hostWin.s(250) : 250) * (Screen.devicePixelRatio || 1)))
            visible: clipDelegateCard.isImage && clipDelegateWrapper.itemExpandProgress > 0.01
            opacity: clipDelegateWrapper.itemExpandProgress
        }

        Rectangle {
            anchors.fill: parent
            radius: clipDelegateCard.radius
            color: Qt.rgba(0, 0, 0, clipCardMa.containsMouse ? 0.15 : 0.0)
            visible: clipDelegateCard.isImage
            Behavior on color { ColorAnimation { duration: 150 } }
        }

        Rectangle {
            id: imageSelectionBorder
            anchors.fill: parent
            radius: clipDelegateCard.radius
            color: "transparent"
            border.width: (clipDelegateWrapper.isSelected && clipDelegateCard.isImage) ? (hostWin ? hostWin.s(2) : 2) : 0
            border.color: (clipDelegateWrapper.isSelected && clipDelegateCard.isImage) ? ThemeBackend.mauve : "transparent"
            z: 10
            visible: clipDelegateCard.isImage

            Behavior on border.color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
        }

        MouseArea {
            id: clipCardMa
            anchors.fill: parent
            hoverEnabled: true
            enabled: hostWin ? !hostWin.isClearingClips : true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton

            property real startRootX: 0
            property real startRootY: 0
            property bool draggingH: false
            property bool draggingV: false

            onPressed: (mouse) => {
                if (listView) listView.currentIndex = clipDelegateWrapper.itemIndex;
                let pt = dragCoordItem ? mapToItem(dragCoordItem, mouse.x, mouse.y) : Qt.point(mouse.x, mouse.y);
                startRootX = pt.x;
                startRootY = pt.y;
                draggingH = false;
                draggingV = false;
                clipResetAnim.stop();
                if (clipDelegateWrapper.clipType !== "image" && clipDelegateCard.canExpand && hostWin) {
                    hostWin.fetchFullText(clipDelegateWrapper.clipIdString);
                }
            }

            onPositionChanged: (mouse) => {
                if (!pressed) return;
                let pt = dragCoordItem ? mapToItem(dragCoordItem, mouse.x, mouse.y) : Qt.point(mouse.x, mouse.y);
                let dx = pt.x - startRootX;
                let dy = pt.y - startRootY;
                let thresholdPx = hostWin ? hostWin.s(6) : 6;

                if (!draggingH && !draggingV) {
                    if (Math.abs(dx) > thresholdPx && Math.abs(dx) > Math.abs(dy)) {
                        draggingH = true;
                        clipCardMa.preventStealing = true;
                    } else if (clipDelegateCard.canExpand && Math.abs(dy) > thresholdPx && Math.abs(dy) >= Math.abs(dx)) {
                        draggingV = true;
                        clipCardMa.preventStealing = true;
                        if (clipDelegateWrapper.clipType !== "image" && hostWin && hostWin.expandedClipId !== clipDelegateWrapper.clipIdString) {
                            hostWin.fetchFullText(clipDelegateWrapper.clipIdString);
                        }
                    }
                }

                if (draggingH) {
                    clipDelegateWrapper.dragX = dx;
                } else if (draggingV && clipDelegateCard.canExpand) {
                    let dragDist = hostWin ? hostWin.s(120) : 120;
                    let targetProg = clipDelegateWrapper.itemExpanded
                        ? Math.max(0.0, Math.min(1.0, 1.0 + (dy / dragDist)))
                        : Math.max(0.0, Math.min(1.0, dy / dragDist));
                    clipDelegateWrapper.itemExpandProgress = targetProg;
                }
            }

            onReleased: (mouse) => {
                clipCardMa.preventStealing = false;
                if (draggingH) {
                    let threshold = clipDelegateCard.width * 0.25;
                    if (Math.abs(clipDelegateWrapper.dragX) > threshold) {
                        clipDelegateWrapper.isDismissing = true;
                        clipDismissAnim.from = clipDelegateWrapper.dragX;
                        clipDismissAnim.to = clipDelegateWrapper.dragX > 0 ? clipDelegateCard.width * 1.2 : -clipDelegateCard.width * 1.2;
                        clipDismissAnim.start();
                    } else {
                        clipResetAnim.from = clipDelegateWrapper.dragX;
                        clipResetAnim.start();
                    }
                    draggingH = false;
                } else if (draggingV && clipDelegateCard.canExpand) {
                    if (!clipDelegateWrapper.itemExpanded && clipDelegateWrapper.itemExpandProgress > 0.35) {
                        clipDelegateWrapper.itemExpanded = true;
                    } else if (clipDelegateWrapper.itemExpanded && clipDelegateWrapper.itemExpandProgress < 0.65) {
                        clipDelegateWrapper.itemExpanded = false;
                    }
                    clipDelegateWrapper.itemExpandProgress = Qt.binding(() => clipDelegateWrapper.itemExpanded ? 1.0 : 0.0);
                    draggingV = false;
                } else {
                    let ptE = mapToItem(clipItemExpandIcon, mouse.x, mouse.y);
                    let inE = clipItemExpandIcon.visible && ptE.x >= 0 && ptE.y >= 0 && ptE.x <= clipItemExpandIcon.width && ptE.y <= clipItemExpandIcon.height;
                    if (!inE && hostWin) {
                        if (mouse.button === Qt.RightButton) {
                            hostWin.pinClip(clipDelegateWrapper.clipIdString, clipDelegateWrapper.itemIndex);
                        } else {
                            hostWin.copyClip(clipDelegateWrapper.clipIdString, clipDelegateWrapper.clipPinned);
                        }
                    }
                }
            }

            onCanceled: {
                clipCardMa.preventStealing = false;
                if (draggingH) {
                    clipResetAnim.from = clipDelegateWrapper.dragX;
                    clipResetAnim.start();
                    draggingH = false;
                }
                if (draggingV && clipDelegateCard.canExpand) {
                    clipDelegateWrapper.itemExpandProgress = Qt.binding(() => clipDelegateWrapper.itemExpanded ? 1.0 : 0.0);
                    draggingV = false;
                }
            }
        }

        Rectangle {
            id: clipTypeIcon
            x: I18n.rtl ? (parent.width - width - (hostWin ? hostWin.s(8) : 8)) : (hostWin ? hostWin.s(8) : 8)
            y: hostWin ? hostWin.s(11) : 11
            width: hostWin ? hostWin.s(30) : 30
            height: hostWin ? hostWin.s(30) : 30
            radius: hostWin ? hostWin.s(8) : 8
            color: (!clipDelegateCard.isImage && clipDelegateWrapper.isSelected) ? Qt.rgba(0, 0, 0, 0.15) : ThemeBackend.surface2
            clip: true
            z: 3
            visible: (clipDelegateCard.isImage || clipDelegateWrapper.itemExpandProgress < 0.99) && opacity > 0.001
            opacity: clipDelegateCard.isImage ? 1.0 : Math.max(0.0, 1.0 - clipDelegateWrapper.itemExpandProgress * 2.0)

            Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }

            Image {
                id: clipThumbImg
                anchors.fill: parent
                anchors.margins: hostWin ? hostWin.s(2) : 2
                source: (!clipDelegateCard.isImage && clipDelegateWrapper.clipType === "image" && clipDelegateWrapper.clipContent) ? (clipDelegateWrapper.clipContent.startsWith("file://") ? clipDelegateWrapper.clipContent : "file://" + clipDelegateWrapper.clipContent) : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
                cache: false
                sourceSize: Qt.size(Math.round((hostWin ? hostWin.s(60) : 60) * (Screen.devicePixelRatio || 1)), Math.round((hostWin ? hostWin.s(60) : 60) * (Screen.devicePixelRatio || 1)))
                visible: clipDelegateWrapper.clipType === "image" && status === Image.Ready
            }

            Text {
                id: delegateFontIcon
                anchors.centerIn: parent
                font.family: "Iosevka Nerd Font"
                font.pixelSize: hostWin ? hostWin.s(14) : 14
                color: (!clipDelegateCard.isImage && clipDelegateWrapper.isSelected) ? ThemeBackend.crust : ThemeBackend.subtext0
                text: clipDelegateWrapper.clipType === "image" ? "󰋩" : "󰈙"
                visible: clipDelegateWrapper.clipType !== "image" || (!clipDelegateWrapper.clipContent || clipThumbImg.status !== Image.Ready)

                Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
            }
        }

        FlipIcon {
            id: clipItemExpandIcon
            z: 4
            x: I18n.rtl ? (hostWin ? hostWin.s(8) : 8) : (parent.width - width - (hostWin ? hostWin.s(8) : 8))
            y: hostWin ? hostWin.s(12.8) : 12.8
            size: hostWin ? hostWin.s(26.4) : 26.4
            cornerRadius: hostWin ? hostWin.s(6.6) : 6.6
            accentColor: (!clipDelegateCard.isImage && clipDelegateWrapper.isSelected) ? Qt.rgba(0, 0, 0, 0.15) : ThemeBackend.surface2
            iconColor: (!clipDelegateCard.isImage && clipDelegateWrapper.isSelected) ? (isHoveredOrHighlighted ? ThemeBackend.base : ThemeBackend.crust) : (isHoveredOrHighlighted ? ThemeBackend.text : ThemeBackend.subtext1)
            autoToggle: false
            visible: clipDelegateCard.canExpand
            flipped: clipDelegateWrapper.itemExpandProgress > 0.5
            onClicked: {
                if (listView) listView.currentIndex = clipDelegateWrapper.itemIndex;
                clipDelegateWrapper.toggleExpand();
            }
        }

        Item {
            id: clipSummaryContainer
            z: 2
            x: !I18n.rtl ? (clipTypeIcon.x + clipTypeIcon.width + (hostWin ? hostWin.s(8) : 8)) : (clipDelegateCard.canExpand ? (hostWin ? hostWin.s(38) : 38) : (hostWin ? hostWin.s(12) : 12))
            width: Math.max(0, parent.width - x - (!I18n.rtl ? (clipDelegateCard.canExpand ? (hostWin ? hostWin.s(38) : 38) : (hostWin ? hostWin.s(12) : 12)) : (clipTypeIcon.width + (hostWin ? hostWin.s(16) : 16))))
            y: hostWin ? hostWin.s(10) : 10
            height: hostWin ? hostWin.s(32) : 32
            visible: !clipDelegateCard.isImage && clipDelegateWrapper.itemExpandProgress < 0.99 && opacity > 0.001
            opacity: Math.max(0.0, 1.0 - clipDelegateWrapper.itemExpandProgress * 2.0)
            clip: true

            Text {
                id: clipSummaryText
                anchors.fill: parent
                anchors.verticalCenter: parent.verticalCenter
                text: clipDelegateWrapper.clipContent
                font.family: ThemeBackend.fontFamily
                font.pixelSize: hostWin ? hostWin.s(12) : 12
                font.weight: clipDelegateWrapper.isSelected ? Font.Bold : Font.Normal
                color: clipDelegateWrapper.isSelected ? ThemeBackend.crust : ThemeBackend.text
                horizontalAlignment: I18n.textAlignment
                elide: Text.ElideRight
                maximumLineCount: 2
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                verticalAlignment: Text.AlignVCenter
            }
        }

        Item {
            id: clipTextExpandArea
            z: 3
            visible: !clipDelegateCard.isImage && clipDelegateWrapper.itemExpandProgress > 0.01
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.leftMargin: I18n.rtl ? (clipDelegateCard.canExpand ? (hostWin ? hostWin.s(42) : 42) : (hostWin ? hostWin.s(10) : 10)) : (hostWin ? hostWin.s(10) : 10)
            anchors.topMargin: hostWin ? hostWin.s(10) : 10
            anchors.bottomMargin: hostWin ? hostWin.s(10) : 10
            anchors.rightMargin: I18n.rtl ? (hostWin ? hostWin.s(10) : 10) : (clipDelegateCard.canExpand ? (hostWin ? hostWin.s(42) : 42) : (hostWin ? hostWin.s(10) : 10))
            clip: true
            opacity: Math.max(0.0, (clipDelegateWrapper.itemExpandProgress - 0.15) / 0.85)

            Flickable {
                id: clipFlickable
                anchors.fill: parent
                contentWidth: width
                contentHeight: clipPreviewText.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height
                clip: true

                ScrollBar.vertical: ScrollBar {
                    width: hostWin ? hostWin.s(3) : 3
                    policy: ScrollBar.AsNeeded
                    contentItem: Rectangle { radius: hostWin ? hostWin.s(1.5) : 1.5; color: clipDelegateWrapper.isSelected ? Qt.rgba(0, 0, 0, 0.25) : ThemeBackend.surface2 }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (mouse) => {
                        if (listView) listView.currentIndex = clipDelegateWrapper.itemIndex;
                        if (hostWin) {
                            if (mouse.button === Qt.RightButton) {
                                hostWin.pinClip(clipDelegateWrapper.clipIdString, clipDelegateWrapper.itemIndex);
                            } else {
                                hostWin.copyClip(clipDelegateWrapper.clipIdString, clipDelegateWrapper.clipPinned);
                            }
                        }
                    }
                }

                Text {
                    id: clipPreviewText
                    width: clipFlickable.width
                    horizontalAlignment: I18n.textAlignment
                    text: clipDelegateWrapper.itemExpandProgress > 0.01 ? ((hostWin && hostWin.expandedClipId === clipDelegateWrapper.clipIdString && hostWin.expandedClipFullText !== "") ? hostWin.expandedClipFullText : clipDelegateWrapper.clipContent) : ""
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: hostWin ? hostWin.s(12) : 12
                    font.weight: Font.Normal
                    color: clipDelegateWrapper.isSelected ? ThemeBackend.crust : ThemeBackend.text
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                }
            }
        }
    }
}
