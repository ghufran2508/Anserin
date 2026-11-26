import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import "../../"
import "../../ui"
import "../../ui/expressive"
import "../../ui/warning"
import "../dock"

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

                        StageDockCard {
                            hostWin: win
                            hostViewport: stripViewport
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
            sourceComponent: StageFlightOverlay {
                screen: screenScope.modelData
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
            sourceComponent: StageLiveWarning {
                screen: screenScope.modelData
                onDialogClosed: screenScope._liveWarnKeeping = false
            }
        }
    }
}
