#version 440
// The Music page: the cover is a planet, the song is the ring round it, its sound stands on the ring.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec4 accent;
    float time;
    vec2 uC;
    vec4 uBandA;
    vec4 uBandB;
    vec4 uBandC;
    vec4 uBandD;
    float uR;
    float uPart;
    float uIn;
    float uPlay;
};
layout(binding = 1) uniform sampler2D uPic;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
    return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float edge(vec2 q, vec4 m) { return smoothstep(0., m.x, q.x) * smoothstep(0., m.y, q.y) * smoothstep(0., m.z, size.x - q.x) * smoothstep(0., m.w, size.y - q.y); }
float sparkle(vec2 k, float s) { k = abs(k) / s; return exp(-pow(sqrt(k.x) + sqrt(k.y), 2.) * 1.6); }
const vec2 TILT=vec2(.9689,-.2474); const float FLAT=.34;
float band(float t) {
    float x = abs(fract(t) * 2. - 1.) * 15.; vec4 k = vec4(0., 1., 2., 3.), z = vec4(0.);
    return dot(uBandA, max(z, 1. - abs(x - k))) + dot(uBandB, max(z, 1. - abs(x - k - 4.))) + dot(uBandC, max(z, 1. - abs(x - k - 8.))) + dot(uBandD, max(z, 1. - abs(x - k - 12.)));
}
void main(){
  vec2 q=(qt_TexCoord0 * size), p=(q-uC)/uR; float r=length(p), px1=1./uR; vec3 pale=mix(accent.rgb,vec3(1.),.55);
  vec2 fl=vec2(TILT.x*p.x+TILT.y*p.y,-TILT.y*p.x+TILT.x*p.y); fl.y/=FLAT;
  float rr=length(fl), grad=length(vec2(fl.x,fl.y/FLAT))/max(rr,1e-4), t=fract(atan(fl.y,fl.x)/6.28318+.75);
  // the ring
  float lit=smoothstep(.0015,-.0015,t-uPart*uIn);
  float N=110., seg=(floor(t*N)+.5)/N, off=abs(t-seg)*6.28318*rr, across=length(vec2(fl.y,-fl.x/1.)/max(rr,1e-4)*vec2(1.,FLAT));
  float bw=off*across*uR, high=.05+.46*band(seg)*uIn;
  float bar=smoothstep(1.35,.55,bw)*smoothstep(0.,.02,rr-1.42)*smoothstep(high+.015,high-.015,rr-1.44);
  float line=smoothstep(1.2,.25,abs(rr-1.37)/grad*uR), dust=smoothstep(1.2,2.2,rr)*smoothstep(2.5,2.0,rr);
  float tone=mix(.17,1.,lit);
  vec3 ring=mix(vec3(.82,.88,.92),mix(pale,accent.rgb,clamp((rr-1.42)*1.6,0.,1.)),lit)*tone*max(bar*(.95-.5*(rr-1.42)),line);
  ring+=accent.rgb*dust*(.020+.020*vn(vec2(rr*46.,1.)))*1.4;
  float dark=smoothstep(.95,1.12,length(p-vec2(.22,.10)*1.1))*.75+.25; if(fl.y>0.) dark=1.;
  ring*=dark;
  // the playhead
  float ha=(uPart*uIn-.75)*6.28318; vec2 h=vec2(cos(ha),sin(ha)*FLAT)*1.37, hp=vec2(TILT.x*h.x-TILT.y*h.y,TILT.y*h.x+TILT.x*h.y);
  vec2 k=(p-hp)*uR; float hs=h.y>0.||length(hp)>1.?1.:0.;
  vec3 head=(vec3(1.)*sparkle(k,19.)*1.5+pale*exp(-length(k)/6.)*.6)*hs;
  // the planet
  float disk=smoothstep(1.+px1,1.-px1,r); vec3 col=vec3(0.);
  if(r<1.02){
    float z=sqrt(max(0.,1.-r*r)); vec3 n=vec3(p,z), L=normalize(vec3(-.55,-.58,.60));
    vec2 uv=.5+.5*p*mix(.80,1.,pow(r,3.));
    vec3 pic=texture(uPic,uv).rgb*mix(.72,1.,uPlay); float lam=dot(n,L), day=smoothstep(-.25,.75,lam);
    col=pic*(.10+1.05*day)+pic*pic*pow(max(0.,lam),6.)*.25;
    col+=mix(accent.rgb,vec3(1.),.25)*pow(1.-z,3.2)*(.05+.75*smoothstep(-.1,.8,lam)); }
  float air=exp(-max(r-1.,0.)*9.)*(.06+.36*smoothstep(-.3,.9,dot(normalize(vec3(p,.3)),normalize(vec3(-.55,-.58,.60)))))*(1.-disk);
  vec3 back=accent.rgb*air+(fl.y<0.?ring:vec3(0.)), front=fl.y>=0.?ring:vec3(0.);
  vec3 c=back*(1.-disk)+col*disk; c=c*(1.-.35*clamp(max(front.r,front.g)*1.4,0.,1.)*disk)+front+head;
  float a=clamp(max(max(c.r,max(c.g,c.b)),disk),0.,1.);
  fragColor = (vec4(min(c,vec3(a)),a)*edge(q,vec4(26.,30.,26.,30.))) * qt_Opacity;
}
