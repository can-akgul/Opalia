import { paintSky } from './sky.js';
import { EMOTIONS, THEMES, themed, hexToLch, lchToHex, legible, distance } from './palette.js';
import { OrbRenderer, paintOrb } from './orbgl.js';
import { BottleRenderer, paintBottle } from './bottlegl.js';
import { PaperCalendar } from './calendar.js';
import { Store, DAYS, MON, MONL, TEXTURES, SOUNDS, RACK, key, parse, add, monday, longDate, seedOf, MAX_COLORS } from './store.js';
import { PourSession } from './pour.js';
import { Fanus } from './fanus.js';
import { I } from './icons.js';
import { Onboarding } from './onboarding.js';
import * as snd from './sound.js';

const $ = s => document.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
const store = new Store(), phone = $('#phone');
snd.setSound(store.sound);

const S = { tab: 'home', pouring: false, view: 'takvim', y: store.now.getFullYear(), m: store.now.getMonth(), draft: {} };
let session, saved = false;
const loadToday = () => {
  const r = store.get(store.today); session = new PourSession(seedOf(store.today), r); saved = !!r;
  S.draft = { note: r?.note || '', music: r?.music || '', photo: r?.photo || '', tex: r ? r.tex || 0 : store.texOpen(store.lastTex) ? store.lastTex : 0 };
};
loadToday();

const toast = t => { const e = $('#toast'); e.textContent = t; e.classList.add('on'); clearTimeout(toast.t); toast.t = setTimeout(() => e.classList.remove('on'), 2600); };
// Yüzdeler her yerde aynı yuvarlanır; tam bir kürede toplam hep 100'dür.
const pct = shares => { const raw = shares.map(m => m.r * 100), out = raw.map(Math.floor), left = Math.round(raw.reduce((a, b) => a + b, 0)) - out.reduce((a, b) => a + b, 0); raw.map((v, i) => [v - out[i], i]).sort((a, b) => b[0] - a[0]).slice(0, left).forEach(([, i]) => out[i]++); return out; };
const legend = (shares, rest = 0) => { const p = pct(shares), r = rest > 0.004 ? Math.max(0, 100 - p.reduce((a, b) => a + b, 0)) : 0; return `<div class="legend">${shares.map((m, i) => `<span><i style="--c:${m.hex}"></i>${esc(m.name)} %${p[i]}</span>`).join('')}${r ? `<span><i style="--c:#5d616b"></i>Diğer %${r}</span>` : ''}</div>`; };
// data-orb / data-bot işaretli tuvaller 3B çizimle doldurulur
const jobs = new Map(); let jid = 0;
const orb = (rec, size, cls = '', opt) => { const id = 'j' + (++jid); jobs.set(id, c => paintOrb(c, rec, size, opt)); return `<canvas data-job="${id}" class="${cls}" style="width:${size}px;height:${size}px"></canvas>`; };
const bot = (p, w) => { const id = 'j' + (++jid); jobs.set(id, c => paintBottle(c, p.hex, p.shape, w)); return `<canvas data-job="${id}" style="width:${w}px;height:${w * 1.06 / 0.72}px"></canvas>`; };
const put = (el, html) => { el.innerHTML = html; $$('[data-job]', el).forEach(c => { jobs.get(c.dataset.job)?.(c); jobs.delete(c.dataset.job); }); jobs.clear(); };
const short = () => phone.clientHeight < 760;

/* ================= Anasayfa ================= */
// Üç durum: boş gün (raf görünür), döküm (alt çubuk eylemlere döner), dolu gün (yalnızca küre).
function renderHome() {
  const home = $('#home'), done = saved && !S.pouring, before = stage.offsetTop, d = store.now;
  home.classList.toggle('pouring', S.pouring); home.classList.toggle('done', done); $('#tabs').classList.toggle('off', S.pouring);
  const [a, b] = longDate(d).split(', '); $('#date').innerHTML = `${a}<small>${b}</small>`;
  $('#topright').innerHTML = `${store.paired ? `<button class="pairb" id="pairb" aria-label="Eşleşme">${I.duo}${store.partner === 'o' || store.partner === 'iki' ? '<i class="dotg"></i>' : ''}</button>` : ''}<div class="streak" id="streak" aria-label="Günlük seri">${I.flame}<span>${store.streak()}</span></div>`;
  const m = monday(d);
  put($('#week'), DAYS.map((t, i) => { const k = key(add(m, i)), r = store.get(k); return `<button class="day ${k === store.today ? 'today' : ''}" data-day="${k}" aria-label="${longDate(add(m, i))}" ${k > store.today ? 'disabled' : ''}><span class="slot">${r ? orb(r, 36) : '<i></i>'}</span>${t}</button>`; }).join(''));
  if (!done && !air) renderShelf();
  geo.cy += before - stage.offsetTop; live(true);
}
function renderShelf() {
  const ps = store.shelf, cols = Math.max(4, Math.ceil(ps.length / 2)), w = Math.min(short() ? 42 : 50, Math.floor((phone.clientWidth - 40) / cols) - 6), first = !Object.keys(store.days).length && session.empty && !guide.active;
  put($('#shelf'), [ps.slice(0, cols), ps.slice(cols)].filter(r => r.length).map((r, j) => `<div class="tier" style="grid-template-columns:repeat(${cols},1fr)">${r.map((p, i) => `<button class="pot ${first && !i && !j ? 'hintp' : ''}" data-pot="${p.id}" style="--c:${p.hex}" aria-label="${esc(p.name)} dök">${bot(p, w)}<span>${esc(p.name)}</span></button>`).join('')}</div>`).join(''));
}
let lastTxt = '';
function live(force) {
  const p = session.percents(), it = session.items, on = air?.flow ? session.active : -1, first = !Object.keys(store.days).length && !guide.active, who = store.person?.name;
  const h = !it.length ? `Bugün nasıl hissettin${who ? `, ${esc(who)}` : ''}?${first ? '<small>Bir şişeye basılı tut</small>' : ''}` : `<div class="mixl ${on >= 0 ? 'live' : ''}">${it.map((m, i) => `<span class="${i === on ? 'on' : ''}" style="--c:${m.hex}"><i></i>${esc(m.name)} %${p[i]}</span>`).join('')}</div>`;
  if (h !== lastTxt || force) { lastTxt = h; $('#caption').innerHTML = h; }
  $('#undo').disabled = !session.history.length; $('#save').disabled = session.empty;
}
const enterPour = () => { S.pouring = true; closeSheet(); go('home'); };
const discard = () => { $('#wipe').hidden = true; S.pouring = false; loadToday(); renderHome(); guide.end(); };
const leavePour = () => { if (busy()) return; if (session.history.length) $('#wipe').hidden = false; else discard(); };
function go(tab) {
  S.tab = tab; if (tab !== 'home') S.pouring = false;
  for (const id of ['home', 'lib', 'prof']) $('#' + id).hidden = id !== tab;
  $('#tabs').innerHTML = [['lib', I.shelf, 'Kütüphane'], ['home', I.planet, 'Bugün'], ['prof', I.helmet, 'Profil']].map(([id, ic, t]) => `<button data-tab="${id}" ${id === tab ? 'aria-current="page"' : ''}>${ic}${t}</button>`).join('');
  if (tab === 'home') renderHome(); else { $('#tabs').classList.remove('off'); tab === 'lib' ? renderLib() : renderProf(); }
}

