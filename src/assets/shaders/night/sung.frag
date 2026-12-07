#version 440
// The line being sung: white where it has been, the accent where it is, dim where it is still to come.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 accent;
    float wide;
    float k;
};
layout(binding = 1) uniform sampler2D source;
void main() {
    float x = qt_TexCoord0.x * wide, m = texture(source, qt_TexCoord0).a;
    vec4 now = vec4(mix(vec3(1.), accent.rgb, .82), 1.), rest = vec4(.882, .918, .933, 1.) * .40;
    vec4 c = x < k - 6. ? mix(vec4(1.), now, clamp((x - k + 110.) / 104., 0., 1.)) : mix(now, rest, clamp((x - k + 6.) / 28., 0., 1.));
    fragColor = c * m * qt_Opacity;
}
