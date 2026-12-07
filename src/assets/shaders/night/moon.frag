#version 440
// The Control Center's moon. `level` is the brightness of the screen: from a thin crescent to full.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec2 centre;    // of the ball, in the item's pixels: most of it may lie outside
    vec4 accent;
    float radius;
    float turn;
    float level;
    float time;
};
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
    return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float a = .5, s = 0.; for (int i = 0; i < 4; i++) { s += a * vn(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p; a *= .5; } return s; }
// x: floor darkness, y: wall facing the light (+) or away from it (-)
vec2 crater(vec2 p, float cell, float keep, vec2 l){
  vec2 g=floor(p/cell), f=p/cell-g, o=vec2(0.);
  for(int j=-1;j<=1;j++) for(int i=-1;i<=1;i++){
    vec2 c=vec2(float(i),float(j)); float r=h21(g+c+3.1); if(r<keep) continue;
    vec2 q=f-c-.2-.6*vec2(h21(g+c),h21(g+c+8.3)); float R=.10+.34*h21(g+c+5.7), d=length(q)/R;
    float wall=smoothstep(.45,.9,d)*smoothstep(1.06,.92,d), lip=smoothstep(.94,1.,d)*smoothstep(1.45,1.,d);
    float s=dot(normalize(q+1e-4),l);
    o.x+=smoothstep(1.,.8,d); o.y+=-s*wall+s*lip*.55; }
  return vec2(min(o.x,1.),clamp(o.y,-1.,1.)); }
void main(){
  vec2 p=(qt_TexCoord0*size-centre)/radius; float r=length(p); vec3 col=vec3(0.); float a=0.;
  float ph=mix(-.95,1.25,level); vec3 L=normalize(vec3(-cos(ph),-.22,sin(ph)));
  if(r<1.){
    vec3 n=vec3(p,sqrt(1.-r*r)), m=n; float ca=cos(turn), sa=sin(turn); m.yz=mat2(ca,-sa,sa,ca)*m.yz;
    vec2 u=m.xy/(.62+.38*abs(m.z))*.9+3.7;
    float mare=smoothstep(.43,.60,fbm(u*1.5+3.)+.10*fbm(u*6.)), dust=fbm(u*11.), grain=vn(u*70.);
    vec2 w=u+(fbm(u*5.)-.5)*.05, l2=normalize(L.xy);
    vec2 c1=crater(w,.62,.62,l2), c2=crater(w+5.,.25,.60,l2), c3=crater(w+9.,.10,.55,l2);
    float k=1.-.55*mare;                                     // the dark seas are smoother
    float alb=mix(.60,.27,mare)*(.78+.34*dust+.10*grain);
    alb*=1.-.10*c1.x-.08*c2.x;
    float relief=.34*c1.y+.26*c2.y*k+.17*c3.y*k;
    float lam=dot(n,L), day=smoothstep(-.06,.42,lam+(dust-.5)*.12);
    float edge=.45+.55*smoothstep(.95,.15,lam);          // low light shows the relief
    col=mix(vec3(alb),alb*accent.rgb*1.2,.42)*day*(1.+relief*edge*1.15)+accent.rgb*.010*alb;
    col+=accent.rgb*pow(1.-n.z,5.)*.26*smoothstep(-.1,.6,lam);
    a=smoothstep(1.,1.-1.6/radius,r); col*=a; }
  float air=exp(-max(r-1.,0.)*22.)*step(.992,r)*smoothstep(-.3,.9,dot(normalize(vec3(p,.2)),L))*(.10+.30*level);
  col+=accent.rgb*air*(1.-a); a=clamp(a+air*(1.-a)*.8,0.,1.);
  fragColor=vec4(col,a)*qt_Opacity;
}
