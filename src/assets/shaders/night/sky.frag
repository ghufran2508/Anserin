#version 440
// The night behind the Horizon panels: ink, drifting smoke, stars, two ridges with the light behind them,
// and an adjustable organic lit rim (`rimAmt`, `waveAmt`).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;      // the whole item, with `pad` of room round the panel for its halo
    vec4 accent;
    float time;
    float pad;
    float radius;
    float seed;
    float rimAmt;   // 0..1: panel perimeter rim glow strength (default 0.60)
    float waveAmt;  // 0..1: organic wave along border contour (default 0.00)
};

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
    return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm2(vec2 p) { return .5714 * vn(p) + .2857 * vn(mat2(1.6, 1.2, -1.2, 1.6) * p); }
float fbm3(vec2 p) { float a = .5, s = 0.; for (int i = 0; i < 3; i++) { s += a * vn(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p; a *= .5; } return s * 1.142857; }
float rbox(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.)) + min(max(q.x, q.y), 0.) - r; }
float star(vec2 q, float cell, float keep) {
    vec2 g = floor(q / cell), f = q - g * cell; float r = h21(g + seed);
    if (r < keep) return 0.;
    vec2 c = cell * (.2 + .6 * vec2(h21(g + 7.1), h21(g + 3.7)));
    return smoothstep(1.25, .15, length(f - c)) * (.45 + .55 * h21(g + 9.9));
}
void main() {
    vec3 acc = accent.rgb;
    vec2 box = size - 2. * pad, q = qt_TexCoord0 * size - pad;
    // Organic undulating wave along the border contour (controlled by waveAmt 0..1)
    float org = (vn(vec2((q.x + q.y) * .021, seed)) - .5) * (1.3 + waveAmt * 5.2);
    float sw = (sin((q.y * .018 + q.x * .012) + seed * 2.1) * 0.62 + sin((q.y * .041 - q.x * .027) + seed * 4.3) * 0.38) * (waveAmt * 3.8);
    float d = rbox(q - box * .5, box * .5, radius) + org + sw;
    if (d > 52.) { fragColor = vec4(0.); return; }
    float v = clamp(q.y / box.y, 0., 1.);
    float inA = smoothstep(.7, -.7, d);
    float baseLit = mix(0.16, 0.76, clamp(rimAmt, 0., 1.));
    float lit = baseLit + (1.0 - baseLit) * v * v;
    vec3 col = vec3(0.);
    if (inA > 0.001) {
        col = mix(vec3(.020, .024, .036), vec3(.026, .030, .042) + acc * .045, v);
        vec2 sp = q * .0042 + vec2(seed, seed * .7), w = vec2(fbm2(sp + time * .018), fbm2(sp + 4.2 - time * .014));
        float smoke = smoothstep(.42, .98, fbm3(sp * 1.1 + w * 1.9 + vec2(0., time * .012)));
        col += mix(acc, vec3(1.), .22) * smoke * (.05 + .20 * v * v);
        col += mix(vec3(1.), acc, .35) * (star(q, 31., .80) + star(q + 13., 19., .955) * .7) * (.62 - .34 * v);
        float up = box.y - q.y;
        if (up < 240.) {
            float far = 15. + 30. * fbm3(vec2(q.x * .011 + seed * 3., 1.));
            float gl = exp(-max(up - far, 0.) / 46.);
            col += acc * gl * .52 + vec3(1.) * pow(gl, 4.) * .12;
            col = mix(col, acc * .17 + .012, smoothstep(.8, -.8, up - far));
            if (up < 56.) {
                float near = 1. + 26. * fbm3(vec2(q.x * .017 + seed * 5., 7.));
                col = mix(col, vec3(.010, .012, .018), smoothstep(.8, -.8, up - near));
            }
        }
        col += (h21(gl_FragCoord.xy * .37) - .5) * .010;
    }
    float rim = exp(-abs(d) * 1.15) * lit * (.86 + .14 * sin((q.x - q.y) * .008));
    float halo = exp(-max(d, 0.) / 11.) * (1. - inA) * (mix(0.06, 0.34, clamp(rimAmt, 0., 1.)) + (1. - mix(0.06, 0.34, clamp(rimAmt, 0., 1.))) * v * v) * mix(0.22, 0.38, clamp(rimAmt, 0., 1.));
    float a = clamp(inA * .965 + halo + rim * (1. - inA), 0., 1.);
    col = col * inA * .965 + mix(acc, vec3(1.), .45) * rim * mix(0.46, 0.80, clamp(rimAmt, 0., 1.)) + acc * halo;
    fragColor = vec4(min(col, vec3(a)), a) * qt_Opacity;
}
