// 3D Kozmik Fanus: kamera uzayında küre fiziği + derinlik sıralı çizim.
import { atlas } from './orbgl.js';
import { clink, buzz } from './sound.js';

export class Fanus {
  constructor(canvas, onPick) {
    this.c = canvas; this.g = canvas.getContext('2d'); this.onPick = onPick;
    this.zoom = 1; this.w = [0, 0]; this.stars = false; this.sel = -1; this.n = 0; this.ptr = new Map(); this.shakeT = 0; this.mix = 0;
    this.bind();
  }
  load(recs) {
    this.recs = recs; const n = this.n = recs.length; this.sel = -1; this.ringed = null;
    this.dpr = Math.min(2, devicePixelRatio || 1);
    const rb = this.rb = Math.min(0.2, 0.64 / Math.cbrt(Math.max(1, n)));
    this.at = atlas(recs, Math.max(30, Math.min(132, Math.round(rb * 330 * this.dpr))));
    this.p = new Float32Array(n * 3); this.q = new Float32Array(n * 3); this.t = new Float32Array(n * 3); this.a = new Float32Array(n); this.order = Array.from({ length: n }, (_, i) => i);
    for (let i = 0; i < n; i++) {
      const g = i * 2.39996, y = 1 - (i + 0.5) / n * 2, r = Math.sqrt(1 - y * y) * 0.75, k = i * 3;
      this.p[k] = this.q[k] = Math.cos(g) * r; this.p[k + 1] = this.q[k + 1] = y * 0.7; this.p[k + 2] = this.q[k + 2] = Math.sin(g) * r;
      // Takımyıldızı düzeni: günler küre yüzeyinde tek bir sarmal boyunca ilerler.
      const turns = Math.max(2, Math.sqrt(n) * 0.62), u = (i + 0.5) / n, yy = 1 - 2 * u, th = u * turns * 6.283, j = 0.80 + 0.14 * Math.sin(i * 12.9898), rr = Math.sqrt(1 - yy * yy) * j;
      this.t[k] = Math.cos(th) * rr; this.t[k + 1] = yy * j; this.t[k + 2] = Math.sin(th) * rr;
      this.a[i] = i;
    }
    for (let i = 0; i < 90 && !this.stars; i++) this.physics();
  }
  rot(dx, dy) {
    const cy = Math.cos(dx), sy = Math.sin(dx), cx = Math.cos(dy), sx = Math.sin(dy);
    for (const A of [this.p, this.q, this.t]) for (let k = 0; k < A.length; k += 3) {
      const x = A[k] * cy + A[k + 2] * sy, z = A[k + 2] * cy - A[k] * sy, y = A[k + 1];
      A[k] = x; A[k + 1] = y * cx - z * sx; A[k + 2] = y * sx + z * cx;
    }
  }
  physics() {
    const { p, q, n, rb } = this, D = rb * 2, wall = 0.97 - rb, G = Math.max(1, Math.floor(2 / D)), cell = v => Math.max(0, Math.min(G - 1, Math.floor((v + 1) / 2 * G)));
    let hit = 0; const sh = this.shakeT > 0 ? 0.020 : 0; if (this.shakeT > 0) this.shakeT--;
    for (let i = 0, k = 0; i < n; i++, k += 3) for (let c = 0; c < 3; c++) {
      const v = Math.max(-0.05, Math.min(0.05, (p[k + c] - q[k + c]) * 0.985)); q[k + c] = p[k + c];
      p[k + c] += v + (c === 1 ? -0.0009 : 0) + (sh ? (Math.random() - 0.5) * sh + (c === 1 ? sh * 0.28 : 0) : 0);
    }
    if (!this.head || this.head.length !== G * G * G) this.head = new Int32Array(G * G * G);
    if (!this.nx || this.nx.length !== n) this.nx = new Int32Array(n);
    for (let it = 0; it < 3; it++) {
      this.head.fill(-1);
      for (let i = 0, k = 0; i < n; i++, k += 3) { const h = cell(p[k]) + G * (cell(p[k + 1]) + G * cell(p[k + 2])); this.nx[i] = this.head[h]; this.head[h] = i; }
      for (let i = 0, k = 0; i < n; i++, k += 3) {
        const X = cell(p[k]), Y = cell(p[k + 1]), Z = cell(p[k + 2]);
        for (let z = Math.max(0, Z - 1); z <= Math.min(G - 1, Z + 1); z++) for (let y = Math.max(0, Y - 1); y <= Math.min(G - 1, Y + 1); y++) for (let x = Math.max(0, X - 1); x <= Math.min(G - 1, X + 1); x++)
          for (let j = this.head[x + G * (y + G * z)]; j >= 0; j = this.nx[j]) {
            if (j <= i) continue; const m = j * 3, dx = p[k] - p[m], dy = p[k + 1] - p[m + 1], dz = p[k + 2] - p[m + 2], d2 = dx * dx + dy * dy + dz * dz;
            if (d2 >= D * D || d2 < 1e-9) continue; const d = Math.sqrt(d2), s = (D - d) / d * 0.5; if (D - d > 0.012) hit++;
            p[k] += dx * s; p[k + 1] += dy * s; p[k + 2] += dz * s; p[m] -= dx * s; p[m + 1] -= dy * s; p[m + 2] -= dz * s;
          }
        const l = Math.hypot(p[k], p[k + 1], p[k + 2]); if (l > wall) { const s = wall / l; p[k] *= s; p[k + 1] *= s; p[k + 2] *= s; for (let c = 0; c < 3; c++) q[k + c] += (p[k + c] - q[k + c]) * 0.12; }
      }
    }
    for (let i = 0, k = 0; i < n; i++, k += 3) this.a[i] -= (p[k] - q[k]) / rb;
    return hit;
  }
  shake() { this.shakeT = 26; buzz(15); }
  frame() {
    if (!this.ptr.size) { this.w[0] *= 0.94; this.w[1] *= 0.94; }
    if (this.stars && !this.ptr.size && Math.abs(this.w[0]) < 0.002) this.w[0] = 0.002;
    if (Math.abs(this.w[0]) + Math.abs(this.w[1]) > 1e-5) this.rot(this.w[0], this.w[1]);
    if (this.ptr.size) this.w = [this.w[0] * 0.5, this.w[1] * 0.5];
    if (this.stars) { for (let k = 0; k < this.p.length; k++) { this.p[k] += (this.t[k] - this.p[k]) * 0.07; this.q[k] = this.p[k]; } }
    else { const h = this.physics(); if (h > 5 && performance.now() - (this.last || 0) > 85) { this.last = performance.now(); clink(Math.min(0.05, 0.008 * h), 1900 + Math.random() * 1900); buzz(4); } }
    this.mix += ((this.stars ? 1 : 0) - this.mix) * 0.08;
    this.draw();
  }
  project(k) { const s = 3.6 / (3.6 - this.p[k + 2]); return [this.cx + this.p[k] * s * this.R, this.cy - this.p[k + 1] * s * this.R, s]; }
  draw() {
    const { c, g, at } = this, W = c.clientWidth, H = c.clientHeight, d = this.dpr; if (!W) return;
    if (c.width !== Math.round(W * d) || c.height !== Math.round(H * d)) { c.width = Math.round(W * d); c.height = Math.round(H * d); }
    g.setTransform(d, 0, 0, d, 0, 0); g.clearRect(0, 0, W, H);
    const base = Math.min(W * 0.46, H * 0.44); this.R = base * this.zoom; this.cx = W / 2; this.cy = H * 0.465; const { cx, cy, R } = this;
    // Altın kaide
    const by = cy + R * 0.94, bw = R * 0.52; let l = g.createLinearGradient(cx - bw, 0, cx + bw, 0); [[0, '#7a4c12'], [0.25, '#ffdf8e'], [0.5, '#c98a2b'], [0.75, '#ffe9b0'], [1, '#6f430e']].forEach(s => l.addColorStop(...s));
    g.fillStyle = 'rgba(0,0,0,.4)'; g.beginPath(); g.ellipse(cx, by + R * 0.17, bw * 1.25, R * 0.07, 0, 0, 7); g.fill();
    g.fillStyle = l; g.beginPath(); g.moveTo(cx - bw * 0.8, by - R * 0.06); g.lineTo(cx - bw, by + R * 0.12); g.quadraticCurveTo(cx, by + R * 0.24, cx + bw, by + R * 0.12); g.lineTo(cx + bw * 0.8, by - R * 0.06); g.fill();
    // Fanusun arkası
    let b = g.createRadialGradient(cx, cy + R * 0.3, R * 0.1, cx, cy, R * 1.04); b.addColorStop(0, 'rgba(120,130,150,.14)'); b.addColorStop(0.8, 'rgba(40,46,60,.22)'); b.addColorStop(1, 'rgba(170,184,210,.24)');
    g.fillStyle = b; g.beginPath(); g.arc(cx, cy, R * 1.03, 0, 7); g.fill();
    this.order.sort((i, j) => this.p[i * 3 + 2] - this.p[j * 3 + 2]);
    if (this.mix > 0.05) {
      g.lineWidth = 1.2; for (let i = 1; i < this.n; i++) {
        if ((new Date(this.recs[i].date) - new Date(this.recs[i - 1].date)) > 1.3 * 864e5) continue;
        const A = this.project(i * 3 - 3), B = this.project(i * 3); g.strokeStyle = `rgba(255,226,160,${(0.10 + 0.55 * (this.p[i * 3 + 2] + 1) / 2) * this.mix})`; g.beginPath(); g.moveTo(A[0], A[1]); g.lineTo(B[0], B[1]); g.stroke();
      }
    }
    const [gx, gy] = at.at(at.gloss), S = at.cell, shrink = 1 - this.mix * (this.n > 90 ? 0.52 : 0.35);
    for (const i of this.order) {
      const [x, y, s] = this.project(i * 3), r = this.rb * s * R * shrink * (i === this.sel ? 1.18 : 1), [ax, ay] = at.at(i), a = this.a[i], deep = 0.62 * (1 - (this.p[i * 3 + 2] + 1) / 2);
      const co = Math.cos(a) * d, si = Math.sin(a) * d; g.setTransform(co, si, -si, co, x * d, y * d); g.drawImage(at.canvas, ax, ay, S, S, -r, -r, r * 2, r * 2);
      g.setTransform(d, 0, 0, d, 0, 0); g.drawImage(at.canvas, gx, gy, S, S, x - r, y - r, r * 2, r * 2);
      if (deep > 0.06) { g.fillStyle = `rgba(8,9,13,${deep})`; g.beginPath(); g.arc(x, y, r * 0.98, 0, 7); g.fill(); }
      if (i === this.sel) { g.strokeStyle = '#ffd97a'; g.lineWidth = 2.5; g.beginPath(); g.arc(x, y, r + 3.5, 0, 7); g.stroke(); g.strokeStyle = 'rgba(255,217,122,.3)'; g.lineWidth = 6; g.beginPath(); g.arc(x, y, r + 6, 0, 7); g.stroke(); }
    }
    // Fanus camı
    b = g.createRadialGradient(cx, cy, R * 0.84, cx, cy, R * 1.03); b.addColorStop(0, 'rgba(214,224,240,0)'); b.addColorStop(0.75, 'rgba(214,224,240,.10)'); b.addColorStop(1, 'rgba(230,240,255,.42)');
    g.fillStyle = b; g.beginPath(); g.arc(cx, cy, R * 1.03, 0, 7); g.fill();
    g.strokeStyle = 'rgba(255,224,150,.75)'; g.lineWidth = 1.6; g.beginPath(); g.arc(cx, cy, R * 1.03, 0, 7); g.stroke();
    g.save(); g.translate(cx - R * 0.46, cy - R * 0.60); g.rotate(-0.66); l = g.createLinearGradient(0, -R * 0.13, 0, R * 0.13); l.addColorStop(0, 'rgba(255,255,255,.55)'); l.addColorStop(1, 'rgba(255,255,255,.02)'); g.fillStyle = l; g.beginPath(); g.ellipse(0, 0, R * 0.34, R * 0.115, 0, 0, 7); g.fill(); g.restore();
  }
  pick(x, y) {
    for (let o = this.order.length - 1; o >= 0; o--) { const i = this.order[o], [px, py, s] = this.project(i * 3); if (Math.hypot(px - x, py - y) < this.rb * s * this.R * 1.1) { this.sel = i; clink(0.08, 2400); buzz(8); this.onPick(this.recs[i]); return; } }
  }
  bind() {
    const c = this.c; let moved = 0, pinch = 0;
    c.addEventListener('pointerdown', e => { c.setPointerCapture(e.pointerId); this.ptr.set(e.pointerId, [e.offsetX, e.offsetY]); moved = 0; pinch = 0; });
    c.addEventListener('pointermove', e => {
      const o = this.ptr.get(e.pointerId); if (!o) return; const dx = e.offsetX - o[0], dy = e.offsetY - o[1]; this.ptr.set(e.pointerId, [e.offsetX, e.offsetY]);
      if (this.ptr.size > 1) { const [a, b] = [...this.ptr.values()], D = Math.hypot(a[0] - b[0], a[1] - b[1]); if (pinch) this.setZoom(this.zoom * D / pinch); pinch = D; moved = 99; return; }
      moved += Math.abs(dx) + Math.abs(dy); this.w = [dx * 0.0075, dy * 0.0075];
    });
    const up = e => { if (this.ptr.delete(e.pointerId) && moved < 8 && e.type === 'pointerup') this.pick(e.offsetX, e.offsetY); };
    c.addEventListener('pointerup', up); c.addEventListener('pointercancel', up);
    c.addEventListener('wheel', e => { e.preventDefault(); this.setZoom(this.zoom * (e.deltaY < 0 ? 1.07 : 0.93)); }, { passive: false });
    c.addEventListener('keydown', e => { const k = { ArrowLeft: [-0.05, 0], ArrowRight: [0.05, 0], ArrowUp: [0, -0.05], ArrowDown: [0, 0.05] }[e.key]; if (k) { e.preventDefault(); this.w = k; } });
  }
  setZoom(z) { this.zoom = Math.max(0.75, Math.min(2.4, z)); }
}
