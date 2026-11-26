.pragma library

function seededRand(seed) {
    const s = Math.sin(seed * 12.9898 + 78.233) * 43758.5453;
    return s - Math.floor(s);
}

function buildCometArcSvg(svgOrigin, rx, ry, arcRad) {
    const steps = 18;
    let path = "";
    for (let k = 0; k <= steps; k++) {
        const ang = -arcRad + (k / steps) * arcRad;
        const px = Math.cos(ang) * rx + svgOrigin;
        const py = Math.sin(ang) * ry + svgOrigin;
        path += (k === 0 ? "M" : "L") + px.toFixed(1) + "," + py.toFixed(1);
    }
    return path;
}

function computeOuterSlot(idx, sig, totalOuter) {
    const count = Math.max(12, totalOuter || 14);
    const golden = idx * 2.39996323 + 0.65;
    const rankNorm = (idx + 0.5) / count;
    const clampedSig = Math.max(0.12, Math.min(0.96, (sig || 50) / 100.0));
    const sigNorm = 1.0 - clampedSig;
    const radialSpan = 355.0 + Math.max(0, count - 14) * 14.5;
    const r = 530.0 + (Math.sqrt(rankNorm) * 0.58 + sigNorm * 0.42) * radialSpan;
    return {
        x: Math.cos(golden) * r,
        y: Math.sin(golden) * r * 0.88
    };
}

