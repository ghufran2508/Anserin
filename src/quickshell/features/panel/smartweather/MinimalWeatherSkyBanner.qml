import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../../../"

// Minimal Weather Page 0 Scenic Banner — 1:1 faithful ws5 Mountain + 2-Tier Pine Forest + SmartSkyBlur GPU Shader
// WITH 100% CONTINUOUS 24-hour Day <-> Night twilight cross-fade (ZERO abrupt cut at 06:00 or 18:00!).
Rectangle {
    id: banner

    property real hour: 12.0
    property real temperature: 0
    property string unitSym: "°"
    property real feelsLike: 0
    property int humidity: 0
    property real windSpeed: 0
    property string windUnit: "m/s"
    property string dayShortName: "Fri"
    property string monthYearLabel: "Nov 2026"
    property int dayNumber: 1
    property string subNote: ""
    property bool active: true

    readonly property real normH: ((hour % 24) + 24) % 24
    readonly property real sunAngle: ((normH - 6.0) / 24.0) * Math.PI * 2.0
    readonly property real moonAngle: sunAngle + Math.PI

    function clamp01(v) { return Math.max(0.0, Math.min(1.0, v)); }
    function smoothstep(e0, e1, x) {
        const t = clamp01((x - e0) / (e1 - e0));
        return t * t * (3.0 - 2.0 * t);
    }
    function lerpColor(c1, c2, t) {
        const f = clamp01(t);
        return Qt.rgba(c1.r + (c2.r - c1.r) * f, c1.g + (c2.g - c1.g) * f, c1.b + (c2.b - c1.b) * f, c1.a + (c2.a - c1.a) * f);
    }

    // Continuous smooth elevation & twilight curves (ZERO jump at 06:00 or 18:00!)
    readonly property real sunSin: Math.sin(sunAngle)
    readonly property real moonSin: Math.sin(moonAngle)
    readonly property real sunVis: smoothstep(-0.22, 0.14, sunSin)
    readonly property real moonVis: smoothstep(-0.22, 0.14, moonSin)
    readonly property real daylight: smoothstep(-0.24, 0.28, sunSin)
    readonly property real golden: Math.exp(-Math.pow((sunSin - 0.04) / 0.24, 2.0))
    readonly property real starVis: smoothstep(0.45, 0.04, daylight)
    readonly property real sunWeight: sunVis / Math.max(0.001, sunVis + moonVis)

    readonly property var skyKeys: [
        { h: 0.0,  c: ["#050814", "#0b1228", "#162040", "#05070e"] },
        { h: 4.5,  c: ["#070c1d", "#111938", "#232a4f", "#060811"] },
        { h: 5.5,  c: ["#141c3d", "#45375e", "#9e5c64", "#0a0a14"] },
        { h: 6.3,  c: ["#223568", "#9c6076", "#eba46e", "#100d15"] },
        { h: 7.6,  c: ["#285b9c", "#5491c9", "#b7d5e8", "#0c1420"] },
        { h: 12.0, c: ["#1f5da8", "#488fd0", "#a6d0eb", "#0b1420"] },
        { h: 15.8, c: ["#265c9d", "#5e92c4", "#d9c6a6", "#0d131c"] },
        { h: 17.6, c: ["#222c5c", "#a14e6c", "#ec8d52", "#120c14"] },
        { h: 18.6, c: ["#161b42", "#5d3560", "#b85c68", "#0b0912"] },
        { h: 19.8, c: ["#0b1028", "#1d1f44", "#3c3156", "#070810"] },
        { h: 21.2, c: ["#050814", "#0b1228", "#162040", "#05070e"] },
        { h: 24.0, c: ["#050814", "#0b1228", "#162040", "#05070e"] }
    ]
    function skyAt(k) {
        let i = 0;
        while (i < skyKeys.length - 2 && normH >= skyKeys[i + 1].h) i++;
        const a = skyKeys[i], b = skyKeys[i + 1];
        const t = smoothstep(0, 1, (normH - a.h) / Math.max(0.001, b.h - a.h));
        return lerpColor(Qt.color(a.c[k]), Qt.color(b.c[k]), t);
    }

    readonly property color skyTop: skyAt(0)
    readonly property color skyMid: skyAt(1)
    readonly property color skyLow: skyAt(2)
    readonly property color groundCol: skyAt(3)
    readonly property color sunCol: lerpColor(Qt.color("#ff9b52"), Qt.color("#fff2cc"), smoothstep(0.0, 0.55, sunSin))
    readonly property color bodyCol: lerpColor(Qt.color("#e6eeff"), sunCol, sunWeight)

    readonly property real hFrac: 0.72
    readonly property real hY: height * hFrac
    readonly property real arcCx: width * 0.50
    readonly property real arcRx: width * 0.30
    readonly property real arcRy: height * 0.54

    readonly property real sunX: arcCx - arcRx * Math.cos(sunAngle)
    readonly property real sunY: hY - arcRy * Math.sin(sunAngle)
    readonly property real moonX: arcCx - arcRx * Math.cos(moonAngle)
    readonly property real moonY: hY - arcRy * Math.sin(moonAngle)
    readonly property bool sunDominant: sunVis >= moonVis
    readonly property real bx: sunDominant ? sunX : moonX
    readonly property real by: Math.min(height * 0.96, sunDominant ? sunY : moonY)
    readonly property real bodyAlpha: Math.max(sunVis, moonVis) * smoothstep(0.0, 0.30, Math.abs(sunVis - moonVis))

    property real vfxTime: 0
    FrameAnimation {
        running: banner.visible && banner.active
        onTriggered: {
            banner.vfxTime += Math.min(0.033, Math.max(0.004, frameTime));
            mtnCanvas.requestPaint();
        }
    }

    radius: 20
    color: "#050814"
    border.width: 1
    border.color: Qt.rgba(ThemeBackend.surface2.r, ThemeBackend.surface2.g, ThemeBackend.surface2.b, 0.50)
    clip: true

    Rectangle { id: bannerMask; anchors.fill: parent; radius: banner.radius; visible: false; layer.enabled: true }

    // Layer 1: Real SmartSkyBlur GPU Atmospheric Shader (exact uniforms matching smart_sky_blur.frag!)
    ShaderEffect {
        anchors.fill: parent
        visible: banner.visible
        layer.enabled: visible
        layer.effect: MultiEffect { maskEnabled: true; maskSource: bannerMask }
        fragmentShader: Qt.resolvedUrl("shaders/smart_sky_blur.frag.qsb")

        property vector2d res: Qt.vector2d(Math.max(1, width), Math.max(1, height))
        property real time: banner.vfxTime
        property real cloudDrift: banner.vfxTime * 0.55
        property color skyTop: banner.skyTop
        property color skyMid: banner.skyMid
        property color skyLow: banner.skyLow
        property color groundCol: banner.groundCol
        property color bodyCol: Qt.rgba(banner.bodyCol.r, banner.bodyCol.g, banner.bodyCol.b, banner.bodyAlpha)
        property vector2d bodyPos: Qt.vector2d(banner.bx / Math.max(1, width), banner.by / Math.max(1, height))
        property real horizonY: banner.hFrac
        property real daylight: banner.daylight
        property real sunUp: banner.sunWeight
        property real cloudCover: 0.24
        property real cloudTone: 0.08
        property real mistAmt: 0.22
        property real flashAmt: 0.0
        property real cornerRadius: 20.0
    }

    // Layer 2: Exact 1:1 ws5 Stars + Dual-Layer Celestial Arc + Continuous Sun/Moon + Faceted Mountains + Valley Mist + 16-Tree Pine Forest
    Canvas {
        id: mtnCanvas
        anchors.fill: parent
        onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            const w = width, h = height;
            if (w <= 4 || h <= 4) return;
            ctx.clearRect(0, 0, w, h);

            const dl = banner.daylight;
            const gd = banner.golden;
            const sv = banner.starVis;
            const sw = banner.sunWeight;
            const cx = banner.arcCx, hY = banner.hY;
            const rx = banner.arcRx, ry = banner.arcRy;
            const bx = banner.bx, by = banner.by;

            // 1. Twinkling Stars above horizon (smoothly fades across twilight)
            if (sv > 0.01) {
                for (let i = 0; i < 36; i++) {
                    const sx = ((Math.sin(i * 12.9898) * 43758.5453) % 1 + 1) % 1 * w;
                    const yNorm = 0.05 + ((Math.sin(i * 78.233) * 19341.23) % 1 + 1) % 1 * 0.72;
                    const sy = yNorm * hY;
                    const tw = 0.45 + 0.55 * Math.sin(banner.vfxTime * (0.8 + (i % 4) * 0.45) + i * 1.9);
                    const a = sv * tw * (1.0 - yNorm * 0.65) * 0.90;
                    ctx.fillStyle = (i % 3 === 0) ? Qt.rgba(0.86, 0.91, 1.0, a) : Qt.rgba(1.0, 0.99, 0.95, a);
                    ctx.beginPath(); ctx.arc(sx, sy, (i % 5 === 0) ? 1.4 : 0.9, 0, Math.PI * 2); ctx.fill();
                }
            }

            // 2. Smart Celestial Arc + Continuous Sun & Moon (clipped cleanly at horizon!)
            ctx.save();
            ctx.beginPath(); ctx.rect(0, 0, w, hY + 2); ctx.clip();

            ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.14); ctx.lineWidth = 1.0; ctx.setLineDash([3, 6]);
            ctx.beginPath();
            for (let u = 0; u <= 1.001; u += 0.03) {
                const px = cx - rx * Math.cos(Math.PI * u), py = hY - ry * Math.sin(Math.PI * u);
                if (u === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
            }
            ctx.stroke(); ctx.setLineDash([]);

            // Continuous Sun disc
            if (banner.sunVis > 0.01) {
                const sx = banner.sunX, sy = banner.sunY;
                const arcEnd = banner.clamp01((banner.normH - 6.0) / 12.0);
                if (arcEnd > 0.01 && arcEnd < 1.0) {
                    ctx.lineCap = "round";
                    ctx.strokeStyle = Qt.rgba(1.0, 0.89, 0.69, 0.18 * banner.sunVis); ctx.lineWidth = 4.6;
                    ctx.beginPath();
                    for (let u = 0; u <= arcEnd; u = Math.min(arcEnd, u + 0.025)) {
                        const px = cx - rx * Math.cos(Math.PI * u), py = hY - ry * Math.sin(Math.PI * u);
                        if (u === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
                        if (u >= arcEnd) break;
                    }
                    ctx.stroke();
                    ctx.strokeStyle = Qt.rgba(1.0, 0.89, 0.69, 0.56 * banner.sunVis); ctx.lineWidth = 1.25;
                    ctx.stroke();
                }

                ctx.save(); ctx.globalAlpha = banner.sunVis;
                const disc = ctx.createRadialGradient(sx - 2.5, sy - 2.5, 1.5, sx, sy, 15);
                disc.addColorStop(0.0, "#fffef8");
                disc.addColorStop(0.62, banner.sunCol);
                disc.addColorStop(1.0, Qt.darker(banner.sunCol, 1.06));
                ctx.fillStyle = disc;
                ctx.beginPath(); ctx.arc(sx, sy, 15, 0, Math.PI * 2); ctx.fill();
                ctx.restore();
            }

            // Continuous Moon disc (opposite phase — rises smoothly as Sun sets!)
            if (banner.moonVis > 0.01) {
                const mx = banner.moonX, my = banner.moonY;
                const mArc = banner.clamp01(((banner.normH + 6.0) % 24) / 12.0);
                if (mArc > 0.01 && mArc < 1.0) {
                    ctx.lineCap = "round";
                    ctx.strokeStyle = Qt.rgba(0.86, 0.90, 1.0, 0.16 * banner.moonVis); ctx.lineWidth = 4.2;
                    ctx.beginPath();
                    for (let u = 0; u <= mArc; u = Math.min(mArc, u + 0.025)) {
                        const px = cx - rx * Math.cos(Math.PI * u), py = hY - ry * Math.sin(Math.PI * u);
                        if (u === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
                        if (u >= mArc) break;
                    }
                    ctx.stroke();
                    ctx.strokeStyle = Qt.rgba(0.86, 0.90, 1.0, 0.48 * banner.moonVis); ctx.lineWidth = 1.2;
                    ctx.stroke();
                }

                ctx.save(); ctx.globalAlpha = banner.moonVis;
                ctx.fillStyle = Qt.rgba(0.84, 0.89, 1.0, 0.12);
                ctx.strokeStyle = Qt.rgba(0.88, 0.93, 1.0, 0.28); ctx.lineWidth = 0.9;
                ctx.beginPath(); ctx.arc(mx, my, 13.5, 0, Math.PI * 2); ctx.fill(); ctx.stroke();
                ctx.beginPath(); ctx.arc(mx, my, 13.5, 0, Math.PI * 2); ctx.clip();
                ctx.fillStyle = "#f2f6ff"; ctx.beginPath(); ctx.arc(mx, my, 13.5, 0, Math.PI * 2); ctx.fill();
                ctx.fillStyle = banner.skyMid; ctx.beginPath(); ctx.arc(mx + 6.5, my - 2.5, 12.2, 0, Math.PI * 2); ctx.fill();
                ctx.restore();
            }
            ctx.restore();

            // 3. Distant Mountain Range + Directional Lit Slope Facets + Luminous Backlit Ridge Rim
            const peaks1 = [[0.00,0.73],[0.14,0.55],[0.28,0.68],[0.44,0.47],[0.61,0.65],[0.77,0.49],[0.91,0.63],[1.00,0.56]];
            const m1Top = banner.lerpColor(banner.lerpColor(banner.skyMid, Qt.color("#1a2944"), 0.48), banner.bodyCol, gd * 0.34);
            const m1Bot = banner.lerpColor(banner.groundCol, banner.skyLow, 0.28 + dl * 0.16);
            ctx.beginPath(); ctx.moveTo(0, h);
            for (let p of peaks1) ctx.lineTo(p[0] * w, p[1] * h);
            ctx.lineTo(w, h); ctx.closePath();
            const m1G = ctx.createLinearGradient(0, h * 0.46, 0, h);
            m1G.addColorStop(0.0, m1Top); m1G.addColorStop(1.0, m1Bot);
            ctx.fillStyle = m1G; ctx.fill();

            // Directional slope facet highlights
            const lightNormX = bx / Math.max(1, w);
            for (let i = 1; i < peaks1.length - 1; i += 2) {
                const px = peaks1[i][0] * w, py = peaks1[i][1] * h;
                const lx = peaks1[i - 1][0] * w, ly = peaks1[i - 1][1] * h;
                const rxp = peaks1[i + 1][0] * w, ryp = peaks1[i + 1][1] * h;
                const fromLeft = lightNormX < peaks1[i][0];
                const litAlpha = 0.09 + sw * (0.05 + gd * 0.22 + dl * 0.08);
                const fGrad = ctx.createLinearGradient(px, py, fromLeft ? lx : rxp, h * 0.78);
                fGrad.addColorStop(0.0, Qt.rgba(banner.bodyCol.r, banner.bodyCol.g, banner.bodyCol.b, litAlpha));
                fGrad.addColorStop(1.0, "transparent");
                ctx.fillStyle = fGrad;
                ctx.beginPath(); ctx.moveTo(px, py);
                if (fromLeft) { ctx.lineTo(lx, ly); ctx.lineTo(px + (rxp - px) * 0.22, h * 0.78); }
                else          { ctx.lineTo(rxp, ryp); ctx.lineTo(px - (px - lx) * 0.22, h * 0.78); }
                ctx.closePath(); ctx.fill();
            }

            // Backlit Ridge Rim-Light
            const rimG = ctx.createLinearGradient(bx - w * 0.42, 0, bx + w * 0.42, 0);
            rimG.addColorStop(0.0, Qt.rgba(banner.bodyCol.r, banner.bodyCol.g, banner.bodyCol.b, 0.08 + sw * 0.08));
            rimG.addColorStop(0.5, Qt.rgba(banner.bodyCol.r, banner.bodyCol.g, banner.bodyCol.b, 0.34 + sw * (0.28 + gd * 0.28)));
            rimG.addColorStop(1.0, Qt.rgba(banner.bodyCol.r, banner.bodyCol.g, banner.bodyCol.b, 0.08 + sw * 0.08));
            ctx.strokeStyle = rimG; ctx.lineWidth = 1.4;
            ctx.beginPath();
            for (let i = 0; i < peaks1.length; i++) {
                if (i === 0) ctx.moveTo(peaks1[i][0] * w, peaks1[i][1] * h);
                else ctx.lineTo(peaks1[i][0] * w, peaks1[i][1] * h);
            }
            ctx.stroke();

            // Drifting Luminous Valley Mist
            const mistShift = Math.sin(banner.vfxTime * 0.42) * 14;
            const mistG = ctx.createLinearGradient(0, h * 0.56, 0, h * 0.85);
            const mistCol = banner.lerpColor(banner.skyLow, banner.bodyCol, 0.20 + sw * (0.10 + gd * 0.38));
            mistG.addColorStop(0.0, "transparent");
            mistG.addColorStop(0.5, Qt.rgba(mistCol.r, mistCol.g, mistCol.b, 0.14 + sw * (0.14 + gd * 0.16)));
            mistG.addColorStop(1.0, "transparent");
            ctx.fillStyle = mistG;
            ctx.fillRect(mistShift - 20, h * 0.56, w + 40, h * 0.29);

            // 4. Mid Mountain Ridge
            const peaks2 = [[0.00,0.80],[0.19,0.65],[0.36,0.77],[0.56,0.60],[0.72,0.74],[0.88,0.62],[1.00,0.72]];
            const m2Top = banner.lerpColor(banner.groundCol, banner.skyMid, 0.24 + dl * 0.12);
            const m2Bot = banner.lerpColor(banner.groundCol, Qt.color("#05080f"), 0.55);
            ctx.beginPath(); ctx.moveTo(0, h);
            for (let p of peaks2) ctx.lineTo(p[0] * w, p[1] * h);
            ctx.lineTo(w, h); ctx.closePath();
            const m2G = ctx.createLinearGradient(0, h * 0.60, 0, h);
            m2G.addColorStop(0.0, m2Top); m2G.addColorStop(1.0, m2Bot);
            ctx.fillStyle = m2G; ctx.fill();

            ctx.strokeStyle = Qt.rgba(banner.bodyCol.r, banner.bodyCol.g, banner.bodyCol.b, 0.14 + sw * (0.10 + gd * 0.24));
            ctx.lineWidth = 1.0;
            ctx.beginPath();
            for (let i = 0; i < peaks2.length; i++) {
                if (i === 0) ctx.moveTo(peaks2[i][0] * w, peaks2[i][1] * h);
                else ctx.lineTo(peaks2[i][0] * w, peaks2[i][1] * h);
            }
            ctx.stroke();

            // 5. Crisp Foreground 16-Tree 2-Tier Pine Forest Silhouette
            const forestCol = banner.lerpColor(banner.groundCol, Qt.color("#060a12"), 0.52);
            ctx.fillStyle = forestCol;
            ctx.beginPath();
            ctx.moveTo(0, h); ctx.lineTo(0, h * 0.87);
            ctx.quadraticCurveTo(w * 0.25, h * 0.82, w * 0.5, h * 0.87);
            ctx.quadraticCurveTo(w * 0.78, h * 0.91, w, h * 0.84);
            ctx.lineTo(w, h); ctx.closePath(); ctx.fill();

            const trees = [
                [0.04,0.87,17],[0.07,0.86,23],[0.10,0.85,15],[0.16,0.84,20],
                [0.21,0.84,16],[0.27,0.85,14],[0.35,0.86,18],[0.41,0.86,13],
                [0.58,0.88,16],[0.63,0.88,21],[0.69,0.87,15],[0.76,0.87,19],
                [0.82,0.86,24],[0.87,0.85,17],[0.92,0.85,22],[0.96,0.84,18]
            ];
            for (let i = 0; i < trees.length; i++) {
                const tx = trees[i][0] * w, ty = trees[i][1] * h + 3, th = trees[i][2], tw = th * 0.43;
                ctx.beginPath();
                ctx.moveTo(tx, ty - th);
                ctx.lineTo(tx - tw * 0.72, ty - th * 0.42); ctx.lineTo(tx - tw * 0.42, ty - th * 0.42);
                ctx.lineTo(tx - tw, ty); ctx.lineTo(tx + tw, ty);
                ctx.lineTo(tx + tw * 0.42, ty - th * 0.42); ctx.lineTo(tx + tw * 0.72, ty - th * 0.42);
                ctx.closePath(); ctx.fill();
            }
        }
    }

    // Layer 3: Exact ws5 Left Temp + Right Day Badge HUD
    RowLayout {
        anchors.fill: parent; anchors.margins: 15; spacing: 12
        ColumnLayout {
            Layout.preferredWidth: 190; Layout.alignment: Qt.AlignTop; spacing: 2
            Row {
                spacing: 8
                Text { text: Math.round(banner.temperature) + "°"; font.family: ThemeBackend.fontFamily; font.pixelSize: 38; font.weight: Font.Bold; color: "#ffffff" }
                Text {
                    text: banner.sunWeight > 0.5 ? (banner.golden > 0.4 ? "󰖛" : "󰖙") : "󰖔"
                    font.family: ThemeBackend.iconFont; font.pixelSize: 22
                    color: banner.sunWeight > 0.5 ? "#ffe296" : "#d0e2ff"
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            Text { text: "Feels " + Math.round(banner.feelsLike) + "° · Hum " + banner.humidity + "%"; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; color: Qt.rgba(0.96, 0.98, 1.0, 0.90) }
            Text { text: "Wind " + banner.windSpeed.toFixed(1) + " " + banner.windUnit; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; color: Qt.rgba(0.94, 0.97, 1.0, 0.78) }
        }

        Item { Layout.fillWidth: true }

        ColumnLayout {
            Layout.preferredWidth: 150; Layout.alignment: Qt.AlignTop; spacing: 3
            Row {
                Layout.alignment: Qt.AlignRight; spacing: 8
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text { anchors.right: parent.right; text: banner.dayShortName; font.family: ThemeBackend.fontFamily; font.pixelSize: 13; font.weight: Font.Bold; color: "#ffffff" }
                    Text { anchors.right: parent.right; text: banner.monthYearLabel; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; color: Qt.rgba(0.94, 0.97, 1.0, 0.85) }
                }
                Rectangle {
                    width: 42; height: 42; radius: 13; color: ThemeBackend.mauve
                    readonly property color onAc: (0.2126 * ThemeBackend.mauve.r + 0.7152 * ThemeBackend.mauve.g + 0.0722 * ThemeBackend.mauve.b) > 0.52 ? "#0b0e14" : "#ffffff"
                    Text { anchors.centerIn: parent; text: String(banner.dayNumber); font.family: ThemeBackend.fontFamily; font.pixelSize: 19; font.weight: Font.Bold; color: parent.onAc }
                }
            }
            Text {
                Layout.alignment: Qt.AlignRight
                text: banner.subNote
                font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.DemiBold; color: "#ffffff"
            }
        }
    }
}