/* ---------- döküm hareketi ---------- */
const stage = $('#stage'), cv = $('#orb'), gl = new OrbRenderer(cv), UNIT = 46, HALF = 1.32, airC = document.createElement('canvas'), airGL = new BottleRenderer(airC);
airC.width = airC.height = Math.round(UNIT * HALF * 2 * Math.min(2, devicePixelRatio || 1)); airC.style.width = airC.style.height = UNIT * HALF * 2 + 'px'; airC.className = 'air';
let geo = { cx: 200, cy: 200, R: 120 }, open = 0, air = null, stream = null, glow = 0, clock = 0;
const mouthY = () => geo.cy - geo.R - 30;
const landAir = () => { airC.remove(); air.btn.classList.remove('up'); snd.clink(); snd.buzz(12); air = null; live(true); };
const busy = () => { if (air?.back) landAir(); return !!air; }; // rafa dönen şişe yeni dokunuşu bekletmez
const homeOf = btn => { const b = btn.querySelector('canvas').getBoundingClientRect(), s = stage.getBoundingClientRect(); return [b.left - s.left + b.width / 2, b.top - s.top + b.height / 2, 0, b.width / 1.44 / UNIT]; };
function press(id, btn) {
  if (busy()) return; const p = store.potion(id);
  if (!session.canPour(p)) { btn.classList.remove('no'); void btn.offsetWidth; btn.classList.add('no'); snd.buzz(30); toast(`Bir kürede en fazla ${MAX_COLORS} renk olur`); return; }
  if (!S.pouring) { S.pouring = true; $('#home').classList.add('pouring'); $('#tabs').classList.add('off'); }
  const pos = homeOf(btn); $('#flying').append(airC);
  air = { p, btn, pos, vel: [0, 0, 0, 0], t: 0, flow: false, up: false, held: 0, slosh: 0.3 }; btn.classList.add('up'); $$('.hintp').forEach(e => e.classList.remove('hintp')); $('#wipe').hidden = true; snd.pop(); snd.buzz(8);
}
const release = () => { if (air) air.up = true; };
function airStep(dt) {
  if (!air) return; const a = air; a.t += dt; const my = mouthY(), arm_ = 0.77 * UNIT;
  const ang = 1.92 + (a.flow ? Math.min(0.26, a.held * 0.16) + Math.sin(clock * 9) * 0.02 : 0);
  // Şişenin ağzı hep döküm halkasının üstünde kalır.
  const to = a.back ? homeOf(a.btn) : [geo.cx - Math.sin(ang) * arm_ - 4, my + Math.cos(ang) * arm_, ang, 1];
  const k = a.back ? 210 : 330, c = a.back ? 17 : 31, n = 3, h = dt / n;
  for (let s = 0; s < n; s++) for (let i = 0; i < 4; i++) { a.vel[i] += ((to[i] - a.pos[i]) * k - a.vel[i] * c) * h; a.pos[i] += a.vel[i] * h; }
  a.slosh += (Math.min(1, Math.abs(a.vel[2]) * 0.14 + 0.18) - a.slosh) * Math.min(1, dt * 7);
  airC.style.transform = `translate(${a.pos[0] - UNIT * HALF}px,${a.pos[1] - UNIT * HALF}px) scale(${a.pos[3]})`;
  airGL.draw({ hex: a.p.hex, shape: a.p.shape, angle: a.pos[2], cork: a.t < 0.05 && !a.back, time: clock, slosh: calm ? 0 : a.slosh, half: [HALF, HALF], aa: (devicePixelRatio || 1) < 3 ? 2 : 1 });
  if (!a.flow && !a.back && a.t > 0.21) { a.flow = true; session.begin(a.p); stream = { i: session.active, w: 0.012, top: 0, bot: 0, end: false, v: 0 }; stream.top = stream.bot = (geo.cy - my) / geo.R - 0.03; snd.startPour(); }
  if (a.flow) {
    a.held += dt; snd.pourTick(session.level); if (Math.floor(a.held * 9) !== a.bz) { a.bz = Math.floor(a.held * 9); snd.buzz(5); }
    if (a.up && a.held > 0.15) { a.flow = false; a.back = true; a.t = 0; const tiny = a.held < 0.25; session.end(); if (stream) stream.end = true; snd.stopPour(); if (tiny) snd.drop(); }
  }
  if (a.back && a.t > 0.42) landAir();
}
function streamStep(dt) {
  if (!stream) return; const s = stream; s.v += dt * 34; if (s.bot > -1.3) s.bot -= (4 + s.v) * dt;
  if (!s.end) { s.w += (0.030 + 0.034 * Math.min(1, session.hold / 1.9) - s.w) * Math.min(1, dt * 9); if (!calm && Math.random() < 0.5) spark(geo.cx + (Math.random() - 0.5) * 12, mouthY() + 8 + Math.random() * 24, session.items[s.i]?.hex || '#fff', 14); }
  else { s.g = (s.g || 3) + dt * 30; s.top -= s.g * dt; if (s.top < Math.min(1, session.level * 2.06 - 1.03)) stream = null; }
}
const row = $('#shelf'); let arm = null;
row.addEventListener('pointerdown', e => { const b = e.target.closest('.pot'); if (!b || busy() || (e.pointerType === 'mouse' && e.button)) return; arm = e.pointerId; press(b.dataset.pot, b); });
const lift = e => { if (arm === null || (e.pointerId !== undefined && e.pointerId !== arm)) return; arm = null; release(); };
addEventListener('pointerup', lift); addEventListener('pointercancel', lift); addEventListener('blur', () => { arm = null; release(); });
row.addEventListener('touchmove', e => e.preventDefault(), { passive: false });
row.addEventListener('keydown', e => { const b = e.target.closest('.pot'); if (b && (e.key === ' ' || e.key === 'Enter')) { e.preventDefault(); if (!e.repeat) press(b.dataset.pot, b); } });
row.addEventListener('keyup', e => { if (e.key === ' ' || e.key === 'Enter') release(); });
phone.addEventListener('contextmenu', e => e.preventDefault());

