#version 440

// Antigravity panel reveal: the wireframe picture stays where the mask is empty and is cut away where the mask's
// circles are (one circle grows from every point the light lines hit, all at once), so the real panel underneath
// shows there. Circles that meet simply merge: one soft rim is drawn only along the outside edge of them all.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 texel;          // 1 / item size in pixels
    vec4 rimColor;
    float rimAlpha;
};

layout(binding = 1) uniform sampler2D stageTex;
layout(binding = 2) uniform sampler2D maskTex;

void main() {
    vec2 uv = qt_TexCoord0;
    vec4 c = texture(stageTex, uv);
    float m = texture(maskTex, uv).a;
    // the edge of the merged circles: where the mask changes within a couple of pixels
    float lo = m, hi = m;
    for (int i = 0; i < 8; i++) {
        float a = float(i) * 0.785398;
        float s = texture(maskTex, uv + vec2(cos(a), sin(a)) * texel * 2.2).a;
        lo = min(lo, s);
        hi = max(hi, s);
    }
    float edge = clamp((hi - lo) * 1.4, 0.0, 1.0);
    vec4 outC = c * (1.0 - m);
    outC += rimColor * edge * rimAlpha;
    fragColor = outC * qt_Opacity;
}
