#version 440
// The night drawn over the whole screen, behind the looks that have no window of their own.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;      // the whole item, with `pad` of room round the screen
    vec4 accent;
    float time;
    float pad;
    float fade;     // 1: it ends part of the way across
    float flip;     // 1: from the right instead
};
const float seed = 4.4;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
    return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float a = .5, s = 0.; for (int i = 0; i < 4; i++) { s += a * vn(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p; a *= .5; } return s; }
float star(vec2 q, float cell, float keep) {
    vec2 g = floor(q / cell), f = q - g * cell; float r = h21(g + seed);
    if (r < keep) return 0.;
    vec2 c = cell * (.2 + .6 * vec2(h21(g + 7.1), h21(g + 3.7)));
    float tw = .80 + .20 * sin(time * (.15 + r * .35) + r * 80.);
    return smoothstep(1.25, .15, length(f - c)) * tw * (.3 + .7 * h21(g + 9.9));
}
void main() {
    vec3 acc = accent.rgb;
    vec2 box = size - 2. * pad, q = qt_TexCoord0 * size - pad;
    float a = .93;
    if (fade > .5) {
        float x = mix(q.x, box.x - q.x, flip) / 1420.;
        a = .97 * (1. - smoothstep(.66, 1., x + .05 * (vn(q * .006) - .5)));
        if (a < .002) { fragColor = vec4(0.); return; }
    }
    float v = clamp(q.y / box.y, 0., 1.);
    vec3 col = mix(vec3(.020, .024, .036), vec3(.026, .030, .042) + acc * .045, v);
    vec2 sp = q * .0042 + vec2(seed, seed * .7), w = vec2(fbm(sp + time * .018), fbm(sp + 4.2 - time * .014));
    float smoke = smoothstep(.42, .98, fbm(sp * 1.1 + w * 1.9 + vec2(0., time * .012)));
    col += mix(acc, vec3(1.), .22) * smoke * (.025 + .10 * v * v);
    col += mix(vec3(1.), acc, .35) * (star(q, 31., .80) + star(q + 13., 19., .955) * .7) * (.62 - .34 * v);
    float up = box.y - q.y, k = mix(2.6, 1., fade);
    float far = (15. + 30. * fbm(vec2(q.x * .011 / k + seed * 3., 1.))) * k, near = (1. + 26. * fbm(vec2(q.x * .017 / k + seed * 5., 7.))) * k;
    float gl = exp(-max(up - far, 0.) / (46. * k));
    col += (acc * gl * .52 + vec3(1.) * pow(gl, 4.) * .12) * .55;
    col = mix(col, acc * .17 + .012, smoothstep(.8, -.8, up - far));
    col = mix(col, vec3(.010, .012, .018), smoothstep(.8, -.8, up - near));
    col += (h21(gl_FragCoord.xy * .37) - .5) * .010;
    fragColor = vec4(max(col, vec3(0.)) * a, a) * qt_Opacity;
}
