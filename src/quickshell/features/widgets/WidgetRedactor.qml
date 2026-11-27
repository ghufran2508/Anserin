import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Widgets
import "../../"
import "../../ui"
import "../widgets"
import "RedactorSnapMath.js" as SnapMath
import "../../ui/expressive"
import "faces"

Scope {
    id: root

    property bool isActive: false
    property string targetMonitorName: ""
    property string targetSelectedWidgetId: ""
    property var lockEditor: null
    property bool sessionLocked: false
    onSessionLockedChanged: if (sessionLocked) close()
    readonly property var activeWidgetsModel: (redactorWindowLoader.item && redactorWindowLoader.item.activeWidgetsModel) ? redactorWindowLoader.item.activeWidgetsModel : null

    function open(mon, widgetId, context) {
        if (context) {
            if (lockEditor && (context === "lockscreen" || context === "dashboard")) lockEditor.open(mon);
            return;
        }
        if (root.isActive && root.targetMonitorName !== (mon || "")) root.close();
        root.targetMonitorName = (mon && typeof mon === "string") ? mon.trim() : "";
        root.targetSelectedWidgetId = (widgetId && typeof widgetId === "string") ? widgetId.trim() : "";

        if (redactorWindowLoader.item) {
            let win = redactorWindowLoader.item;
            if (root.targetMonitorName !== "" && win.monitorName !== root.targetMonitorName) {
                win.monitorName = root.targetMonitorName;
            }
            if (win.redactorMode) {
                win.redactorMode.selectedId = root.targetSelectedWidgetId;
            }
        }

        root.isActive = true;

        if (Caching.runDir) {
            Quickshell.execDetached(["bash", "-c", "rm -f '" + Caching.runDir + "/redactor_selected_widget' '" + Caching.runDir + "/redactor_target_monitor'"]);
        }
    }

    function close() {
        if (redactorWindowLoader.item && redactorWindowLoader.item.redactorMode) {
            redactorWindowLoader.item.redactorMode.selectedId = "";
        }
        if (redactorWindowLoader.item && redactorWindowLoader.item.redactorMode) redactorWindowLoader.item.redactorMode.saveConfig();
        root.isActive = false;
        root.targetSelectedWidgetId = "";
        root.targetMonitorName = "";

        if (Caching.runDir) {
            Quickshell.execDetached(["bash", "-c", "rm -f '" + Caching.runDir + "/redactor_selected_widget' '" + Caching.runDir + "/redactor_target_monitor'"]);
        }
    }

    function toggle(mon, widgetId) {
        if (root.isActive) {
            root.close();
        } else {
            root.open(mon, widgetId);
        }
    }


    // IPC targets "redactor" and "widget-redactor" are owned by Shell.qml so this 2800-line editor stays unloaded until opened.

    Loader {
        id: redactorWindowLoader
        active: root.isActive

        sourceComponent: Component {
            PanelWindow {
                id: redactorWindow
                color: "transparent"

                property alias redactorMode: redactorMode
                property alias activeWidgetsModel: redactorMode.activeWidgetsModel

                property string monitorName: {
                    if (root.targetMonitorName && root.targetMonitorName !== "") {
                        return root.targetMonitorName;
                    }
                    let envMon = Quickshell.env("QS_WIDGET_MONITOR");
                    if (envMon && envMon.trim() !== "") return envMon.trim();
                    return (Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "");
                }

                property var targetScreen: {
                    let scr = Quickshell.screens.find(s => s.name === redactorWindow.monitorName);
                    return scr || (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null);
                }
                readonly property string desktopMonitorName: (monitorName || (targetScreen ? targetScreen.name : "default")).replace(/[^a-zA-Z0-9_-]/g, "_")
                readonly property string safeMonitorName: desktopMonitorName
                screen: redactorWindow.targetScreen

                WlrLayershell.namespace: "qs-widget-redactor-" + redactorWindow.safeMonitorName
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

                exclusionMode: ExclusionMode.Ignore
                focusable: true

                anchors.top: true
                anchors.left: true
                anchors.right: true
                anchors.bottom: true

                margins.left: 0
                margins.top: 0

                function s(val) { return Scaler.s(val); }

                function sendIpc(funcName, args) {
                    let cmd = ["quickshell", "-p", Caching.mainQml, "ipc", "call", "widgets-" + redactorWindow.safeMonitorName, funcName];
                    if (args && args.length > 0) {
                        cmd = cmd.concat(args);
                    }
                    Quickshell.execDetached(cmd);
                }

                function sendBarIpc(funcName, args) {
                    let cmd = ["quickshell", "-p", Caching.mainQml, "ipc", "call", "topbar", funcName];
                    if (args && args.length > 0) {
                        cmd = cmd.concat(args);
                    }
                    Quickshell.execDetached(cmd);
                }

                Timer {
                    id: exitTimer
                    interval: 100
                    repeat: false
                    onTriggered: root.close()
                }

                function exitRedactor() {
                    if (redactorMode.closing) return;
                    redactorMode.closing = true;
                    redactorMode.selectedId = "";
                    root.targetSelectedWidgetId = "";
                    openAnim.stop();
                    closeAnim.start();
                }

                // after the closing animation: the desktop is full size again, so the real widgets take over
                function finishExit() {
                    WidgetSync.setRedactMode(redactorWindow.safeMonitorName, false);
                    sendIpc("setRedactMode", ["false"]);
                    sendBarIpc("setRedactMode", ["false"]);
                    Wallpaper.playbackChanged("all", "play");
                    exitTimer.start();
                }

                Component.onCompleted: {
                    Wallpaper.playbackChanged("all", "pause");
                }

                Component.onDestruction: {
                    redactorMode.selectedId = "";
                    root.targetSelectedWidgetId = "";
                    WidgetSync.setRedactMode(redactorWindow.safeMonitorName, false);
                    sendIpc("setRedactMode", ["false"]);
                    sendBarIpc("setRedactMode", ["false"]);
                    Wallpaper.playbackChanged("all", "play");
                }

                Shortcut {
                    sequence: "Escape"
                    onActivated: {
                        if (redactorMode.closing) return;
                        if (categoryBar.typeId !== "") { categoryBar.typeId = ""; return; }
                        if (categoryBar.back()) return;
                        redactorMode.selectedId = "";
                        redactorWindow.exitRedactor();
                    }
                }

                Shortcut {
                    sequence: "Ctrl+Z"
                    onActivated: redactorMode.undo()
                }

                Shortcut {
                    sequences: ["Ctrl+Shift+Z", "Ctrl+Y"]
                    onActivated: redactorMode.redo()
                }

                Shortcut {
                    sequence: "Left"
                    enabled: redactorMode.canNudge
                    onActivated: redactorMode.nudgeSelected(-1, 0, false)
                }

                Shortcut {
                    sequence: "Right"
                    enabled: redactorMode.canNudge
                    onActivated: redactorMode.nudgeSelected(1, 0, false)
                }

                Shortcut {
                    sequence: "Up"
                    enabled: redactorMode.canNudge
                    onActivated: redactorMode.nudgeSelected(0, -1, false)
                }

                Shortcut {
                    sequence: "Down"
                    enabled: redactorMode.canNudge
                    onActivated: redactorMode.nudgeSelected(0, 1, false)
                }

                Shortcut {
                    sequence: "Shift+Left"
                    enabled: redactorMode.canNudge
                    onActivated: redactorMode.nudgeSelected(-1, 0, true)
                }

                Shortcut {
                    sequence: "Shift+Right"
                    enabled: redactorMode.canNudge
                    onActivated: redactorMode.nudgeSelected(1, 0, true)
                }

                Shortcut {
                    sequence: "Shift+Up"
                    enabled: redactorMode.canNudge
                    onActivated: redactorMode.nudgeSelected(0, -1, true)
                }

                Shortcut {
                    sequence: "Shift+Down"
                    enabled: redactorMode.canNudge
                    onActivated: redactorMode.nudgeSelected(0, 1, true)
                }

                Item {
                    id: redactorMode
                    anchors.fill: parent

                    ListModel {
                        id: activeWidgetsModel
                        dynamicRoles: true
                    }

                    property alias activeWidgetsModel: activeWidgetsModel

                    property string selectedId: root.targetSelectedWidgetId
                    property bool gridEnabled: false
                    property var guideLines: []
                    property var measureLines: []
                    readonly property real snapThreshold: s(12)
                    readonly property bool showDistances: !(typeof Config !== "undefined" && Config.rawSettings && Config.rawSettings.widgets && Config.rawSettings.widgets.showDistances === false)
                    property string nudgeTargetId: ""
                    readonly property bool canNudge: selectedId !== "" && !(imagePickerLoader.item && imagePickerLoader.item.visible)
                    property bool isReady: false
                    property bool isInitializing: true
                    property int topZ: 1

                    // Bouncy Open Redactor layout: left preview panel stays hidden until a widget is clicked
                    // (from the bottom bar or on the desktop), then springs in smoothly while the desktop & bars glide right.
                    property real openProgress: 0
                    readonly property real layoutP: Math.max(0, Math.min(1, openProgress))
                    readonly property bool previewOpen: !closing && categoryBar.typeId !== ""
                    property real previewP: previewOpen ? 1.0 : 0.0
                    Behavior on previewP {
                        SpringAnimation {
                            spring: 4.0
                            damping: 0.34
                            epsilon: 0.0005
                        }
                    }
                    // Keeps the preview faces alive during the bouncy slide-out, then unloads them once fully hidden.
                    property string shownPreviewType: ""
                    onPreviewPChanged: if (previewP <= 0.008 && !previewOpen) shownPreviewType = ""

                    // the Modern frame is the screen's edge: it stays drawn on top and everything sits inside it
                    readonly property real frameInset: ScreenEdges.inset(redactorWindow.screen)
                    readonly property real edgeGap: s(14)
                    readonly property real innerMargin: frameInset + s(12)
                    readonly property real leftPanelWidth: Math.round(Math.max(s(280), Math.min(s(390), width * 0.28)))
                    readonly property real bottomBarHeight: Math.round(Math.max(s(92), Math.min(s(118), height * 0.145)))
                    readonly property real topStripHeight: s(78)
                    readonly property real previewSpan: Math.max(0, previewP) * (leftPanelWidth + edgeGap)
                    readonly property real deskAreaX: innerMargin + previewSpan
                    readonly property real deskAreaWidth: Math.max(200, width - deskAreaX - innerMargin)
                    readonly property real deskAreaY: innerMargin + topStripHeight + edgeGap
                    readonly property real deskAreaHeight: Math.max(160, height - deskAreaY - bottomBarHeight - edgeGap - innerMargin)
                    readonly property real deskScaleTarget: Math.min(deskAreaWidth / Math.max(1, width), deskAreaHeight / Math.max(1, height))
                    readonly property real deskTargetW: width * deskScaleTarget
                    readonly property real deskTargetH: height * deskScaleTarget
                    readonly property real deskXTarget: deskAreaX + (deskAreaWidth - deskTargetW) / 2
                    readonly property real deskYTarget: deskAreaY + (deskAreaHeight - deskTargetH) / 2
                    readonly property real deskScale: 1 + (deskScaleTarget - 1) * openProgress
                    // multiply sizes inside the shrunk desktop by this to keep them their on-screen size
                    readonly property real unshrink: 1 / Math.max(0.05, deskScale)
                    property alias topToolsHost: topToolsHost
                    property bool closing: false
                    readonly property bool canUndo: historyIndex > 0
                    readonly property bool canRedo: historyIndex >= 0 && historyIndex < historyStack.length - 1

                    // Opens once the layout is in, so the shrinking desktop already shows the widgets.
                    onIsReadyChanged: {
                        if (isReady && !closing) openAnim.start();
                    }

                    NumberAnimation {
                        id: openAnim
                        target: redactorMode
                        property: "openProgress"
                        to: 1
                        duration: 580
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.3
                    }

                    SequentialAnimation {
                        id: closeAnim
                        NumberAnimation {
                            target: redactorMode
                            property: "openProgress"
                            to: 0
                            duration: 420
                            easing.type: Easing.InOutBack
                            easing.overshoot: 0.75
                        }
                        ScriptAction { script: redactorWindow.finishExit() }
                    }

                    readonly property var selectedWidget: {
                        if (!selectedId) return null;
                        for (let i = 0; i < widgetRepeater.count; i++) {
                            let p = widgetRepeater.itemAt(i);
                            if (p && String(p.wId) === String(selectedId)) {
                                return (p.preview && p.preview.item) ? p.preview.item : p;
                            }
                        }
                        return null;
                    }

                    readonly property var currentWidget: selectedWidget
                    readonly property var activeWidget: selectedWidget


                    Connections {
                        target: root
                        function onTargetSelectedWidgetIdChanged() {
                            redactorMode.selectedId = root.targetSelectedWidgetId;
                        }
                    }

                    property real safeMinX: 0
                    property real safeMinY: 0
                    property real safeWidth: redactorMode.width
                    property real safeHeight: redactorMode.height
                    // The Modern frame is the screen's edge: widgets stop at it, and edge guides and distances use it.
                    readonly property real edgeInset: ScreenEdges.modern ? ScreenEdges.thickness : 0
                    function fitX(x, w) { return Math.max(edgeInset, Math.min(Math.max(edgeInset, safeWidth - edgeInset - w), x)); }
                    function fitY(y, h) { return Math.max(edgeInset, Math.min(Math.max(edgeInset, safeHeight - edgeInset - h), y)); }

                    Connections {
                        target: WidgetSync
                        ignoreUnknownSignals: true

                        function onPresetApplied(monitor, widgetsList) {
                            if (String(monitor).replace(/[^a-zA-Z0-9_-]/g, "_") !== redactorWindow.safeMonitorName) return;
                            redactorMode.loadLayoutFromText(JSON.stringify(widgetsList));
                        }

                        function onPositionChanged(monitor, widgetId, x, y) {
                            if (monitor !== redactorWindow.safeMonitorName) return;
                            let target = String(widgetId).trim();
                            for (let i = 0; i < activeWidgetsModel.count; i++) {
                                let item = activeWidgetsModel.get(i);
                                if (String(item.wId).trim() === target) {
                                    activeWidgetsModel.setProperty(i, "wX", x);
                                    activeWidgetsModel.setProperty(i, "wY", y);
                                    break;
                                }
                            }
                        }

                        function onPropertyChanged(monitor, widgetId, propName, val) {
                            if (monitor && monitor !== redactorWindow.safeMonitorName) return;
                            let target = String(widgetId).trim();
                            for (let i = 0; i < activeWidgetsModel.count; i++) {
                                let item = activeWidgetsModel.get(i);
                                if (String(item.wId).trim() === target) {
                                    activeWidgetsModel.setProperty(i, propName, val);
                                    let proxy = widgetRepeater.itemAt(i);
                                    if (proxy && proxy.preview && proxy.preview.item) {
                                        try {
                                            if (proxy.preview.item[propName] !== undefined) {
                                                proxy.preview.item[propName] = val;
                                            }
                                        } catch (e) {}
                                    }
                                    break;
                                }
                            }
                        }
                    }

                    function removeWidget(widgetId) {
                        let rmId = String(widgetId);
                        if (!rmId) return;
                        if (redactorMode.selectedId === rmId) {
                            redactorMode.selectedId = "";
                            root.targetSelectedWidgetId = "";
                        }
                        WidgetSync.removeWidget(redactorWindow.safeMonitorName, rmId);
                        if (activeWidgetsModel) {
                            for (let i = activeWidgetsModel.count - 1; i >= 0; i--) {
                                if (String(activeWidgetsModel.get(i).wId) === rmId) {
                                    activeWidgetsModel.remove(i, 1);
                                }
                            }
                            if (activeWidgetsModel.count === 0) {
                                redactorMode.selectedId = "";
                                root.targetSelectedWidgetId = "";
                            }
                        }
                    }

                    function removeAllWidgets() {
                        redactorMode.selectedId = "";
                        root.targetSelectedWidgetId = "";
                        activeWidgetsModel.clear();
                        WidgetSync.clearWidgets(redactorWindow.safeMonitorName);
                    }

                    function snapCfg() {
                        return {
                            gridEnabled: gridEnabled,
                            gridStep: s(20),
                            edgeInset: edgeInset,
                            safeWidth: safeWidth,
                            safeHeight: safeHeight,
                            snapThreshold: snapThreshold,
                            lineThickness: s(1)
                        };
                    }

                    function getConstraints(loaderItem) {
                        return SnapMath.getConstraints(loaderItem);
                    }

                    function clampResize(loaderItem, rawW, rawH, dx, dy, isCorner) {
                        return SnapMath.clampResize(loaderItem, rawW, rawH, dx, dy, isCorner);
                    }

                    function otherBoxes(excluded) {
                        let out = [];
                        for (let i = 0; i < widgetRepeater.count; i++) {
                            let p = widgetRepeater.itemAt(i);
                            if (p && p !== excluded) out.push(SnapMath.boxOf(p));
                        }
                        return out;
                    }

                    function calculateSnap(draggedItem, rawX, rawY, bypass) {
                        return SnapMath.calculateSnap(draggedItem.width, draggedItem.height, rawX, rawY, bypass, otherBoxes(draggedItem), snapCfg());
                    }

                    function snapEdges(item, box, sides) {
                        return SnapMath.snapEdges(box, sides, otherBoxes(item), snapCfg());
                    }

                    function presentOverlay(item, box, snap) {
                        let ov = SnapMath.computeOverlay(box, snap, otherBoxes(item), snapCfg());
                        guideLines = ov.guides;
                        measureLines = showDistances ? ov.measures : [];
                    }

                    function clearOverlay() {
                        if (guideLines.length > 0) guideLines = [];
                        if (measureLines.length > 0) measureLines = [];
                    }

                    function proxyFor(widgetId) {
                        for (let i = 0; i < widgetRepeater.count; i++) {
                            let p = widgetRepeater.itemAt(i);
                            if (p && String(p.wId) === String(widgetId)) return p;
                        }
                        return null;
                    }

                    function moveSelectedLayer(dir) {
                        if (!selectedId || !activeWidgetsModel || activeWidgetsModel.count < 2) return;
                        let target = String(selectedId);
                        let idx = -1;
                        for (let i = 0; i < activeWidgetsModel.count; i++) {
                            if (String(activeWidgetsModel.get(i).wId) === target) { idx = i; break; }
                        }
                        if (idx < 0) return;
                        let dst = idx;
                        if (dir === "up") dst = Math.min(activeWidgetsModel.count - 1, idx + 1);
                        else if (dir === "down") dst = Math.max(0, idx - 1);
                        else if (dir === "front") dst = activeWidgetsModel.count - 1;
                        else if (dir === "back") dst = 0;
                        if (dst === idx) return;
                        activeWidgetsModel.move(idx, dst, 1);
                        for (let j = 0; j < widgetRepeater.count; j++) {
                            let p = widgetRepeater.itemAt(j);
                            if (p) p.z = j + 1;
                        }
                        redactorMode.topZ = activeWidgetsModel.count + 10;
                        saveConfig();
                        recordHistory();
                    }

                    function alignSelected(dir) {
                        let proxy = proxyFor(selectedId);
                        if (!proxy) return;
                        let bw = proxy.width;
                        let bh = proxy.height;
                        let margin = edgeInset + s(20);
                        let nx = proxy.x;
                        let ny = proxy.y;
                        if (dir === "left") nx = margin;
                        else if (dir === "hcenter") nx = Math.round((safeWidth - bw) / 2);
                        else if (dir === "right") nx = Math.max(edgeInset, safeWidth - margin - bw);
                        else if (dir === "top") ny = margin;
                        else if (dir === "vcenter") ny = Math.round((safeHeight - bh) / 2);
                        else if (dir === "bottom") ny = Math.max(edgeInset, safeHeight - margin - bh);
                        else if (dir === "center") {
                            nx = Math.round((safeWidth - bw) / 2);
                            ny = Math.round((safeHeight - bh) / 2);
                        }
                        nx = fitX(nx, bw);
                        ny = fitY(ny, bh);
                        activeWidgetsModel.setProperty(proxy.wIndex, "wX", nx);
                        activeWidgetsModel.setProperty(proxy.wIndex, "wY", ny);
                        proxy.finalizeSync();
                    }

                    function applyVariantToSelected(variantId) {
                        let proxy = proxyFor(selectedId);
                        if (proxy && typeof proxy.applyVariant === "function") {
                            proxy.applyVariant(variantId);
                        }
                    }

                    Timer {
                        id: nudgeTimer
                        interval: 600
                        repeat: false
                        onTriggered: redactorMode.finishNudge()
                    }

                    function finishNudge() {
                        nudgeTimer.stop();
                        let proxy = proxyFor(nudgeTargetId);
                        nudgeTargetId = "";
                        if (proxy) proxy.finalizeSync();
                        else clearOverlay();
                    }

                    function nudgeSelected(dx, dy, large) {
                        let proxy = proxyFor(selectedId);
                        if (!proxy) return;
                        if (nudgeTargetId !== "" && nudgeTargetId !== String(proxy.wId)) finishNudge();

                        let x = proxy.x;
                        let y = proxy.y;
                        let step = large ? 10 : 1;
                        if (gridEnabled) {
                            let gridStep = s(20);
                            step = gridStep * (large ? 5 : 1);
                            x = Math.round(x / gridStep) * gridStep;
                            y = Math.round(y / gridStep) * gridStep;
                        }
                        x = fitX(x + dx * step, proxy.width);
                        y = fitY(y + dy * step, proxy.height);

                        activeWidgetsModel.setProperty(proxy.wIndex, "wX", x);
                        activeWidgetsModel.setProperty(proxy.wIndex, "wY", y);
                        proxy.triggerSync();
                        presentOverlay(proxy, { l: x, t: y, r: x + proxy.width, b: y + proxy.height }, null);
                        nudgeTargetId = String(proxy.wId);
                        nudgeTimer.restart();
                    }

                    function snapBoxToGrid(loaderItem, x, y, w, h) {
                        return SnapMath.snapBoxToGrid(loaderItem, x, y, w, h, snapCfg());
                    }

                    function calculateResize(loaderItem, startX, startY, startW, startH, dx, dy, edges, isCorner, rot) {
                        return SnapMath.calculateResize(loaderItem, startX, startY, startW, startH, dx, dy, edges, isCorner, rot, snapCfg());
                    }

                    function snapAllWidgetsToGrid() {
                        for (let i = 0; i < widgetRepeater.count; i++) {
                            let proxy = widgetRepeater.itemAt(i);
                            if (!proxy || !proxy.preview || proxy.preview.status !== Loader.Ready) continue;

                            let row = activeWidgetsModel.get(i);
                            if (!row) continue;
                            let res = snapBoxToGrid(proxy.preview.item, row.wX, row.wY, row.wWidth, row.wHeight);

                            if (res.x !== row.wX || res.y !== row.wY || res.w !== row.wWidth || res.h !== row.wHeight) {
                                activeWidgetsModel.setProperty(i, "wX", res.x);
                                activeWidgetsModel.setProperty(i, "wY", res.y);
                                activeWidgetsModel.setProperty(i, "wWidth", res.w);
                                activeWidgetsModel.setProperty(i, "wHeight", res.h);
                                proxy.finalizeSync();
                            }
                        }
                    }

                    function openImagePicker(targetIdx, targetId, curImg, isRound) {
                        imagePickerLoader.active = true;
                        let trigger = () => {
                            if (imagePickerLoader.item) {
                                imagePickerLoader.item.targetWidgetIndex = targetIdx;
                                imagePickerLoader.item.targetWidgetId = String(targetId);
                                imagePickerLoader.item.openPicker(curImg, isRound);
                            }
                        };
                        if (imagePickerLoader.status === Loader.Ready) {
                            trigger();
                        } else {
                            let conn = function() {
                                if (imagePickerLoader.status === Loader.Ready) {
                                    imagePickerLoader.statusChanged.disconnect(conn);
                                    trigger();
                                }
                            };
                            imagePickerLoader.statusChanged.connect(conn);
                        }
                    }

                    // the style picked in the preview panel for an Image widget, used once its file is chosen
                    property string pendingImageVariant: ""

                    function addWidget(typeKey, variant) {
                        let t = WidgetRegistry.types[typeKey];
                        if (!t) return;
                        let pickedVariant = (variant && t.variants && t.variants[variant]) ? variant : WidgetRegistry.defaultVariant(typeKey);
                        if (t.requiresFilePicker) {
                            redactorMode.pendingImageVariant = pickedVariant;
                            openImagePicker(-1, "", "", pickedVariant === "round");
                            return;
                        }
                        let def = WidgetRegistry.defaultSize(typeKey);
                        let defW = def.w;
                        let defH = def.h;
                        let spawnX = Math.max(edgeInset, (redactorMode.safeWidth - s(defW)) / 2);
                        let spawnY = Math.max(edgeInset, (redactorMode.safeHeight - s(defH)) / 2);
                        // Offset repeated spawns slightly so duplicate widgets don't hide directly underneath each other
                        let step = s(28);
                        for (let tries = 0; tries < 12; tries++) {
                            let clash = false;
                            for (let i = 0; i < activeWidgetsModel.count; i++) {
                                let row = activeWidgetsModel.get(i);
                                if (Math.abs(row.wX - spawnX) < s(20) && Math.abs(row.wY - spawnY) < s(20)) {
                                    clash = true;
                                    break;
                                }
                            }
                            if (!clash) break;
                            spawnX += step;
                            spawnY += step;
                            if (spawnX + s(defW) > redactorMode.safeWidth - edgeInset) spawnX = edgeInset + s(24);
                            if (spawnY + s(defH) > redactorMode.safeHeight - edgeInset) spawnY = edgeInset + s(24);
                        }
                        let newId = "w_" + Date.now() + "_" + Math.floor(Math.random() * 1000);

                        if (redactorMode.gridEnabled) {
                            let snapped = redactorMode.snapBoxToGrid(null, spawnX, spawnY, defW, defH);
                            spawnX = snapped.x;
                            spawnY = snapped.y;
                            defW = snapped.w;
                            defH = snapped.h;
                        }

                        let defVariant = pickedVariant;

                        activeWidgetsModel.append({
                            "wType": typeKey,
                            "wVariant": defVariant,
                            "wX": spawnX,
                            "wY": spawnY,
                            "wWidth": defW,
                            "wHeight": defH,
                            "wOpacity": 1.0,
                            "wRotation": 0,
                            "wImagePath": "",
                            "wId": newId
                        });

                        redactorMode.topZ += 1;
                        redactorMode.selectedId = newId;
                        root.targetSelectedWidgetId = newId;
                        WidgetSync.addWidget(redactorWindow.safeMonitorName, newId, typeKey, spawnX, spawnY, defW, defH, 1.0, "", 0, defVariant);
                        WidgetSync.bringToFront(redactorWindow.safeMonitorName, newId);
                    }

                    function setWidgetProperty(propName, val, targetId) {
                        let tid = targetId || redactorMode.selectedId;
                        if (!tid) return;
                        for (let i = 0; i < activeWidgetsModel.count; i++) {
                            let row = activeWidgetsModel.get(i);
                            if (String(row.wId) === String(tid)) {
                                activeWidgetsModel.setProperty(i, propName, val);
                                let proxy = widgetRepeater.itemAt(i);
                                if (proxy) {
                                    if (proxy.preview && proxy.preview.item) {
                                        try {
                                            if (proxy.preview.item[propName] !== undefined) {
                                                proxy.preview.item[propName] = val;
                                            }
                                        } catch (e) {}
                                    }
                                    if (typeof WidgetSync !== "undefined") {
                                        if (typeof WidgetSync.setProperty === "function") {
                                            WidgetSync.setProperty(redactorWindow.safeMonitorName, String(tid), propName, val);
                                        } else if (typeof WidgetSync.setWidgetProperty === "function") {
                                            WidgetSync.setWidgetProperty(redactorWindow.safeMonitorName, String(tid), propName, val);
                                        } else if (typeof WidgetSync.setCustomProperty === "function") {
                                            WidgetSync.setCustomProperty(redactorWindow.safeMonitorName, String(tid), propName, val);
                                        }
                                    }
                                    proxy.finalizeSync();
                                }
                                break;
                            }
                        }
                    }

                    function updateWidgetProperty(target, propName, val) {
                        let tid = (target && (target.wId || target.id)) ? (target.wId || target.id) : redactorMode.selectedId;
                        setWidgetProperty(propName, val, tid);
                    }

                    property var historyStack: []
                    property int historyIndex: -1

                    function snapshotModel() {
                        let out = [];
                        for (let i = 0; i < activeWidgetsModel.count; i++) {
                            let row = activeWidgetsModel.get(i);
                            let o = {};
                            for (let k in row) {
                                if (!k || typeof k !== "string" || k === "objectName" || k.endsWith("Changed") || k.startsWith("on") || typeof row[k] === "function" || row[k] === undefined) continue;
                                o[k] = row[k];
                            }
                            out.push(o);
                        }
                        return JSON.stringify(out);
                    }

                    function resetHistory() {
                        redactorMode.historyStack = [redactorMode.snapshotModel()];
                        redactorMode.historyIndex = 0;
                    }

                    function commitHistory() {
                        if (redactorMode.isInitializing || !redactorMode.isReady || redactorMode.historyIndex < 0) return;
                        let snap = redactorMode.snapshotModel();
                        if (redactorMode.historyStack[redactorMode.historyIndex] === snap) return;
                        let stack = redactorMode.historyStack.slice(0, redactorMode.historyIndex + 1);
                        stack.push(snap);
                        if (stack.length > 100) stack.shift();
                        redactorMode.historyStack = stack;
                        redactorMode.historyIndex = stack.length - 1;
                    }

                    function stepHistory(delta) {
                        if (redactorMode.isInitializing || redactorMode.historyIndex < 0) return;
                        redactorMode.saveConfig();
                        redactorMode.commitHistory();
                        let target = redactorMode.historyIndex + delta;
                        if (target < 0 || target >= redactorMode.historyStack.length) return;
                        redactorMode.historyIndex = target;
                        redactorMode.restoreSnapshot(redactorMode.historyStack[target]);
                    }

                    function undo() {
                        redactorMode.stepHistory(-1);
                    }

                    function redo() {
                        redactorMode.stepHistory(1);
                    }

                    function customKeys(entry) {
                        return Object.keys(entry).filter(k => !WidgetRegistry.standardKeys.includes(k));
                    }

                    function restoreSnapshot(text) {
                        let target = JSON.parse(text);
                        let current = JSON.parse(redactorMode.snapshotModel());
                        let mon = redactorWindow.safeMonitorName;
                        let currentById = {};
                        let targetById = {};
                        for (let i = 0; i < current.length; i++) currentById[String(current[i].wId)] = current[i];
                        for (let i = 0; i < target.length; i++) targetById[String(target[i].wId)] = target[i];

                        redactorMode.isInitializing = true;

                        for (let id in currentById) {
                            if (!targetById[id]) WidgetSync.removeWidget(mon, id);
                        }

                        for (let i = 0; i < target.length; i++) {
                            let e = target[i];
                            let id = String(e.wId);
                            let old = currentById[id];
                            if (!old) {
                                WidgetSync.addWidget(mon, id, e.wType, e.wX, e.wY, e.wWidth, e.wHeight, e.wOpacity, e.wImagePath || "", e.wRotation, e.wVariant);
                                let keys = redactorMode.customKeys(e);
                                for (let j = 0; j < keys.length; j++) WidgetSync.setProperty(mon, id, keys[j], e[keys[j]]);
                                continue;
                            }
                            if (old.wX !== e.wX || old.wY !== e.wY || old.wWidth !== e.wWidth || old.wHeight !== e.wHeight || old.wOpacity !== e.wOpacity || old.wRotation !== e.wRotation) {
                                WidgetSync.setGeometry(mon, id, e.wX, e.wY, e.wWidth, e.wHeight, e.wOpacity, e.wRotation);
                            }
                            if (old.wVariant !== e.wVariant) WidgetSync.setVariant(mon, id, e.wVariant);
                            if ((old.wImagePath || "") !== (e.wImagePath || "")) WidgetSync.setImagePath(mon, id, e.wImagePath || "");
                            let keys = redactorMode.customKeys(e);
                            for (let j = 0; j < keys.length; j++) {
                                if (JSON.stringify(old[keys[j]]) !== JSON.stringify(e[keys[j]])) WidgetSync.setProperty(mon, id, keys[j], e[keys[j]]);
                            }
                        }

                        if (redactorMode.selectedId !== "" && !targetById[redactorMode.selectedId]) {
                            redactorMode.selectedId = "";
                            root.targetSelectedWidgetId = "";
                        }

                        activeWidgetsModel.clear();
                        for (let i = 0; i < target.length; i++) activeWidgetsModel.append(target[i]);
                        initTimer.restart();
                    }

                    Timer {
                        id: historyTimer
                        interval: 400
                        repeat: false
                        onTriggered: redactorMode.commitHistory()
                    }

                    Connections {
                        target: activeWidgetsModel
                        function onCountChanged() { historyTimer.restart(); }
                    }

                    function saveConfig() {
                        for (let i = 0; i < widgetRepeater.count; i++) {
                            let proxy = widgetRepeater.itemAt(i);
                            if (proxy) proxy.finalizeSync();
                        }
                    }

                    function save() {
                        saveConfig();
                    }

                    function handleAdditionalAction(action, itemIndex, itemId, proxy, extraArg) {
                        if (action === "pickImage") {
                            let row = (itemIndex >= 0 && itemIndex < activeWidgetsModel.count) ? activeWidgetsModel.get(itemIndex) : null;
                            let curImg = row ? (row.wImagePath || "") : "";
                            openImagePicker(itemIndex, itemId, curImg, proxy.wVariant === "round");
                        } else if (action === "stretchWidth") {
                            let item = (itemIndex >= 0 && itemIndex < activeWidgetsModel.count) ? activeWidgetsModel.get(itemIndex) : null;
                            if (!item) return;

                            let rot = Math.abs(Math.round(proxy.wRotation || 0)) % 360;
                            if (rot % 180 === 0) {
                                activeWidgetsModel.setProperty(itemIndex, "wX", redactorMode.edgeInset);
                                activeWidgetsModel.setProperty(itemIndex, "wWidth", redactorMode.safeWidth - redactorMode.edgeInset * 2);
                            } else {
                                activeWidgetsModel.setProperty(itemIndex, "wY", redactorMode.edgeInset);
                                activeWidgetsModel.setProperty(itemIndex, "wWidth", redactorMode.safeHeight - redactorMode.edgeInset * 2);
                            }
                            proxy.finalizeSync();
                        } else if (extraArg !== undefined) {
                            setWidgetProperty(action, extraArg, itemId);
                        }
                    }

                    function resolveThemeColor(colorName) {
                        if (colorName === "mauve") return ThemeBackend.mauve;
                        if (colorName === "surface0") return ThemeBackend.surface0;
                        if (colorName === "surface1") return ThemeBackend.surface1;
                        if (colorName === "crust") return ThemeBackend.crust;
                        if (colorName === "base") return ThemeBackend.base;
                        if (colorName === "red") return ThemeBackend.red;
                        return ThemeBackend.text;
                    }

                    // Studio Backdrop: frosted dark scrim + ambient radial aurora + precision dot-matrix grid
                    Rectangle {
                        anchors.fill: parent
                        color: Qt.rgba(ThemeBackend.scrimColor.r, ThemeBackend.scrimColor.g, ThemeBackend.scrimColor.b, redactorMode.layoutP * (ThemeBackend.isLightTheme ? 0.56 : 0.86))

                        Canvas {
                            id: studioBackdropCvs
                            anchors.fill: parent
                            opacity: redactorMode.layoutP
                            readonly property var _k: [ThemeBackend.mauve.toString(), ThemeBackend.sapphire.toString(), ThemeBackend.isLightTheme, width, height]
                            on_KChanged: requestPaint()
                            onPaint: {
                                const ctx = getContext("2d");
                                ctx.clearRect(0, 0, width, height);
                                const orb = (cx, cy, r, col, a) => {
                                    const g = ctx.createRadialGradient(cx, cy, 0, cx, cy, r);
                                    g.addColorStop(0.0, Qt.rgba(col.r, col.g, col.b, a));
                                    g.addColorStop(0.5, Qt.rgba(col.r, col.g, col.b, a * 0.28));
                                    g.addColorStop(1.0, "transparent");
                                    ctx.fillStyle = g;
                                    ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2); ctx.fill();
                                };
                                orb(width * 0.20, height * 0.24, Math.min(width, height) * 0.48, ThemeBackend.mauve, 0.20);
                                orb(width * 0.80, height * 0.76, Math.min(width, height) * 0.44, ThemeBackend.sapphire, 0.16);

                                // Subtle ws5 dot-matrix grid across studio surround
                                ctx.fillStyle = Qt.rgba(ThemeBackend.mauve.r, ThemeBackend.mauve.g, ThemeBackend.mauve.b, ThemeBackend.isLightTheme ? 0.26 : 0.22);
                                const step = Math.max(24, Math.round(s(32)));
                                for (let gx = 16; gx < width; gx += step) {
                                    for (let gy = 16; gy < height; gy += step) {
                                        const major = ((gx - 16) % (step * 4) === 0 && (gy - 16) % (step * 4) === 0);
                                        const sz = major ? 2.4 : 1.2;
                                        ctx.fillRect(gx, gy, sz, sz);
                                    }
                                }
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            redactorMode.selectedId = "";
                            root.targetSelectedWidgetId = "";
                        }
                    }

                    // The desktop at its real size, shrunk on screen by deskScale. Widget positions, snapping and
                    // saving keep working in screen pixels because everything maps to workspaceArea inside it.
                    Item {
                        id: deskCanvas
                        width: redactorMode.width
                        height: redactorMode.height
                        transformOrigin: Item.TopLeft
                        scale: redactorMode.deskScale
                        x: redactorMode.deskXTarget * redactorMode.openProgress
                        y: redactorMode.deskYTarget * redactorMode.openProgress

                        // the wallpaper, so the shrunk desktop still looks like the desktop
                        ClippingRectangle {
                            id: deskWallpaper
                            anchors.fill: parent
                            color: "transparent"
                            radius: ThemeBackend.borderRadius * redactorMode.layoutP / Math.max(0.05, redactorMode.deskScale)

                            property string path: ""
                            function refresh() {
                                const name = redactorWindow.monitorName;
                                const p = Wallpaper.getWallpaperPath(name);
                                // a video wallpaper shows its saved still frame
                                path = /\.(jpe?g|png|webp|bmp)$/i.test(p) ? "file://" + p
                                    : "file://" + Caching.cacheDir + "/wallpaper/current_wallpaper_" + name + ".png";
                            }
                            Component.onCompleted: refresh()
                            Connections { target: Wallpaper; function onWallpaperChanged() { deskWallpaper.refresh(); } }

                            Image {
                                anchors.fill: parent
                                source: deskWallpaper.path
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: false
                                sourceSize.width: 1600
                                visible: status === Image.Ready
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            z: -1
                            onClicked: {
                                redactorMode.selectedId = "";
                                root.targetSelectedWidgetId = "";
                            }
                        }

                        RedactorSnapOverlay {
                            id: snapOverlay
                            anchors.fill: parent
                            z: 100000
                            guideLines: redactorMode.guideLines
                            measureLines: redactorMode.measureLines
                            unshrink: redactorMode.unshrink
                        }

                        Item {
                            id: workspaceArea
                            anchors.fill: parent

                            Loader {
                                anchors.fill: parent
                                active: redactorMode.gridEnabled
                                sourceComponent: ShaderEffect {
                                    id: gridShader
                                    anchors.fill: parent
                                    property vector2d itemSize: Qt.vector2d(width, height)
                                    property real stepSize: s(20)
                                    property real lineWidth: 1.0
                                    property color lineColor: Qt.rgba(ThemeBackend.text.r, ThemeBackend.text.g, ThemeBackend.text.b, 0.1)

                                    fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/ui/grid_pattern.frag.qsb"
                                }
                            }

                            Repeater {
                                id: widgetRepeater
                                model: redactorMode.activeWidgetsModel
                                delegate: RedactorWidgetItem {
                                    hostRoot: root
                                    hostWin: redactorWindow
                                    mode: redactorMode
                                    workspace: workspaceArea
                                    itemModel: model
                                    itemIndex: index
                                }
                            }
                        }

                        Item {
                            anchors.centerIn: workspaceArea
                            visible: redactorMode.isReady && (redactorMode.activeWidgetsModel ? redactorMode.activeWidgetsModel.count === 0 : true)
                            scale: redactorMode.unshrink
                            width: s(400)
                            height: s(100)

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: s(8)

                                Text {
                                    text: I18n.t("widgets.redactor.no_widgets_active")
                                    font.family: ThemeBackend.fontFamily
                                    font.pixelSize: s(20)
                                    font.bold: true
                                    color: ThemeBackend.text
                                    Layout.alignment: Qt.AlignHCenter
                                }
                                Text {
                                    text: I18n.t("widgets.redactor.pick_style_to_add", "Pick a group below, then a widget to browse its styles")
                                    font.family: ThemeBackend.fontFamily
                                    font.pixelSize: s(14)
                                    color: ThemeBackend.subtext0
                                    Layout.alignment: Qt.AlignHCenter
                                }
                            }
                        }
                    }

                    // Sleek ws5 frosted accent frame around the shrunk desktop canvas
                    Rectangle {
                        x: deskCanvas.x
                        y: deskCanvas.y
                        width: deskCanvas.width * redactorMode.deskScale
                        height: deskCanvas.height * redactorMode.deskScale
                        color: "transparent"
                        radius: ThemeBackend.borderRadius * redactorMode.layoutP
                        border.width: 1.5
                        border.color: Qt.rgba(ThemeBackend.mauve.r, ThemeBackend.mauve.g, ThemeBackend.mauve.b, 0.52 * redactorMode.layoutP)
                        visible: redactorMode.layoutP > 0.01
                    }

                    // Top studio strip above the shrunk desktop:
                    // Shows sleek ws5 "Widget Redactor" header pill when nothing is selected, or selected widget's tools when selected.
                    Item {
                        id: topToolsHost
                        x: redactorMode.deskXTarget
                        width: redactorMode.deskTargetW
                        y: redactorMode.innerMargin - (1 - redactorMode.layoutP) * s(30)
                        height: redactorMode.topStripHeight
                        opacity: redactorMode.layoutP
                        z: 150000

                        Rectangle {
                            anchors.centerIn: parent
                            height: s(46); width: redHeadRow.implicitWidth + s(26); radius: height / 2
                            color: Qt.rgba(ThemeBackend.base.r, ThemeBackend.base.g, ThemeBackend.base.b, 0.95)
                            border.width: 1.2; border.color: Qt.rgba(ThemeBackend.mauve.r, ThemeBackend.mauve.g, ThemeBackend.mauve.b, 0.52)
                            opacity: redactorMode.selectedId === "" ? 1.0 : 0.0
                            scale: redactorMode.selectedId === "" ? 1.0 : 0.92
                            visible: opacity > 0.02
                            Behavior on opacity { NumberAnimation { duration: 150 } }
                            Behavior on scale { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }

                            Row {
                                id: redHeadRow; anchors.centerIn: parent; spacing: s(10)
                                Rectangle {
                                    width: s(28); height: s(28); radius: width / 2
                                    color: Qt.rgba(ThemeBackend.mauve.r, ThemeBackend.mauve.g, ThemeBackend.mauve.b, 0.20)
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text { anchors.centerIn: parent; text: "󰕮"; font.family: ThemeBackend.iconFont; font.pixelSize: Math.round(s(14)); color: ThemeBackend.mauve }
                                }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 0
                                    Text { text: "Widget Redactor"; font.family: ThemeBackend.fontFamily; font.pixelSize: Math.round(s(12)); font.bold: true; color: ThemeBackend.text }
                                    Text { text: "Drag · Resize · Snap"; font.family: ThemeBackend.fontFamily; font.pixelSize: Math.round(s(9.5)); color: ThemeBackend.subtext0 }
                                }
                                Rectangle { width: 1; height: s(20); color: Qt.alpha(ThemeBackend.surface2, 0.7); anchors.verticalCenter: parent.verticalCenter }
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: s(30); width: gridPillRow.implicitWidth + s(16); radius: height / 2
                                    color: redactorMode.gridEnabled ? Qt.rgba(ThemeBackend.mauve.r, ThemeBackend.mauve.g, ThemeBackend.mauve.b, 0.24) : ThemeBackend.surface1
                                    border.width: 1; border.color: redactorMode.gridEnabled ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.surface2, 0.5)
                                    scale: gridPillMa.pressed ? 0.94 : 1.0
                                    Behavior on scale { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                                    Row {
                                        id: gridPillRow; anchors.centerIn: parent; spacing: s(5)
                                        Text { text: "󰓾"; font.family: ThemeBackend.iconFont; font.pixelSize: Math.round(s(12)); color: redactorMode.gridEnabled ? ThemeBackend.mauve : ThemeBackend.subtext0; anchors.verticalCenter: parent.verticalCenter }
                                        Text { text: redactorMode.gridEnabled ? "Snap Grid ON" : "Free Snap"; font.family: ThemeBackend.fontFamily; font.pixelSize: Math.round(s(10.5)); font.bold: true; color: redactorMode.gridEnabled ? ThemeBackend.mauve : ThemeBackend.text; anchors.verticalCenter: parent.verticalCenter }
                                    }
                                    MouseArea {
                                        id: gridPillMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            Sounds.playSfx("reusables/clickbutton/click.wav", 0.7);
                                            let on = !redactorMode.gridEnabled;
                                            redactorMode.gridEnabled = on;
                                            if (on) redactorMode.snapAllWidgetsToGrid();
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Full-height left preview panel: hidden until a widget is clicked, slides smoothly via GPU Translate
                    RedactorPreviewPanel {
                        id: previewPanel
                        z: 200000
                        redactor: redactorMode
                        typeId: redactorMode.shownPreviewType
                        x: redactorMode.innerMargin
                        y: redactorMode.innerMargin
                        width: redactorMode.leftPanelWidth
                        height: redactorMode.height - redactorMode.innerMargin * 2
                        transform: Translate {
                            x: -(1 - redactorMode.previewP) * (previewPanel.width + redactorMode.innerMargin * 1.4)
                        }
                        opacity: Math.max(0, Math.min(1, redactorMode.previewP * 1.5)) * redactorMode.layoutP
                        visible: redactorMode.openProgress > 0.001 && redactorMode.previewP > 0.008 && redactorMode.shownPreviewType !== ""
                        onCloseRequested: categoryBar.typeId = ""
                    }

                    // Bottom category bar matching the exact width of the shrunk desktop (glides with the canvas)
                    RedactorCategoryBar {
                        id: categoryBar
                        z: 200000
                        redactor: redactorMode
                        x: redactorMode.deskXTarget
                        width: redactorMode.deskTargetW
                        height: redactorMode.bottomBarHeight
                        y: redactorMode.height - height - redactorMode.innerMargin + (1 - redactorMode.openProgress) * (height + redactorMode.innerMargin)
                        visible: redactorMode.openProgress > 0.001
                        onTypeIdChanged: {
                            if (typeId !== "") redactorMode.shownPreviewType = typeId;
                        }
                        onDoneClicked: {
                            redactorMode.selectedId = "";
                            root.targetSelectedWidgetId = "";
                            redactorWindow.exitRedactor();
                        }
                    }

                    FileView {
                        id: layoutFile
                        path: (Caching.getStateDir && redactorWindow.safeMonitorName) ? (Caching.getStateDir("widgets/" + redactorWindow.safeMonitorName) + "/layout.json") : ""
                        watchChanges: false
                        onLoaded: redactorMode.loadLayoutFromText(text())
                        // no layout saved for this screen yet: open on an empty desktop
                        printErrors: false
                        onLoadFailed: redactorMode.loadLayoutFromText("")
                    }

                    // The layout file can arrive before the window has its size; fitting positions to a 0-wide screen
                    // would push every widget into the top-left corner (and Done would then save that), so wait.
                    property var pendingLayoutText: null
                    onWidthChanged: flushPendingLayout()
                    onHeightChanged: flushPendingLayout()
                    function flushPendingLayout() {
                        if (pendingLayoutText === null || width <= 0 || height <= 0) return;
                        let text = pendingLayoutText;
                        pendingLayoutText = null;
                        loadLayoutFromText(text);
                    }

                    function loadLayoutFromText(content) {
                        if (redactorMode.width <= 0 || redactorMode.height <= 0) {
                            redactorMode.pendingLayoutText = content || "";
                            return;
                        }
                        let trimmed = (content || "").trim();
                        activeWidgetsModel.clear();
                        redactorMode.isInitializing = true;
                        if (trimmed !== "" && trimmed !== "[]") {
                            try {
                                let data = JSON.parse(trimmed);
                                redactorMode.topZ = data.length + 10;
                                for (let i = 0; i < data.length; i++) {
                                    let item = data[i];
                                    let type = item.wType || item.type || "time";
                                    let variant = item.wVariant || item.variant || WidgetRegistry.defaultVariant(type);
                                    let sVal = item.wScale !== undefined ? parseFloat(item.wScale) : 1.0;
                                    let defSize = WidgetRegistry.defaultSize(type);
                                    let defW = defSize.w;
                                    let defH = defSize.h;
                                    let w = item.wWidth !== undefined ? parseFloat(item.wWidth) : defW * sVal;
                                    let h = item.wHeight !== undefined ? parseFloat(item.wHeight) : defH * sVal;
                                    let op = item.wOpacity !== undefined ? parseFloat(item.wOpacity) : 1.0;
                                    let rot = (item.wRotation !== undefined) ? parseFloat(item.wRotation) : (item.rotation !== undefined ? parseFloat(item.rotation) : 0);
                                    if (isNaN(rot)) rot = 0;
                                    rot = ((Math.round(rot) % 360) + 360) % 360;
                                    let imgPath = item.wImagePath || item.imagePath || item.path || "";

                                    // a widget saved under the Modern frame (from before) opens against it
                                    let boxW = rot % 180 === 0 ? w : h;
                                    let boxH = rot % 180 === 0 ? h : w;
                                    let entry = {
                                        wType: type,
                                        wVariant: variant,
                                        wX: redactorMode.fitX(item.wX !== undefined ? parseFloat(item.wX) : 100, boxW),
                                        wY: redactorMode.fitY(item.wY !== undefined ? parseFloat(item.wY) : 100, boxH),
                                        wWidth: w,
                                        wHeight: h,
                                        wOpacity: op,
                                        wRotation: rot,
                                        wImagePath: imgPath,
                                        wId: String(item.wId || item.id || ("w_" + Date.now() + "_" + i))
                                    };

                                    for (let key in item) {
                                        if (entry[key] === undefined && !WidgetRegistry.standardKeys.includes(key)) {
                                            entry[key] = item[key];
                                        }
                                    }

                                    activeWidgetsModel.append(entry);
                                }
                            } catch (e) {}
                        }
                        redactorMode.isReady = true;
                        redactorMode.resetHistory();
                        Qt.callLater(() => {
                            WidgetSync.setRedactMode(redactorWindow.safeMonitorName, true);
                            redactorWindow.sendIpc("setRedactMode", ["true"]);
                            redactorWindow.sendBarIpc("setRedactMode", ["true"]);
                        });
                        initTimer.restart();
                    }

                    Timer {
                        id: initTimer
                        interval: 200
                        repeat: false
                        onTriggered: redactorMode.isInitializing = false
                    }

                    function reloadLayout() {
                        layoutFile.reload();
                    }

                    Connections {
                        target: redactorWindow
                        function onSafeMonitorNameChanged() {
                            redactorMode.reloadLayout();
                        }
                    }

                    Component.onCompleted: {
                        let envData = Quickshell.env("QS_WIDGET_DATA") || Quickshell.env("QS_LAYOUT_DATA") || Quickshell.env("QS_LAYOUT_JSON");
                        if (envData && envData.trim() !== "") {
                            redactorMode.loadLayoutFromText(envData);
                        }
                    }

                    ScreenFrame {
                        anchors.fill: parent
                        z: 250000
                        inset: redactorMode.frameInset
                        visible: inset > 0
                    }

                    Loader {
                        id: imagePickerLoader
                        anchors.fill: parent
                        z: 300000
                        active: false
                        sourceComponent: ImagePicker {
                            rootObj: redactorMode
                            mediaPicker: true
                            property int targetWidgetIndex: -1
                            property string targetWidgetId: ""

                            onImageSelected: (filePath, fileName) => {
                                let model = redactorMode.activeWidgetsModel;
                                if (targetWidgetIndex >= 0 && targetWidgetId !== "") {
                                    if (model) {
                                        for (let i = 0; i < model.count; i++) {
                                            if (String(model.get(i).wId) === targetWidgetId) {
                                                model.setProperty(i, "wImagePath", filePath);
                                                break;
                                            }
                                        }
                                    }
                                    WidgetSync.setImagePath(redactorWindow.safeMonitorName, targetWidgetId, filePath);
                                    targetWidgetIndex = -1;
                                    targetWidgetId = "";
                                } else if (filePath !== "") {
                                    let def = WidgetRegistry.defaultSize("image");
                                    let defW = def.w;
                                    let defH = def.h;
                                    let spawnX = Math.max(0, (redactorMode.safeWidth - s(defW)) / 2);
                                    let spawnY = Math.max(0, (redactorMode.safeHeight - s(defH)) / 2);
                                    let newId = "w_" + Date.now() + "_" + Math.floor(Math.random() * 1000);

                                    if (redactorMode.gridEnabled) {
                                        let snapped = redactorMode.snapBoxToGrid(null, spawnX, spawnY, defW, defH);
                                        spawnX = snapped.x;
                                        spawnY = snapped.y;
                                        defW = snapped.w;
                                        defH = snapped.h;
                                    }

                                    let defVar = redactorMode.pendingImageVariant || WidgetRegistry.defaultVariant("image");
                                    redactorMode.pendingImageVariant = "";

                                    if (model) {
                                        model.append({
                                            "wType": "image",
                                            "wVariant": defVar,
                                            "wX": spawnX,
                                            "wY": spawnY,
                                            "wWidth": defW,
                                            "wHeight": defH,
                                            "wOpacity": 1.0,
                                            "wRotation": 0,
                                            "wImagePath": filePath,
                                            "wId": newId
                                        });
                                    }

                                    redactorMode.topZ += 1;
                                    redactorMode.selectedId = newId;
                                    root.targetSelectedWidgetId = newId;
                                    WidgetSync.addWidget(redactorWindow.safeMonitorName, newId, "image", spawnX, spawnY, defW, defH, 1.0, filePath, 0, defVar);
                                    WidgetSync.bringToFront(redactorWindow.safeMonitorName, newId);
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
