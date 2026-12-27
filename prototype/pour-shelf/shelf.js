// İki sıralı döküm rafı: üstte iyi gelen, altta zorlayan duygular. Her sıra kendi başına kayar.
// Sürüklerken şişeler salınır; sıvının yüzeyi yatay kalıp çalkalanır.
import { BottleRenderer } from '../js/bottlegl.js';
import { EMOTIONS } from '../js/palette.js';
import { Wood } from './wood.js';

const W = 402, TOP = 536, H = 232, FACE = 23, HALF = [1.02, 1.24];
const UPPER = ['nese', 'heyecan', 'umut', 'sevgi', 'gurur', 'huzur', 'odak'], LOWER = ['yorgun', 'ozlem', 'uzgun', 'kaygi', 'ofke'];
const TINT = [[1, 1, 1], [.50, .50, .60]]; // ceviz ve abanoz
const items = ids => ids.map(id => { const i = EMOTIONS.findIndex(e => e.id === id), img = new Image(); img.src = `labels/${id}.png`; return { ...EMOTIONS[i], shape: i % 4, label: img, angle: 0, spin: 0, lift: 0, up: 0 }; });
const clamp = (v, a, b) => Math.min(b, Math.max(a, v)), mixv = (a, b, t) => a + (b - a) * t;

const gl = new BottleRenderer(), wood = new Wood(), cache = new Map();

function bottle(it, w, slosh, time, d) {
  const px = Math.round(w / 2 / .72 * HALF[0] * 2 * d), py = Math.round(px * HALF[1] / HALF[0]), calm = Math.abs(it.angle) < .004 && slosh < .03, key = `${it.id},${px}`;
  if (calm && cache.has(key)) return cache.get(key);
  if (gl.canvas.width !== px || gl.canvas.height !== py) { gl.canvas.width = px; gl.canvas.height = py; }
  gl.draw({ hex: it.hex, shape: it.shape, angle: calm ? 0 : it.angle, half: HALF, aa: calm ? 3 : 2, slosh: calm ? 0 : slosh, time });
  if (!calm) return gl.canvas;
  const c = document.createElement('canvas'); c.width = px; c.height = py; c.getContext('2d').drawImage(gl.canvas, 0, 0); cache.set(key, c); return c;
}

export class Shelf {
  constructor(phone, { effect = 'sway', bg = 'empty', still = null, dpr = Math.min(3, devicePixelRatio || 1) } = {}) {
    Object.assign(this, { phone, effect, dpr, still, time: still ? 2.3 : 0 });
    phone.style.backgroundImage = `url(bg/${bg}.jpg)`;
    const c = this.canvas = document.createElement('canvas'); c.width = W * dpr; c.height = H * dpr; phone.append(c); this.g = c.getContext('2d');
    this.rows = [UPPER, LOWER].map((ids, i) => ({ items: items(ids), x: 0, v: 0, drag: false, tint: TINT[i], i }));
    this.rows.forEach(r => { r.x = this.start(r); });
    this.touch(); this.ready = Promise.all(this.rows.flatMap(r => r.items.map(i => i.label.decode())));
  }
  get round() { return this.effect === 'round'; }
  get slot() { return this.round ? 74 : 84; }
  width(r) { return r.items.length * this.slot + 24; }
  max(r) { return this.round ? (r.items.length - 1) * this.slot : this.width(r) + 24 - W; }
  start(r) { return this.round ? 2 * this.slot : 0; }
  setEffect(e) { this.effect = e; this.rows.forEach(r => { r.x = this.start(r); r.v = 0; }); }

