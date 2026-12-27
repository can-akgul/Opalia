// Günlük kayıtlar, iksirler, seri ve özet hesapları. Görünümden habersizdir.
import { EMOTIONS, themed } from './palette.js';
import { rng, MAX_COLORS } from './field.js';

export const DAYS = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
const DAYL = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];
export const MON = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];
export const MONL = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
export const TEXTURES = [
  { name: 'Parlak Cam', need: 0 }, { name: 'Buzlu Kristal', need: 7 }, { name: 'Sıvı Altın', need: 30 },
];
export const SOUNDS = ['Hafif yağmur', 'Okyanus', 'Gece ormanı', 'Şömine'];

export const key = d => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
export const parse = k => { const [y, m, d] = k.split('-').map(Number); return new Date(y, m - 1, d); };
export const add = (d, n) => new Date(d.getFullYear(), d.getMonth(), d.getDate() + n);
export const dow = d => (d.getDay() + 6) % 7;
export const monday = d => add(d, -dow(d));
export const longDate = d => `${d.getDate()} ${MONL[d.getMonth()]}, ${DAYL[dow(d)]}`;
const hash = s => [...s].reduce((a, c) => Math.imul(a ^ c.charCodeAt(0), 16777619) >>> 0, 2166136261);
export const seedOf = k => hash(k) % 100000 + 1;

export const RACK = 14;
const SAVE = 'opalia-proto-1';

