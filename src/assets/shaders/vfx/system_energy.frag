// Precision Telemetry & Thermal Engine Field GPU Shader for Anserin System Redesign (System Minimal).
// Compile: /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o system_energy.frag.qsb system_energy.frag
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;
    float time;
    float cpuLoad;
    float thermal;
    float isLight;
    vec4 accentColor;
    vec4 warmColor;
};

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 px = uv * itemSize;

    vec2 center = vec2(0.50, 0.56);
    vec2 d = (uv - center) * vec2(itemSize.x / max(1.0, itemSize.y), 1.0);
    float dist = length(d);

    float breath = 0.92 + 0.08 * sin(time * (1.8 + cpuLoad * 3.2));
    float radGlow = exp(-pow(dist / (0.68 + cpuLoad * 0.16), 2.0) * 1.9) * breath;

    float topBar = exp(-abs(uv.y - 0.30) * 10.5) * smoothstep(0.05, 0.20, uv.x) * (1.0 - smoothstep(0.80, 0.95, uv.x));
    float waveShimmer = 0.65 + 0.35 * sin(uv.x * 10.0 - time * (1.6 + cpuLoad * 2.8));

    vec2 gridCell = fract(px / 18.0) - 0.5;
    float dotDist = length(gridCell);
    float microDot = smoothstep(0.11, 0.04, dotDist) * (1.0 - smoothstep(0.35, 0.95, dist));

    float diag = uv.x * 0.72 + uv.y * 0.45;
    float sweepPos = fract(time * 0.11) * 1.8 - 0.35;
    float sheen = exp(-pow((diag - sweepPos) * 7.5, 2.0)) * (0.14 + cpuLoad * 0.12);

    vec3 baseTint = mix(accentColor.rgb, warmColor.rgb, clamp(thermal, 0.0, 1.0) * 0.75);
    vec3 highlightTint = mix(baseTint, vec3(1.0), isLight > 0.5 ? 0.10 : 0.38);
    float lightMul = isLight > 0.5 ? 0.62 : 1.0;

    float gA = radGlow * (0.16 + cpuLoad * 0.16) + topBar * waveShimmer * (0.10 + cpuLoad * 0.14);
    float dA = microDot * (isLight > 0.5 ? 0.08 : 0.11);
    float sA = sheen * (isLight > 0.5 ? 0.18 : 0.24);

    vec3 col = baseTint * gA + highlightTint * (dA + sA);
    float alpha = clamp((gA + dA + sA) * lightMul, 0.0, isLight > 0.5 ? 0.34 : 0.52) * qt_Opacity;
    fragColor = vec4(col * lightMul * qt_Opacity, alpha);
}
