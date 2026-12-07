import QtQuick
import "../../"
import "."

// The small living things of a panel: sparks where something is pressed, dust under what is dragged, a ring, a glow.
// One of these lies over each panel (its `nightFx`); Night.burst() and the like find it. It only runs while something
// is alive on it, and what it has used is used again.
Item {
    id: root
    anchors.fill: parent
    z: 60
    property var live: []
    property var spare: ({ dot: [], star: [], ring: [], glow: [] })
    property bool busy: false
    onVisibleChanged: if (!visible) clear()
    Component.onDestruction: {
        clear();
        for (const k in spare) {
            for (const it of spare[k]) if (it) it.destroy();
            spare[k] = [];
        }
    }
    Component { id: dotC; Rectangle { width: 4; height: 4; radius: 2; color: Night.pale } }
    Component { id: starC; NightStar { size: 10; lit: false } }
    Component { id: ringC; Rectangle { color: "transparent"; radius: width / 2; border.width: 1.4; border.color: Night.pale } }
    Component { id: glowC; NightStar { size: 60; star: 0 } }
    readonly property var kinds: ({ dot: dotC, star: starC, ring: ringC, glow: glowC })

    function r(a, b) { return a + Math.random() * (b - a); }
    function add(p) {
        if (!visible || live.length > 150) return;
        p.item = spare[p.kind].pop() || kinds[p.kind].createObject(root);
        p.t = -(p.wait || 0);
        p.item.visible = false;
        live.push(p);
        busy = true;
    }
    function clear() {
        for (const p of live) { p.item.visible = false; spare[p.kind].push(p.item); }
        live = [];
        busy = false;
    }
    FrameAnimation { running: root.busy && root.visible; onTriggered: root.step(Math.max(0.001, Math.min(0.04, frameTime))) }
    function step(dt) {
        const cur = live;
        live = [];
        const kept = [];
        for (const p of cur) {
            const it = p.item;
            p.t += dt;
            const u = p.t / p.life;
            if (u >= 1) { it.visible = false; spare[p.kind].push(it); if (p.onEnd) p.onEnd(p.cx, p.cy); continue; }
            kept.push(p);
            if (u < 0) continue;
            if (p.kind === "ring") {
                const e = 1 - Math.pow(1 - u, 3), rr = p.r0 + (p.r1 - p.r0) * e;
                it.width = it.height = rr * 2;
                it.opacity = p.o * (1 - u) * (1 - u);
            } else if (p.kind === "glow") {
                it.scale = p.s / 60;
                it.opacity = p.o * (1 - u) * (1 - u);
            } else if (p.comet) {
                const q = u * u, m = 1 - q;
                p.x = m * m * p.ax + 2 * m * q * p.bx + q * q * p.cx;
                p.y = m * m * p.ay + 2 * m * q * p.by + q * q * p.cy;
                it.scale = Math.max(0.1, p.s / 10);
                it.opacity = u > 0.8 ? (1 - u) / 0.2 : 1;
                it.rotation = u * 220;
                if (Math.random() < 0.55) dust(p.x, p.y, 10, 0.7);
            } else {
                const d = Math.exp(-dt * (p.drag || 0));
                p.vx *= d; p.vy = p.vy * d + (p.fall || 0) * dt;
                p.x += p.vx * dt; p.y += p.vy * dt;
                it.scale = p.kind === "star" ? Math.max(0.05, p.s / 10 * (1 - u * u)) : p.s / 2;
                it.opacity = (1 - u) * p.o;
                if (p.kind === "star") it.rotation = u * (p.spin || 0) * 57;
            }
            it.x = p.x - it.width / 2; it.y = p.y - it.height / 2;
            it.visible = true;
        }
        live = kept.concat(live);
        if (!live.length) busy = false;
    }

    function comet(ax, ay, cx, cy, bx, by, ms, s, onEnd) {
        add({ kind: "star", comet: true, ax: ax, ay: ay, bx: bx !== undefined ? bx : (ax + cx) / 2, by: by !== undefined ? by : (ay + cy) / 2 - 60, cx: cx, cy: cy, x: ax, y: ay, s: s || 12, o: 1, life: (ms || 520) / 1000, onEnd: onEnd });
    }

    function dust(x, y, v, o) { v = v || 16; add({ kind: "dot", x: x + r(-2, 2), y: y + r(-2, 2), vx: r(-v, v), vy: r(-v, v) + 5, s: r(0.6, 1.3), o: o || 0.75, life: r(0.4, 0.9) }); }
    function burst(x, y, n, v, s, from) {
        const a0 = r(0, 6.3);
        n = n || 7; v = v || 120; s = s || 7; from = from || 0;
        for (let i = 0; i < n; i++) {
            const a = a0 + i / n * 6.283 + r(-0.25, 0.25), q = v * r(0.55, 1.1);
            add({ kind: "star", x: x + Math.cos(a) * from, y: y + Math.sin(a) * from, vx: Math.cos(a) * q, vy: Math.sin(a) * q, drag: 4.2, fall: 60, s: s * r(0.6, 1.15), o: 0.95, spin: r(-1.6, 1.6), life: r(0.42, 0.78) });
        }
    }
    function gather(x, y, n, rr) {
        for (let i = 0; i < n; i++) {
            const a = i / n * 6.283 + r(-0.2, 0.2), q = rr * r(0.8, 1.2), l = r(0.28, 0.42);
            add({ kind: "star", x: x + Math.cos(a) * q, y: y + Math.sin(a) * q, vx: -Math.cos(a) * q / l, vy: -Math.sin(a) * q / l, s: 5, o: 0.7, spin: 1, life: l });
        }
    }
    function ring(x, y, r1, r0, o, life) { add({ kind: "ring", x: x, y: y, r0: r0 || 8, r1: r1 || 44, o: o || 0.7, life: life || 0.6 }); }
    function glow(x, y, rr, o, life) { add({ kind: "glow", x: x, y: y, s: rr || 60, o: o || 0.4, life: life || 0.6 }); }
    // snow taken up by the wind
    function gust(x, y) { for (let i = 0; i < 26; i++) add({ kind: "dot", x: x, y: y, vx: r(40, 230), vy: r(-70, 60), s: r(0.8, 2.8) / 1.4, o: 0.9, life: r(0.7, 1.6) }); }
    // out in all directions, then through the curtain of light from end to end
    function spread(x, y, left, right) {
        burst(x, y, 12, 150, 7);
        glow(x, y, 90, 0.5, 0.7);
        for (let i = 0; i < 90; i++) {
            const side = Math.random() < 0.5 ? -1 : 1, d = Math.pow(Math.random(), 0.8) * 330, px = x + side * d;
            if (px < left + 30 || px > right - 24) continue;
            const star = Math.random() < 0.2;
            add({ kind: star ? "star" : "dot", x: px, y: y + r(-96, 44) * Math.min(1, 0.25 + d / 160), vx: side * r(8, 38), vy: r(-30, -4), drag: 0.8, s: star ? r(4, 7) : r(0.7, 1.5), o: r(0.4, 0.95), spin: 1, life: r(0.7, 1.7), wait: d / 420 });
        }
    }
}
