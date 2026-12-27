// 3D iksir şişesi: tek geçişte ışın yürütme (SDF). Sıvı yüzeyi şişe eğilse de yatay kalır.
// Dört silüet, rengi ayırt edemeyenler için ikinci işarettir.
import { ENV } from './light.js';
import { hexToRgb } from './palette.js';

const VS = `#version 300 es
in vec2 a; out vec2 v; uniform vec2 uHalf; void main(){ v=a*uHalf; gl_Position=vec4(a,0.,1.); }`;
const FS = `#version 300 es
precision highp float; in vec2 v; out vec4 o;
uniform vec3 uCol; uniform int uShape, uAA; uniform float uAng, uCork, uTime, uSlosh, uPx, uFill;
${ENV}
float smin(float a,float b,float k){ float h=max(k-abs(a-b),0.)/k; return min(a,b)-h*h*k*.25; }
float cyl(vec3 p,float r,float h,float e){ vec2 d=vec2(length(p.xz)-r+e,abs(p.y)-h+e); return min(max(d.x,d.y),0.)+length(max(d,0.))-e; }
float tor(vec3 p,float R,float r){ return length(vec2(length(p.xz)-R,p.y))-r; }
float cone(vec3 p){ // yuvarlatılmış konik gövde
  vec2 q=vec2(length(p.xz),p.y+.36), k1=vec2(.10,.52), k2=vec2(-.44,1.04);
  vec2 ca=vec2(q.x-min(q.x,(q.y<0.)?.54:.10),abs(q.y)-.52), cb=q-k1+k2*clamp(dot(k1-q,k2)/dot(k2,k2),0.,1.);
  float s=(cb.x<0.&&ca.y<0.)?-1.:1.; return s*sqrt(min(dot(ca,ca),dot(cb,cb)))-.09; }
float body(vec3 p){
  if(uShape==0) return -smin(-(length(p-vec3(0.,-.36,0.))-.62), p.y+.95, .10);
  if(uShape==1) return cyl(p-vec3(0.,-.36,0.),.43,.60,.17);
  if(uShape==2) return cone(p);
  return smin(-smin(-(length(p-vec3(0.,-.46,0.))-.53), p.y+.96,.08), length(p-vec3(0.,.12,0.))-.33, .16);
}
float glass(vec3 p){ float g=smin(body(p),cyl(p-vec3(0.,.44,0.),.165,.30,.02),.16); return min(g,tor(p-vec3(0.,.72,0.),.165,.052)); }
float cork(vec3 p){ p.y-=.80+uCork*.0; float t=.130+.018*clamp((p.y+.18)/.36,0.,1.); return cyl(p,t,.19,.035); }
float ring(vec3 p){ return tor(p-vec3(0.,.485,0.),.170,.030); }
vec3 nG(vec3 p){ vec2 e=vec2(.002,-.002); return normalize(e.xyy*glass(p+e.xyy)+e.yyx*glass(p+e.yyx)+e.yxy*glass(p+e.yxy)+e.xxx*glass(p+e.xxx)); }
float hash(vec3 p){ p=fract(p*.3183+.1); p*=17.; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
float ns(vec3 x){ vec3 i=floor(x),f=fract(x); f=f*f*(3.-2.*f); return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z); }
vec3 corkCol(vec3 p,vec3 n,vec3 L){ float g=ns(p*vec3(26.,34.,26.))*.6+ns(p*70.)*.4; vec3 c=mix(vec3(.36,.20,.10),vec3(.86,.62,.38),smoothstep(.18,.72,g)); return c*(.22+.95*max(dot(n,L),0.))+vec3(.05,.06,.12)*(.5+.5*n.y); }

vec4 trace(vec2 s){
  float ca=cos(uAng), sa=sin(uAng); mat2 M=mat2(ca,sa,-sa,ca); // dünyadan şişe uzayına
  float pt=.20; vec3 rd=vec3(0.,-sin(pt),-cos(pt)), upv=vec3(0.,cos(pt),-sin(pt));
  vec3 ro=vec3(s.x,0.,0.)+upv*s.y-rd*3.;
  ro.xy=M*ro.xy; rd.xy=M*rd.xy; vec3 g=vec3(M*vec2(0.,1.),0.); vec3 L=vec3(M*normalize(vec2(-.52,.60))*.79,.61);
  mat2 W=mat2(ca,-sa,sa,ca);
  float t=1.6; int id=-1; float near=1e3;
  for(int i=0;i<80;i++){ vec3 p=ro+rd*t; float a=glass(p), b=uCork<.5?cork(p):1e3, c=ring(p), d=min(a,min(b,c)); near=min(near,d);
    if(d<.0012){ id = d==a?0:(d==b?1:2); break; } t+=d*.92; if(t>5.) break; }
  if(id<0) return vec4(0.);
  vec3 p=ro+rd*t;
  if(id==1){ vec2 e=vec2(.004,0.); vec3 n=normalize(vec3(cork(p+e.xyy)-cork(p-e.xyy),cork(p+e.yxy)-cork(p-e.yxy),cork(p+e.yyx)-cork(p-e.yyx))); return vec4(corkCol(p,n,L),1.); }
  if(id==2){ vec2 e=vec2(.003,0.); vec3 n=normalize(vec3(ring(p+e.xyy)-ring(p-e.xyy),ring(p+e.yxy)-ring(p-e.yxy),ring(p+e.yyx)-ring(p-e.yyx))); vec3 r=reflect(rd,n); r.xy=W*r.xy; return vec4(env(r)*vec3(1.,.74,.36)*1.25+vec3(.26,.15,.04),1.); }
  vec3 n=nG(p); float nv=max(dot(n,-rd),0.), F=.05+.95*pow(1.-nv,4.);
  vec3 r=reflect(rd,n); r.xy=W*r.xy; vec3 refl=env(r);
  // Camın içi
  vec3 rr=refract(rd,n,1./1.22); vec3 C=vec3(0.,uShape==2?-.50:-.40,0.);
  float h=dot(C,g)+uFill, len=0., st=.04; bool top=false, air=false; vec3 f=vec3(0.), q=p; float crk=0.; vec3 ck=vec3(0.); bool got=false;
  for(int i=0;i<44;i++){ q=p+rr*(.03+st*float(i)); float d=glass(q); if(d>.004) break;
    if(uCork<.5&&cork(q)<0.){ crk=1.; ck=corkCol(q,vec3(normalize(q.xz+1e-4),0.).xzy,L)*.8; break; }
    if(d<-.045){ float wv=uSlosh*(.05*sin(q.x*5.+uTime*8.)+.04*sin(q.z*6.-uTime*7.)); if(dot(q,g)<h+wv+(hash(vec3(v*91.,1.))-.5)*.0){ if(!got){ got=true; f=q; top=air; if(top){ vec3 lo=q-rr*st, hi=q; for(int k=0;k<6;k++){ vec3 m=(lo+hi)*.5; float mw=uSlosh*(.05*sin(m.x*5.+uTime*8.)+.04*sin(m.z*6.-uTime*7.)); if(dot(m,g)<h+mw) hi=m; else lo=m; } f=hi; vec3 up=f+g*.012; if(glass(f)>-.052) top=false; } } len+=st; } else air=true; }
  }
  vec3 col=vec3(0.); float al=0.;
  if(got){
    float T=exp(-len*1.9); vec3 c=mix(vec3(dot(uCol,vec3(.30,.59,.11))),uCol,.88), deep=c*c*vec3(.52,.48,.52)+c*.06;
    col=mix(c*1.06,deep,(1.-T)*.92);
    vec3 fw=f-C; float hy=dot(fw,g);
    col*=.66+.66*smoothstep(-.75,.50,hy)+.18*dot(normalize(fw+1e-3),L);
    vec3 eC=q-C; float ca2=pow(max(dot(normalize(eC),normalize(vec3(M*vec2(.55,-.62),-.45))),0.),2.6); col+=mix(c,vec3(1.),.12)*ca2*.80; // ışık karşı duvarda toplanır
    float neb=ns(f*4.2+vec3(0.,uTime*.12,0.))*.6+ns(f*9.)*.4; float gl=smoothstep(.36,.70,neb); col=mix(col*vec3(.70,.68,.76),mix(col,vec3(1.,.95,.88),.17)*1.06,gl);
    vec3 sc=f*15.+vec3(0.,uTime*.25,0.), si=floor(sc); float sh=hash(si+2.); if(sh>.80) col+=mix(c,vec3(1.,.96,.88),.65)*smoothstep(.36,0.,length(fract(sc)-.5))*(.25+.45*fract(sh*37.)); // ince sim
    if(top){ col=mix(c,vec3(1.),.22)*(.92+.30*f.x); }
    float ln=1.-smoothstep(0.,.030,abs(dot(f,g)-h)); if(!top) col=mix(col,mix(c,vec3(1.),.6),ln*.7);
    al=1.;
  }
  if(crk>.5){ col=mix(col,ck,got?.0:1.); al=1.; }
  // Kabuk: kenar kalınlığı, yansıma, arka duvar parıltısı
  float edge=pow(1.-nv,2.2); vec3 nb=nG(q); vec3 rb=reflect(rr,-nb); rb.xy=W*rb.xy; vec3 back=env(rb)*.16;
  float base=al>.5?0.:.13; vec3 tint=vec3(.62,.67,.75);
  col=mix(col,col*.42,edge*al*.75);
  vec3 add=refl*(.20+.80*F)+back+vec3(.82,.87,.95)*edge*.30;
  float a2=clamp(max(max(al,base+edge*.55),max(add.r,max(add.g,add.b))*.95),0.,1.);
  return vec4(col*al+tint*base*.35+add,a2);
}
void main(){ vec4 s=vec4(0.); float n=float(uAA); for(int j=0;j<uAA;j++) for(int i=0;i<uAA;i++){ vec4 c=trace(v+((vec2(i,j)+.5)/n-.5)*uPx); c.rgb=min(c.rgb,vec3(1.)); s+=c; } s/=n*n; o=vec4(min(s.rgb,vec3(s.a)),s.a); }`;

