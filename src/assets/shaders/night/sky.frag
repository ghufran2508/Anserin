#version 440
// The night behind the Horizon panels: velvet deep-space ink, 2-shade drifting FBM nebula/smoke,
// 3-depth breathing starfield, 3 atmospheric horizon ridges separated by 2 drifting mist veils.
// The edge is a hem, not a cut: the seam itself breathes with a slow FBM wobble, the border fades
// over ~6 px, a thin glass rim sits just inside, the interior deepens toward the seam, and a
// breathing aura (38 px accent + 118 px cool) hugs the seam inside the panel only — nothing of it
// reaches the desktop (hemMask). The top of the sky is kept deep ink (zenith) so the night reads as
// dark as it did before the frame rewrite, while the stars keep their brightness.
// Standalone modules (softRim > 0) keep their own softer rim, as before.
// Compile: /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o sky.frag.qsb sky.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;      // the whole item, with `pad` of room round the panel for its halo
    vec4 accent;
    vec4 shadeCool;
    vec4 shadeDusk;
    float time;
    float pad;
    float radius;
    float seed;
    float softRim;  // 0.0 when curved star frame draws the border; ~0.55 for standalone HorizonModule
};

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
    return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm2(vec2 p) { return .5714 * vn(p) + .2857 * vn(mat2(1.6, 1.2, -1.2, 1.6) * p); }
float fbm3(vec2 p) { float a = .5, s = 0.; for (int i = 0; i < 3; i++) { s += a * vn(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p; a *= .5; } return s * 1.142857; }
float rbox(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.)) + min(max(q.x, q.y), 0.) - r; }

float starLayer(vec2 q, float cell, float keep, float twinkleAmt, float speedMul, float glowBoost) {
    vec2 g = floor(q / cell), f = q - g * cell;
    float r = h21(g + seed * 1.7);
    if (r < keep) return 0.;
    vec2 c = cell * (.18 + .64 * vec2(h21(g + 7.1), h21(g + 3.7)));
    float d = length(f - c);
    float core = smoothstep(1.35 + glowBoost * .45, .12, d);
    float halo = exp(-d * (.48 - glowBoost * .14)) * .34 * glowBoost;
    float ph = r * 80. + h21(g + 11.3) * 6.283;
    float sp = (.55 + r * .95) * speedMul;
    float tw = mix(1., .45 + .55 * sin(time * sp + ph), twinkleAmt);
    return (core + halo) * tw * (.42 + .58 * h21(g + 9.9));
}