/* ---------- karıştırma ---------- */
let stir = null, stirred = 0;
const local = e => { const r = cv.getBoundingClientRect(); return [(e.clientX - r.left - geo.cx) / geo.R, -(e.clientY - r.top - geo.cy) / geo.R]; };
cv.addEventListener('pointerdown', e => { if (!S.pouring || session.empty) return; const p = local(e); if (Math.hypot(...p) > 1.05) return; cv.setPointerCapture(e.pointerId); stir = { p, moved: false }; });
cv.addEventListener('pointermove', e => {
  if (!stir) return; const p = local(e), dx = p[0] - stir.p[0], dy = p[1] - stir.p[1]; if (Math.hypot(dx, dy) < 0.012) return;
  if (!stir.moved) { stir.moved = true; session.mark(); session.stirring = true; session.flow = []; }
  const L = Math.hypot(...p); if (L < 1.1) session.stir(stir.p[0], stir.p[1], dx, dy);
  if (!calm && Math.random() < 0.3 && L < 0.95) spark(geo.cx + p[0] * geo.R, geo.cy - p[1] * geo.R, '#ffffff', 10);
  stirred += Math.hypot(dx, dy); stir.d = (stir.d || 0) + Math.hypot(dx, dy); if (stir.d > 0.5) { stir.d = 0; snd.buzz(4); } stir.p = p;
});
const stirEnd = () => { if (!stir) return; stir = null; session.stirring = false; live(true); };
cv.addEventListener('pointerup', stirEnd); cv.addEventListener('pointercancel', stirEnd);
$('#undo').innerHTML = I.undo; $('#leave').innerHTML = I.x;
$('#undo').onclick = () => { if (busy()) return; if (session.undo()) snd.drop(); live(true); };
$('#leave').onclick = leavePour; $('#wipeNo').onclick = () => { $('#wipe').hidden = true; }; $('#wipeYes').onclick = discard;

/* ---------- kare döngüsü ---------- */
let q = Math.min(2, devicePixelRatio || 1), slow = 0, prev = performance.now(), haloC = '';
function frame(t) {
  requestAnimationFrame(frame); const dt = Math.min(0.05, (t - prev) / 1000), raw = t - prev; prev = t; clock += dt; fxStep(dt); guide.frame(dt);
  if (S.tab === 'lib' && S.view === 'fanus' && fan && $('#overlay').hidden) fan.frame();
  if (S.tab !== 'home' || !$('#overlay').hidden) return;
  const W = stage.clientWidth, H = stage.clientHeight; if (!W || !H) return;
  const done = $('#home').classList.contains('done'), panel = !sheet.hidden, half = phone.clientHeight - sheet.offsetHeight - stage.offsetTop;
  const top = done ? 10 : 84, room = (panel && done ? half - 24 : H - 54) - top, R = Math.min(W * 0.31, room / 2), to = { cx: W / 2, cy: done ? top + room / 2 : top + R + Math.max(0, room - 2 * R) * 0.45, R }, e = geo.set ? 1 - Math.exp(-dt * (guide.active ? 5 : 8)) : 1; geo.set = true; // ilk karede doğrudan yerine oturur
  if (guide.asking) { to.R = Math.min(96, phone.clientHeight * 0.11); to.cy = phone.clientHeight * 0.215 - stage.offsetTop + (calm ? 0 : Math.sin(clock * 1.3) * 5); } // sorular sorulurken küre yukarıda süzülür
  for (const k in to) geo[k] += (to[k] - geo[k]) * e;
  open += ((done || guide.asking ? 0 : 1) - open) * e;
  airStep(dt); streamStep(dt); session.step(dt, clock); glow *= Math.exp(-dt * 2.2); if (air || session.stirring) live();
  // Kare süresi uzarsa çözünürlüğü kademeli düşür
  if (raw > 26 && raw < 200) { if (++slow > 25 && q > 1) { q = Math.max(1, q - 0.25); slow = 0; } } else slow = Math.max(0, slow - 0.5);
  const w = Math.round(W * q), h = Math.round(H * q); if (cv.width !== w || cv.height !== h) { cv.width = w; cv.height = h; }
  gl.clear(); gl.draw({ field: session.field, colors: session.colors, level: session.level, tex: S.draft.tex, plume: session.plume, stream, slosh: calm ? 0 : session.slosh, open, time: calm ? 0 : clock, glow }, [0, 0, w, h], geo.R * q, [(W / 2 - geo.cx) / geo.R, (geo.cy - H / 2) / geo.R]);
  const hit = $('#orbhit').style; hit.left = geo.cx - geo.R + 'px'; hit.top = geo.cy - geo.R + 'px'; hit.width = hit.height = geo.R * 2 + 'px'; $('#caption').style.top = done || panel ? geo.cy + geo.R + 26 + 'px' : ''; $('#caption').style.bottom = done || panel ? 'auto' : ''; $('#caption').style.opacity = panel ? 0 : 1;
  const r = session.ratios, c = session.empty ? '#8a94a6' : session.items[r.indexOf(Math.max(...r))].hex, ha = $('#halo'), po = $('#pool'); if (c !== haloC) { haloC = c; ha.style.background = `radial-gradient(closest-side,${c}80,${c}26 55%,transparent)`; po.style.background = `radial-gradient(closest-side,${c},${c}33 60%,transparent)`; }
  ha.style.transform = `translate(${geo.cx - 50}px,${geo.cy - 50}px) scale(${geo.R * 3.6 / 100})`; po.style.transform = `translate(${geo.cx - 50}px,${geo.cy + geo.R * 1.1 - 50}px) scale(${geo.R * 1.3 / 100},${geo.R * 0.16 / 100})`;
}

/* ---------- parıltı katmanı ---------- */
const fx = $('#fx'), fg = fx.getContext('2d'); let sparks = [], flight = null, rings = [], dirtyFx = false;
const at = el => { const a = el.getBoundingClientRect(), b = phone.getBoundingClientRect(); return [a.left - b.left + a.width / 2, a.top - b.top + a.height / 2, a.width]; };
function spark(x, y, c, v = 30, abs = false) { const o = abs ? [0, 0] : [stage.offsetLeft + $('#home').offsetLeft, stage.offsetTop]; const a = Math.random() * 6.28, s = v * (0.4 + Math.random()); sparks.push({ x: x + o[0], y: y + o[1], vx: Math.cos(a) * s, vy: Math.sin(a) * s, c, t: 1, r: 0.8 + Math.random() * 1.7 }); }
function fxStep(dt) {
  if (!sparks.length && !flight && !rings.length) { if (dirtyFx) { fg.clearRect(0, 0, fx.width, fx.height); dirtyFx = false; } return; }
  const d = Math.min(2, devicePixelRatio || 1), W = phone.clientWidth, H = phone.clientHeight; if (fx.width !== W * d || fx.height !== H * d) { fx.width = W * d; fx.height = H * d; } dirtyFx = true;
  fg.setTransform(d, 0, 0, d, 0, 0); fg.clearRect(0, 0, W, H);
  for (const r of rings) { r.t += dt / 0.7; const k = 1 - (1 - r.t) ** 3; fg.strokeStyle = `rgba(255,215,120,${Math.max(0, 1 - r.t)})`; fg.lineWidth = 7 * Math.max(0, 1 - r.t) + 0.5; fg.beginPath(); fg.arc(r.x, r.y, r.r * (1 + k * 0.38), 0, 7); fg.stroke(); } rings = rings.filter(r => r.t < 1);
  if (flight) {
    const f = flight; f.t += dt / f.dur; const t = Math.min(1, f.t), g = t < 0.24 ? 0 : (t - 0.24) / 0.76, e = g * g * (3 - 2 * g), swell = t < 0.24 ? 1 + 0.09 * Math.sin(t / 0.24 * Math.PI) : 1;
    const mx = f.a[0] + (f.b[0] > f.a[0] ? -1 : 1) * 110, my = (f.a[1] + f.b[1]) / 2 - 20, x = (1 - e) ** 2 * f.a[0] + 2 * (1 - e) * e * mx + e * e * f.b[0], y = (1 - e) ** 2 * f.a[1] + 2 * (1 - e) * e * my + e * e * f.b[1], r = (f.a[2] * (1 - e) + f.b[2] * e) * swell;
    if (g > 0 && !calm) for (let i = 0; i < 2; i++) spark(x + (Math.random() - 0.5) * r, y + (Math.random() - 0.5) * r, Math.random() < 0.5 ? '#ffdf8e' : f.c, 22, true);
    fg.drawImage(f.img, x - r / 2, y - r / 2, r, r); if (t >= 1) { flight = null; f.done(); }
  }
  for (const s of sparks) { s.t -= dt * 1.5; s.x += s.vx * dt; s.y += s.vy * dt; s.vy += 26 * dt; if (s.t <= 0) continue; fg.globalAlpha = s.t; fg.fillStyle = s.c; fg.beginPath(); fg.arc(s.x, s.y, s.r * (0.5 + s.t * 0.7), 0, 7); fg.fill(); } fg.globalAlpha = 1; sparks = sparks.filter(s => s.t > 0).slice(-260);
}


