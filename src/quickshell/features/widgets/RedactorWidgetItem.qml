import QtQuick
import "../../"
import "../../ui"
import "../../ui/expressive"
import "."

Item {
    id: widgetProxy

    property var hostRoot: null
    property var hostWin: null
    property var mode: null
    property var workspace: null
    property var itemModel: null
    property int itemIndex: 0

    function s(v) { return Scaler.s(v); }

    property real wRotation: (itemModel && itemModel.wRotation !== undefined && !isNaN(itemModel.wRotation)) ? itemModel.wRotation : 0

    x: itemModel ? itemModel.wX : 0
    y: itemModel ? itemModel.wY : 0
    width: itemModel ? ((Math.abs(Math.round(widgetProxy.wRotation || 0)) % 180 === 0) ? itemModel.wWidth : itemModel.wHeight) : 0
    height: itemModel ? ((Math.abs(Math.round(widgetProxy.wRotation || 0)) % 180 === 0) ? itemModel.wHeight : itemModel.wWidth) : 0

    property int currentZ: itemIndex
    z: (widgetProxy.isSelected ? 50000 : 0) + currentZ
    opacity: (mode && (mode.selectedId === "" || widgetProxy.isSelected)) ? 1.0 : 0.6
    Behavior on opacity { NumberAnimation { duration: 150 } }

    // a widget added while editing grows in softly instead of popping up
    property real spawn: 1
    NumberAnimation {
        id: spawnAnim
        target: widgetProxy
        property: "spawn"
        from: 0
        to: 1
        duration: 380
        easing.type: Easing.OutBack
        easing.overshoot: 1.4
    }

    Component.onCompleted: {
        if (mode && !mode.isInitializing) {
            mode.topZ += 1;
            widgetProxy.currentZ = mode.topZ;
            widgetProxy.spawn = 0;
            spawnAnim.start();
        }
    }

    Component.onDestruction: {
        preview.active = false;
        preview.source = "";
    }

    function bringToFront() {
        if (!mode || !hostWin) return;
        mode.topZ += 1;
        widgetProxy.currentZ = mode.topZ;
        WidgetSync.bringToFront(hostWin.safeMonitorName, String(widgetProxy.wId));
    }

    property real selectionGap: s(8)

    property alias preview: preview
    property string wType: (itemModel && itemModel.wType) ? itemModel.wType : ""
    property string wVariant: (itemModel && itemModel.wVariant) ? itemModel.wVariant : ""
    property string wImagePath: (itemModel && itemModel.wImagePath) ? itemModel.wImagePath : ""
    property string wId: (itemModel && itemModel.wId) ? itemModel.wId : ""
    property real wOpacity: (itemModel && itemModel.wOpacity !== undefined) ? itemModel.wOpacity : 1.0
    property int wIndex: itemIndex

    property bool isSelected: mode ? (mode.selectedId === widgetProxy.wId) : false
    property bool hasUnsyncedChanges: false

    property var savedAspects: ({})

    function applyResize(mouse, startMouseX, startMouseY, startWidth, startHeight, startWidgetX, startWidgetY, mouseArea, edges, isCorner) {
        if (!mode || !workspace || !itemModel) return;
        let localPos = mouseArea.mapToItem(workspace, mouse.x, mouse.y);
        let dx = localPos.x - startMouseX;
        let dy = localPos.y - startMouseY;

        let rot = widgetProxy.wRotation || 0;
        let rad = rot * Math.PI / 180.0;
        let cos = Math.cos(rad);
        let sin = Math.sin(rad);

        let ldx = dx * cos + dy * sin;
        let ldy = -dx * sin + dy * cos;

        let passLdx = isCorner ? ldx : (edges.left || edges.right ? ldx : 0);
        let passLdy = isCorner ? ldy : (edges.top || edges.bottom ? ldy : 0);

        let rot90 = Math.abs(Math.round(rot)) % 180 !== 0;
        let startCX = startWidgetX + (rot90 ? startHeight : startWidth) / 2.0;
        let startCY = startWidgetY + (rot90 ? startWidth : startHeight) / 2.0;

        let pxFixed = edges.left ? startWidth / 2.0 : (edges.right ? -startWidth / 2.0 : 0);
        let pyFixed = edges.top ? startHeight / 2.0 : (edges.bottom ? -startHeight / 2.0 : 0);
        let fixedX = startCX + pxFixed * cos - pyFixed * sin;
        let fixedY = startCY + pxFixed * sin + pyFixed * cos;

        let place = (w, h) => {
            let pxNew = edges.left ? w / 2.0 : (edges.right ? -w / 2.0 : 0);
            let pyNew = edges.top ? h / 2.0 : (edges.bottom ? -h / 2.0 : 0);
            let bw = rot90 ? h : w;
            let bh = rot90 ? w : h;
            let x = fixedX - (pxNew * cos - pyNew * sin) - bw / 2.0;
            let y = fixedY - (pxNew * sin + pyNew * cos) - bh / 2.0;
            x = mode.fitX(x, bw);
            y = mode.fitY(y, bh);
            return { l: x, t: y, r: x + bw, b: y + bh };
        };

        let res = mode.calculateResize(preview.item, startWidgetX, startWidgetY, startWidth, startHeight, passLdx, passLdy, edges, isCorner, rot);
        let box = place(res.w, res.h);
        let lines = { x: -1, y: -1 };
        let free = !mode.gridEnabled && (mouse.modifiers & Qt.ControlModifier) === 0;

        if (free) {
            let sides = { x: 0, y: 0 };
            let addSide = (nx, ny) => {
                sides.x += Math.round(nx * cos - ny * sin);
                sides.y += Math.round(nx * sin + ny * cos);
            };
            if (edges.left) addSide(-1, 0);
            if (edges.right) addSide(1, 0);
            if (edges.top) addSide(0, -1);
            if (edges.bottom) addSide(0, 1);

            let hit = mode.snapEdges(widgetProxy, box, sides);
            let aspect = selectionUI.isAspectLocked ? preview.item.minAspect : 0;
            if (aspect > 0 && hit.x && hit.y) {
                if (hit.x.diff <= hit.y.diff) hit.y = null;
                else hit.x = null;
            }

            if (hit.x || hit.y) {
                let w = res.w;
                let h = res.h;
                if (hit.x) {
                    let bw = sides.x < 0 ? box.r - hit.x.line : hit.x.line - box.l;
                    if (rot90) h = bw;
                    else w = bw;
                }
                if (hit.y) {
                    let bh = sides.y < 0 ? box.b - hit.y.line : hit.y.line - box.t;
                    if (rot90) w = bh;
                    else h = bh;
                }
                if (aspect > 0) {
                    if ((hit.x !== null) !== rot90) h = w / aspect;
                    else w = h * aspect;
                }

                let sdx = edges.left ? startWidth - w : (edges.right ? w - startWidth : 0);
                let sdy = edges.top ? startHeight - h : (edges.bottom ? h - startHeight : 0);
                let snappedRes = mode.calculateResize(preview.item, startWidgetX, startWidgetY, startWidth, startHeight, sdx, sdy, edges, isCorner, rot);
                let snappedBox = place(snappedRes.w, snappedRes.h);

                let landsX = !hit.x || Math.abs((sides.x < 0 ? snappedBox.l : snappedBox.r) - hit.x.line) < 0.5;
                let landsY = !hit.y || Math.abs((sides.y < 0 ? snappedBox.t : snappedBox.b) - hit.y.line) < 0.5;
                if (landsX && landsY) {
                    res = snappedRes;
                    box = snappedBox;
                    lines = { x: hit.x ? hit.x.line : -1, y: hit.y ? hit.y.line : -1 };
                }
            }
        }

        let boxW = box.r - box.l;
        let boxH = box.b - box.t;
        let newX = box.l;
        let newY = box.t;

        if (mode.gridEnabled) {
            let gridStep = s(20);
            newX = mode.fitX(Math.round(newX / gridStep) * gridStep, boxW);
            newY = mode.fitY(Math.round(newY / gridStep) * gridStep, boxH);
        }

        itemModel.wWidth = res.w;
        itemModel.wHeight = res.h;
        itemModel.wX = newX;
        itemModel.wY = newY;

        mode.presentOverlay(widgetProxy, { l: newX, t: newY, r: newX + boxW, b: newY + boxH }, { lines: lines, refs: [] });
        widgetProxy.triggerSync();
    }

    function rotateWidget() {
        if (!mode || !hostWin || !itemModel) return;
        let currentRot = Math.abs(Math.round(widgetProxy.wRotation || 0)) % 360;
        let nextRot = currentRot + 90;

        let curBW = (currentRot % 180 === 0) ? itemModel.wWidth : itemModel.wHeight;
        let curBH = (currentRot % 180 === 0) ? itemModel.wHeight : itemModel.wWidth;

        let centerX = itemModel.wX + curBW / 2.0;
        let centerY = itemModel.wY + curBH / 2.0;

        let unscaledBW = (nextRot % 180 === 0) ? itemModel.wWidth : itemModel.wHeight;
        let unscaledBH = (nextRot % 180 === 0) ? itemModel.wHeight : itemModel.wWidth;

        let limitX = mode.safeWidth;
        let limitY = mode.safeHeight;

        let maxBW = Math.max(20, 2.0 * Math.min(centerX, limitX - centerX));
        let maxBH = Math.max(20, 2.0 * Math.min(centerY, limitY - centerY));

        let scaleX = (maxBW > 0 && unscaledBW > maxBW) ? (maxBW / unscaledBW) : 1.0;
        let scaleY = (maxBH > 0 && unscaledBH > maxBH) ? (maxBH / unscaledBH) : 1.0;
        let scale = Math.min(scaleX, scaleY);

        let targetW = itemModel.wWidth;
        let targetH = itemModel.wHeight;

        if (scale < 1.0) {
            targetW = itemModel.wWidth * scale;
            targetH = itemModel.wHeight * scale;
        }

        let clamped = mode.clampResize(preview.item, targetW, targetH, 0, 0, true);
        let finalW = clamped.w;
        let finalH = clamped.h;

        let nextBW = (nextRot % 180 === 0) ? finalW : finalH;
        let nextBH = (nextRot % 180 === 0) ? finalH : finalW;

        let newX = mode.fitX(centerX - nextBW / 2.0, nextBW);
        let newY = mode.fitY(centerY - nextBH / 2.0, nextBH);

        if (mode.gridEnabled) {
            let gridStep = s(20);
            newX = mode.fitX(Math.round(newX / gridStep) * gridStep, nextBW);
            newY = mode.fitY(Math.round(newY / gridStep) * gridStep, nextBH);
        }

        itemModel.wWidth = finalW;
        itemModel.wHeight = finalH;
        itemModel.wRotation = nextRot;
        itemModel.wX = newX;
        itemModel.wY = newY;

        WidgetSync.setRotation(hostWin.safeMonitorName, String(widgetProxy.wId), nextRot);
        finalizeSync();
    }

    function getDefaultSize(loaderItem) {
        let defSize = WidgetRegistry.defaultSize(widgetProxy.wType);
        let defW = defSize.w;
        let defH = defSize.h;
        if (loaderItem && loaderItem.minAspect !== undefined && loaderItem.maxAspect !== undefined && loaderItem.minAspect === loaderItem.maxAspect && loaderItem.minAspect > 0) {
            let aspect = loaderItem.minAspect;
            if (aspect === 1.0) {
                defW = 180;
                defH = 180;
            } else {
                defH = 120;
                defW = Math.round(defH * aspect);
            }
        }
        return { w: defW, h: defH };
    }

    function applyVariant(variantId) {
        if (!hostWin || !itemModel || widgetProxy.wVariant === variantId) return;

        let currentAspect = itemModel.wWidth / itemModel.wHeight;
        savedAspects[widgetProxy.wVariant] = currentAspect;

        let targetAspect = savedAspects[variantId];

        itemModel.wVariant = variantId;

        if (targetAspect) {
            let area = itemModel.wWidth * itemModel.wHeight;
            let newH = Math.max(10, Math.sqrt(area / targetAspect));
            let newW = Math.max(10, newH * targetAspect);
            itemModel.wWidth = newW;
            itemModel.wHeight = newH;
        }

        WidgetSync.setVariant(hostWin.safeMonitorName, String(widgetProxy.wId), variantId);
        finalizeSync();
    }

    function resetWidgetSize() {
        if (!mode || !hostWin || !itemModel) return;
        let currentRot = Math.abs(Math.round(widgetProxy.wRotation || 0)) % 360;
        let curBW = (currentRot % 180 === 0) ? itemModel.wWidth : itemModel.wHeight;
        let curBH = (currentRot % 180 === 0) ? itemModel.wHeight : itemModel.wWidth;
        let cx = itemModel.wX + curBW / 2.0;
        let cy = itemModel.wY + curBH / 2.0;

        let def = getDefaultSize(preview.item);
        let clamped = mode.clampResize(preview.item, def.w, def.h, 0, 0, true);
        let finalW = clamped.w;
        let finalH = clamped.h;

        let newX = mode.fitX(cx - finalW / 2.0, finalW);
        let newY = mode.fitY(cy - finalH / 2.0, finalH);

        if (mode.gridEnabled) {
            let snapped = mode.snapBoxToGrid(preview.item, newX, newY, finalW, finalH);
            newX = snapped.x;
            newY = snapped.y;
            finalW = snapped.w;
            finalH = snapped.h;
        }

        itemModel.wOpacity = 1.0;
        itemModel.wRotation = 0;
        itemModel.wWidth = finalW;
        itemModel.wHeight = finalH;
        itemModel.wX = newX;
        itemModel.wY = newY;

        WidgetSync.setRotation(hostWin.safeMonitorName, String(widgetProxy.wId), 0);
        finalizeSync();
    }

    Timer {
        id: syncTimer
        interval: 100
        running: false
        repeat: true
        onTriggered: {
            if (!widgetProxy.hasUnsyncedChanges || !hostWin || !itemModel) {
                running = false;
                return;
            }
            widgetProxy.hasUnsyncedChanges = false;
            let curOp = widgetProxy.wOpacity;
            let curRot = widgetProxy.wRotation;
            WidgetSync.setGeometry(hostWin.safeMonitorName, String(widgetProxy.wId), itemModel.wX, itemModel.wY, itemModel.wWidth, itemModel.wHeight, curOp, curRot);
        }
    }

    function triggerSync() {
        if (!mode || mode.isInitializing) return;
        widgetProxy.hasUnsyncedChanges = true;
        if (!syncTimer.running) {
            syncTimer.restart();
        }
    }

    function finalizeSync() {
        if (!mode || !hostWin || !itemModel) return;
        mode.clearOverlay();
        syncTimer.stop();
        widgetProxy.hasUnsyncedChanges = false;
        let curOp = widgetProxy.wOpacity;
        let curRot = widgetProxy.wRotation;
        WidgetSync.setGeometry(hostWin.safeMonitorName, String(widgetProxy.wId), itemModel.wX, itemModel.wY, itemModel.wWidth, itemModel.wHeight, curOp, curRot);
        WidgetSync.setOpacity(hostWin.safeMonitorName, String(widgetProxy.wId), curOp);
        WidgetSync.setRotation(hostWin.safeMonitorName, String(widgetProxy.wId), curRot);
        WidgetSync.bringToFront(hostWin.safeMonitorName, String(widgetProxy.wId));
        mode.commitHistory();
    }

    MouseArea {
        id: baseSelectMa
        z: 0
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        property real startDragX
        property real startDragY
        property real startWidgetX
        property real startWidgetY
        property real lastDragX: 0
        property real dragTilt: 0
        Behavior on dragTilt { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
        property real dragLift: pressed ? 1.032 : 1.0
        Behavior on dragLift { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }

        onPressed: (mouse) => {
            if (!mode || !workspace) return;
            Sounds.playSfx("reusables/clickbutton/click.wav", 0.5);
            mode.selectedId = widgetProxy.wId;
            if (hostRoot) hostRoot.targetSelectedWidgetId = widgetProxy.wId;
            widgetProxy.bringToFront();
            let localPos = mapToItem(workspace, mouse.x, mouse.y);
            startDragX = localPos.x;
            startDragY = localPos.y;
            lastDragX = localPos.x;
            startWidgetX = widgetProxy.x;
            startWidgetY = widgetProxy.y;
        }

        onPositionChanged: (mouse) => {
            if (pressed && mode && workspace && itemModel) {
                let localPos = mapToItem(workspace, mouse.x, mouse.y);
                let dx = localPos.x - startDragX;
                let dy = localPos.y - startDragY;
                dragTilt = Math.max(-2.8, Math.min(2.8, (localPos.x - lastDragX) * 0.16));
                lastDragX = localPos.x;

                let rawX = startWidgetX + dx;
                let rawY = startWidgetY + dy;

                let snapInfo = mode.calculateSnap(widgetProxy, rawX, rawY, (mouse.modifiers & Qt.ControlModifier) !== 0);

                itemModel.wX = snapInfo.x;
                itemModel.wY = snapInfo.y;

                mode.presentOverlay(widgetProxy, snapInfo.box, snapInfo);

                widgetProxy.triggerSync();
            }
        }

        onReleased: { dragTilt = 0; widgetProxy.finalizeSync(); }
        onCanceled: { dragTilt = 0; widgetProxy.finalizeSync(); }
    }

    Item {
        id: rotatableContainer
        z: 1
        width: itemModel ? itemModel.wWidth : 0
        height: itemModel ? itemModel.wHeight : 0
        anchors.centerIn: parent
        rotation: widgetProxy.wRotation + baseSelectMa.dragTilt
        opacity: Math.min(1, widgetProxy.spawn)
        scale: (0.85 + 0.15 * widgetProxy.spawn) * baseSelectMa.dragLift

        Loader {
            id: preview
            // the redactor only moves widgets: their own buttons, scroll areas and inputs
            // (GitHub's heatmap, YouTube's controls) must not take the drag; they work on the desktop
            enabled: false
            property string wImagePath: widgetProxy.wImagePath
            property string imagePath: widgetProxy.wImagePath
            property string path: widgetProxy.wImagePath
            anchors.fill: parent
            opacity: widgetProxy.isSelected ? Math.max(0.35, widgetProxy.wOpacity) : widgetProxy.wOpacity
            source: WidgetRegistry.faceFile(widgetProxy.wType, widgetProxy.wVariant)
            onLoaded: {
                if (item && hostWin && mode && itemModel) {
                    try {
                        item.visible = Qt.binding(() => hostWin.visible);
                        if (item.variant !== undefined) item.variant = Qt.binding(() => widgetProxy.wVariant);
                        if (item.wVariant !== undefined) item.wVariant = Qt.binding(() => widgetProxy.wVariant);
                        if (item.imagePath !== undefined) item.imagePath = Qt.binding(() => widgetProxy.wImagePath);
                        if (item.wImagePath !== undefined) item.wImagePath = Qt.binding(() => widgetProxy.wImagePath);
                        if (item.path !== undefined) item.path = Qt.binding(() => widgetProxy.wImagePath);
                        if (item.source !== undefined && typeof item.source === "string") item.source = Qt.binding(() => widgetProxy.wImagePath);
                    } catch (e) {}

                    let activeModel = mode.activeWidgetsModel;
                    let row = (activeModel && widgetProxy.wIndex >= 0 && widgetProxy.wIndex < activeModel.count) ? activeModel.get(widgetProxy.wIndex) : null;
                    if (row) {
                        let standardKeys = WidgetRegistry.standardKeys || [
                            "wType", "wVariant", "wX", "wY", "wWidth", "wHeight",
                            "wOpacity", "wRotation", "wImagePath", "wId"
                        ];
                        let ignoredProps = [
                            "objectName", "destroyed", "deleteLater", "parent", "data",
                            "resources", "children", "visible", "enabled", "x", "y", "z",
                            "width", "height", "opacity", "rotation", "scale"
                        ];
                        for (let k in row) {
                            if (!k || typeof k !== "string") continue;
                            if (k.endsWith("Changed") || k.startsWith("on") || typeof row[k] === "function" || row[k] === undefined) continue;
                            if (ignoredProps.includes(k) || standardKeys.includes(k)) continue;
                            try {
                                if (item[k] !== undefined && item[k] !== row[k]) {
                                    item[k] = row[k];
                                }
                            } catch (e) {}
                        }
                    }
                    let res = mode.gridEnabled
                        ? mode.snapBoxToGrid(item, itemModel.wX, itemModel.wY, itemModel.wWidth, itemModel.wHeight)
                        : mode.clampResize(item, itemModel.wWidth, itemModel.wHeight, 0, 0, true);

                    let changed = false;
                    if (res.x !== undefined && (itemModel.wX !== res.x || itemModel.wY !== res.y)) {
                        itemModel.wX = res.x;
                        itemModel.wY = res.y;
                        changed = true;
                    }
                    if (res.w !== itemModel.wWidth || res.h !== itemModel.wHeight) {
                        itemModel.wWidth = res.w;
                        itemModel.wHeight = res.h;
                        changed = true;
                    }
                    if (changed && !mode.isInitializing) {
                        widgetProxy.triggerSync();
                    }
                }
            }
        }

        Item {
            id: selectionUI
            z: 30
            anchors.fill: parent
            anchors.margins: -widgetProxy.selectionGap
            opacity: widgetProxy.isSelected ? 1.0 : 0.0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 150 } }

            property bool isAspectLocked: preview.item && preview.item.minAspect !== undefined && preview.item.maxAspect !== undefined && preview.item.minAspect === preview.item.maxAspect && preview.item.minAspect > 0
            readonly property bool isRotated90: Math.abs(Math.round(widgetProxy.wRotation || 0)) % 180 !== 0

            // drawn at its on-screen size and scaled back up: its soft edge and wave are set in
            // pixels, and shrunk with the desktop they turn sub-pixel and shimmer
            SelectionOutline {
                width: parent.width * (widgetProxy.mode ? widgetProxy.mode.deskScale : 1)
                height: parent.height * (widgetProxy.mode ? widgetProxy.mode.deskScale : 1)
                transformOrigin: Item.TopLeft
                scale: widgetProxy.mode ? widgetProxy.mode.unshrink : 1
                running: widgetProxy.isSelected && selectionUI.opacity > 0.001
            }

            RedactorResizeHandles {
                anchors.fill: parent
                widgetProxyItem: widgetProxy
                itemModel: widgetProxy.itemModel
                mode: widgetProxy.mode
                workspace: widgetProxy.workspace
                previewReady: preview.status === Loader.Ready
                isAspectLocked: selectionUI.isAspectLocked
                isRotated90: selectionUI.isRotated90
            }
        }
    }

    // The selected widget's original tools sitting in the strip above the shrunk desktop, at full size.
    RedactorWidgetTools {
        id: bottomChrome
        widgetProxyItem: widgetProxy
        itemModel: widgetProxy.itemModel
        mode: widgetProxy.mode
        previewLoader: preview
    }
}
