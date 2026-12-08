import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../"
import "."

// The night window itself: alive multi-layer GLSL sky (velvet ink, 2-shade drifting FBM nebula, 3-depth breathing
// stars, 3 ridges + 2 drifting mist veils) at ~30 FPS while open (0% idle CPU when closed) + curved 18-star luminous
// panel frame with 3.5px breathing gaps around every star (painted once on resize/accent change, 0% idle CPU).
Item {
    id: root
    property bool running: visible
    property bool calm: false
    property real radius: 30
    property real seed: 2.3
    property real quality: 0.56
    property string edge: ""             // "left" | "right" (draws curved 18-star frame on the 3 exposed edges & 2 corners)
    readonly property real pad: 36
    readonly property real dots: { const w = QsWindow.window, m = w && w.screen ? Hyprland.monitorFor(w.screen) : null; return m && m.scale > 0 ? m.scale : 1; }

    ShaderEffect {
        id: sky
        anchors.fill: parent; anchors.margins: -root.pad
        property vector2d size: Qt.vector2d(width, height)
        property color accent: Night.accent
        property color shadeCool: Night.shadeCool
        property color shadeDusk: Night.shadeDusk
        property real time: 0
        property real pad: root.pad
        property real radius: root.radius
        property real seed: root.seed
        property real softRim: root.edge === "" ? 0.55 : 0.0
        fragmentShader: Night.shaders + "sky.frag.qsb"
        onWidthChanged: { shot.scheduleUpdate(); constel.requestPaint(); frameCanvas.requestPaint(); }
        onHeightChanged: { shot.scheduleUpdate(); constel.requestPaint(); frameCanvas.requestPaint(); }
        onAccentChanged: { shot.scheduleUpdate(); constel.requestPaint(); frameCanvas.requestPaint(); }
        onShadeCoolChanged: { shot.scheduleUpdate(); frameCanvas.requestPaint(); }
        onShadeDuskChanged: { shot.scheduleUpdate(); frameCanvas.requestPaint(); }
    }
    ShaderEffectSource {
        id: shot
        anchors.fill: sky
        sourceItem: sky
        hideSource: true
        live: false
        smooth: true
        textureSize: Qt.size(Math.max(1, Math.round(width * root.dots * root.quality)), Math.max(1, Math.round(height * root.dots * root.quality)))
    }
    // Crisp upper-sky constellation filigree: painted once on size/accent change, 0% idle CPU/GPU.
    Canvas {
        id: constel
        anchors.fill: parent
        visible: width >= 120 && height >= 120
        renderStrategy: Canvas.Cooperative
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            if (width < 120 || height < 120) return;
            let rng = Math.max(1, Math.round(root.seed * 997.3));
            function rand() { rng = (rng * 16807) % 2147483647; return (rng - 1) / 2147483646; }
            const pts = [];
            for (let i = 0; i < 24; i++) {
                pts.push({
                    x: 0.11 + rand() * 0.78,
                    y: 0.05 + rand() * 0.44,
                    r: 0.9 + rand() * 0.9
                });
            }
            const links = [];
            for (let i = 0; i < pts.length; i++) {
                let best = -1, bestD = 0.24;
                for (let j = i + 1; j < pts.length; j++) {
                    const d = Math.hypot(pts[i].x - pts[j].x, (pts[i].y - pts[j].y) * 1.45);
                    if (d > 0.065 && d < bestD) { bestD = d; best = j; }
                }
                if (best >= 0 && links.length < 10) links.push([pts[i], pts[best]]);
            }
            const acc = Night.accent;
            const ar = Math.round(acc.r * 255), ag = Math.round(acc.g * 255), ab = Math.round(acc.b * 255);
            ctx.strokeStyle = "rgba(" + ar + "," + ag + "," + ab + ",0.16)";
            ctx.lineWidth = 0.9;
            // Keep a crisp ~2.8px gap between each constellation line and its star dots (never touching!)
            for (let k = 0; k < links.length; k++) {
                const a = links[k][0], b = links[k][1];
                const x1 = a.x * width, y1 = a.y * height;
                const x2 = b.x * width, y2 = b.y * height;
                const dx = x2 - x1, dy = y2 - y1;
                const len = Math.hypot(dx, dy);
                const g1 = a.r + 2.8, g2 = b.r + 2.8;
                if (len <= g1 + g2 + 4) continue;
                const ux = dx / len, uy = dy / len;
                ctx.beginPath();
                ctx.moveTo(x1 + ux * g1, y1 + uy * g1);
                ctx.lineTo(x2 - ux * g2, y2 - uy * g2);
                ctx.stroke();
            }
            const used = new Set();
            for (let k = 0; k < links.length; k++) { used.add(links[k][0]); used.add(links[k][1]); }
            used.forEach(p => {
                ctx.fillStyle = "rgba(" + Math.round(ar * 0.45 + 140) + "," + Math.round(ag * 0.45 + 140) + "," + Math.round(ab * 0.45 + 140) + ",0.62)";
                ctx.beginPath();
                ctx.arc(p.x * width, p.y * height, p.r, 0, Math.PI * 2);
                ctx.fill();
            });
        }
        Component.onCompleted: requestPaint()
    }
    // Curved luminous 18-star panel frame (top corner 32px largest, bottom corner 14px < 50%, 16 edge stars,
    // 4px organic wave, 3.5px gap around every star). Painted once on size/accent/edge change: 0% idle CPU/GPU.
    Canvas {
        id: frameCanvas
        anchors.fill: parent
        anchors.margins: -root.pad
        visible: root.edge !== "" && root.width >= 120 && root.height >= 120
        renderStrategy: Canvas.Cooperative
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            if (root.edge === "" || root.width < 120 || root.height < 120) return;

            const side = root.edge;
            const pad = root.pad;
            const x0 = pad, y0 = pad, x1 = width - pad, y1 = height - pad;
            const cr = root.radius;
            const seed = root.seed;
            const amp = 4.0;
            const gapPx = 3.5;
            const glow = 0.82;

            function rgbOf(c) { return [Math.round(c.r * 255), Math.round(c.g * 255), Math.round(c.b * 255)]; }
            const sh = {
                main: rgbOf(Night.shadeMain),
                cool: rgbOf(Night.shadeCool),
                mint: rgbOf(Night.shadeMint),
                warm: rgbOf(Night.shadeWarm),
                dusk: rgbOf(Night.shadeDusk),
                pale: rgbOf(Night.pale)
            };
            const ar = sh.main[0], ag = sh.main[1], ab = sh.main[2];
            const pr = sh.pale[0], pg = sh.pale[1], pb = sh.pale[2];

            function waveOffset(u, a, fA, fB, pA, pB) {
                const env = Math.sin(Math.PI * Math.max(0, Math.min(1, u)));
                return (Math.sin(u * Math.PI * fA + pA) * 0.62 + Math.sin(u * Math.PI * fB + pB) * 0.38) * env * a;
            }
            const topY = u => y0 + waveOffset(u, amp, 3.0, 7.0, seed * 1.1, seed * 2.7);
            const botY = u => y1 + waveOffset(u, amp, 3.0, 6.0, seed * 2.3 + 1.4, seed * 0.9);
            const vertX = u => (side === "left" ? x1 : x0) + waveOffset(u, amp * 1.15, 5.0, 11.0, seed * 1.7 + 0.6, seed * 3.1);

            // Sample continuous curved border polyline along 3 exposed edges + 2 rounded corner arcs
            const pts = [];
            const stepsH = 96, stepsC = 30, stepsV = 144;
            if (side === "left") {
                for (let i = 0; i <= stepsH; i++) { const u = i / stepsH; pts.push({ x: x0 + (x1 - cr - x0) * u, y: topY(u) }); }
                for (let i = 1; i <= stepsC; i++) { const a = -Math.PI * 0.5 + Math.PI * 0.5 * (i / stepsC); pts.push({ x: (x1 - cr) + Math.cos(a) * cr, y: (y0 + cr) + Math.sin(a) * cr }); }
                for (let i = 1; i <= stepsV; i++) { const u = i / stepsV; pts.push({ x: vertX(u), y: (y0 + cr) + ((y1 - cr) - (y0 + cr)) * u }); }
                for (let i = 1; i <= stepsC; i++) { const a = Math.PI * 0.5 * (i / stepsC); pts.push({ x: (x1 - cr) + Math.cos(a) * cr, y: (y1 - cr) + Math.sin(a) * cr }); }
                for (let i = 1; i <= stepsH; i++) { const u = 1 - i / stepsH; pts.push({ x: x0 + (x1 - cr - x0) * u, y: botY(u) }); }
            } else {
                for (let i = 0; i <= stepsH; i++) { const u = 1 - i / stepsH; pts.push({ x: (x0 + cr) + (x1 - (x0 + cr)) * u, y: topY(u) }); }
                for (let i = 1; i <= stepsC; i++) { const a = -Math.PI * 0.5 - Math.PI * 0.5 * (i / stepsC); pts.push({ x: (x0 + cr) + Math.cos(a) * cr, y: (y0 + cr) + Math.sin(a) * cr }); }
                for (let i = 1; i <= stepsV; i++) { const u = i / stepsV; pts.push({ x: vertX(u), y: (y0 + cr) + ((y1 - cr) - (y0 + cr)) * u }); }
                for (let i = 1; i <= stepsC; i++) { const a = Math.PI - Math.PI * 0.5 * (i / stepsC); pts.push({ x: (x0 + cr) + Math.cos(a) * cr, y: (y1 - cr) + Math.sin(a) * cr }); }
                for (let i = 1; i <= stepsH; i++) { const u = i / stepsH; pts.push({ x: (x0 + cr) + (x1 - (x0 + cr)) * u, y: botY(u) }); }
            }

            // Strict 3-tier star hierarchy: Top corner 32px (R=16), Bottom corner 14px (44% < 50%), 16 edge stars (R=3.8..5.9)
            const topR = 16.0;
            const botR = topR * 0.44;
            const minSmallR = 3.8, maxSmallR = 5.9;
            const arcOff = cr * (1 - Math.SQRT1_2);
            const stars = [
                { x: side === "left" ? (x1 - arcOff) : (x0 + arcOff), y: y0 + arcOff, r: topR, alpha: 1.0, shade: "main" },
                { x: side === "left" ? (x1 - arcOff) : (x0 + arcOff), y: y1 - arcOff, r: botR, alpha: 0.94, shade: "pale" }
            ];

            // Distribute top/bottom stars cleanly across the visible on-screen span (accounts for NightWindow 40px offscreen & Hub compact shift)
            const fullSpanH = Math.max(1, (x1 - x0) - cr);
            const visSpan = Math.min(fullSpanH, 646);
            const hStart = side === "left" ? (x1 - cr - visSpan) : (x0 + cr);
            const hEnd = side === "left" ? (x1 - cr) : (x0 + cr + visSpan);
            const shadeCycle = ["main", "cool", "mint", "warm", "dusk"];
            let rng = Math.max(1, Math.round(seed * 1337));
            function rand() { rng = (rng * 16807) % 2147483647; return (rng - 1) / 2147483646; }

            for (let i = 0; i < 4; i++) {
                const frac = Math.max(0.11, Math.min(0.89, (i + 0.65) / 4.35 + (rand() - 0.5) * 0.04));
                const px = hStart + (hEnd - hStart) * frac;
                const u = Math.max(0, Math.min(1, (px - (side === "left" ? x0 : x0 + cr)) / fullSpanH));
                stars.push({ x: px, y: topY(u), r: minSmallR + rand() * (maxSmallR - minSmallR), alpha: 0.84 + rand() * 0.14, shade: shadeCycle[i % shadeCycle.length] });
            }
            for (let i = 0; i < 8; i++) {
                const u = Math.max(0.08, Math.min(0.92, (i + 0.60) / 8.25 + (rand() - 0.5) * 0.024));
                stars.push({ x: vertX(u), y: (y0 + cr) + ((y1 - cr) - (y0 + cr)) * u, r: minSmallR + rand() * (maxSmallR - minSmallR), alpha: 0.82 + rand() * 0.16, shade: shadeCycle[(i + 1) % shadeCycle.length] });
            }
            for (let i = 0; i < 4; i++) {
                const frac = Math.max(0.11, Math.min(0.89, (i + 0.65) / 4.35 + (rand() - 0.5) * 0.04));
                const px = hStart + (hEnd - hStart) * frac;
                const u = Math.max(0, Math.min(1, (px - (side === "left" ? x0 : x0 + cr)) / fullSpanH));
                stars.push({ x: px, y: botY(u), r: minSmallR + rand() * (maxSmallR - minSmallR), alpha: 0.84 + rand() * 0.14, shade: shadeCycle[(i + 2) % shadeCycle.length] });
            }

            // Break the curved border cleanly `gapPx` (3.5px) outside EVERY star tip
            function blocked(p) {
                for (let k = 0; k < stars.length; k++) {
                    const s = stars[k];
                    if (Math.hypot(p.x - s.x, p.y - s.y) < s.r * 0.96 + gapPx) return true;
                }
                return false;
            }
            const segs = [];
            let cur = [];
            for (let i = 0; i < pts.length; i++) {
                if (!blocked(pts[i])) cur.push(pts[i]);
                else { if (cur.length >= 2) segs.push(cur); cur = []; }
            }
            if (cur.length >= 2) segs.push(cur);

            function strokeSegs() {
                for (let s = 0; s < segs.length; s++) {
                    const seg = segs[s];
                    ctx.beginPath();
                    ctx.moveTo(seg[0].x, seg[0].y);
                    for (let j = 1; j < seg.length; j++) ctx.lineTo(seg[j].x, seg[j].y);
                    ctx.stroke();
                }
            }

            // Multi-pass layered starlight bloom (fast crisp Qt6 Canvas rendering)
            ctx.save();
            ctx.lineCap = "round";
            ctx.lineJoin = "round";
            ctx.strokeStyle = "rgba(" + ar + "," + ag + "," + ab + "," + (0.09 * glow) + ")";
            ctx.lineWidth = 14.0;
            strokeSegs();
            ctx.strokeStyle = "rgba(" + ar + "," + ag + "," + ab + "," + (0.16 * glow) + ")";
            ctx.lineWidth = 8.0;
            strokeSegs();
            ctx.strokeStyle = "rgba(" + ar + "," + ag + "," + ab + "," + (0.34 * glow) + ")";
            ctx.lineWidth = 3.6;
            strokeSegs();
            ctx.strokeStyle = "rgba(" + pr + "," + pg + "," + pb + "," + (0.32 + 0.58 * glow) + ")";
            ctx.lineWidth = 1.35;
            strokeSegs();
            ctx.restore();

            // Draw all 18 glowing 4-point stars inside their gapped pockets
            for (let k = 0; k < stars.length; k++) {
                const st = stars[k];
                const rgb = sh[st.shade] || sh.main;
                const al = st.alpha * (0.65 + 0.35 * glow);
                ctx.save();
                ctx.translate(st.x, st.y);
                const g = ctx.createRadialGradient(0, 0, 0, 0, 0, st.r * 1.75);
                g.addColorStop(0, "rgba(255,255,255," + Math.min(1, al * 0.96) + ")");
                g.addColorStop(0.34, "rgba(" + rgb[0] + "," + rgb[1] + "," + rgb[2] + "," + (al * 0.62) + ")");
                g.addColorStop(1, "rgba(0,0,0,0)");
                ctx.fillStyle = g;
                ctx.beginPath();
                ctx.arc(0, 0, st.r * 1.75, 0, Math.PI * 2);
                ctx.fill();

                const inn = st.r * 0.22;
                ctx.fillStyle = "rgba(255,255,255," + Math.min(1, al * 1.08) + ")";
                ctx.beginPath();
                ctx.moveTo(0, -st.r); ctx.lineTo(inn, -inn);
                ctx.lineTo(st.r, 0);  ctx.lineTo(inn, inn);
                ctx.lineTo(0, st.r);  ctx.lineTo(-inn, inn);
                ctx.lineTo(-st.r, 0); ctx.lineTo(-inn, -inn);
                ctx.closePath();
                ctx.fill();
                ctx.restore();
            }
        }
        Component.onCompleted: requestPaint()
    }
    onEdgeChanged: frameCanvas.requestPaint()

    // Smooth ~30 FPS alive sky update while open & not sliding; stops completely when closed (0% idle CPU)
    FrameAnimation {
        property real acc: 0
        running: root.running && root.visible && !root.calm
        onRunningChanged: acc = 0
        onTriggered: {
            const dt = Math.max(0.001, Math.min(0.05, frameTime));
            acc += dt;
            if (acc >= 0.032) {
                sky.time += acc * 1.30;
                acc = 0;
                shot.scheduleUpdate();
            }
        }
    }
    // an occasional shooting star across the open window's sky, behind the content
    Item {
        id: streak
        visible: opacity > 0
        opacity: 0
        width: 110; height: 2
        property real travel: 0
        rotation: 24
        Rectangle {
            x: streak.travel; width: parent.width; height: parent.height; radius: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0) }
                GradientStop { position: 0.7; color: Qt.alpha(Night.pale, 0.65) }
                GradientStop { position: 1; color: "#ffffff" }
            }
        }
        SequentialAnimation {
            id: shootAnim
            ParallelAnimation {
                NumberAnimation { target: streak; property: "travel"; from: 0; to: Math.max(120, root.width * 0.34); duration: 900; easing.type: Easing.InOutQuad }
                SequentialAnimation {
                    NumberAnimation { target: streak; property: "opacity"; from: 0; to: 0.9; duration: 280; easing.type: Easing.OutQuad }
                    NumberAnimation { target: streak; property: "opacity"; to: 0; duration: 620; easing.type: Easing.InQuad }
                }
            }
        }
    }
    Timer {
        id: shootTimer
        interval: 8500; repeat: true
        running: root.running && root.visible && !root.calm
        onTriggered: {
            interval = 7000 + Math.round(Math.random() * 11000);
            streak.x = root.width * (0.15 + Math.random() * 0.45);
            streak.y = 30 + Math.random() * Math.min(190, Math.max(40, root.height * 0.3));
            shootAnim.restart();
        }
    }
    onVisibleChanged: if (visible) shot.scheduleUpdate(); else shootAnim.stop()
}
