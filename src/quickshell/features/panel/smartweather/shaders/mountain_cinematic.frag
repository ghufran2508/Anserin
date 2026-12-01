#version 440

// Cinematic mountains + pine forest for the Minimal Weather ground sky (replaces the old Canvas layer). Painterly layers
// (Firewatch-like), lit per pixel by the real Sun / Moon:
// - aerial perspective: far range hazy and sky-tinted, near layers darker; the haze glows toward the Sun
// - warm key light on the faces turned to the body, cool blue-violet shadows (teal / orange grade)
// - rim light along every crest and pine tip near the body, strongest when it is low or just behind a peak
// - glowing valley fog between the ranges, drifting slowly; stronger with mist
// - night: silver moonlight scaled by the lit fraction (lightPower)
// The crests use the shared skyline (ridge_common.glsl), so the sky shaders hide the Sun exactly behind them.
// Build: dev/tools/build-weather-shaders.sh (syncs the skyline block and compiles these shaders)

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;
    float vfxTime;
    float daylight;     // 0 night .. 1 day
    float golden;       // 0..1 sunrise / sunset warmth
    float sunWeight;    // 1 sun, 0 moon
    vec2 bodyPos;       // normalized Sun / Moon position
    float bodyVis;      // cloud veil
    float mistAmt;
    float weatherDim;   // 1 clear .. ~0.2 storm
    float lightPower;   // Sun 1, Moon by lit fraction
    vec4 skyMid;
    vec4 skyLow;
    vec4 groundCol;
    vec4 bodyCol;
};

// @ridge-begin
// ---- Shared mountain skyline (keep this block IDENTICAL in every Minimal Weather ground shader) ----
// Far + mid ranges = the old polylines plus a little 1D noise, so the crests read like real eroded rock.
// skylineY(x) is what blocks the Sun/Moon: the higher (smaller y) of the two ranges.
float rgH1(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
float rgN1(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(rgH1(i), rgH1(i + 1.0), f); }
float rgJag(float x, float s) {
    return (rgN1(x * 13.0 + s) - 0.5) * 0.034 + (rgN1(x * 31.0 + s * 2.0) - 0.5) * 0.014 + (rgN1(x * 77.0 + s * 3.0) - 0.5) * 0.006;
}
float polyFar(float x) {
    float cx = clamp(x, 0.0, 1.0);
    if (cx < 0.14) return mix(0.73, 0.55, cx / 0.14);
    if (cx < 0.28) return mix(0.55, 0.68, (cx - 0.14) / 0.14);
    if (cx < 0.44) return mix(0.68, 0.47, (cx - 0.28) / 0.16);
    if (cx < 0.61) return mix(0.47, 0.65, (cx - 0.44) / 0.17);
    if (cx < 0.77) return mix(0.65, 0.49, (cx - 0.61) / 0.16);
    if (cx < 0.91) return mix(0.49, 0.63, (cx - 0.77) / 0.14);
    return mix(0.63, 0.56, (cx - 0.91) / 0.09);
}
float polyMid(float x) {
    float cx = clamp(x, 0.0, 1.0);
    if (cx < 0.19) return mix(0.80, 0.65, cx / 0.19);
    if (cx < 0.36) return mix(0.65, 0.77, (cx - 0.19) / 0.17);
    if (cx < 0.56) return mix(0.77, 0.60, (cx - 0.36) / 0.20);
    if (cx < 0.72) return mix(0.60, 0.74, (cx - 0.56) / 0.16);
    if (cx < 0.88) return mix(0.74, 0.62, (cx - 0.72) / 0.16);
    return mix(0.62, 0.72, (cx - 0.88) / 0.12);
}
float ridgeFar(float x) { return polyFar(x) + rgJag(x, 1.7); }
float ridgeMid(float x) { return polyMid(x) + rgJag(x, 5.3) * 0.8; }
float skylineY(float x) { return min(ridgeFar(x), ridgeMid(x)); }
// ---- end shared skyline ----
// @ridge-end

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}
float n2(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + vec2(1, 0)), u.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), u.x), u.y);
}

// Near foothill (same curve as the old foreground) with a bumpy treeline canopy
float nearY(float x) {
    if (x < 0.54) return 0.87 - 0.035 * sin(x / 0.54 * 3.14159) + 0.01 * x / 0.54;
    float t = (x - 0.54) / 0.46;
    return 0.88 + 0.03 * sin(t * 3.14159) - 0.03 * t;
}

// Light state, set once in main()
float gAsp, gW, gH, gClear, gBehind, gPower;
vec3 gKey, gHaze, gShadow;

