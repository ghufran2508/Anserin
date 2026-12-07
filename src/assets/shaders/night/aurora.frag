#version 440
// The Network page, northern lights: the stronger the signal, the taller and brighter they stand.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec4 accent;
    float time;
    vec2 uHitAt;
    vec4 uEdge;
    vec4 uRound;
    float uSig;
    float uFlare;
    float uIn;
    float uFoot;
    float uHit;
};
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
    return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm2(vec2 p) { return .5714 * vn(p) + .2857 * vn(mat2(1.6, 1.2, -1.2, 1.6) * p); }
float edge(vec2 q, vec4 m) { return smoothstep(0., m.x, q.x) * smoothstep(0., m.y, q.y) * smoothstep(0., m.z, size.x - q.x) * smoothstep(0., m.w, size.y - q.y); }
// uRound: the radius of each corner (top left, top right, bottom right, bottom left)
float corner() {
    vec2 q = qt_TexCoord0 * size, c = size * .5, p = q - c; float r = p.x < 0. ? (p.y < 0. ? uRound.x : uRound.w) : (p.y < 0. ? uRound.y : uRound.z);
    vec2 d = abs(p) - c + r; return r < .5 ? 1. : smoothstep(.6, -.6, length(max(d, 0.)) + min(max(d.x, d.y), 0.) - r);
}
void main(){
  vec2 q=(qt_TexCoord0 * size);
  float s=uSig*uIn;
  if(s<0.002 && uHit>=1.){ fragColor = vec4(0.); return; }
  float away=abs(q.x-uHitAt.x), run=1.-pow(1.-uHit,2.2), front=uHit<1.?exp(-pow((away-run*560.)/(46.+90.*run),2.))*pow(1.-uHit,.8)+.55*smoothstep(run*560.,run*560.-260.,away)*pow(1.-uHit,1.6):0.;
  vec3 col=vec3(0.); vec3 high=mix(accent.rgb,vec3(.52,.36,.92),.55), low=mix(accent.rgb,vec3(.75,1.,.92),.35);
  if(q.y < uFoot + 125.){
    for(int i=0;i<3;i++){
      float f=float(i), x=q.x+46.*(fbm2(vec2(q.y*.006+f*3.1,time*.05+f*4.))-.5)*(1.+f*.5);
      float fold=fbm2(vec2(x*.0052+f*7.3+time*.020*(1.+f*.4),f*2.3+time*.016)), fold2=fbm2(vec2(x*.011-time*.03+f*5.1,f*9.));
      float base=uFoot-f*30.-(fold-.46)*210., up=base-q.y;
      if(up < -32.) continue;
      float ray=.30+.70*vn(vec2(x*.050+fold*11.,time*.16+f*5.))*(.55+.75*vn(vec2(x*.17+fold*20.,time*.30+f*3.)));
      float tall=mix(16.,172.,s)*(.40+1.15*fold2)*ray*(1.+.55*uFlare+.30*front);
      float body=up>0.?exp(-up/max(tall,4.)):exp(up/7.);
      float hem=exp(-abs(up)/5.)*.38;
      float k=clamp(up/max(tall*2.2,8.),0.,1.);
      vec3 c=mix(mix(low,accent.rgb,smoothstep(0.,.30,k)),high,smoothstep(.25,1.,k));
      col+=c*(body*ray+hem*ray)*(.95-f*.24)*smoothstep(.22,.62,fold+.12*f)*(.18+.90*s+.9*uFlare*s)*(1.+.40*front); } }
  if(uHit<1.) col+=mix(accent.rgb,vec3(1.),.6)*exp(-length(q-uHitAt)/(26.+150.*uHit))*pow(1.-uHit,3.)*.55;
  col+=accent.rgb*exp(-abs(q.y-uFoot+40.)/120.)*.045*s;
  col=col/(1.+.32*col)*smoothstep(0.,.02,s); col*=edge(q,uEdge);
  float a=clamp(max(col.r,max(col.g,col.b)),0.,1.);
  fragColor = (vec4(min(col,vec3(a)),a)) * qt_Opacity * corner();
}
