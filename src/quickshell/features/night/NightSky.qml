import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../"
import "."

// The night window itself: alive multi-layer GLSL sky (velvet ink, 2-shade drifting FBM nebula, 3-depth breathing
// stars, 3 ridges + 2 drifting mist veils) and a hem for its edge (breathing FBM seam, glass rim, vignette and a
// wide aura fading into the desktop), all at ~30 FPS while open (0% idle CPU when closed). The curved frame's
// border line is painted once per size/accent change, receding softly into each star pocket; the 18 stars are
// living NightStar items that breathe on the sky's clock, and a small light walks the border at the sky's pace.
Item {
    id: root
    property bool running: visible
    property bool calm: false
    property real radius: 30
    property real seed: 2.3
    property real quality: 0.56
    property string edge: ""             // "left" | "right" (draws curved 18-star frame on the 3 exposed edges & 2 corners)
    readonly property real pad: 56       // the hem's breathing room round the panel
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
        onWidthChanged: { shot.scheduleUpdate(); constel.requestPaint(); buildFrame(); }
        onHeightChanged: { shot.scheduleUpdate(); constel.requestPaint(); buildFrame(); }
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
                breathe(sky.time);
                stepWalker(acc * 1.30);
                acc = 0;
                shot.scheduleUpdate();
            }
        }
    }
