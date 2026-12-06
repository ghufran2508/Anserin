.pragma library

// Small easing helpers for the Antigravity intro: everything there is a pure function of one time value (ms),
// so it can be played, paused and scrubbed.

function clamp01(v) { return v < 0 ? 0 : (v > 1 ? 1 : v); }
// 0..1 progress of t between a and b
function seg(t, a, b) { return clamp01((t - a) / Math.max(1, b - a)); }
function outCubic(u) { const v = 1 - u; return 1 - v * v * v; }
function inCubic(u) { return u * u * u; }
function inQuad(u) { return u * u; }
function outQuad(u) { return 1 - (1 - u) * (1 - u); }
function inOutCubic(u) { return u < 0.5 ? 4 * u * u * u : 1 - Math.pow(-2 * u + 2, 3) / 2; }
function inOutSine(u) { return -(Math.cos(Math.PI * u) - 1) / 2; }
function outBack(u, s) { const c1 = s === undefined ? 1.7 : s; const c3 = c1 + 1; const v = u - 1; return 1 + c3 * v * v * v + c1 * v * v; }
// a damped wobble: starts at 1, swings and settles to 0
function wobble(u, swings) { return Math.exp(-5 * u) * Math.cos(u * Math.PI * 2 * (swings || 2.5)); }

// CSS-style cubic-bezier(x1, y1, x2, y2) at u (the wallpaper reveal uses 0.22, 0, 0.12, 1)
function bezier(u, x1, y1, x2, y2) {
    if (u <= 0) return 0;
    if (u >= 1) return 1;
    let s = u;
    for (let i = 0; i < 8; i++) {
        const x = 3 * (1 - s) * (1 - s) * s * x1 + 3 * (1 - s) * s * s * x2 + s * s * s - u;
        const dx = 3 * (1 - s) * (1 - s) * x1 + 6 * (1 - s) * s * (x2 - x1) + 3 * s * s * (1 - x2);
        if (Math.abs(x) < 1e-5 || Math.abs(dx) < 1e-6) break;
        s = Math.min(1, Math.max(0, s - x / dx));
    }
    return 3 * (1 - s) * (1 - s) * s * y1 + 3 * (1 - s) * s * s * y2 + s * s * s;
}

// a repeatable random number in 0..1 for an index (shards must fly the same way every time)
function rand(i, salt) {
    const x = Math.sin((i + 1) * 127.1 + (salt || 0) * 311.7) * 43758.5453;
    return x - Math.floor(x);
}
