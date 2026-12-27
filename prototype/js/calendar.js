// Telli kâğıt takvim. Ay değişince yaprak kıvrılıp tellerin üstünden arkaya atılır.
import { DAYS, MONL, key, dow } from './store.js';
import { paintOrb } from './orbgl.js';
import { clink, rustle, buzz } from './sound.js';

const W = 346, STRIPS = 18, FONT = 'ui-rounded,"SF Pro Rounded",Nunito,system-ui,sans-serif';
export class PaperCalendar {
  constructor(host, store, { onDay, onMonth }) {
    Object.assign(this, { host, store, onDay, onMonth }); this.busy = false;
    const H = this.H = Math.max(340, Math.min(430, host.closest('.phone').clientHeight - 436)); // sayfa boş kalan yüksekliği doldurur
    host.innerHTML = `<div class="paper" style="width:${W}px;height:${H}px"><div class="under"></div><div class="under two"></div><canvas class="page next"></canvas><canvas class="page cur"></canvas><div class="fold" aria-hidden="true"></div><div class="hits"></div><div class="rings" aria-hidden="true">${Array.from({ length: 11 }, (_, i) => `<i style="left:${24.5 + i * 28.8}px"></i>`).join('')}</div></div>`;
    this.q = s => host.querySelector(s); this.el = this.q('.paper');
    this.bind();
  }
  show(y, m) { this.y = y; this.m = m; this.paint(this.q('.cur'), y, m); this.hits(); }
  can(dir) { const n = this.store.now, i = (this.y * 12 + this.m) + dir, first = Object.keys(this.store.days).sort()[0] || this.store.today; return i <= n.getFullYear() * 12 + n.getMonth() && i >= +first.slice(0, 4) * 12 + +first.slice(5, 7) - 1; }
  paint(c, y, m) {
    const H = this.H;
    const d = Math.min(3, devicePixelRatio || 1); c.width = W * d; c.height = H * d; const g = c.getContext('2d'); g.scale(d, d);
    const p = g.createLinearGradient(0, 0, 0, H); p.addColorStop(0, '#2a282b'); p.addColorStop(0.75, '#242225'); p.addColorStop(1, '#1e1c1f'); g.fillStyle = p; g.beginPath(); g.roundRect(0, 0, W, H, [16, 16, 24, 24]); g.fill(); g.save(); g.clip();
    for (let i = 0; i < 11; i++) { g.fillStyle = '#0c0b0d'; g.beginPath(); g.roundRect(29 + i * 28.8 - 4, 9, 8, 8, 4); g.fill(); }
    g.textBaseline = 'alphabetic'; g.fillStyle = '#f5f1ea'; g.font = `800 21px ${FONT}`; g.fillText(MONL[m], 20, 53); const w = g.measureText(MONL[m]).width; g.fillStyle = '#a09a96'; g.font = `600 21px ${FONT}`; g.fillText(y, 27 + w, 53);
    g.textAlign = 'center'; g.font = `700 13px ${FONT}`; g.fillStyle = '#a09a96'; const cw = (W - 24) / 7, X = i => 12 + cw * (i + 0.5); DAYS.forEach((t, i) => g.fillText(t, X(i), 86));
    const off = dow(new Date(y, m, 1)), n = new Date(y, m + 1, 0).getDate(), rows = Math.ceil((off + n) / 7), rh = (H - 104) / rows, prev = new Date(y, m, 0).getDate(), S = Math.min(40, rh - 6); this.geom = { off, n, rows, rh, cw };
    for (let i = 0; i < rows * 7; i++) {
      const day = i - off + 1, x = X(i % 7), cy = 96 + rh * (Math.floor(i / 7) + 0.5), k = key(new Date(y, m, day)), inM = day >= 1 && day <= n, r = inM && this.store.get(k), today = k === this.store.today && inM;
      if (r) {
        g.fillStyle = 'rgba(0,0,0,.50)'; g.filter = 'blur(3px)'; g.beginPath(); g.ellipse(x + 1.5, cy + S * 0.46, S * 0.36, S * 0.12, 0, 0, 7); g.fill(); g.filter = 'none';
        g.drawImage(paintOrb(document.createElement('canvas'), r, S), x - S / 2, cy - S / 2 - 1, S, S);
        g.font = `800 11.5px ${FONT}`; const bw = day > 9 ? 20 : 15; g.fillStyle = today ? '#ffcf66' : '#141315'; g.shadowColor = 'rgba(0,0,0,.45)'; g.shadowBlur = 3; g.beginPath(); g.roundRect(x + S * 0.5 - bw * 0.72, cy + S * 0.5 - 13, bw, 15, 7.5); g.fill(); g.shadowBlur = 0; g.fillStyle = today ? '#17181d' : '#f5f1ea'; g.fillText(day, x + S * 0.5 - bw * 0.72 + bw / 2, cy + S * 0.5 - 1.5);
      } else {
        if (today) { g.strokeStyle = '#ffcf66'; g.lineWidth = 2.5; g.beginPath(); g.arc(x, cy, 17, 0, 7); g.stroke(); }
        g.font = `700 15px ${FONT}`; g.fillStyle = !inM ? '#565257' : k > this.store.today ? '#7d787b' : '#e4dfd8'; g.fillText(!inM ? (day < 1 ? prev + day : day - n) : day, x, cy + 5);
      }
    }
    g.restore();
  }
  hits() {
    const { off, n, rh, cw } = this.geom, h = this.q('.hits');
    h.innerHTML = Array.from({ length: n }, (_, d) => { const k = key(new Date(this.y, this.m, d + 1)), i = off + d; return `<button data-k="${k}" aria-label="${d + 1} ${MONL[this.m]}${this.store.get(k) ? ', küre var' : ''}" ${k > this.store.today ? 'disabled' : ''} style="left:${12 + (i % 7) * cw}px;top:${96 + Math.floor(i / 7) * rh}px;width:${cw}px;height:${rh}px"></button>`; }).join('') + `<button class="nav" data-go="-1" aria-label="Önceki ay" style="right:52px" ${this.can(-1) ? '' : 'disabled'}><svg viewBox="0 0 24 24"><path d="m14.500 5-7 7 7 7"/></svg></button><button class="nav" data-go="1" aria-label="Sonraki ay" style="right:10px" ${this.can(1) ? '' : 'disabled'}><svg viewBox="0 0 24 24"><path d="m9.500 5 7 7-7 7"/></svg></button>`;
  }
  // Yaprağı ince şeritlere bölüp her birini bir öncekine menteşeler: kâğıt gibi kıvrılır.
  start(dir) {
    if (this.busy || !this.can(dir)) return false; this.busy = true; this.dir = dir;
    const t = new Date(this.y, this.m + dir, 1), ny = t.getFullYear(), nm = t.getMonth(), cur = this.q('.cur'), next = this.q('.next'); this.to = [ny, nm];
    let sheet; if (dir > 0) { this.paint(next, ny, nm); sheet = cur; } else { next.width = cur.width; next.height = cur.height; next.getContext('2d').drawImage(cur, 0, 0); this.paint(cur, ny, nm); sheet = cur; }
    const f = this.q('.fold'), h = this.H / STRIPS; let p = f; f.innerHTML = ''; this.strips = [];
    for (let i = 0; i < STRIPS; i++) {
      const s = document.createElement('div'), a = document.createElement('canvas'), b = document.createElement('b'), k = sheet.height / STRIPS; s.className = 'strip'; s.style.cssText = `top:${i ? h : 0}px;height:${h}px`; a.width = sheet.width; const o = 1.6 * sheet.height / this.H; a.height = Math.ceil(k + o); a.getContext('2d').drawImage(sheet, 0, i * k, sheet.width, a.height, 0, 0, sheet.width, a.height); a.style.height = b.style.height = a.height / sheet.height * this.H + 'px';
      s.append(a, b); p.append(s); p = s; this.strips.push([s, a, b]);
    }
    cur.style.visibility = 'hidden'; this.q('.hits').innerHTML = ''; rustle(); return true;
  }
  // t: 0 yaprak önde, 1 yaprak arkada
  set(t) {
    const e = t, lift = 192 * e, bend = Math.sin(Math.PI * Math.min(1, e * 1.02)) * 150; let sum = 0;
    this.strips.forEach(([s, a, b], i) => { const w = i === 0 ? 0 : 1 / (STRIPS - 1), ang = i === 0 ? lift - bend * 0.80 : bend * w * (0.5 + i / STRIPS); sum += ang; s.style.transform = `rotateX(${ang}deg)`; const l = Math.cos((sum - 25) * Math.PI / 180); a.style.filter = `brightness(${(0.80 + 0.20 * Math.max(0, l)).toFixed(3)})`; b.style.background = `rgb(${[2, 0, 3].map(v => Math.round(34 + v + 22 * Math.max(0, -l))).join()})`; });
    this.el.classList.toggle('behind', lift > 172); this.q('.next').style.filter = `brightness(${0.78 + 0.22 * Math.min(1, e * 1.6)})`; this.t = t;
  }
  finish(done) {
    const cur = this.q('.cur'); const [y, m] = done ? this.to : [this.y, this.m]; this.q('.fold').innerHTML = ''; this.el.classList.remove('behind'); this.q('.next').style.filter = ''; cur.style.visibility = ''; this.busy = false; this.strips = null;
    this.show(y, m); if (done) { clink(0.03, 3200); buzz(8); this.onMonth(y, m); }
  }
  run(from, to, ms, done) { const t0 = performance.now(), calm = matchMedia('(prefers-reduced-motion: reduce)').matches; const f = now => { if (!this.host.isConnected || !this.strips) return; const k = calm ? 1 : Math.min(1, (now - t0) / ms), e = k < 0.5 ? 2 * k * k : 1 - (-2 * k + 2) ** 2 / 2; this.set(from + (to - from) * e); k < 1 ? requestAnimationFrame(f) : this.finish(done); }; requestAnimationFrame(f); }
  go(dir) { if (!this.start(dir)) return; const a = dir > 0 ? 0 : 1; this.set(a); this.run(a, 1 - a, 780, true); }
  bind() {
    let d = null; const el = this.el;
    el.addEventListener('pointerdown', e => { if (this.busy) return; d = { x: e.clientX, y: e.clientY, on: false }; });
    addEventListener('pointermove', e => {
      if (!d || !el.isConnected) return; const dy = e.clientY - d.y, dx = e.clientX - d.x;
      if (!d.on) { if (Math.abs(dy) < 10 || Math.abs(dy) < Math.abs(dx)) return; d.dir = dy < 0 ? 1 : -1; if (!this.start(d.dir)) { d = null; return; } d.on = true; }
      const k = Math.max(0, Math.min(1, Math.abs(dy) / 260 * (Math.sign(-dy) === d.dir ? 1 : 0))); this.set(d.dir > 0 ? k : 1 - k); d.k = k;
    });
    const up = () => { if (d?.on && this.strips) { const ok = d.k > 0.22, a = this.t, b = ok === (d.dir > 0) ? 1 : 0; this.run(a, b, 420, ok); this.dragged = performance.now(); } d = null; };
    addEventListener('pointerup', up); addEventListener('pointercancel', up);
    el.addEventListener('click', e => { if (performance.now() - (this.dragged || 0) < 250) return; const b = e.target.closest('button'); if (!b) return; if (b.dataset.go) this.go(+b.dataset.go); else this.onDay(b.dataset.k); });
  }
}