  /* Parmak: yana gidiyorsa kaydırır, yerinde duruyorsa şişeyi kaldırır. */
  touch() {
    const c = this.canvas; let t = null;
    const at = e => { const b = c.getBoundingClientRect(); return [(e.clientX - b.left) * W / b.width, (e.clientY - b.top) * H / b.height]; };
    c.addEventListener('pointerdown', e => { const [x, y] = at(e), r = this.rows[y < 118 ? 0 : 1]; c.setPointerCapture(e.pointerId); r.v = 0; r.goal = null; t = { r, x, last: x, when: performance.now(), v: 0, mode: '' };
      const it = this.hit(r, x); t.hold = setTimeout(() => { if (t && !t.mode) { t.mode = 'pour'; t.it = it; if (it) it.up = 1; } }, 130); });
    c.addEventListener('pointermove', e => { if (!t || t.mode === 'pour') return; const [x] = at(e), n = performance.now(); if (!t.mode) { if (Math.abs(x - t.x) < 7) return; t.mode = 'drag'; t.r.drag = true; clearTimeout(t.hold); t.last = x; }
      const dx = x - t.last, dt = Math.max(4, n - t.when) / 1000, over = t.r.x < 0 || t.r.x > this.max(t.r); t.r.x -= dx * (over ? .4 : 1); t.v = mixv(t.v, -dx / dt, .4); t.r.v = t.v; t.last = x; t.when = n; });
    const end = () => { if (!t) return; clearTimeout(t.hold); if (t.it) t.it.up = 0; if (t.mode === 'drag') { t.r.drag = false; if (performance.now() - t.when > 80) t.r.v = 0; if (this.round) t.r.goal = clamp(Math.round((t.r.x + t.r.v * .22) / this.slot), 0, t.r.items.length - 1) * this.slot; } else if (!t.mode && this.round) { const i = t.r.items.indexOf(this.hit(t.r, t.x)); if (i >= 0) t.r.goal = i * this.slot; } t = null; };
    c.addEventListener('pointerup', end); c.addEventListener('pointercancel', end);
  }
  hit(r, x) { return r.items.reduce((a, it, i) => { const d = Math.abs(this.place(r, i).x - x); return d < a[0] ? [d, it] : a; }, [44, null])[1]; }

  step(dt) {
    this.time += dt;
    for (const r of this.rows) {
      const max = this.max(r);
      if (!r.drag) {
        if (r.goal != null) { r.v += ((r.goal - r.x) * 130 - r.v * 19) * dt; r.x += r.v * dt; }
        else { r.x += r.v * dt; const edge = r.x < 0 ? 0 : r.x > max ? max : null; if (edge != null) r.v += ((edge - r.x) * 220 - r.v * 26) * dt; else r.v *= Math.exp(-dt * 2.6); if (Math.abs(r.v) < 2) r.v = 0; }
      } else r.v *= Math.exp(-dt * 6);
      const lean = clamp(r.v * .00026, -.23, .23);
      r.items.forEach((it, i) => { // her şişe biraz farklı ağırlıkta
        const k = 120 + (i * 37 % 5) * 16; it.spin += ((lean - it.angle) * k - it.spin * 7.5) * dt; it.angle += it.spin * dt;
        it.lift += (it.up - it.lift) * Math.min(1, dt * 14); it.slosh = Math.min(1, Math.abs(it.spin) * .5 + Math.abs(it.angle) * 2.4);
      });
    }
  }

  /* Şişenin yeri, boyu ve ışığı */
  place(r, i) {
    if (this.round) { const a = (i * this.slot - r.x) / 172, c = Math.cos(clamp(a, -1.5, 1.5)); return { x: W / 2 + 178 * Math.sin(clamp(a, -1.5, 1.5)), a, c, s: mixv(.56, 1, c * c), dim: mixv(.70, 0, c), show: Math.abs(a) < 1.35 }; }
    const x = 24 + (i + .5) * this.slot - r.x, e = clamp((Math.min(x, W - x) + 6) / 62, 0, 1), k = e * e * (3 - 2 * e); return { x, a: 0, c: 1, s: mixv(.86, 1, k), dim: mixv(.42, 0, k), show: x > -50 && x < W + 50 };
  }

