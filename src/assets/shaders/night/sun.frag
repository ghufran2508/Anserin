#version 440
// The System page: a star as bright as the processor is busy, every core on its own orbit with a trail as long as its load.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec4 accent;
    float time;
    vec2 uC;
    vec4 uCoreA;
    vec4 uCoreB;
    vec4 uHeadA;
    vec4 uHeadB;
    float uR;
    float uLoad;
    float uHot;
    float uIn;
};
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
    return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm2(vec2 p) { return .5714 * vn(p) + .2857 * vn(mat2(1.6, 1.2, -1.2, 1.6) * p); }
float fbm3(vec2 p) { float a = .5, s = 0.; for (int i = 0; i < 3; i++) { s += a * vn(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p; a *= .5; } return s * 1.142857; }
float edge(vec2 q, vec4 m) { return smoothstep(0., m.x, q.x) * smoothstep(0., m.y, q.y) * smoothstep(0., m.z, size.x - q.x) * smoothstep(0., m.w, size.y - q.y); }
// the one of eight numbers
float pick(vec4 a, vec4 b, float i) { vec4 k = vec4(0., 1., 2., 3.); return dot(a, 1. - min(abs(k - i), 1.)) + dot(b, 1. - min(abs(k + 4. - i), 1.)); }
const vec2 TILT=vec2(.9553,-.2955);
vec2 lay(vec2 p){ vec2 o=vec2(TILT.x*p.x+TILT.y*p.y,-TILT.y*p.x+TILT.x*p.y); o.y/=.34; return o; }
void main(){
  vec2 q=(qt_TexCoord0 * size), p=(q-uC)/uR; float r=length(p); vec3 hue=mix(accent.rgb,vec3(1.,.50,.26),uHot), pale=mix(hue,vec3(1.),.7);
  vec3 col=vec3(0.); float disk=smoothstep(1.+1./uR,1.-1./uR,r);
  if(r<1.02){
    vec3 n=vec3(p,sqrt(max(0.,1.-r*r))); vec2 u=n.xy/(.5+.5*n.z);
    vec2 w=vec2(fbm2(u*2.6+time*.07),fbm2(u*2.6+7.-time*.06));
    float g=fbm3(u*4.2+w*2.1+time*.04), f=fbm2(u*11.+w*3.-time*.09);
    float cell=smoothstep(.22,.78,g*.72+f*.28), limb=pow(n.z,.5);
    vec3 c=mix(hue*hue*.50,pale,cell*(.45+.55*limb));
    c=mix(c,vec3(1.),pow(limb,4.)*(.22+.45*uLoad));
    c+=hue*pow(1.-n.z,2.5)*.55;
    col=c*(.62+.55*uLoad)*disk; }
  float o=max(r-1.,0.);
  if(o<3.2 && disk<0.999){
    vec2 d=p/max(r,1e-4);
    float ray=smoothstep(.25,.85,fbm3(d*3.+vec2(time*.03,-time*.02)+o*.5));
    float cor=exp(-o*(6.2-2.6*uLoad))*(.55+.6*ray)+exp(-o*1.5)*(.10+.20*uLoad)*(.5+ray);
    col+=mix(hue,pale,exp(-o*8.)*.8)*cor*(1.-disk)*uIn; }
  vec2 fl=lay(p); float rr=length(fl);
  if(rr>1.20 && rr<3.45){
    float an=atan(fl.y,fl.x), grad=length(vec2(fl.x,fl.y/.34))/max(rr,1e-4);
    for(int i=0;i<8;i++){
      float v = pick(uCoreA, uCoreB, float(i));
      if (v < 0.) continue;      // no such core
      float hd = pick(uHeadA, uHeadB, float(i));
      float ri=1.50+float(i)*.21, see=fl.y>0.?1.:1.-disk;
      float dl=abs(rr-ri)/grad*uR;
      if(dl<2.2){
        float da=mod(hd-an,6.28318), len=6.28318*(.04+.86*v)*uIn;
        float trail=pow(clamp(1.-da/len,0.,1.),1.6), ln=smoothstep(1.15,.25,dl);
        col+=(vec3(.80,.86,.90)*.085+mix(hue,vec3(1.),trail*.7)*trail*(.35+.65*v))*ln*see; }
      vec2 h=vec2(cos(hd)*ri,sin(hd)*ri*.34), hp=vec2(TILT.x*h.x-TILT.y*h.y,TILT.y*h.x+TILT.x*h.y);
      float dh=length(p-hp)*uR;
      if(dh<24.){
        float sz=1.7+2.5*v, sh=h.y>0.?1.:1.-disk;
        col+=(vec3(1.)*smoothstep(sz+.8,sz-.8,dh)+hue*exp(-dh/(2.5+4.*v))*.55)*sh*uIn; } } }
  float a=clamp(max(max(col.r,max(col.g,col.b)),disk),0.,1.);
  fragColor = (vec4(min(col,vec3(a)),a)*edge(q,vec4(30.,40.,24.,40.))) * qt_Opacity;
}
