#version 440
// A switch's face: a faint rounded plate, first light rising in it as it turns on,
// plus optional tinted glass border (`borderAmt`).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec4 accent;
    vec2 sun;       // where across the plate it rises, and how wide it is (shares of the width)
    float radius;
    float rise;     // 0 down, 1 up
    float plate;
    float borderAmt; // 0..1: tinted glass border strength
};
float rbox(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.)) + min(max(q.x, q.y), 0.) - r; }
void main() {
    vec2 p = qt_TexCoord0 * size;
    float sd = rbox(p - size * .5, size * .5, radius);
    float mask = smoothstep(.6, -.6, sd);
    if (mask <= 0.001) { fragColor = vec4(0.); return; }

    float e = length((p - vec2(sun.x * size.x, mix(2.176, .986, rise) * size.y)) / vec2(sun.y * size.x, .85 * size.y));
    float a = e < .42 ? mix(1., .58, e / .42) : mix(.58, 0., clamp((e - .42) / .58, 0., 1.));
    a *= .82 * min(1., rise * 1.6);
    vec4 c = vec4(mix(accent.rgb, vec3(1.), .08 * (1. - min(1., e / .42))), 1.) * a + vec4(plate) * (1. - a);

    if (borderAmt > 0.005) {
        float edge = smoothstep(1.5, 0.15, abs(sd));
        float topBias = clamp(1.0 - (p.y / max(size.y, 1.0)) * 1.5, 0.0, 1.0);
        vec3 rimCol = mix(vec3(1.0), mix(accent.rgb, vec3(1.0), 0.34), rise);
        float rimStr = (mix(0.09, 0.36, rise) + topBias * topBias * mix(0.10, 0.18, rise)) * borderAmt;
        c.rgb += rimCol * edge * rimStr;
        c.a = clamp(c.a + edge * rimStr * 0.72, 0.0, 1.0);
    }

    fragColor = vec4(min(c.rgb, vec3(c.a)), c.a) * mask * qt_Opacity;
}
