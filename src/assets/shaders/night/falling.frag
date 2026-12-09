#version 440
// What falls on the Weather page: rain at three distances, snow.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec4 accent;
    float time;
    vec4 uLow;
    vec4 uRound;
    vec4 uEdge;
    float uRain;
    float uSnow;
    float uStorm;
    float uFlash;
    float uDry;
    float uOval;
};
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
    return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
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
float streaks(vec2 q, float cell, float len, float sp, float wide, float lean){
  q.x+=q.y*lean; float c=floor(q.x/cell), o=h21(vec2(c,3.7)), y=q.y/len-time*sp*(.85+.3*o)+o*31., k=floor(y), r=h21(vec2(c*1.7,k));
  if(r<.42) return 0.; float f=y-k, x=abs((fract(q.x/cell)-.5-.5*(h21(vec2(k,c))-.5))*cell), l=.16+.34*r;
  return smoothstep(wide,wide*.15,x)*smoothstep(0.,l,f)*smoothstep(l+.018,l,f)*(.35+.65*r); }
float flake(vec2 q, float cell, float sp, float size, float soft, float s){
  q.y-=time*sp; q.x+=sin(time*.5+q.y*.011+s)*cell*.22+time*sp*.12; vec2 g=floor(q/cell); float r=h21(g+s); if(r<.45) return 0.;
  vec2 c=cell*(.25+.5*vec2(h21(g+s+3.),h21(g+s+6.))); c.x+=sin(time*(.8+r)+r*30.)*cell*.12; float R=size*(.45+.75*r); return smoothstep(R+soft,max(0.,R-soft),length(q-g*cell-c))*(.45+.55*r); }
void main(){
  vec2 q=(qt_TexCoord0 * size); float down=1.-smoothstep(uDry*.62,uDry,q.y), lean=.07+.16*uStorm;
  vec2 ov=(q/size-vec2(.5,.40))/vec2(.5,.5); float oval=1.-smoothstep(.35,.95,length(ov));
  vec3 col=vec3(0.); float a=0.;
  if(uRain>.01){
    float far=streaks(q,5.,74.,2.6,.75,lean)*.20+streaks(q+37.,7.,96.,2.9,.85,lean)*.22, mid=streaks(q+91.,13.,170.,2.5,1.15,lean)*.36, near=streaks(q+53.,46.,360.,2.1,2.3,lean*1.1)*.30*(.5+uStorm);
    float w=(far+mid+near)*uRain*down*(1.+uStorm*.5)*mix(1.,oval,uOval); col+=mix(vec3(.80,.88,.95),uLow.rgb,.22)*w*(1.+1.6*uFlash); a=max(a,w); }
  if(uSnow>.01){
    float s=flake(q,17.,16.,.9,.5,1.)*.42+flake(q+9.,29.,26.,1.5,.6,2.)*.62+flake(q+5.,53.,42.,2.5,.9,3.)*.85+flake(q,118.,70.,5.2,4.,4.)*.42;
    s*=uSnow*mix(1.-smoothstep(uDry*.75,uDry*1.15,q.y)*.75,oval,uOval); col=col*(1.-s)+vec3(.95,.98,1.)*s; a=a*(1.-s)+s; }
  fragColor = (vec4(min(col,vec3(1.)),clamp(max(a,max(col.r,max(col.g,col.b))),0.,1.))) * qt_Opacity * corner() * edgeFade(q);
}
