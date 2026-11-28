// Acoustic Silk & Spectral Resonance GPU Shader for Anserin Music Redesign.
// Driven by real 8-band Cava energy, bass pulse, and theme tokens (Dark / Light / Liquid Glass).
// Compile: /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o acoustic_field.frag.qsb acoustic_field.frag
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;
    float time;
    float playing;
    float bass;
    float mid;
    float treble;
    float isLight;
    float isGlass;
    vec4 accentColor;
    vec4 accentAlt;
    vec4 bands0;   // sub-bass, bass, low-mid, mid
    vec4 bands1;   // high-mid, presence, brilliance, air
};

const float PI = 3.14159265359;

float sampleBand(float u) {
    float x = clamp(u, 0.0, 1.0) * 7.0;
    float i0 = floor(x);
    float f = x - i0;
    float s = f * f * (3.0 - 2.0 * f);

    float b[8];
    b[0] = bands0.x; b[1] = bands0.y; b[2] = bands0.z; b[3] = bands0.w;
    b[4] = bands1.x; b[5] = bands1.y; b[6] = bands1.z; b[7] = bands1.w;

    int idx0 = int(clamp(i0, 0.0, 7.0));
    int idx1 = int(clamp(i0 + 1.0, 0.0, 7.0));
    float v0 = 0.0;
    float v1 = 0.0;
    for (int k = 0; k < 8; k++) {
        if (k == idx0) v0 = b[k];
        if (k == idx1) v1 = b[k];
    }
    return mix(v0, v1, s);
}

void main() {
    vec2 uv = qt_TexCoord0;
    float aspect = itemSize.x / max(1.0, itemSize.y);

    // 1. Focal resonance bloom behind album sleeve (centered near left artwork)
    vec2 coverCenter = vec2(0.19, 0.44);
    vec2 delta = (uv - coverCenter) * vec2(aspect, 1.0);
    float dist = length(delta);

    float bloomRadius = 0.72 + bass * 0.16 * playing;
    float bloom = exp(-pow(dist / bloomRadius, 2.0) * 1.9);

    // Subtle expanding acoustic pressure rings around the cover
    float ringWave = sin(dist * 24.0 - time * 3.4);
    float ringEnv = smoothstep(0.18, 0.42, dist) * (1.0 - smoothstep(0.45, 1.05, dist));
    float rings = pow(max(0.0, ringWave * 0.5 + 0.5), 5.0) * ringEnv * (0.14 + bass * 0.55) * playing;

    // 2. Three layered Acoustic Silk spectral ribbons sweeping across the deck
    float envX = smoothstep(0.0, 0.14, uv.x) * (1.0 - smoothstep(0.84, 1.0, uv.x));
    float spec = sampleBand(uv.x);
    float spec2 = sampleBand(1.0 - uv.x * 0.85);

    float t1 = time * 1.15;
    float t2 = time * 0.82;
    float t3 = time * 1.55;

    float amp1 = (0.025 + spec * 0.115 + bass * 0.03) * (0.28 + 0.72 * playing);
    float y1 = 0.64
        + sin(uv.x * 6.28318 * 1.4 - t1) * amp1
        + cos(uv.x * 6.28318 * 2.8 + t2) * amp1 * 0.42;

    float amp2 = (0.022 + spec2 * 0.095 + mid * 0.025) * (0.25 + 0.75 * playing);
    float y2 = 0.72
        + sin(uv.x * 6.28318 * 2.1 + t2 * 1.3 + 1.2) * amp2
        - sin(uv.x * 6.28318 * 3.5 - t3 * 0.7) * amp2 * 0.35;

    float amp3 = (0.014 + treble * 0.065 + spec * 0.05) * (0.20 + 0.80 * playing);
    float y3 = 0.56
        + cos(uv.x * 6.28318 * 3.0 - t3 + 0.7) * amp3;

    // Soft silk fills beneath ribbons + razor-sharp luminous filament cores
    float d1 = uv.y - y1;
    float d2 = uv.y - y2;
    float d3 = uv.y - y3;

    float core1 = exp(-abs(d1) * 95.0) * (0.45 + 0.55 * spec);
    float glow1 = exp(-abs(d1) * 16.0) * 0.32;
    float fill1 = smoothstep(0.0, 0.015, d1) * exp(-max(0.0, d1) * 7.5) * 0.22;

    float core2 = exp(-abs(d2) * 85.0) * (0.35 + 0.65 * spec2);
    float glow2 = exp(-abs(d2) * 13.0) * 0.26;
    float fill2 = smoothstep(0.0, 0.015, d2) * exp(-max(0.0, d2) * 6.5) * 0.16;

    float core3 = exp(-abs(d3) * 110.0) * (0.25 + 0.55 * treble);
    float glow3 = exp(-abs(d3) * 22.0) * 0.18;

    // Edge fade so bottom cleanly joins the console card
    float bottomFade = 1.0 - smoothstep(0.82, 1.0, uv.y);
    float topFade = smoothstep(0.0, 0.08, uv.y);

    // Combine colors (single harmonious accent + slight lighter harmonic highlight)
    vec3 primary = accentColor.rgb;
    vec3 highlight = mix(accentColor.rgb, accentAlt.rgb, 0.65);
    vec3 filamentTint = mix(primary, vec3(1.0), isLight > 0.5 ? 0.12 : 0.42);

    float ribbonEnergy = (core1 + core2 * 0.8 + core3 * 0.65) * envX;
    float silkWash = (glow1 + fill1 + glow2 + fill2 + glow3) * envX;

    // Theme-aware intensity balance
    float lightScale = isLight > 0.5 ? 0.68 : 1.0;
    float glassScale = isGlass > 0.5 ? 0.85 : 1.0;

    vec3 col = primary * (bloom * (0.24 + bass * 0.18 * playing) + rings * 0.26)
             + highlight * (silkWash * (0.52 + 0.38 * playing))
             + filamentTint * (ribbonEnergy * (0.55 + 0.45 * playing));

    float alpha = (
        bloom * (0.22 + bass * 0.14 * playing) +
        rings * 0.22 +
        silkWash * (0.46 + 0.30 * playing) +
        ribbonEnergy * (0.62 + 0.35 * playing)
    ) * bottomFade * topFade * lightScale * glassScale;

    alpha = clamp(alpha, 0.0, isLight > 0.5 ? 0.48 : 0.78) * qt_Opacity;
    // Premultiplied output for Qt 6 ShaderEffect
    fragColor = vec4(col * lightScale * glassScale * bottomFade * topFade * qt_Opacity, alpha);
}
