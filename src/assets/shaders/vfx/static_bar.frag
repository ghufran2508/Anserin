#version 440

// Anserin Hardware Usage Bar — 1A Dielectric Static Electricity Filament on Filled Bar
// Renders sleek rounded track + filled gradient conduit + continuous 60fps crackling static filaments + glowing tip node.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 accentColor;
    vec4 trackColor;
    vec2 itemSize;
    float time;
    float fillFrac;    // 0.0 .. 1.0 filled ratio
    float intensity;   // ~0.48 Eco, ~0.84 Bal, ~1.18 Perf
    float lightMode;   // 0.0 dark, 1.0 light
};

const float PI = 3.14159265359;

float hash11(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

float noise1(float x) {
    float i = floor(x);
    float f = fract(x);
    float u = f * f * (3.0 - 2.0 * f);
    return mix(hash11(i), hash11(i + 1.0), u);
}

// Signed distance to a horizontal rounded pill centered at (cx, cy) with half-size (hx, hy) and radius r
float sdRoundBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + vec2(r);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float staticWave(float x, float t, float seed, float energy) {
    float w1 = sin(x * 0.13 - t * 6.8 + seed) * 0.45;
    float w2 = sin(x * 0.31 + t * 11.4 + seed * 1.9) * 0.25;
    float tSnap = floor(t * 22.0);
    float tBlend = smoothstep(0.0, 0.35, fract(t * 22.0));
    float kA = (noise1(x * 0.24 + tSnap * 7.13 + seed * 11.3) - 0.5) * 2.0;
    float kB = (noise1(x * 0.24 + (tSnap + 1.0) * 7.13 + seed * 11.3) - 0.5) * 2.0;
    float kink = mix(kA, kB, tBlend);
    float surge = pow(0.5 + 0.5 * sin(x * 0.055 - t * 5.2 + seed * 2.7), 3.0);
    float amp = (1.55 + 2.25 * energy) * (0.55 + 0.65 * surge);
    return (w1 * 0.55 + w2 * 0.45 + kink * 0.78) * amp;
}

void main() {
    vec2 p = qt_TexCoord0 * itemSize;
    float w = itemSize.x;
    float h = itemSize.y;
    float cy = h * 0.5;
    float barH = 7.0;
    float barR = barH * 0.5;

    // 1. Sleek rounded track across full width
    float dTrack = sdRoundBox(p - vec2(w * 0.5, cy), vec2(w * 0.5, barR), barR);
    float trackMask = smoothstep(0.9, -0.7, dTrack);

    vec3 outCol = trackColor.rgb * trackMask;
    float outA = trackMask * (lightMode > 0.5 ? 0.92 : 0.88);

    // 2. Filled energy conduit [0 .. fillX]
    float fillX = clamp(w * clamp(fillFrac, 0.05, 1.0), 12.0, w);
    float dFill = sdRoundBox(p - vec2(fillX * 0.5, cy), vec2(fillX * 0.5, barR), barR);
    float fillMask = smoothstep(0.9, -0.7, dFill);

    if (fillMask > 0.001) {
        float uFill = clamp(p.x / max(1.0, fillX), 0.0, 1.0);
        // Subtle glowing depth inside filled bar
        vec3 baseFill = mix(accentColor.rgb * (lightMode > 0.5 ? 0.78 : 0.52), accentColor.rgb * (lightMode > 0.5 ? 0.95 : 0.88), uFill);
        // Traveling soft plasma pulse along conduit
        float sheen = 0.5 + 0.5 * sin(p.x * 0.085 - time * 4.2);
        baseFill += mix(accentColor.rgb, vec3(1.0), 0.55) * sheen * (lightMode > 0.5 ? 0.14 : 0.22);
        outCol = mix(outCol, baseFill, fillMask);
        outA = max(outA, fillMask);
    }

    // 3. 1A Dielectric Static Electricity Filaments crackling smoothly along [2 .. fillX]
    float segLen = max(4.0, fillX - 3.0);
    float u = (p.x - 1.5) / segLen;
    if (u > -0.05 && u < 1.08) {
        float uc = clamp(u, 0.0, 1.0);
        // Slight pinch at start & live tip so electricity stays anchored to the usage bar!
        float env = pow(sin(uc * PI), 0.55);
        float dy = p.y - cy;

        // Primary razor static filament
        float y1 = staticWave(p.x, time, 2.3 + fillFrac * 5.0, intensity) * env;
        float d1 = abs(dy - y1);
        float core1   = exp(-d1 * d1 * 1.65);
        float sheath1 = exp(-d1 * d1 * 0.22) * 0.68;
        float corona1 = exp(-d1 * 0.28) * 0.24;

        // Secondary delicate electrostatic wisp
        float y2 = staticWave(p.x * 1.22, time * 1.28 + 4.1, 8.7 + fillFrac * 3.0, intensity * 0.90) * env * 1.22;
        float d2 = abs(dy - y2);
        float pulse2 = 0.45 + 0.55 * sin(time * 9.0 + uc * 8.0);
        float core2   = exp(-d2 * d2 * 2.20) * 0.55 * pulse2;
        float sheath2 = exp(-d2 * d2 * 0.30) * 0.34 * pulse2;

        // Occasional micro-crackling spark bead escaping just outside bar rim
        float sparkGate = smoothstep(0.64, 0.94, noise1(uc * 5.2 - time * 7.5 + fillFrac * 17.0));
        float y3 = y1 + (noise1(p.x * 0.62 + floor(time * 26.0) * 9.1) - 0.5) * 9.5 * env;
        float d3 = abs(dy - y3);
        float spark = exp(-d3 * d3 * 1.90) * 0.72 * sparkGate * clamp(intensity, 0.45, 1.25);

        float segMask = smoothstep(-0.02, 0.03, u) * smoothstep(1.03, 0.97, u);

        // Live Electrostatic Tip Spark at the leading edge of the fill bar (fillX - 1.5, cy)
        float dTip = length(p - vec2(fillX - 1.5, cy));
        float tipFlicker = 0.76 + 0.24 * sin(time * 27.0 + fillFrac * 10.0) * cos(time * 16.0);
        float tipHot  = exp(-dTip * dTip * 0.24) * 0.92 * tipFlicker;
        float tipGlow = exp(-dTip * 0.26) * 0.42 * tipFlicker;

        float hot  = clamp((core1 + core2 * 0.78 + spark * 0.75) * segMask + tipHot, 0.0, 1.0);
        float glow = clamp((sheath1 + corona1 + sheath2 + spark * 0.52) * segMask + tipGlow, 0.0, 1.0);

        vec3 glowTint = mix(accentColor.rgb, accentColor.rgb * 0.70, lightMode);
        vec3 hotTint  = mix(vec3(0.95, 0.99, 1.0), vec3(1.0, 1.0, 1.0), lightMode);

        // Blend electric glow & hot filament cleanly over the bar
        float eAlpha = clamp(glow * 0.80 + hot * 0.96, 0.0, 1.0);
        vec3 eCol = clamp(glowTint * glow + hotTint * hot * 0.92, 0.0, 1.0);

        outCol = outCol * (1.0 - eAlpha * 0.65) + eCol;
        outA = clamp(max(outA, eAlpha), 0.0, 1.0);
    }

    outCol = clamp(outCol, 0.0, 1.0);
    fragColor = vec4(outCol * outA, outA) * qt_Opacity;
}
