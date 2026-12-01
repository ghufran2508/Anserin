import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../../"

// Full-screen pass-through ghost flight & window-only capture overlay for StageDock.
PanelWindow {
    id: flightWin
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
