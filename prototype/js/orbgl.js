// Küre çizimi (WebGL2). iOS'ta aynı parça Metal shader olarak yazılacak.
import { NOISE, GRID, EXT, MAX_COLORS, OFFSETS, noiseData, params, Field } from './field.js';
import { hexToRgb } from './palette.js';
import { ENV } from './light.js';

const VS = `#version 300 es
in vec2 a; out vec2 v; uniform vec4 uView; // yarı genişlik, yarı yükseklik, merkez kayması
void main(){ v = a*uView.xy + uView.zw; gl_Position = vec4(a,0.,1.); }`;

const FS = `#version 300 es
precision highp float; precision highp int;
in vec2 v; out vec4 o;
uniform sampler2D uNoise, uWarp;
uniform vec3 uCol[6]; uniform float uOff[6]; uniform int uN;
uniform vec4 uA;      // ox, oy, twist, rot
uniform vec2 uC;      // sarmal merkezi
uniform vec3 uPlume;  // renk, güç, y
uniform vec4 uStream; // renk, genişlik, üst uç, alt uç
uniform float uLevel, uTime, uSlosh, uOpen, uGloss, uPx, uFrost, uGlow;
uniform int uTex;     // 0 cam, 1 buzlu kristal, 2 sıvı altın
const vec2 OFF[6] = vec2[6](${OFFSETS.map(o => `vec2(${o.map(n => n.toFixed(3)).join(',')})`).join(',')});

float N(vec2 p){ return texture(uNoise,p).r; }
float hash(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
${ENV}
mat2 R(float a){ float c=cos(a),s=sin(a); return mat2(c,s,-s,c); }

// En baskın iki renk ve aralarındaki fark.
void pattern(vec2 p, out int i1, out int i2, out float gap, out vec2 uv){
  vec2 q = texture(uWarp,(p/${EXT.toFixed(3)}*.5+.5)*${((GRID - 1) / GRID).toFixed(6)}+${(0.5 / GRID).toFixed(6)}).rg - uC;
  q = R(uA.w + uA.z*exp(-dot(q,q)*1.7))*q;
  vec2 w = vec2(N(q*.16+uA.yx), N(q*.16+uA.xy+vec2(.5,.2)))-.5;
  uv = q*vec2(.105,.235) + w*.16 + uA.xy;
  float m1=-9., m2=-9.; i1=0; i2=0;
  for(int i=0;i<uN;i++){
    float s = N(uv+OFF[i]) + .11*N(p*.15+OFF[i].yx) + uOff[i];
    if(i==int(uPlume.x)){ float dy=p.y-uPlume.z, wd=.13+max(0.,-dy)*.22; s += uPlume.y*.55*exp(-p.x*p.x/(wd*wd))*exp(-dy*dy/.55); }
    if(s>m1){ m2=m1; i2=i1; m1=s; i1=i; } else if(s>m2){ m2=s; i2=i; }
  }
  gap = uN>1 ? m1-m2 : .2;
}
// Gölge griye değil, rengin koyu ve soğuk haline iner.
vec3 shade(vec3 c, float k){ k=max(k,-.05); vec3 d = c*c*vec3(.60,.56,.60)+vec3(.008,.009,.013); return k<1. ? mix(d,c,k) : mix(c,vec3(1.),(k-1.)*.8); }

// Düz boya yerine ışık geçiren sıvı: k=0 derin ton, k=1 ışık almış ton. Ham renk biraz kırılır.
vec3 tone(vec3 c, float k){ c=mix(vec3(dot(c,vec3(.30,.59,.11))),c,.88); return mix(c*mix(vec3(.84,.80,.86),vec3(1.),c), mix(c,vec3(1.,.96,.90),.20)*1.05, k); }

// Cam kürenin içinden kırılarak, ters görünen küçük evren
vec3 cosmos(vec2 q, float t){
  vec2 w=vec2(N(q*.10+t*.0035),N(q*.10+vec2(.4,.7)-t*.003))-.5;
  float a=N(q*.13+w*.30+t*.002), b=N(q*.21-w*.35+.37), c=N(q*.40+w*.2+.11);
  vec3 col=vec3(.022,.026,.036);
  col+=vec3(.17,.25,.38)*pow(smoothstep(.30,.74,a),1.4)*.95;
  col+=vec3(.46,.40,.36)*pow(smoothstep(.40,.76,b),1.6)*.80;
  col+=vec3(.22,.42,.48)*pow(smoothstep(.50,.82,a*.6+c*.4),2.)*.70;
  col+=vec3(.80,.62,.38)*pow(smoothstep(.56,.84,b*.55+c*.45),2.)*.70;
  return col*(.65+.7*c);
}
// Dört kollu yıldız parıltısı
float glint(vec2 d, float s){ d/=s; float r=length(d); return exp(-r*r*7.)*1.2+exp(-abs(d.x)*26.)*exp(-abs(d.y)*3.2)*.8+exp(-abs(d.y)*26.)*exp(-abs(d.x)*3.2)*.8; }
float stars(vec2 q, float k, float t){ vec2 s=q*k, id=floor(s), f=fract(s)-.5; float h=hash(id+k); if(h<.72) return 0.; vec2 o=(vec2(hash(id+3.1),hash(id+7.7))-.5)*.5; float tw=.35+.65*pow(.5+.5*sin(t*(.8+h*1.6)+h*50.),2.); return glint(f-o,.10+.34*pow(fract(h*31.),3.))*tw*(1.-smoothstep(.3,.5,max(abs(f.x),abs(f.y)))); }

// Bir noktadaki kabarıklık: renk alanının ortası yüksek, sınırı çukur; üstünde ince ipek dalgası.
float relief(vec2 b, int ref){ int i,j; float g; vec2 u; pattern(b,i,j,g,u); float h=smoothstep(0.,.085,g)*.075; return (i==ref?h:-h*.35)+.020*N(u*vec2(2.1,5.5)+.3); }
// Işıksız renk + kabartma eğimi
vec3 inside(vec2 p, out vec2 slope, out float metal){
  vec2 b = p + .010*vec2(sin(uTime*.5+p.y*4.),cos(uTime*.43+p.x*4.));
  int i1,i2; float g; vec2 uv; pattern(b,i1,i2,g,uv);
  float soft = uTex==1 ? .030 : max(.0045,uPx*.05);
  vec3 A=uCol[i1], B=uCol[i2];
  vec3 c = sqrt(mix(B*B,A*A,.5+.5*smoothstep(0.,soft,g)));
  float silk = N(uv*vec2(2.1,5.5)+.3)+.5*N(uv*vec2(4.,13.)+.7), st=smoothstep(.5,1.05,silk);
  float hs0=smoothstep(0.,.085,g); float h0=hs0*.075+.020*N(uv*vec2(2.1,5.5)+.3), e=.018;
  slope = vec2(h0-relief(b+vec2(e,0.),i1), h0-relief(b+vec2(0.,e),i1))/e;
  c = shade(c, .66+.38*hs0+(st-.45)*.42);           // sınırlar çukurda kaldığı için koyu
  c = tone(c, smoothstep(.34,.66,N(uv*vec2(.8,1.5)+.23)));  // aynı rengin gölgeli ve ışık almış tonları
  float vein = (1.-smoothstep(uTex==2?.016:0.,uTex==2?.021:.0075,g))*step(1.5,float(uN)); metal=0.;
  if(uTex==2){
    float leaf=smoothstep(.655,.668,N(uv*vec2(2.2,7.)+.13))*smoothstep(.03,.06,g);
    c = mix(c,c*.35,(1.-smoothstep(.018,.034,g))*step(1.5,float(uN))*.6);
    metal=max(vein,leaf*.9); c=mix(c,vec3(.86,.55,.16),metal);
  } else c = mix(c, mix(vec3(1.),A,.35), vein*(uTex==1?.08:.26));
  if(uTex==1){ float fr=N(p*1.9+.2)*.6+N(p*4.1)*.4; c=mix(c,vec3(.86,.93,1.),.22+.12*smoothstep(.40,.70,fr)); slope*=.35; }
  vec2 s=p*11.; vec2 id=floor(s); float hs=hash(id+uA.xy*9.);
  if(hs>.70){ vec2 d=fract(s)-.5-.55*(vec2(hash(id+3.),hash(id+7.))-.5); float tw=.45+.55*sin(uTime*(.7+hs)+hs*40.); c+=vec3(1.,.97,.9)*tw*smoothstep(.10*fract(hs*17.)+.03,0.,length(d))*.85; }
  if(uPx<.02){ vec2 m=p*38.; vec2 mi=floor(m); float hm=hash(mi*.73+uA.yx*5.); if(hm>.86){ float tw=.5+.5*sin(uTime*(.5+hm)+hm*90.+p.x*6.); c+=mix(c,vec3(1.,.96,.88),.6)*tw*tw*smoothstep(.34,0.,length(fract(m)-.5))*.42; } } // sıvıda asılı ince sim
  return c;
}

void main(){
  vec2 p=v; float r=length(p); vec4 col=vec4(0.); float aa=uPx*1.4;
  float cover = 1.-smoothstep(1.-aa,1.,r);
  float surf = uLevel*2.06-1.03 + uSlosh*(.030*sin(p.x*7.+uTime*7.)+.022*sin(p.x*12.-uTime*9.)) + .10*uSlosh*p.x*sin(uTime*5.);
  if(uLevel>.995) surf=2.;
  if(uLevel<.004) surf=-2.;
  if(r<1.){
    float z=sqrt(1.-r*r); vec3 n=vec3(p,z), L=normalize(vec3(-.52,.60,.61));
    float fres=pow(1.-z,3.2);
    vec3 rf=env(vec3(2.*z*p,2.*z*z-1.)), bk=env(vec3(-p*1.3,-z));      // ön ve arka duvar yansıması
    // Boş kristal: berrak cam, içinde az toz
    vec2 rq=-p*(.55+1.15*pow(r,5.))/(.35+.65*z);                          // cam küre arkasını ters ve kenarda sıkışık gösterir
    vec3 c=cosmos(rq*1.15+vec2(.3,.1)+vec2(sin(uTime*.21),cos(uTime*.17))*.10,uTime);
    c*=1.-.45*smoothstep(.55,.97,r);
    float lg=smoothstep(.30,.88,r)*(1.-.7*smoothstep(.92,1.,r))*smoothstep(.10,1.,dot(normalize(p+1e-4),normalize(vec2(.52,-.80))));
    c+=vec3(.66,.73,.84)*lg*.30+vec3(1.,.88,.70)*pow(lg,5.)*.40;           // karşı kenarda odaklanan ışık
    c+=bk*.10; float a=mix(.86,.97,r);
    if(uGloss>.5&&uFrost<.5&&uPx<.03) c+=vec3(1.,.97,.92)*(stars(p*.9+p*z*.25+uTime*.006,4.5,uTime)+stars(p*1.1-p*z*.2-uTime*.004,9.,uTime+3.)*.7)*(.35+.65*z);
    if(uFrost>0.){ float fr=N(p*1.3)*.55+N(p*3.7)*.45; c=mix(c,mix(vec3(.42,.50,.68),vec3(.82,.89,.98),smoothstep(.40,.66,fr)),uFrost*.7); a=mix(a,.34+.22*r*r,uFrost); }
    // İnce film: sabun köpüğü gibi yön değiştikçe renk değiştiren opal kenar
    vec3 film=.5+.5*cos(6.2832*(1.35*(1.-z)+.10*p.x-.12*p.y+.03*sin(uTime*.5)+vec3(0.,.33,.67))); film=mix(vec3(.80,.84,.90),film,.34);
    // Sıvının üst yüzeyi: hafif yukarıdan görünen elips
    float hw=sqrt(max(1.-surf*surf,.0001)), er=(p.x*p.x)/(hw*hw)+pow((p.y-surf)/(.085*hw),2.);
    float ln=1.-smoothstep(.3,1.7,abs(er-1.)/max(fwidth(er),1e-4));
    ln *= 1.-smoothstep(.09,.14,abs(p.y-surf)); // dolarken çizgi tüm sütuna yayılmasın
    bool lid = uN>0 && surf>-1. && surf<1. && er<1.;
    if(uN>0 && (p.y<surf || lid)){
      // Sıvı, kalın camın içinde daha küçük bir küredir
      vec2 pi=p/.945; float ri=min(length(pi),1.), zi=sqrt(1.-ri*ri);
      vec2 sway=vec2(sin(uTime*.42),.6*cos(uTime*.33))*.075;            // ortası kenardan fazla kayar: dönen küre hissi
      vec2 sl; float me; vec3 raw=inside(min(1.,1./max(length(pi),1e-4))*pi+sway*zi,sl,me);
      vec3 nb=normalize(vec3(pi,zi)+vec3(sl*.62,0.)*zi);
      float nl=dot(nb,L), ns=dot(n,L);
      float lit=mix(-.05,1.10,smoothstep(-.28,.95,nl*.62+ns*.38))*(1.-.66*smoothstep(.60,1.,ri));
      vec3 q=shade(raw,lit);
      // Karşı kenarda toplanan ışık: kürenin içinden geçip gelir
      float ca=smoothstep(.40,.84,ri)*(1.-.8*smoothstep(.90,1.,ri))*smoothstep(.25,1.,dot(normalize(p+1e-4),normalize(vec2(.52,-.80))));
      q=mix(q,raw*1.45+raw*raw*.25,ca*.88);
      // Kıvrımların kendi parlaması: ışık kabartmada kırılır
      vec3 rl=env(reflect(vec3(0.,0.,-1.),nb)); q+=max(rl-.42,0.)*(uTex==1?.05:.17)*zi; q=mix(q,rl*vec3(1.05,.78,.38)*.75+vec3(.86,.55,.16)*(.50+.62*max(nl,0.)),me);
      q+=vec3(1.,.97,.92)*pow(max(ns,0.),5.)*.12;
      q*=1.+uGlow*.35;
      if(lid) q=mix(q,vec3(1.),.20+.10*p.x);
      if(surf<1.) q=mix(q,vec3(1.),ln*.5);
      float wall=smoothstep(.935,.950,r);                                // cam et kalınlığı
      c=mix(q,q*.32+vec3(.10,.11,.13)+raw*.14,wall); a=1.;
    }
    if(uGloss>1.5){ c=vec3(0.); a=0.; } // yalnızca cam katmanı
    if(uGloss>.5){
      float soft=uTex==1?.45:1.;
      vec3 add=max(rf-.42,0.)*mix(.10,.50,smoothstep(.15,.75,p.y-p.x*.35+.25))*soft + rf*fres*.75*soft + mix(vec3(.80,.86,.95),film,.6)*fres*.42 + film*smoothstep(.55,.95,r)*(1.-smoothstep(.95,1.,r))*(uN>0?.05:.17);
      float up=.5+.5*dot(normalize(p+1e-4),vec2(-.5,.86));
      float ring=smoothstep(.925,.95,r)*(1.-smoothstep(.958,.978,r)); add+=vec3(.95,.98,1.)*ring*(.02+.24*up);
      float cr=smoothstep(.80,.88,r)*(1.-smoothstep(.89,.93,r))*smoothstep(.60,.98,dot(normalize(p+1e-4),normalize(vec2(.62,-.78)))); add+=vec3(.9,.95,1.)*cr*.34;
      if(uPx<.02){ float g1=glint(p-vec2(-.30,.63),.20+.03*sin(uTime*1.3))*(.55+.45*sin(uTime*.9)), g2=glint(p-vec2(.60,-.62),.15)*(.5+.5*sin(uTime*1.1+2.)); add+=vec3(1.,.98,.94)*(g1*.8+g2*.6); }
      c=c*a+add*(1.-.35*c*a); a=clamp(max(a,max(add.r,max(add.g,add.b))),0.,1.); c=min(c,vec3(a)); col=vec4(c,a)*cover;
    } else col=vec4(c*a,a)*cover;
  }
  // Döküm ağzı: üstte açılan altın halka
  if(uOpen>.01){
    vec2 q=(p-vec2(0.,.985))/vec2(.23*uOpen,.055*uOpen+.002); float d=length(q);
    float hole=1.-smoothstep(.72,.80,d), rim=smoothstep(.70,.80,d)*(1.-smoothstep(1.,1.12,d));
    col = mix(col, vec4(.03,.03,.10,1.), hole*.85*uOpen);
    vec3 au = mix(vec3(.62,.36,.08),vec3(1.,.90,.55),smoothstep(-1.,1.,-q.x*.6+q.y*.8));
    col = mix(col, vec4(au,1.), rim*uOpen);
  }
  // Dökülen sıvı
  if(uStream.x>=0. && uStream.y>.001){
    float top=uStream.z, bot=max(uStream.w, uLevel>.004?min(surf,1.)-.03:uStream.w);
    float t=(top-p.y);
    float x=p.x + .012*sin(p.y*9.+uTime*11.)*smoothstep(0.,.5,t);
    float w=uStream.y*(1.-.28*smoothstep(0.,.9,t))*(1.+.10*sin(p.y*17.+uTime*22.));
    float in_=step(bot,p.y)*step(p.y,top);
    float b=(1.-smoothstep(w-aa,w,abs(x)))*in_;
    vec3 sc=uCol[int(uStream.x)];
    float hl=1.-smoothstep(0.,w*.35,abs(x+w*.35));
    vec3 s=shade(sc,1.05-.5*smoothstep(.2,1.,x/w)); s=mix(s,vec3(1.),hl*.65);
    float glow=exp(-abs(x)/(w*2.2))*.42*smoothstep(bot-.10,bot+.05,p.y)*(1.-smoothstep(top-.22,top,p.y));
    col.rgb += sc*glow*(1.-b); col.a=max(col.a,glow*.7);
    col = mix(col,vec4(s,1.),b);
    float sp=exp(-dot((p-vec2(0.,bot))/vec2(.22,.06),(p-vec2(0.,bot))/vec2(.22,.06)));
    col.rgb += mix(sc,vec3(1.),.5)*sp*.7; col.a=max(col.a,sp*.7);
  }
  o=col;
}`;

