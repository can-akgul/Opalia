// Döküm oturumu: miktarlar, sıvı seviyesi, karıştırma ve adım adım geri alma.
import { Field, MAX_COLORS } from './field.js';

export class PourSession {
  constructor(seed, rec = null) { this.load(seed, rec); }
  load(seed, rec) {
    this.field = new Field(seed, rec?.warp || null); this.seed = seed;
    this.items = (rec?.mix || []).map(m => ({ id: m.id, name: m.name, hex: m.hex, a: m.r * 2.4 }));
    this.level = rec ? 1 : 0; this.full = !!rec;
    this.active = null; this.hold = 0; this.plume = null; this.plumeOn = false; this.slosh = 0;
    this.history = []; this.flow = []; this.dirty = 60; this.stirring = false;
    if (this.items.length) this.field.solve(this.ratios, { iters: 45, cold: true });
  }
  get total() { return this.items.reduce((s, m) => s + m.a, 0); }
  get ratios() { const t = this.total || 1; return this.items.map(m => m.a / t); }
  get empty() { return !this.items.length; }
  get colors() { return this.items.map(m => m.hex); }
  percents() { // toplamı her zaman tam 100
    const raw = this.ratios.map(r => r * 100), out = raw.map(Math.floor); let left = this.items.length ? 100 - out.reduce((a, b) => a + b, 0) : 0;
    raw.map((v, i) => [v - out[i], i]).sort((a, b) => b[0] - a[0]).slice(0, left).forEach(([, i]) => out[i]++);
    return out;
  }
  mark() { this.history.push({ items: this.items.map(m => ({ ...m })), f: this.field.snapshot(), full: this.full }); if (this.history.length > 40) this.history.shift(); }
  undo() { const h = this.history.pop(); if (!h) return false; this.items = h.items; this.field.restore(h.f); this.full = h.full; this.plume = null; this.flow = []; this.slosh = 0.6; this.dirty = 60; return true; }
  clear() { this.mark(); this.items = []; this.field.reset(); this.full = false; this.plume = null; this.dirty = 5; }
  canPour(p) { return this.items.some(m => m.id === p.id && m.hex === p.hex) || this.items.length < MAX_COLORS; }
  begin(p) {
    this.mark();
    let i = this.items.findIndex(m => m.id === p.id && m.hex === p.hex);
    if (i < 0) i = this.items.push({ id: p.id, name: p.name, hex: p.hex, a: 0.0001 }) - 1;
    this.active = i; this.hold = 0; this.plume = { i, k: this.plume?.i === i ? this.plume.k : 0, y: 0 }; this.plumeOn = true;
  }
  end() { this.active = null; this.plumeOn = false; this.slosh = Math.max(this.slosh, 0.8); }
  // Yavaş başlar, basılı tuttukça hızlanır (karar 4B).
  rate() { return 0.2 + 1.0 * Math.min(1, this.hold / 1.9) ** 1.4; }
  stir(x, y, dx, dy) { this.field.push(x, y, dx, dy); this.flow.push({ x, y, dx, dy, t: 1 }); if (this.flow.length > 5) this.flow.shift(); this.dirty = Math.max(this.dirty, 12); }
  setRatios(r) { this.items.forEach((m, i) => { m.a = Math.max(0.0001, r[i]) * 2.4; }); this.dirty = 40; }
  removeAt(i) { this.items.splice(i, 1); this.plume = null; this.dirty = 60; }
  step(dt, time) {
    if (this.active !== null) {
      this.hold += dt; const q = this.rate() * dt; this.items[this.active].a += q;
      const s = Math.min(0.92, this.level * 2.06 - 1.03);
      this.plume.y = Math.max(-0.75, s - 0.35);
      if (this.items.length > 1) { const sway = Math.sin(time * 3.1) * 0.012; this.field.push(sway * 6, Math.max(-0.5, s - 0.45), sway, -Math.min(0.022, 0.006 + q * 0.7), 0.42); }
      this.slosh += (1 - this.slosh) * Math.min(1, dt * 5); this.dirty = Math.max(this.dirty, 30);
    } else this.slosh *= Math.exp(-dt * 1.9);
    if (this.plume) {
      const to = this.plumeOn ? 0.75 : 0; this.plume.k += (to - this.plume.k) * Math.min(1, dt * (this.plumeOn ? 5 : 2.2)); this.dirty = Math.max(this.dirty, 2);
      if (!this.plumeOn && this.plume.k < 0.012) { this.plume = null; this.dirty = 40; }
    }
    // Parmak kalkınca akış kısa süre kendi ataletiyle sürer.
    if (!this.stirring && this.flow.length) {
      for (const f of this.flow) { const k = f.t * dt * 5; this.field.push(f.x, f.y, f.dx * k, f.dy * k, 0.42); f.x += f.dx * k; f.y += f.dy * k; f.t -= dt * 2.4; }
      this.flow = this.flow.filter(f => f.t > 0.05); this.dirty = Math.max(this.dirty, 12);
    }
    const t = this.total, target = this.empty ? 0 : this.full || t > 1.5 ? 1 : 0.10 + 0.90 * (1 - Math.exp(-t * 2));
    this.level += (target - this.level) * Math.min(1, dt * 4.5); if (target === 1 && this.level > 0.985) this.level = 1; if (!target && this.level < 0.01) this.level = 0;
    if (this.dirty > 0 && this.items.length) { this.field.solve(this.ratios, { iters: 6, plume: this.plume, level: Math.max(0.12, this.level) }); this.dirty--; }
  }
  record(date, extra = {}) { const r = this.ratios; return { ...extra, date, seed: this.seed, warp: this.field.pack(), mix: this.items.map((m, i) => ({ id: m.id, name: m.name, hex: m.hex, r: r[i] })) }; }
}
