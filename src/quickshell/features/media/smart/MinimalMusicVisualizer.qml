import QtQuick
import "../../../"

// Wide Center-Mirrored Audio Spectrum Visualizer (Bars or Smooth Wave) for Minimal Music style.
// Uses real Cava audio spectrum when active & playing, with zero idle animation when hidden.
Item {
    id: vis
    property bool active: false
    property bool playing: false
    property color accentColor: ThemeBackend.mauve
    property color secondaryColor: ThemeBackend.sapphire
    property int visStyle: 0 // 0 = Center-mirrored Bars, 1 = Center-mirrored Wave

    property var barLevels: [0.16,0.22,0.28,0.34,0.42,0.50,0.46,0.54,0.62,0.52,0.44,0.58,0.58,0.44,0.52,0.62,0.54,0.46,0.50,0.42,0.34,0.28,0.22,0.16]
    property var peakLevels: [0.22,0.28,0.34,0.40,0.48,0.56,0.52,0.60,0.68,0.58,0.50,0.64,0.64,0.50,0.58,0.68,0.60,0.52,0.56,0.48,0.40,0.34,0.28,0.22]
    property real phase: 0
    property bool settled: false

    property bool cavaBound: false
    function syncCava() {
        const want = active && playing;
        if (want && !cavaBound) { cavaBound = true; Cava.registerConsumer(); }
        else if (!want && cavaBound) { cavaBound = false; Cava.unregisterConsumer(); }
    }
    onActiveChanged: { syncCava(); if (active) { settled = false; cvs.requestPaint(); } }
    onPlayingChanged: { syncCava(); settled = false; cvs.requestPaint(); }
    onVisStyleChanged: cvs.requestPaint()
    onAccentColorChanged: cvs.requestPaint()
    onSecondaryColorChanged: cvs.requestPaint()
    Component.onCompleted: syncCava()
    Component.onDestruction: { if (cavaBound) { cavaBound = false; Cava.unregisterConsumer(); } }

    FrameAnimation {
        running: vis.visible && vis.active && (vis.playing || !vis.settled)
        onTriggered: {
            const dt = Math.min(0.033, Math.max(0.004, frameTime));
            vis.phase += dt * (vis.playing ? 3.2 : 0.6);

            const raw = (vis.playing && Cava.barLevels && Cava.barLevels.length > 0) ? Cava.barLevels : null;
            const n = 24;
            const half = n / 2;
            const nv = vis.barLevels.slice();
            const np = vis.peakLevels.slice();
            let maxDelta = 0.0;

            for (let i = 0; i < n; i++) {
                const distFromMid = Math.abs(i - (half - 0.5)) / half;
                const env = 1.0 - 0.52 * distFromMid * distFromMid;
                let target = 0.08 * env;
                if (vis.playing) {
                    if (raw && raw.length > 0) {
                        const bin = Math.min(raw.length - 1, Math.floor(distFromMid * Math.min(raw.length, 16)));
                        const val = Number(raw[bin] || 0);
                        target = Math.max(0.08, Math.min(0.96, (val > 1.2 ? val / 100.0 : val) * 1.15 * env));
                    } else {
                        const w = 0.45 + 0.35 * Math.sin(vis.phase * 1.9 - distFromMid * 5.2)
                                       + 0.20 * Math.cos(vis.phase * 3.1 + i * 0.7);
                        target = Math.max(0.10, Math.min(0.92, w * env));
                    }
                }
                const rate = target > nv[i] ? 18.0 : 8.5;
                nv[i] = nv[i] + (target - nv[i]) * Math.min(1.0, dt * rate);
                np[i] = Math.max(nv[i], np[i] - dt * 0.55);
                if (!vis.playing) {
                    const d = Math.max(Math.abs(nv[i] - target), Math.abs(np[i] - target));
                    if (d > maxDelta) maxDelta = d;
                }
            }
            if (!vis.playing && maxDelta < 0.004) {
                for (let i = 0; i < n; i++) {
                    const distFromMid = Math.abs(i - (half - 0.5)) / half;
                    const rest = 0.08 * (1.0 - 0.52 * distFromMid * distFromMid);
                    nv[i] = rest;
                    np[i] = rest;
                }
                vis.settled = true;
            }
            vis.barLevels = nv;
            vis.peakLevels = np;
            cvs.requestPaint();
        }
    }

    Canvas {
        id: cvs
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const vals = vis.barLevels;
            const peaks = vis.peakLevels;
            const n = vals.length;
            if (n === 0 || width <= 4 || height <= 4) return;

            const ac = vis.accentColor;
            const ac2 = vis.secondaryColor;
            const midY = height * 0.5;

            if (vis.visStyle === 1) {
                // Smooth center-mirrored wave ribbon
                const step = width / Math.max(1, n - 1);
                const g = ctx.createLinearGradient(0, 0, width, 0);
                g.addColorStop(0.0, Qt.rgba(ac2.r, ac2.g, ac2.b, 0.72));
                g.addColorStop(0.5, Qt.rgba(ac.r, ac.g, ac.b, 0.96));
                g.addColorStop(1.0, Qt.rgba(ac2.r, ac2.g, ac2.b, 0.72));

                ctx.beginPath();
                for (let i = 0; i < n; i++) {
                    const x = i * step;
                    const y = midY - Math.max(2, vals[i] * (height * 0.45));
                    if (i === 0) ctx.moveTo(x, y);
                    else {
                        const px = (i - 1) * step;
                        const py = midY - Math.max(2, vals[i - 1] * (height * 0.45));
                        ctx.quadraticCurveTo(px, py, (px + x) * 0.5, (py + y) * 0.5);
                    }
                }
                for (let i = n - 1; i >= 0; i--) {
                    const x = i * step;
                    const y = midY + Math.max(2, vals[i] * (height * 0.45));
                    ctx.lineTo(x, y);
                }
                ctx.closePath();
                ctx.fillStyle = Qt.rgba(ac.r, ac.g, ac.b, 0.24);
                ctx.fill();
                ctx.strokeStyle = g;
                ctx.lineWidth = 1.8;
                ctx.stroke();
            } else {
                // Crisp center-mirrored rounded bars + glowing peak-hold dots
                const gap = 3.0;
                const bw = Math.max(2.5, (width - gap * (n - 1)) / n);
                for (let i = 0; i < n; i++) {
                    const x = i * (bw + gap);
                    const bh = Math.max(4, vals[i] * (height - 8));
                    const y = midY - bh * 0.5;
                    const dist = Math.abs(i - (n - 1) * 0.5) / (n * 0.5);
                    const col = Qt.rgba(
                        ac.r + (ac2.r - ac.r) * dist,
                        ac.g + (ac2.g - ac.g) * dist,
                        ac.b + (ac2.b - ac.b) * dist,
                        0.45 + 0.55 * vals[i]
                    );
                    const r = Math.min(bw * 0.5, bh * 0.5);
                    ctx.fillStyle = col;
                    ctx.beginPath();
                    ctx.roundedRect(x, y, bw, bh, r, r);
                    ctx.fill();

                    // Peak-hold tip caps
                    const ph = Math.max(4, peaks[i] * (height - 8));
                    ctx.fillStyle = Qt.rgba(ac.r, ac.g, ac.b, 0.85);
                    ctx.fillRect(x, midY - ph * 0.5 - 2.5, bw, 1.8);
                    ctx.fillRect(x, midY + ph * 0.5 + 0.8, bw, 1.8);
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            vis.visStyle = (vis.visStyle + 1) % 2;
            Sounds.playSfx("reusables/clickbutton/click.wav", 0.65);
        }
    }
}