  draw() {
    const { g, dpr: d } = this; g.setTransform(d, 0, 0, d, 0, 0); g.clearRect(0, 0, W, H); this.rows.forEach(r => this.row(r));
  }
  row(r) {
    const { g, dpr: d, round } = this, bw = round ? 51 : 54, unit = bw / 2 / .72, top = 1.5 * Math.sin(.2) * unit, ry = 13;
    const faceY = round ? [94, 196][r.i] : [89, 193.5][r.i]; // ön yüzün üst kenarı
    const seat = faceY - top * .38 - 2;
    g.save(); g.shadowColor = 'rgba(0,0,0,.6)'; g.shadowBlur = 8 * d; g.shadowOffsetY = 8 * d;
    if (round) { const h = ry * 2 + FACE, c = wood.round(W, h, 196, ry, FACE, unit, -r.x / 172, r.tint, d); g.drawImage(c, 0, faceY - ry * 2, W, h); }
    else { r.board ||= wood.flat(this.width(r), top + FACE, FACE, unit, r.tint, d); g.drawImage(r.board, 12 - r.x, faceY - top, this.width(r), top + FACE); }
    g.restore();
    const order = r.items.map((it, i) => ({ it, i, p: this.place(r, i) })).filter(o => o.p.show).sort((a, b) => a.p.c - b.p.c);
    for (const { it, p } of order) { // gölge ve renkli ışık
      const y = seat - (round ? ry * (1 - p.c) * 1.05 : 0), w = bw * p.s; g.save(); g.translate(p.x, y + 1); g.scale(1, .2);
      const blob = (color, a, rad) => { const q = g.createRadialGradient(0, 0, 0, 0, 0, rad); q.addColorStop(0, color); q.addColorStop(1, 'transparent'); g.globalAlpha = a * (1 - p.dim * .7) * (1 - it.lift * .6); g.fillStyle = q; g.fillRect(-rad, -rad, rad * 2, rad * 2); };
      blob('#000', .8, w * .62); blob(it.hex, .75, w * .74); g.restore();
    }
    for (const { it, p } of order) {
      const w = bw * p.s, u = w / 2 / .72, y = seat - (round ? ry * (1 - p.c) * 1.05 : 0) - it.lift * 12, img = bottle(it, bw, it.slosh || 0, this.time, d);
      // Devrilme noktası şişenin tabanının kenarıdır, ortası değil.
      const a = it.angle, side = Math.sign(a) * [.30, .36, .46, .30][it.shape] * Math.min(1, Math.abs(a) * 9), bx = side * Math.cos(a) - .95 * Math.sin(a) - side, by = -side * Math.sin(a) - .95 * Math.cos(a) + .95;
      const iw = u * HALF[0] * 2, ih = u * HALF[1] * 2, cx = p.x - bx * u, cy = y - .93 * u + by * u;
      if (p.dim > .01) g.filter = `brightness(${1 - p.dim})`; g.drawImage(img, cx - iw / 2, cy - ih / 2, iw, ih); g.filter = 'none';
    }
    for (const { it, i, p } of order) {
      const lw = it.label.naturalWidth / 3, lh = it.label.naturalHeight / 3, y = faceY + FACE / 2 - (round ? ry * (1 - p.c) : 0); g.save(); g.translate(p.x, y); g.scale((round ? Math.max(.12, p.c) : 1) * mixv(.8, 1, p.s), round ? mixv(.8, 1, p.s) : mixv(.8, 1, p.s));
      g.shadowColor = 'rgba(0,0,0,.65)'; g.shadowBlur = 1.5 * d; g.shadowOffsetY = d; if (p.dim > .01) g.filter = `brightness(${1 - p.dim})`; g.drawImage(it.label, -lw / 2, -lh / 2, lw, lh); g.restore();
    }
    if (!round) for (const [x0, x1] of [[0, 34], [W, W - 34]]) { const q = g.createLinearGradient(x0, 0, x1, 0); q.addColorStop(0, 'rgba(3,3,5,.72)'); q.addColorStop(1, 'rgba(3,3,5,0)'); g.save(); g.globalCompositeOperation = 'source-atop'; g.fillStyle = q; g.fillRect(Math.min(x0, x1), faceY - 86, 34, 112); g.restore(); }
  }
}