export class BottleRenderer {
  constructor(canvas = document.createElement('canvas')) {
    this.canvas = canvas; const gl = this.gl = canvas.getContext('webgl2', { alpha: true, premultipliedAlpha: true, antialias: false, preserveDrawingBuffer: true }); if (!gl) throw new Error('WebGL2 yok');
    const sh = (t, s) => { const x = gl.createShader(t); gl.shaderSource(x, s); gl.compileShader(x); if (!gl.getShaderParameter(x, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(x)); return x; };
    const P = gl.createProgram(); gl.attachShader(P, sh(gl.VERTEX_SHADER, VS)); gl.attachShader(P, sh(gl.FRAGMENT_SHADER, FS)); gl.linkProgram(P); if (!gl.getProgramParameter(P, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(P)); gl.useProgram(P);
    this.u = Object.fromEntries(['uHalf', 'uCol', 'uShape', 'uAA', 'uAng', 'uCork', 'uTime', 'uSlosh', 'uPx', 'uFill'].map(n => [n, gl.getUniformLocation(P, n)]));
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 1, -1, -1, 1, 1, 1]), gl.STATIC_DRAW);
    const a = gl.getAttribLocation(P, 'a'); gl.enableVertexAttribArray(a); gl.vertexAttribPointer(a, 2, gl.FLOAT, false, 0, 0);
  }
  // half: görüş alanının yarısı (şişe birimi; şişe boyu yaklaşık 2)
  draw({ hex, shape = 0, angle = 0, cork = true, time = 0, slosh = 0, fill = 0.24, half = [0.72, 1.06], aa = 2 }) {
    const { gl, u, canvas: c } = this; gl.viewport(0, 0, c.width, c.height); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT);
    gl.uniform2f(u.uHalf, half[0], half[1]); gl.uniform3fv(u.uCol, hexToRgb(hex)); gl.uniform1i(u.uShape, shape); gl.uniform1i(u.uAA, aa); gl.uniform1f(u.uAng, angle);
    gl.uniform1f(u.uCork, cork ? 0 : 1); gl.uniform1f(u.uTime, time); gl.uniform1f(u.uSlosh, slosh); gl.uniform1f(u.uPx, half[1] * 2 / c.height); gl.uniform1f(u.uFill, fill); gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
  }
}
let shared = null; const cache = new Map();
// Raftaki duran şişeler bir kez çizilip saklanır.
export function paintBottle(canvas, hex, shape, w) {
  const d = Math.min(3, window.devicePixelRatio || 1), W = Math.round(w * d), H = Math.round(w * d * 1.06 / 0.72), k = [hex, shape, W].join();
  canvas.width = W; canvas.height = H; canvas.style.width = w + 'px'; canvas.style.height = w * 1.06 / 0.72 + 'px';
  let s = cache.get(k); if (!s) {
    shared ||= new BottleRenderer(); if (shared.canvas.width !== W || shared.canvas.height !== H) { shared.canvas.width = W; shared.canvas.height = H; }
    shared.draw({ hex, shape, aa: 3 }); s = document.createElement('canvas'); s.width = W; s.height = H; s.getContext('2d').drawImage(shared.canvas, 0, 0);
    if (cache.size > 90) cache.clear(); cache.set(k, s);
  }
  canvas.getContext('2d').drawImage(s, 0, 0); return canvas;
}