/* ---------- ilk açılış ---------- */
const shelfTip = () => { const t = $('#tip'); t.hidden = false; t.innerHTML = '<span>Şişelerin rengi ve adı senin elinde.</span><button id="tipgo">Rafa git</button><button id="tipx">Kapat</button>'; $('#tipgo').onclick = () => { t.hidden = true; S.view = 'iksir'; go('lib'); }; $('#tipx').onclick = () => { t.hidden = true; }; };
const guide = new Onboarding(phone, store, {
  still: calm, tick: () => { snd.drop(); snd.buzz(8); },
  keepOrb(change) { const y = stage.offsetTop; change(); geo.cy += y - stage.offsetTop; }, // üst satırlar gelip giderken küre sıçramaz
  begin() { stirred = 0; S.pouring = true; go('home'); snd.chime(); },
  finish(seen) { renderHome(); if (seen) shelfTip(); },
  glow() { glow = 1; snd.chime(); if (!calm) for (let i = 0; i < 22; i++) spark(geo.cx, geo.cy, '#ffdf8e', 150); },
  state: () => ({ colors: session.items.length, pouring: !!air, stirred, saved: !!store.get(store.today), flying: !!flight, touching: !!air || !!stir }),
  orb: () => ({ x: geo.cx + stage.offsetLeft, y: geo.cy + stage.offsetTop, r: geo.R }),
  bottles: () => $$('.pot').filter(b => !session.items.some(m => m.id === b.dataset.pot)).map(b => { const [x, y] = at(b.querySelector('canvas')); return { x, y: y + 12 }; }),
});

/* ---------- kaydet ---------- */
const extras = () => { const d = S.draft; return { tex: d.tex, ...(d.note && { note: d.note }), ...(d.music && { music: d.music }), ...(d.photo && { photo: d.photo }) }; };
// Panelde yapılan değişiklikler anında kaydedilir.
const keep = () => { if (saved) store.put(store.today, session.record(store.today, extras())); };
function save() {
  if (session.empty || busy()) return; const before = store.streak(), fresh = !Object.keys(store.days).length, rec = session.record(store.today, extras());
  session.full = true; session.history = []; $('#wipe').hidden = true; saved = true; S.pouring = false;
  const img = paintOrb(document.createElement('canvas'), rec, 250), a = [geo.cx, geo.cy + stage.offsetTop, geo.R * 2 / 0.985];
  renderHome(); rings.push({ x: a[0], y: a[1], r: geo.R, t: 0 }); glow = 1; snd.chime(); snd.buzz([10, 40, 18]);
  flight = { t: 0, dur: calm ? 0.05 : 1.25, img, a, b: at($('.day.today .slot')), c: rec.mix[0].hex, done() {
    store.put(store.today, rec); if (S.tab === 'home') { renderHome(); $('.day.today .slot').classList.add('land'); if (store.streak() !== before) $('#streak').classList.add('bump'); } snd.clink(0.14, 1700);
    if (fresh && !guide.active) shelfTip();
    if (store.partner === 'o') { store.partner = 'iki'; toast('Partnerinin küresi açıldı'); } renderLab();
  } };
}

/* ================= Yarım boy kâğıt panel ================= */
const sheet = $('#sheet'); let onClose = null, back = null;
sheet.addEventListener('click', e => { if (e.target.closest('[data-close]')) closeSheet(); });
function openSheet(draw, { mid = false, soft = false, close = null } = {}) { back = document.activeElement; sheet.oninput = sheet.onclick = sheet.onchange = null; sheet.className = 'sheet' + (mid ? ' mid' : ''); $('#veil').className = 'veil' + (soft ? ' soft' : ''); sheet.hidden = $('#veil').hidden = false; onClose = close; draw(); sheet.querySelector('[data-close]')?.focus({ preventScroll: true }); }
function closeSheet() { if (sheet.hidden) return; sheet.hidden = $('#veil').hidden = true; const f = onClose; onClose = null; f?.(); back?.focus?.({ preventScroll: true }); }
$('#veil').onclick = closeSheet;
const X = `<button class="round" data-close aria-label="Kapat">${I.x}</button>`, BIN = `<button class="round danger" id="del" aria-label="Küreyi sil">${I.trash}</button>`;
const feel = mix => { const p = pct(mix); return `<div class="feel">${mix.map((m, i) => `<span style="--c:${m.hex}"><i></i>${esc(m.name)} %${p[i]}</span>`).join('')}</div>`; };
const refreshAll = () => { if (S.tab === 'home') renderHome(); else if (S.tab === 'lib') renderLib(); else renderProf(); };

