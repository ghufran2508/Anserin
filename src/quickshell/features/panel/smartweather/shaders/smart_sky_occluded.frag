#version 440

// Smart Weather Atmospheric Sky Shader with Physical Mountain Ridge Occlusion (Minimal Weather).
// Derived from Anserin's smart_sky_blur.frag, adding exact far-mountain skylineY(x) occlusion
// so when the Sun/Moon hides behind a mountain peak, direct radial solar bloom/scatter is
// physically blocked instead of bleeding unnaturally into the sky over the dark ridge.
// Compile: /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o smart_sky_occluded.frag.qsb smart_sky_occluded.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;
    float time;
    float cloudDrift;
    vec4 skyTop;
    vec4 skyMid;
    vec4 skyLow;
    vec4 groundCol;
    vec4 bodyCol;       // rgb = sun/moon tint, a = bodyShow (0..1)
    vec2 bodyPos;       // normalized (0..1) x, y of sun/moon
    float horizonY;     // normalized (0..1) horizon line position
    float daylight;     // 0 = night, 1 = day
    float sunUp;        // 1 = sun, 0 = moon
    float cloudCover;   // 0..1
    float cloudTone;    // 0 = bright white/warm, 1 = dark storm
    float mistAmt;      // 0..1
    float flashAmt;     // 0..1
    float glowPower;    // Sun 1, Moon by lit fraction (new moon barely glows)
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

float softCloudField(vec2 uv, float drift) {
    vec2 p = vec2(uv.x * 3.2 - drift * 0.055, uv.y * 5.0);
    float a = sin(p.x * 1.15 + sin(p.y * 1.3 + time * 0.06)) * 0.5 + 0.5;
    float b = sin(p.x * 2.15 - p.y * 0.9 - drift * 0.03 + 1.7) * 0.5 + 0.5;
    float c = cos(p.x * 0.72 + p.y * 1.8 + drift * 0.02 + 3.1) * 0.5 + 0.5;
    float blob = a * 0.45 + b * 0.35 + c * 0.20;
    return smoothstep(0.28, 0.82, blob);
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 px = uv * res;
    float aspect = res.x / max(res.y, 1.0);

    float hY = horizonY;
    float skyT = clamp(uv.y / max(hY, 0.001), 0.0, 1.0);

    // Base multi-stop sky gradient
    vec3 skyCol = mix(skyTop.rgb, skyMid.rgb, smoothstep(0.0, 0.62, skyT));
    skyCol = mix(skyCol, skyLow.rgb, smoothstep(0.45, 1.0, skyT));

    // Physical mountain occlusion check at the celestial body's exact X coordinate!
    float bodyRidge = skylineY(bodyPos.x);
    // sunClear = 1 when Sun/Moon is cleanly above the mountain peak, 0 when tucked behind it!
    float sunClear = smoothstep(-0.02, 0.065, bodyRidge - bodyPos.y);

    vec2 dBody = (uv - bodyPos) * vec2(aspect, 1.0);
    float distBody = length(dBody);

    float nearHorizon = 1.0 - smoothstep(0.0, 0.36, max(0.0, hY - bodyPos.y));
    float bodyAbove = smoothstep(-0.08, 0.04, hY - bodyPos.y);
    float bodyVis = bodyCol.a * bodyAbove;
    float directVis = bodyVis * sunClear * glowPower; // ZERO direct radial scatter when hidden behind peak!

    // Atmospheric Mie/Rayleigh glow around sun or moon — gated strictly by sunClear!
    float wideBloom = exp(-distBody * (sunUp > 0.5 ? 2.4 : 3.4)) * (sunUp > 0.5 ? (0.34 + 0.16 * nearHorizon) : 0.22);
    float midBloom = exp(-distBody * (sunUp > 0.5 ? 7.0 : 9.0)) * (sunUp > 0.5 ? 0.36 : 0.24);
    float tightBloom = exp(-distBody * (sunUp > 0.5 ? 16.0 : 18.0)) * (sunUp > 0.5 ? 0.42 : 0.26);

    // Subtle twilight horizon warmth (muted when occluded so no bright fake sun hotspot leaks!)
    float horizBand = exp(-abs(uv.y - hY) * 14.0);
    float horizX = exp(-abs(uv.x - bodyPos.x) * aspect * (1.35 - 0.45 * nearHorizon));
    float horizIntensity = sunUp > 0.5 ? (0.12 + 0.36 * nearHorizon) : 0.18;
    float horizGlow = horizBand * (0.20 + 0.55 * horizX * (0.35 + 0.65 * sunClear)) * horizIntensity;

    // Soft blurred atmospheric clouds
    float cloudMask = smoothstep(0.0, 0.18, skyT) * (1.0 - smoothstep(0.76, 1.0, skyT));
    float cloudDensity = softCloudField(vec2(uv.x, skyT), cloudDrift) * cloudMask * cloudCover;

    vec3 cloudLight = mix(vec3(0.24, 0.29, 0.42), vec3(0.95, 0.96, 0.99), daylight);
    vec3 cloudDark = mix(vec3(0.09, 0.11, 0.17), vec3(0.42, 0.47, 0.56), daylight);
    vec3 cloudCol = mix(cloudLight, cloudDark, cloudTone);
    cloudCol = mix(cloudCol, bodyCol.rgb, 0.30 * nearHorizon * (1.0 - cloudTone) * sunUp * (0.25 + 0.75 * sunClear) * bodyVis);

    vec3 col = skyCol;
    // Direct radial sun scatter ONLY when sun clears the mountain silhouette!
    col += bodyCol.rgb * (wideBloom + midBloom + tightBloom) * directVis * (1.0 - 0.55 * cloudCover);
    // Gentle ambient twilight horizon glow
    col += mix(skyLow.rgb, bodyCol.rgb, 0.52) * horizGlow * (0.30 + 0.70 * bodyVis) * mix(0.55, 1.0, glowPower);
    col = mix(col, cloudCol, clamp(cloudDensity * 0.62, 0.0, 0.72));

    // Velvety low mist
    if (mistAmt > 0.005) {
        float mistBand = exp(-abs(uv.y - (hY - 0.02)) * 7.5);
        float mistWave = 0.72 + 0.28 * sin(uv.x * 5.0 - time * 0.14 + uv.y * 6.0);
        vec3 mistCol = mix(vec3(0.32, 0.38, 0.48), vec3(0.86, 0.90, 0.95), daylight);
        col = mix(col, mistCol, clamp(mistBand * mistWave * mistAmt * 0.58, 0.0, 0.65));
    }

    // Subtle top readability scrim + gentle vignette
    float topScrim = (1.0 - smoothstep(0.0, 0.30, uv.y)) * (0.16 + 0.20 * daylight);
    float vignette = smoothstep(0.45, 1.25, length((uv - 0.5) * vec2(1.15, 1.0))) * 0.20;
    col *= (1.0 - clamp(topScrim + vignette, 0.0, 0.46));

    // Filmic rolloff + storm flash + subtle dithering
    col = col / (1.0 + col * 0.22);
    col = mix(col, vec3(0.92, 0.95, 1.0), clamp(flashAmt * 0.55, 0.0, 0.55));
    float grain = fract(sin(dot(floor(px), vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
    col += grain * (1.0 / 255.0);

    fragColor = vec4(clamp(col, 0.0, 1.0), 1.0) * qt_Opacity;
}