// The frame: the wavy border line, painted once per size/accent change (its bloom strokes never move),
    // the line receding organically into each star pocket instead of being cut, and the 18 stars as living
    // NightStar items that breathe on the sky's own clock — GPU items, 0% idle CPU when closed, like the sky.
    property var frame: null
    property real walkPos: 0
    function shadeOf(name) {
        return name === "cool" ? Night.shadeCool : name === "mint" ? Night.shadeMint :
               name === "warm" ? Night.shadeWarm : name === "dusk" ? Night.shadeDusk :
               name === "pale" ? Night.pale : Night.shadeMain;
    }
    function buildFrame() {
        if (root.edge === "" || root.width < 120 || root.height < 120) { frame = null; return; }
        const side = root.edge, w = root.width, h = root.height, seed = root.seed, cr = root.radius, amp = 4.0;
        // NightSky-local coords: the window runs 40 px past the joined edge, so the panel starts there
        const x0 = side === "left" ? 40 : 0, x1 = w - (side === "left" ? 0 : 40), y0 = 0, y1 = h;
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

        // Strict 3-tier star hierarchy (same LCG draw order as ever): Top corner 32px, Bottom corner 44%, 16 edge stars.
        // Each star keeps the rand() draws it always had; the last one becomes its breathing phase.
        const topR = 16.0;
        const botR = topR * 0.44;
        const minSmallR = 3.8, maxSmallR = 5.9;
        const arcOff = cr * (1 - Math.SQRT1_2);
        const stars = [
            { x: side === "left" ? (x1 - arcOff) : (x0 + arcOff), y: y0 + arcOff, r: topR, alpha: 1.0, shade: "main", spd: 0.55, ph: seed * 6.0 },
            { x: side === "left" ? (x1 - arcOff) : (x0 + arcOff), y: y1 - arcOff, r: botR, alpha: 0.94, shade: "pale", spd: 0.42, ph: seed * 3.0 }
        ];

        // Distribute top/bottom stars cleanly across the visible on-screen span
        const fullSpanH = Math.max(1, (x1 - x0) - cr);
        const visSpan = Math.min(fullSpanH, 646);
        const hStart = side === "left" ? (x1 - cr - visSpan) : (x0 + cr);
        const hEnd = side === "left" ? (x1 - cr) : (x0 + cr + visSpan);
        const shadeCycle = ["main", "cool", "mint", "warm", "dusk"];
        let rng = Math.max(1, Math.round(seed * 1337));
        function rand() { rng = (rng * 16807) % 2147483647; return (rng - 1) / 2147483646; }

        for (let i = 0; i < 4; i++) {
            const jit = (rand() - 0.5) * 0.04;
            const rr = minSmallR + rand() * (maxSmallR - minSmallR);
            const al = 0.84 + rand() * 0.14;
            const frac = Math.max(0.11, Math.min(0.89, (i + 0.65) / 4.35 + jit));
            const px = hStart + (hEnd - hStart) * frac;
            const u = Math.max(0, Math.min(1, (px - (side === "left" ? x0 : x0 + cr)) / fullSpanH));
            stars.push({ x: px, y: topY(u), r: rr, alpha: al, shade: shadeCycle[i % shadeCycle.length], spd: 0.5 + 0.5 * rr / maxSmallR, ph: al * 6.283 });
        }
        for (let i = 0; i < 8; i++) {
            const jit = (rand() - 0.5) * 0.024;
            const rr = minSmallR + rand() * (maxSmallR - minSmallR);
            const al = 0.82 + rand() * 0.16;
            const u = Math.max(0.08, Math.min(0.92, (i + 0.60) / 8.25 + jit));
            stars.push({ x: vertX(u), y: (y0 + cr) + ((y1 - cr) - (y0 + cr)) * u, r: rr, alpha: al, shade: shadeCycle[(i + 1) % shadeCycle.length], spd: 0.5 + 0.5 * rr / maxSmallR, ph: al * 6.283 });
        }
        for (let i = 0; i < 4; i++) {
            const jit = (rand() - 0.5) * 0.04;
            const rr = minSmallR + rand() * (maxSmallR - minSmallR);
            const al = 0.84 + rand() * 0.14;
            const frac = Math.max(0.11, Math.min(0.89, (i + 0.65) / 4.35 + jit));
            const px = hStart + (hEnd - hStart) * frac;
            const u = Math.max(0, Math.min(1, (px - (side === "left" ? x0 : x0 + cr)) / fullSpanH));
            stars.push({ x: px, y: botY(u), r: rr, alpha: al, shade: shadeCycle[(i + 2) % shadeCycle.length], spd: 0.5 + 0.5 * rr / maxSmallR, ph: al * 6.283 });
        }

        // Arc-length table, for the light that walks the border
        const cum = [0];
        for (let i = 1; i < pts.length; i++) cum.push(cum[i - 1] + Math.hypot(pts[i].x - pts[i - 1].x, pts[i].y - pts[i - 1].y));
        frame = { pts, stars, cum, total: cum[cum.length - 1] };
        frameCanvas.requestPaint();
    }

    Canvas {
        id: frameCanvas
        anchors.fill: parent
        anchors.margins: -root.pad
        visible: root.edge !== "" && root.width >= 120 && root.height >= 120
        renderStrategy: Canvas.Cooperative
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const f = root.frame;
            if (!f || root.edge === "") return;
            const gapPx = 3.5;
            const glow = 0.82;
            function rgb(c) { return [Math.round(c.r * 255), Math.round(c.g * 255), Math.round(c.b * 255)]; }
            const main = rgb(Night.shadeMain), pale = rgb(Night.pale);

            ctx.save();
            ctx.translate(root.pad, root.pad);   // the canvas sits `pad` outside the night; the frame is in night coords
            // "new": the glow must not reach the desktop, so the bloom is clipped to the panel's own rounded rect
            // (strokes are centred on the edge and would otherwise spill ~7 px). The wavy border leaves that straight
            // rect in places, so only the bloom is clipped: the thin core is drawn afterwards with no clip and is
            // never cut into pieces by the panel.
            {
                const side = root.edge, w = root.width, h = root.height, cr = root.radius;
                const bx = side === "left" ? 40 : 0, bw = w - 40, by = 0, bh = h;
                ctx.beginPath();
                ctx.moveTo(bx + cr, by);
                ctx.lineTo(bx + bw - cr, by);
                ctx.arc(bx + bw - cr, by + cr, cr, -Math.PI / 2, 0);
                ctx.lineTo(bx + bw, by + bh - cr);
                ctx.arc(bx + bw - cr, by + bh - cr, cr, 0, Math.PI / 2);
                ctx.lineTo(bx + cr, by + bh);
                ctx.arc(bx + cr, by + bh - cr, cr, Math.PI / 2, Math.PI);
                ctx.lineTo(bx, by + cr);
                ctx.arc(bx + cr, by + cr, cr, Math.PI, Math.PI * 1.5);
                ctx.closePath();
                ctx.clip();
            }
            ctx.lineCap = "round";
            ctx.lineJoin = "round";
            // Layered starlight bloom over the whole continuous border, then soft pockets carved around every
            // star (destination-out), so the line recedes into the star instead of being knife-cut at it.
            // The bloom's inner half carries the GLM look's glow, so it is a touch stronger while clipped.
            const bloomGlow = glow * 1.25;   // the bloom is clipped; its inner half carries the glow
            const bands = [
                ["rgba(" + main[0] + "," + main[1] + "," + main[2] + "," + (0.09 * bloomGlow) + ")", 14.0],
                ["rgba(" + main[0] + "," + main[1] + "," + main[2] + "," + (0.16 * bloomGlow) + ")", 8.0],
                ["rgba(" + main[0] + "," + main[1] + "," + main[2] + "," + (0.34 * bloomGlow) + ")", 3.6]
            ];
            for (let b = 0; b < bands.length; b++) {
                ctx.strokeStyle = bands[b][0];
                ctx.lineWidth = bands[b][1];
                ctx.beginPath();
                ctx.moveTo(f.pts[0].x, f.pts[0].y);
                for (let j = 1; j < f.pts.length; j++) ctx.lineTo(f.pts[j].x, f.pts[j].y);
                ctx.stroke();
            }
            ctx.restore();

            ctx.save();
            ctx.translate(root.pad, root.pad);
            ctx.lineCap = "round";
            ctx.lineJoin = "round";
            // the core line itself, unclipped, exactly where GLM puts it
            ctx.strokeStyle = "rgba(" + pale[0] + "," + pale[1] + "," + pale[2] + "," + (0.32 + 0.58 * glow) + ")";
            ctx.lineWidth = 1.35;
            ctx.beginPath();
            ctx.moveTo(f.pts[0].x, f.pts[0].y);
            for (let j = 1; j < f.pts.length; j++) ctx.lineTo(f.pts[j].x, f.pts[j].y);
            ctx.stroke();
            ctx.globalCompositeOperation = "destination-out";
            for (let k = 0; k < f.stars.length; k++) {
                const st = f.stars[k];
                const rIn = st.r * 0.96 + gapPx * 0.5, rOut = st.r * 0.96 + gapPx + 3.2;
                const g = ctx.createRadialGradient(st.x, st.y, rIn * 0.4, st.x, st.y, rOut);
                g.addColorStop(0, "rgba(0,0,0,0.96)");
                g.addColorStop(0.62, "rgba(0,0,0,0.66)");
                g.addColorStop(1, "rgba(0,0,0,0)");
                ctx.fillStyle = g;
                ctx.beginPath();
                ctx.arc(st.x, st.y, rOut, 0, Math.PI * 2);
                ctx.fill();
            }
            ctx.restore();
        }
    }

    // The 18 stars as living things, on the same clock as the sky
    Repeater {
        id: frameStars
        model: root.frame ? root.frame.stars : []
        NightStar {
            required property var modelData
            size: modelData.r * 2
            lit: true
            accent: root.shadeOf(modelData.shade)
            x: modelData.x - width / 2
            y: modelData.y - height / 2
            opacity: modelData.alpha
        }
    }
    // A mote of moonlight walking the frame, end to end, at the sky's pace
    NightStar {
        id: walker
        star: 0
        size: 30
        opacity: 0
        x: -width
    }
    function breathe(t) {
        const f = frame;
        if (!f) return;
        for (let i = 0; i < frameStars.count; i++) {
            const it = frameStars.itemAt(i);
            if (!it) continue;
            const st = f.stars[i];
            const k = 0.86 + 0.14 * Math.sin(t * st.spd + st.ph);
            it.opacity = st.alpha * k;
            it.scale = 0.955 + 0.045 * k;
        }
    }
    function stepWalker(dt) {
        const f = frame;
        if (!f || f.total <= 0) { walker.opacity = 0; return; }
        walkPos = (walkPos + dt * 46) % f.total;
        let i = 1;
        while (i < f.cum.length - 1 && f.cum[i] < walkPos) i++;
        const p0 = f.pts[i - 1], p1 = f.pts[i];
        const seg = f.cum[i] - f.cum[i - 1];
        const u = seg > 0 ? (walkPos - f.cum[i - 1]) / seg : 0;
        walker.x = p0.x + (p1.x - p0.x) * u - walker.width / 2;
        walker.y = p0.y + (p1.y - p0.y) * u - walker.height / 2;
        walker.opacity = 0.40;
    }
    onEdgeChanged: buildFrame()
    onSeedChanged: buildFrame()
    Component.onCompleted: buildFrame()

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