void main() {
    vec3 acc = accent.rgb;
    vec3 cool = shadeCool.rgb;
    vec3 dusk = shadeDusk.rgb;
    vec2 box = size - 2. * pad, q = qt_TexCoord0 * size - pad;
    float d = rbox(q - box * .5, box * .5, radius);
    if (d > pad + 2.) { fragColor = vec4(0.); return; }
    // the breathing seam: the hem's position itself wavers a few px, so the boundary is cloth, not a knife
    float wob = (fbm2(q * .011 + vec2(seed * 7.3, time * .05)) - .5) * 7.0;
    float d2 = d + wob;
    float v = clamp(q.y / max(1., box.y), 0., 1.);
    float u = clamp(q.x / max(1., box.x), 0., 1.);
    float inA = softRim > .001 ? smoothstep(.7, -.7, d) : smoothstep(2.8, -3.6, d2);
    vec3 col = vec3(0.);
    if (inA > 0.001) {
        const float depth = 0.82;
        const float shimmer = 0.66;
        float zenith = 1. - smoothstep(.02, .40, v);   // the top of the sky, kept deep ink

        // Layer 1: Velvet deep-space midnight base
        col = mix(vec3(.003, .004, .009), vec3(.022, .026, .040) + acc * .048, v * v);

        // Layer 2A: High-altitude slow drifting dual-tone nebula wisps (lightweight 2-octave FBM)
        vec2 spFar = q * .0031 + vec2(seed * 1.4, seed * .8);
        vec2 wFar = vec2(vn(spFar + vec2(time * .045, -time * .028)), vn(spFar + 5.7 + vec2(-time * .032, time * .038)));
        float nebFar = smoothstep(.42, .92, fbm2(spFar * 1.15 + wFar * 1.85 + vec2(time * .024, 0.)));
        float upperMask = smoothstep(0., .22, v) * (1. - smoothstep(.55, .95, v));
        col += mix(cool, dusk, smoothstep(.15, .85, u)) * nebFar * (.14 * depth) * (.35 + .65 * upperMask) * (1. - .88 * zenith);

        // Layer 2B: Mid-depth flowing space smoke
        vec2 spMid = q * .0046 + vec2(seed * 2.3, seed * 1.2);
        vec2 wMid = vec2(fbm2(spMid + vec2(-time * .068, time * .042)), fbm2(spMid + 3.4 + vec2(time * .055, time * .048)));
        float smoke = smoothstep(.44, .96, fbm3(spMid * 1.1 + wMid * 2.15 + vec2(0., -time * .055)));
        col += mix(acc, vec3(1.), .20) * smoke * (.055 + .24 * v * v) * depth;

        // Layer 3: 3-depth breathing starfield
        float ink = 1. - .55 * zenith;   // the ink settles before the stars are painted
        col *= ink;
        float skyFade = .90 - .56 * v;
        float sFar  = starLayer(q, 23., .82, shimmer * .22, .55, 0.);
        float sMid  = starLayer(q + vec2(17., 9.), 34., .77, shimmer * .55, .90, .35);
        float sNear = starLayer(q + vec2(41., 29.), 66., .88, shimmer * .78, 1.15, 1.);
        col += vec3(.84, .91, 1.) * sFar * .58 * skyFade;
        col += mix(vec3(1.), cool, .38) * sMid * .82 * skyFade;
        col += mix(vec3(1.), acc, .32) * sNear * 1.05 * skyFade;

        // Layer 4: 3 atmospheric horizon ridges + 2 drifting mist veils between them
        float up = box.y - q.y;
        if (up < 280.) {
            float pulse = .92 + .08 * sin(time * .45 + seed);
            float farH = 38. + 34. * fbm3(vec2(q.x * .0085 + seed * 2.1, 1.3));
            float gl = exp(-max(up - farH, 0.) / 56.) * pulse;
            col += mix(acc, cool, .25) * gl * (.50 + .14 * depth) + vec3(1.) * pow(gl, 4.2) * .15;

            float mFar = smoothstep(1., -1., up - farH);
            vec3 farCol = mix(vec3(.015, .018, .028), acc * .25 + cool * .09 + .020, .88);
            col = mix(col, farCol, mFar);

            if (up < 105.) {
                float mistBand1 = exp(-pow((up - 38.) / 28., 2.));
                float mistNoise1 = smoothstep(.30, .86, fbm2(vec2(q.x * .0068 - time * .18 + seed, up * .032 + time * .03)));
                col += mix(acc, vec3(1.), .38) * mistBand1 * mistNoise1 * (.34 * depth);

                float midH = 18. + 26. * fbm2(vec2(q.x * .0125 + seed * 3.7, 4.1));
                float mMid = smoothstep(.9, -.9, up - midH);
                vec3 midCol = acc * .13 + vec3(.010, .013, .022);
                col = mix(col, midCol, mMid);
            }

            if (up < 54.) {
                float mistBand2 = exp(-pow((up - 18.) / 16., 2.));
                float mistNoise2 = smoothstep(.34, .88, fbm2(vec2(q.x * .0095 + time * .12 + seed * 2., up * .045)));
                col += mix(cool, vec3(1.), .32) * mistBand2 * mistNoise2 * (.26 * depth);

                float nearH = 2. + 18. * fbm2(vec2(q.x * .018 + seed * 5.3, 7.9));
                col = mix(col, vec3(.008, .010, .016), smoothstep(.8, -.8, up - nearH));
            }
        }
        col += (h21(gl_FragCoord.xy * .37) - .5) * .009;
    }

    // The hem: soft rim for standalone modules; for windows, a breathing seam + wide aura into the desktop
    if (softRim > .001) {
        float lit = .28 + .72 * v * v;
        float rim = exp(-abs(d) * 1.15) * lit;
        float halo = exp(-max(d, 0.) / 14.) * (1. - inA) * (.22 + .42 * v * v) * .28;
        float a = clamp(inA * .972 + halo + rim * (1. - inA), 0., 1.);
        col = col * inA * .972 + mix(acc, vec3(1.), .45) * rim * .64 + acc * halo;
        fragColor = vec4(min(col, vec3(a)), a) * qt_Opacity;
        return;
    }
    // windows: the night breathes inside its hem, never onto the desktop
    float breath = .78 + .22 * sin(time * .4 + seed * 3.1);
    float hemMask = smoothstep(1.5, -1.5, d2);                  // 1 inside the panel, 0 at/outside its seam
    float aura1 = exp(-abs(d2) / 38.) * breath * hemMask * 1.55; // the accent's own reach, hugging the seam
    float aura2 = exp(-abs(d2) / 118.) * (.55 + .45 * breath) * hemMask * 1.35; // the wider cool air around it
    float rimG = exp(-abs(d2 + 1.2) * .62) * hemMask;            // a thin glass rim just inside
    float vin = 1. - smoothstep(-130., -16., d2);                // the window deepens toward its seam
    col *= 1. - .30 * vin;
    float a = clamp(inA * .972 + aura1 * .14 + aura2 * .05 + rimG * .20, 0., 1.);
    col = col * inA * .972
        + mix(acc, vec3(1.), .45) * rimG * .22
        + acc * aura1 * .14
        + mix(cool, acc, .5) * aura2 * .05;
    fragColor = vec4(min(col, vec3(a)), a) * qt_Opacity;
}
