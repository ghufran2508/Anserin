#version 440
// From one song to the next: in low over the top of this planet, out past it, and on to the next one.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec4 accent;
    float time;
    vec2 uCn;
    vec2 uCf;
    vec2 uVp;
    float uRn;
    float uRf;
    float uFn;
    float uFf;
    float uWarp;
    float uGone;
    float uPlay;
    float uRoll;
    float uEnd;
    float uOval;
};
layout(binding = 1) uniform sampler2D uPic;
layout(binding = 2) uniform sampler2D uPic2;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
    return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
vec4 ball(vec2 q, vec2 c, float R, sampler2D pic, float roll){
  vec2 p=(q-c)/R; float r=length(p), px1=1./R; if(r>2.) return vec4(0.); float disk=smoothstep(1.+px1,1.-px1,r); vec3 L=normalize(vec3(-.55,-.58,.60)), col=vec3(0.);
  if(r<1.02){ float z=sqrt(max(0.,1.-r*r)); vec3 n=vec3(p,z); vec2 uv=.5+.5*p*mix(.80,1.,pow(r,3.)); uv.y=1.-abs(mod(uv.y-roll,2.)-1.);
    vec3 pc=texture(pic,uv).rgb*mix(.72,1.,uPlay); float lam=dot(n,L), day=smoothstep(-.25,.75,lam); float close=clamp((R-112.)/500.,0.,1.); col=pc*(.10+1.05*day)*mix(1.,.50,close)+pc*pc*pow(max(0.,lam),6.)*.25*(1.-close); col+=mix(accent.rgb,vec3(1.),.25)*pow(1.-z,mix(3.2,9.,close))*(.05+.75*smoothstep(-.1,.8,lam))*mix(1.,.7,close); }
  float air=exp(-max(r-1.,0.)*R/min(R*.111,70.))*(.06+.36*smoothstep(-.3,.9,dot(normalize(vec3(p,.3)),L)))*(1.-disk);
  vec3 o=accent.rgb*air*(1.-disk)+col*disk; float a=clamp(max(max(o.r,max(o.g,o.b)),disk),0.,1.); return vec4(min(o,vec3(a)),a); }
void main(){
  vec2 q=(qt_TexCoord0 * size), w=q-uVp; float an=atan(w.y,w.x)/6.28318+.5, rad=length(w), s=0.;
  if(uWarp>.01) for(int i=0;i<3;i++){ float f=float(i), n=46.+f*38., c=floor(an*n), o=h21(vec2(c,f+3.)), z=fract(o*17.+uGone*(.7+.7*o)+f*.37), pos=24.+pow(z,2.6)*640., len=(4.+170.*z*z)*uWarp; if(o<.3) continue;
    float x=abs(fract(an*n)-.5-.3*(o-.5))/n*6.28318*rad; s+=smoothstep(.5+z,.1,x)*smoothstep(pos-len,pos,rad)*step(rad,pos)*z*(.4+.6*o); }
  vec3 wc=mix(accent.rgb,vec3(1.),.6)*s*uWarp*.9; vec4 o=vec4(wc,clamp(max(wc.r,max(wc.g,wc.b)),0.,1.));
  vec4 b=uFf>.004?ball(q,uCf,uRf,uPic2,0.)*uFf:vec4(0.); o=b+o*(1.-b.a);
  if(uFn>.004){ b=ball(q,uCn,uRn,uPic,uRoll)*uFn; o=b+o*(1.-b.a); }
  vec2 ov=(q/size-vec2(.5,.46))/vec2(.5,.5); fragColor = (o*smoothstep(uEnd,uEnd-190.,q.y)*mix(smoothstep(0.,60.,size.x-q.x)*.0+1.,1.-smoothstep(.55,1.,length(ov)),uOval)) * qt_Opacity;
}
