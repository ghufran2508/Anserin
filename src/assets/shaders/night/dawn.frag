#version 440
// Big figures lit from below: white above, the accent fading out at their feet.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 accent;
    float ends;     // it fades out over this much of its right end
};
layout(binding = 1) uniform sampler2D source;
void main() {
    float y = qt_TexCoord0.y, m = texture(source, qt_TexCoord0).a * (ends > 0. ? clamp((1. - qt_TexCoord0.x) / ends, 0., 1.) : 1.);
    vec4 a = vec4(accent.rgb, 1.);
    vec4 c = y < .72 ? mix(vec4(1.), a * .62, smoothstep(0., 1., clamp((y - .30) / .42, 0., 1.))) : mix(a * .62, a * .18, clamp((y - .72) / .28, 0., 1.));
    fragColor = c * m * qt_Opacity;
}
