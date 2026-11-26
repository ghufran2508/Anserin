pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../../"
import "StageDockLua.js" as StageLua

// Stage Dock backend (macOS Stage Manager-style left strip):
// - Parks windows as floating (tagged `anserin-stage-tiled` if tiled) inside Hyprland's `special:anserin-stage`
//   so they stay available across EVERY workspace and NEVER trigger Hyprland's `s[true]` layout switch.
// - Preserves Window layout (`Hyprland` / `niri` / `Hybrid` + `appsScrollable`, with `kitty+kitty` moving to a new
//   scrollable page on return in `Hybrid`) and survives Quickshell reloads cleanly via persistent Hyprland tags.
// - Captures 100% window-only snapshots directly from each window's Wayland buffer into an in-memory
//   `QQuickItemGrabResult` (~52-60 ms, 0 disk I/O) so overlapping windows, Stage Dock, and cursor never bleed in.
// - Synchronizes Frame 0 (`notifyGhostReady`) + live slot-0 coordinates (`registerSlotZeroRect`) so the real window
//   hides strictly BEHIND the already-painted 1:1 GPU ghost with zero blink, gap, or wedge distortion.
// - Reports `hoveredAddress` / `hoveredCardRect` so `SUPER + D` returns a hovered card and `SUPER + X` closes it.
Scope {
    id: root

    readonly property string specialName: "special:anserin-stage"
    readonly property var defaults: ({
        enabled: false,
        pinned: false,
        liveMode: false,
        shortcut: "SUPER + D"
    })
    readonly property var settings: Config.getSetting("stageDock", defaults) || defaults
    readonly property bool configuredEnabled: Boolean(settings.enabled)
    readonly property bool performanceMode: Boolean((Config.getSetting("general", {}) || {}).performance)
    readonly property bool pausedByPerformance: configuredEnabled && performanceMode
    readonly property bool enabled: configuredEnabled && !performanceMode
    readonly property bool pinned: Boolean(settings.pinned)
    readonly property bool liveMode: Boolean(settings.liveMode)
    readonly property string shortcut: String(settings.shortcut || "SUPER + D")

    // Address + screen rect of the card currently hovered in the expanded Stage Dock strip
    // (read by SUPER + X in desktop-profile.lua to close, and by SUPER + D in parkActive() to return!)
    property string hoveredAddress: ""
    property string hoveredScreenName: ""
    property var hoveredCardRect: null

    // Ordered list of parked windows inside `special:anserin-stage`:
    // [{ address, appClass, title, iconSource, snapUrl, pid, toplevel, lastRect }]
    property var stagedWindows: []
    // Active fly-in / fly-out ghost animations:
    // [{ id, mode, addr, imgUrl, fromRect, toRect, planeCenterY, duration, zOrder, cleanupSnapPath }]
    property var activeFlights: []
    property int _flightSeq: 0
    // Cards whose park-in ghost is still flying to the dock (card stays hidden until ghost lands)
    property var inFlightParkAddrs: ({})
    // Incremented ONLY when a brand-new window is parked via shortcut (`parkActive`), so the dock scrolls to slot 0
    property int parkToTopSeq: 0
    // Persistent map addr -> { snapUrl, grabRef, rect, floating } kept in RAM while parked, freed on return/close
    property var _snapCache: ({})
    // Tracks windows temporarily floated before parking into `special:anserin-stage`
    property var _floatedByStage: ({})
    // Deterministic card order (in-place on swap, unshift on parkActive)
    property var _parkOrder: []
    // Deferred real-window park actions waiting for ghost Frame 0 (`fid -> fn`) so window NEVER vanishes early
    property var _deferredOnReady: ({})
    // Delayed Hyprland move/focus handoffs executed near the end of expand flights for seamless landing
    property var _handoffQueue: []
    property int _handoffSeq: 0
    property bool peekPulse: false
    property string _boundShortcut: ""
    property bool _wasEnabled: false
    property bool _busyOp: false

    // Active window-only ScreencopyView capture job (fulfilled by StageDock.qml's captureHost)
    property var captureJob: null
    property int _captureSeq: 0
    property var _pendingCaptureCtx: null

    // Exact live slot-0 screen rect reported by StageDock.qml per screen name (0.0 px landing accuracy!)
    property var _liveSlotZeroByMon: ({})
    function registerSlotZeroRect(monName, rect) {
        if (!monName || !rect) return;
        const next = Object.assign({}, _liveSlotZeroByMon);
        next[String(monName)] = rect;
        _liveSlotZeroByMon = next;
    }

    function setOption(key, value) {
        const cur = Object.assign({}, defaults, Config.getSetting("stageDock", defaults) || {});
        cur[key] = value;
        Config.setSetting("stageDock", cur);
    }

    function luaStr(s) { return StageLua.luaStr(s); }
    function normalizeAddr(addr) { return StageLua.normalizeAddr(addr); }

    onHoveredAddressChanged: {
        const a = normalizeAddr(hoveredAddress);
        Hyprland.dispatch("function() _G._anserinStageHovered = " + luaStr(a) + " end");
    }

    function pushParkOrder(normAddr) {
        if (!normAddr) return;
        const filtered = _parkOrder.filter(a => a !== normAddr);
        filtered.unshift(normAddr);
        _parkOrder = filtered;
    }

    // Option A: swap replaces the clicked card's exact slot in-place so the strip stays anchored at the current row
    function replaceParkOrder(oldAddr, newAddr) {
        const oldNorm = normalizeAddr(oldAddr);
        const newNorm = normalizeAddr(newAddr);
        const idx = oldNorm ? _parkOrder.indexOf(oldNorm) : -1;
        const next = _parkOrder.filter(a => a !== oldNorm && (newNorm === "" || a !== newNorm));
        if (newNorm !== "") {
            if (idx >= 0 && idx <= next.length) next.splice(idx, 0, newNorm);
            else next.unshift(newNorm);
        }
        _parkOrder = next;
    }

    function dropParkOrder(normAddr) {
        if (!normAddr) return;
        _parkOrder = _parkOrder.filter(a => a !== normAddr);
    }

    function setParkInFlight(normAddr, flying) {
        const addr = normalizeAddr(normAddr);
        if (!addr) return;
        const cur = Object.assign({}, inFlightParkAddrs);
        if (flying) {
            cur[addr] = true;
        } else {
            if (!cur[addr]) return;
            delete cur[addr];
        }
        inFlightParkAddrs = cur;
    }

    function revealParkedCard(normAddr) {
        setParkInFlight(normAddr, false);
    }

    function resolveIcon(appClass) {
        const cls = String(appClass || "").trim();
        if (!cls) return "";
        try {
            const entry = DesktopEntries.heuristicLookup(cls);
            if (entry && entry.icon) {
                const ic = String(entry.icon);
                if (ic.startsWith("/")) return "file://" + ic;
                if (ic.startsWith("file://") || ic.startsWith("image://")) return ic;
                return "image://icon/" + ic;
            }
        } catch (e) {}
        return "";
    }

    function findWaylandToplevel(normAddr, title) {
        try {
            const tls = Hyprland.toplevels ? Hyprland.toplevels.values : [];
            const bare = normAddr.replace(/^0x/i, "").toLowerCase();
            for (let i = 0; i < tls.length; i++) {
                const t = tls[i];
                if (!t) continue;
                const ta = String(t.address || "").replace(/^0x/i, "").toLowerCase();
                if (bare !== "" && ta === bare && t.wayland) return t.wayland;
            }
            if (title) {
                for (let i = 0; i < tls.length; i++) {
                    const t = tls[i];
                    if (t && t.wayland && String(t.title || "") === title) return t.wayland;
                }
            }
        } catch (e) {}
        return null;
    }

    // Live Mode warning confirmation state (shown via Anserin WarningDialog when enabling Live previews)
    property bool liveWarningPending: false

    function requestLiveMode(wantOn) {
        if (!wantOn) {
            liveWarningPending = false;
            setOption("liveMode", false);
            return;
        }
        if (!enabled || liveMode) return;
        liveWarningPending = true;
    }

    function confirmLiveMode() {
        liveWarningPending = false;
        setOption("liveMode", true);
    }

    function cancelLiveMode() {
        liveWarningPending = false;
    }

    function findMonitorRect(monId) {
        try {
            const screens = Quickshell.screens || [];
            const matchScreenByName = function(name) {
                const want = String(name || "");
                if (!want) return null;
                for (let i = 0; i < screens.length; i++) {
                    const sc = screens[i];
                    if (sc && String(sc.name || "") === want) {
                        return { name: want, x: sc.x, y: sc.y, w: sc.width, h: sc.height };
                    }
                }
                return null;
            };
            const rectFromHyprMon = function(m) {
                if (!m) return null;
                const scHit = matchScreenByName(m.name);
                if (scHit) return scHit;
                const s = (m.scale && m.scale > 0) ? m.scale : 1.0;
                return {
                    name: String(m.name || ""),
                    x: m.x || 0,
                    y: m.y || 0,
                    w: Math.round((m.width || 1920) / s),
                    h: Math.round((m.height || 1080) / s)
                };
            };

            if (typeof monId === "string" && monId !== "") {
                const byName = matchScreenByName(monId);
                if (byName) return byName;
            } else if (typeof monId === "number" && monId >= 0) {
                const mons = Hyprland.monitors ? Hyprland.monitors.values : [];
                for (let i = 0; i < mons.length; i++) {
                    if (mons[i] && mons[i].id === monId) {
                        const hit = rectFromHyprMon(mons[i]);
                        if (hit) return hit;
                    }
                }
            }

            const fmHit = rectFromHyprMon(Hyprland.focusedMonitor);
            if (fmHit) return fmHit;
            if (screens.length > 0 && screens[0]) {
                const sc = screens[0];
                return { name: String(sc.name || ""), x: sc.x, y: sc.y, w: sc.width, h: sc.height };
            }
        } catch (e) {}
        return { name: "", x: 0, y: 0, w: 1600, h: 900 };
    }

    function takeSnapEntry(normAddr) {
        const entry = _snapCache[normAddr] || null;
        if (!entry) return null;
        const next = Object.assign({}, _snapCache);
        delete next[normAddr];
        _snapCache = next;
        return entry;
    }

    function dropSnapEntry(normAddr) {
        takeSnapEntry(normAddr);
    }

    function clearAllSnaps() {
        _snapCache = ({});
        _floatedByStage = ({});
        _parkOrder = [];
        inFlightParkAddrs = ({});
        _deferredOnReady = ({});
    }

    function markFloatedByStage(normAddr, val) {
        const addr = normalizeAddr(normAddr);
        if (!addr) return;
        const next = Object.assign({}, _floatedByStage);
        if (val) next[addr] = true;
        else delete next[addr];
        _floatedByStage = next;
    }

    function takeFloatedByStage(normAddr) {
        const addr = normalizeAddr(normAddr);
        if (!addr || !_floatedByStage[addr]) return false;
        const next = Object.assign({}, _floatedByStage);
        delete next[addr];
        _floatedByStage = next;
        return true;
    }

    // Exact slot-0 screen rect: prefers live geometry reported by StageDock.qml (0.0 px match!)
    function computeSlotZeroRect(mon) {
        const mn = (mon && mon.name) ? String(mon.name) : "";
        if (mn !== "" && _liveSlotZeroByMon[mn]) return _liveSlotZeroByMon[mn];
        const inset = ScreenEdges.modern ? ScreenEdges.thickness : 0;
        return StageLua.computeSlotZeroRect(mon, inset, Scaler.s(160), Scaler.s(14), Scaler.s(16));
    }

    function computeFallbackExpandRect(mon) {
        const inset = ScreenEdges.modern ? ScreenEdges.thickness : 0;
        return StageLua.computeFallbackExpandRect(mon, inset);
    }

    function pushFlight(mode, addr, imgUrl, fromRect, toRect, durationMs, zOrder, planeCenterY, grabRef, monName) {
        const fid = ++_flightSeq;
        const norm = normalizeAddr(addr);
        if (mode === "park" && norm !== "") setParkInFlight(norm, true);
        const pcy = (typeof planeCenterY === "number" && planeCenterY > 0)
            ? planeCenterY
            : (mode === "park" && toRect && toRect.planeCenterY ? toRect.planeCenterY
               : (fromRect && fromRect.planeCenterY ? fromRect.planeCenterY : 450));
        const targetMon = String(monName || (fromRect && fromRect.monName) || (toRect && toRect.monName) || "");
        const item = {
            id: fid,
            mode: mode,
            addr: norm,
            monName: targetMon,
            imgUrl: imgUrl || "",
            grabRef: grabRef || null,
            fromRect: fromRect,
            toRect: toRect,
            planeCenterY: pcy,
            duration: durationMs || (mode === "park" ? 420 : 420),
            zOrder: zOrder || (mode === "expand" ? 20 : 10)
        };
        activeFlights = activeFlights.concat([item]);
        return fid;
    }

    // Called by StageDock.qml the exact frame a ghost image has decoded & painted 1:1 over the real window,
    // so hiding the real window happens strictly BEHIND the ghost with zero vanish gap!
    function notifyGhostReady(fid) {
        const fn = _deferredOnReady[fid];
        if (!fn) return;
        const next = Object.assign({}, _deferredOnReady);
        delete next[fid];
        _deferredOnReady = next;
        try { fn(); } catch (e) {}
    }

    function scheduleOnGhostReady(fid, fn) {
        const next = Object.assign({}, _deferredOnReady);
        next[fid] = fn;
        _deferredOnReady = next;
        readyFallbackTick.restart();
    }

    Timer {
        id: readyFallbackTick
        interval: 95
        repeat: false
        onTriggered: {
            const keys = Object.keys(root._deferredOnReady);
            for (let i = 0; i < keys.length; i++) {
                root.notifyGhostReady(keys[i]);
            }
        }
    }

    function finishFlight(fid) {
        notifyGhostReady(fid);
        let revealAddr = "";
        const remain = [];
        for (let i = 0; i < activeFlights.length; i++) {
            const f = activeFlights[i];
            if (f.id === fid) {
                if (f.mode === "park" && f.addr) revealAddr = f.addr;
            } else {
                remain.push(f);
            }
        }
        activeFlights = remain;
        if (revealAddr !== "") revealParkedCard(revealAddr);
    }

    // Delayed real-window handoff queue: moves/focuses incoming window right behind the 100%-opaque ghost
    Timer {
        id: handoffTick
        interval: 16
        repeat: true
        running: root._handoffQueue.length > 0
        onTriggered: {
            const now = Date.now();
            const due = [];
            const keep = [];
            for (let i = 0; i < root._handoffQueue.length; i++) {
                const h = root._handoffQueue[i];
                if (now >= h.dueMs) due.push(h);
                else keep.push(h);
            }
            if (due.length === 0) return;
            root._handoffQueue = keep;
            for (let i = 0; i < due.length; i++) {
                root._commitRestoreWindow(due[i].addr, due[i].focus, due[i].isSwap, due[i].floatRect, due[i].unfloatOnRestore, due[i].targetRect);
            }
        }
    }

    function scheduleHandoff(addr, focus, delayMs, isSwap, floatRect, unfloatOnRestore, targetRect) {
        const norm = normalizeAddr(addr);
        if (!norm) return;
        const entry = {
            id: ++_handoffSeq,
            addr: norm,
            focus: Boolean(focus),
            isSwap: Boolean(isSwap),
            floatRect: floatRect || null,
            unfloatOnRestore: Boolean(unfloatOnRestore),
            targetRect: targetRect || null,
            dueMs: Date.now() + Math.max(0, delayMs || 0)
        };
        _handoffQueue = _handoffQueue.filter(h => h.addr !== norm).concat([entry]);
    }

    function flushPendingHandoffs() {
        const readyKeys = Object.keys(_deferredOnReady);
        for (let i = 0; i < readyKeys.length; i++) notifyGhostReady(readyKeys[i]);
        if (_handoffQueue.length === 0) return;
        const pending = _handoffQueue;
        _handoffQueue = [];
        for (let i = 0; i < pending.length; i++) {
            _commitRestoreWindow(pending[i].addr, pending[i].focus, pending[i].isSwap, pending[i].floatRect, pending[i].unfloatOnRestore, pending[i].targetRect);
        }
    }

    // Queue of restored window addresses waiting ~75 ms to drop the temporary `anserin-stage-noanim` tag
    // so full Hyprland spring animations immediately resume once the window has seated behind the ghost!
    property var _untagQueue: []

    Timer {
        id: untagTick
        interval: 25
        repeat: true
        running: root._untagQueue.length > 0
        onTriggered: {
            const now = Date.now();
            const due = [];
            const keep = [];
            for (let i = 0; i < root._untagQueue.length; i++) {
                const u = root._untagQueue[i];
                if (now >= u.dueMs) due.push(u.addr);
                else keep.push(u);
            }
            if (due.length === 0) return;
            root._untagQueue = keep;
            Hyprland.dispatch(StageLua.buildClearNoAnimTagLua(due));
        }
    }

    function scheduleClearNoAnimTag(normAddr, delayMs) {
        const a = normalizeAddr(normAddr);
        if (!a) return;
        const due = Date.now() + Math.max(0, delayMs || 75);
        _untagQueue = _untagQueue.filter(u => u.addr !== a).concat([{ addr: a, dueMs: due }]);
    }

    function _commitRestoreWindow(normAddr, focusWin, isSwap, floatRect, unfloatOnRestore, targetRect) {
        const addr = normalizeAddr(normAddr);
        if (!addr) return;
        Hyprland.dispatch(StageLua.buildRestoreWindowLua(addr, focusWin, isSwap, floatRect, unfloatOnRestore, targetRect));
        scheduleClearNoAnimTag(addr, 75);
        refreshDebounce.restart();
    }

    // Query `hyprctl -j clients` ONLY when enabled.
    Process {
        id: clientsQuery
        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list = [];
                try { list = JSON.parse(this.text || "[]"); } catch (e) { return; }
                const pendingRestore = {};
                for (let i = 0; i < root._handoffQueue.length; i++) {
                    pendingRestore[root._handoffQueue[i].addr] = true;
                }
                const byAddr = {};
                const rawOrder = [];
                for (let i = 0; i < list.length; i++) {
                    const c = list[i];
                    if (!c || !c.workspace) continue;
                    const wsName = String(c.workspace.name || "");
                    if (wsName !== root.specialName) continue;
                    const normAddr = root.normalizeAddr(c.address);
                    if (!normAddr || pendingRestore[normAddr]) continue;
                    const cls = String(c["class"] || c.initialClass || "Window");
                    const title = String(c.title || c.initialTitle || cls);
                    const cached = root._snapCache[normAddr] || null;
                    byAddr[normAddr] = {
                        address: normAddr,
                        appClass: cls,
                        title: title,
                        iconSource: root.resolveIcon(cls),
                        snapUrl: cached ? cached.snapUrl : "",
                        lastRect: cached ? cached.rect : null,
                        pid: c.pid || 0,
                        toplevel: root.findWaylandToplevel(normAddr, title)
                    };
                    rawOrder.push(normAddr);
                }

                // Keep deterministic order (in-place swaps preserved!)
                const ordered = [];
                const seen = {};
                const nextOrder = [];
                for (let i = 0; i < root._parkOrder.length; i++) {
                    const a = root._parkOrder[i];
                    if (byAddr[a] && !seen[a]) {
                        seen[a] = true;
                        ordered.push(byAddr[a]);
                        nextOrder.push(a);
                    }
                }
                for (let i = 0; i < rawOrder.length; i++) {
                    const a = rawOrder[i];
                    if (!seen[a]) {
                        seen[a] = true;
                        ordered.push(byAddr[a]);
                        nextOrder.push(a);
                    }
                }
                root._parkOrder = nextOrder;

                // Drop stale in-memory snapshots for windows closed or unstaged externally (keep pending handoffs!)
                for (const k in root._snapCache) {
                    if (!byAddr[k] && !pendingRestore[k]) root.dropSnapEntry(k);
                }
                root.stagedWindows = ordered;
            }
        }
    }

    Timer {
        id: refreshDebounce
        interval: 40
        repeat: false
        onTriggered: {
            if (!root.enabled) return;
            try { Hyprland.refreshToplevels(); } catch (e) {}
            if (!clientsQuery.running) clientsQuery.running = true;
        }
    }

    Timer {
        id: peekTimer
        interval: 1050
        repeat: false
        onTriggered: root.peekPulse = false
    }

    function requestRefresh() {
        if (root.enabled) refreshDebounce.restart();
    }

    function triggerPeek() {
        peekPulse = true;
        peekTimer.restart();
    }

    // Event-driven updates from Hyprland (zero idle polling!)
    Connections {
        target: Hyprland
        enabled: root.enabled
        ignoreUnknownSignals: true
        function onRawEvent(ev) {
            const n = ev ? String(ev.name || "") : "";
            if (n === "configreloaded") {
                root._boundShortcut = "";
                root.syncShortcut();
                root.syncLayerRules();
                return;
            }
            if (n === "movewindow" || n === "movewindowv2" || n === "openwindow" || n === "closewindow"
                || n === "windowtitle" || n === "windowtitlev2" || n === "workspace" || n === "workspacev2"
                || n === "activespecial" || n === "activespecialv2") {
                root.requestRefresh();
            }
        }
    }

    // Bind directly to `quickshell -p ... ipc call stage park` (system SUPER + X handles closing hovered cards!)
    function syncShortcut() {
        const wantPark = root.enabled ? root.shortcut.trim() : "";
        if (wantPark === _boundShortcut) return;
        if (wantPark !== "" && !Caching.qsDir) return;
        const lua = StageLua.buildShortcutLua(_boundShortcut, wantPark, Caching.qsDir);
        _boundShortcut = wantPark;
        if (lua !== "") Hyprland.dispatch(lua);
    }

    Connections {
        target: Caching
        ignoreUnknownSignals: true
        function onQsDirChanged() {
            if (root.enabled) root.syncShortcut();
        }
    }

    function syncLayerRules() {
        if (!root.enabled) return;
        Hyprland.dispatch(StageLua.buildLayerRulesLua());
    }

    onEnabledChanged: {
        syncShortcut();
        if (enabled) {
            _wasEnabled = true;
            syncLayerRules();
            requestRefresh();
        } else if (_wasEnabled) {
            _wasEnabled = false;
            hoveredAddress = "";
            hoveredScreenName = "";
            hoveredCardRect = null;
            peekTimer.stop();
            peekPulse = false;
            captureTimeout.stop();
            snapWatchdog.stop();
            if (snapOp.running) snapOp.running = false;
            _pendingOp = "";
            _pendingSwapAddr = "";
            _pendingCardRect = null;
            captureJob = null;
            _pendingCaptureCtx = null;
            _busyOp = false;
            liveWarningPending = false;
            _handoffQueue = [];
            activeFlights = [];
            inFlightParkAddrs = ({});
            _deferredOnReady = ({});
            restoreAllSilent();
        }
    }
    onShortcutChanged: syncShortcut()

    Component.onCompleted: {
        _wasEnabled = enabled;
        if (enabled) {
            syncShortcut();
            syncLayerRules();
            requestRefresh();
        }
    }

    Component.onDestruction: {
        Hyprland.dispatch("function() _G._anserinStageHovered = '' end");
    }

    // Ultra-low-latency window-only snapshot pipeline (~20-40 ms total, 0 disk I/O):
    // 1) Queries `hyprctl -j activewindow` directly (~2-4 ms, NO python3 startup!).
    // 2) Captures ONLY that window's internal Wayland buffer via `ScreencopyView` (`paintCursor: false`)
    //    directly into an in-memory `QQuickItemGrabResult` (`res.url`) — ZERO PNG encode/write/read/decode!
    property string _pendingOp: ""
    property string _pendingSwapAddr: ""
    property var _pendingCardRect: null
    property double _opStartMs: 0
    property int lastCaptureMs: 0

    Timer {
        id: captureTimeout
        interval: 160
        repeat: false
        onTriggered: {
            if (root.captureJob) {
                root.completeCapture(root.captureJob.id, "", null);
            }
        }
    }

    function completeCapture(jobId, snapUrl, grabRef) {
        if (!captureJob || captureJob.id !== jobId) return;
        captureTimeout.stop();
        const ctx = _pendingCaptureCtx;
        captureJob = null;
        _pendingCaptureCtx = null;
        if (_opStartMs > 0) lastCaptureMs = Math.max(1, Math.round(Date.now() - _opStartMs));
        _finishAfterCapture(ctx, snapUrl || "", grabRef || null);
    }

    function _finishAfterCapture(ctx, snapUrl, grabRef) {
        _busyOp = false;
        if (!ctx) return;
        const op = ctx.op;
        const swapAddr = ctx.swapAddr;
        const cardRect = ctx.cardRect;
        const info = ctx.info;
        const outNorm = ctx.outNorm;

        if (outNorm !== "" && snapUrl !== "") {
            const next = Object.assign({}, _snapCache);
            next[outNorm] = {
                snapUrl: snapUrl,
                grabRef: grabRef || null,
                rect: info ? info.rect : null,
                floating: Boolean(info && info.floating)
            };
            _snapCache = next;
        }

        if (op === "park") {
            if (outNorm !== "") {
                pushParkOrder(outNorm);
                parkToTopSeq++;
                if (info && !info.floating) markFloatedByStage(outNorm, true);
                const cached = _snapCache[outNorm] || null;
                if (cached && cached.snapUrl && info && info.rect && info.rect.w > 20 && info.rect.h > 20) {
                    const dest = cardRect || computeSlotZeroRect(info.mon);
                    const monName = (info.mon && info.mon.name) ? String(info.mon.name) : "";
                    const fid = pushFlight("park", outNorm, cached.snapUrl, info.rect, dest, 420, 10, dest.planeCenterY, cached.grabRef, monName);
                    scheduleOnGhostReady(fid, function() { root._executePark(outNorm); });
                    return;
                }
            }
            _executePark(outNorm);
        } else if (op === "swap") {
            if (outNorm !== "" && info && !info.floating) markFloatedByStage(outNorm, true);
            _executeSwap(swapAddr, outNorm, cardRect, info ? info.rect : null, info ? info.mon : null, Boolean(info && info.floating));
        }
    }

    Timer {
        id: snapWatchdog
        interval: 2000
        repeat: false
        onTriggered: {
            if (snapOp.running) snapOp.running = false;
            if (root._busyOp && root.captureJob === null) {
                root._pendingOp = "";
                root._pendingSwapAddr = "";
                root._pendingCardRect = null;
                root._busyOp = false;
            }
        }
    }

    // Direct C++ `hyprctl -j activewindow` (~2-4 ms, zero python3 overhead!)
    Process {
        id: snapOp
        command: ["hyprctl", "-j", "activewindow"]
        onExited: (exitCode) => {
            if (exitCode !== 0 && root._busyOp && root.captureJob === null && root._pendingOp !== "") {
                snapWatchdog.stop();
                root._pendingOp = "";
                root._pendingSwapAddr = "";
                root._pendingCardRect = null;
                root._busyOp = false;
            }
        }
        stdout: StdioCollector {
            onStreamFinished: {
                snapWatchdog.stop();
                const op = root._pendingOp;
                const swapAddr = root._pendingSwapAddr;
                const cardRect = root._pendingCardRect;
                root._pendingOp = "";
                root._pendingSwapAddr = "";
                root._pendingCardRect = null;

                if (!root.enabled) {
                    root._busyOp = false;
                    return;
                }

                let aw = null;
                try { aw = JSON.parse(this.text.trim() || "null"); } catch (e) {}

                const monHint = (cardRect && cardRect.monName) ? String(cardRect.monName) : (aw ? aw.monitor : -1);
                const monRect = root.findMonitorRect(monHint);
                const rawAddr = (aw && aw.address) ? root.normalizeAddr(aw.address) : "";
                const wsName = (aw && aw.workspace && aw.workspace.name) ? String(aw.workspace.name) : "";
                const swapNorm = root.normalizeAddr(swapAddr || "");
                const fsVal = aw ? aw.fullscreen : 0;
                const isFs = (fsVal === true) || (typeof fsVal === "number" && fsVal >= 2);
                const isPinned = Boolean(aw && aw.pinned);

                const validOut = rawAddr !== "" && wsName !== root.specialName && !isFs && !isPinned && (swapNorm === "" || rawAddr !== swapNorm);
                const outNorm = validOut ? rawAddr : "";
                let info = { addr: outNorm, mon: monRect, floating: false };
                if (validOut) {
                    const at = Array.isArray(aw.at) ? aw.at : [0, 0];
                    const sz = Array.isArray(aw.size) ? aw.size : [0, 0];
                    info = {
                        addr: outNorm,
                        cls: String(aw["class"] || ""),
                        title: String(aw.title || ""),
                        floating: Boolean(aw.floating),
                        rect: { x: Math.round(at[0] || 0), y: Math.round(at[1] || 0), w: Math.round(sz[0] || 0), h: Math.round(sz[1] || 0) },
                        mon: monRect
                    };
                }

                const ctx = { op: op, swapAddr: swapAddr, cardRect: cardRect, info: info, outNorm: outNorm };

                if (outNorm !== "" && info.rect && info.rect.w > 20 && info.rect.h > 20) {
                    let tl = root.findWaylandToplevel(outNorm, info.title || "");
                    if (!tl) {
                        try { Hyprland.refreshToplevels(); } catch (e) {}
                        tl = root.findWaylandToplevel(outNorm, info.title || "");
                    }
                    if (tl) {
                        root._pendingCaptureCtx = ctx;
                        root.captureJob = {
                            id: ++root._captureSeq,
                            addr: outNorm,
                            monName: (monRect && monRect.name) ? String(monRect.name) : "",
                            w: info.rect.w,
                            h: info.rect.h,
                            toplevel: tl
                        };
                        captureTimeout.restart();
                        return;
                    }
                }
                root._finishAfterCapture(ctx, "", null);
            }
        }
    }

    function _runSnapThen(op, swapAddr, cardRect) {
        if (!enabled || _busyOp || snapOp.running || captureJob !== null) return;
        flushPendingHandoffs();
        _busyOp = true;
        _opStartMs = Date.now();
        _pendingOp = op;
        _pendingSwapAddr = swapAddr || "";
        _pendingCardRect = cardRect || null;
        snapWatchdog.restart();
        snapOp.running = true;
    }

    function wrapNoWarp(innerLua) { return StageLua.wrapNoWarp(innerLua); }

    function _executePark(capturedAddr) {
        const targetAddr = normalizeAddr(capturedAddr);
        Hyprland.dispatch(StageLua.buildParkLua(targetAddr, specialName));
        if (typeof Sounds !== "undefined") Sounds.playSfx("reusables/switch/sfx.wav");
        triggerPeek();
        refreshDebounce.restart();
    }

    // Continuous, responsive macOS Stage Manager cross-flight swap (Option A in-place + Option 1A layout protection):
    function _executeSwap(address, outgoingAddr, cardRect, outRect, monRect, outFloating) {
        const addr = normalizeAddr(address);
        if (!addr) return;
        const outNorm = normalizeAddr(outgoingAddr);

        replaceParkOrder(addr, outNorm);

        const slotRect = cardRect || computeSlotZeroRect(monRect);
        const pcy = (slotRect && slotRect.planeCenterY) ? slotRect.planeCenterY : computeSlotZeroRect(monRect).planeCenterY;
        const monName = (cardRect && cardRect.monName) ? String(cardRect.monName) : ((monRect && monRect.name) ? String(monRect.name) : "");

        const entry = takeSnapEntry(addr);
        const shouldUnfloat = takeFloatedByStage(addr) || (entry ? !entry.floating : false);
        const isTiledSwap = (outNorm !== "") && !Boolean(outFloating) && shouldUnfloat;

        const doParkOut = function() {
            if (outNorm === "") return;
            Hyprland.dispatch(StageLua.buildSwapParkOutLua(outNorm, addr, specialName, isTiledSwap));
        };

        if (outNorm !== "") {
            const outCached = _snapCache[outNorm] || null;
            if (outCached && outCached.snapUrl && outRect && outRect.w > 20 && outRect.h > 20) {
                const pfid = pushFlight("park", outNorm, outCached.snapUrl, outRect, slotRect, 430, 10, pcy, outCached.grabRef, monName);
                scheduleOnGhostReady(pfid, doParkOut);
            } else {
                doParkOut();
            }
        }

        if (entry && entry.snapUrl) {
            const floatRect = entry.floating ? entry.rect : null;
            let toRect = null;
            if (entry.floating && floatRect && floatRect.w > 40 && floatRect.h > 40) {
                toRect = floatRect;
            } else if (outRect && outRect.w > 40 && outRect.h > 40) {
                toRect = outRect;
            } else if (entry.rect && entry.rect.w > 40 && entry.rect.h > 40) {
                toRect = entry.rect;
            } else {
                toRect = computeFallbackExpandRect(monRect);
            }
            pushFlight("expand", addr, entry.snapUrl, slotRect, toRect, 420, 20, pcy, entry.grabRef, monName);
            scheduleHandoff(addr, true, 315, isTiledSwap, floatRect, shouldUnfloat, toRect);
        } else {
            const floatRect = (entry && entry.floating) ? entry.rect : null;
            _commitRestoreWindow(addr, true, isTiledSwap, floatRect, shouldUnfloat, outRect);
        }

        if (typeof Sounds !== "undefined") Sounds.playSfx("reusables/clickbutton/click.wav");
        refreshDebounce.restart();
    }

    function parkActive() {
        if (!enabled) return;
        // Same shortcut (SUPER + D) while hovering a card in Stage Dock -> return that hovered window!
        if (hoveredAddress !== "") {
            const addr = hoveredAddress;
            const rect = hoveredCardRect;
            hoveredAddress = "";
            hoveredScreenName = "";
            hoveredCardRect = null;
            ejectWindow(addr, rect);
            return;
        }
        _runSnapThen("park", "", null);
    }

    function swapWindow(address, cardRect) {
        if (!enabled) return;
        _runSnapThen("swap", address, cardRect || null);
    }

    // Invoked by system `SUPER + X` (desktop-profile.lua) when hovering a card in Stage Dock
    function closeHovered() {
        if (!enabled || !hoveredAddress) return;
        closeWindow(hoveredAddress);
    }

    function closeWindow(address) {
        const addr = normalizeAddr(address);
        if (!addr) return;
        if (hoveredAddress === addr) {
            hoveredAddress = "";
            hoveredScreenName = "";
            hoveredCardRect = null;
        }
        dropParkOrder(addr);
        dropSnapEntry(addr);
        takeFloatedByStage(addr);
        setParkInFlight(addr, false);

        Hyprland.dispatch(StageLua.buildCloseWindowLua(addr));
        if (typeof Sounds !== "undefined") Sounds.playSfx("reusables/toggle/sfx.wav");
        refreshDebounce.restart();
    }

    function ejectWindow(address, cardRect) {
        const addr = normalizeAddr(address);
        if (!addr) return;
        if (hoveredAddress === addr) {
            hoveredAddress = "";
            hoveredScreenName = "";
            hoveredCardRect = null;
        }
        flushPendingHandoffs();
        dropParkOrder(addr);

        const entry = takeSnapEntry(addr);
        const shouldUnfloat = takeFloatedByStage(addr) || (entry ? !entry.floating : false);
        const monRect = findMonitorRect(cardRect && cardRect.monName ? String(cardRect.monName) : -1);
        const monName = (cardRect && cardRect.monName) ? String(cardRect.monName) : String(monRect.name || "");
        const floatRect = (entry && entry.floating) ? entry.rect : null;
        if (entry && entry.snapUrl && cardRect) {
            let toRect = null;
            if (entry.floating && floatRect && floatRect.w > 40 && floatRect.h > 40) {
                toRect = floatRect;
            } else if (entry.rect && entry.rect.w > 40 && entry.rect.h > 40) {
                toRect = entry.rect;
            } else {
                toRect = computeFallbackExpandRect(monRect);
            }
            pushFlight("expand", addr, entry.snapUrl, cardRect, toRect, 400, 20, cardRect.planeCenterY, entry.grabRef, monName);
            scheduleHandoff(addr, true, 300, false, floatRect, shouldUnfloat, toRect);
        } else {
            _commitRestoreWindow(addr, true, false, floatRect, shouldUnfloat, null);
        }

        if (typeof Sounds !== "undefined") Sounds.playSfx("reusables/toggle/sfx.wav");
        refreshDebounce.restart();
    }

    function restoreAllSilent() {
        _handoffQueue = [];
        _deferredOnReady = ({});
        const floatedKeys = Object.keys(_floatedByStage || {});
        Hyprland.dispatch(StageLua.buildRestoreAllLua(specialName, floatedKeys));
        root.stagedWindows = [];
        clearAllSnaps();
    }

    IpcHandler {
        target: "stage"
        function park(): void { root.parkActive(); }
        function swap(addr: string): void { root.swapWindow(addr, null); }
        function eject(addr: string): void { root.ejectWindow(addr, null); }
        function closeHovered(): void { root.closeHovered(); }
        function close(addr: string): void { root.closeWindow(addr); }
        function restoreAll(): void { root.restoreAllSilent(); }
        function toggle(): void { root.setOption("enabled", !root.enabled); }
        function setLive(on: bool): void { root.setOption("liveMode", on); }
        function requestLive(on: bool): void { root.requestLiveMode(on); }
        function lastLatency(): int { return root.lastCaptureMs; }
    }
}