const U = ['uView', 'uNoise', 'uWarp', 'uCol', 'uOff', 'uN', 'uA', 'uC', 'uPlume', 'uStream', 'uLevel', 'uTime', 'uSlosh', 'uOpen', 'uGloss', 'uPx', 'uFrost', 'uGlow', 'uTex'];

export class OrbRenderer {
  constructor(canvas) {
    this.canvas = canvas;
    const gl = this.gl = canvas.getContext('webgl2', { alpha: true, premultipliedAlpha: true, antialias: false, preserveDrawingBuffer: true });
    if (!gl) throw new Error('WebGL2 yok');
    const sh = (t, s) => { const x = gl.createShader(t); gl.shaderSource(x, s); gl.compileShader(x); if (!gl.getShaderParameter(x, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(x)); return x; };
    const P = this.prog = gl.createProgram();
    gl.attachShader(P, sh(gl.VERTEX_SHADER, VS)); gl.attachShader(P, sh(gl.FRAGMENT_SHADER, FS)); gl.linkProgram(P);
    if (!gl.getProgramParameter(P, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(P));
    gl.useProgram(P);
    this.u = Object.fromEntries(U.map(n => [n, gl.getUniformLocation(P, n)]));
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 1, -1, -1, 1, 1, 1]), gl.STATIC_DRAW);
    const a = gl.getAttribLocation(P, 'a'); gl.enableVertexAttribArray(a); gl.vertexAttribPointer(a, 2, gl.FLOAT, false, 0, 0);
    const tex = (unit, wrap) => { const t = gl.createTexture(); gl.activeTexture(gl.TEXTURE0 + unit); gl.bindTexture(gl.TEXTURE_2D, t);
      for (const [k, x] of [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, wrap], [gl.TEXTURE_WRAP_T, wrap]]) gl.texParameteri(gl.TEXTURE_2D, k, x); return t; };
    tex(0, gl.REPEAT); gl.texImage2D(gl.TEXTURE_2D, 0, gl.R16F, NOISE, NOISE, 0, gl.RED, gl.FLOAT, noiseData);
    tex(1, gl.CLAMP_TO_EDGE); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RG16F, GRID, GRID, 0, gl.RG, gl.FLOAT, null);
    gl.uniform1i(this.u.uNoise, 0); gl.uniform1i(this.u.uWarp, 1);
    this.warpKey = null;
  }
  clear() { const gl = this.gl; gl.disable(gl.SCISSOR_TEST); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT); }
  // rect: [x, y, w, h] cihaz pikseli (sol alt köşe); scale: kürenin yarıçapı piksel olarak.
  draw(o, rect, scale, center = [0, 0]) {
    const { gl, u } = this, f = o.field, P = f.p;
    gl.viewport(...rect);
    gl.uniform4f(u.uView, rect[2] / 2 / scale, rect[3] / 2 / scale, center[0], center[1]);
    gl.uniform1f(u.uPx, 1 / scale);
    const key = f, ver = f.version;
    if (this.warpKey !== key || this.warpVer !== ver) {
      gl.activeTexture(gl.TEXTURE1); gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, GRID, GRID, gl.RG, gl.FLOAT, f.warp);
      this.warpKey = key; this.warpVer = ver;
    }
    const cols = new Float32Array(MAX_COLORS * 3); o.colors.forEach((h, i) => cols.set(hexToRgb(h), i * 3));
    gl.uniform3fv(u.uCol, cols); gl.uniform1fv(u.uOff, f.offs); gl.uniform1i(u.uN, o.colors.length);
    gl.uniform4f(u.uA, P.ox, P.oy, P.twist, P.rot); gl.uniform2f(u.uC, P.cx, P.cy);
    const pl = o.plume; gl.uniform3f(u.uPlume, pl ? pl.i : -1, pl ? pl.k : 0, pl ? pl.y : 0);
    const st = o.stream; gl.uniform4f(u.uStream, st ? st.i : -1, st ? st.w : 0, st ? st.top : 0, st ? st.bot : 0);
    gl.uniform1f(u.uLevel, o.level ?? 1); gl.uniform1f(u.uTime, o.time ?? 0); gl.uniform1f(u.uSlosh, o.slosh ?? 0);
    gl.uniform1f(u.uOpen, o.open ?? 0); gl.uniform1f(u.uGloss, o.gloss ?? 1); gl.uniform1f(u.uFrost, o.frost ?? 0);
    gl.uniform1f(u.uGlow, o.glow ?? 0); gl.uniform1i(u.uTex, o.tex ?? 0);
    gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
  }
}

