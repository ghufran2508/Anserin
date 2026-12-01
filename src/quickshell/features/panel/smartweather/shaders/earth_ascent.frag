#version 440

// Orbital Earth Shader with Smooth Ground-to-Space Camera Ascent (`ascent`: 0.0 = atmospheric liftoff -> 1.0 = orbit).
// Preserves Anserin's real NOAA Sun direction, real synodic Moon phase, and night city lights while smoothly
// pulling the camera back from grazing low-altitude horizon curvature into the framed orbital view.
// Compile: /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o earth_ascent.frag.qsb earth_ascent.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 accentColor;
    vec2 itemSize;
    float time;
    float camYawOffset;
    float locLat;
    float locLon;
    float moonPhase;
    float ascent;        // 0.0 liftoff -> 1.0 full orbit framing
    vec3 sunDir;
};

layout(binding = 1) uniform sampler2D texDay;
layout(binding = 2) uniform sampler2D texNight;
layout(binding = 3) uniform sampler2D texMoon;
layout(binding = 4) uniform sampler2D texMasks;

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
    return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
               mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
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

vec3 starfield(vec2 uv, float aspect, float pan, float asc) {
    // Parallax upward motion of stars during liftoff
    vec2 sUv = vec2(uv.x, uv.y - (1.0 - asc) * 0.28);
    vec3 col = mix(vec3(0.010, 0.014, 0.030), vec3(0.004, 0.006, 0.014), clamp(uv.y * 1.1, 0.0, 1.0));
    float band = exp(-pow((sUv.y - 0.48 + (sUv.x - 0.5) * 0.25) * 3.4, 2.0));
    col += vec3(0.026, 0.044, 0.095) * band * fbm3(vec2((sUv.x + pan * 0.35) * aspect * 1.5, sUv.y * 2.2)) * 0.55;
    for (int layer = 0; layer < 3; layer++) {
        float sc = layer == 0 ? 78.0 : (layer == 1 ? 140.0 : 220.0);
        float speed = layer == 0 ? 0.55 : (layer == 1 ? 0.38 : 0.24);
        vec2 g = vec2((sUv.x + pan * speed) * aspect, sUv.y) * sc;
        vec2 id = floor(g);
        vec2 gv = fract(g) - 0.5;
        float h = hash21(id + float(layer) * 53.7);
        float thresh = layer == 0 ? 0.968 : (layer == 1 ? 0.976 : 0.985);
        if (h > thresh) {
            vec2 off = vec2(hash21(id + 11.3), hash21(id + 67.9)) - 0.5;
            float d = length(gv - off * 0.55);
            float sz = layer == 0 ? 0.072 : (layer == 1 ? 0.056 : 0.042);
            float tw = 0.62 + 0.38 * sin(time * (1.1 + fract(h * 19.3) * 2.4) + h * 41.0);
            vec3 tint = mix(vec3(0.76, 0.88, 1.0), vec3(1.0, 0.95, 0.86), fract(h * 13.1));
            col += tint * exp(-d * d / (sz * sz)) * tw * (layer == 0 ? 0.85 : (layer == 1 ? 0.55 : 0.32));
        }
    }
    return col;
}

// Sun seen from orbit: white photosphere, wavelength-dependent limb darkening, faint granulation, 1px edge
float sunDiscA(vec2 d, float r) {
    return clamp((r - length(d)) * itemSize.y + 0.5, 0.0, 1.0);
}
vec3 spaceSun(vec2 d, float r) {
    float rr = min(1.0, length(d) / r);
    float mu = sqrt(max(0.0, 1.0 - rr * rr));
    vec3 limb = vec3(pow(mu, 0.55), pow(mu, 0.80), pow(mu, 1.15));   // white core, amber-dimmed limb
    vec2 q = d / r;
    float gran = 1.0 + 0.03 * sin(q.x * 23.0 + time * 0.20) * sin(q.y * 19.0 - time * 0.15);
    // HDR on purpose: the final filmic curve (col / (col + 0.74) * 1.5) needs ~3+ to reach pure white
    return vec3(1.0, 0.985, 0.955) * limb * 4.2 * gran;
}

// Camera-lens bloom around the Sun (HDR, before the filmic curve): tight white core glow -> wide warm veil
vec3 lensBloom(float rs) {
    float core = 2.2 * exp(-rs * 38.0);
    float mid = 0.55 * exp(-rs * 11.0);
    float wide = 0.12 * exp(-rs * 3.5);
    return vec3(1.0, 0.96, 0.90) * core + vec3(1.0, 0.88, 0.70) * mid + vec3(1.0, 0.80, 0.60) * wide;
}

