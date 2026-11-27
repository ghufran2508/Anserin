#version 440

// Anserin Weather Minimal — Low-Angle Orbital Horizon
// Clean photographic Earth horizon anchored in corner:
// - Day view: Sunlit NASA Blue Marble Earth across upper-right, Sun in center-left space.
// - Night view: Camera pans smoothly toward the Moon on the right while Earth turns dark
//   with crisp geographic NASA city lights following real terrain and zero orange rim.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 accentColor;
    vec2 itemSize;
    float time;
    float solarHour;     // Smooth local solar hour (0.0 .. 24.0)
    float camYawOffset;  // Continuous pan factor: -1.0 (Day/Sun) .. 0.0 (Dusk) .. +1.0 (Night/Moon)
    float locLat;        // Real Location latitude (degrees, centers region on Earth)
    float locLon;        // Real Location longitude (degrees, centers region on Earth)
};

layout(binding = 1) uniform sampler2D texDay;    // NASA Blue Marble RGB
layout(binding = 2) uniform sampler2D texNight;  // NASA Night City Lights RGB
layout(binding = 3) uniform sampler2D texMoon;   // NASA Lunar Craters RGB
layout(binding = 4) uniform sampler2D texMasks;  // R = Clouds, G = Ocean Specular, B = Soft Cloud Shadow

const float PI  = 3.14159265359;
const float TAU = 6.28318530718;

float hash21(vec2 p) {
    p = fract(p * vec2(127.31, 311.73));
    p += dot(p, p + 41.29);
    return fract(p.x * p.y);
}

float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
        mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
        u.y
    );
}

float fbm3(vec2 p) {
    float v = 0.0, a = 0.5;
    mat2 rot = mat2(0.80, 0.60, -0.60, 0.80);
    for (int i = 0; i < 3; i++) {
        v += a * noise2(p);
        p = rot * p * 2.05 + vec2(3.7, 6.9);
        a *= 0.5;
    }
    return v;
}

vec2 sphereToEquirect(vec3 n) {
    float lat = asin(clamp(n.y, -1.0, 1.0));
    float lon = atan(n.x, n.z);
    return vec2(fract(lon / TAU + 0.5), clamp(0.5 - lat / PI, 0.002, 0.998));
}

vec3 rotY(vec3 v, float a) {
    float c = cos(a), s = sin(a);
    return vec3(v.x * c + v.z * s, v.y, -v.x * s + v.z * c);
}

vec3 rotX(vec3 v, float a) {
    float c = cos(a), s = sin(a);
    return vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c);
}

vec3 renderDeepSpace(vec2 uv, float aspect, float panNorm) {
    vec3 col = mix(vec3(0.012, 0.018, 0.038), vec3(0.005, 0.008, 0.018), clamp(uv.y * 1.1, 0.0, 1.0));
    vec2 panUv = vec2(uv.x + panNorm * 0.35, uv.y);
    float mwBand = exp(-pow((uv.y - 0.48 + (uv.x - 0.5) * 0.25) * 3.4, 2.0));
    float dust = fbm3(vec2(panUv.x * aspect * 1.5, panUv.y * 2.2) + vec2(2.1, -1.3));
    col += vec3(0.032, 0.056, 0.120) * mwBand * dust * 0.58;

    for (int layer = 0; layer < 3; layer++) {
        float sc = layer == 0 ? 78.0 : (layer == 1 ? 140.0 : 220.0);
        float pSpeed = layer == 0 ? 0.55 : (layer == 1 ? 0.38 : 0.24);
        vec2 g = vec2((uv.x + panNorm * pSpeed) * aspect, uv.y) * sc;
        vec2 id = floor(g);
        vec2 gv = fract(g) - 0.5;
        float h = hash21(id + float(layer) * 53.7);
        float thresh = layer == 0 ? 0.968 : (layer == 1 ? 0.976 : 0.985);
        if (h > thresh) {
            vec2 off = vec2(hash21(id + 11.3), hash21(id + 67.9)) - 0.5;
            float d = length(gv - off * 0.55);
            float sz = layer == 0 ? 0.072 : (layer == 1 ? 0.056 : 0.042);
            float star = exp(-d * d / (sz * sz));
            float tw = 0.62 + 0.38 * sin(time * (1.1 + fract(h * 19.3) * 2.4) + h * 41.0);
            vec3 tint = mix(vec3(0.76, 0.88, 1.0), vec3(1.0, 0.95, 0.86), fract(h * 13.1));
            col += tint * star * tw * (layer == 0 ? 0.90 : (layer == 1 ? 0.58 : 0.34));
        }
    }
    return col;
}

