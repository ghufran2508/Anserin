#version 440
// A panel opening: a four-pointed star grows until it is the whole panel, its edge drawn in light.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec4 accent;
    float open;     // 0..1
};
layout(binding = 1) uniform sampler2D source;
float inside(vec2 p) { return pow(abs(p.x), .625) + pow(abs(p.y), .625) - 1.; }
void main() {
    vec2 arm = size * .5 * 5.6 * vec2(pow(open, 1.9), pow(open, 1.35)) + .001;
    vec2 p = (qt_TexCoord0 - .5) * size;
    float f = inside(p / arm), d = f / max(1e-5, length(vec2(inside((p + vec2(1, 0)) / arm), inside((p + vec2(0, 1)) / arm)) - f));
    vec4 c = texture(source, qt_TexCoord0) * smoothstep(.7, -.7, d);
    float line = smoothstep(2., .6, abs(d)) * min(1., (1. - open) * 5.);
    fragColor = mix(c, vec4(mix(accent.rgb, vec3(1.), .45), 1.), line) * qt_Opacity;
}
