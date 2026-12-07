#version 440
// The Hub's planet: land, sea and cloud, lit from one side. `turn` rolls it.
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
void main(){
  vec2 p=(qt_TexCoord0*size-centre)/radius; float r=length(p);
  vec3 L=normalize(vec3(.62,-.50,.42)); float px1=1./radius;
  vec3 col=vec3(0.); float a=0.;
  if(r<1.){
    vec3 n=vec3(p,sqrt(1.-r*r));
    vec3 m=n; float ca=cos(turn),sa=sin(turn); m.yz=mat2(ca,-sa,sa,ca)*m.yz; m.xy=mat2(.94,-.34,.34,.94)*m.xy;
    float land=fbm(m.xy*1.9+m.z*1.3+fbm(m.yz*2.6)*1.1);
    float fine=fbm(m.xy*7.+m.z*5.);
    float hgt=land+fine*.16;
    vec3 sea=accent.rgb*accent.rgb*.10+vec3(.010,.012,.024);
    float shore=smoothstep(.535,.565,hgt);
    vec3 ground=mix(sea, accent.rgb*accent.rgb*.62, shore);
    ground=mix(ground, accent.rgb*accent.rgb*.80, smoothstep(.63,.66,hgt)*.8);
    ground=mix(ground, sea*2.2, smoothstep(.60,.585,hgt)*shore*.55);
    float g1=vn(m.xy*38.+m.z*21.), g2=vn(m.xy*90.+m.z*47.);
    ground*=.74+.30*fine+.16*g1+.10*g2;
    float lam=dot(n,L), day=smoothstep(-.10,.85,lam);
    col=ground*day+accent.rgb*.012;
    float cloud=smoothstep(.60,.92,fbm(m.xy*3.4+vec2(m.z*2.6,time*.012)+fbm(m.zy*4.1)));
    col=mix(col,mix(accent.rgb,vec3(1.),.5)*day,cloud*.16*day);
    float fres=pow(1.-n.z,5.);
    col+=mix(accent.rgb,vec3(1.),.3)*fres*(.03+.62*smoothstep(-.25,.75,lam));
    a=smoothstep(1.,1.-1.6*px1,r);
    col*=a;
  }
  float lamO=dot(normalize(vec3(p,.25)),L);
  float air=exp(-max(r-1.,0.)*34.)*step(.992,r)*(.03+.42*smoothstep(-.2,.9,lamO));
  col+=accent.rgb*air*(1.-a); a=clamp(a+air*(1.-a)*.8,0.,1.);
  fragColor=vec4(col,a)*qt_Opacity;
}
