#version 440
// A list that fades out at its foot (and at its head once scrolled).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float head;     // shares of the height
    float foot;
};
layout(binding = 1) uniform sampler2D source;
void main() {
    float y = qt_TexCoord0.y;
    float m = (foot > 0. ? clamp((1. - y) / foot, 0., 1.) : 1.) * (head > 0. ? clamp(y / head, 0., 1.) : 1.);
    fragColor = texture(source, qt_TexCoord0) * m * qt_Opacity;
}