/* Küçük küreler: tek bir paylaşılan GL yüzeyinde çizilip 2B tuvale kopyalanır. */
let shared = null;
const EMPTY = new Field(5), scratch = new Field(1);
let scratchWarp = null;
// Kayıt başına yalnızca 6 ofset saklanır; warp ızgarası ortak bir alanda açılır.
export function orbSpec(rec, small = false) {
  if (!rec || !rec.mix || !rec.mix.length) return { field: EMPTY, colors: [], level: 0, frost: rec?.frost ?? 0 };
  const f = scratch; f.p = params(rec.seed);
  if (scratchWarp !== (rec.warp || null)) { rec.warp ? f.unpack(rec.warp) : f.reset(); scratchWarp = rec.warp || null; }
  if (!rec._o || rec._w !== rec.warp || rec._m !== rec.mix) {
    f.solve(rec.mix.map(m => m.r), { iters: small ? 26 : 45, cold: true, N: small ? 24 : 40 });
    for (const [k, v] of [['_o', f.offs.slice()], ['_w', rec.warp], ['_m', rec.mix]]) Object.defineProperty(rec, k, { value: v, writable: true, enumerable: false, configurable: true });
  }
  f.offs.set(rec._o);
  return { field: f, colors: rec.mix.map(m => m.hex), tex: rec.tex || 0, level: 1 };
}
// Fanus için: tüm küreler tek bir dokuya dizilir, her karede 2B kopyalanır.
export function atlas(recs, cell) {
  if (!shared) shared = new OrbRenderer(document.createElement('canvas'));
  const cols = Math.max(1, Math.floor(2040 / cell)), rows = Math.ceil((recs.length + 1) / cols), s = shared.canvas;
  s.width = cols * cell; s.height = rows * cell; shared.clear();
  recs.forEach((r, i) => shared.draw({ ...orbSpec(r, true), gloss: 0 }, [(i % cols) * cell, s.height - (Math.floor(i / cols) + 1) * cell, cell, cell], cell / 2 * 0.97));
  const k = recs.length; shared.draw({ ...orbSpec(null), gloss: 2 }, [(k % cols) * cell, s.height - (Math.floor(k / cols) + 1) * cell, cell, cell], cell / 2 * 0.97);
  const c = document.createElement('canvas'); c.width = s.width; c.height = s.height; c.getContext('2d').drawImage(s, 0, 0);
  return { canvas: c, cell, at: i => [(i % cols) * cell, Math.floor(i / cols) * cell], gloss: k };
}
export function paintOrb(canvas, rec, cssSize, opt = {}) {
  const dpr = Math.min(3, window.devicePixelRatio || 1), px = Math.round(cssSize * dpr);
  if (canvas.width !== px) { canvas.width = canvas.height = px; }
  canvas.style.width = canvas.style.height = cssSize + 'px';
  if (!shared) shared = new OrbRenderer(document.createElement('canvas'));
  const s = shared.canvas; if (s.width < px || s.height < px) { s.width = s.height = Math.max(px, s.width); }
  shared.clear(); shared.draw({ ...orbSpec(rec, cssSize < 60), ...opt }, [0, 0, px, px], px / 2 * 0.985);
  const c = canvas.getContext('2d'); c.clearRect(0, 0, px, px); c.drawImage(s, 0, s.height - px, px, px, 0, 0, px, px);
  return canvas;
}
