#version 440

// Usage bar for System (Minimal): a rounded track, the filled part in one hue (darker to lighter), a slow soft
// light drifting along it and a gentle glow at its tip. Calm on purpose: no sparks or flicker.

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

// Signed distance to a horizontal rounded pill centered at (cx, cy) with half-size (hx, hy) and radius r
float sdRoundBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + vec2(r);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    vec2 p = qt_TexCoord0 * itemSize;
    float w = itemSize.x;
    float h = itemSize.y;
    float cy = h * 0.5;
    float barH = 7.0;
    float barR = barH * 0.5;

    // 1. rounded track across full width
    float dTrack = sdRoundBox(p - vec2(w * 0.5, cy), vec2(w * 0.5, barR), barR);
    float trackMask = smoothstep(0.9, -0.7, dTrack);

    vec3 outCol = trackColor.rgb * trackMask;
    float outA = trackMask * (lightMode > 0.5 ? 0.92 : 0.88);

    // 2. the filled part [0 .. fillX]
    float fillX = clamp(w * clamp(fillFrac, 0.05, 1.0), 12.0, w);
    float dFill = sdRoundBox(p - vec2(fillX * 0.5, cy), vec2(fillX * 0.5, barR), barR);
    float fillMask = smoothstep(0.9, -0.7, dFill);

    if (fillMask > 0.001) {
        float uFill = clamp(p.x / max(1.0, fillX), 0.0, 1.0);
        // one hue, darker at the start
        vec3 baseFill = mix(accentColor.rgb * (lightMode > 0.5 ? 0.78 : 0.52), accentColor.rgb * (lightMode > 0.5 ? 0.95 : 0.88), uFill);
        // a slow soft light drifting along it
        float sheen = 0.5 + 0.5 * sin(p.x * 0.05 - time * 1.2);
        baseFill += mix(accentColor.rgb, vec3(1.0), 0.55) * sheen * (lightMode > 0.5 ? 0.08 : 0.12);
        outCol = mix(outCol, baseFill, fillMask);
        outA = max(outA, fillMask);
    }

    // 3. a soft, steady glow at the tip of the filled part
    float dTip = length(p - vec2(fillX - barR, cy));
    float tip = exp(-dTip * dTip * 0.05) * (lightMode > 0.5 ? 0.18 : 0.30);
    outCol += mix(accentColor.rgb, vec3(1.0), 0.5) * tip * fillMask;

    outCol = clamp(outCol, 0.0, 1.0);
    fragColor = vec4(outCol * outA, outA) * qt_Opacity;
}