export class Store {
  constructor() {
    this.now = new Date(); this.today = key(this.now);
    this.theme = 'kozmik'; this.lastTex = 0; this.scope = 'yil'; this.sound = true; this.unlock = false;
    this.partner = 'ben'; this.paired = true; this.days = {}; this.potions = [];
    this.person = null; this.stage = 'done'; // ilk açılış: welcome → orb → done. Ad ve yaş cihazdan çıkmaz.
    this.resetPotions();
    if (!this.load()) this.demo();
  }
  /* ---------- iksirler ---------- */
  resetPotions() {
    const customs = this.potions.filter(p => p.custom);
    this.potions = EMOTIONS.map((e, i) => ({ id: e.id, name: e.name, hex: themed(e.hex, this.theme), shape: i % 4, custom: false, edited: false, off: false })).concat(customs);
  }
  // Tema yalnızca elle düzenlenmemiş varsayılan iksirleri değiştirir (karar 12A).
  setTheme(id) {
    this.theme = id;
    for (const p of this.potions) if (!p.custom && !p.edited) p.hex = themed(EMOTIONS.find(e => e.id === p.id).hex, id);
    this.save();
  }
  get shelf() { return this.potions.filter(p => !p.off).slice(0, RACK); } // döküm rafı kaydırılmaz, bu yüzden yeri sınırlıdır
  potion(id) { return this.potions.find(p => p.id === id); }
  addPotion(name, hex) {
    const p = { id: 'ozel-' + Date.now().toString(36), name, hex, shape: this.potions.length % 4, custom: true, edited: false, off: this.shelf.length >= RACK };
    this.potions.push(p); this.save(); return p;
  }
  /* ---------- kayıtlar ---------- */
  get(k) { return this.days[k] || null; }
  put(k, rec) { this.days[k] = rec; this.lastTex = rec.tex || 0; this.save(); }
  remove(k) { delete this.days[k]; this.save(); }
  range(a, b) { const out = []; for (let d = a; d <= b; d = add(d, 1)) { const r = this.days[key(d)]; if (r) out.push(r); } return out; }
  week(d) { const m = monday(d); return this.range(m, add(m, 6)); }
  month(y, m) { return this.range(new Date(y, m, 1), new Date(y, m + 1, 0)); }
  year(y) { return this.range(new Date(y, 0, 1), new Date(y, 11, 31)); }
  all() { return Object.keys(this.days).sort().map(k => this.days[k]); }
  // Özet: her gün eşit ağırlıkta; kürede en baskın 4 duygu yan yana akar.
  summary(recs, seed = 1) {
    if (!recs.length) return null;
    const by = new Map();
    for (const r of recs) for (const m of r.mix) { const x = by.get(m.id) || { id: m.id, name: m.name, hex: m.hex, r: 0 }; x.r += m.r / recs.length; x.hex = m.hex; x.name = m.name; by.set(m.id, x); }
    const list = [...by.values()].sort((a, b) => b.r - a.r), top = list.slice(0, 4), t = top.reduce((a, m) => a + m.r, 0);
    return { seed, tex: 0, count: recs.length, shares: top, rest: 1 - t, mix: top.map(m => ({ ...m, r: m.r / t })) };
  }
  // Seri: haftada bir boş gün affedilir; bugün henüz boşsa seri bozulmaz.
  streak(end = this.now) {
    const first = Object.keys(this.days).sort()[0]; if (!first) return 0;
    let n = 0, used = null;
    for (let d = end; key(d) >= first; d = add(d, -1)) {
      const k = key(d);
      if (this.days[k]) n++;
      else if (k === this.today) continue;
      else { const w = key(monday(d)); if (used === w) break; used = w; }
    }
    return n;
  }
  // Bu haftanın affedilen boş günü duruyor mu?
  pass() { for (let d = monday(this.now); key(d) < this.today; d = add(d, 1)) if (!this.days[key(d)]) return 0; return 1; }
  best() {
    const ks = Object.keys(this.days).sort(); if (!ks.length) return 0;
    let run = 0, best = 0, used = null;
    for (let d = parse(ks[0]); key(d) <= this.today; d = add(d, 1)) {
      if (this.days[key(d)]) best = Math.max(best, ++run);
      else { const w = key(monday(d)); if (used === w) run = 0; used = w; }
    }
    return best;
  }
  texOpen(i) { return this.unlock || this.best() >= TEXTURES[i].need; }
  /* ---------- örnek veri ---------- */
  demo() {
    this.days = {};
    const r = rng(2024), sets = [['nese', 'huzur', 'sevgi', 'umut'], ['odak', 'kaygi', 'yorgun', 'gurur'], ['heyecan', 'nese', 'gurur', 'sevgi'], ['ozlem', 'uzgun', 'yorgun', 'umut'], ['ofke', 'kaygi', 'odak', 'yorgun'], ['huzur', 'odak', 'umut', 'nese']];
    const notes = ['Uzun bir yürüyüş, telefon cepte kaldı.', 'Sunum bitti. Ellerim hâlâ titriyor ama iyi geçti.', 'Annemle iki saat konuştuk.', 'Hiçbir şey yapmadan geçen bir gün. Gerekiyormuş.', 'Eski fotoğraflara baktım.', 'Trafikte çok sinirlendim, akşam geçti.'];
    let set = sets[0], gap = 0, run = 0;
    for (let d = new Date(this.now.getFullYear() - 1, 0, 1), end = add(this.now, -1); d <= end; d = add(d, 1)) {
      if (r() < 0.16) set = sets[Math.floor(r() * sets.length)];
      const ago = Math.round((end - d) / 864e5);
      if (ago > 12) { if (gap > 0) { gap--; continue; } if ((run > 22 && dow(d) < 6) || r() < 0.045) { gap = run > 22 && dow(d) < 6 ? 1 : 0; if (gap) run = 0; continue; } }
      if (ago === 3 || (ago > 12 && ago < 16)) continue;
      run++;
      const n = 1 + Math.floor(r() * 1.4 + r() * 2.2), pool = set.map(id => [r(), id]).sort((a, b) => a[0] - b[0]).map(x => x[1]);
      if (r() < 0.3) pool[0] = EMOTIONS[Math.floor(r() * 12)].id;
      const ids = [...new Set(pool)].slice(0, n), w = ids.map(() => 0.25 + r()), t = w.reduce((a, b) => a + b, 0), k = key(d);
      const rec = { date: k, seed: seedOf(k), tex: 0, mix: ids.map((id, i) => { const p = this.potions.find(p => p.id === id); return { id, name: p.name, hex: themed(EMOTIONS.find(e => e.id === id).hex, 'kozmik'), r: w[i] / t }; }) };
      if (r() < 0.10) rec.tex = 1;
      if (r() < 0.25) rec.note = notes[Math.floor(r() * notes.length)];
      if (r() < 0.2) rec.music = SOUNDS[Math.floor(r() * SOUNDS.length)];
      this.days[k] = rec;
    }
    this.save();
  }
  /* ---------- kalıcılık (yalnızca bu tarayıcı) ---------- */
  save() { try { const { days, potions, theme, lastTex, scope, sound, unlock, partner, paired, person, stage } = this; localStorage.setItem(SAVE, JSON.stringify({ days, potions, theme, lastTex, scope, sound, unlock, partner, paired, person, stage })); } catch { /* depolama yoksa oturumla sınırlı */ } }
  load() { try { const s = JSON.parse(localStorage.getItem(SAVE)); if (!s) return false; Object.assign(this, s); return true; } catch { return false; } }
}
export { MAX_COLORS };