function openToday() {
  const D = S.draft, home = S.tab === 'home', rec = () => store.get(store.today); let part = '';
  const draw = () => {
    const r = rec(), body = {
      '': () => `<div class="shead"><h3>${longDate(store.now)}</h3>${BIN}${X}</div>${feel(r.mix)}<textarea id="note" maxlength="600" placeholder="Bugün neler oldu?" aria-label="Günün notu">${esc(D.note)}</textarea><div class="tiles"><button class="tile" id="more">${I.drop}Döküm</button><button class="tile" data-part="tex">${I.gem}Doku</button><button class="tile ${D.music ? 'on' : ''}" data-part="mus">${I.music}Müzik</button><button class="tile" id="pho">${D.photo ? `<img src="${D.photo}" alt=""><span>Kaldır</span>` : `${I.photo}Fotoğraf`}</button></div><input type="file" id="file" accept="image/*" hidden>`,
      tex: () => `<button class="back" data-part="">${I.l}Doku</button><div class="texs">${TEXTURES.map((t, i) => `<button class="tex" data-tex="${i}" aria-pressed="${D.tex === i}" ${store.texOpen(i) ? '' : 'disabled'}>${orb({ ...r, tex: i }, 88)}${t.name}<small>${store.texOpen(i) ? '&nbsp;' : `${t.need} gün seri`}</small></button>`).join('')}</div>`,
      mus: () => `<button class="back" data-part="">${I.l}Müzik</button><div class="chips">${SOUNDS.map(s => `<button class="chip" data-snd="${s}" aria-pressed="${D.music === s}">${s}</button>`).join('')}</div><input type="url" id="link" placeholder="ya da şarkı bağlantısı yapıştır" aria-label="Şarkı bağlantısı" style="margin-top:12px" value="${D.music && !SOUNDS.includes(D.music) ? esc(D.music) : ''}">`,
      del: () => `<div class="ask"><h3>Bugünün küresi silinsin mi?</h3><p>Not, müzik ve fotoğraf da silinir. Gün bitmeden yeni bir küre dökebilirsin.</p><div class="two"><button class="ghost" data-part="">Vazgeç</button><button class="ghost red" id="yes">Sil</button></div></div>`,
    }[part]();
    put(sheet, `${home ? '' : `<div class="hero">${orb(r, 136)}</div>`}<div class="inner">${!home && !part ? `<div class="ttl"><h3>${longDate(store.now)}</h3></div>` : ''}${body}</div>`);
  };
  openSheet(draw, { soft: home, close: () => { if (flight) return; refreshAll(); } });
  sheet.oninput = e => { if (e.target.id === 'note') D.note = e.target.value; if (e.target.id === 'link') D.music = e.target.value.trim(); keep(); };
  sheet.onclick = e => {
    const b = e.target.closest('button'); if (!b) return;
    if (b.dataset.part !== undefined) { part = b.dataset.part; draw(); } else if (b.id === 'del') { part = 'del'; draw(); }
    else if (b.dataset.tex) { D.tex = +b.dataset.tex; snd.clink(0.07); keep(); draw(); } else if (b.dataset.snd) { D.music = D.music === b.dataset.snd ? '' : b.dataset.snd; keep(); draw(); }
    else if (b.id === 'pho') { if (D.photo) { D.photo = ''; keep(); draw(); } else $('#file').click(); } else if (b.id === 'more') enterPour();
    else if (b.id === 'yes') { store.remove(store.today); loadToday(); if (store.partner === 'iki') store.partner = 'o'; closeSheet(); toast('Bugünün küresi silindi'); }
  };
  sheet.onchange = e => { if (e.target.id !== 'file' || !e.target.files[0]) return; const im = new Image(), url = URL.createObjectURL(e.target.files[0]); im.onload = () => { const k = Math.min(1, 720 / Math.max(im.width, im.height)), c = document.createElement('canvas'); c.width = im.width * k; c.height = im.height * k; c.getContext('2d').drawImage(im, 0, 0, c.width, c.height); D.photo = c.toDataURL('image/jpeg', 0.8); URL.revokeObjectURL(url); keep(); draw(); }; im.onerror = () => toast('Bu görsel açılamadı'); im.src = url; };
}
function openPast(k) {
  const r = store.get(k), d = longDate(parse(k)); if (!r) return; let ask = false;
  const draw = () => put(sheet, `<div class="hero">${orb(r, 136)}</div><div class="inner"><div class="shead">${ask ? '<span></span>' : BIN}${X}</div>${ask ? `<div class="ask"><h3>Bu küre silinsin mi?</h3><p>${d} yeniden doldurulamaz.</p><div class="two"><button class="ghost" id="no">Vazgeç</button><button class="ghost red" id="yes">Kalıcı olarak sil</button></div></div>` : `<div class="ttl"><h3>${d}</h3><small>${I.lock}Salt okunur</small></div>${feel(r.mix)}${r.note ? `<p class="note">${esc(r.note)}</p>` : ''}${r.music ? `<p class="muz">${I.music}${esc(r.music)}</p>` : ''}${r.photo ? `<img class="photo" src="${r.photo}" alt="Günün fotoğrafı">` : ''}`}</div>`);
  openSheet(draw); sheet.onclick = e => { const b = e.target.closest('button'); if (!b) return; if (b.id === 'del' || b.id === 'no') { ask = b.id === 'del'; draw(); } if (b.id === 'yes') { store.remove(k); closeSheet(); refreshAll(); toast('Kayıt silindi'); } };
}
const openDay = k => { if (k > store.today) return; if (k < store.today) return store.get(k) ? openPast(k) : toast('Bu gün sessiz geçmiş'); if (saved) openToday(); else if (S.tab !== 'home') go('home'); };

