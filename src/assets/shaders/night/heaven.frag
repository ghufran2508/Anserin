#version 440
// The Weather page: the sky of the hour with its real clouds and lightning, ending softly in the night of the panel.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec4 accent;
    float time;
    vec2 uBolt;
    vec2 uS;
    vec4 uTop;
    vec4 uLow;
    vec4 uSun;
    vec4 uRound;
    vec4 uEdge;
    float uCloud;
    float uRain;
    float uDay;
    float uNight;
    float uOval;
    float uStorm;
    float uFlash;
    float uFade;
};
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
    return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float a = .5, s = 0.; for (int i = 0; i < 4; i++) { s += a * vn(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p; a *= .5; } return s; }
// uRound: the radius of each corner (top left, top right, bottom right, bottom left)
float corner() {
    vec2 q = qt_TexCoord0 * size, c = size * .5, p = q - c; float r = p.x < 0. ? (p.y < 0. ? uRound.x : uRound.w) : (p.y < 0. ? uRound.y : uRound.z);
    vec2 d = abs(p) - c + r; return r < .5 ? 1. : smoothstep(.6, -.6, length(max(d, 0.)) + min(max(d.x, d.y), 0.) - r);
}
// uEdge: (leftFade, topFade, rightFade, inset) for exposed Horizon panel borders; 0 = flush / full-bleed
float edgeFade(vec2 q) {
    if (uOval > .5 || (uEdge.x < .5 && uEdge.y < .5 && uEdge.z < .5)) return 1.;
    float r = max(max(uRound.x, uRound.y), max(uRound.z, uRound.w));
    float x0 = uEdge.x > .5 ? 0. : -1000.;
    float x1 = uEdge.z > .5 ? size.x : size.x + 1000.;
    float y0 = uEdge.y > .5 ? 0. : -1000.;
    float y1 = size.y + 1000.;
    vec2 bc = vec2(x0 + x1, y0 + y1) * .5, bh = vec2(x1 - x0, y1 - y0) * .5;
    vec2 d = abs(q - bc) - bh + r;
    float into = -(length(max(d, 0.)) + min(max(d.x, d.y), 0.) - r);
    float span = max(uEdge.y, max(uEdge.x, uEdge.z));
    return smoothstep(uEdge.w, max(uEdge.w + 1., span), into);
}
// a bolt from the clouds: a crooked way down, with two branches
float bolt(vec2 q){ float y=q.y, s=uBolt.y; float off=(fbm(vec2(y*.011,s))-.5)*170.+(vn(vec2(y*.065,s+3.))-.5)*30.+(vn(vec2(y*.22,s+8.))-.5)*7.;
  float d=abs(q.x-uBolt.x-off), b=(1.7/(d*d*.7+1.)+.10/(d*.06+1.))*smoothstep(20.,60.,y)*smoothstep(430.,330.,y);
  for(int i=0;i<2;i++){ float f=float(i), y0=130.+f*70.+40.*h21(vec2(s,f)), sl=(f<.5?1.:-1.)*(.45+.4*h21(vec2(s,f+5.))), oy=(fbm(vec2(y0*.011,s))-.5)*170.;
    float dd=abs(q.x-uBolt.x-oy-(y-y0)*sl-(fbm(vec2(y*.03,s+f+9.))-.5)*50.); b+=.75/(dd*dd*1.2+1.)*smoothstep(y0,y0+8.,y)*smoothstep(y0+130.,y0+20.,y); }
  return b; }
float puff(vec2 u){ return fbm(u+.6*vec2(fbm(u*1.7+time*.012),fbm(u*1.7+5.))); }
void main(){
  vec2 q=(qt_TexCoord0 * size); float v=clamp(q.y/uFade,0.,1.); vec2 ds=q-uS; float sd=length(ds);
  vec3 col=mix(uTop.rgb,uLow.rgb,pow(v,1.15));
  col+=uSun.rgb*(exp(-sd/150.)*.42+exp(-sd/46.)*.55)*(1.-.55*uCloud);
  vec2 g=floor(q/23.); float h=h21(g+2.); vec2 c=23.*(.2+.6*vec2(h21(g+7.1),h21(g+3.7)));
  col+=vec3(.9)*step(.80,h)*smoothstep(1.2,.1,length(q-g*23.-c))*(.25+.6*h21(g+9.))*uNight*(1.-v*.8);
  float R=mix(15.,17.,uDay), disk=smoothstep(R+.8,R-.8,sd);
  float bite=smoothstep(R+.6,R-.6,length(ds-vec2(-8.,-5.)));      // at night a crescent
  float orb=disk*mix(1.-bite,1.,uDay); col=mix(col,mix(uSun.rgb,vec3(1.),.82)*1.25,orb);
  // clouds, brighter on the side of the light
  vec2 u=vec2(q.x*.0062+time*.010,q.y*.0105+1.7); vec2 to=normalize(uS-q+.01)*vec2(.10,.16);
  float n=puff(u), n2=puff(u+to), lo=mix(.70,.30,uCloud), m=smoothstep(lo,lo+.26,n)*smoothstep(0.,.10,uCloud);
  float lightc=clamp(.5+(n-n2)*3.4,0.,1.); vec3 cb=mix(uTop.rgb*.75+.02,mix(uLow.rgb,uSun.rgb,.45)*1.05,lightc); cb=mix(cb,vec3(.86,.96,1.06)*dot(cb,vec3(.33))*.72,uRain*.85);
  cb+=uSun.rgb*exp(-sd/110.)*.35*(1.-uRain*.7);
  col=mix(col,cb,m*mix(.80,.94,uRain));
  col=mix(col,vec3(dot(col,vec3(.3,.4,.3)))*vec3(.82,.92,1.08),uRain*smoothstep(.1,.75,v)*.35);          // the haze of the rain, low down
  if(uFlash>.004){ float near=exp(-abs(q.x-uBolt.x)/230.); col+=vec3(.62,.72,.95)*uFlash*(.10+.42*near)*(.45+.9*m*lightc+.3*(1.-v)); col+=vec3(.86,.92,1.)*bolt(q)*uFlash*(1.-.4*m*smoothstep(150.,30.,q.y)); }
  float low=1.-smoothstep(.46,1.,q.y/uFade+.05*(vn(vec2(q.x*.012,3.))-.5)); vec2 ov=(q/size-vec2(.5,.44))/vec2(.5,.5);
  float a=mix(low*low*(3.-2.*low),1.-smoothstep(.35,1.,length(ov)),uOval);
  col*=mix(.80,.92,v);
  fragColor = (vec4(min(col,vec3(1.)),1.)*a*.97) * qt_Opacity * corner() * edgeFade(q);
}
