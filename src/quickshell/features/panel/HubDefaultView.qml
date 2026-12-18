import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import "../../"
import "../bar"
import "."
import "../../ui"
import "../controlcenter/smart" as Smart

// The left edge panel's own look (Edit panel: Default). What it shows and does is BlankPanel's (root); a night look
// (features/night) draws the same panel another way.
Item {
    id: panel
    property var root                        // BlankPanel
    readonly property Item glassBackdrop: body.glassBackdrop
    readonly property var fileItem: host.fileLoader ? host.fileLoader.item : null
    readonly property bool hovered: false    // BlankPanel's own HoverHandler tells
    // the page or the File page changed
    function changed() { cornerShape.change(); railPulse.snapAndGo(1.0, 0.0); }
    function settle() { railY.snap(panel.activeRailTargetY); }
    function reveal() {}

    Smart.SpringVal { id: railPulse; target: 0.0; stiffness: 180; damping: 0.55; eps: 0.005 }
    readonly property real activeRailTargetY: {
        if (root.fileMode) {
            if (placeLayer.activeSlot) return placeLayer.activeSlotMidY;
            return chrome.y + chrome.topH + root.s(24) + root.s(22);
        }
        if (activeModuleHighlight.slot) return moduleColumn.y + activeModuleHighlight.slot.y + activeModuleHighlight.slot.height * 0.5;
        return moduleColumn.y + root.s(22);
    }
    Smart.SpringVal { id: railY; target: panel.activeRailTargetY; stiffness: 380; damping: 0.58; eps: 0.3 }
    // While the panel slides in/out, snap the rail directly instead of running CPU Canvas repaints mid-slide.
    onActiveRailTargetYChanged: if (!root.visible || root.introContent < 0.99) railY.snap(panel.activeRailTargetY)

    readonly property real dots: { const w = QsWindow.window, m = w && w.screen ? Hyprland.monitorFor(w.screen) : null; return m && m.scale > 0 ? m.scale : 1; }
    visible: root.introContent > 0.001
    // in place (almost invisible) while waiting for the capsule handoff, then opens with Horizon's star iris
    opacity: root.awaitingUnfold ? 0.002 : 1
    layer.enabled: !root.awaitingUnfold && root.introContent > 0.001 && root.introContent < 0.999
    layer.smooth: true
    layer.textureSize: Qt.size(Math.max(1, Math.round(width * panel.dots)), Math.max(1, Math.round(height * panel.dots)))
    layer.effect: ShaderEffect {
        property variant source
        property vector2d size: Qt.vector2d(width, height)
        property color accent: ThemeBackend.mauve
        property real open: root.introContent
        fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/night/iris.frag.qsb"
    }

    // Shrink body height cleanly if the panel window is clamped shorter on small/scaled screens;
    // unchanged (613 px) on 1600x900 and larger.
    readonly property real joinRoom: ScreenEdges.modern ? Math.min(root.s(40), Math.max(0, (panel.height - root.s(460)) / 2)) : 0
    readonly property real bodyH: Math.min(root.s(613), Math.max(root.s(360), panel.height - joinRoom * 2))

    // Flat on the screen edge and rounded on the inside; the concave joins sit just above and below it.
    EdgeBackground {
        id: body
        y: (parent.height - height) / 2
        x: 0
        width: parent.width
        height: panel.bodyH
        edge: "left"
        color: ScreenEdges.modern ? ThemeBackend.base : Qt.rgba(ThemeBackend.base.r, ThemeBackend.base.g, ThemeBackend.base.b, 0.97)
        cornerRadius: ScreenEdges.modern ? ScreenEdges.rounding : Math.min(ThemeBackend.borderRadius, root.s(28))
    }

    // Topbar and sidebar as one piece: rounded outside, with a concave inner corner like the frame joins.
    Shape {
        id: chrome
        objectName: "blank-panel-chrome"
        // the wider left strip, where the panel meets the screen frame, is kept free for a workspace module
        x: root.s(64)
        y: (parent.height - panel.bodyH) / 2 + root.s(12)
        width: parent.width - x - root.s(12)
        height: panel.bodyH - root.s(24)
        opacity: root.contentShown
        readonly property real topH: root.s(52)
        readonly property real sideW: root.s(64)
        readonly property real r: Math.min(ThemeBackend.clampedBorderRadius, topH / 2, sideW / 2)
        preferredRendererType: Shape.CurveRenderer
        // Liquid Glass: the topbar and the sidebar as one glass piece, an L joined by the same concave
        // corner as the outline (the union of the two bars, as SurfaceField draws attached surfaces)
        Item {
            id: chromeField
            visible: false
            readonly property real r: chrome.r
            readonly property vector2d origin: Qt.vector2d(0, 0)
            readonly property real smoothing: r
            readonly property real dpr: 1
            readonly property vector4d s0: Qt.vector4d(0, 0, chrome.width, chrome.topH)
            readonly property vector4d s1: Qt.vector4d(chrome.width - chrome.sideW, 0, chrome.sideW, chrome.height)
            readonly property vector4d s2: Qt.vector4d(0, 0, 0, 0)
            readonly property vector4d s3: Qt.vector4d(0, 0, 0, 0)
            readonly property vector4d s4: Qt.vector4d(0, 0, 0, 0)
            readonly property vector4d s5: Qt.vector4d(0, 0, 0, 0)
            readonly property vector4d r0: Qt.vector4d(r, r, 0, r)
            readonly property vector4d r1: Qt.vector4d(r, r, r, r)
            readonly property vector4d r2: Qt.vector4d(0, 0, 0, 0)
            readonly property vector4d r3: Qt.vector4d(0, 0, 0, 0)
            readonly property vector4d r4: Qt.vector4d(0, 0, 0, 0)
            readonly property vector4d r5: Qt.vector4d(0, 0, 0, 0)
            readonly property vector4d k0: Qt.vector4d(r, r, 0, 0)
            readonly property vector4d k1: Qt.vector4d(0, 0, 0, 0)
            readonly property vector4d o0: Qt.vector4d(0, 0, 0, 0)
            readonly property vector4d o1: Qt.vector4d(0, 0, 0, 0)
        }
        GlassFill { id: chromeGlass; anchors.fill: parent; field: chromeField; tintColor: ThemeBackend.surface0; tintAmount: ThemeBackend.glassTint; sharp: true; frost: ThemeBackend.glassFrost; rim: 0.9; z: -1 }

        ShapePath {
            fillColor: chromeGlass.active ? "transparent" : (root.darkMode ? Qt.darker(ThemeBackend.surface0, 1.38) : Qt.lighter(ThemeBackend.surface0, 1.04))
            strokeWidth: -1
            startX: chrome.r; startY: 0
            PathLine { x: chrome.width - chrome.r; y: 0 }
            PathArc { x: chrome.width; y: chrome.r; radiusX: chrome.r; radiusY: chrome.r }
            PathLine { x: chrome.width; y: chrome.height - chrome.r }
            PathArc { x: chrome.width - chrome.r; y: chrome.height; radiusX: chrome.r; radiusY: chrome.r }
            PathLine { x: chrome.width - chrome.sideW + chrome.r; y: chrome.height }
            PathArc { x: chrome.width - chrome.sideW; y: chrome.height - chrome.r; radiusX: chrome.r; radiusY: chrome.r }
            PathLine { x: chrome.width - chrome.sideW; y: chrome.topH + chrome.r }
            PathArc { x: chrome.width - chrome.sideW - chrome.r; y: chrome.topH; radiusX: chrome.r; radiusY: chrome.r; direction: PathArc.Counterclockwise }
            PathLine { x: chrome.r; y: chrome.topH }
            PathArc { x: 0; y: chrome.topH - chrome.r; radiusX: chrome.r; radiusY: chrome.r }
            PathLine { x: 0; y: chrome.r }
            PathArc { x: chrome.r; y: 0; radiusX: chrome.r; radiusY: chrome.r }
        }
        // subtle darker recessed sidebar channel (Style B)
        ShapePath {
            fillColor: chromeGlass.active ? "transparent" : (root.darkMode ? Qt.rgba(0.0, 0.0, 0.0, 0.26) : Qt.rgba(0.0, 0.0, 0.0, 0.05))
            strokeWidth: -1
            startX: chrome.width - chrome.sideW; startY: chrome.topH
            PathLine { x: chrome.width; y: chrome.topH }
            PathLine { x: chrome.width; y: chrome.height - chrome.r }
            PathArc { x: chrome.width - chrome.r; y: chrome.height; radiusX: chrome.r; radiusY: chrome.r }
            PathLine { x: chrome.width - chrome.sideW + chrome.r; y: chrome.height }
            PathArc { x: chrome.width - chrome.sideW; y: chrome.height - chrome.r; radiusX: chrome.r; radiusY: chrome.r }
            PathLine { x: chrome.width - chrome.sideW; y: chrome.topH }
        }

        // Style B (Kinetic Light-Rail): glowing inner-L fiber-optic rail tracing Topbar -> concave fillet -> active sidebar slot + crisp outer hairline rim
        Canvas {
            id: railCanvas
            anchors.fill: parent
            visible: root.visible
            readonly property var _k: [
                root.cAccent.toString(), root.cAccent2.toString(), root.darkMode,
                railY.value, railPulse.value, width, height, chrome.r
            ]
            on_KChanged: if (root.visible) requestPaint()
            onVisibleChanged: if (visible) requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                if (width <= 12 || height <= 12) return;

                const w = width, h = height;
                const topH = chrome.topH, sideW = chrome.sideW, r = chrome.r;
                const sx = w - sideW;

                function traceL() {
                    ctx.beginPath();
                    ctx.moveTo(r, 0);
                    ctx.lineTo(w - r, 0);
                    ctx.arcTo(w, 0, w, r, r);
                    ctx.lineTo(w, h - r);
                    ctx.arcTo(w, h, w - r, h, r);
                    ctx.lineTo(sx + r, h);
                    ctx.arcTo(sx, h, sx, h - r, r);
                    ctx.lineTo(sx, topH + r);
                    ctx.arcTo(sx, topH, sx - r, topH, r);
                    ctx.lineTo(r, topH);
                    ctx.arcTo(0, topH, 0, topH - r, r);
                    ctx.lineTo(0, r);
                    ctx.arcTo(0, 0, r, 0, r);
                    ctx.closePath();
                }

                const acc = root.cAccent;
                const acc2 = root.cAccent2;
                const pulse = railPulse.value;

                ctx.save();
                traceL();
                ctx.clip();

                const slotMidY = Math.max(topH + r + root.s(8), railY.value - chrome.y);
                const railGrad = ctx.createLinearGradient(w * 0.25, topH, sx, slotMidY + root.s(40));
                railGrad.addColorStop(0.0, "transparent");
                railGrad.addColorStop(0.45, Qt.rgba(acc2.r, acc2.g, acc2.b, 0.45 + pulse * 0.40));
                railGrad.addColorStop(0.85, Qt.rgba(acc.r, acc.g, acc.b, 0.92));
                railGrad.addColorStop(1.0, "transparent");

                // Pass 1: soft outer luminous halo
                ctx.beginPath();
                ctx.moveTo(r + root.s(40), topH - 1.5);
                ctx.lineTo(sx - r, topH - 1.5);
                ctx.arcTo(sx + 1.5, topH - 1.5, sx + 1.5, topH + r, r + 1.5);
                ctx.lineTo(sx + 1.5, Math.min(h - r, slotMidY + root.s(42)));
                ctx.lineWidth = root.s(7);
                ctx.lineCap = "round";
                ctx.strokeStyle = Qt.rgba(acc.r, acc.g, acc.b, 0.18 + pulse * 0.22);
                ctx.stroke();

                // Pass 2: crisp inner fiber-optic gradient beam
                ctx.beginPath();
                ctx.moveTo(r + root.s(60), topH - 1.5);
                ctx.lineTo(sx - r, topH - 1.5);
                ctx.arcTo(sx + 1.5, topH - 1.5, sx + 1.5, topH + r, r + 1.5);
                ctx.lineTo(sx + 1.5, Math.min(h - r, slotMidY + root.s(34)));
                ctx.lineWidth = root.s(2.4);
                ctx.strokeStyle = railGrad;
                ctx.stroke();

                ctx.restore();

                // Crisp outer L-shape hairline rim
                traceL();
                ctx.lineWidth = 1.3;
                ctx.strokeStyle = root.darkMode ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.10);
                ctx.stroke();
            }
        }
    }

    // In the topbar's rounded corner over the sidebar, with Style B halo pulse ring and clickable morph.
    Item {
        id: cornerHub
        opacity: root.contentShown
        x: chrome.x + chrome.width - chrome.sideW * 0.5 - width * 0.5
        y: chrome.y + chrome.topH * 0.5 - height * 0.5
        width: root.s(36)
        height: root.s(36)

        Rectangle {
            anchors.centerIn: parent
            width: root.s(34) + railPulse.value * root.s(10)
            height: width
            radius: width * 0.5
            color: "transparent"
            border.width: 1.4
            border.color: Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.35 + railPulse.value * 0.5)
        }

        MorphShape {
            id: cornerShape
            anchors.centerIn: parent
            width: root.s(26)
            height: root.s(26)
            color: root.cAccent
            color2: root.cAccent2
            active: root.visible && root.introContent > 0.95
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                cornerShape.change();
                railPulse.snapAndGo(1.0, 0.0);
                Sounds.playSfx("system/quick_click.wav");
            }
        }
    }

    // Edit module, at the left end of the topbar (spring bounce + accent hover).
    Item {
        id: editButton
        opacity: root.contentShown
        x: chrome.x + (chrome.topH - width) / 2
        y: chrome.y + (chrome.topH - height) / 2
        width: root.s(32); height: width
        Smart.SpringVal { id: edSc; target: editMa.pressed ? 0.86 : (editMa.containsMouse ? 1.08 : 1.0); stiffness: 520; damping: 0.42; eps: 0.001 }
        scale: edSc.value
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: editMa.containsMouse
                ? Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.18)
                : (root.darkMode ? Qt.rgba(1, 1, 1, 0.05) : Qt.rgba(0, 0, 0, 0.06))
            border.width: editMa.containsMouse ? 1 : 0
            border.color: Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.42)
            Behavior on color { ColorAnimation { duration: 150 } }
        }
        Text {
            anchors.centerIn: parent
            text: "󰏫"
            font.family: ThemeBackend.iconFont
            font.pixelSize: root.s(15)
            color: editMa.containsMouse ? root.cAccent : ThemeBackend.subtext0
        }
        MouseArea {
            id: editMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                edSc.kick(1.2);
                Sounds.playSfx("reusables/clickbutton/click.wav");
                root.editModules();
            }
        }
    }

    // The File page toggle, right of the pencil: morphs circle <-> squircle with accent gradient when File mode is ON.
    Item {
        id: folderButton
        opacity: root.contentShown
        x: editButton.x + editButton.width + root.s(6)
        y: editButton.y
        width: root.s(32); height: width
        Smart.SpringVal { id: flSc; target: folderMa.pressed ? 0.86 : (folderMa.containsMouse ? 1.08 : 1.0); stiffness: 520; damping: 0.42; eps: 0.001 }
        Smart.SpringVal { id: flGeoM; target: root.fileMode ? 1.0 : 0.0; stiffness: 420; damping: 0.44; eps: 0.002 }
        scale: flSc.value
        Smart.SmartGeoShape {
            anchors.fill: parent
            fromShape: "circle"
            toShape: "squircle"
            morph: flGeoM.value
            fill: root.fileMode
                ? root.cAccent
                : (folderMa.containsMouse
                    ? Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.18)
                    : (root.darkMode ? Qt.rgba(1, 1, 1, 0.05) : Qt.rgba(0, 0, 0, 0.06)))
            fill2: root.fileMode ? root.cAccent2 : "transparent"
        }
        Text {
            anchors.centerIn: parent
            text: root.fileMode ? "󰝰" : "󰉋"
            font.family: ThemeBackend.iconFont
            font.pixelSize: root.s(15)
            color: root.fileMode ? root.cOnAccent : (folderMa.containsMouse ? root.cAccent : ThemeBackend.subtext0)
        }
        MouseArea {
            id: folderMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                flSc.kick(1.25);
                Sounds.playSfx(root.fileMode ? "reusables/toggle/sfx.wav" : "reusables/switch/sfx.wav");
                root.toggleFile();
            }
        }
    }

    QtObject {
        id: moduleHost
        property bool moduleActive: root.visible
        property bool isCompact: false
        property bool isRightBar: false
        property bool cloudOnly: true
        property var barWindow: ({ s: v => root.s(v), visible: root.visible, isStartupReady: true, isDataReady: true, startupCascadeFinished: true,
                                   screen: typeof masterWindow !== "undefined" ? masterWindow.screen : null })
    }

    // The bar's clock, styled by the Time & Date settings (Control Center → Panel), in the middle of the topbar; display only.
    Loader {
        x: chrome.x + (chrome.width - width) / 2
        y: chrome.y
        width: item ? item.implicitWidth : 0
        height: chrome.topH
        opacity: root.contentShown * (1 - root.fileT)
        active: root.built
        visible: root.fileT < 1
        enabled: false
        source: "../bar/faces/timedate/TimeDateFace.qml"
        onLoaded: item.module = moduleHost
    }

    PanelBreadcrumbs {
        id: breadcrumbs
        panelHost: root
        chromeItem: chrome
        crumbListModel: root.crumbs
        x: folderButton.x + folderButton.width + root.s(10)
        y: chrome.y
        width: Math.max(0, cornerHub.x - root.s(10) - x)
        height: chrome.topH
    }

    // The bar's vertical workspaces, centred in the left strip along the screen frame. Clicks and the wheel
    // switch workspace as they do on the bar, and the panel stays open.
    // The sidebar's two sets, cut at its top and foot: the modules, and on the File page the places.
    // The folder button slides the modules down out while the places come down in behind them, and back up.
    Item {
        id: sideClip
        y: chrome.y + chrome.topH
        width: panel.width
        height: chrome.height - chrome.topH
        clip: true
        Item {
            id: sideInner
            y: -sideClip.y
            width: panel.width
            height: panel.height
            Item {
                id: moduleLayer
                width: parent.width
                height: parent.height
                visible: root.fileT < 1
                transform: Translate { y: root.fileT * sideClip.height }

    // Style B: Illuminated rounded-square capsule behind the active module
    Rectangle {
        id: activeModuleHighlight
        readonly property int cell: PanelLayout.cells.indexOf(root.order[root.page] || "-")
        readonly property Item slot: cell >= 0 && moduleRepeater.count > cell ? moduleRepeater.itemAt(cell) : null
        readonly property real slotY: slot ? moduleColumn.y + slot.y : 0
        visible: slot !== null
        opacity: root.contentShown
        x: moduleColumn.x + root.s(9)
        y: slotY - root.s(5)
        width: moduleColumn.width - root.s(17)
        height: slot ? slot.height + root.s(10) : 0
        radius: Math.min(ThemeBackend.clampedBorderRadius, root.s(14))
        color: Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.22)
        border.width: 1.4
        border.color: root.cAccent
        Behavior on y { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
    }

    // Liquid Glass: a lens slides to the module under the pointer (not the page already in use)
    GlassLens {
        id: moduleLens
        readonly property Item slot: moduleColumn.hoverSlot
        shown: root.contentShown > 0.5
        targetX: moduleColumn.x + root.s(6)
        targetY: slot ? moduleColumn.y + slot.y - root.s(6) : 0
        targetWidth: slot ? moduleColumn.width - root.s(12) : 0
        targetHeight: slot ? slot.height + root.s(12) : 0
        radius: ThemeBackend.clampedBorderRadius
        tintColor: ThemeBackend.surface1
        tintAmount: 0.25
        shadow: 0
        restPress: 0.2
        magnify: root.s(4)
        press: slot && slot.pressed ? 0.8 : 0
    }

    // The bar's modules, showing the same live data; here a click only changes the page.
    Column {
        id: moduleColumn
        property Item hoverSlot: null
        opacity: root.contentShown
        x: chrome.x + chrome.width - chrome.sideW
        y: chrome.y + chrome.topH + root.s(24)
        width: chrome.sideW
        spacing: root.s(8)
        // empty cells share what the modules leave, down to the foot of the sidebar (as in Edit module)
        property var heights: ({})
        // module heights are noted after the layout settles (noting them while it is worked out loops)
        function noteHeight(id, h) {
            if (heights[id] === h) return;
            const next = Object.assign({}, heights); next[id] = h; heights = next;
        }
        readonly property var cellLayout: PanelLayout.cellLayout(chrome.height - chrome.topH - root.s(24) - root.s(12), spacing, heights, root.s(PanelLayout.emptyCell))
        readonly property real emptyH: cellLayout.emptyH
        Repeater {
            id: moduleRepeater
            // the cells chosen in Edit module; an empty one keeps a gap
            model: moduleColumn.cellLayout.count
            Item {
                id: moduleSlot
                required property int index
                readonly property string modelData: PanelLayout.cells[index] || ""
                readonly property bool empty: modelData === ""
                readonly property var info: empty ? ({}) : PanelLayout.modules[modelData]
                readonly property bool starred: !empty && PanelLayout.star === modelData
                width: parent.width
                height: empty ? moduleColumn.emptyH : face.height
                // the starred module: a soft ring and a small star
                Rectangle {
                    visible: moduleSlot.starred
                    anchors.centerIn: parent
                    width: parent.width - root.s(12)
                    height: parent.height + root.s(12)
                    radius: ThemeBackend.clampedBorderRadius
                    color: "transparent"
                    border.width: 1.5
                    border.color: Qt.alpha(ThemeBackend.mauve, 0.55)
                }
                Text {
                    visible: moduleSlot.starred
                    anchors.right: parent.right; anchors.rightMargin: root.s(8)
                    anchors.top: parent.top; anchors.topMargin: -root.s(4)
                    text: "󰓎"
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: root.s(11)
                    color: ThemeBackend.mauve
                }
                // a bar module where there is one (the Launcher button is kept enabled so it is not dimmed;
                // the click still lands on the area above it), else the module's icon
                Loader {
                    id: face
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: root.s(40)
                    height: item ? item.implicitHeight : 0
                    asynchronous: true
                    active: root.built && !moduleSlot.empty
                    enabled: moduleSlot.info.live === true
                    source: moduleSlot.info.face || "SideIconFace.qml"
                    onLoaded: {
                        item.module = moduleHost;
                        if (!moduleSlot.info.face) item.glyph = moduleSlot.info.icon;
                    }
                    onHeightChanged: if (!moduleSlot.empty && height > 0) Qt.callLater(moduleColumn.noteHeight, moduleSlot.modelData, height)
                }
                readonly property bool pressed: slotMa.pressed
                readonly property bool lensWanted: slotHover.hovered && !empty && root.order[root.page] !== modelData
                onLensWantedChanged: {
                    if (lensWanted) moduleColumn.hoverSlot = moduleSlot;
                    else if (moduleColumn.hoverSlot === moduleSlot) moduleColumn.hoverSlot = null;
                }
                Component.onDestruction: if (moduleColumn.hoverSlot === moduleSlot) moduleColumn.hoverSlot = null
                // a HoverHandler, so the bar module below still gets its own hover
                HoverHandler { id: slotHover }
                MouseArea {
                    id: slotMa
                    anchors.fill: parent
                    enabled: !moduleSlot.empty
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.setPage(root.pageOf(moduleSlot.modelData))
                }
            }
        }
    }

            }

            PanelPlacesLayer {
                id: placeLayer
                panelHost: root
                chromeItem: chrome
                sideClipItem: sideClip
                devListModel: root.drives
                pagesHost: host
                width: parent.width
                height: parent.height
            }
        }
        // Style B: Glowing spring vertical pill indicator hugging the left inner edge of the sidebar!
        Rectangle {
            id: lightRailPill
            visible: root.contentShown > 0.05 && (root.fileMode ? placeLayer.activeSlot !== null : activeModuleHighlight.slot !== null)
            opacity: root.contentShown
            x: chrome.x + chrome.width - chrome.sideW + root.s(1.5)
            y: Math.max(root.s(8), Math.min(sideClip.height - height - root.s(8), railY.value - sideClip.y - height * 0.5))
            width: root.s(3)
            height: root.s(26)
            radius: width * 0.5
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: root.cAccent }
                GradientStop { position: 1.0; color: root.cAccent2 }
            }
        }
    }

    PanelSideWheel {
        id: sideWheel
        panelHost: root
        x: chrome.x + chrome.width - chrome.sideW
        y: chrome.y + chrome.topH
        width: chrome.sideW
        height: chrome.height - chrome.topH
    }

    PanelPagesHost {
        id: host
        panelHost: root
        x: chrome.x
        y: chrome.y + chrome.topH + root.s(12)
        width: chrome.width - chrome.sideW - root.s(12)
        height: chrome.height - chrome.topH - root.s(12)
    }
}