/* ================= Kütüphane ================= */
let fan = null, cal = null;
const nowY = store.now.getFullYear(), nowM = store.now.getMonth(), sid = s => [...s].reduce((a, c) => a * 31 + c.charCodeAt(0) >>> 0, 7) % 9999;
const seg = (name, val, opts) => `<div class="seg">${opts.map(([v, t]) => `<button data-${name}="${v}" aria-pressed="${v === val}">${t}</button>`).join('')}</div>`;
function renderLib() {
  const el = $('#lib'), top = el.scrollTop, V = S.view, headH = `<header class="top"><h2>Kütüphane</h2></header>${seg('view', V, [['takvim', 'Takvim'], ['fanus', 'Fanus'], ['iksir', 'İksirler']])}`; fan = cal = null; el.style.overflowY = V === 'fanus' ? 'hidden' : 'auto';
  if (V === 'takvim') { put(el, `${headH}<div class="desk" id="desk"></div><div class="sums" id="sums"></div>`); cal = new PaperCalendar($('#desk'), store, { onDay: openDay, onMonth: (y, m) => { S.y = y; S.m = m; renderSums(); } }); cal.show(S.y, S.m); renderSums(); }
  else if (V === 'fanus') renderFanus(el, headH); else { renderRack(el, headH); el.scrollTop = top; }
}
const sums = [];
function renderSums() {
  const w = S.y === nowY && S.m === nowM ? monday(store.now) : monday(new Date(S.y, S.m + 1, 0)), e = add(w, 6), A = store.week(w), B = store.month(S.y, S.m);
  sums[0] = { title: 'Haftanın Küresi', period: `${w.getDate()} ${MON[w.getMonth()]} – ${e.getDate()} ${MON[e.getMonth()]}`, recs: A, s: store.summary(A, sid(key(w))) }; sums[1] = { title: 'Ayın Küresi', period: `${MONL[S.m]} ${S.y}`, recs: B, s: store.summary(B, sid(`${S.y}-${S.m}`)) };
  put($('#sums'), sums.map((c, i) => `<button data-sum="${i}" aria-label="${c.title}" ${c.s ? '' : 'disabled'}>${orb(c.s, 76)}<span>${i ? 'Ayın' : 'Haftanın'}<br>Küresi<small>${c.recs.length} gün</small></span></button>`).join(''));
}
function renderFanus(el, headH) {
  const sc = store.scope, all = sc === 'hepsi', yr = sc === 'yil', firstY = Math.min(nowY, ...Object.keys(store.days).map(k => +k.slice(0, 4))), recs = all ? store.all() : yr ? store.year(S.y) : store.month(S.y, S.m);
  const end = yr ? S.y >= nowY : S.y === nowY && S.m >= nowM, start = yr ? S.y <= firstY : S.y === firstY && S.m === 0;
  put(el, `${headH}<div class="fbar">${seg('scope', sc, [['ay', 'Ay'], ['yil', 'Yıl'], ['hepsi', 'Tümü']])}${all ? `<b class="sub">${recs.length} küre</b>` : `<div class="period"><button data-step="-1" aria-label="Önceki" ${start ? 'disabled' : ''}>${I.l}</button><b>${yr ? S.y : `${MON[S.m]} ${S.y}`}</b><button data-step="1" aria-label="Sonraki" ${end ? 'disabled' : ''}>${I.r}</button></div>`}</div><div class="fan"><canvas id="fan" tabindex="0" aria-label="3D küre fanusu. Ok tuşlarıyla döndür."></canvas></div><div class="fctl"><button class="round" data-z="-1" aria-label="Uzaklaş">−</button><button class="round" data-z="1" aria-label="Yakınlaş">+</button><button class="chip" id="shake">${I.shake}Karıştır</button><button class="chip" id="stars" aria-pressed="false">${I.stars}Takımyıldızı</button></div><div class="pick none" id="pick">${recs.length ? 'Bir küreye dokun, o günü gör' : 'İlk küreni döktüğünde evrenin dolmaya başlayacak'}</div>`);
  fan = new Fanus($('#fan'), r => { const p = $('#pick'); p.className = 'pick'; put(p, `${orb(r, 54)}<div><h3>${longDate(parse(r.date))}</h3>${legend(r.mix.slice(0, 2))}</div><button data-day="${r.date}">Aç</button>`); }); fan.load(recs);
}
function renderRack(el, headH) {
  const ps = store.potions, w = 66, rows = []; for (let i = 0; i <= ps.length; i += 4) rows.push(ps.slice(i, i + 4)); const fresh = !rows.at(-1).length; if (fresh) rows.pop();
  const last = rows.length - 1;
  put(el, `${headH}<div class="cab">${rows.map((r, j) => `<div class="tier" style="grid-template-columns:repeat(4,1fr);min-height:142px">${r.map(p => `<button class="pot ${p.off ? 'off' : ''}" data-p="${p.id}" style="--c:${p.hex}" aria-label="${esc(p.name)} iksirini düzenle">${bot(p, w)}<span>${esc(p.name)}</span></button>`).join('')}${j === last && r.length < 4 ? '<button class="addp" data-p="yeni"><i>+</i>Yeni iksir</button>' : ''}</div>`).join('')}${fresh ? '<button class="addrow" data-p="yeni"><i>+</i>Yeni iksir</button>' : ''}</div>
<div class="libh"><h3>Hazır paletler</h3><button id="reset">Varsayılana dön</button></div><div class="cab">${THEMES.map(t => `<button class="pal" data-theme="${t.id}" aria-pressed="${store.theme === t.id}"><div>${EMOTIONS.map(e => `<u style="--c:${themed(e.hex, t.id)}"></u>`).join('')}</div><span>${t.name}</span></button>`).join('')}</div><p class="fine">Palet, elle düzenlediğin ve kendi eklediğin iksirlere dokunmaz. Geçmiş küreler değişmez.</p>`);
}
$('#lib').addEventListener('click', e => {
  const b = e.target.closest('button'); if (!b || b.closest('.paper')) return; const d = b.dataset;
  if (d.view) { S.view = d.view; $('#lib').scrollTop = 0; renderLib(); } else if (d.sum) merge(sums[+d.sum]); else if (d.day) openDay(d.day);
  else if (d.scope) { store.scope = d.scope; store.save(); renderLib(); } else if (d.step) { if (store.scope === 'yil') S.y += +d.step; else { const x = new Date(S.y, S.m + +d.step, 1); S.y = x.getFullYear(); S.m = x.getMonth(); } if (S.y === nowY && S.m > nowM) S.m = nowM; renderLib(); }
  else if (d.z) fan.setZoom(fan.zoom * (d.z > 0 ? 1.2 : 0.83)); else if (b.id === 'shake') { if (fan.stars) toggleStars(); fan.shake(); } else if (b.id === 'stars') toggleStars();
  else if (d.p) openPotion(d.p === 'yeni' ? null : d.p); else if (d.theme) { store.setTheme(d.theme); snd.clink(0.07); renderLib(); } else if (b.id === 'reset') { store.resetPotions(); store.save(); renderLib(); toast('Varsayılan iksirler geri geldi'); }
});
const toggleStars = () => { fan.stars = !fan.stars; $('#stars').setAttribute('aria-pressed', fan.stars); };

