import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import "../"
import "../reusables"
import "../reusables/expressive"
import "../reusables/warning"

// Stage Dock: macOS Stage Manager-style 3D-tilted left window strip.
// - Completely hidden like the Left Panel when folded (0 px peeking); hovering the upper-left screen edge
//   (0%..33%, safely above the middle 35%..65% Left Panel trigger) smoothly glides the strip out from under
//   the Modern frame with an exact 10 px inner margin (`openX = 10`) over a full-screen directional dark veil
//   (Option 1A — zero window resizing or app reflow stutter; click outside to fold; Pinned stays click-through).
// - Large, clean 3D-tilted window cards (~275x160 logical -> ~186 px projected width) lying on ONE shared
//   3D tilted plane (38° inward-right) with top-right Return arrow (`󰌍`) on hover.
// - Persistent scroll memory (`topIndex` preserved across fold/reopen) + Option A in-place swap.
// - Hovered card reports `StageDockManager.hoveredAddress` & rect so `SUPER + D` returns it and `SUPER + X` closes it.
// - Optional Live Mode (2B) streams <= 4 visible cards only while open & settled (0% overhead when folded/animating),
//   with Anserin WarningDialog confirmation.
// - Continuous Frame-0 synchronized nested GPU flights (`ghostPos` + `ghostCard`): zero vanish gap, zero wedge distortion.
Variants {
    id: stageRoot
    model: StageDockManager.enabled ? Quickshell.screens : []

    delegate: Scope {
        id: screenScope
        required property var modelData

        // Main left-edge Stage Dock strip window
        PanelWindow {
            id: win
            screen: screenScope.modelData

            readonly property int frameInset: ScreenEdges.inset(screenScope.modelData)
            readonly property bool isFullscreen: ScreenEdges.fullscreen(screenScope.modelData)
            readonly property int winCount: cardModel.count

            function s(v) { return Scaler.s(v); }

            // Bigger cards with generous readable proportions on ONE shared 3D plane (38° inward-right)
            readonly property real tiltAngle: 38.0
            readonly property real cardH: s(160)                                       // 160 px tall
            readonly property real cardGap: s(14)                                      // 14 px uniform gap
            readonly property real panelH: cardH * 4 + cardGap * 3                     // 682 px total 4-card span
            readonly property real cardW: Math.round(cardH * 1.72)                     // 275 px raw -> ~186 px projected width
            readonly property real rowStep: cardH + cardGap                            // 174 px per row
            readonly property real peekBand: s(38)                                     // soft faded edge zone for > 4 cards

            // Perspective math for `stripPlane`'s shared Y-axis rotation around `origin.x = openX` (focal distance 1024)
            readonly property real tiltRad: tiltAngle * Math.PI / 180.0
            readonly property real projCardW: (cardW * Math.cos(tiltRad)) / (1.0 + (cardW * Math.sin(tiltRad)) / 1024.0)
            // Exact 10 px gap from the inner Modern screen frame edge when expanded
            readonly property real openX: 10
            // When folded, ALL cards tuck completely off-screen left behind `stripViewport` (0 px peeking!)
            readonly property real hiddenOffX: openX - s(58) - cardW

            // Fixed top-slot anchor Y: centered for the 4-card band (~99 px on 880 px usable H),
            // clamped safely ABOVE the middle Left Panel edge trigger (35%..65%).
            readonly property real anchorY: Math.max(
                s(16),
                Math.min(Math.round((height - panelH) * 0.5), Math.round(height * 0.34) - cardH)
            )
            readonly property real viewportY: Math.max(0, anchorY - peekBand)
            readonly property real topOffsetInViewport: anchorY - viewportY
            readonly property real viewportH: Math.min(height - viewportY - s(4), panelH + peekBand * 2)

            // Persistent scroll position (remembered across fold/reopen and normal refreshes!)
            readonly property int maxTopIndex: Math.max(0, winCount - 4)
            property int topIndex: 0
            property real _wheelAccum: 0

            // Map address -> Wayland toplevel (kept outside ListModel to avoid QObject role warnings)
            property var toplevelByAddr: ({})

            ListModel { id: cardModel }

            function syncModel(list) {
                const items = (list && list.length !== undefined) ? list : [];
                const tlMap = {};
                for (let i = 0; i < items.length; i++) {
                    if (items[i] && items[i].address) tlMap[items[i].address] = items[i].toplevel || null;
                }
                toplevelByAddr = tlMap;

                // Detect exact in-place slot replacement (same count, 1 address changed — Option A swap!)
                if (cardModel.count === items.length && items.length > 0) {
                    let diffs = [];
                    for (let i = 0; i < items.length; i++) {
                        if (cardModel.get(i).address !== items[i].address) diffs.push(i);
                    }
                    if (diffs.length === 1) {
                        const idx = diffs[0];
                        const it = items[idx];
                        cardModel.set(idx, {
                            address: it.address || "",
                            appClass: it.appClass || "",
                            title: it.title || "",
                            iconSource: it.iconSource || "",
                            snapUrl: it.snapUrl || ""
                        });
                        return;
                    }
                }

                // Remove items no longer parked
                const wantMap = {};
                for (let i = 0; i < items.length; i++) wantMap[items[i].address] = true;
                for (let i = cardModel.count - 1; i >= 0; i--) {
                    if (!wantMap[cardModel.get(i).address]) cardModel.remove(i);
                }

                // Insert / move / update remaining items in-place so existing delegates NEVER tear down!
                for (let i = 0; i < items.length; i++) {
                    const it = items[i];
                    const row = {
                        address: it.address || "",
                        appClass: it.appClass || "",
                        title: it.title || "",
                        iconSource: it.iconSource || "",
                        snapUrl: it.snapUrl || ""
                    };
                    let found = -1;
                    for (let j = i; j < cardModel.count; j++) {
                        if (cardModel.get(j).address === row.address) { found = j; break; }
                    }
                    if (found === -1) {
                        cardModel.insert(i, row);
                    } else {
                        if (found !== i) cardModel.move(found, i, 1);
                        const cur = cardModel.get(i);
                        if (cur.snapUrl !== row.snapUrl || cur.title !== row.title
                            || cur.iconSource !== row.iconSource || cur.appClass !== row.appClass) {
                            cardModel.set(i, row);
                        }
                    }
                }

                // Only clamp topIndex if the list shrank below current scroll; NEVER reset to 0!
                const clampedMax = Math.max(0, cardModel.count - 4);
                if (topIndex > clampedMax) topIndex = clampedMax;
                if (topIndex < 0) topIndex = 0;
            }

            Connections {
                target: StageDockManager
                function onStagedWindowsChanged() { win.syncModel(StageDockManager.stagedWindows); }
                function onParkToTopSeqChanged() {
                    // Brand-new window parked via shortcut lands at index 0 -> smoothly glide to top
                    win.topIndex = 0;
                }
            }

            function publishSlotZeroRect() {
                if (!win.screen || !win.screen.name || win.height <= 0) return;
                const sx = win.screen.x || 0;
                const sy = win.screen.y || 0;
                StageDockManager.registerSlotZeroRect(String(win.screen.name), {
                    x: sx + win.frameInset + win.openX,
                    y: sy + win.frameInset + win.anchorY,
                    w: win.cardW,
                    h: win.cardH,
                    monName: String(win.screen.name),
                    planeCenterY: sy + win.frameInset + win.anchorY + win.panelH * 0.5
                });
            }

            Component.onCompleted: {
                syncModel(StageDockManager.stagedWindows);
                publishSlotZeroRect();
            }
            onHeightChanged: publishSlotZeroRect()
            onAnchorYChanged: publishSlotZeroRect()

            WlrLayershell.namespace: "anserin-stage-dock"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            focusable: false
            color: "transparent"

            visible: StageDockManager.enabled && !isFullscreen && !Config.sessionLocked && winCount > 0
            anchors { left: true; right: true; top: true; bottom: true }
            margins { left: 0; right: frameInset; top: frameInset; bottom: frameInset }
            readonly property real stripWidthPx: Math.round(openX + projCardW + s(48))

            property bool hoverOpen: false
            readonly property bool stripOpen: StageDockManager.pinned || hoverOpen || StageDockManager.peekPulse
            // Option 1A: Full-screen translucent dark backdrop veil when hovered open (never blocks clicks when Pinned or peeking!)
            readonly property bool veilActive: win.hoverOpen && !StageDockManager.pinned

            onStripOpenChanged: {
                if (!stripOpen) {
                    const myName = win.screen ? String(win.screen.name || "") : "";
                    if (StageDockManager.hoveredScreenName === "" || StageDockManager.hoveredScreenName === myName) {
                        StageDockManager.hoveredAddress = "";
                        StageDockManager.hoveredScreenName = "";
                        StageDockManager.hoveredCardRect = null;
                    }
                }
            }

            // Crisp 80 ms edge dwell: responsive yet prevents accidental brushes
            Timer {
                id: edgeOpenDelay
                interval: 80
                repeat: false
                onTriggered: if (edgeHover.hovered) win.hoverOpen = true
            }

            Timer {
                id: hideDelay
                interval: 380
                repeat: false
                onTriggered: if (!edgeHover.hovered && !dockHover.hovered) win.hoverOpen = false
            }

            function syncHover() {
                if (dockHover.hovered) {
                    edgeOpenDelay.stop();
                    hideDelay.stop();
                    win.hoverOpen = true;
                } else if (edgeHover.hovered) {
                    hideDelay.stop();
                    if (!win.hoverOpen && !edgeOpenDelay.running) edgeOpenDelay.restart();
                } else {
                    edgeOpenDelay.stop();
                    if (win.hoverOpen) hideDelay.restart();
                }
            }

            // Silky fold/unfold: fast 260 ms catch on SUPER+D peek so cardWrap[0] is seated BEFORE ghost lands,
            // smooth 360 ms OutQuart on hover/close!
            property real openProgress: win.stripOpen ? 1.0 : 0.0
            Behavior on openProgress {
                NumberAnimation {
                    duration: (StageDockManager.peekPulse && !win.hoverOpen) ? 260 : 360
                    easing.type: Easing.OutQuart
                }
            }

            property real veilProgress: win.veilActive ? 1.0 : 0.0
            Behavior on veilProgress {
                NumberAnimation {
                    duration: 340
                    easing.type: Easing.OutCubic
                }
            }

            // Smooth viewport scroll (preserves topIndex across fold/unfold!)
            property real scrollPos: win.topIndex * win.rowStep
            Behavior on scrollPos {
                NumberAnimation {
                    duration: 340
                    easing.type: Easing.OutCubic
                }
            }

            // Clean input mask (NEVER resizes or alters window layout!):
            // - Folded: ONLY upper-left edge sensor (`0%..33%`, safely above Left Panel's 35%..65%)
            // - Pinned / Peek: edge sensor + left card strip only (100% click-through on open windows!)
            // - Hover open (Option 1A): includes full-screen veil so clicking anywhere outside folds instantly!
            readonly property int visibleSlots: Math.min(4, winCount)
            readonly property real expandedMaskTop: win.topIndex > 0 ? win.viewportY : Math.max(0, win.anchorY - win.s(8))
            readonly property real expandedMaskBottom: Math.min(
                win.height - win.s(4),
                win.anchorY + win.visibleSlots * win.cardH + Math.max(0, win.visibleSlots - 1) * win.cardGap
                + ((win.topIndex + 4 < win.winCount) ? win.peekBand : win.s(8))
            )

            mask: Region {
                Region { item: win.winCount > 0 ? edgeTriggerBox : null }
                Region { item: win.stripOpen ? stripMaskBox : null }
                Region { item: win.veilActive ? backdropVeil : null }
            }

            // Theme luminance helpers so backdrop veil & Return pill stay razor-sharp in BOTH Dark & Light themes!
            readonly property bool isLightTheme: (ThemeBackend.base.r * 0.299 + ThemeBackend.base.g * 0.587 + ThemeBackend.base.b * 0.114) > 0.55
            readonly property bool mauveIsLight: (ThemeBackend.mauve.r * 0.299 + ThemeBackend.mauve.g * 0.587 + ThemeBackend.mauve.b * 0.114) > 0.55
            readonly property color veilTint: isLightTheme ? "#0d1018" : ThemeBackend.crust

            // Option 1A: Full-screen translucent directional veil smoothly engulfing the desktop behind the 3D strip.
            // Zero window resizing / zero app reflow stutter! Click anywhere outside cards to fold instantly.
            Rectangle {
                id: backdropVeil
                x: win.frameInset
                y: 0
                width: Math.max(0, win.width - win.frameInset)
                height: win.height
                radius: ScreenEdges.rounding
                visible: win.veilProgress > 0.002
                opacity: win.veilProgress
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.00; color: Qt.alpha(win.veilTint, win.isLightTheme ? 0.58 : 0.72) }
                    GradientStop { position: 0.24; color: Qt.alpha(win.veilTint, win.isLightTheme ? 0.36 : 0.48) }
                    GradientStop { position: 0.65; color: Qt.alpha(win.veilTint, win.isLightTheme ? 0.20 : 0.30) }
                    GradientStop { position: 1.00; color: Qt.alpha(win.veilTint, win.isLightTheme ? 0.12 : 0.22) }
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: win.veilActive
                    onClicked: {
                        hideDelay.stop();
                        edgeOpenDelay.stop();
                        win.hoverOpen = false;
                    }
                }
            }

            // Upper-left screen edge sensor (`0%..33%`, flush to physical x = 0 like Left Panel)
            Item {
                id: edgeTriggerBox
                x: 0
                y: 0
                width: Math.max(4, win.frameInset + 2)
                height: Math.max(win.s(140), Math.round(win.height * 0.33))

                HoverHandler {
                    id: edgeHover
                    blocking: false
                    onHoveredChanged: win.syncHover()
                }
            }

            // Expanded strip mask box
            Item {
                id: stripMaskBox
                x: 0
                y: win.expandedMaskTop
                width: Math.round(win.frameInset + win.openX + win.projCardW + win.s(24))
                height: Math.max(win.cardH, win.expandedMaskBottom - win.expandedMaskTop)
            }

            function handleWheel(dy) {
                if (!win.stripOpen || win.winCount <= 4 || dy === 0) return;
                if (Math.abs(dy) >= 90) {
                    win._wheelAccum = 0;
                    const dir = dy > 0 ? -1 : 1;
                    win.topIndex = Math.max(0, Math.min(win.maxTopIndex, win.topIndex + dir));
                } else {
                    win._wheelAccum += dy;
                    if (Math.abs(win._wheelAccum) >= 60) {
                        const dir = win._wheelAccum > 0 ? -1 : 1;
                        win._wheelAccum = 0;
                        win.topIndex = Math.max(0, Math.min(win.maxTopIndex, win.topIndex + dir));
                    }
                }
            }

            // Unified clipped viewport starting at `x = frameInset` (clips flush at inner Modern frame!)
            // with ONE shared 3D plane (`stripPlane`) for ALL cards.
            Item {
                id: stripViewport
                x: win.frameInset
                y: win.viewportY
                width: win.stripWidthPx
                height: win.viewportH
                clip: true

                HoverHandler {
                    id: dockHover
                    blocking: false
                    onHoveredChanged: win.syncHover()
                }

                WheelHandler {
                    enabled: win.stripOpen && win.winCount > 4
                    orientation: Qt.Vertical
                    onWheel: (ev) => win.handleWheel(ev.angleDelta.y)
                }

                // Shared 3D tilted plane: all cards inherit this single Rotation so they tilt equally in one sheet!
                Item {
                    id: stripPlane
                    x: 0
                    y: 0
                    width: win.cardW + win.openX + win.s(40)
                    height: stripViewport.height

                    transform: Rotation {
                        origin.x: win.openX
                        origin.y: win.topOffsetInViewport + win.panelH * 0.5
                        axis { x: 0; y: 1; z: 0 }
                        angle: win.tiltAngle
                    }

                    Repeater {
                        model: cardModel

                        Item {
                            id: cardWrap
                            required property int index
                            required property string address
                            required property string appClass
                            required property string title
                            required property string iconSource
                            required property string snapUrl

                            readonly property var waylandToplevel: win.toplevelByAddr[address] || null
                            readonly property int relSlot: index - win.topIndex
                            readonly property bool isAnchorCard: index === win.topIndex
                            readonly property bool inMainWindow: relSlot >= 0 && relSlot <= 3

                            // Smooth vertical reflow when cards are added or removed
                            property real slotTargetY: win.topOffsetInViewport + (cardWrap.index * win.rowStep)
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
                                const v = win.openProgress;
                                if (isAnchorCard) return Math.max(0.0, Math.min(1.0, v));
                                return Math.max(0.0, Math.min(1.0, (v - staggerLag) / Math.max(0.25, 1.0 - staggerLag)));
                            }

                            // All cards slide smoothly out from under the left frame (`hiddenOffX` -> `openX = 10`)!
                            readonly property real baseX: win.hiddenOffX + (win.openX - win.hiddenOffX) * cardOpen

                            // Hide card smoothly while its park-in ghost is still flying to this slot
                            readonly property bool parkFlying: Boolean(StageDockManager.inFlightParkAddrs[address])

                            // Continuous pixel-based visibility & peek-band opacity
                            readonly property real curY: slotTargetY - win.scrollPos
                            readonly property bool onScreenY: (curY + win.cardH > -win.s(14)) && (curY < stripViewport.height + win.s(14))
                            readonly property real bandTop: win.topOffsetInViewport
                            readonly property real bandBot: win.topOffsetInViewport + win.panelH
                            readonly property real smoothBandOpacity: {
                                if (win.winCount <= 4) return 1.0;
                                if (curY < bandTop - 2) {
                                    const visiblePx = Math.max(0.0, curY + win.cardH);
                                    const t = Math.min(1.0, visiblePx / Math.max(1.0, win.peekBand));
                                    return 0.44 * t;
                                }
                                if (curY + win.cardH > bandBot + 2) {
                                    const visiblePx = Math.max(0.0, stripViewport.height - curY);
                                    const t = Math.min(1.0, visiblePx / Math.max(1.0, win.peekBand));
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
                            width: win.cardW
                            height: win.cardH
                            z: hovered ? 6 : (isAnchorCard ? 5 : (inMainWindow ? 3 : 1))
                            visible: onScreenY && (cardOpen > 0.001 || win.openProgress > 0.001)
                            opacity: parkFlying ? 0.0 : foldOpacity

                            readonly property bool interactive: win.stripOpen && inMainWindow && !parkFlying && cardOpen > 0.72
                            readonly property bool hovered: interactive && cardHover.hovered
                            readonly property bool pressed: interactive && cardMa.pressed

                            onHoveredChanged: {
                                const myName = win.screen ? String(win.screen.name || "") : "";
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
                                const myName = win.screen ? String(win.screen.name || "") : "";
                                if (StageDockManager.hoveredAddress === address && StageDockManager.hoveredScreenName === myName) {
                                    StageDockManager.hoveredAddress = "";
                                    StageDockManager.hoveredScreenName = "";
                                    StageDockManager.hoveredCardRect = null;
                                }
                            }

                            // Crisp, silky hover float along the shared 3D plane (never breaks uniform tilt!)
                            property real liftYVal: cardWrap.pressed ? win.s(1) : (cardWrap.hovered ? -win.s(5) : 0.0)
                            Behavior on liftYVal { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                            property real nudgeXVal: cardWrap.pressed ? win.s(2) : (cardWrap.hovered ? win.s(8) : 0.0)
                            Behavior on nudgeXVal { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                            property real cardScaleVal: cardWrap.pressed ? 0.975 : (cardWrap.hovered ? 1.03 : 1.0)
                            Behavior on cardScaleVal { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                            HoverHandler {
                                id: cardHover
                                blocking: false
                            }

                            // Screen rect + exact `stripPlane` vanishing-point Y for 100% seamless 3D ghost handoff!
                            function globalCardRect() {
                                const sy = win.screen ? win.screen.y : 0;
                                return {
                                    x: (win.screen ? win.screen.x : 0) + win.frameInset + win.openX,
                                    y: sy + win.frameInset + win.viewportY + cardWrap.curY,
                                    w: win.cardW,
                                    h: win.cardH,
                                    monName: win.screen ? String(win.screen.name || "") : "",
                                    planeCenterY: sy + win.frameInset + win.anchorY + win.panelH * 0.5
                                };
                            }

                            ClippingRectangle {
                                id: card
                                anchors.fill: parent
                                radius: cardWrap.pressed ? win.s(14) : win.s(16)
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
                                        width: win.s(48); height: win.s(48)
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
                                        font.pixelSize: win.s(32)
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
                                    active: win.visible && StageDockManager.liveMode
                                            && win.stripOpen && win.openProgress >= 0.99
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
                                    active: win.visible && cardWrap.visible && !StageDockManager.liveMode
                                            && win.stripOpen && win.openProgress >= 0.99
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
                                        win.handleWheel(wheel.angleDelta.y);
                                        wheel.accepted = true;
                                    }
                                }

                                // Top-right Return / Eject arrow button (appears cleanly on card hover;
                                // always high-contrast dark glass pill over arbitrary window previews in Dark & Light modes!)
                                Rectangle {
                                    id: returnBtn
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.margins: win.s(9)
                                    z: 10
                                    width: win.s(28)
                                    height: win.s(28)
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
                                        font.pixelSize: win.s(15)
                                        color: returnHover.hovered ? (win.mauveIsLight ? "#11111b" : "#ffffff") : "#ffffff"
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
                    }
                }
            }
        }

        // On-demand full-screen pass-through ghost flight overlay:
        // Kept warm for 4 s between consecutive gestures for instant 0 ms surface launch,
        // then automatically unloads back to 0 RAM/GL when idle.
        Timer {
            id: flightGrace
            interval: 4000
            repeat: false
        }
        Connections {
            target: StageDockManager
            function onActiveFlightsChanged() {
                if (StageDockManager.activeFlights.length > 0 || StageDockManager.captureJob !== null || win.stripOpen) flightGrace.stop();
                else if (flightLoader.active) flightGrace.restart();
            }
            function onCaptureJobChanged() {
                if (StageDockManager.captureJob !== null || StageDockManager.activeFlights.length > 0 || win.stripOpen) flightGrace.stop();
                else if (flightLoader.active) flightGrace.restart();
            }
        }
        Connections {
            target: win
            function onStripOpenChanged() {
                if (win.stripOpen) flightGrace.stop();
                else if (flightLoader.active && StageDockManager.activeFlights.length === 0 && StageDockManager.captureJob === null) {
                    flightGrace.restart();
                }
            }
        }
        Loader {
            id: flightLoader
            // Keep warm while Stage Dock is open so clicking any card starts its flight with 0 ms surface setup!
            active: StageDockManager.activeFlights.length > 0 || StageDockManager.captureJob !== null || win.stripOpen || flightGrace.running
            sourceComponent: PanelWindow {
                id: flightWin
                screen: screenScope.modelData
                WlrLayershell.namespace: "anserin-stage-flight"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                exclusionMode: ExclusionMode.Ignore
                focusable: false
                visible: true
                color: "transparent"
                anchors { left: true; right: true; top: true; bottom: true }
                mask: Region {}

                readonly property real scrX: screen ? screen.x : 0
                readonly property real scrY: screen ? screen.y : 0
                readonly property real tiltAngle: 38.0

                // On-demand window-only capture host: captures ONLY the target Wayland toplevel's internal buffer
                // directly into an in-memory QQuickItemGrabResult (0 disk I/O, 0 PNG encode/decode, ~20 ms total!).
                readonly property var activeCapJob: {
                    const j = StageDockManager.captureJob;
                    if (!j || !j.toplevel) return null;
                    const myName = flightWin.screen ? String(flightWin.screen.name || "") : "";
                    if (j.monName && myName && j.monName !== myName) return null;
                    return j;
                }

                Item {
                    id: captureHost
                    visible: flightWin.activeCapJob !== null
                    opacity: 0.001 // Virtually invisible on screen while scenegraph renders child cleanly for grabToImage()
                    x: 0
                    y: 0
                    readonly property real rawW: flightWin.activeCapJob ? Math.max(1, flightWin.activeCapJob.w) : 640
                    readonly property real rawH: flightWin.activeCapJob ? Math.max(1, flightWin.activeCapJob.h) : 400
                    readonly property real capScale: Math.min(1.0, 720.0 / Math.max(rawW, rawH))
                    width: Math.max(64, Math.round(rawW * capScale))
                    height: Math.max(48, Math.round(rawH * capScale))

                    Loader {
                        id: capLoader
                        anchors.fill: parent
                        active: flightWin.activeCapJob !== null
                        sourceComponent: ScreencopyView {
                            id: capView
                            anchors.fill: parent
                            opacity: 1.0 // Full opacity on child so grabToImage() outputs a 100% opaque pure window image!
                            readonly property var job: flightWin.activeCapJob
                            captureSource: job ? job.toplevel : null
                            // `live: true` auto-starts the recording context cleanly with ZERO warnings;
                            // `capLoader` destroys this view immediately after the single frame is grabbed!
                            live: true
                            paintCursor: false
                            property int capturedJobId: -1

                            function doGrab() {
                                if (!job || capturedJobId === job.id || !hasContent) return;
                                capturedJobId = job.id;
                                const jid = job.id;
                                capView.grabToImage(function(res) {
                                    const url = (res && res.url) ? String(res.url) : "";
                                    StageDockManager.completeCapture(jid, url, url !== "" ? res : null);
                                });
                            }

                            // Minimal 8 ms frame settle after hasContent so the GPU texture is bound before grab
                            Timer {
                                id: grabDelay
                                interval: 8
                                repeat: false
                                onTriggered: capView.doGrab()
                            }

                            onHasContentChanged: {
                                if (hasContent && job && capturedJobId !== job.id) grabDelay.restart();
                            }
                            onJobChanged: {
                                capturedJobId = -1;
                                if (hasContent && job) grabDelay.restart();
                            }
                            Component.onCompleted: {
                                if (hasContent && job) grabDelay.restart();
                            }
                        }
                    }
                }

                // Persistent ListModel keyed by flight id so adding/finishing one flight NEVER restarts a sibling flight!
                ListModel { id: flightModel }

                function syncFlights(list) {
                    const allItems = (list && list.length !== undefined) ? list : [];
                    const myName = flightWin.screen ? String(flightWin.screen.name || "") : "";
                    const items = [];
                    for (let i = 0; i < allItems.length; i++) {
                        const it = allItems[i];
                        if (!it) continue;
                        if (it.monName && myName && String(it.monName) !== myName) continue;
                        items.push(it);
                    }
                    const want = {};
                    for (let i = 0; i < items.length; i++) want[items[i].id] = true;
                    for (let i = flightModel.count - 1; i >= 0; i--) {
                        if (!want[flightModel.get(i).fid]) flightModel.remove(i);
                    }
                    const have = {};
                    for (let i = 0; i < flightModel.count; i++) have[flightModel.get(i).fid] = true;
                    for (let i = 0; i < items.length; i++) {
                        const f = items[i];
                        if (have[f.id]) continue;
                        const fr = f.fromRect || { x: 200, y: 120, w: 800, h: 520 };
                        const tr = f.toRect || { x: 20, y: 109, w: 275, h: 160 };
                        flightModel.append({
                            fid: f.id,
                            mode: f.mode || "park",
                            addr: f.addr || "",
                            imgUrl: f.imgUrl || "",
                            planeCenterY: f.planeCenterY || 450,
                            dur: f.duration || (f.mode === "park" ? 450 : 440),
                            zOrder: f.zOrder || (f.mode === "expand" ? 20 : 10),
                            fx: fr.x, fy: fr.y, fw: fr.w, fh: fr.h,
                            tx: tr.x, ty: tr.y, tw: tr.w, th: tr.h
                        });
                    }
                }

                Connections {
                    target: StageDockManager
                    function onActiveFlightsChanged() { flightWin.syncFlights(StageDockManager.activeFlights); }
                }
                Component.onCompleted: syncFlights(StageDockManager.activeFlights)

                Repeater {
                    model: flightModel
                    delegate: Item {
                        id: ghostHost
                        required property int fid
                        required property string mode
                        required property string addr
                        required property string imgUrl
                        required property real planeCenterY
                        required property int dur
                        required property int zOrder
                        required property real fx
                        required property real fy
                        required property real fw
                        required property real fh
                        required property real tx
                        required property real ty
                        required property real tw
                        required property real th

                        anchors.fill: parent
                        z: zOrder

                        readonly property bool isPark: mode === "park"

                        // Linear time `linT` starts ONLY once Frame 0 is painted (`beginMotion`) so real window
                        // hides strictly behind the ghost and Frame 0 is NEVER skipped!
                        property real linT: 0.0
                        property bool _started: false
                        property bool _revealed: false

                        function beginMotion() {
                            if (_started) return;
                            _started = true;
                            StageDockManager.notifyGhostReady(ghostHost.fid);
                            linTAnim.start();
                        }

                        NumberAnimation {
                            id: linTAnim
                            target: ghostHost
                            property: "linT"
                            from: 0.0
                            to: 1.0
                            duration: ghostHost.dur
                            easing.type: Easing.Linear
                            onFinished: StageDockManager.finishFlight(ghostHost.fid)
                        }

                        // Ensure motion starts even if image fails or is empty
                        Timer {
                            interval: 32
                            running: !ghostHost._started
                            repeat: false
                            onTriggered: ghostHost.beginMotion()
                        }

                        // Smooth deceleration curve (`1 - (1 - t)^3.0`): responsive launch, velvety continuous settle!
                        readonly property real prog: 1.0 - Math.pow(1.0 - Math.max(0.0, Math.min(1.0, linT)), 3.0)
                        // Progressive 3D tilt: on park, shrink toward card size BEFORE tilting deeply into 38°
                        // (eliminates mid-air wedge distortion!); on expand, flatten smoothly early as it lifts out!
                        readonly property real tiltProg: isPark
                            ? Math.pow(prog, 1.8)
                            : Math.pow(Math.max(0.0, 1.0 - prog), 0.65)

                        onLinTChanged: {
                            // Reveal real dock card underneath the still-100%-solid park ghost at `linT >= 0.82`
                            if (isPark && !_revealed && linT >= 0.82) {
                                _revealed = true;
                                StageDockManager.revealParkedCard(ghostHost.addr);
                            }
                        }

                        // Safety timer so a flight entry never lingers if interrupted
                        Timer {
                            interval: ghostHost.dur + 220
                            running: true
                            repeat: false
                            onTriggered: StageDockManager.finishFlight(ghostHost.fid)
                        }

                        // Fixed base dimensions: `ghostCard` NEVER changes width/height/radius during flight!
                        // All shrinking, expanding, tilting & moving runs 100% on GPU matrix transforms (locked 60fps!).
                        readonly property real baseW: Math.max(1, Math.max(fw, tw))
                        readonly property real baseH: Math.max(1, Math.max(fh, th))
                        readonly property real baseRadius: Scaler.s(14)

                        // Straight continuous path (no upward arcY hop!) from exact window rect to exact card slot
                        readonly property real curX: (fx - flightWin.scrX) + ((tx - fx) * prog)
                        readonly property real curY: (fy - flightWin.scrY) + ((ty - fy) * prog)
                        readonly property real curW: Math.max(1, fw + ((tw - fw) * prog))
                        readonly property real curH: Math.max(1, fh + ((th - fh) * prog))
                        readonly property real curAngle: flightWin.tiltAngle * tiltProg

                        // Exact 3D vanishing-point match with `stripPlane`: blends by `tiltProg` between card center (flat)
                        // and `stripPlane`'s center Y (docked) so landing/lift-off has ZERO trapezoid shape snap!
                        readonly property real dockOriginY: (planeCenterY - flightWin.scrY) - curY
                        readonly property real flatOriginY: curH * 0.5
                        readonly property real curOriginY: flatOriginY + (dockOriginY - flatOriginY) * tiltProg

                        // Stay 100% SOLID opaque through `linT = 0.86` (after real window/card is seated 1:1 underneath!),
                        // then dissolve smoothly 1.0 -> 0.0 over the final ~58 ms: ZERO flash, ZERO snap!
                        readonly property real curOpacity: linT < 0.86 ? 1.0 : Math.max(0.0, 1.0 - (linT - 0.86) / 0.14)

                        // Unambiguous 100% GPU hierarchy (zero transform-list-order ambiguity, zero CPU re-layout!):
                        // 1) Inner `ghostCard` GPU-scales fixed [baseW x baseH] -> exact [curW x curH]
                        // 2) Outer `ghostPos` GPU-rotates [curW x curH] around (0, curOriginY) and places at (curX, curY)
                        Item {
                            id: ghostPos
                            x: ghostHost.curX
                            y: ghostHost.curY
                            width: ghostHost.curW
                            height: ghostHost.curH
                            opacity: ghostHost.curOpacity

                            transform: Rotation {
                                origin.x: 0
                                origin.y: ghostHost.curOriginY
                                axis { x: 0; y: 1; z: 0 }
                                angle: ghostHost.curAngle
                            }

                            ClippingRectangle {
                                id: ghostCard
                                x: 0
                                y: 0
                                width: ghostHost.baseW
                                height: ghostHost.baseH
                                radius: ghostHost.baseRadius
                                color: ThemeBackend.mantle

                                transform: Scale {
                                    origin.x: 0
                                    origin.y: 0
                                    xScale: ghostHost.curW / ghostHost.baseW
                                    yScale: ghostHost.curH / ghostHost.baseH
                                }

                                Image {
                                    id: ghostImg
                                    anchors.fill: parent
                                    source: ghostHost.imgUrl
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: false
                                    cache: false
                                    smooth: true
                                    onStatusChanged: {
                                        if (status === Image.Ready || status === Image.Error) {
                                            Qt.callLater(() => ghostHost.beginMotion());
                                        }
                                    }
                                    Component.onCompleted: {
                                        if (status === Image.Ready || source === "") {
                                            Qt.callLater(() => ghostHost.beginMotion());
                                        }
                                    }
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: ghostHost.baseRadius
                                    color: "transparent"
                                    border.width: 1.5
                                    border.color: Qt.alpha("#ffffff", ghostHost.isPark ? (0.14 + 0.22 * ghostHost.prog) : (0.36 * (1.0 - ghostHost.prog)))
                                }
                            }
                        }
                    }
                }
            }
        }

        // On-demand Anserin WarningDialog shown ONLY when enabling Live previews (0 RAM when closed!)
        readonly property bool isPrimaryWarnScreen: {
            const screens = Quickshell.screens || [];
            if (screens.length <= 1) return true;
            const myName = screenScope.modelData ? String(screenScope.modelData.name || "") : "";
            const fm = Hyprland.focusedMonitor;
            if (fm && fm.name) return String(fm.name) === myName;
            return screens[0] === screenScope.modelData;
        }
        property bool _liveWarnKeeping: false
        Connections {
            target: StageDockManager
            function onLiveWarningPendingChanged() {
                if (StageDockManager.liveWarningPending && screenScope.isPrimaryWarnScreen) {
                    screenScope._liveWarnKeeping = true;
                }
            }
        }
        Loader {
            id: liveWarnLoader
            active: screenScope.isPrimaryWarnScreen && (StageDockManager.liveWarningPending || screenScope._liveWarnKeeping)
            sourceComponent: PanelWindow {
                id: warnWin
                screen: screenScope.modelData
                WlrLayershell.namespace: "anserin-stage-warning"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
                exclusionMode: ExclusionMode.Ignore
                color: "transparent"
                anchors { left: true; right: true; top: true; bottom: true }

                WarningDialog {
                    id: liveWarnDlg
                    anchors.fill: parent
                    cancellable: true
                    onAccepted: StageDockManager.confirmLiveMode()
                    onCancelled: StageDockManager.cancelLiveMode()
                    onClosed: screenScope._liveWarnKeeping = false
                    Component.onCompleted: {
                        show({
                            title: "Live previews",
                            text: "Live mode streams up to 4 parked windows in real time while Stage Dock is open, which increases CPU and GPU usage (especially if Pinned is also enabled).\n\nStreaming pauses automatically (0% overhead) whenever the strip is folded."
                        });
                    }
                }
            }
        }
    }
}