// Smoothed crest slope (dy/dx in pixels) for facet orientation
// Deeper below the crest the slope is read wider (smoother) and from a meandering x, so the light / shadow divide
// runs down like a real spur instead of a straight vertical line
float spurX(float x, float depth) { return x + (rgN1(depth * 14.0 + x * 3.0) - 0.5) * 0.05 * smoothstep(0.0, 0.10, depth); }
float slopeFar(float x, float depth) {
    float e = 0.006 + depth * 0.06; float xs = spurX(x, depth);
    return ((polyFar(xs + e) + rgJag(xs + e, 1.7) * 0.5) - (polyFar(xs - e) + rgJag(xs - e, 1.7) * 0.5)) / (2.0 * e) / gAsp;
}
float slopeMid(float x, float depth) {
    float e = 0.006 + depth * 0.06; float xs = spurX(x, depth + 0.3);
    return ((polyMid(xs + e) + rgJag(xs + e, 5.3) * 0.4) - (polyMid(xs - e) + rgJag(xs - e, 5.3) * 0.4)) / (2.0 * e) / gAsp;
}

// Rim light energy at a crest: close to the crest, horizontally near the body, stronger when backlit / low
float rimEnergy(float x, float depthPx) {
    float edge = exp(-max(depthPx, 0.0) / 1.5);
    float nearBody = exp(-abs(x - bodyPos.x) * gAsp * mix(3.2, 1.5, golden));
    float back = clamp(gBehind * 1.25 + gClear * (0.30 + golden * 0.75), 0.0, 1.35);
    return edge * nearBody * back * gPower;
}

vec3 litRock(vec3 albedo, vec2 uv, float crestY, float g, float layerHaze, float texAmt) {
    float depth = max(0.0, uv.y - crestY);
    // eroded gullies running down the slope
    float tex = n2(vec2(uv.x * gAsp * 22.0 + depth * g * 6.0, uv.y * 15.0)) * 0.6 + n2(vec2(uv.x * gAsp * 60.0, uv.y * 34.0)) * 0.4;
    vec3 n = normalize(vec3(g * 1.5 + (tex - 0.5) * 0.55 * texAmt, 0.45 * exp(-depth * 7.0), 1.0));
    // light comes from the body; low or night bodies sit behind the range (negative z = back light)
    float zL = mix(-0.65, 0.30, daylight * (1.0 - golden));
    vec3 L = normalize(vec3((bodyPos.x - uv.x) * gAsp * 1.3, (uv.y - bodyPos.y) * 1.1 + 0.05, zL));
    float ndl = max(0.0, dot(n, L));
    float key = ndl * gPower * clamp(gClear + gBehind * 0.30, 0.0, 1.0) * (sunWeight > 0.5 ? (0.80 + golden * 0.9) : 0.65);

    float crestLight = exp(-depth * 10.0);
    vec3 amb = mix(gShadow, skyMid.rgb, 0.40) * (0.16 + 0.34 * daylight) * (0.75 + 0.25 * crestLight);
    vec3 col = albedo * (amb + gKey * key * 1.35) * (0.94 + 0.12 * tex * texAmt);

    // aerial perspective: farther + lower in the valley = hazier
    float h = layerHaze * (1.0 + mistAmt * 0.9) * (1.0 + smoothstep(0.0, 0.20, depth) * 0.65);
    return mix(col, gHaze, clamp(h, 0.0, 0.93));
}

// Pines on the foothill: x = coverage, y = pixel distance to the body-facing edge or tip (for rim light)
vec2 pines(vec2 uv) {
    const float N = 34.0;
    float cov = 0.0;
    float rimD = 99.0;
    float ci = floor(uv.x * N);
    for (int k = -1; k <= 1; k++) {
        float i = ci + float(k);
        if (rgH1(i * 3.7 + 1.0) < 0.22) continue;                  // natural gaps
        float cx = (i + 0.5 + (rgH1(i * 5.1) - 0.5) * 0.55) / N;
        float base = nearY(cx) + 0.015;
        float hgt = 0.055 + 0.075 * rgH1(i * 7.3);
        float t = (base - uv.y) / hgt;
        if (t < 0.0 || t > 1.0) continue;
        float tier = fract(t * 4.0 + rgH1(i) * 0.5);
        float halfW = hgt * 0.30 * (1.0 - t) * (0.60 + 0.40 * (1.0 - tier)) / gAsp + 0.8 / gW;
        float edgePx = (halfW - abs(uv.x - cx)) * gW;
        cov = max(cov, clamp(edgePx + 0.5, 0.0, 1.0));
        if (edgePx > -0.5) {
            float toward = sign(uv.x - cx) * sign(bodyPos.x - cx);
            if (toward > 0.0 && t > 0.45) rimD = min(rimD, edgePx + (1.0 - t) * 3.0);  // upper body-facing edge only
            rimD = min(rimD, (1.0 - t) * hgt * gH * 0.6 + 1.0);
        }
    }
    return vec2(cov, rimD);
}

