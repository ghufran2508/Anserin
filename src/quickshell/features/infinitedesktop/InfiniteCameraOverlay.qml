import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import "../../"

// BubbleMonitor-style GPU Camera Zoom for inf desktop:
// Real Hyprland windows NEVER shrink or reflow. Scrolling down on empty desktop opens this overlay
// pixel-for-pixel at 1:1 and pulls a smooth GPU camera (Scale + Translate) back while rendering live
// ScreencopyView buffers at each window's true resolution.
//   - Scroll up/down: zoom 25%..100% anchored around pointer (scrolling to 100% lands cleanly)
//   - Left-drag empty space: pan the infinite canvas
//   - Left-drag a window (>6px): reposition it on the canvas (commits on land, never resizes)
//   - Click a window (not drag) at ANY zoom level: rocket straight to 1:1 centered & focused on it
//   - Esc / right-click: smoothly return to 1:1
PanelWindow { // perf-guard: allow (lazy full-screen WlrLayer.Overlay unloaded when camera closes)
    id: win
    color: "transparent"
    screen: Quickshell.screens.find(s => s.name === TerminalAppearance.infiniteCameraScreen) || Quickshell.screens[0]

    WlrLayershell.namespace: "qs-inf-camera"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: win.committed ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; right: true; bottom: true }

    function s(v) { return Scaler.s(v); }

    readonly property real zoomMin: 0.25
    readonly property real zoomMax: 1.0
    // 2.1 Seamless flow: first scroll notch steps smoothly by 10% (100% -> 90%) with zero jarring jump
    readonly property real initialZoom: 0.90

    // Camera state: screenPos = worldPos * camZ + camPos
    property real camX: 0
    property real camY: 0
    property real camZ: 1.0
    property real targetX: 0
    property real targetY: 0
    property real targetZ: 1.0
    property bool camAnimating: false

    // Monitor offset in global Hyprland logical coords
    property real monX: 0
    property real monY: 0
    property bool ready: false
    property bool landing: false
    property bool committed: false
    property bool expandFull: false
    property string focusAddr: ""
    property int hoveredIdx: -1

    // Drag / Pan state
    property bool panning: false
    property real panStartX: 0
    property real panStartY: 0
    property real panOrigCamX: 0
    property real panOrigCamY: 0
    property var dragWin: null          // { idx, sx, sy, origWx, origWy, dragged }
    property real wheelAcc: 0

    // Managed window cards on active workspace (ListModel for zero-rebuild drag updates)
    ListModel { id: cardsModel }
    // Map normalized address -> Wayland Toplevel for ScreencopyView
    property var toplevelByAddr: ({})

    readonly property string wallSource: {
        const name = win.screen ? win.screen.name : "";
        const raw = String(Wallpaper.getWallpaperPath(name) || Wallpaper.getWallpaperPath("") || "").replace(/^file:\/\//, "").trim();
        if (raw === "" || /\.(mp4|mkv|mov|webm)$/i.test(raw)) {
            const w = String(Wallpaper.getWallpaper(name) || Wallpaper.getWallpaper("") || "");
            return w !== "" && !/\.(mp4|mkv|mov|webm)$/i.test(w) ? (w.startsWith("file://") ? w : "file://" + w) : "";
        }
        return "file://" + raw;
    }

    function normAddr(a) { return String(a || "").replace(/^0x/i, "").toLowerCase(); }

    function buildToplevelMap() {
        const map = {};
        try {
            const tls = Hyprland.toplevels ? Hyprland.toplevels.values : [];
            for (let i = 0; i < tls.length; i++) {
                const t = tls[i];
                if (!t || !t.wayland) continue;
                const k = normAddr(t.address);
                if (k !== "") map[k] = t.wayland;
            }
        } catch (e) {}
        toplevelByAddr = map;
    }

    function toWorld(sx, sy) {
        return { x: (sx - camX) / Math.max(0.01, camZ), y: (sy - camY) / Math.max(0.01, camZ) };
    }

    // Hit-test topmost card first (end of ListModel = highest z-order)
    function hitCard(sx, sy) {
        const w = toWorld(sx, sy);
        for (let i = cardsModel.count - 1; i >= 0; i--) {
            const c = cardsModel.get(i);
            if (w.x >= c.wx && w.x <= c.wx + c.w && w.y >= c.wy && w.y <= c.wy + c.h) return i;
        }
        return -1;
    }

    function zoomAround(ax, ay, nextZ) {
        if (landing || committed) return;
        const z = Math.max(zoomMin, Math.min(zoomMax, Math.round(nextZ * 100) / 100));
        const curZ = Math.max(0.01, targetZ);
        const wx = (ax - targetX) / curZ;
        const wy = (ay - targetY) / curZ;
        targetZ = z;
        targetX = ax - wx * z;
        targetY = ay - wy * z;
        camAnimating = true;
        if (z >= 0.999) {
            focusAddr = "";
            landing = true;
        }
    }

    // Rule 1 + 2.2: click any window (not drag) at ANY zoom level -> rocket straight into full usable work area
    // (non-fullscreen, still inside inf desktop) while remembering its exact canvas position for scroll-out restore!
    function enterWindow(idx) {
        if (landing || committed || idx < 0 || idx >= cardsModel.count) return;
        const c = cardsModel.get(idx);
        if (idx !== cardsModel.count - 1) cardsModel.move(idx, cardsModel.count - 1, 1);
        targetZ = 1.0;
        targetX = Math.round((win.width - c.w) / 2 - c.wx);
        targetY = Math.round((win.height - c.h) / 2 - c.wy);
        focusAddr = c.address;
        expandFull = true;
        landing = true;
        camAnimating = true;
    }

    function exitCamera() {
        if (landing || committed) return;
        // Zoom cleanly back to 1:1 around screen center preserving current pan
        const cx = win.width / 2, cy = win.height / 2;
        const curZ = Math.max(0.01, targetZ);
        const wx = (cx - targetX) / curZ;
        const wy = (cy - targetY) / curZ;
        targetZ = 1.0;
        targetX = Math.round(cx - wx);
        targetY = Math.round(cy - wy);
        focusAddr = "";
        expandFull = false;
        landing = true;
        camAnimating = true;
    }

    function commitAndClose() {
        if (committed) return;
        committed = true;
        camAnimating = false;
        const moved = [];
        for (let i = 0; i < cardsModel.count; i++) {
            const c = cardsModel.get(i);
            const dx = Math.round(c.wx - c.origWx);
            const dy = Math.round(c.wy - c.origWy);
            if (Math.abs(dx) >= 1 || Math.abs(dy) >= 1) {
                moved.push({ addr: c.address, dx: dx, dy: dy });
            }
        }
        TerminalAppearance.applyInfiniteCamera(Math.round(targetX), Math.round(targetY), focusAddr, moved, expandFull);
        closeDelay.restart();
    }

    // Wait briefly so Hyprland commits the moved real windows underneath before hiding the overlay
    Timer {
        id: closeDelay
        interval: 60
        onTriggered: TerminalAppearance.closeInfiniteCamera(win.focusAddr)
    }

    // Restore any full-size focused window (2.2) back to its canvas spot FIRST, then read exact live windows!
    Process {
        id: probeProc
        command: ["sh", "-c", "hyprctl eval 'if MoInfiniteDesktop and MoInfiniteDesktop.exit_focused_full then MoInfiniteDesktop.exit_focused_full() end' >/dev/null 2>&1; printf '{\"monitors\":'; hyprctl -j monitors; printf ',\"clients\":'; hyprctl -j clients; printf '}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    const mons = data.monitors || [];
                    const clients = data.clients || [];
                    const wantScreen = win.screen ? win.screen.name : "";
                    let mon = mons.find(m => m.name === wantScreen) || mons.find(m => m.focused) || mons[0];
                    if (!mon || !mon.activeWorkspace) { TerminalAppearance.closeInfiniteCamera(); return; }
                    win.monX = mon.x || 0;
                    win.monY = mon.y || 0;
                    const wsId = mon.activeWorkspace.id;
                    const monId = mon.id;
                    const list = clients.filter(c =>
                        c && c.mapped && !c.hidden && !c.pinned && c.floating
                        && c.fullscreen === 0
                        && c.workspace && c.workspace.id === wsId
                        && c.monitor === monId
                        && c.size && c.size[0] > 0 && c.size[1] > 0
                    );
                    if (list.length === 0) { TerminalAppearance.closeInfiniteCamera(); return; }
                    // Backmost first (highest focusHistoryID), topmost last (focusHistoryID === 0)
                    list.sort((a, b) => (b.focusHistoryID || 0) - (a.focusHistoryID || 0));
                    win.buildToplevelMap();
                    cardsModel.clear();
                    for (let i = 0; i < list.length; i++) {
                        const c = list[i];
                        const lx = (c.at ? c.at[0] : 0) - win.monX;
                        const ly = (c.at ? c.at[1] : 0) - win.monY;
                        cardsModel.append({
                            address: String(c.address || ""),
                            normAddr: win.normAddr(c.address),
                            wx: lx, wy: ly,
                            origWx: lx, origWy: ly,
                            w: c.size[0], h: c.size[1],
                            appClass: String(c["class"] || ""),
                            title: String(c.title || c["class"] || "Window")
                        });
                    }
                    // Start pixel-for-pixel at 1:1, then smoothly pull camera back around pointer
                    win.camX = 0; win.camY = 0; win.camZ = 1.0;
                    win.targetX = 0; win.targetY = 0; win.targetZ = 1.0;
                    win.ready = true;
                    const anchor = TerminalAppearance.infiniteCameraAnchor;
                    const ax = (anchor && anchor.x > 0) ? anchor.x : win.width / 2;
                    const ay = (anchor && anchor.y > 0) ? anchor.y : win.height / 2;
                    win.zoomAround(ax, ay, win.initialZoom);
                } catch (e) {
                    console.warn("InfiniteCameraOverlay probe failed:", e);
                    TerminalAppearance.closeInfiniteCamera();
                }
            }
        }
    }

    Component.onCompleted: {
        try { Hyprland.refreshToplevels(); } catch (e) {}
        probeProc.running = true;
    }

    // Smooth 60 FPS BubbleMonitor-style exponential camera chase (0% CPU when settled!)
    FrameAnimation {
        running: win.visible && win.ready && win.camAnimating && !win.committed
        onTriggered: {
            const dt = Math.min(0.033, frameTime);
            const tau = win.landing ? 0.075 : 0.085;
            const k = 1 - Math.exp(-dt / tau);
            win.camX += (win.targetX - win.camX) * k;
            win.camY += (win.targetY - win.camY) * k;
            win.camZ += (win.targetZ - win.camZ) * k;
            if (Math.abs(win.targetZ - win.camZ) < 0.0015
                && Math.abs(win.targetX - win.camX) < 0.5
                && Math.abs(win.targetY - win.camY) < 0.5) {
                win.camX = win.targetX;
                win.camY = win.targetY;
                win.camZ = win.targetZ;
                win.camAnimating = false;
                if (win.landing) win.commitAndClose();
            }
        }
    }

    Item {
        id: root
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: win.exitCamera()

        // Solid desktop wallpaper backdrop (completely masks the real 1:1 Hyprland windows underneath -> zero double vision)
        Rectangle {
            anchors.fill: parent
            color: ThemeBackend.base
            Image {
                anchors.fill: parent
                visible: win.wallSource !== ""
                source: win.wallSource
                fillMode: Image.PreserveAspectCrop
                asynchronous: false
                smooth: true
            }
            // Subtle dim that fades smoothly to 0 as camera reaches 100%
            Rectangle {
                anchors.fill: parent
                color: "#000000"
                opacity: Math.max(0, Math.min(0.22, (1.0 - win.camZ) * 0.28))
            }
        }

        // Virtual Infinite Canvas under GPU Camera (Scale + Translate, identical to BubbleMonitor)
        Item {
            id: worldItem
            visible: win.ready
            width: win.width
            height: win.height
            transform: [
                Scale { xScale: win.camZ; yScale: win.camZ },
                Translate { x: win.camX; y: win.camY }
            ]

            Repeater {
                model: cardsModel
                delegate: Item {
                    id: card
                    required property int index
                    required property string address
                    required property string normAddr
                    required property real wx
                    required property real wy
                    required property real w
                    required property real h
                    required property string appClass
                    required property string title

                    readonly property var waylandToplevel: win.toplevelByAddr[normAddr] || null
                    readonly property bool hovered: !win.landing && win.hoveredIdx === index
                    readonly property bool draggingMe: Boolean(win.dragWin && win.dragWin.dragged && win.dragWin.idx === index)

                    x: wx
                    y: wy
                    width: w
                    height: h
                    z: index

                    // Soft elevation shadow when zoomed out
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -6
                        radius: ThemeBackend.clampedBorderRadius + 6
                        color: Qt.alpha("#000000", Math.max(0, (1.0 - win.camZ) * 0.42))
                    }

                    // Window frame (exact real size w x h — never resized or reflowed!)
                    ClippingRectangle {
                        id: clipFrame
                        anchors.fill: parent
                        radius: Math.min(18, ThemeBackend.clampedBorderRadius)
                        color: scView.hasContent ? Qt.rgba(0.05, 0.07, 0.10, 0.62) : ThemeBackend.base

                        // Clean fallback if off-screen window has not pushed a frame yet
                        Column {
                            anchors.centerIn: parent
                            spacing: 10
                            visible: !scView.hasContent
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "󰖯"
                                font.family: ThemeBackend.iconFont
                                font.pixelSize: 42
                                color: Qt.alpha(ThemeBackend.mauve, 0.75)
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Math.min(card.w - 48, 360)
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: card.title
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: 16
                                font.weight: Font.Medium
                                color: ThemeBackend.text
                            }
                        }

                        ScreencopyView {
                            id: scView
                            anchors.fill: parent
                            captureSource: card.waylandToplevel
                            live: win.visible && !win.landing && card.waylandToplevel !== null
                            paintCursor: false
                            visible: hasContent
                        }

                        // Hover / drag highlight rim (scales inversely with camZ so border stays crisp ~2px on screen)
                        Rectangle {
                            anchors.fill: parent
                            radius: clipFrame.radius
                            color: "transparent"
                            border.width: (card.hovered || card.draggingMe) ? Math.max(2, 2.4 / Math.max(0.25, win.camZ)) : Math.max(1, 1.1 / Math.max(0.25, win.camZ))
                            border.color: card.draggingMe ? ThemeBackend.mauve
                                        : card.hovered ? Qt.alpha(ThemeBackend.mauve, 0.92)
                                        : Qt.alpha("#ffffff", Math.max(0, (1.0 - win.camZ) * 0.24))
                        }
                    }

                    // Crisp floating title label above card (scales inversely with camZ so text stays readable when far out)
                    Rectangle {
                        visible: !win.landing && (card.hovered || win.camZ < 0.78)
                        opacity: card.hovered ? 1.0 : Math.max(0, Math.min(0.85, (0.82 - win.camZ) * 3.5))
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -height - (10 / Math.max(0.25, win.camZ))
                        width: Math.min(card.w, titleTxt.implicitWidth + 24)
                        height: 28
                        radius: 14
                        scale: 1 / Math.max(0.35, win.camZ)
                        transformOrigin: Item.Bottom
                        color: card.hovered ? Qt.alpha(ThemeBackend.base, 0.94) : Qt.alpha(ThemeBackend.crust, 0.84)
                        border.width: 1
                        border.color: card.hovered ? Qt.alpha(ThemeBackend.mauve, 0.7) : Qt.alpha(ThemeBackend.surface2, 0.45)

                        Text {
                            id: titleTxt
                            anchors.centerIn: parent
                            width: Math.min(implicitWidth, parent.width - 18)
                            elide: Text.ElideRight
                            text: card.title
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: ThemeBackend.text
                        }
                    }
                }
            }
        }

        // Full-screen pointer & wheel controller
        MouseArea {
            id: inputArea
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: win.panning || (win.dragWin && win.dragWin.dragged) ? Qt.ClosedHandCursor
                       : win.hoveredIdx >= 0 ? Qt.PointingHandCursor : Qt.OpenHandCursor

            onPositionChanged: (e) => {
                if (win.landing || win.committed) return;
                if (win.dragWin && (pressedButtons & Qt.LeftButton)) {
                    const dw = win.dragWin;
                    const dist = Math.hypot(e.x - dw.sx, e.y - dw.sy);
                    if (!dw.dragged && dist > 6) {
                        dw.dragged = true;
                        // Lift dragged card to top
                        if (dw.idx !== cardsModel.count - 1) {
                            cardsModel.move(dw.idx, cardsModel.count - 1, 1);
                            dw.idx = cardsModel.count - 1;
                            win.hoveredIdx = dw.idx;
                        }
                    }
                    if (dw.dragged) {
                        const nx = dw.origWx + (e.x - dw.sx) / Math.max(0.01, win.camZ);
                        const ny = dw.origWy + (e.y - dw.sy) / Math.max(0.01, win.camZ);
                        cardsModel.setProperty(dw.idx, "wx", nx);
                        cardsModel.setProperty(dw.idx, "wy", ny);
                    }
                    return;
                }
                if (win.panning && (pressedButtons & Qt.LeftButton)) {
                    win.camAnimating = false;
                    win.camX = win.panOrigCamX + (e.x - win.panStartX);
                    win.camY = win.panOrigCamY + (e.y - win.panStartY);
                    win.targetX = win.camX;
                    win.targetY = win.camY;
                    return;
                }
                win.hoveredIdx = win.hitCard(e.x, e.y);
            }

            onPressed: (e) => {
                if (win.landing || win.committed) return;
                root.forceActiveFocus();
                if (e.button === Qt.RightButton) {
                    win.exitCamera();
                    return;
                }
                const hit = win.hitCard(e.x, e.y);
                if (hit >= 0) {
                    const c = cardsModel.get(hit);
                    win.dragWin = { idx: hit, sx: e.x, sy: e.y, origWx: c.wx, origWy: c.wy, dragged: false };
                    win.hoveredIdx = hit;
                } else {
                    win.panning = true;
                    win.panStartX = e.x;
                    win.panStartY = e.y;
                    win.panOrigCamX = win.camX;
                    win.panOrigCamY = win.camY;
                }
            }

            onReleased: (e) => {
                if (win.dragWin) {
                    const dw = win.dragWin;
                    win.dragWin = null;
                    if (!dw.dragged) win.enterWindow(dw.idx);
                }
                win.panning = false;
            }

            onCanceled: {
                win.dragWin = null;
                win.panning = false;
            }

            onWheel: (w) => {
                if (win.landing || win.committed || !win.ready) return;
                const dy = w.angleDelta.y || w.angleDelta.x || 0;
                if (dy === 0) return;
                win.wheelAcc += dy;
                while (Math.abs(win.wheelAcc) >= 120) {
                    const dir = win.wheelAcc > 0 ? 1 : -1;
                    win.wheelAcc -= dir * 120;
                    win.zoomAround(w.x, w.y, win.targetZ + dir * 0.10);
                }
                w.accepted = true;
            }
        }

        // Minimal zoom % indicator only (2.1: seamless flow, no heavy mode-switch banner)
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: win.s(22)
            visible: opacity > 0.01
            opacity: win.landing ? 0 : Math.max(0, Math.min(1, (0.98 - win.camZ) * 10))
            Behavior on opacity { NumberAnimation { duration: 140 } }
            width: zoomLbl.implicitWidth + win.s(22)
            height: win.s(28)
            radius: height / 2
            color: Qt.alpha(ThemeBackend.base, 0.78)
            border.width: 1
            border.color: Qt.alpha(ThemeBackend.surface2, 0.42)

            Text {
                id: zoomLbl
                anchors.centerIn: parent
                text: Math.round(win.camZ * 100) + "%"
                font.family: ThemeBackend.fontFamily
                font.pixelSize: Math.round(win.s(11.5))
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
                color: ThemeBackend.mauve
            }
        }
    }
}
