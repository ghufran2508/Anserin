#version 440

// Realistic Sun & Moon for the Ground sky (Minimal Weather). Replaces SmartSkyBackdrop's flat discs.
// Sun:  wavelength-dependent limb darkening (edge redder & dimmer), faint granulation, atmospheric
//       reddening + dimming toward the horizon, refraction flattening + shimmer right at the horizon,
//       and a short aureole (its emitted light) that the mountain ridge blocks like the other sky layers.
// Moon: real lunar albedo map, Lommel-Seeliger shading (flat-bright full moon, sharp terminator),
//       real synodic phase lit from below the horizon, earthshine on the dark side, horizon reddening,
//       and a soft moonlight glow that scales with how much of the Moon is lit.
// Output is premultiplied; the glow is additive (alpha 0) so the sky stays in front of the dark limb.
// Compile: /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o celestial_body.frag.qsb celestial_body.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;
    vec2 bodyPos;       // normalized centre
    float bodyR;        // disc radius in item pixels
    float horizonY;     // normalized horizon line (disc is clipped below it)
    float sunUp;        // 1 sun, 0 moon
    float lowFactor;    // 0 high in the sky .. 1 on the horizon
    float moonPhase;    // 0 new .. 0.5 full .. 1
    float bodyVis;      // cloud veil from SmartSkyBackdrop (1 clear .. 0.18 storm)
    float cloudCover;
    float cloudTone;
    float time;
};
layout(binding = 1) uniform sampler2D texMoon;

const float PI = 3.14159265;
const float TAU = 6.28318531;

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
float vnoise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + vec2(1, 0)), u.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), u.x), u.y);
}

