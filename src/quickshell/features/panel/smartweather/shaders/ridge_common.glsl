// ---- Shared mountain skyline (keep this block IDENTICAL in every Minimal Weather ground shader) ----
// Far + mid ranges = the old polylines plus a little 1D noise, so the crests read like real eroded rock.
// skylineY(x) is what blocks the Sun/Moon: the higher (smaller y) of the two ranges.
float rgH1(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
float rgN1(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(rgH1(i), rgH1(i + 1.0), f); }
float rgJag(float x, float s) {
    return (rgN1(x * 13.0 + s) - 0.5) * 0.034 + (rgN1(x * 31.0 + s * 2.0) - 0.5) * 0.014 + (rgN1(x * 77.0 + s * 3.0) - 0.5) * 0.006;
}
float polyFar(float x) {
    float cx = clamp(x, 0.0, 1.0);
    if (cx < 0.14) return mix(0.73, 0.55, cx / 0.14);
    if (cx < 0.28) return mix(0.55, 0.68, (cx - 0.14) / 0.14);
    if (cx < 0.44) return mix(0.68, 0.47, (cx - 0.28) / 0.16);
    if (cx < 0.61) return mix(0.47, 0.65, (cx - 0.44) / 0.17);
    if (cx < 0.77) return mix(0.65, 0.49, (cx - 0.61) / 0.16);
    if (cx < 0.91) return mix(0.49, 0.63, (cx - 0.77) / 0.14);
    return mix(0.63, 0.56, (cx - 0.91) / 0.09);
}
float polyMid(float x) {
    float cx = clamp(x, 0.0, 1.0);
    if (cx < 0.19) return mix(0.80, 0.65, cx / 0.19);
    if (cx < 0.36) return mix(0.65, 0.77, (cx - 0.19) / 0.17);
    if (cx < 0.56) return mix(0.77, 0.60, (cx - 0.36) / 0.20);
    if (cx < 0.72) return mix(0.60, 0.74, (cx - 0.56) / 0.16);
    if (cx < 0.88) return mix(0.74, 0.62, (cx - 0.72) / 0.16);
    return mix(0.62, 0.72, (cx - 0.88) / 0.12);
}
float ridgeFar(float x) { return polyFar(x) + rgJag(x, 1.7); }
float ridgeMid(float x) { return polyMid(x) + rgJag(x, 5.3) * 0.8; }
float skylineY(float x) { return min(ridgeFar(x), ridgeMid(x)); }
// ---- end shared skyline ----
