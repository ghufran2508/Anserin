import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../../"

// Individual parked window card inside StageDock's 3D tilted stripPlane.
Item {
    id: cardWrap
    property var hostWin
    property Item hostViewport
    required property int index
    required property string address
    required property string appClass
    required property string title
    required property string iconSource
    required property string snapUrl

    readonly property var waylandToplevel: hostWin.toplevelByAddr[address] || null
    readonly property int relSlot: index - hostWin.topIndex
    readonly property bool isAnchorCard: index === hostWin.topIndex
    readonly property bool inMainWindow: relSlot >= 0 && relSlot <= 3

    // Smooth vertical reflow when cards are added or removed
    property real slotTargetY: hostWin.topOffsetInViewport + (cardWrap.index * hostWin.rowStep)
    Behavior on slotTargetY {
        NumberAnimation {
            duration: 340
            easing.type: Easing.OutCubic
        }
    }

    // Subtle cascade stagger on unfold/fold
    readonly property real staggerDist: Math.min(4, Math.abs(relSlot))
    readonly property real staggerLag: isAnchorCard ? 0.0 : (staggerDist * 0.07)
    readonly property real cardOpen: {
        const v = hostWin.openProgress;
        if (isAnchorCard) return Math.max(0.0, Math.min(1.0, v));
        return Math.max(0.0, Math.min(1.0, (v - staggerLag) / Math.max(0.25, 1.0 - staggerLag)));
    }

    // All cards slide smoothly out from under the left frame (`hiddenOffX` -> `openX = 10`)!
    readonly property real baseX: hostWin.hiddenOffX + (hostWin.openX - hostWin.hiddenOffX) * cardOpen

    // Hide card smoothly while its park-in ghost is still flying to this slot
    readonly property bool parkFlying: Boolean(StageDockManager.inFlightParkAddrs[address])

    // Continuous pixel-based visibility & peek-band opacity
    readonly property real curY: slotTargetY - hostWin.scrollPos
    readonly property bool onScreenY: (curY + hostWin.cardH > -hostWin.s(14)) && (curY < hostViewport.height + hostWin.s(14))
    readonly property real bandTop: hostWin.topOffsetInViewport
    readonly property real bandBot: hostWin.topOffsetInViewport + hostWin.panelH
    readonly property real smoothBandOpacity: {
        if (hostWin.winCount <= 4) return 1.0;
        if (curY < bandTop - 2) {
            const visiblePx = Math.max(0.0, curY + hostWin.cardH);
            const t = Math.min(1.0, visiblePx / Math.max(1.0, hostWin.peekBand));
            return 0.44 * t;
        }
        if (curY + hostWin.cardH > bandBot + 2) {
            const visiblePx = Math.max(0.0, hostViewport.height - curY);
            const t = Math.min(1.0, visiblePx / Math.max(1.0, hostWin.peekBand));
            return 0.44 * t;
        }
        return 1.0;
    }

    // Instant clean reveal when park-in ghost hands off underneath (ghost is 100% opaque on top!)
    readonly property real foldOpacity: onScreenY
        ? (smoothBandOpacity * Math.min(1.0, cardOpen * 1.45))
        : 0.0

    x: baseX
    y: curY
    width: hostWin.cardW
    height: hostWin.cardH
    z: hovered ? 6 : (isAnchorCard ? 5 : (inMainWindow ? 3 : 1))
    visible: onScreenY && (cardOpen > 0.001 || hostWin.openProgress > 0.001)
    opacity: parkFlying ? 0.0 : foldOpacity

    readonly property bool interactive: hostWin.stripOpen && inMainWindow && !parkFlying && cardOpen > 0.72
    readonly property bool hovered: interactive && cardHover.hovered
    readonly property bool pressed: interactive && cardMa.pressed

    onHoveredChanged: {
        const myName = hostWin.screen ? String(hostWin.screen.name || "") : "";
        if (hovered) {
            StageDockManager.hoveredAddress = address;
            StageDockManager.hoveredScreenName = myName;
            StageDockManager.hoveredCardRect = globalCardRect();
        } else if (StageDockManager.hoveredAddress === address && StageDockManager.hoveredScreenName === myName) {
            StageDockManager.hoveredAddress = "";
            StageDockManager.hoveredScreenName = "";
            StageDockManager.hoveredCardRect = null;
        }
    }
    Component.onDestruction: {
        const myName = hostWin.screen ? String(hostWin.screen.name || "") : "";
        if (StageDockManager.hoveredAddress === address && StageDockManager.hoveredScreenName === myName) {
            StageDockManager.hoveredAddress = "";
            StageDockManager.hoveredScreenName = "";
            StageDockManager.hoveredCardRect = null;
        }
    }

    // Crisp, silky hover float along the shared 3D plane (never breaks uniform tilt!)
    property real liftYVal: cardWrap.pressed ? hostWin.s(1) : (cardWrap.hovered ? -hostWin.s(5) : 0.0)
    Behavior on liftYVal { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property real nudgeXVal: cardWrap.pressed ? hostWin.s(2) : (cardWrap.hovered ? hostWin.s(8) : 0.0)
    Behavior on nudgeXVal { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property real cardScaleVal: cardWrap.pressed ? 0.975 : (cardWrap.hovered ? 1.03 : 1.0)
    Behavior on cardScaleVal { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    HoverHandler {
        id: cardHover
        blocking: false
    }

    // Screen rect + exact `stripPlane` vanishing-point Y for 100% seamless 3D ghost handoff!
    function globalCardRect() {
        const sy = hostWin.screen ? hostWin.screen.y : 0;
        return {
            x: (hostWin.screen ? hostWin.screen.x : 0) + hostWin.frameInset + hostWin.openX,
            y: sy + hostWin.frameInset + hostWin.viewportY + cardWrap.curY,
            w: hostWin.cardW,
            h: hostWin.cardH,
            monName: hostWin.screen ? String(hostWin.screen.name || "") : "",
            planeCenterY: sy + hostWin.frameInset + hostWin.anchorY + hostWin.panelH * 0.5
        };
    }

    ClippingRectangle {
        id: card
        anchors.fill: parent
        radius: cardWrap.pressed ? hostWin.s(14) : hostWin.s(16)
        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        color: ThemeBackend.mantle

        scale: cardWrap.cardScaleVal
        transform: Translate { x: cardWrap.nudgeXVal; y: cardWrap.liftYVal }

        // Fallback backdrop ONLY when no frozen snapshot exists yet
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: Qt.alpha(ThemeBackend.surface1, 0.94) }
                GradientStop { position: 1.0; color: Qt.alpha(ThemeBackend.mantle, 0.98) }
            }
            Image {
                id: fallbackIcon
                visible: cardWrap.iconSource !== "" && status === Image.Ready && frozenSnap.status !== Image.Ready
                anchors.centerIn: parent
                width: hostWin.s(48); height: hostWin.s(48)
                source: cardWrap.iconSource
                sourceSize: Qt.size(96, 96)
                fillMode: Image.PreserveAspectFit
                smooth: true
                opacity: 0.92
            }
            Text {
                visible: !fallbackIcon.visible && frozenSnap.status !== Image.Ready
                anchors.centerIn: parent
                text: "󰖯"
                font.family: ThemeBackend.iconFont
                font.pixelSize: hostWin.s(32)
                color: ThemeBackend.mauve
                opacity: 0.72
            }
        }

        // Pure clean window preview (frozen in-memory snapshot; instant Frame 0!)
        Image {
            id: frozenSnap
            anchors.fill: parent
            source: cardWrap.snapUrl
            visible: status === Image.Ready && !livePreviewLoader.hasLiveFrame
            fillMode: Image.PreserveAspectCrop
            asynchronous: false
            cache: false
            smooth: true
        }

        // Live Mode (2B): real-time ScreencopyView on all visible cards (<= 4) ONLY after
        // unfold/flight animations settle (keeps 100% CPU/GPU free for locked 60fps motion,
        // and destroys immediately -> 0% overhead whenever folded or mid-flight!).
        Loader {
            id: livePreviewLoader
            anchors.fill: parent
            readonly property bool hasLiveFrame: Boolean(active && item && item.hasContent)
            active: hostWin.visible && StageDockManager.liveMode
                    && hostWin.stripOpen && hostWin.openProgress >= 0.99
                    && StageDockManager.activeFlights.length === 0
                    && StageDockManager.captureJob === null
                    && cardWrap.inMainWindow && cardWrap.onScreenY
                    && !cardWrap.parkFlying && cardWrap.waylandToplevel !== null
            sourceComponent: ScreencopyView {
                anchors.fill: parent
                captureSource: cardWrap.waylandToplevel
                live: true
                paintCursor: false
                visible: hasContent
            }
        }

        // One-shot ScreencopyView fallback ONLY when Live Mode is OFF, settled, and no snapshot exists
        Loader {
            anchors.fill: parent
            active: hostWin.visible && cardWrap.visible && !StageDockManager.liveMode
                    && hostWin.stripOpen && hostWin.openProgress >= 0.99
                    && StageDockManager.activeFlights.length === 0
                    && StageDockManager.captureJob === null
                    && !cardWrap.parkFlying
                    && frozenSnap.status !== Image.Ready && cardWrap.waylandToplevel !== null
            sourceComponent: ScreencopyView {
                id: scFallback
                anchors.fill: parent
                captureSource: cardWrap.waylandToplevel
                live: true
                paintCursor: false
                onHasContentChanged: if (hasContent) live = false
            }
        }

        // Crisp white rim border (subtle at rest, smooth pure-white on hover)
        Rectangle {
            anchors.fill: parent
            radius: card.radius
            color: "transparent"
            border.width: cardWrap.hovered ? 2.2 : 1.1
            border.color: cardWrap.hovered ? "#ffffff" : Qt.alpha("#ffffff", 0.24)
            Behavior on border.color { ColorAnimation { duration: 180 } }
        }

        // Click card -> continuous macOS Stage Manager cross-flight swap (Option A + 1A)
        MouseArea {
            id: cardMa
            anchors.fill: parent
            enabled: cardWrap.interactive
            cursorShape: Qt.PointingHandCursor
            onClicked: StageDockManager.swapWindow(cardWrap.address, cardWrap.globalCardRect())
            onWheel: (wheel) => {
                hostWin.handleWheel(wheel.angleDelta.y);
                wheel.accepted = true;
            }
        }

        // Top-right Return / Eject arrow button (appears cleanly on card hover;
        // always high-contrast dark glass pill over arbitrary window previews in Dark & Light modes!)
        Rectangle {
            id: returnBtn
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: hostWin.s(9)
            z: 10
            width: hostWin.s(28)
            height: hostWin.s(28)
            radius: width * 0.5
            color: returnHover.hovered ? ThemeBackend.mauve : Qt.alpha("#11111b", 0.82)
            border.width: 1
            border.color: returnHover.hovered ? "#ffffff" : Qt.alpha("#ffffff", 0.42)
            opacity: cardWrap.hovered ? 1.0 : 0.0
            scale: returnMa.pressed ? 0.90 : (returnHover.hovered ? 1.08 : 1.0)
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 150 } }

            Text {
                anchors.centerIn: parent
                text: "󰌍"
                font.family: ThemeBackend.iconFont
                font.pixelSize: hostWin.s(15)
                color: returnHover.hovered ? (hostWin.mauveIsLight ? "#11111b" : "#ffffff") : "#ffffff"
            }

            HoverHandler {
                id: returnHover
                blocking: false
            }

            MouseArea {
                id: returnMa
                anchors.fill: parent
                enabled: cardWrap.interactive
                cursorShape: Qt.PointingHandCursor
                onClicked: (mouse) => {
                    mouse.accepted = true;
                    StageDockManager.ejectWindow(cardWrap.address, cardWrap.globalCardRect());
                }
            }
        }
    }
}
