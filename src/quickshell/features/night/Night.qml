pragma Singleton
import QtQuick
import Quickshell
import "../../"
import "."

// The night looks of the two edge panels: which one each panel wears, and the colours they share. A night is dark in
// Light mode too, so its text does not follow the theme; only the accent does (made lighter when it is too dark to see).
//   settings.json: panel.looks.hub and panel.looks.control, "default" or the id of a look below
Singleton {
    id: root

    readonly property var looks: ({
        hub: [{ id: "default", name: "Default" }, { id: "horizon", name: "Horizon" }, { id: "goose", name: "Goose" }, { id: "planet", name: "Planet" }],
        control: [{ id: "default", name: "Default" }, { id: "horizon", name: "Horizon" }, { id: "fox", name: "Fox" }, { id: "moon", name: "Moon" }]
    })
    readonly property var names: ({ hub: "Hub", control: "Control Center" })
    readonly property string hub: look("hub")
    readonly property string control: look("control")
    function look(panel) {
        const id = Config.getSetting("panel.looks." + panel, "default");
        return looks[panel].some(x => x.id === id) ? id : "default";
    }
    function wear(panel, id) { if (look(panel) !== id) Config.setSetting("panel.looks." + panel, id); }

    // the room a look needs on the screen: the panel's window (Main.qml) as tall as the screen, wide enough for its light
    function wide(id, w) { return id === "goose" || id === "fox" ? w : Math.min(w, id === "planet" || id === "moon" ? 1420 : 850); }
    function room(panel, t, w, h) {
        const id = panel === "controlcenter" ? control : panel === "blankpanel" ? hub : "default";
        if (!t || id === "default") return t;
        const own = panel === "controlcenter" && id === "horizon" ? 720 : wide(id, w);
        return Object.assign({}, t, { w: own, h: h, rx: panel === "blankpanel" ? 0 : w - own, ry: 0 });
    }
    // how long a look takes to open: Horizon grows out of a star, the others fade in
    function opening(id) { return id === "horizon" ? 700 : 340; }

    // the song the Music page was last seen on, and its cover: another one is flown to when it is next looked at
    property string songSeen: ""
    property string coverSeen: ""

    // ---------- Edit panel ----------
    property bool editing: false
    property string editPanel: "hub"     // the panel it was opened from, and goes back to
    property string editScreen: ""
    signal editFinished(string panel, string screenName)
    function startEdit(panel, screenName) { editPanel = panel; editScreen = screenName || ""; editing = true; }
    function endEdit() { if (editing) { editing = false; editFinished(editPanel, editScreen); } }

    // ---------- sparks and the like, at a point of some item (NightFx of the panel it is in) ----------
    function fx(item, x, y, f) {
        for (let p = item; p; p = p.parent) if (p.nightFx) { const at = item.mapToItem(p.nightFx, x, y); f(p.nightFx, at.x, at.y); return; }
    }
    function burst(item, x, y, n, v, s, from) { fx(item, x, y, (l, a, b) => l.burst(a, b, n, v, s, from)); }
    function gather(item, x, y, n, r) { fx(item, x, y, (l, a, b) => l.gather(a, b, n, r)); }
    function dust(item, x, y, v) { fx(item, x, y, (l, a, b) => { l.dust(a, b, v); l.dust(a, b, v); }); }
    function ring(item, x, y, r1, r0) { fx(item, x, y, (l, a, b) => l.ring(a, b, r1, r0)); }
    function gust(item, x, y) { fx(item, x, y, (l, a, b) => l.gust(a, b)); }
    function comet(fromItem, fx0, fy0, toItem, tx0, ty0, ms, s, bendY, onEnd) {
        for (let p = fromItem; p; p = p.parent) if (p.nightFx) {
            const a = fromItem.mapToItem(p.nightFx, fx0, fy0), c = toItem.mapToItem(p.nightFx, tx0, ty0);
            p.nightFx.comet(a.x, a.y, c.x, c.y, (a.x + c.x) / 2, (a.y + c.y) / 2 + (bendY !== undefined ? bendY : -60), ms, s, onEnd ? () => onEnd(p.nightFx, c.x, c.y) : null);
            return;
        }
    }

    // ---------- colours ----------
    readonly property var horizonDefaults: ({
        spread: 0.30,
        rim: 0.60,
        wave: 0.00,
        cornerStars: 0.00,
        tileBorder: 0.72,
        starSliders: 0.88,
        headerStars: 1.00
    })
    readonly property var horizon: {
        const stored = Config.getSetting("panel.horizon", {}) || {};
        return {
            spread: stored.spread !== undefined ? Math.max(0, Math.min(1, Number(stored.spread))) : horizonDefaults.spread,
            rim: stored.rim !== undefined ? Math.max(0, Math.min(1, Number(stored.rim))) : horizonDefaults.rim,
            wave: stored.wave !== undefined ? Math.max(0, Math.min(1, Number(stored.wave))) : horizonDefaults.wave,
            cornerStars: stored.cornerStars !== undefined ? Math.max(0, Math.min(1, Number(stored.cornerStars))) : horizonDefaults.cornerStars,
            tileBorder: stored.tileBorder !== undefined ? Math.max(0, Math.min(1, Number(stored.tileBorder))) : horizonDefaults.tileBorder,
            starSliders: stored.starSliders !== undefined ? Math.max(0, Math.min(1, Number(stored.starSliders))) : horizonDefaults.starSliders,
            headerStars: stored.headerStars !== undefined ? Math.max(0, Math.min(1, Number(stored.headerStars))) : horizonDefaults.headerStars
        };
    }
    function setHorizon(key, value) {
        const v = Math.max(0, Math.min(1, Math.round(Number(value) * 100) / 100));
        Config.setSetting("panel.horizon." + key, v);
    }
    function resetHorizon() {
        Config.setSetting("panel.horizon", Object.assign({}, horizonDefaults));
    }

    readonly property color accent: {
        const c = ThemeBackend.mauve, lum = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b, k = lum < 0.6 ? (0.6 - lum) / (1 - lum) : 0;
        return Qt.rgba(c.r + (1 - c.r) * k, c.g + (1 - c.g) * k, c.b + (1 - c.b) * k, 1);
    }
    function shiftShade(hueDeg, satDelta, lumDelta) {
        const sp = horizon.spread;
        if (sp <= 0.001) return accent;
        const h0 = accent.hslHue < 0 ? 0.56 : accent.hslHue;
        const s0 = accent.hslSaturation;
        const l0 = accent.hslLightness;
        const h = (((h0 + (hueDeg * sp) / 360) % 1) + 1) % 1;
        const satBoost = s0 < 0.18 ? sp * 0.12 : 0;
        const s = Math.max(0.08, Math.min(0.92, s0 + satDelta * sp + satBoost));
        const l = Math.max(0.62, Math.min(0.88, l0 + lumDelta * sp));
        return Qt.hsla(h, s, l, 1);
    }
    function paleOf(c) { return Qt.rgba((c.r + 1) / 2, (c.g + 1) / 2, (c.b + 1) / 2, 1); }
    readonly property color shadeMain: accent
    readonly property color shadeCool: shiftShade(36, 0.05, -0.025)
    readonly property color shadeMint: shiftShade(-31, 0.04, 0.02)
    readonly property color shadeWarm: shiftShade(-52, -0.08, 0.075)
    readonly property color shadeDusk: shiftShade(56, 0.04, 0.025)
    readonly property color pale: Qt.rgba((accent.r + 1) / 2, (accent.g + 1) / 2, (accent.b + 1) / 2, 1)
    readonly property color ink: "#07090e"
    readonly property color text: "#f1f5f6"
    readonly property color sub: Qt.rgba(225 / 255, 234 / 255, 238 / 255, 0.68)
    readonly property color dim: Qt.rgba(225 / 255, 234 / 255, 238 / 255, 0.40)
    readonly property color hair: Qt.rgba(225 / 255, 234 / 255, 238 / 255, 0.13)
    readonly property color veil: Qt.rgba(1, 1, 1, 0.05)
    readonly property color veilHover: Qt.rgba(1, 1, 1, 0.10)
    readonly property string font: gsf.status === FontLoader.Ready ? gsf.name : ThemeBackend.fontFamily
    readonly property string shaders: "file://" + Caching.anserinDir + "/assets/shaders/night/"
    // fast out, then settling: the curve most things in these looks move on
    readonly property var out: [0.16, 1, 0.3, 1, 1, 1]
    readonly property var spring: [0.3, 1.45, 0.5, 1, 1, 1]

    // loaded the first time a night look is worn, and kept
    readonly property bool wanted: hub !== "default" || control !== "default" || editing || PanelLayout.editing
                                   || Object.keys(PanelLayout.modules).some(id => PanelLayout.style(id) === "horizon")
    function loadFont() { if (wanted) gsf.source = "file://" + Caching.anserinDir + "/assets/fonts/GoogleSansFlex.ttf"; }
    onWantedChanged: loadFont()
    Component.onCompleted: loadFont()
    FontLoader { id: gsf }
}
