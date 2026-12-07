#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 1) in vec2 wave;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec4 accent;
    float time;
    float hot;      // the star under the pointer, the star in the hand (-1: none)
    float held;
    mat4 m0;
    mat4 m1;
    mat4 m2;
    mat4 m3;
};
const float Z = 72.;
vec4 over(vec4 a, vec4 b) { return a + b * (1. - a.a); }
vec4 tint(float w, float a) { return vec4(mix(accent.rgb, vec3(1.), w), 1.) * a; }
void main() {
    vec2 q = qt_TexCoord0 * size;
    float foot = size.y - 18., y = Z - wave.x;
    vec4 c = vec4(1.) * .14 * step(mod(q.x, 8.), 2.) * smoothstep(.9, .4, abs(q.y - Z - .5));
    // two far swells, then the near one
    float s1 = Z - wave.x * .45 - 9. + 4. * sin(q.x * .0325 + time * .7 + 4.05), s2 = Z - wave.x * .72 - 3. + 4. * sin(q.x * .0325 + time + 6.48);
    float g = clamp((q.y - 10.) / (foot - 10.), 0., 1.);
    c = over(tint(0., .16 * (1. - g)) * smoothstep(-.6, .6, q.y - s1), c);
    c = over(tint(0., .21 * (1. - g)) * smoothstep(-.6, .6, q.y - s2), c);
    float n = clamp((q.y - 14.) / (foot - 14.), 0., 1.), under = smoothstep(-.6, .6, q.y - y);
    c = over((n < .45 ? mix(tint(.1, .5), tint(0., .22), n / .45) : mix(tint(0., .22), vec4(0.), (n - .45) / .55)) * under, c);
    // each star's light on the water under it
    float i = clamp(floor((q.x - 50.) / 44.4 + .5), 0., 9.), k = floor((q.y - y - 2.) / 8.);
    if (k >= 0. && k < 9.) {
        float w = max(.4, (2. + k * .95) * (.6 + .4 * sin(time * 3.1 + k * 1.9 + i * 2.3))), x = 50. + i * 44.4 + 2.2 * sin(time * 2.2 + k * 1.3 + i);
        float e = length(vec2((q.x - x) / w, (q.y - y - 6. - k * 8.) / 1.2)), o = abs(i - held) < .5 ? .75 : abs(i - hot) < .5 ? .55 : .36;
        c += tint(.65, o * pow(1. - k / 9., 1.6)) * smoothstep(1.15, .6, e);
    }
    float d = abs(q.y - y) / sqrt(1. + wave.y * wave.y);
    c = over(tint(0., .13) * smoothstep(4., 3., d), c);
    c = over(tint(.45, .95) * smoothstep(1.5, .6, d), c);
    c *= smoothstep(0., .10, qt_TexCoord0.x) * smoothstep(1., .90, qt_TexCoord0.x);
    fragColor = min(c, vec4(1.)) * qt_Opacity;
}