/* ---------- iksir düzenleme: tek renk diski, kaydırıcı yok ---------- */
const TONES = [['Koyu', 0.62], ['Orta', 0.74], ['Açık', 0.86]];
function openPotion(id) {
  const p = id && store.potion(id), base = p && EMOTIONS.find(e => e.id === p.id), [L, C, H] = hexToLch(p ? p.hex : '#5FE0C0'), ed = { name: p ? p.name : '', h: H, c: Math.min(1, C / 0.25), l: L, touched: false };
  const hex = () => (p && !ed.touched ? p.hex : legible(lchToHex([ed.l, 0.03 + ed.c * 0.23, ed.h]))), shape = p ? p.shape : store.potions.length % 4;
  let raf = 0; const show = () => {
    const c = hex(), a = ed.h * Math.PI / 180, k = $('#knob'); k.style.left = 89 + Math.cos(a) * ed.c * 76 + 'px'; k.style.top = 89 + Math.sin(a) * ed.c * 76 + 'px'; k.style.setProperty('--c', c); cancelAnimationFrame(raf); raf = requestAnimationFrame(() => { const n = $('#pbot'); if (n) paintBottle(n, c, shape, 92); });
    $$('[data-tone]', sheet).forEach(b => b.setAttribute('aria-pressed', TONES.reduce((x, t, i) => Math.abs(t[1] - ed.l) < Math.abs(TONES[x][1] - ed.l) ? i : x, 0) === +b.dataset.tone));
    const near = store.shelf.filter(x => x.id !== id).map(x => [distance(x.hex, c), x]).sort((x, y) => x[0] - y[0])[0], w = $('#why'), close = near && near[0] < 0.07; w.classList.toggle('warn', !!close); w.textContent = close ? `${near[1].name} iksirine çok benziyor, kürede karışabilir.` : base ? base.why : 'Diskte parmağını gezdir, rengini bul.';
  };
  const disc = () => { const c = $('#disc canvas'), g = c.getContext('2d'); for (let r = 178; r > 0; r -= 8) for (let a = 0; a < 360; a += 4) { g.beginPath(); g.moveTo(178, 178); g.arc(178, 178, r, (a - 0.6) * Math.PI / 180, (a + 4.6) * Math.PI / 180); g.fillStyle = lchToHex([ed.l, 0.03 + r / 178 * 0.23, a]); g.fill(); } };
  openSheet(() => { put(sheet, `<div class="inner"><div class="shead"><h3>${p ? 'İksiri düzenle' : 'Yeni iksir'}</h3>${X}</div><input type="text" id="pname" maxlength="14" placeholder="Duygunun adı, ör. Tatlı Telaş" value="${esc(ed.name)}" aria-label="Duygunun adı"><div class="edit"><div class="night"><canvas id="pbot"></canvas></div><div class="disc" id="disc" tabindex="0" role="application" aria-label="Renk diski. Ok tuşlarıyla ton ve doygunluk değişir."><canvas width="356" height="356"></canvas><span class="knob" id="knob"></span></div></div><div class="chips">${TONES.map((t, i) => `<button class="chip" data-tone="${i}">${t[0]}</button>`).join('')}</div><p class="why" id="why"></p><div class="erow">${p ? `<button class="ghost" id="arch">${p.off ? 'Rafa koy' : 'Kaldır'}</button>` : ''}<button class="gold" id="psave">${p ? 'Kaydet' : 'Rafa ekle'}</button></div></div>`); disc(); show(); }, { mid: true });
  const d = $('#disc'); let drag = false; const pickC = e => { const r = d.getBoundingClientRect(), x = e.clientX - r.left - r.width / 2, y = e.clientY - r.top - r.height / 2; ed.h = (Math.atan2(y, x) * 180 / Math.PI + 360) % 360; ed.c = Math.min(1, Math.hypot(x, y) / 76); ed.touched = true; show(); };
  d.addEventListener('pointerdown', e => { drag = true; d.setPointerCapture(e.pointerId); pickC(e); }); d.addEventListener('pointermove', e => { if (drag) pickC(e); }); for (const n of ['pointerup', 'pointercancel']) d.addEventListener(n, () => { drag = false; });
  d.addEventListener('keydown', e => { const k = { ArrowRight: [5, 0], ArrowLeft: [-5, 0], ArrowUp: [0, 0.06], ArrowDown: [0, -0.06] }[e.key]; if (!k) return; e.preventDefault(); ed.h = (ed.h + k[0] + 360) % 360; ed.c = Math.max(0, Math.min(1, ed.c + k[1])); ed.touched = true; show(); });
  sheet.oninput = e => { if (e.target.id === 'pname') ed.name = e.target.value; };
  sheet.onclick = e => {
    const b = e.target.closest('button'); if (!b) return;
    if (b.dataset.tone) { ed.l = TONES[+b.dataset.tone][1]; ed.touched = true; disc(); show(); }
    else if (b.id === 'arch') { if (!p.off && store.shelf.length < 3) return toast('Rafta en az iki iksir kalmalı'); if (p.off && store.shelf.length >= RACK) return toast(`Döküm rafı dolu (${RACK}). Önce birini kaldır.`); p.off = !p.off; store.save(); closeSheet(); renderLib(); toast(p.off ? `${p.name} döküm rafından kalktı` : `${p.name} döküm rafında`); }
    else if (b.id === 'psave') { const n = ed.name.trim(); if (!n) { $('#pname').focus(); return toast('Önce duyguna bir ad ver'); } if (p) { if (!p.custom && (p.name !== n || ed.touched)) p.edited = true; p.name = n; p.hex = hex(); store.save(); toast('Kaydedildi'); } else { const x = store.addPotion(n, hex()); toast(x.off ? `${n} eklendi. Döküm rafı dolu, yer açınca görünür.` : `${n} rafa eklendi`); } closeSheet(); renderLib(); }
  };
}

/* ---------- birleşme ve paylaşım ---------- */
const ov = $('#overlay'); const shut = () => { ov.hidden = true; ov.innerHTML = ''; };
function merge(c) {
  if (!c?.s) return; ov.hidden = false; ov.innerHTML = `<button class="round x" data-x aria-label="Kapat">${I.x}</button><canvas id="mg" style="width:340px;height:340px;max-width:100%"></canvas><div class="meta" id="mt" style="opacity:0;transition:opacity .5s"><h2>${c.title}</h2><p class="sub">${c.period}, ${c.s.count} gün</p>${legend(c.s.shares, c.s.rest)}<button class="gold" id="sh">Paylaş</button></div>`;
  const cv = $('#mg'), d = Math.min(2, devicePixelRatio || 1); cv.width = cv.height = 340 * d; const g = cv.getContext('2d'), step = Math.max(1, Math.ceil(c.recs.length / 40)), rs = c.recs.filter((_, i) => i % step === 0), im = rs.map(r => paintOrb(document.createElement('canvas'), r, 44)), big = paintOrb(document.createElement('canvas'), c.s, 230);
  const t0 = performance.now(); let rung = 0, chimed = false; const tick = () => {
    if (ov.hidden || !cv.isConnected) return; const t = calm ? 9 : (performance.now() - t0) / 1000; g.setTransform(d, 0, 0, d, 0, 0); g.clearRect(0, 0, 340, 340);
    const B = Math.max(0, Math.min(1, (t - 1.35) / 0.75)), s = B < 1 ? 1 - Math.pow(1 - B, 3) * Math.cos(B * 7) : 1; if (B > 0) { const r = 230 * s, sp = (1 - B) * 1.6; g.save(); g.translate(170, 170); g.rotate(sp); g.globalAlpha = Math.min(1, B * 2.5); g.drawImage(big, -r / 2, -r / 2, r, r); g.restore(); }
    im.forEach((m, i) => { const k = Math.max(0, Math.min(1, (t - i / im.length * 0.55) / 1.25)), e = k * k * k; if (k >= 1) { if (i >= rung) { rung = i + 1; if (i % 4 === 0) snd.clink(0.04, 1600 + i * 40); } return; } const a = i * 2.399 + e * 6.5, r = (60 + 92 * Math.sqrt((i + 0.5) / im.length)) * (1 - e), z = 42 * (1 - e * 0.55); g.drawImage(m, 170 + Math.cos(a) * r - z / 2, 170 + Math.sin(a) * r - z / 2, z, z); });
    if (t > 1.55 && !chimed) { chimed = true; if (!calm) snd.chime(); snd.buzz(20); $('#mt').style.opacity = 1; } if (t < 2.4) requestAnimationFrame(tick);
  }; tick(); ov.onclick = e => { if (e.target.closest('[data-x]')) shut(); if (e.target.closest('#sh')) share(c); };
}
function share(c) {
  if (!c) return; let names = true; ov.hidden = false; const draw = () => put(ov, `<button class="round x" data-x aria-label="Kapat">${I.x}</button><div class="story"><div><h3>${c.title}</h3><p class="sub center">${c.period}</p></div>${orb(c.s, 206)}<div>${names ? legend(c.s.shares, c.s.rest) : ''}<p class="sub center" style="margin-top:10px">Opalia</p></div></div><button class="chip" id="nm" aria-pressed="${names}">Duygu adlarını göster</button><p class="sub center">Notlar ve fotoğraflar karta hiçbir zaman eklenmez.</p>`);
  draw(); ov.onclick = e => { if (e.target.closest('[data-x]')) shut(); if (e.target.closest('#nm')) { names = !names; draw(); } };
}

