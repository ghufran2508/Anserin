// Physically-Occluded Atmospheric Rays, Volumetric Clouds & Night Aurora Shader (Minimal Weather).
// Shares the EXACT far-mountain ridge polyline with WeatherMountainLayer.qml so:
// - When the Sun/Moon hides behind a mountain peak, direct radial rays/scatter are physically occluded!
// - Rays & solar halo are masked strictly above skylineY(uv.x) (never bleed across dark foreground peaks).
// - Only realistic backlit diffraction rim-glow creeps softly along the sky just above the ridge crest.
// Compile: /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o sky_occlusion_rays.frag.qsb sky_occlusion_rays.frag
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;
    float time;
    float cloudDrift;
    float daylight;      // 0 night .. 1 day
    float golden;        // 0..1 sunrise/sunset warmth
    float cloudAmt;      // 0..1
    float cloudTone;     // 0 bright .. 1 dark storm
    float rainAmt;       // 0..1
    float bodyVis;       // 0..1 body visibility from SmartSkyBackdrop
    vec2 bodyPos;        // normalized sun/moon position (0..1)
    vec4 bodyColor;      // sun/moon color
    vec4 accentColor;    // theme accent for subtle night aurora
    float sunUp;         // 1 sun, 0 moon (the Moon is too dim for visible crepuscular rays)
    float glowPower;     // Sun 1, Moon by lit fraction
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

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    for (int i = 0; i < 4; i++) {
        v += a * noise(p);
        p = p * 2.03 + vec2(17.1, 31.7);
        a *= 0.5;
    }
    return v;
}

