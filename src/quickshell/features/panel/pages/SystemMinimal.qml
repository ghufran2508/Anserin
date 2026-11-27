import QtQuick
import QtQuick.Layouts
import "../../../"
import "../../../ui/expressive"
import "."

// System Monitor Style: Minimal ("minimal") — 1:1 PIXEL-FAITHFUL port of approved ws5 SystemPage.qml!
// Drawn at exact 625 x 537 design coordinates and scaled smoothly into BlankPanel / PanelEditor:
// - Top 26px Header Strip: Pulsing live dot + CPU model + Uptime + Icon-only Power Profile selector (Eco/Bal/Perf)
// - Left Column (344px): Tall 204px 8-Core Automotive Piston Engine (sleeves, combustion glow, connecting rods,
//   crankshaft, piston rings, P1..E4 labels) + Stationary Top Processes (CPU/RAM sort, 4 rows, top-center Vault Handle)
// - Right Column (247px): Whole-Block Vault Shutter -> 3 Uniform Hardware Sections (MEMORY / PROCESSOR / GRAPHICS)
//   each with MiniArc gauge + GPU Static Electricity usage bar (static_bar.frag.qsb), sliding down to reveal Top 8 Processes!
// - Bottom 62px Row: NVMe (12 segmented blocks) | Network (continuous packet streams) | Power (infinite energy current bar)
Item {
    id: wrap

    property var feed: null
    property bool preview: false

    readonly property real sx: width > 0 ? width / 625.0 : 1.0
    readonly property real sy: height > 0 ? height / 537.0 : 1.0

    // Safe readable tint helper for Dark / Light / Liquid Glass
    readonly property bool isLight: ThemeBackend.isLightTheme
    readonly property bool glass: ThemeBackend.liquidGlass
    function readableTint(c) {
        if (!c) return "#81d3dd";
        const lum = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
        if (!isLight && lum < 0.34) return Qt.lighter(c, 1.55);
        if (isLight && lum > 0.68) return Qt.darker(c, 1.45);
        return c;
    }

    readonly property color cAccent:  readableTint(ThemeBackend.mauve)
    readonly property color cAccent2: readableTint(ThemeBackend.sapphire)
    readonly property color cGreen:   readableTint(ThemeBackend.green)
    readonly property color cPeach:   readableTint(ThemeBackend.peach)
    readonly property color cRed:     readableTint(ThemeBackend.red)
    readonly property color cAccentCont: Qt.rgba(cAccent.r, cAccent.g, cAccent.b, isLight ? 0.18 : 0.22)
    readonly property color cCard: glass
        ? Qt.rgba(ThemeBackend.surface0.r, ThemeBackend.surface0.g, ThemeBackend.surface0.b, isLight ? 0.56 : 0.42)
        : ThemeBackend.surface0
    readonly property color cSurf1: ThemeBackend.surface1
    readonly property color cSurf2: ThemeBackend.surface2
    readonly property color cOutline: Qt.rgba(ThemeBackend.surface2.r, ThemeBackend.surface2.g, ThemeBackend.surface2.b, isLight ? 0.55 : 0.52)

    // Real live telemetry from SystemFeed
    readonly property var f: wrap.feed
    readonly property real cpuVal: Math.max(0.02, Math.min(1.0, (f ? f.cpu : 24) / 100.0))
    readonly property real ramVal: Math.max(0.02, Math.min(1.0, (f ? f.ram : 44) / 100.0))
    readonly property real gpuVal: Math.max(0.02, Math.min(1.0, (f ? f.gpuPct : 14) / 100.0))
    readonly property real diskVal: Math.max(0.02, Math.min(1.0, (f ? f.activeDiskPct : 52) / 100.0))
    readonly property int cpuTemp: f ? Math.round(f.temp) : 46
    readonly property real cpuGhz: (f && f.cpuGhz > 0) ? f.cpuGhz : 2.40
    readonly property int gpuTemp: f ? f.gpuTemp : 42
    readonly property int batPct: f ? f.batPct : 100

    readonly property int perfProfile: {
        if (!f) return 1;
        const p = String(f.powerProfile || "").toLowerCase();
        if (p.indexOf("saver") >= 0 || p.indexOf("eco") >= 0) return 0;
        if (p.indexOf("perf") >= 0) return 2;
        return 1;
    }

    property int procSort: 0 // 0 = CPU, 1 = RAM
    property bool procsExpanded: false
    property real doorProg: procsExpanded ? 1.0 : 0.0
    Behavior on doorProg { SpringAnimation { spring: 5.8; damping: 0.62; epsilon: 0.002 } }

    property real animCpu: cpuVal
    property real animRam: ramVal
    property real animGpu: gpuVal
    Behavior on animCpu { SpringAnimation { spring: 5.2; damping: 0.68 } }
    Behavior on animRam { SpringAnimation { spring: 5.2; damping: 0.68 } }
    Behavior on animGpu { SpringAnimation { spring: 5.2; damping: 0.68 } }

    property var coreShown: [0.34, 0.24, 0.42, 0.22, 0.30, 0.19, 0.36, 0.17]
    property real vfxT: 0
    property real netPhaseDown: 0
    property real netPhaseUp: 0

    readonly property var procItems: {
        if (!f) return [];
        const src = (procSort === 1 ? f.topMemProcs : f.topCpuProcs) || [];
        return src.slice(0, 8);
    }

    function parseProcMetric(p) {
        if (!p) return 0.1;
        const s = String(p.val || "0").trim();
        const num = parseFloat(s) || 0;
        if (procSort === 1) {
            if (s.toUpperCase().indexOf("G") >= 0) return Math.min(1.0, (num * 1024) / 2400.0);
            return Math.min(1.0, num / 2400.0);
        }
        return Math.min(1.0, num / 28.0);
    }

    // 60fps Engine Loop (strictly paused when hidden or in static preview!)
    FrameAnimation {
        running: wrap.visible && !wrap.preview
        onTriggered: {
            const dt = Math.min(0.033, Math.max(0.004, frameTime));
            wrap.vfxT += dt;

            // 1. 8-Cylinder Automotive Pistons driven by real per-core CPU
            const s = wrap.coreShown.slice();
            const rawCores = (wrap.f && wrap.f.pCores && wrap.f.pCores.length > 0)
                ? wrap.f.pCores.concat(wrap.f.eCores || [])
                : [];
            for (let i = 0; i < 8; i++) {
                const base = rawCores.length > 0
                    ? Math.max(0.08, Math.min(0.95, Number(rawCores[i % rawCores.length] || 0) / 100.0))
                    : Math.max(0.08, Math.min(0.95, wrap.cpuVal + Math.sin(i * 1.4) * 0.10));
                const rpm = 3.2 + base * 7.5;
                const strokeOsc = Math.sin(wrap.vfxT * rpm + i * 1.15) * (0.05 + base * 0.08);
                const goal = Math.max(0.06, Math.min(0.96, base + strokeOsc));
                s[i] += (goal - s[i]) * Math.min(1.0, dt * 11.0);
            }
            wrap.coreShown = s;
            pistonsCanvas.requestPaint();

            // 2. Seamless Continuous Network Packet Phase + Infinite Power Current Wave
            wrap.netPhaseDown = (wrap.netPhaseDown + dt * 0.36) % 1.0;
            wrap.netPhaseUp   = (wrap.netPhaseUp   + dt * 0.24) % 1.0;
            netCanvas.requestPaint();
            batWaveCanvas.requestPaint();
        }
    }

    // Exact 625 x 537 Design Canvas scaled cleanly into BlankPanel / PanelEditor
    Rectangle {
        id: root
        width: 625
        height: 537
        transform: Scale { xScale: wrap.sx; yScale: wrap.sy }
        radius: Math.min(ThemeBackend.clampedBorderRadius, 22)
        color: wrap.glass ? "transparent" : ThemeBackend.base
        clip: true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 9

            // ── 1. Compact 26px Header Strip ──
            RowLayout {
                Layout.fillWidth: true; Layout.fillHeight: false
                Layout.preferredHeight: 26; Layout.maximumHeight: 26
                spacing: 8

                Rectangle { width: 7; height: 7; radius: 3.5; color: wrap.cGreen; opacity: 0.65 + 0.35 * Math.sin(wrap.vfxT * 3.0) }
                Text {
                    text: (wrap.f && wrap.f.cpuSubShort && wrap.f.cpuSubShort !== "—") ? wrap.f.cpuSubShort : "System Monitor"
                    font.family: ThemeBackend.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold; color: ThemeBackend.text
                }
                Text {
                    text: (wrap.f && wrap.f.uptimeText) ? ("·  Up " + wrap.f.uptimeText) : ""
                    font.family: ThemeBackend.fontFamily; font.pixelSize: 11; color: ThemeBackend.subtext1
                }

                Item { Layout.fillWidth: true }

                // Icon-only Power Profile Switcher (󰌪 Eco · 󰾅 Balanced · 󱐋 Performance)
                Rectangle {
                    height: 26; width: 108; radius: 13
                    color: wrap.cCard
                    border.width: 1; border.color: wrap.cOutline

                    Rectangle {
                        y: 2; width: (parent.width - 4) / 3; height: parent.height - 4; radius: 11
                        x: 2 + wrap.perfProfile * width
                        Behavior on x { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                        color: wrap.perfProfile === 2
                            ? Qt.rgba(wrap.cPeach.r, wrap.cPeach.g, wrap.cPeach.b, 0.28)
                            : (wrap.perfProfile === 0 ? Qt.rgba(wrap.cGreen.r, wrap.cGreen.g, wrap.cGreen.b, 0.24) : wrap.cAccentCont)
                    }

                    Row {
                        anchors.fill: parent; anchors.margins: 2
                        Repeater {
                            model: [
                                { ic: "󰌪", col: wrap.cGreen  },
                                { ic: "󰾅", col: wrap.cAccent },
                                { ic: "󱐋", col: wrap.cPeach  }
                            ]
                            Item {
                                required property var modelData
                                required property int index
                                width: parent.width / 3; height: parent.height
                                Text {
                                    anchors.centerIn: parent; text: modelData.ic
                                    font.family: ThemeBackend.iconFont; font.pixelSize: 13
                                    color: wrap.perfProfile === index ? modelData.col : ThemeBackend.subtext1
                                }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Sounds.playSfx("reusables/clickbutton/click.wav", 0.7);
                                        if (wrap.f) wrap.f.setPowerProfile(index);
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ── 2. MAIN SPLIT STAGE (Left 344px | Right 247px) ──
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                // ═══════════════════════════════════════════════════
                // LEFT COLUMN (Exact 344px)
                // ═══════════════════════════════════════════════════
                ColumnLayout {
                    Layout.fillWidth: false
                    Layout.preferredWidth: 344
                    Layout.minimumWidth: 344
                    Layout.maximumWidth: 344
                    Layout.fillHeight: true
                    spacing: 9

                    // Top-Left (204px): 8-CORE PISTON ENGINE (Exact 1:1 Automotive Canvas!)
                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: false
                        Layout.preferredHeight: 204; Layout.maximumHeight: 204
                        radius: 20
                        color: wrap.cCard
                        border.width: 1; border.color: wrap.cOutline

                        ColumnLayout {
                            anchors.fill: parent; anchors.margins: 14; spacing: 8

                            RowLayout {
                                Layout.fillWidth: true; Layout.fillHeight: false; spacing: 8
                                Column {
                                    spacing: 0
                                    Text { text: "8-CORE PISTON ENGINE"; font.family: ThemeBackend.fontFamily; font.pixelSize: 8; font.weight: Font.Bold; color: ThemeBackend.subtext1 }
                                    Row {
                                        spacing: 8
                                        Text { id: cpuBig; text: Math.round(wrap.animCpu * 100) + "%"; font.family: ThemeBackend.fontFamily; font.pixelSize: 24; font.weight: Font.Bold; color: ThemeBackend.text }
                                        Text { anchors.baseline: cpuBig.baseline; text: wrap.cpuGhz.toFixed(2) + " GHz"; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; color: wrap.cAccent }
                                    }
                                }
                                Item { Layout.fillWidth: true }
                                Rectangle {
                                    height: 22; width: tmpRow.implicitWidth + 14; radius: 11
                                    color: Qt.rgba((wrap.cpuTemp > 65 ? wrap.cRed : wrap.cAccent).r, (wrap.cpuTemp > 65 ? wrap.cRed : wrap.cAccent).g, (wrap.cpuTemp > 65 ? wrap.cRed : wrap.cAccent).b, 0.16)
                                    Row {
                                        id: tmpRow; anchors.centerIn: parent; spacing: 4
                                        Text { text: "󰔏"; font.family: ThemeBackend.iconFont; font.pixelSize: 11; color: wrap.cpuTemp > 65 ? wrap.cRed : wrap.cAccent }
                                        Text { text: wrap.cpuTemp + "°C"; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: wrap.cpuTemp > 65 ? wrap.cRed : ThemeBackend.text }
                                    }
                                }
                            }

                            Canvas {
                                id: pistonsCanvas
                                Layout.fillWidth: true; Layout.fillHeight: true
                                onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
                                onPaint: {
                                    const ctx = getContext("2d");
                                    ctx.clearRect(0, 0, width, height);
                                    if (width <= 8 || height <= 8) return;
                                    const n = 8, gap = 7;
                                    const cylW = (width - gap * (n - 1)) / n;
                                    const cylTop = 4, cylH = height - 14, crankY = cylTop + cylH + 4;

                                    // Crankshaft rail
                                    ctx.strokeStyle = Qt.rgba(wrap.cOutline.r, wrap.cOutline.g, wrap.cOutline.b, 0.6); ctx.lineWidth = 1.6;
                                    ctx.beginPath(); ctx.moveTo(4, crankY); ctx.lineTo(width - 4, crankY); ctx.stroke();

                                    for (let i = 0; i < n; i++) {
                                        const x = i * (cylW + gap), cx = x + cylW * 0.5, v = wrap.coreShown[i];
                                        const hotCol = v > 0.72 ? wrap.cRed : (v > 0.50 ? wrap.cPeach : wrap.cAccent);

                                        // Cylinder sleeve
                                        ctx.fillStyle = Qt.rgba(ThemeBackend.crust.r, ThemeBackend.crust.g, ThemeBackend.crust.b, wrap.isLight ? 0.32 : 0.74);
                                        ctx.strokeStyle = Qt.rgba(wrap.cOutline.r, wrap.cOutline.g, wrap.cOutline.b, 0.8); ctx.lineWidth = 1;
                                        ctx.beginPath(); ctx.roundedRect(x, cylTop, cylW, cylH, 6, 6); ctx.fill(); ctx.stroke();

                                        // Top spark/injector nozzle
                                        ctx.fillStyle = Qt.rgba(hotCol.r, hotCol.g, hotCol.b, 0.75);
                                        ctx.fillRect(cx - 4.5, cylTop - 2, 9, 3);

                                        const pH = 18, travel = cylH - pH - 10;
                                        const pY = cylTop + 5 + (1.0 - v) * travel;

                                        // Illuminated combustion chamber above piston head
                                        const chamberH = Math.max(4, pY - cylTop);
                                        const cGrad = ctx.createLinearGradient(0, cylTop, 0, pY);
                                        cGrad.addColorStop(0.0, Qt.rgba(hotCol.r, hotCol.g, hotCol.b, 0.22 + v * 0.58));
                                        cGrad.addColorStop(1.0, Qt.rgba(hotCol.r, hotCol.g, hotCol.b, 0.06 + v * 0.26));
                                        ctx.fillStyle = cGrad;
                                        ctx.beginPath(); ctx.roundedRect(x + 1.5, cylTop + 1.5, cylW - 3, chamberH, 4, 4); ctx.fill();

                                        // Connecting rod + animated crank journal
                                        const crankOff = Math.sin(wrap.vfxT * (3.2 + v * 7.5) + i * 1.15) * 4.0;
                                        ctx.strokeStyle = Qt.rgba(ThemeBackend.subtext0.r, ThemeBackend.subtext0.g, ThemeBackend.subtext0.b, 0.70); ctx.lineWidth = 2.8; ctx.lineCap = "round";
                                        ctx.beginPath(); ctx.moveTo(cx, pY + pH * 0.68); ctx.lineTo(cx + crankOff, crankY); ctx.stroke();

                                        ctx.fillStyle = wrap.cSurf2; ctx.strokeStyle = Qt.rgba(hotCol.r, hotCol.g, hotCol.b, 0.80); ctx.lineWidth = 1.2;
                                        ctx.beginPath(); ctx.arc(cx + crankOff, crankY, 2.8, 0, Math.PI * 2); ctx.fill(); ctx.stroke();

                                        // Metallic piston head
                                        const pGrad = ctx.createLinearGradient(x + 2, 0, x + cylW - 2, 0);
                                        pGrad.addColorStop(0.0, wrap.cSurf2); pGrad.addColorStop(0.45, hotCol); pGrad.addColorStop(1.0, wrap.cSurf2);
                                        ctx.fillStyle = pGrad;
                                        ctx.beginPath(); ctx.roundedRect(x + 2, pY, cylW - 4, pH, 3.5, 3.5); ctx.fill();

                                        // Twin compression rings
                                        ctx.fillStyle = Qt.rgba(ThemeBackend.base.r, ThemeBackend.base.g, ThemeBackend.base.b, 0.72);
                                        ctx.fillRect(x + 2.5, pY + 4.0, cylW - 5, 1.4);
                                        ctx.fillRect(x + 2.5, pY + 7.5, cylW - 5, 1.4);

                                        // Wrist pin
                                        ctx.fillStyle = ThemeBackend.base;
                                        ctx.beginPath(); ctx.arc(cx, pY + 13.0, 2.3, 0, Math.PI * 2); ctx.fill();
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true; Layout.fillHeight: false; Layout.preferredHeight: 11; Layout.maximumHeight: 11; spacing: 7
                                Repeater {
                                    model: ["P1", "P2", "P3", "P4", "E1", "E2", "E3", "E4"]
                                    Text { required property string modelData; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: modelData; font.family: ThemeBackend.fontFamily; font.pixelSize: 8; font.weight: Font.Medium; color: ThemeBackend.subtext1 }
                                }
                            }
                        }
                    }

                    // Bottom-Left: Stationary Top Processes Card (top handle toggles right Vault Shutter!)
                    Rectangle {
                        id: leftSlot
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 20
                        color: wrap.cCard
                        border.width: 1; border.color: wrap.cOutline
                        clip: true

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.bottomMargin: 10; anchors.topMargin: 20
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true; Layout.fillHeight: false
                                Text { text: "Top Processes"; font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: Font.Bold; color: ThemeBackend.text }
                                Item { Layout.fillWidth: true }

                                Rectangle {
                                    height: 20; width: 78; radius: 10; color: wrap.cSurf1
                                    Rectangle {
                                        y: 2; width: 37; height: 16; radius: 8
                                        x: 2 + wrap.procSort * 37
                                        Behavior on x { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                                        color: wrap.cAccentCont
                                    }
                                    Row {
                                        anchors.fill: parent; anchors.margins: 2
                                        Repeater {
                                            model: ["CPU", "RAM"]
                                            Item {
                                                required property string modelData; required property int index
                                                width: 37; height: 16
                                                Text { anchors.centerIn: parent; text: modelData; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: wrap.procSort === index ? wrap.cAccent : ThemeBackend.subtext1 }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (wrap.procSort !== index) { Sounds.playSfx("reusables/draggable/tick.wav", 0.55); wrap.procSort = index; } } }
                                            }
                                        }
                                    }
                                }
                            }

                            Item {
                                id: leftProcHost
                                Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                                readonly property real rowGap: 5
                                readonly property real rowH: Math.max(22, (height - rowGap * 3) / 4)

                                Repeater {
                                    model: Math.min(4, wrap.procItems.length)
                                    Rectangle {
                                        id: lpRow
                                        required property int index
                                        readonly property var itemData: wrap.procItems[index]
                                        readonly property real targetFrac: wrap.parseProcMetric(itemData)

                                        x: 0; width: leftProcHost.width; height: leftProcHost.rowH
                                        y: index * (leftProcHost.rowH + leftProcHost.rowGap)
                                        radius: 9; color: Qt.rgba(wrap.cSurf1.r, wrap.cSurf1.g, wrap.cSurf1.b, 0.50); clip: true

                                        Rectangle {
                                            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                            width: parent.width * lpRow.targetFrac
                                            Behavior on width { SpringAnimation { spring: 6.5; damping: 0.58 } }
                                            radius: 9
                                            color: Qt.rgba((lpRow.index === 0 ? wrap.cAccent : wrap.cAccent2).r, (lpRow.index === 0 ? wrap.cAccent : wrap.cAccent2).g, (lpRow.index === 0 ? wrap.cAccent : wrap.cAccent2).b, wrap.isLight ? 0.22 : 0.16)
                                        }

                                        RowLayout {
                                            anchors.fill: parent; anchors.leftMargin: 9; anchors.rightMargin: 9; spacing: 7
                                            Rectangle { width: 5; height: 5; radius: 2.5; color: lpRow.index === 0 ? wrap.cAccent : wrap.cAccent2 }
                                            Text { text: lpRow.itemData ? (lpRow.itemData.name || "process") : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: lpRow.index === 0 ? Font.Bold : Font.Medium; color: ThemeBackend.text; Layout.fillWidth: true; elide: Text.ElideRight }
                                            Text { text: lpRow.itemData && lpRow.itemData.threads ? (lpRow.itemData.threads + "t") : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; color: ThemeBackend.subtext1 }
                                            Text { text: lpRow.itemData ? (lpRow.itemData.val || "—") : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: wrap.procSort === 0 ? wrap.cAccent : wrap.cAccent2; Layout.preferredWidth: 44; horizontalAlignment: Text.AlignRight }
                                        }
                                    }
                                }
                            }
                        }

                        // Top-Center Vault Shutter Handle Bar
                        Item {
                            x: 0; y: 3; width: parent.width; height: 16; z: 30
                            Rectangle {
                                anchors.centerIn: parent
                                width: leftHandleMa.containsMouse ? 58 : 42; height: 4; radius: 2
                                Behavior on width { SpringAnimation { spring: 10; damping: 0.5 } }
                                color: wrap.procsExpanded || leftHandleMa.containsMouse ? wrap.cAccent : Qt.rgba(ThemeBackend.subtext1.r, ThemeBackend.subtext1.g, ThemeBackend.subtext1.b, 0.50)
                            }
                            MouseArea {
                                id: leftHandleMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { Sounds.playSfx("reusables/switch/sfx.wav", 0.65); wrap.procsExpanded = !wrap.procsExpanded; }
                            }
                        }
                    }
                }

                // ═══════════════════════════════════════════════════
                // RIGHT COLUMN (247px) — WHOLE-BLOCK VAULT SHUTTER!
                // ═══════════════════════════════════════════════════
                Item {
                    id: rightSlot
                    Layout.fillWidth: true
                    Layout.preferredWidth: 247
                    Layout.minimumWidth: 220
                    Layout.fillHeight: true
                    clip: true

                    // INNER CARD (z: 0): TOP 8 PROCESSES — zooms out cleanly when shutter drops
                    Rectangle {
                        anchors.fill: parent
                        z: 0
                        radius: 20
                        color: wrap.cCard
                        border.width: 1; border.color: wrap.cOutline
                        scale: 0.84 + 0.16 * wrap.doorProg
                        opacity: Math.min(1.0, wrap.doorProg * 1.35)
                        visible: wrap.doorProg > 0.01

                        ColumnLayout {
                            anchors.fill: parent; anchors.margins: 12; spacing: 8

                            RowLayout {
                                Layout.fillWidth: true; Layout.fillHeight: false; spacing: 6
                                Text { text: "Top 8 Processes"; font.family: ThemeBackend.fontFamily; font.pixelSize: 12; font.weight: Font.Bold; color: ThemeBackend.text }
                                Item { Layout.fillWidth: true }
                                Rectangle {
                                    width: 20; height: 20; radius: 10; color: wrap.cSurf1
                                    Text { anchors.centerIn: parent; text: "✕"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: ThemeBackend.subtext0 }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Sounds.playSfx("reusables/clickbutton/click.wav", 0.65); wrap.procsExpanded = false; } }
                                }
                            }

                            Item {
                                id: rightProcHost
                                Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                                readonly property real rowGap: 5
                                readonly property real rowH: Math.max(24, (height - rowGap * 7) / 8)

                                Repeater {
                                    model: wrap.procItems.length
                                    Rectangle {
                                        id: rpRow
                                        required property int index
                                        readonly property var itemData: wrap.procItems[index]
                                        readonly property real targetFrac: wrap.parseProcMetric(itemData)

                                        x: 0; width: rightProcHost.width; height: rightProcHost.rowH
                                        y: index * (rightProcHost.rowH + rightProcHost.rowGap)
                                        radius: 9; color: Qt.rgba(wrap.cSurf1.r, wrap.cSurf1.g, wrap.cSurf1.b, 0.48); clip: true

                                        Rectangle {
                                            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                            width: parent.width * rpRow.targetFrac
                                            Behavior on width { SpringAnimation { spring: 6.5; damping: 0.58 } }
                                            radius: 9
                                            color: Qt.rgba((rpRow.index === 0 ? wrap.cAccent : wrap.cAccent2).r, (rpRow.index === 0 ? wrap.cAccent : wrap.cAccent2).g, (rpRow.index === 0 ? wrap.cAccent : wrap.cAccent2).b, wrap.isLight ? 0.22 : 0.16)
                                        }

                                        RowLayout {
                                            anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 6
                                            Text { text: "#" + (rpRow.index + 1); font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: rpRow.index === 0 ? wrap.cAccent : ThemeBackend.subtext1; Layout.preferredWidth: 15 }
                                            Text { text: rpRow.itemData ? (rpRow.itemData.name || "process") : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: rpRow.index === 0 ? Font.Bold : Font.Medium; color: ThemeBackend.text; Layout.fillWidth: true; elide: Text.ElideRight }
                                            Text { text: rpRow.itemData ? (rpRow.itemData.val || "—") : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: wrap.procSort === 0 ? wrap.cAccent : wrap.cAccent2 }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // FRONT WHOLE CARD (z: 10): 3 Uniform Hardware Sections (MEMORY / PROCESSOR / GRAPHICS)
                    Rectangle {
                        x: 0
                        y: wrap.doorProg * rightSlot.height
                        width: rightSlot.width
                        height: rightSlot.height
                        z: 10
                        radius: 20
                        color: wrap.cCard
                        border.width: 1; border.color: wrap.cOutline
                        visible: wrap.doorProg < 0.995
                        clip: true

                        ColumnLayout {
                            id: hwCol
                            anchors.fill: parent; anchors.margins: 13; spacing: 8

                            readonly property color cpuTint: wrap.perfProfile === 2 ? wrap.cPeach : (wrap.perfProfile === 0 ? wrap.cGreen : wrap.cAccent)
                            readonly property real sparkLevel: wrap.perfProfile === 2 ? 1.15 : (wrap.perfProfile === 0 ? 0.50 : 0.82)

                            // ── 1. MEMORY Section ──
                            ColumnLayout {
                                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 5
                                RowLayout {
                                    Layout.fillWidth: true; Layout.fillHeight: false; spacing: 10
                                    SystemMiniArc { frac: wrap.ramVal; col: wrap.cAccent2 }
                                    ColumnLayout {
                                        Layout.fillWidth: true; spacing: 1
                                        Text { text: "MEMORY"; font.family: ThemeBackend.fontFamily; font.pixelSize: 8; font.weight: Font.Bold; color: ThemeBackend.subtext1 }
                                        Text { text: wrap.f ? wrap.f.ramSub : "—"; font.family: ThemeBackend.fontFamily; font.pixelSize: 13; font.weight: Font.Bold; color: ThemeBackend.text; elide: Text.ElideRight; Layout.fillWidth: true }
                                        Text { text: wrap.f ? wrap.f.ramFreeText : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; color: ThemeBackend.subtext0 }
                                    }
                                }
                                ShaderEffect {
                                    Layout.fillWidth: true; Layout.fillHeight: false; Layout.preferredHeight: 16; Layout.maximumHeight: 16
                                    visible: wrap.visible && wrap.doorProg < 0.98
                                    property color accentColor: wrap.cAccent2
                                    property color trackColor: wrap.cSurf1
                                    property vector2d itemSize: Qt.vector2d(Math.max(1, width), Math.max(1, height))
                                    property real time: wrap.vfxT
                                    property real fillFrac: wrap.animRam
                                    property real intensity: hwCol.sparkLevel
                                    property real lightMode: wrap.isLight ? 1.0 : 0.0
                                    fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/vfx/static_bar.frag.qsb"
                                }
                                RowLayout {
                                    Layout.fillWidth: true; Layout.fillHeight: false
                                    Text { text: wrap.f ? ("Used " + wrap.f.ramUsedGb.toFixed(1) + "G") : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; color: wrap.cAccent2 }
                                    Item { Layout.fillWidth: true }
                                    Text { text: wrap.f ? (wrap.f.ramTotalGb.toFixed(1) + "G Total") : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; color: ThemeBackend.subtext1 }
                                }
                            }

                            Rectangle { Layout.fillWidth: true; height: 1; color: wrap.cOutline }

                            // ── 2. PROCESSOR Section ──
                            ColumnLayout {
                                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 5
                                RowLayout {
                                    Layout.fillWidth: true; Layout.fillHeight: false; spacing: 10
                                    SystemMiniArc { frac: wrap.cpuVal; col: hwCol.cpuTint }
                                    ColumnLayout {
                                        Layout.fillWidth: true; spacing: 1
                                        Text { text: "PROCESSOR"; font.family: ThemeBackend.fontFamily; font.pixelSize: 8; font.weight: Font.Bold; color: ThemeBackend.subtext1 }
                                        Text { text: (wrap.f && wrap.f.cpuSubShort && wrap.f.cpuSubShort !== "—") ? wrap.f.cpuSubShort : ("CPU · " + wrap.cpuGhz.toFixed(2) + " GHz"); font.family: ThemeBackend.fontFamily; font.pixelSize: 13; font.weight: Font.Bold; color: ThemeBackend.text; elide: Text.ElideRight; Layout.fillWidth: true }
                                        Text { text: wrap.cpuGhz.toFixed(2) + " GHz · " + wrap.cpuTemp + "°C"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; color: ThemeBackend.subtext0 }
                                    }
                                }
                                ShaderEffect {
                                    Layout.fillWidth: true; Layout.fillHeight: false; Layout.preferredHeight: 16; Layout.maximumHeight: 16
                                    visible: wrap.visible && wrap.doorProg < 0.98
                                    property color accentColor: hwCol.cpuTint
                                    property color trackColor: wrap.cSurf1
                                    property vector2d itemSize: Qt.vector2d(Math.max(1, width), Math.max(1, height))
                                    property real time: wrap.vfxT + 1.9
                                    property real fillFrac: wrap.animCpu
                                    property real intensity: hwCol.sparkLevel
                                    property real lightMode: wrap.isLight ? 1.0 : 0.0
                                    fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/vfx/static_bar.frag.qsb"
                                }
                                RowLayout {
                                    Layout.fillWidth: true; Layout.fillHeight: false; spacing: 4
                                    Text { text: wrap.perfProfile === 2 ? "󱐋" : (wrap.perfProfile === 0 ? "󰌪" : "󰾅"); font.family: ThemeBackend.iconFont; font.pixelSize: 11; color: hwCol.cpuTint }
                                    Text { text: wrap.cpuGhz.toFixed(2) + " GHz"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; color: ThemeBackend.subtext1 }
                                    Item { Layout.fillWidth: true }
                                    Text { text: wrap.cpuTemp + "°C"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: ThemeBackend.subtext0 }
                                }
                            }

                            Rectangle { Layout.fillWidth: true; height: 1; color: wrap.cOutline }

                            // ── 3. GRAPHICS Section ──
                            ColumnLayout {
                                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 5
                                RowLayout {
                                    Layout.fillWidth: true; Layout.fillHeight: false; spacing: 10
                                    SystemMiniArc { frac: wrap.gpuVal; col: wrap.cGreen }
                                    ColumnLayout {
                                        Layout.fillWidth: true; spacing: 1
                                        Text { text: "GRAPHICS"; font.family: ThemeBackend.fontFamily; font.pixelSize: 8; font.weight: Font.Bold; color: ThemeBackend.subtext1 }
                                        Text { text: wrap.f ? wrap.f.gpuName : "GPU"; font.family: ThemeBackend.fontFamily; font.pixelSize: 13; font.weight: Font.Bold; color: ThemeBackend.text; elide: Text.ElideRight; Layout.fillWidth: true }
                                        Text { text: (wrap.f ? wrap.f.vramText : "Shared") + " · " + wrap.gpuTemp + "°C"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; color: ThemeBackend.subtext0; elide: Text.ElideRight; Layout.fillWidth: true }
                                    }
                                }
                                ShaderEffect {
                                    Layout.fillWidth: true; Layout.fillHeight: false; Layout.preferredHeight: 16; Layout.maximumHeight: 16
                                    visible: wrap.visible && wrap.doorProg < 0.98
                                    property color accentColor: wrap.cGreen
                                    property color trackColor: wrap.cSurf1
                                    property vector2d itemSize: Qt.vector2d(Math.max(1, width), Math.max(1, height))
                                    property real time: wrap.vfxT + 3.7
                                    property real fillFrac: wrap.animGpu
                                    property real intensity: hwCol.sparkLevel
                                    property real lightMode: wrap.isLight ? 1.0 : 0.0
                                    fragmentShader: "file://" + Caching.anserinDir + "/assets/shaders/vfx/static_bar.frag.qsb"
                                }
                                RowLayout {
                                    Layout.fillWidth: true; Layout.fillHeight: false
                                    Text { text: "Wayland DRM"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; color: ThemeBackend.subtext1 }
                                    Item { Layout.fillWidth: true }
                                    Text { text: wrap.gpuTemp + "°C"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: wrap.cGreen }
                                }
                            }
                        }
                    }
                }
            }

            // ── 3. BOTTOM 62px ROW: NVMe (12 LEDs) | Network Packet Stream | Seamless Power Wave ──
            RowLayout {
                Layout.fillWidth: true; Layout.fillHeight: false
                Layout.preferredHeight: 62; Layout.minimumHeight: 62; Layout.maximumHeight: 62
                spacing: 10

                // Storage / NVMe (12 Segmented LEDs)
                Rectangle {
                    Layout.fillWidth: true; Layout.fillHeight: true; radius: 16
                    color: wrap.cCard; border.width: 1; border.color: wrap.cOutline
                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: 10; spacing: 6
                        RowLayout {
                            Layout.fillWidth: true; Layout.fillHeight: false; spacing: 5
                            Text { text: "󰋊"; font.family: ThemeBackend.iconFont; font.pixelSize: 12; color: wrap.cPeach }
                            Text { text: wrap.f ? (wrap.f.diskMount === "/" ? "Disk" : wrap.f.diskMount) : "Disk"; font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: Font.DemiBold; color: ThemeBackend.text }
                            Rectangle { width: 5; height: 5; radius: 2.5; color: wrap.cPeach; opacity: 0.25 + 0.75 * Math.pow(Math.abs(Math.sin(wrap.vfxT * 4.2)), 3) }
                            Item { Layout.fillWidth: true }
                            Text { text: wrap.f ? wrap.f.diskSub : "—"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: wrap.cPeach }
                        }
                        RowLayout {
                            Layout.fillWidth: true; Layout.fillHeight: false; Layout.preferredHeight: 9; Layout.maximumHeight: 9; spacing: 3
                            Repeater {
                                model: 12
                                Rectangle {
                                    required property int index
                                    readonly property bool lit: index < Math.round(wrap.diskVal * 12)
                                    Layout.fillWidth: true; Layout.fillHeight: true; radius: 2.5
                                    color: lit ? wrap.cPeach : wrap.cSurf1
                                    opacity: lit ? (index === Math.round(wrap.diskVal * 12) - 1 ? (0.65 + 0.35 * Math.sin(wrap.vfxT * 4.5)) : 0.92) : 0.75
                                }
                            }
                        }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (wrap.f && wrap.f.diskCount > 1) { Sounds.playSfx("reusables/clickbutton/click.wav", 0.6); wrap.f.cycleDisk(); } }
                }

                // Network (Dual Continuous Packet Stream)
                Rectangle {
                    Layout.fillWidth: true; Layout.fillHeight: true; radius: 16
                    color: wrap.cCard; border.width: 1; border.color: wrap.cOutline
                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: 10; spacing: 4
                        RowLayout {
                            Layout.fillWidth: true; Layout.fillHeight: false; spacing: 4
                            Text { text: "󰇚"; font.family: ThemeBackend.iconFont; font.pixelSize: 11; color: wrap.cAccent }
                            Text { text: wrap.f ? wrap.f.netDownText : "0 B/s"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: wrap.cAccent; elide: Text.ElideRight }
                            Item { Layout.fillWidth: true }
                            Text { text: "󰕒"; font.family: ThemeBackend.iconFont; font.pixelSize: 11; color: wrap.cAccent2 }
                            Text { text: wrap.f ? wrap.f.netUpText : "0 B/s"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.DemiBold; color: wrap.cAccent2; elide: Text.ElideRight }
                        }
                        Canvas {
                            id: netCanvas
                            Layout.fillWidth: true; Layout.fillHeight: true
                            onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
                            onPaint: {
                                const ctx = getContext("2d");
                                ctx.clearRect(0, 0, width, height);
                                const y1 = height * 0.28, y2 = height * 0.76;
                                ctx.strokeStyle = Qt.rgba(wrap.cOutline.r, wrap.cOutline.g, wrap.cOutline.b, 0.55); ctx.lineWidth = 1.4;
                                ctx.beginPath(); ctx.moveTo(2, y1); ctx.lineTo(width - 2, y1); ctx.moveTo(2, y2); ctx.lineTo(width - 2, y2); ctx.stroke();

                                for (let i = 0; i < 4; i++) {
                                    const px = ((wrap.netPhaseDown + i * 0.25) % 1.0) * (width + 16) - 8;
                                    ctx.fillStyle = wrap.cAccent;
                                    ctx.beginPath(); ctx.roundedRect(px - 6, y1 - 2, 12, 4, 2, 2); ctx.fill();
                                }
                                for (let i = 0; i < 3; i++) {
                                    const px = (1.0 - ((wrap.netPhaseUp + i * 0.333) % 1.0)) * (width + 14) - 7;
                                    ctx.fillStyle = wrap.cAccent2;
                                    ctx.beginPath(); ctx.roundedRect(px - 5, y2 - 2, 10, 4, 2, 2); ctx.fill();
                                }
                            }
                        }
                    }
                }

                // Power (Seamless Infinite Sinusoidal Energy Current Bar)
                Rectangle {
                    Layout.fillWidth: true; Layout.fillHeight: true; radius: 16
                    color: wrap.cCard; border.width: 1; border.color: wrap.cOutline
                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: 10; spacing: 6
                        RowLayout {
                            Layout.fillWidth: true; Layout.fillHeight: false; spacing: 4
                            Text { text: (wrap.f && wrap.f.charging) ? "󱐋" : "󰁹"; font.family: ThemeBackend.iconFont; font.pixelSize: 12; color: wrap.cGreen; scale: 0.92 + 0.14 * Math.sin(wrap.vfxT * 3.5) }
                            Text { text: wrap.batPct + "%"; font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: Font.Bold; color: ThemeBackend.text }
                            Item { Layout.fillWidth: true }
                            Text { text: (wrap.f && wrap.f.powerWatts && wrap.f.powerWatts !== "—") ? (wrap.f.powerWatts + "W") : (wrap.f ? wrap.f.batState : "AC"); font.family: ThemeBackend.fontFamily; font.pixelSize: 9; color: wrap.cGreen; elide: Text.ElideRight }
                        }
                        Canvas {
                            id: batWaveCanvas
                            Layout.fillWidth: true; Layout.fillHeight: false
                            Layout.preferredHeight: 9; Layout.maximumHeight: 9
                            onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
                            onPaint: {
                                const ctx = getContext("2d");
                                ctx.clearRect(0, 0, width, height);
                                ctx.fillStyle = wrap.cSurf1;
                                ctx.beginPath(); ctx.roundedRect(0, 0, width, height, 4.5, 4.5); ctx.fill();

                                const fillW = Math.max(8, width * (wrap.batPct / 100.0));
                                ctx.save();
                                ctx.beginPath(); ctx.roundedRect(0, 0, fillW, height, 4.5, 4.5); ctx.clip();
                                ctx.fillStyle = wrap.cGreen;
                                ctx.fillRect(0, 0, fillW, height);

                                for (let x = 0; x < fillW; x += 3) {
                                    const wv = 0.5 + 0.5 * Math.sin(x * 0.14 - wrap.vfxT * 5.2);
                                    ctx.fillStyle = Qt.rgba(1, 1, 1, wv * 0.28);
                                    ctx.fillRect(x, 0, 3, height);
                                }
                                ctx.restore();
                            }
                        }
                    }
                }
            }
        }
    }
}
