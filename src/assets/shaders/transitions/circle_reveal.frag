#version 440

// Theme change reveal: the old theme's still picture stays outside a circle that grows from (cx, cy); inside it
// the live new theme shows through. A faint line in the accent marks the edge.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 rimColor;
    vec2 itemSize;
    vec2 centerPx;
    float radiusPx;
    float featherPx;
};

layout(binding = 1) uniform sampler2D oldSnap;

void main() {
    vec2 px = qt_TexCoord0 * itemSize;
    float d = length(px - centerPx);

    // 0.0 inside circle (reveals new theme underneath), 1.0 outside circle (shows frozen old theme)
    float keepOld = smoothstep(radiusPx - featherPx, radiusPx + featherPx, d);
    vec4 oldCol = texture(oldSnap, qt_TexCoord0);

    // Subtle soft hairline right along the circular cut edge (disappears at start & end)
    float edgeBand = exp(-pow((d - radiusPx) / 2.2, 2.0)) * smoothstep(2.0, 24.0, radiusPx) * 0.28;
    vec4 outC = oldCol * keepOld + vec4(rimColor.rgb * edgeBand, edgeBand);

    fragColor = outC * qt_Opacity;
}