void main() {
    vec2 uv = qt_TexCoord0;
    float aspect = itemSize.x / max(1.0, itemSize.y);

    // Exact mountain silhouette occlusion mask: 1 strictly above the ridge, 0 inside/below the mountain!
    float rY = skylineY(uv.x);
    float aboveRidge = 1.0 - smoothstep(rY - 0.012, rY + 0.008, uv.y);

    // Physical Sun/Moon clearance above the mountain ridge directly at bodyPos.x!
    // If bodyPos.y > skylineY(bodyPos.x), the sun is HIDDEN behind the mountain -> sunClear = 0!
    float bodyRidge = skylineY(bodyPos.x);
    float sunClear = smoothstep(-0.025, 0.055, bodyRidge - bodyPos.y);
    // Soft backlit twilight diffraction still visible slightly when just behind a peak (within 0.14 below crest)
    float behindPeak = smoothstep(-0.16, 0.02, bodyRidge - bodyPos.y) * (1.0 - sunClear);

    vec2 dBody = (uv - bodyPos) * vec2(aspect, 1.0);
    float dist = length(dBody);
    vec3 rayTint = mix(bodyColor.rgb, vec3(1.0, 0.86, 0.64), golden * 0.50);

    vec3 col = vec3(0.0);
    float alpha = 0.0;

    // 1. Physically-Occluded Solar Halo & Crepuscular Rays (ONLY when sun clears mountain + ONLY above ridge!)
    float weatherDim = (1.0 - cloudTone * 0.72) * (1.0 - rainAmt * 0.65) * bodyVis * glowPower;
    if (aboveRidge > 0.001 && weatherDim > 0.01) {
        // Direct solar scatter & rays ONLY when sunClear > 0
        float halo = exp(-dist * 3.4) * (0.28 + golden * 0.24) * sunClear;
        float ang = atan(dBody.y, dBody.x);
        float rp1 = sin(ang * 8.0 + time * 0.22) * 0.5 + 0.5;
        float rp2 = sin(ang * 14.0 - time * 0.16 + 1.3) * 0.5 + 0.5;
        float rayShape = pow(rp1 * 0.6 + rp2 * 0.4, 2.8);

        // Ray-march 4 quick occlusion samples along segment from pixel toward Sun to check ridge shadows!
        float rayVis = sunClear;
        for (int s = 1; s <= 4; s++) {
            float f = float(s) / 5.0;
            vec2 sp = mix(uv, bodyPos, f);
            float occ = 1.0 - smoothstep(skylineY(sp.x) - 0.008, skylineY(sp.x) + 0.015, sp.y);
            rayVis *= mix(0.25, 1.0, occ);
        }

        float rays = rayShape * exp(-dist * 2.1) * smoothstep(0.05, 0.22, dist)
                   * (0.14 + golden * 0.20 + daylight * 0.08) * rayVis * sunUp;

        // Subtle backlit diffraction glow creeping just above the mountain crest when Sun hides behind peak
        float crestProx = exp(-abs(uv.y - rY) * 28.0) * exp(-abs(uv.x - bodyPos.x) * aspect * 2.2);
        float rimGlow = crestProx * behindPeak * (0.26 + golden * 0.28);

        float solarA = (halo * 0.70 + rays * 0.85 + rimGlow * 0.75) * aboveRidge * weatherDim;
        col += rayTint * (halo + rays + rimGlow) * aboveRidge * weatherDim;
        alpha += solarA;
    }

    // 2. Soft Volumetric Drifting Clouds (strictly above mountains so mountains sit cleanly in front)
    if (aboveRidge > 0.001) {
        vec2 cUv = vec2(uv.x * aspect * 1.35 - cloudDrift * 0.045, uv.y * 2.7);
        float c1 = fbm(cUv);
        float c2 = fbm(cUv * 1.85 + vec2(cloudDrift * 0.022, 2.3));
        float cloudD = smoothstep(0.56 - cloudAmt * 0.28, 0.86 - cloudAmt * 0.14, c1 * 0.65 + c2 * 0.35);
        cloudD *= smoothstep(0.0, 0.12, uv.y) * (1.0 - smoothstep(0.55, 0.76, uv.y)) * aboveRidge;

        float sunRim = exp(-dist * 2.4) * (0.45 + golden * 0.45) * (sunClear + behindPeak * 0.35) * bodyVis * glowPower;
        vec3 cloudBase = mix(vec3(0.24, 0.32, 0.48), vec3(0.95, 0.97, 1.0), daylight);
        cloudBase = mix(cloudBase, vec3(1.0, 0.74, 0.54), golden * 0.58);
        cloudBase = mix(cloudBase, vec3(0.32, 0.38, 0.48), cloudTone * 0.76);
        vec3 cloudLit = mix(cloudBase, rayTint, sunRim * (1.0 - cloudTone * 0.65));
        float cA = cloudD * (0.20 + cloudAmt * 0.34);
        col += cloudLit * cA;
        alpha += cA * 0.80;
    }

    // 3. Delicate Night Aurora Ribbon (strictly above mountains, night & clear only)
    float nightVis = smoothstep(0.32, 0.02, daylight) * (1.0 - cloudTone * 0.85) * (1.0 - rainAmt * 0.85) * aboveRidge;
    if (nightVis > 0.01) {
        float wave = 0.25 + 0.07 * sin(uv.x * 5.0 + time * 0.32) + 0.035 * cos(uv.x * 8.5 - time * 0.20);
        float band = exp(-abs(uv.y - wave) * 15.0);
        float curtain = 0.55 + 0.45 * noise(vec2(uv.x * 11.0 - time * 0.25, uv.y * 3.0));
        float aur = band * curtain * smoothstep(0.06, 0.24, uv.x) * (1.0 - smoothstep(0.76, 0.95, uv.x)) * nightVis;
        vec3 aurCol = mix(accentColor.rgb, vec3(0.42, 0.90, 0.84), 0.45);
        col += aurCol * aur * 0.34;
        alpha += aur * 0.28;
    }

    alpha = clamp(alpha, 0.0, 0.82) * qt_Opacity;
    fragColor = vec4(col * qt_Opacity, alpha);
}