/* ================= Profil ================= */
const PARTNER = { seed: 4412, tex: 0, mix: [{ id: 'a', hex: '#FF66B0', r: 0.45 }, { id: 'b', hex: '#3CE3FA', r: 0.33 }, { id: 'c', hex: '#9478FF', r: 0.22 }] };
function renderProf() {
  const n = Object.keys(store.days).length, st = store.streak(), nx = TEXTURES.find((t, i) => !store.texOpen(i)), mine = store.get(store.today), P = store.partner, his = P === 'o' || P === 'iki', both = mine && his; let pair;
  if (!store.paired) pair = `<h3>Biriyle eşleş</h3><p class="sub" style="margin-top:4px">Kürelerinizi yalnızca ikiniz görürsünüz</p><div class="code">A7K-92M</div><button class="gold" data-pair>Davet et</button><button class="ghost" data-pair style="width:100%;margin-top:8px">Kod gir</button>`;
  else pair = `<h3>${both ? 'Ortak Küre doğdu' : mine ? 'Partnerin bekleniyor' : his ? 'Partnerin doldurdu' : 'İlk küreyi kim dökecek?'}</h3><p class="sub" style="margin-top:4px">${his && !both ? 'Görmek için seninkini tamamla' : 'Birlikte 42. gün, 8 gün ortak seri'}</p><div class="duo"><div>${orb(mine, 100)}Sen</div>${both ? `<div class="joint">${orb(store.summary([mine, PARTNER], 77), 132)}<b>Ortak</b></div>` : ''}<div><div class="${his && !both ? 'mist' : ''}">${orb(his ? PARTNER : null, 100)}</div>Partnerin</div></div>${both ? '' : mine ? '<button class="gold" id="light">Işık gönder</button>' : '<button class="gold" id="fill">Küreni doldur</button>'}`;
  const rows = [['Bildirimler', 'Günde bir hatırlatma', 'Bu ayar iOS sürümünde çalışacak'], ['Sesler', store.sound ? 'Açık' : 'Kapalı', 'sound'], ['Gizlilik', 'Yalnızca cihazında', 'Partnere yalnızca renk, oran, doku ve paylaştığın şarkı gider. Not, fotoğraf ve duygu adı gitmez.'], ['iCloud yedekleme', 'Kapalı', 'Bu ayar iOS sürümünde çalışacak'], ['Prototip ayarları', '', 'lab']];
  put($('#prof'), `<div class="who">${orb(store.summary(store.month(nowY, nowM), sid(`${nowY}-${nowM}`)), 104)}</div><div class="stats"><div><b>${st}${I.flame}</b>gün seri</div><div><b>${n}</b>küre</div><div><b>${store.pass()}${I.snow}</b>boş gün hakkı</div></div>${nx ? `<div class="prog"><i style="width:${Math.min(100, st / nx.need * 100)}%"></i></div><p class="sub center">${nx.name} dokusuna ${Math.max(0, nx.need - st)} gün</p>` : ''}<div class="pairs">${pair}</div><div class="sets">${rows.map(r => `<button class="set" data-set="${r[2]}">${r[0]}<small>${r[1]}</small></button>`).join('')}</div>`);
}
$('#prof').addEventListener('click', e => { const b = e.target.closest('button'); if (!b) return;
  if (b.dataset.pair !== undefined) { store.paired = true; store.partner = 'yok'; store.save(); renderProf(); renderLab(); toast('Eşleşme örneği açıldı'); } else if (b.id === 'fill') go('home');
  else if (b.id === 'light') { const [x, y] = at(b); for (let i = 0; i < 46; i++) spark(x, y, i % 3 ? '#ffd97a' : '#ffffff', 170, true); rings.push({ x, y, r: 60, t: 0 }); snd.chime(); b.disabled = true; b.textContent = 'Işığın yola çıktı'; }
  else if (b.dataset.set === 'sound') { store.sound = !store.sound; snd.setSound(store.sound); store.save(); renderProf(); renderLab(); } else if (b.dataset.set === 'lab') { openSheet(() => { sheet.innerHTML = `<div class="inner"><div class="shead"><h3>Prototip ayarları</h3>${X}</div>${labHtml()}</div>`; }); sheet.onclick = labClick; } else if (b.dataset.set) toast(b.dataset.set); });

/* ================= Prototip kontrolleri ================= */
const labHtml = () => { const c = (k, v, t, on) => `<button class="chip" data-lab="${k}:${v}" ${on === undefined ? '' : `aria-pressed="${on}"`}>${t}</button>`;
  return `<div class="labg"><b>Başlangıç</b><div class="chips">${c('data', 'ilk', 'İlk açılış')}${c('data', 'dolu', 'Dolu arşiv, bugün boş')}</div></div><div class="labg"><b>Partner</b><div class="chips">${c('p', 'tek', 'Yok', !store.paired)}${c('p', 'ben', 'Doldurmadı', store.paired && !['o', 'iki'].includes(store.partner))}${c('p', 'o', 'Doldurdu', store.paired && ['o', 'iki'].includes(store.partner))}</div></div><div class="labg"><b>Dokular ve ses</b><div class="chips">${c('tex', 1, 'Tüm dokular', store.unlock)}${c('snd', 1, 'Ses', store.sound)}</div></div>`; };
const firstRun = () => { store.days = {}; store.lastTex = 0; store.person = null; store.stage = 'welcome'; store.save(); };
const renderLab = () => { $('#lab').innerHTML = labHtml(); };
function labClick(e) { const b = e.target.closest('[data-lab]'); if (!b || air) return; const [k, v] = b.dataset.lab.split(':');
  if (k === 'data') { onClose = null; closeSheet(); shut(); $('#tip').hidden = true; guide.reset(); if (v === 'ilk') firstRun(); else { store.stage = 'done'; store.demo(); } S.pouring = false; loadToday(); S.y = nowY; S.m = nowM; renderLab(); go('home'); guide.resume(); return; }
  if (k === 'p') { store.paired = v !== 'tek'; store.partner = v; } if (k === 'tex') store.unlock = !store.unlock; if (k === 'snd') { store.sound = !store.sound; snd.setSound(store.sound); }
  store.save(); renderLab(); closeSheet(); refreshAll(); }
$('#lab').addEventListener('click', labClick);

/* ================= Olaylar ve açılış ================= */
$('#tabs').addEventListener('click', e => { const b = e.target.closest('[data-tab]'); if (b) go(b.dataset.tab); });
$('#save').onclick = save; $('#orbhit').onclick = openToday;
$('#home').addEventListener('click', e => { const b = e.target.closest('button'); if (b?.id === 'pairb' && !S.pouring) go('prof'); else if (b?.dataset.day) openDay(b.dataset.day); });
addEventListener('keydown', e => { if (e.key !== 'Escape') return; if (!ov.hidden) shut(); else if (!sheet.hidden) closeSheet(); else if (S.pouring) leavePour(); });

const sky = () => paintSky($('#sky'), phone.clientWidth, phone.clientHeight, Math.min(3, devicePixelRatio || 1));
const skyRO = new ResizeObserver(sky); skyRO.observe(phone);
if (new URLSearchParams(location.search).has('ilk')) { firstRun(); loadToday(); history.replaceState(null, '', location.pathname); } // bağlantıyla ilk açılış
renderLab(); go('home'); guide.resume(); requestAnimationFrame(frame);
// Yazı tipi geç gelirse kâğıt takvimi yeniden çiz
document.fonts?.ready.then(() => { if (cal && !cal.busy) cal.show(S.y, S.m); });
window.__opalia = { S, store, get session() { return session; }, get fan() { return fan; }, get air() { return air; }, get cal() { return cal; }, get flight() { return flight; }, guide };