void main() {
    vec2 uv = qt_TexCoord0;
    float aspect = itemSize.x / max(1.0, itemSize.y);
    vec2 p = vec2((uv.x - 0.5) * aspect, 0.5 - uv.y);

    float pan = clamp(camYawOffset, -1.25, 1.25);
    float tMoon = smoothstep(-0.22, 0.72, pan); // 0 = Day/Sun view, 1 = Night/Moon view
    float tDay  = 1.0 - tMoon;

    // 1. Deep space backdrop
    vec3 col = renderDeepSpace(uv, aspect, pan);

    // 2. Massive low-angle Earth horizon anchored in corner
    float arcAng = pan * (PI * 0.42);
    float earthR = 1.06;
    vec2 earthCtr = vec2(-sin(arcAng) * 1.50, 0.42 + cos(arcAng) * 0.76 - 0.16);
    vec2 vFromEarth = p - earthCtr;
    float distE = length(vFromEarth);
    bool onEarth = distE < earthR;

    // 3. Realistic Sun (center-left in day view, pans smoothly out left)
    vec2 sunPos = vec2(0.04 - (pan + 1.0) * 1.12, 0.04);
    float sunVis = smoothstep(0.45, -0.45, pan);
    if (sunVis > 0.005) {
        vec2 ds = p - sunPos;
        float rSun = length(ds);
        float phi = atan(ds.y, ds.x);
        float pulse = 1.0 + 0.025 * sin(time * 1.5);

        float rays  = 0.82 + 0.18 * sin(phi * 7.0 + time * 0.25) * cos(phi * 11.0 - time * 0.17);
        float core  = smoothstep(0.072, 0.044, rSun);
        float inner = exp(-rSun * 12.5 / pulse) * (0.95 + 0.20 * rays);
        float mid   = exp(-rSun * 4.6 / pulse) * 0.40 * rays;
        float wide  = exp(-rSun * 1.85) * 0.16;
        float hFlare = exp(-abs(ds.y) * 58.0) * exp(-abs(ds.x) * 2.8) * 0.42;

        vec3 sCol = vec3(1.0, 0.99, 0.94) * core * 1.32
                  + vec3(1.0, 0.90, 0.64) * inner
                  + vec3(1.0, 0.80, 0.44) * mid
                  + vec3(0.92, 0.62, 0.30) * wide
                  + vec3(1.0, 0.90, 0.70) * hFlare;
        col += sCol * sunVis;
    }

    // 4. Clean Cratered Moon (right side in night view — crisp lunar sphere, NO artificial moon-light wash)
    vec2 moonPos = vec2(0.20 + (1.0 - pan) * 1.15, 0.05);
    float moonR = 0.122;
    float moonVis = smoothstep(-0.30, 0.55, pan);
    if (moonVis > 0.005) {
        vec2 dm = p - moonPos;
        float rM = length(dm);
        if (rM < moonR && !onEarth) {
            vec2 mn2 = dm / moonR;
            float mz = sqrt(max(0.0, 1.0 - dot(mn2, mn2)));
            vec3 mn = normalize(vec3(mn2.x, mn2.y, mz));
            vec2 mUv = vec2(fract(atan(mn.x, mn.z) / TAU + 0.36), clamp(0.5 - asin(clamp(mn.y, -1.0, 1.0)) / PI, 0.02, 0.98));
            vec3 mTex = texture(texMoon, mUv).rgb;
            vec3 mLight = normalize(vec3(-0.58, 0.26, 0.76));
            float mDiff = max(0.0, dot(mn, mLight));
            vec3 mCol = mTex * (0.14 + 1.04 * mDiff);
            float mAA = smoothstep(0.0, 0.14, mz);
            col = mix(col, mCol, moonVis * mAA);
        }
    }

    // 5. Outer Rayleigh Atmosphere (crisp blue along sunlit daytime horizon ONLY; whisper-dark at night, ZERO orange!)
    vec3 lightDirScreen = normalize(vec3(
        mix(-0.88, 0.55, tMoon),
        mix(-0.22, -0.35, tMoon),
        mix(0.46, -0.76, tMoon)
    ));

    if (distE >= earthR * 0.985 && distE < earthR + 0.24) {
        float alt = max(0.0, distE - earthR);
        vec2 limbDir2 = normalize(vFromEarth);
        vec3 limbN = normalize(vec3(limbDir2.x, limbDir2.y, 0.12));
        float limbLit = clamp(dot(limbN, lightDirScreen) * 0.85 + 0.42, 0.0, 1.0);

        float innerAtmo = exp(-alt * 30.0) * 0.92;
        float outerAtmo = exp(-alt * 11.5) * 0.36;
        vec3 atmoTint = mix(vec3(0.18, 0.48, 0.95), vec3(0.46, 0.84, 1.0), limbLit);
        // Smoothly attenuate outer atmosphere as Earth turns dark at night (no bright glow or orange rim)
        float atmoPower = mix(1.02, 0.14, tMoon);
        col += atmoTint * (innerAtmo + outerAtmo) * mix(0.32 + 0.72 * limbLit, 0.45, tMoon) * atmoPower;
    }

    // 6. Sweeping Earth Horizon Surface (Day: NASA Blue Marble + clouds; Night: dark terrain + crisp real city lights!)
    if (onEarth) {
        vec2 local2 = vFromEarth / earthR;
        float r2 = dot(local2, local2);
        float lz = sqrt(max(0.0001, 1.0 - r2));
        vec3 nView = normalize(vec3(local2.x, local2.y, lz));

        float latR = radians(locLat);
        float lonR = radians(locLon);

        float targetYaw = -pan * 0.66;
        float targetPitch = -0.22;
        vec3 nWork = rotY(nView, targetYaw);
        nWork = rotX(nWork, targetPitch);
        vec3 nFinal = normalize(rotY(rotX(nWork, -latR), lonR));

        vec2 eqUv = sphereToEquirect(nFinal);
        vec3 albedo = texture(texDay, eqUv).rgb;
        float oceanMask = texture(texMasks, eqUv).g;

        vec3 liftedLand = pow(clamp(albedo, 0.0, 1.0), vec3(0.76)) * 1.16;
        vec3 richOcean  = albedo * vec3(0.74, 1.04, 1.40) + vec3(0.012, 0.055, 0.145);
        vec3 baseAlbedo = mix(liftedLand, richOcean, smoothstep(0.25, 0.75, oceanMask));

        // Drifting real NASA cloud layer + subtle cloud shadow
        vec2 cloudUv = vec2(fract(eqUv.x - time * 0.0036), eqUv.y);
        float cloud = texture(texMasks, cloudUv).r;
        vec2 shadowUv = vec2(fract(cloudUv.x + 0.0045), clamp(cloudUv.y + 0.003, 0.002, 0.998));
        float cloudShadow = texture(texMasks, shadowUv).b;

        // Real NASA geographic night city lights (crisp warm gold along real coastlines & cities)
        vec3 cityRaw = texture(texNight, eqUv).rgb;
        float cityLum = dot(cityRaw, vec3(0.299, 0.587, 0.114));
        float landMask = 1.0 - smoothstep(0.35, 0.80, oceanMask);
        vec3 cityLights = mix(vec3(1.0, 0.72, 0.34), vec3(1.0, 0.95, 0.78), smoothstep(0.22, 0.85, cityLum))
                        * pow(cityLum, 0.88) * (1.55 + 0.55 * landMask);

        // Clean physically grounded Day <-> Night illumination (ZERO orange terminator/rim band!)
        float ndl = dot(nView, lightDirScreen);
        float dayBias = mix(0.46, -0.78, tMoon);
        float litVal = ndl + dayBias;

        float diffuse = smoothstep(-0.18, 0.38, litVal);
        float sunLit  = max(0.0, litVal);
        // Strong clean night mask when dark
        float nightMask = smoothstep(0.12, -0.24, litVal);

        // Ocean sun glint (daytime only)
        vec3 halfV = normalize(lightDirScreen + vec3(0.0, 0.0, 1.0));
        float spec = pow(max(0.0, dot(nView, halfV)), 38.0);
        vec3 oceanGlint = vec3(1.0, 0.96, 0.88) * spec * oceanMask * (1.0 - cloud * 0.82) * smoothstep(0.04, 0.32, litVal) * 0.78 * tDay;

        // Dark night Earth terrain (subtle dark navy-charcoal landmass/ocean distinction so geography reads cleanly!)
        vec3 nightTerrain = mix(vec3(0.020, 0.028, 0.044), vec3(0.009, 0.014, 0.026), smoothstep(0.25, 0.75, oceanMask));
        vec3 daySurface   = baseAlbedo * (1.0 - cloudShadow * 0.28) * (0.04 + 1.08 * pow(sunLit, 0.84) + 0.12 * diffuse) + oceanGlint;
        vec3 surfaceCol   = mix(nightTerrain, daySurface, diffuse);

        // Drifting clouds (bright white in daytime, very subtle dark veil over city lights at night)
        vec3 cloudCol = mix(vec3(0.015, 0.022, 0.036), vec3(0.97, 0.99, 1.0), smoothstep(-0.12, 0.34, litVal));
        surfaceCol = mix(surfaceCol, cloudCol, clamp(cloud * mix(0.24, 0.74, diffuse), 0.0, 0.80));

        // Real geographic city lights glowing cleanly across dark night continents
        surfaceCol += cityLights * nightMask * (1.0 - cloud * 0.35);

        // Clean crisp blue atmosphere limb ONLY where sunlit (subtle dark-blue contour at night, ZERO orange!)
        float fresnel = pow(1.0 - lz, 3.0);
        vec3 rimCol = mix(vec3(0.14, 0.32, 0.62), vec3(0.46, 0.86, 1.0), diffuse);
        surfaceCol += rimCol * fresnel * mix(0.16, 0.92, diffuse);

        float edgeAA = smoothstep(0.0, 0.07, lz);
        col = mix(col, surfaceCol, edgeAA);
    }

    // Subtle top edge vignette so HUD text stays crisp
    col *= (1.0 - smoothstep(0.24, 0.0, uv.y) * 0.34);

    // Clean cinematic tone curve
    col = col / (col + vec3(0.74)) * 1.50;
    col = clamp(col, 0.0, 1.0);

    fragColor = vec4(col, 1.0) * qt_Opacity;
}
