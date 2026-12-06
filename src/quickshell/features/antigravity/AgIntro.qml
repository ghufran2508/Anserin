import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import "AgEase.js" as E

// The Antigravity panel's launch intro, inside the card, after it has opened:
// 1. the mark's outline is drawn (glowing, in its colours, a bright pen stretch at the tip) while the mark drifts up into
//    place; ANTIGRAVITY rises letter by letter beneath it; then the mark lifts and crouches a little (wind-up);
// 2. snap! the mark drops onto the name in one quick, soft move (fast away, eased in), the name is gone, the mark fills with colour there, and
//    at the same moment a big "Good <time>, <name>" springs in above it; the mark squashes 6 % and springs back once;
//    one second on stage: a slow float, a light running through the letters, then 300 ms of gathering in and glowing;
// 3. greeting and mark come apart into coloured lines of light that slam into the corners of the panel's layout;
// 4. white lines draw the layout out of those hits, then the panel opens from every hit at once, each a circle growing
//    on the wallpaper reveal's curve (3000 ms); circles that meet merge, with one rim round the outside of them all.
// Everything is a function of t (ms), so the owner plays it with one clock and can scrub it.
Item {
    id: intro

    property real t: 0
    property string userName: ""
    property var frameRects: []          // the real panel's boxes, in this item's pixels (see AgWireframe)
    property var frameDetails: []
    property real cardRadius: 22
    property int hourOverride: -1        // for previews; -1 = now
    // the reveal's shader: the shell passes an absolute file:// URL (it does not load files outside src/quickshell)
    property url revealShader: Qt.resolvedUrl("../../../assets/shaders/transitions/ag_hits_reveal.frag.qsb")
    // sound files under assets/sounds/ (made by dev/tools/make-antigravity-sfx.py); hits play in order, one per hit
    property var sfx: defaultSfx
    readonly property var defaultSfx: ({
        draw: "antigravity/clean/draw.wav", snap: "antigravity/clean/snap.wav", burst: "antigravity/clean/burst.wav",
        hits: [1, 2, 3, 4, 5, 6, 7].map(n => "antigravity/clean/hit" + n + ".wav")   // H, He | Li, Be, B, C, N
    })

    // beats (ms)
    readonly property real tDrawEnd: 1100
    readonly property real tDive: tDrawEnd + 450      // after a short lift (wind-up) once the outline is closed
    readonly property real tSnap: tDive + 260         // the move is over; it looks landed ~120 ms in
    readonly property real tLand: tDive + 120
    readonly property real tGreet: tDive + 40
    readonly property real tShatter: tLand + 1000     // one second on stage, the last 300 ms charging
    readonly property real tReveal: tShatter + 2000
    readonly property real revealMs: 3000
    readonly property real endT: tReveal + revealMs

    // sound cues (files under assets/sounds/), played by the owner when t passes them while playing forwards
    readonly property var cues: {
        const out = [
            { at: 0, file: sfx.draw, vol: 0.45 },
            { at: tDive + 110, file: sfx.snap, vol: 0.6 },
            { at: tShatter, file: sfx.burst, vol: 0.5 }       // the reveal itself is silent
        ];
        // the hit ticks walk the table (H, He | Li ... N) evenly from the first hit to the last (the 28 hits land within ~300 ms)
        const hs = streaks.hits;
        const n = sfx.hits.length;
        if (hs.length && n) {
            const first = Math.min(...hs), span = Math.max(...hs) - first;
            for (let k = 0; k < n; k++)
                out.push({ at: first + (n > 1 ? span * k / (n - 1) : 0), file: sfx.hits[k], vol: 0.4 - k * 0.02 });
        }
        return out;
    }

    readonly property string greetingText: {
        const h = hourOverride >= 0 ? hourOverride : new Date().getHours();
        if (h >= 6 && h < 12) return "Good morning,";
        if (h >= 12 && h < 17) return "Good afternoon,";
        if (h >= 17 && h < 21) return "Good evening,";
        return "Good night,";
    }

    readonly property string fontFamily: "Google Sans"
    readonly property bool revealing: t >= tReveal && t < endT

    // ---- hero geometry (hero pixels) ----
    readonly property real heroW: 900
    readonly property real heroH: 300
    readonly property real logoSize: 128
    readonly property real logoStart: 22
    readonly property real wordY: 166
    readonly property real logoLand: 116                 // the mark's middle sits where the name's middle was
    readonly property real diveP: E.seg(t, tDive, tSnap)
    readonly property real diveE: E.bezier(diveP, 0.45, 0.0, 0.15, 1.0)                     // quick off, soft landing
    // while the outline is drawn the mark drifts up into place and grows 94 -> 100 %
    readonly property real arrive: E.outCubic(E.seg(t, 0, tDrawEnd + 250))
    // wind-up: once the outline is closed it rises a little and crouches, then dives from there
    readonly property real lift: E.inOutSine(E.seg(t, tDrawEnd + 100, tDive)) * (1 - E.seg(t, tDive, tDive + 60))
    readonly property real liftTop: 10                                                      // px above logoStart at the top
    readonly property real logoY: (logoStart - liftTop * E.inOutSine(E.seg(t, tDrawEnd + 100, tDive)) + 10 * (1 - arrive)) * (1 - diveE)
                                  + logoLand * diveE + breathe
    readonly property real stretch: Math.sin(Math.PI * diveE) * (1 - diveP)                // a little longer while it moves
    // landing: squashes 6 % and springs back once (positive = squashed, negative = a little tall)
    readonly property real land: {
        const u = E.seg(t, tLand - 10, tLand + 420);
        return u <= 0 || u >= 1 ? 0 : Math.exp(-2.2 * u) * Math.sin(Math.PI * 2.2 * u) * (1 - u * u * u * u) / 0.637;   // peak 1, rebound -0.31
    }
    // on stage: a slow float that eases in after the landing and out for the charge
    readonly property real breathe: -3 * Math.sin(2 * Math.PI * Math.max(0, t - tLand - 350) / 1400)
                                    * E.inOutSine(E.seg(t, tLand + 350, tLand + 550)) * (1 - E.seg(t, tShatter - 300, tShatter - 200))
    readonly property real charge: E.inQuad(E.seg(t, tShatter - 300, tShatter))
    readonly property real gone: E.seg(t, tShatter, tShatter + 90)

    Item {
        id: stage
        anchors.fill: parent

        // card background with faint drifting stars
        Rectangle {
            anchors.fill: parent
            radius: intro.cardRadius
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#0C0F16" }
                GradientStop { position: 0.55; color: "#08090D" }
                GradientStop { position: 1.0; color: "#050608" }
            }
            border.width: 1
            border.color: "#3346608F"
        }
        Item {
            anchors.fill: parent
            opacity: E.seg(intro.t, 0, 700)
            Repeater {
                model: 70
                delegate: Rectangle {
                    required property int index
                    readonly property real depth: 0.3 + E.rand(index, 11) * 0.7
                    readonly property real d: 0.8 + depth * 1.6
                    x: ((E.rand(index, 12) * intro.width - intro.t * 0.006 * depth) % intro.width + intro.width) % intro.width
                    y: E.rand(index, 13) * intro.height
                    width: d; height: d; radius: d / 2
                    color: index % 7 === 0 ? "#BFD3FF" : "white"
                    opacity: depth * (0.25 + 0.3 * (0.5 + 0.5 * Math.sin(intro.t * 0.0021 + index * 1.7)))
                }
            }
        }

        // the light that sweeps across while the name settles
        Item {
            anchors.fill: parent
            clip: true
            readonly property real p: E.inOutSine(E.seg(intro.t, intro.tDrawEnd + 50, intro.tDrawEnd + 850))
            visible: p > 0 && p < 1
            Rectangle {
                width: 170
                height: intro.height * 2.2
                y: -intro.height * 0.6
                x: -400 + (intro.width + 800) * parent.p
                rotation: 18
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#00FFFFFF" }
                    GradientStop { position: 0.5; color: "#16D6E4FF" }
                    GradientStop { position: 1.0; color: "#00FFFFFF" }
                }
            }
        }

        // ---- the hero: greeting, mark, name ----
        Item {
            id: hero
            width: intro.heroW
            height: intro.heroH
            x: Math.round((intro.width - width) / 2)
            y: Math.round((intro.height - height) / 2 - 20)
            scale: 1 - 0.035 * intro.charge                 // gathers in before it bursts
            opacity: 1 - intro.gone
            visible: opacity > 0.001

            AgGreeting {
                id: greet
                anchors.horizontalCenter: parent.horizontalCenter
                y: 14
                t: intro.t
                startT: intro.tGreet
                greeting: intro.greetingText
                name: intro.userName
                fontFamily: intro.fontFamily
                stagger: 0
                duration: 420
                overshoot: 1.2                               // a gentle spring as it rises in
                drop: -14
                scaleFrom: 1.04
                sheenStart: intro.tLand + 280                // a light runs through the letters while on stage
                charge: intro.charge
            }

            // ANTIGRAVITY: rises letter by letter; when the mark snaps down onto it, it is gone at once
            Row {
                id: word
                readonly property real ls: 6 + 16 * (1 - E.outCubic(E.seg(intro.t, 380, 1500)))
                anchors.horizontalCenter: parent.horizontalCenter
                y: intro.wordY
                spacing: ls
                Repeater {
                    model: "ANTIGRAVITY".split("")
                    delegate: Text {
                        id: letter
                        required property string modelData
                        required property int index
                        readonly property real p: E.outCubic(E.seg(intro.t, 380 + index * 55, 900 + index * 55))
                        readonly property real c: index - 5
                        readonly property real b: E.seg(intro.t, intro.tDive + 50, intro.tDive + 220)
                        readonly property real side: c === 0 ? 0 : Math.sign(c)
                        text: modelData
                        color: "#EEF3FF"
                        opacity: p * (1 - b)
                        transform: Translate {
                            x: letter.side * (8 + Math.abs(letter.c) * 7) * letter.b
                            y: 16 * (1 - letter.p)
                        }
                        font.family: intro.fontFamily
                        font.pixelSize: 23
                        font.weight: Font.Medium
                    }
                }
            }

            AgLogoMark {
                id: logo
                width: intro.logoSize
                height: intro.logoSize
                x: (hero.width - width) / 2
                y: intro.logoY
                scale: 0.94 + 0.06 * intro.arrive
                transform: Scale {
                    origin.x: intro.logoSize / 2; origin.y: intro.logoSize
                    xScale: 1 - 0.04 * intro.stretch + 0.04 * intro.lift + 0.04 * intro.land
                    yScale: 1 + 0.1 * intro.stretch - 0.05 * intro.lift - 0.06 * intro.land
                }
                draw: E.inOutCubic(E.seg(intro.t, 0, intro.tDrawEnd))
                fill: E.outQuad(E.seg(intro.t, intro.tDive + 30, intro.tDive + 120))      // full as it lands
                outlineFade: 1 - E.seg(intro.t, intro.tDive + 120, intro.tDive + 320)
                glow: Math.min(1, Math.max(0.65 * Math.sin(Math.PI * E.seg(intro.t, intro.tDive + 60, intro.tDive + 760)),
                                            0.18 * E.seg(intro.t, intro.tDive + 300, intro.tDive + 600)) + 0.6 * intro.charge)
                wavePhase: intro.t * 0.012
            }
        }

        // the burst: a soft white-blue bloom where greeting and mark were, as they turn into lines
        Shape {
            id: burstGlow
            readonly property real p: E.seg(intro.t, intro.tShatter - 60, intro.tShatter + 420)
            readonly property real d: 220 + 420 * E.outCubic(p)
            x: hero.x + hero.width / 2 - d / 2
            y: hero.y + hero.height * 0.45 - d / 2
            width: d; height: d
            visible: p > 0 && p < 1
            opacity: Math.sin(Math.PI * Math.min(1, p * 1.5)) * 0.75
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: burstGlow.d / 2; centerY: burstGlow.d / 2; centerRadius: burstGlow.d / 2
                    focalX: centerX; focalY: centerY
                    GradientStop { position: 0.0; color: "#C0FFFFFF" }
                    GradientStop { position: 0.25; color: "#558AB4FF" }
                    GradientStop { position: 1.0; color: "#008AB4FF" }
                }
                PathRectangle { x: 0; y: 0; width: burstGlow.d; height: burstGlow.d }
            }
        }

        AgStreaks {
            id: streaks
            anchors.fill: parent
            t: intro.t
            startT: intro.tShatter
            targets: wire.corners
            centre: Qt.point(hero.x + hero.width / 2, hero.y + hero.height * 0.45)
            sources: {
                const out = [];
                const lx = hero.x + logo.x, ly = hero.y + intro.logoLand;
                for (const p of logo.outlinePoints(34)) out.push({ x: lx + p.x, y: ly + p.y, color: p.color });
                const gx = hero.x + greet.x, gy = hero.y + greet.y, gw = greet.width, gh = greet.height;
                const tints = ["#FFFFFF", "#BFD3FF", "#8AB4FF"];
                for (let i = 0; i < 26; i++)
                    out.push({ x: gx + gw * (i + 0.5) / 26, y: gy + gh * (0.3 + 0.45 * E.rand(i, 31)), color: tints[i % 3] });
                return out;
            }
        }

        AgWireframe {
            id: wire
            anchors.fill: parent
            t: intro.t
            rects: intro.frameRects
            details: intro.frameDetails
            hits: streaks.hits
        }
    }

    // ---- the reveal: the panel opens from every hit, in the rhythm they were hit ----
    readonly property var revealCircles: {
        const hs = streaks.hits, cs = wire.corners, out = [];
        if (!hs.length || hs.length !== cs.length) return out;
        const w = intro.width, h = intro.height;
        for (let i = 0; i < cs.length; i++) {
            const c = cs[i];
            const far = Math.max(Math.hypot(c.x, c.y), Math.hypot(w - c.x, c.y), Math.hypot(c.x, h - c.y), Math.hypot(w - c.x, h - c.y));
            out.push({ x: c.x, y: c.y, start: tReveal, r: far + 12,
                       color: streaks.hitColors[i] });
        }
        return out;
    }
    function circleR(c) { return E.bezier(E.seg(t, c.start, endT), 0.22, 0.0, 0.12, 1.0) * c.r; }

    Item {
        id: revealMask
        anchors.fill: parent
        Repeater {
            model: intro.revealCircles.length
            delegate: Rectangle {
                required property int index
                readonly property real r: intro.circleR(intro.revealCircles[index])
                x: intro.revealCircles[index].x - r; y: intro.revealCircles[index].y - r
                width: r * 2; height: r * 2; radius: r
                color: "white"
                antialiasing: true
                visible: r > 0.5
            }
        }
    }
    ShaderEffectSource { id: stageTex; sourceItem: stage; live: intro.revealing; hideSource: intro.revealing; visible: false }
    ShaderEffectSource { id: maskTex; sourceItem: revealMask; live: intro.revealing; hideSource: true; visible: false }
    ShaderEffect {
        anchors.fill: parent
        visible: intro.revealing
        property variant stageTex: stageTex
        property variant maskTex: maskTex
        property vector2d texel: Qt.vector2d(1 / Math.max(1, width), 1 / Math.max(1, height))
        property color rimColor: "#8AB4FF"
        property real rimAlpha: 0.85 * (1 - E.seg(intro.t, intro.tReveal + 1700, intro.endT))
        fragmentShader: intro.revealShader
    }
}
