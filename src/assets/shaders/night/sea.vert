#version 440
// The sea of the equalizer: each column takes its height from 64 of them (m0..m3) and how steep it is there.
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 qt_TexCoord0;
layout(location = 1) out vec2 wave;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec4 accent;
    float time;
    float hot;
    float held;
    mat4 m0;
    mat4 m1;
    mat4 m2;
    mat4 m3;
};
float one(vec4 v, float i) { return dot(v, 1. - min(abs(vec4(0., 1., 2., 3.) - i), 1.)); }
float high(float i) {
    i = clamp(i, 0., 63.);
    float g = floor(i / 16.), j = i - g * 16., r = floor(j / 4.), c = j - r * 4.;
    mat4 m = g < .5 ? m0 : g < 1.5 ? m1 : g < 2.5 ? m2 : m3;
    return one(vec4(one(m[0], r), one(m[1], r), one(m[2], r), one(m[3], r)), c);
}
float at(float f) {
    float i = floor(f), t = f - i, a = high(i - 1.), b = high(i), c = high(i + 1.), d = high(i + 2.);
    return .5 * (2. * b + (c - a) * t + (2. * a - 5. * b + 4. * c - d) * t * t + (3. * b - a - 3. * c + d) * t * t * t);
}
out gl_PerVertex { vec4 gl_Position; };
void main() {
    float f = qt_MultiTexCoord0.x * 63.;
    wave = vec2(at(f), (at(f + .25) - at(f - .25)) / (.5 * size.x / 63.));
    qt_TexCoord0 = qt_MultiTexCoord0;
    gl_Position = qt_Matrix * qt_Vertex;
}
