#version 440

// Duck space unlock: the camera dives into the Earth. The frozen scene is zoomed toward `center` and smeared
// along lines running out of it (radial zoom blur); `glow` brightens the middle as the dive speeds up.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 center;   // 0..1, dive target
    float zoom;    // 1 = untouched
    float blur;    // 0..1 smear strength
    float glow;    // 0..1 brightening near the centre
};

layout(binding = 1) uniform sampler2D source;

void main() {
    vec2 uv = center + (qt_TexCoord0 - center) / max(zoom, 1.0);
    vec2 toC = center - uv;
    const int TAPS = 18;
    vec4 acc = vec4(0.0);
    float wsum = 0.0;
    for (int i = 0; i < TAPS; ++i) {
        float t = float(i) / float(TAPS - 1);
        float w = 1.0 - 0.6 * t;
        acc += texture(source, uv + toC * t * 0.22 * blur) * w;
        wsum += w;
    }
    vec4 col = acc / wsum;
    float d = length(qt_TexCoord0 - center);
    col.rgb += glow * 0.35 * exp(-d * d * 18.0);
    fragColor = col * qt_Opacity;
}
