import QtQuick
import "../../../"
import "RadarMath.js" as RadarMath

Canvas {
    id: radarCanvas
    property var hostView: null

    onPaint: {
        const ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        if (width <= 0 || height <= 0 || !hostView) return;

        const vw = width;
        const vh = height;
        const cz = hostView.camZ;
        const tx = vw * 0.5 - hostView.camX * cz;
        const ty = vh * 0.5 - hostView.camY * cz;
        const hx = hostView.hostWorldX;
        const hy = hostView.hostWorldY;
        const c = hostView.accentColor;

        function strokeSmoothCurve(pts) {
            RadarMath.strokeSmoothCurve(ctx, pts);
        }

        ctx.save();
        ctx.translate(tx, ty);
        ctx.scale(cz, cz);

        // 1. 4 Concentric Radar Rings anchored at world Host (40, 40)
        const radii = hostView.ringRadii;
        const intro = hostView.introProg;
        for (let i = 0; i < radii.length; i++) {
            const r = radii[i] * (0.35 + 0.65 * intro);
            ctx.beginPath();
            ctx.arc(hx, hy, r, -0.22, Math.PI * 0.72);
            ctx.lineWidth = (i === 1 || i === 2) ? (1.35 / cz) : (1.0 / cz);
            if (i % 2 === 1) ctx.setLineDash([5, 6]);
            else ctx.setLineDash([]);
            ctx.strokeStyle = Qt.rgba(c.r, c.g, c.b, ((i === 2) ? 0.26 : (i === 1 ? 0.22 : 0.15)) * intro);
            ctx.stroke();
        }
        ctx.setLineDash([]);

        // Subtle extension arcs beyond Ring 5 when scrolled far right
        const farReach = hostView.scrollX + vw + 180;
        for (let r = 685; r < farReach; r += 110) {
            ctx.beginPath();
            ctx.arc(hx, hy, r, -0.18, Math.PI * 0.56);
            ctx.lineWidth = 0.85 / cz;
            ctx.setLineDash([3, 8]);
            ctx.strokeStyle = Qt.rgba(c.r, c.g, c.b, 0.09 * intro);
            ctx.stroke();
        }
        ctx.setLineDash([]);

        // 2. Persistent curved tether lines from Host rim to ALL active connected nodes
        const tetherReveal = Math.max(0.0, Math.min(1.0, hostView.openTetherProg));
        if (tetherReveal > 0.005) {
            for (let i = 0; i < hostView._nodes.length; i++) {
                const cn = hostView._nodes[i];
                if (!cn.connected || cn.removing || cn.appear < 0.05) continue;
                if (hostView.phase === "pullToRing2" && hostView.actionTargetId === cn.uid) continue;

                const connPath = hostView.buildSmoothAvoidancePath(hx, hy, cn.x, cn.y, cn.uid);
                if (connPath.pts.length >= 2 && connPath.totalLen > 1.0) {
                    const drawPts = (tetherReveal < 0.999)
                        ? RadarMath.slicePolylineByLen(connPath, connPath.totalLen * tetherReveal)
                        : connPath.pts;

                    if (drawPts.length >= 2) {
                        const dimFactor = hostView.phase === "zoomIn" ? 0.22 : (hostView.phase !== "idle" ? 0.45 : 1.0);
                        strokeSmoothCurve(drawPts);
                        ctx.lineWidth = 5.5 / cz;
                        ctx.lineCap = "round";
                        ctx.strokeStyle = Qt.rgba(c.r, c.g, c.b, 0.16 * dimFactor);
                        ctx.stroke();

                        strokeSmoothCurve(drawPts);
                        ctx.lineWidth = 2.0 / cz;
                        ctx.strokeStyle = Qt.rgba(c.r, c.g, c.b, 0.78 * dimFactor);
                        ctx.stroke();

                        if (tetherReveal < 0.995) {
                            const tip = drawPts[drawPts.length - 1];
                            ctx.beginPath();
                            ctx.arc(tip.x, tip.y, 3.2 / cz, 0, Math.PI * 2);
                            ctx.fillStyle = Qt.rgba(1.0, 1.0, 0.94, 0.85 * dimFactor);
                            ctx.fill();
                        }
                    }
                }
            }
        }

        // 3. Smooth 60FPS Marching Dashed Hover Curve avoiding all pills
        if (hostView.phase === "idle" && hostView.hoveredId !== "") {
            const hIdx = hostView.findNodeIdx(hostView.hoveredId);
            if (hIdx >= 0 && !hostView._nodes[hIdx].connected) {
                const target = hostView._nodes[hIdx];
                const hoverPath = hostView.buildSmoothAvoidancePath(hx, hy, target.x, target.y, target.uid);
                if (hoverPath.pts.length >= 2) {
                    strokeSmoothCurve(hoverPath.pts);
                    ctx.lineWidth = 3.2;
                    ctx.strokeStyle = Qt.rgba(c.r, c.g, c.b, 0.13);
                    ctx.stroke();

                    strokeSmoothCurve(hoverPath.pts);
                    ctx.setLineDash([7, 6]);
                    ctx.lineDashOffset = -hostView.dashOffsetTime * 44.0;
                    ctx.lineWidth = 1.65;
                    ctx.strokeStyle = Qt.rgba(c.r, c.g, c.b, 0.76);
                    ctx.stroke();
                    ctx.setLineDash([]);
                }
            }
        }

        // 4. Active Click Slither Beam / Zoomed Link / Wrong-Pwd Red Retract
        if (hostView.phase !== "idle" && hostView.phase !== "panToHost" && hostView.phase !== "dwellAtHost" && hostView.actionTargetId !== "") {
            let segPts = [];
            if (hostView._cachedBeam && hostView._cachedBeam.uid === hostView.actionTargetId) {
                segPts = hostView._cachedBeam.segPts;
            } else {
                const aIdx = hostView.findNodeIdx(hostView.actionTargetId);
                if (aIdx >= 0) {
                    const target = hostView._nodes[aIdx];
                    const path = hostView.buildSmoothAvoidancePath(hx, hy, target.x, target.y, target.uid);
                    if (path.pts.length >= 2 && path.totalLen > 1.0) {
                        let frac = 1.0;
                        if (hostView.phase === "slither") frac = hostView.slitherProg;
                        else if (hostView.phase === "retractError") frac = hostView.retractProg;
                        const drawLen = path.totalLen * Math.max(0.0, Math.min(1.0, frac));
                        if (drawLen > 1.0) segPts = RadarMath.slicePolylineByLen(path, drawLen);
                    }
                }
            }
            if (segPts.length >= 2) {
                const isErr = (hostView.failedRedId !== "" && hostView.failedRedId === hostView.actionTargetId);
                const beamCol = isErr ? ThemeBackend.red : c;

                strokeSmoothCurve(segPts);
                ctx.lineWidth = 6.0 / cz;
                ctx.lineCap = "round";
                ctx.strokeStyle = Qt.rgba(beamCol.r, beamCol.g, beamCol.b, 0.22);
                ctx.stroke();

                strokeSmoothCurve(segPts);
                ctx.lineWidth = 2.4 / cz;
                ctx.strokeStyle = Qt.rgba(beamCol.r, beamCol.g, beamCol.b, 0.94);
                ctx.stroke();

                const tip = segPts[segPts.length - 1];
                ctx.beginPath();
                ctx.arc(tip.x, tip.y, 4.4 / cz, 0, Math.PI * 2);
                ctx.fillStyle = isErr ? ThemeBackend.red : Qt.rgba(1.0, 1.0, 0.94, 0.95);
                ctx.fill();
            }
        }

        // 5. Impact Halo when slither hits pill
        if (hostView.impactPulseId !== "") {
            const iIdx = hostView.findNodeIdx(hostView.impactPulseId);
            if (iIdx >= 0) {
                const n = hostView._nodes[iIdx];
                const p = hostView.impactPulseProg;
                ctx.beginPath();
                ctx.arc(n.x, n.y, (18 + p * 38), 0, Math.PI * 2);
                ctx.lineWidth = 2.2 / cz;
                ctx.strokeStyle = Qt.rgba(c.r, c.g, c.b, (1.0 - p) * 0.72);
                ctx.stroke();
            }
        }

        ctx.restore();
    }
}