function buildGalaxyData(nodes, cfg) {
    const stars = [];
    const nodeCount = Math.max(1, nodes.length);

    function nearestClusterId(sx, sy) {
        let bestId = "";
        let bestD2 = 1e12;
        for (let i = 0; i < nodes.length; i++) {
            const n = nodes[i];
            if (n.removing) continue;
            const dx = sx - n.homeX;
            const dy = sy - n.homeY;
            const d2 = dx * dx + dy * dy;
            if (d2 < bestD2) { bestD2 = d2; bestId = n.uid; }
        }
        return bestId;
    }

    stars.push({
        x: 0.0, y: 0.0,
        clusterId: "__hub__",
        size: 2.0, alpha: 0.0,
        twPhase: 0.0, twSpeed: 1.0
    });

    for (let i = 1; i < cfg.starPoolCount; i++) {
        const r1 = seededRand(i * 3.17 + 1.1);
        const r2 = seededRand(i * 5.73 + 2.3);
        const r3 = seededRand(i * 7.41 + 4.7);
        const r4 = seededRand(i * 11.13 + 8.9);

        let sx, sy, cId;
        if (i <= 165) {
            const golden = i * 2.39996323 + (r1 - 0.5) * 0.34;
            const rad = 138.0 + Math.sqrt(i / 165.0) * 540.0 + (r2 - 0.5) * 38.0;
            sx = Math.cos(golden) * rad;
            sy = Math.sin(golden) * rad * 0.90;
            cId = nearestClusterId(sx, sy);
        } else if (nodes.length > 0 && i <= 165 + nodeCount * 10) {
            const anchor = nodes[(i - 166) % nodeCount];
            cId = anchor.uid;
            const ang = r1 * Math.PI * 2.0;
            const spread = 36.0 + Math.pow(r2, 0.72) * 190.0;
            sx = anchor.homeX + Math.cos(ang) * spread;
            sy = anchor.homeY + Math.sin(ang) * spread * 0.90;
        } else {
            const arm = (i % 4) * (Math.PI * 0.5);
            const rad = 560.0 + Math.pow(r2, 0.78) * 560.0;
            const ang = arm + rad * 0.0026 + (r1 - 0.5) * 1.95;
            sx = Math.cos(ang) * rad;
            sy = Math.sin(ang) * rad * 0.88;
            cId = nearestClusterId(sx, sy);
        }

        const minCoreR = cfg.blackHoleCenterMode ? 132.0 : 78.0;
        const dCore = Math.hypot(sx, sy);
        if (dCore < minCoreR) {
            const ang = Math.atan2(sy || 0.4, sx || 0.7);
            sx = Math.cos(ang) * (minCoreR + 10.0 + r3 * 42.0);
            sy = Math.sin(ang) * (minCoreR + 10.0 + r3 * 42.0);
        }

        stars.push({
            x: sx, y: sy,
            clusterId: cId,
            size: 1.7 + Math.pow(r4, 2.2) * 3.1,
            alpha: 0.42 + r3 * 0.56,
            twPhase: r1 * Math.PI * 2.0,
            twSpeed: 0.75 + r2 * 1.45
        });
    }

    const edges = [];
    const innerCandidates = [];
    for (let i = 1; i < stars.length; i++) {
        const d = Math.hypot(stars[i].x, stars[i].y);
        if (d < 300.0) innerCandidates.push({ idx: i, d: d });
    }
    innerCandidates.sort(function(a, b) { return a.d - b.d; });
    for (let k = 0; k < Math.min(20, innerCandidates.length); k++) {
        const sb = stars[innerCandidates[k].idx];
        edges.push({
            ai: -1, bi: innerCandidates[k].idx,
            ax: 0, ay: 0, bx: sb.x, by: sb.y,
            len: Math.max(1.0, Math.hypot(sb.x, sb.y)),
            angDeg: Math.atan2(sb.y, sb.x) * 180.0 / Math.PI,
            clusterId: sb.clusterId,
            fromHub: true
        });
    }

    for (let i = 1; i < stars.length && edges.length < 680; i++) {
        const a = stars[i];
        let links = 0;
        for (let j = i + 1; j < stars.length && links < 3 && edges.length < 680; j++) {
            const b = stars[j];
            const sameCluster = (a.clusterId !== "" && a.clusterId === b.clusterId);
            const maxD = sameCluster ? 186.0 : 172.0;
            const dx = b.x - a.x;
            const dy = b.y - a.y;
            const d = Math.hypot(dx, dy);
            if (d > 34.0 && d < maxD) {
                edges.push({
                    ai: i, bi: j,
                    ax: a.x, ay: a.y, bx: b.x, by: b.y,
                    len: d,
                    angDeg: Math.atan2(dy, dx) * 180.0 / Math.PI,
                    clusterId: sameCluster ? a.clusterId : "",
                    fromHub: false
                });
                links++;
            }
        }
    }

    const ox = cfg.svgOrigin;
    const bgParts = [];
    for (let e = 0; e < edges.length; e++) {
        const ed = edges[e];
        bgParts.push(
            "M" + (ed.ax + ox).toFixed(1) + "," + (ed.ay + ox).toFixed(1)
            + "L" + (ed.bx + ox).toFixed(1) + "," + (ed.by + ox).toFixed(1)
        );
    }

    const packets = [];
    const edgeCount = Math.max(1, edges.length);
    for (let p = 0; p < cfg.packetPoolCount; p++) {
        const r1 = seededRand(p * 4.31 + 1.9);
        const r2 = seededRand(p * 6.73 + 5.1);
        const r3 = seededRand(p * 9.17 + 2.7);
        packets.push({
            edgeIdx: Math.floor(r1 * edgeCount) % edgeCount,
            t: r2,
            dir: (p % 2 === 0) ? 1 : -1,
            speed: 0.36 + r3 * 0.82,
            isGold: (p % 3 === 0),
            size: (p % 5 === 0) ? 5.2 : (3.0 + r3 * 1.6)
        });
    }

    const streaks = [];
    for (let s = 0; s < cfg.streakPoolCount; s++) {
        const r1 = seededRand(s * 5.13 + 3.3);
        const r2 = seededRand(s * 8.41 + 1.7);
        const r3 = seededRand(s * 12.19 + 4.9);
        streaks.push({
            edgeIdx: Math.floor(r1 * edgeCount) % edgeCount,
            t: r2,
            dir: (s % 2 === 0) ? 1 : -1,
            speed: 0.46 + r3 * 0.78,
            isGold: (s % 3 === 0)
        });
    }

    const flashes = [];
    for (let f = 0; f < cfg.flashPoolCount; f++) {
        flashes.push({ x: 0, y: 0, life: 0.0, maxLife: 0.48, isGold: false, active: false });
    }

    const bolts = [];
    for (let l = 0; l < cfg.lightningPoolCount; l++) {
        bolts.push({
            active: false,
            x: 0, y: 0,
            life: 0.0, maxLife: 0.42,
            big: false,
            radius: 260.0,
            angle: 0.0,
            flicker: 0.0
        });
    }

    return {
        stars: stars,
        edges: edges,
        bgConstellationSvg: bgParts.join(" "),
        packets: packets,
        streaks: streaks,
        flashes: flashes,
        lightnings: bolts
    };
}