void main() {
    vec2 uv = qt_TexCoord0;
    float aspect = itemSize.x / max(1.0, itemSize.y);
    vec2 p = vec2((uv.x - 0.5) * aspect, 0.5 - uv.y);

    // Smooth camera ascent curve (e = 0 low atmosphere -> 1 orbital framing)
    float asc = clamp(ascent, 0.0, 1.0);
    float e = asc * asc * (3.0 - 2.0 * asc);
    float pan = clamp(camYawOffset, -1.25, 1.25) * mix(0.25, 1.0, e);

    float latR = radians(locLat);
    float lonR = radians(locLon);
    float yaw = -pan * 0.66;
    // Camera pitches smoothly from steep downward liftoff (-0.78) to orbital horizon (-0.22)
    float pitch = mix(-0.78, -0.22, e);
    vec3 S = normalize(sunDir);
    vec3 sV = rotY(rotX(rotX(rotY(S, -lonR), latR), -pitch), -yaw);

    vec3 col = starfield(uv, aspect, pan, e);

    // Earth starts as a vast low-altitude horizon filling the bottom, then recedes & curves into orbit!
    float arcAng = pan * (PI * 0.42);
    float targetR = 1.06;
    vec2 targetCtr = vec2(-sin(arcAng) * 1.50, 0.26 + cos(arcAng) * 0.76);
    float earthR = mix(2.45, targetR, e);
    vec2 earthCtr = mix(vec2(0.0, -2.50), targetCtr, e);

    vec2 fromE = p - earthCtr;
    float distE = length(fromE);
    bool onEarth = distE < earthR;
    vec2 limbDir = fromE / max(distE, 1e-4);

    vec2 sDir2 = length(sV.xy) > 1e-4 ? normalize(sV.xy) : vec2(-1.0, 0.0);

    // Moon enters smoothly as the orbital camera settles
    vec2 moonPos = vec2(0.20 + (1.0 - pan) * 1.15, 0.05 + (1.0 - e) * 0.38);
    float moonR = 0.115 * mix(0.75, 1.0, e);
    float moonVis = smoothstep(-0.30, 0.55, pan) * smoothstep(0.25, 0.85, e);
    if (moonVis > 0.005 && !onEarth) {
        vec2 dm = (p - moonPos) / moonR;
        float r2 = dot(dm, dm);
        if (r2 < 1.0) {
            float mz = sqrt(1.0 - r2);
            vec3 mn = vec3(dm, mz);
            // Near side centred on the real lunar albedo map
            vec2 mUv = vec2(0.5 + atan(mn.x, mn.z) / TAU, clamp(0.5 - asin(clamp(mn.y, -1.0, 1.0)) / PI, 0.02, 0.98));
            float alb = dot(texture(texMoon, mUv).rgb, vec3(0.299, 0.587, 0.114));
            alb = clamp(pow(alb, 1.35) * 1.55, 0.0, 1.2);
            // Real synodic phase; the lit limb faces the real Sun direction on screen
            float ph = fract(moonPhase) * TAU;
            float litFrac = 0.5 * (1.0 - cos(ph));
            vec3 mL = normalize(vec3(sDir2 * abs(sin(ph)), -cos(ph)));
            float mu0 = dot(mn, mL);
            float ls = mu0 > 0.0 ? 2.0 * mu0 / (mu0 + max(mz, 0.02)) : 0.0;   // Lommel-Seeliger: full moon stays bright to the limb
            ls = min(ls, 1.25) * smoothstep(-0.01, 0.05, mu0);
            vec3 mCol = vec3(0.97, 0.96, 0.92) * alb * ls * (1.0 + 0.22 * smoothstep(0.85, 1.0, litFrac));
            mCol += vec3(0.60, 0.70, 0.95) * alb * 0.06 * pow(1.0 - litFrac, 2.0) * (1.0 - smoothstep(-0.05, 0.05, mu0)); // earthshine
            float mEdge = clamp((1.0 - sqrt(r2)) * moonR * itemSize.y + 0.5, 0.0, 1.0);
            col = mix(col, mCol, moonVis * mEdge);
        }
    }

    // Real Sun projection & daytime framing. No air up here, so no sky glow or rays: just a sharp HDR disc plus
    // a camera-lens bloom (added after the Earth, like a lens would) - Mo 2026-11-28
    vec3 bloom = vec3(0.0);
    vec3 upHere = vec3(cos(latR) * sin(lonR), sin(latR), cos(latR) * cos(lonR));
    float sunAltS = dot(S, upHere);
    // Real projection only from sunset on (same fix as src earth_space.frag: avoids a double Sun by day)
    if (sV.z < -0.02 && sunAltS < 0.07) {
        vec2 sunPos = earthCtr + sV.xy / (-sV.z) * 1.1;
        bool hidden = length(sunPos - earthCtr) < earthR;
        if (!hidden && !onEarth) {
            float a = smoothstep(0.2, 0.85, e);
            col = mix(col, spaceSun(p - sunPos, 0.046), sunDiscA(p - sunPos, 0.046) * a);
        }
        if (!hidden) bloom += lensBloom(length(p - sunPos)) * smoothstep(0.2, 0.85, e);
    }
    {
        // Daytime Sun follows only its height over the user's place (the real projection leaves the frame ~15:00-sunset)
        float dayVis = smoothstep(0.0, 0.015, sunAltS) * smoothstep(0.30, -0.55, pan) * smoothstep(0.25, 0.85, e);
        if (dayVis > 0.005) {
            vec2 daySun = vec2(-0.20 - (1.0 + pan) * 1.15, mix(-0.10, 0.16, clamp(sunAltS, 0.0, 1.0)) + (1.0 - e) * 0.30);
            if (!onEarth) col = mix(col, spaceSun(p - daySun, 0.052), sunDiscA(p - daySun, 0.052) * dayVis);
            bloom += lensBloom(length(p - daySun)) * dayVis;
        }
    }
    {
        float limbBand = exp(-pow((distE - earthR) / 0.035, 2.0));
        float facing = pow(max(0.0, dot(limbDir, sDir2)), 10.0);
        col += vec3(1.0, 0.82, 0.58) * limbBand * facing * smoothstep(0.30, -0.10, sV.z) * smoothstep(-0.85, -0.15, sV.z) * 0.9;
    }

    // Atmosphere halo outside Earth's limb
    if (!onEarth && distE < earthR + 0.28) {
        float alt = distE - earthR;
        vec3 limbN = normalize(vec3(limbDir, 0.10));
        float limbLit = smoothstep(-0.25, 0.45, dot(limbN, sV));
        float haze = exp(-alt * 28.0) * 0.90 + exp(-alt * 10.0) * 0.34;
        col += vec3(0.30, 0.62, 1.0) * haze * (0.08 + 0.92 * limbLit);
    }

    if (onEarth) {
        vec2 l2 = fromE / earthR;
        float lz = sqrt(max(0.0001, 1.0 - dot(l2, l2)));
        vec3 nView = vec3(l2, lz);
        vec3 nEarth = normalize(rotY(rotX(rotX(rotY(nView, yaw), pitch), -latR), lonR));

        vec2 eq = sphereToEquirect(nEarth);
        vec3 albedo = texture(texDay, eq).rgb;
        float ocean = smoothstep(0.25, 0.75, texture(texMasks, eq).g);
        vec2 cUv = vec2(fract(eq.x - time * 0.0036), eq.y);
        float cloud = texture(texMasks, cUv).r;
        float cloudShadow = texture(texMasks, vec2(fract(cUv.x + 0.0045), clamp(cUv.y + 0.003, 0.002, 0.998))).b;

        float mu = dot(nEarth, S);
        float day = smoothstep(-0.06, 0.10, mu);
        float sunH = max(0.0, mu);

        vec3 ground = mix(pow(clamp(albedo, 0.0, 1.0), vec3(0.85)) * 1.08,
                          albedo * vec3(0.78, 1.02, 1.32) + vec3(0.010, 0.040, 0.110), ocean);
        vec3 sunTint = mix(vec3(1.0, 0.78, 0.60), vec3(1.0), smoothstep(0.0, 0.25, mu));
        vec3 lit = ground * (1.0 - cloudShadow * 0.30) * sunTint * (0.06 + 1.10 * pow(sunH, 0.8));

        vec3 halfV = normalize(sV + vec3(0.0, 0.0, 1.0));
        float spec = pow(max(0.0, dot(nView, halfV)), 140.0);
        lit += vec3(1.0, 0.95, 0.86) * spec * ocean * (1.0 - cloud * 0.85) * day * 0.32;

        vec3 night = ground * 0.012;
        vec3 nightRaw = texture(texNight, eq).rgb;
        float lum = dot(nightRaw, vec3(0.299, 0.587, 0.114));
        float lights = smoothstep(0.11, 0.42, lum) * (1.0 - ocean * 0.85);
        vec3 cityCol = mix(vec3(1.0, 0.66, 0.30), vec3(1.0, 0.92, 0.74), smoothstep(0.35, 0.85, lum));
        float darkness = smoothstep(0.02, -0.12, mu);
        night += cityCol * lights * 1.35 * darkness * (1.0 - cloud * 0.55);

        vec3 surface = mix(night, lit, day);
        vec3 cloudCol = mix(vec3(0.010, 0.013, 0.020), vec3(0.88, 0.90, 0.93) * sunTint, day) * mix(0.35, 1.0, smoothstep(0.0, 0.2, sunH) * day + (1.0 - day) * 0.35);
        surface = mix(surface, cloudCol, clamp(cloud * mix(0.22, 0.78, day), 0.0, 0.82));

        float fres = pow(1.0 - lz, 3.0);
        float rimLit = smoothstep(-0.10, 0.35, dot(normalize(vec3(l2, 0.0)), sV));
        surface += vec3(0.35, 0.68, 1.0) * fres * (0.04 + 0.85 * rimLit * smoothstep(-0.2, 0.2, mu));

        col = mix(col, surface, smoothstep(0.0, 0.06, lz));
    }

    col += bloom;
    col *= 1.0 - smoothstep(0.24, 0.0, uv.y) * 0.30;
    col = col / (col + vec3(0.74)) * 1.50;
    fragColor = vec4(clamp(col, 0.0, 1.0), 1.0) * qt_Opacity;
}