void main() {
    vec2 px = qt_TexCoord0 * itemSize;
    vec2 c = bodyPos * itemSize;
    float R = max(4.0, bodyR);
    float low = clamp(lowFactor, 0.0, 1.0);

    // Atmospheric refraction: squash + gentle shimmer only in the last few degrees above the horizon
    float flat6 = pow(low, 6.0);
    vec2 d = px - c;
    d.x += sin(d.y * 0.85 + time * 2.6) * 0.55 * pow(low, 10.0);
    d.y /= (1.0 - 0.15 * flat6);
    float rr = length(d) / R;

    // Clip at the horizon line like the old discs (mountains sit in front anyway)
    float aboveH = 1.0 - smoothstep(horizonY * itemSize.y - 0.5, horizonY * itemSize.y + 0.5, px.y);

    // Veil: thin cloud spreads the light, thick cloud hides the disc
    float veil = clamp(cloudCover * (1.0 - 0.35 * cloudTone), 0.0, 1.0);
    float edgeSoft = mix(0.9, R * 0.55, veil * veil);
    float disc = clamp((R - length(d)) / edgeSoft + 0.5, 0.0, 1.0);

    // Ridge occlusion for emitted light (same gating as the sky shaders: no bleed when hidden behind a peak)
    float clearRidge = smoothstep(-0.02, 0.06, skylineY(bodyPos.x) - bodyPos.y);
    float vis = clamp(bodyVis, 0.0, 1.0);
    // Behind cloud the body only adds light (cloud is in front of it), so it may never darken the sky
    float cover = smoothstep(0.5, 0.95, vis);

    vec3 rgb = vec3(0.0);
    float alpha = 0.0;

    if (sunUp > 0.5) {
        // Extinction colour: white-hot high up -> gold -> deep orange at the horizon
        vec3 tint = mix(vec3(1.0, 0.985, 0.95), vec3(1.0, 0.80, 0.52), smoothstep(0.25, 0.75, low));
        tint = mix(tint, vec3(1.0, 0.50, 0.20), pow(low, 3.0));
        // High sun is far brighter than its aureole (limb darkening only shows once it dims near the horizon)
        float bright = mix(3.4, 1.15, pow(low, 1.4));

        if (rr < 1.15) {
            float re = min(rr, 0.97);   // keep the AA rim at limb colour, not black
            float mu = sqrt(max(0.0, 1.0 - re * re));
            vec3 limb = vec3(pow(mu, 0.32), pow(mu, 0.48), pow(mu, 0.70)); // blue darkens most at the limb
            float gran = 1.0 + 0.045 * (vnoise(d / R * 7.0 + vec2(time * 0.04, -time * 0.03)) - 0.5);
            vec3 sun = tint * limb * (0.55 + 0.45 * mix(1.0, 0.82, low)) * bright * gran;
            sun = vec3(1.0) - exp(-sun * 1.9);          // highlight rolloff: centre burns white, edge keeps colour
            float a = disc * vis * aboveH;
            rgb += sun * a;
            alpha += a * cover;
        }
        // Aureole: bright forward-scatter right around the disc (emitted light, ground only)
        float e = max(0.0, rr - 1.0);
        float aureole = 0.26 * exp(-e * 2.4) + 0.10 * exp(-e * 0.45);
        aureole *= mix(1.0, 1.55, veil) * mix(1.0, 0.75, low);
        vec3 glowCol = mix(tint, vec3(1.0, 0.93, 0.80), 0.25);
        rgb += glowCol * aureole * (1.0 - disc) * clearRidge * vis * aboveH;
    } else {
        float ph = fract(moonPhase) * TAU;
        float litFrac = 0.5 * (1.0 - cos(ph));
        if (rr < 1.15) {
            float r2 = min(rr * rr, 0.94);
            vec3 n = vec3(d.x / R, -d.y / R, sqrt(max(0.0, 1.0 - r2)));
            n = normalize(n + vec3(0.0, 0.0, 1e-4));
            // Equirect albedo map, near side centred (u = 0.5)
            vec2 muv = vec2(0.5 + atan(n.x, n.z) / TAU, 0.5 - asin(clamp(n.y, -1.0, 1.0)) / PI);
            float alb = dot(texture(texMoon, clamp(muv, vec2(0.002), vec2(0.998))).rgb, vec3(0.299, 0.587, 0.114));
            alb = clamp(pow(alb, 1.6) * 1.9, 0.0, 1.2);  // maria darker, highlands brighter (reads at ~26px)

            // Sun lies below the horizon: lit limb faces sideways (waxing right / waning left) and slightly down
            float s = sin(ph);
            vec3 L = normalize(vec3(s, -0.38 * abs(s), -cos(ph)));
            float mu0 = dot(n, L);
            float muV = max(n.z, 0.02);
            float ls = mu0 > 0.0 ? 2.0 * mu0 / (mu0 + muV) : 0.0;  // Lommel-Seeliger
            ls = min(ls, 1.25) * smoothstep(-0.015, 0.06, mu0);
            float opp = 1.0 + 0.22 * smoothstep(0.85, 1.0, litFrac);  // opposition surge near full

            vec3 tint = mix(vec3(0.97, 0.96, 0.91), vec3(1.0, 0.72, 0.45), pow(low, 2.2));
            vec3 moon = tint * alb * ls * opp * mix(1.05, 0.80, low);
            vec3 earthshine = vec3(0.62, 0.72, 0.95) * alb * 0.07 * pow(1.0 - litFrac, 2.0) * (1.0 - smoothstep(-0.05, 0.05, mu0));
            vec3 col = moon + earthshine;
            float a = disc * vis * aboveH;
            rgb += col * a;
            // Bright parts cover the stars behind; the dark limb lets the sky in front show through
            alpha += a * cover * clamp(dot(col, vec3(0.3333)) * 1.6 + 0.10, 0.0, 1.0);
        }
        float e = max(0.0, rr - 1.0);
        float glow = (0.20 * exp(-e * 1.5) + 0.07 * exp(-e * 0.35)) * mix(1.0, 1.6, veil);
        glow *= pow(litFrac, 1.3);
        vec3 glowCol = mix(vec3(0.80, 0.86, 1.0), vec3(1.0, 0.78, 0.55), pow(low, 2.2));
        rgb += glowCol * glow * (1.0 - disc) * clearRidge * vis * aboveH;
    }

    fragColor = vec4(rgb, clamp(alpha, 0.0, 1.0)) * qt_Opacity;
}
