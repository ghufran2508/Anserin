#version 440
// Full-screen Gargantua x Night Accent gravitational-collapse shader for HorizonUser power hold.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec4 accent;
    vec2 center;
    float time;
    float charge;
    float radius;
    float explode;
    float flash;
};

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
    return mix(mix(h21(i), h21(i + vec2(1., 0.)), f.x), mix(h21(i + vec2(0., 1.)), h21(i + vec2(1., 1.)), f.x), f.y);
}
float fbm2(vec2 p) { return .5714 * vn(p) + .2857 * vn(mat2(1.6, 1.2, -1.2, 1.6) * p); }
float fbm3(vec2 p) {
    float a = .5, s = 0.;
    for (int i = 0; i < 3; i++) { s += a * vn(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p; a *= .5; }
    return s * 1.142857;
}

void main() {
    float vis = max(charge, explode);
    if (vis < 0.002 && flash < 0.002) { fragColor = vec4(0.); return; }

    vec2 px = qt_TexCoord0 * size;
    vec2 d = px - center;
    float dist = length(d);
    float R = max(1., radius);
    float r = dist / R;

    // Fast path: deep inside the pitch-black Event Horizon -> solid #000000 (zero ALU waste!)
    if (r < 0.94 && flash < 0.01) {
        fragColor = vec4(0., 0., 0., 1.) * qt_Opacity;
        return;
    }

    float ang = atan(d.y, d.x);
    vec3 cyan = mix(accent.rgb, vec3(.54, .88, .98), .45);
    vec3 deepC = mix(accent.rgb * .45, vec3(.14, .44, .72), .55);
    vec3 amber = vec3(1.0, .52, .16);
    vec3 hot = vec3(1.0, .90, .70);
    float heat = smoothstep(.22, .92, charge) * .92 + explode * .35;

    // 1. Gravitational lensing swirl & radial inflow turbulence
    float spin = time * (2.2 + 5.6 * charge) + 4.8 / (r + .32);
    float turb = fbm3(vec2(ang * 2.4 + spin * .48, log(max(r, .12)) * 4.0 - time * (3.0 + 6.0 * charge)) * 1.4);
    float fine = fbm2(vec2(ang * 6.5 - spin * .75, r * 2.5 - time * 5.0));

    // 2. Tilted relativistic accretion disk + Doppler beaming
    float tilt = -.24 + .12 * sin(time * 1.1);
    float ct = cos(tilt), st = sin(tilt);
    vec2 dp = mat2(ct, -st, st, ct) * (d / R);
    vec2 diskP = vec2(dp.x, dp.y * 3.4);
    float dr = length(diskP);
    float diskGlow = 0.;
    float diskNoise = turb;
    if (dr < 5.5 && r > .82) {
        float diskBand = exp(-pow((dr - 1.75) / (.66 + .38 * charge), 2.));
        float diskAngle = atan(diskP.y, diskP.x);
        diskNoise = fbm2(vec2(diskAngle * 3.0 + time * (3.5 + 6.5 * charge), dr * 3.4 - time * 4.2));
        float doppler = .65 + .75 * clamp(-dp.x / max(dr, .35), -1., 1.);
        diskGlow = diskBand * (.55 + 1.25 * diskNoise) * doppler * smoothstep(.86, 1.16, r);
    }

    // 3. Twin Einstein gravitational lensing arches + Photon Sphere rim
    float archR = length(vec2(dp.x * .94, dp.y * 1.04));
    float einstein = exp(-abs(archR - 1.16) * (6.8 - 2.2 * charge)) * (.65 + .95 * abs(sin(ang + tilt)));
    float outerLens = exp(-abs(r - (1.62 + .32 * sin(time * 3.2 + ang * 2.))) * 3.8) * (.35 + .65 * fine);
    float photonEdge = exp(-abs(r - 1.03) * (15. - 3.5 * charge)) * (1.45 + .85 * fine);
    float innerRim = exp(-abs(r - 1.00) * 30.) * 1.65;

    // 4. Spacetime vortex filaments + spiraling inward star streaks (pure GPU!)
    float vortex = pow(clamp(1. / (r * .58 + .22), 0., 1.7), 1.6) * (.42 + 1.05 * turb) * smoothstep(.95, 1.24, r);
    float streaks = 0.;
    if (r > 1.02 && explode < .85) {
        float sa = fract((ang + 2.8 / (r + .35) + time * (.35 + 1.1 * charge)) / 6.28318);
        for (int i = 0; i < 2; i++) {
            float fi = float(i), cells = 38. + fi * 28., cid = floor(sa * cells);
            float rnd = h21(vec2(cid, fi + 5.1));
            if (rnd < .42) continue;
            float sp = fract(rnd * 13. - time * (.65 + 1.8 * charge) * (.7 + .6 * rnd) + fi * .4);
            float pr = 1.04 + pow(sp, 2.2) * (6.5 + 3. * rnd);
            float tail = (.45 + 1.4 * sp) * (.4 + .8 * charge);
            float w = abs(fract(sa * cells) - .5) / cells * 6.28318 * r;
            streaks += smoothstep(.09, .015, w) * smoothstep(pr + tail, pr, r) * step(pr, r) * (1. - sp) * (.45 + .55 * rnd);
        }
    }

    // 5. Blazing plasma shockwave riding on the expanding black detonation edge
    float shockRing = 0.;
    if (explode > .001) {
        shockRing = exp(-abs(r - 1.015) * 12.) * (2.0 + 1.5 * turb) * (1. - smoothstep(.85, 1., explode));
    }

    vec3 colDisk = mix(mix(deepC, cyan, diskNoise), mix(amber, hot, diskNoise * .82), heat);
    vec3 col = vec3(0.);
    col += colDisk * diskGlow * (.82 + .68 * charge);
    col += mix(cyan, amber, .25 + .62 * heat) * einstein * (.68 + .65 * charge);
    col += mix(deepC, amber, heat * .85) * outerLens * (.48 + .55 * charge);
    col += mix(vec3(1.), hot, heat * .60) * (photonEdge * .75 + innerRim * .90);
    col += mix(deepC, mix(cyan, amber, heat), turb) * vortex * (.38 + .62 * charge);
    col += mix(cyan, hot, .40 + .55 * heat) * streaks * (.75 + 1.0 * charge) * (1. - explode);
    col += mix(cyan, hot, .65) * shockRing * 1.45;

    if (flash > .001) {
        float fl = exp(-abs(r - 1.02) * 7.5) + .55 * exp(-r * .80);
        col += mix(cyan, vec3(1., .96, .88), .78) * fl * flash * 2.4;
    }

    col *= smoothstep(0., .12, vis);

    float shadow = 1. - smoothstep(.972, 1.016, r);
    float pullDark = exp(-max(r - 1., 0.) * 1.15) * (.58 * charge + .38 * explode);
    float screenDark = clamp(charge * charge * .55 + explode * .82, 0., .94);
    float darkAlpha = clamp(max(shadow, max(pullDark, screenDark * smoothstep(0., 1., vis))), 0., 1.);
    col *= (1. - shadow * .99);
    col = col / (1. + .62 * col);

    float glowA = clamp(max(col.r, max(col.g, col.b)), 0., 1.);
    float outA = clamp(max(darkAlpha, glowA), 0., 1.);
    vec3 premul = col * (1. - shadow);
    fragColor = vec4(min(premul, vec3(outA)), outA) * qt_Opacity;
}
