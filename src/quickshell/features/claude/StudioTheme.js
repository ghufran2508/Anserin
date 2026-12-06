.pragma library

// The Studio's colours for each agent. The panes are drawn in Claude's colours; for Antigravity every warm colour
// (Claude's orange and the brown-tinted greys) turns to the same blue family, keeping its lightness and alpha, so
// both panels have the same layout and contrast. Reds (deletions, warnings), greens and plain greys stay as they are.
//   color: Th.c(view.agent, "#E2774A")      // "claude" → as written, "antigravity" → blue
//   Th.name(agent), Th.cliName(agent)        // "Claude" / "Antigravity", "Claude Code" / "Antigravity CLI"

const cache = {};

function hexToRgba(hex) {
    const s = hex.replace("#", "");
    const a = s.length === 8 ? parseInt(s.substr(0, 2), 16) : 255;
    const o = s.length === 8 ? 2 : 0;
    return [parseInt(s.substr(o, 2), 16) / 255, parseInt(s.substr(o + 2, 2), 16) / 255, parseInt(s.substr(o + 4, 2), 16) / 255, a];
}
function rgbToHsl(r, g, b) {
    const mx = Math.max(r, g, b), mn = Math.min(r, g, b), l = (mx + mn) / 2;
    if (mx === mn) return [0, 0, l];
    const d = mx - mn, s = l > 0.5 ? d / (2 - mx - mn) : d / (mx + mn);
    let h = mx === r ? (g - b) / d + (g < b ? 6 : 0) : (mx === g ? (b - r) / d + 2 : (r - g) / d + 4);
    return [h * 60, s, l];
}
function hslToRgb(h, s, l) {
    const k = n => (n + h / 30) % 12, a = s * Math.min(l, 1 - l);
    const f = n => l - a * Math.max(-1, Math.min(k(n) - 3, Math.min(9 - k(n), 1)));
    return [f(0), f(8), f(4)];
}
function hex2(v) { const s = Math.round(Math.max(0, Math.min(255, v))).toString(16).toUpperCase(); return s.length < 2 ? "0" + s : s; }

function blue(hex) {
    const [r, g, b, a] = hexToRgba(hex);
    let [h, s, l] = rgbToHsl(r, g, b);
    // only warm colours change: not plain greys, reds (h < 11) or greens
    if (s < 0.02 || h < 11 || h > 60) return hex;
    if (s >= 0.45 && l < 0.85) {          // the accent family (#E2774A → #5B8DEF, #FFAA7A → #8AB4FF)
        h = 220; s = Math.min(1, s * 1.12); l = Math.min(0.92, l * 1.1);
    } else {                               // tinted greys, near-white text, dark surfaces
        h = 222; s = l > 0.85 ? Math.max(s, 0.5) : Math.min(0.42, s * 2.1);
    }
    const [nr, ng, nb] = hslToRgb(h, s, l);
    return "#" + (a < 255 ? hex2(a) : "") + hex2(nr * 255) + hex2(ng * 255) + hex2(nb * 255);
}

function c(agent, hex) {
    if (agent !== "antigravity") return hex;
    if (cache[hex] === undefined) cache[hex] = blue(hex);
    return cache[hex];
}
function name(agent) { return agent === "antigravity" ? "Antigravity" : "Claude"; }
function cliName(agent) { return agent === "antigravity" ? "Antigravity CLI" : "Claude Code"; }
