// Ceviz raf. `flat` ios/Opalia/Rendering/Furniture.metal ile aynı tahtadır; `round` döner tablanın ön kenarıdır.
import { ENV } from '../js/light.js';

const VS = `#version 300 es
in vec2 a; out vec2 v; void main(){ v=a; gl_Position=vec4(a,0.,1.); }`;
const FS = `#version 300 es
precision highp float; in vec2 v; out vec4 o;
uniform vec2 uExt; uniform vec3 uBoard, uTint; uniform float uPx, uTurn, uRound, uUnit; uniform vec4 uRim; // merkez y, yarıçap x, y, ön yüz
${ENV}
float hash(vec3 p){ p=fract(p*.3183+.1); p*=17.; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
float ns(vec3 x){ vec3 i=floor(x),f=fract(x); f=f*f*(3.-2.*f); return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z); }
float box(vec3 p,vec3 b,float e){ vec3 q=abs(p)-b+e; return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.)-e; }
vec3 walnut(vec3 p){ vec3 q=vec3(p.x*.55,p.y*3.2,p.z*3.2); float w=ns(q*1.3+3.)*1.6+ns(q*vec3(.6,2.,2.))*.8;
  float l=.5+.5*sin((q.y+q.z*.8+w)*9.), f=ns(vec3(q.x*6.,q.y*26.,q.z*26.)), pore=smoothstep(.70,.86,ns(vec3(q.x*9.,q.y*44.,q.z*44.)));
  return mix(vec3(.115,.060,.034),vec3(.335,.185,.100),l*.62+f*.38)*(1.-pore*.45)*uTint; }
vec3 lit(vec3 p,vec3 n,vec3 rd){ vec3 r=reflect(rd,n),L=normalize(vec3(-.52,.70,.55)),c=walnut(p);
  vec3 col=c*(.30+1.15*max(dot(n,L),0.))+c*vec3(.55,.62,.80)*.25*(.5+.5*n.y), sp=vec3(.12,.05,0.);
  return col+(env(r)+env(r+sp)+env(r-sp))/3.*(.030+.42*pow(1.-max(dot(n,-rd),0.),4.)); }
vec4 flat_(vec2 s){
  float k=.20; vec3 rd=vec3(0.,-sin(k),-cos(k)),up=vec3(0.,cos(k),-sin(k)),ro=vec3(s.x,0.,0.)+up*s.y-rd*5.; float t=2.; bool hit=false;
  for(int i=0;i<90;i++){ float d=box(ro+rd*t,uBoard,.045); if(d<.0008){hit=true;break;} t+=d*.9; if(t>9.)break; }
  if(!hit) return vec4(0.); vec3 p=ro+rd*t; vec2 e=vec2(.0015,-.0015);
  vec3 n=normalize(e.xyy*box(p+e.xyy,uBoard,.045)+e.yyx*box(p+e.yyx,uBoard,.045)+e.yxy*box(p+e.yxy,uBoard,.045)+e.xxx*box(p+e.xxx,uBoard,.045));
  vec3 c=lit(p,n,rd);
  if(n.y>.5) c=c*1.75+vec3(.030,.018,.008)*uTint; else if(n.z>.5) c*=mix(.55,1.05,smoothstep(-uBoard.y,uBoard.y,p.y)); else c+=vec3(.20,.12,.06)*max(n.y,0.)*uTint;
  return vec4(c,1.); }
vec4 round_(vec2 s){ // s: punto, y yukarı
  float x=s.x/uRim.y; if(abs(x)>=1.) return vec4(0.); float c=sqrt(1.-x*x), y=s.y-uRim.x, front=-uRim.z*c, th=asin(x);
  vec3 rd=vec3(0.,-.2,-.98);
  if(y>uRim.z*c||y<front-uRim.w) return vec4(0.);
  if(y>front){ float d=length(vec2(x,y/uRim.z)); vec2 g=vec2(x,-y/uRim.z)*uRim.y/uUnit; float a=uTurn; g=mat2(cos(a),-sin(a),sin(a),cos(a))*g;
    vec3 col=lit(vec3(g.x,.3,g.y*.55),vec3(0.,1.,0.),rd)*1.75+vec3(.030,.018,.008)*uTint; return vec4(col*mix(.30,1.,smoothstep(-.2,1.,-y/uRim.z)),1.); }
  float h=(y-front+uRim.w)/uRim.w; vec3 col=lit(vec3((th-uTurn)*uRim.y/uUnit,(h-.5)*uRim.w/uUnit,.75),normalize(vec3(x,0.,c)),rd)*mix(.55,1.05,h);
  col+=vec3(.20,.12,.06)*uTint*smoothstep(.90,.97,h); return vec4(col*mix(.35,1.,c),1.); }
void main(){ vec4 s=vec4(0.); for(int j=0;j<2;j++) for(int i=0;i<2;i++){ vec2 p=v*uExt+((vec2(i,j)+.5)/2.-.5)*uPx; vec4 c=uRound>.5?round_(p):flat_(p); s+=vec4(min(c.rgb,1.)*c.a,c.a); } o=s/4.; }`;

export class Wood {
  constructor() {
    const c = this.canvas = document.createElement('canvas'), gl = this.gl = c.getContext('webgl2', { alpha: true, premultipliedAlpha: true, antialias: false, preserveDrawingBuffer: true });
    const sh = (t, s) => { const x = gl.createShader(t); gl.shaderSource(x, s); gl.compileShader(x); if (!gl.getShaderParameter(x, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(x)); return x; };
    const P = gl.createProgram(); gl.attachShader(P, sh(gl.VERTEX_SHADER, VS)); gl.attachShader(P, sh(gl.FRAGMENT_SHADER, FS)); gl.linkProgram(P); gl.useProgram(P);
    this.u = n => gl.getUniformLocation(P, n);
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 1, -1, -1, 1, 1, 1]), gl.STATIC_DRAW); gl.enableVertexAttribArray(0); gl.vertexAttribPointer(gl.getAttribLocation(P, 'a'), 2, gl.FLOAT, false, 0, 0);
  }
  #draw(w, h, d, set) { const { gl, canvas: c } = this; c.width = Math.round(w * d); c.height = Math.round(h * d); gl.viewport(0, 0, c.width, c.height); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT); set(gl, this.u); gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4); return c; }
  flat(w, h, face, unit, tint, d) {
    const c = this.#draw(w, h, d, (gl, u) => { gl.uniform1f(u('uRound'), 0); gl.uniform2f(u('uExt'), w / 2 / unit, h / 2 / unit); gl.uniform3f(u('uBoard'), w / 2 / unit, face / unit / Math.cos(.2) / 2, .75); gl.uniform3fv(u('uTint'), tint); gl.uniform1f(u('uPx'), 1 / unit / d); });
    const k = document.createElement('canvas'); k.width = c.width; k.height = c.height; k.getContext('2d').drawImage(c, 0, 0); return k;
  }
  round(w, h, rx, ry, face, unit, turn, tint, d) { return this.#draw(w, h, d, (gl, u) => { gl.uniform1f(u('uRound'), 1); gl.uniform1f(u('uUnit'), unit); gl.uniform1f(u('uTurn'), turn); gl.uniform2f(u('uExt'), w / 2, h / 2); gl.uniform4f(u('uRim'), h / 2 - ry, rx, ry, face); gl.uniform3fv(u('uTint'), tint); gl.uniform1f(u('uPx'), 1 / d); }); }
}