void main() {
    vec2 uv = qt_TexCoord0;
    gW = max(1.0, itemSize.x);
    gH = max(1.0, itemSize.y);
    gAsp = gW / gH;

    float bodyCrest = skylineY(bodyPos.x);
    gClear = smoothstep(-0.025, 0.055, bodyCrest - bodyPos.y);
    gBehind = smoothstep(-0.16, 0.02, bodyCrest - bodyPos.y) * (1.0 - gClear);
    gPower = clamp(bodyVis * weatherDim * lightPower, 0.0, 1.2);

    vec3 bc = bodyCol.rgb;
    gKey = sunWeight > 0.5 ? mix(bc, vec3(1.0, 0.70, 0.42), golden * 0.45) : mix(bc, vec3(0.78, 0.86, 1.0), 0.4);
    gShadow = mix(vec3(0.14, 0.17, 0.32), vec3(0.32, 0.40, 0.62), daylight);
    vec2 dB = (uv - bodyPos) * vec2(gAsp, 1.0);
    float scatter = exp(-length(dB) * 2.1) * gPower * (0.35 + 0.65 * gClear + 0.45 * gBehind) * (sunWeight > 0.5 ? 1.0 : 0.55);
    vec3 hazeBase = mix(skyLow.rgb, skyMid.rgb, 0.30);
    gHaze = mix(hazeBase, gKey, clamp(scatter * (0.55 + golden * 0.45), 0.0, 0.85));

    float drift = 0.72 + 0.28 * n2(vec2(uv.x * gAsp * 3.0 - vfxTime * 0.045, uv.y * 7.0));
    vec3 fogCol = mix(hazeBase * 1.08, gKey, clamp(scatter * 0.9, 0.0, 0.8));
    float fogStrength = 0.30 + mistAmt * 0.50;

    vec3 col = vec3(0.0);
    float a = 0.0;

    // ---- far range ----
    float rF = ridgeFar(uv.x);
    float mF = clamp((uv.y - rF) * gH + 0.5, 0.0, 1.0);
    if (mF > 0.0) {
        vec3 alb = mix(vec3(0.17, 0.19, 0.25), vec3(0.46, 0.47, 0.52), daylight);
        vec3 c = litRock(alb, uv, rF, slopeFar(uv.x, uv.y - rF), 0.40, 1.0);
        c += gKey * rimEnergy(uv.x, (uv.y - rF) * gH) * 1.15;
        float rM = ridgeMid(uv.x);
        float fog = smoothstep(rM - 0.13, rM + 0.01, uv.y) * drift * fogStrength;
        c = mix(c, fogCol, clamp(fog, 0.0, 0.85));
        col = c * mF; a = mF;
    }
    // ---- mid range ----
    float rM = ridgeMid(uv.x);
    float mM = clamp((uv.y - rM) * gH + 0.5, 0.0, 1.0);
    if (mM > 0.0) {
        vec3 alb = mix(vec3(0.09, 0.11, 0.15), vec3(0.27, 0.29, 0.31), daylight);
        vec3 c = litRock(alb, uv, rM, slopeMid(uv.x, uv.y - rM), 0.20, 0.8);
        c += gKey * rimEnergy(uv.x, (uv.y - rM) * gH) * 0.95;
        float fog = smoothstep(nearY(uv.x) - 0.08, nearY(uv.x) + 0.01, uv.y) * drift * fogStrength * 0.85;
        c = mix(c, fogCol, clamp(fog, 0.0, 0.8));
        col = mix(col, c, mM); a = mM + a * (1.0 - mM);
    }
    // ---- foothill + pine forest ----
    float canopy = nearY(uv.x) - 0.007 * rgN1(uv.x * 150.0) - 0.004 * rgN1(uv.x * 420.0);
    float mN = clamp((uv.y - canopy) * gH + 0.5, 0.0, 1.0);
    vec2 pn = pines(uv);
    float mT = max(mN, pn.x);
    if (mT > 0.0) {
        vec3 dark = mix(vec3(0.012, 0.018, 0.026), vec3(0.035, 0.055, 0.060), daylight);
        vec3 c = mix(dark, gHaze, 0.06 + mistAmt * 0.10);
        // Pines are only a few px wide: keep the rim to a thin edge and only when backlit (low Sun / just behind
        // a peak), so they stay dark silhouettes instead of glowing whole (and never turn pale at night)
        float rimTree = exp(-max(pn.y, 0.0) / 0.7) * exp(-abs(uv.x - bodyPos.x) * gAsp * mix(2.6, 1.4, golden))
                      * clamp(gBehind * 1.2 + gClear * golden * 0.9, 0.0, 1.2) * gPower * step(0.01, pn.x);
        float hillPx = (uv.y - canopy) * gH;   // negative = a pine above the hill line: no hill crest light there
        float rimHill = rimEnergy(uv.x, hillPx) * 0.6 * step(-0.5, hillPx);
        c += gKey * (rimTree * 0.45 + rimHill);
        col = mix(col, c, mT); a = mT + a * (1.0 - mT);
    }

    fragColor = vec4(col, a) * qt_Opacity;
}
