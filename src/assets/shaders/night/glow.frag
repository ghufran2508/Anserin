#version 440
// A soft round light.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 accent;
    float star;     // 1: a four-pointed star at the middle, 0: light only
    float px;       // one pixel, as a share of the item
    float reach;    // half the star's size, as a share of half the item
};
void main() {
    vec2 p = (qt_TexCoord0 - .5) * 2.;
    float r = length(p), g = r < .55 ? mix(.62, .16, r / .55) : mix(.16, 0., clamp((r - .55) / .45, 0., 1.));
    vec4 c = vec4(accent.rgb, 1.) * g * accent.a;
    if (star > .5) {
        vec2 s = abs(p) / reach; float f = pow(s.x, .58) + pow(s.y, .58) - 1.;
        vec2 e = vec2(px * 2. / reach, 0.);
        float dx = pow(s.x + e.x, .58) + pow(s.y, .58) - 1. - f, dy = pow(s.x, .58) + pow(s.y + e.x, .58) - 1. - f;
        float d = f / max(1e-4, length(vec2(dx, dy))), m = smoothstep(.6, -.6, d);
        c = mix(c, vec4(1.), m);
    }
    fragColor = c * qt_Opacity;
}
