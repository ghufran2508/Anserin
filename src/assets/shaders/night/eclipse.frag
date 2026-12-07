#version 440
// The picture of the User page stands between us and the star of the hour, which goes once round it in a day.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec4 accent;
    float time;
    vec2 uC;
    vec4 uSun;
    float uR;
    float uAng;
    float uIn;
    float uEnd;
};
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
    return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm2(vec2 p) { return .5714 * vn(p) + .2857 * vn(mat2(1.6, 1.2, -1.2, 1.6) * p); }
float fbm3(vec2 p) { float a = .5, s = 0.; for (int i = 0; i < 3; i++) { s += a * vn(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p; a *= .5; } return s * 1.142857; }
float edge(vec2 q, vec4 m) { return smoothstep(0., m.x, q.x) * smoothstep(0., m.y, q.y) * smoothstep(0., m.z, size.x - q.x) * smoothstep(0., m.w, size.y - q.y); }
float sparkle(vec2 k, float s) { k = abs(k) / s; return exp(-pow(sqrt(k.x) + sqrt(k.y), 2.) * 1.6); }
void main(){
  vec2 q=(qt_TexCoord0 * size), p=(q-uC)/uR; float r=length(p);
  if(r<0.60){ fragColor = vec4(0.); return; }
  vec2 d=p/max(r,1e-4), s=vec2(sin(uAng),-cos(uAng));
  float side=.5+.5*dot(d,s), o=max(r-1.,0.);
  vec3 pale=mix(uSun.rgb,vec3(1.),.55), col=vec3(0.);
  if(r>0.98 && r<4.2){
    float n=fbm3(d*2.4+vec2(time*.14,-time*.10)+r*.22-time*.18)*.60+fbm2(d*7.5+vec2(-time*.22,time*.17)+r*.38-time*.32)*.40;
    float ray=smoothstep(.28,.80,n);
    float cor=exp(-o*3.0)*(.24+1.02*ray)+exp(-o*1.0)*ray*.34;
    cor*=mix(.08,1.,pow(side,1.5))*uIn;
    col=mix(uSun.rgb,pale,exp(-o*5.))*cor; }
  col+=uSun.rgb*.20*exp(-length(p-s*1.46)*.85)*uIn;                    // its light in the sky
  float out1=smoothstep(1.,1.+2./uR,r);
  // the orbit ring: luminous tail trailing smoothly behind the orbiting star (no seam jump at 0/2pi)
  float line=smoothstep(1.2,.1,abs(r-1.46)*uR);
  if(line>0.001){
    float pAng=atan(p.x,-p.y);
    float behind=fract((uAng-pAng)/6.28318);
    float trail=pow(clamp(1.-behind/.78,0.,1.),2.0)*uIn;
    col+=mix(vec3(.16),pale,trail)*line*mix(.68,1.05,trail); }
  col+=vec3(.75)*smoothstep(1.1,.1,abs(r-2.15)*uR)*.075+vec3(.75)*smoothstep(1.1,.1,abs(r-3.05)*uR)*.045;
  vec2 k=(p-s*1.46)*uR;
  if(dot(k,k)<2400.){
    float tw=.86+.22*sin(time*2.5)+.09*sin(time*5.7);
    col+=(vec3(1.)*sparkle(k,20.*(.94+.10*sin(time*2.5)))*1.55*tw+pale*exp(-length(k)/7.5)*.70*tw)*uIn; }
  col*=out1; float a=clamp(max(col.r,max(col.g,col.b)),0.,1.);
  if(r<1.+2./uR){                                                  // on the picture: round it, and light its rim
    float in1=1.-out1, dark=smoothstep(.62,1.,r)*(.62-.5*side);
    float lit=smoothstep(.80,1.,r)*pow(side,3.)*.85*uIn;
    col+=pale*lit*in1; a=max(a,clamp(dark+lit,0.,1.)*in1); }
  float e=edge(q,vec4(90.,60.,uEnd,110.));
  fragColor = (vec4(min(col,vec3(a)),a)*e) * qt_Opacity;
}
