import { EMOTIONS, THEMES, themed, hexToLch, lchToHex, legible, distance } from './palette.js';
import { OrbRenderer, paintOrb, atlas } from './orbgl.js';
import { Store, DAYS, MON, MONL, TEXTURES, SOUNDS, key, parse, add, dow, monday, longDate, seedOf, MAX_COLORS } from './store.js';
import { PourSession } from './pour.js';
import { Fanus } from './fanus.js';
import { bottle } from './bottle.js';
import { I } from './icons.js';
import * as snd from './sound.js';

const $ = s => document.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
const store = new Store(), phone = $('#phone');
snd.setSound(store.sound);

const S = { tab: 'home', pouring: false, view: 'liste', span: 'ay', y: store.now.getFullYear(), m: store.now.getMonth(), sum: 'ay', week: monday(store.now), draft: {} };
let session, saved = false;
const loadToday = () => {
  const r = store.get(store.today); session = new PourSession(seedOf(store.today), r); saved = !!r;
  S.draft = { note: r?.note || '', music: r?.music || '', photo: r?.photo || '', tex: r ? r.tex || 0 : store.texOpen(store.lastTex) ? store.lastTex : 0 };
};
loadToday();

const toast = t => { const e = $('#toast'); e.textContent = t; e.classList.add('on'); clearTimeout(toast.t); toast.t = setTimeout(() => e.classList.remove('on'), 2600); };
const pct = shares => { const raw = shares.map(m => m.r * 100), out = raw.map(Math.round); return out; };
const legend = (shares, rest = 0) => { const p = pct(shares), r = rest > 0.004 ? Math.max(0, 100 - p.reduce((a, b) => a + b, 0)) : 0;
  return `<div class="bar">${shares.map((m, i) => `<i style="--c:${m.hex};width:${p[i]}%"></i>`).join('')}${r ? `<i style="--c:#5c669c;width:${r}%"></i>` : ''}</div><div class="legend">${shares.map((m, i) => `<span><i style="--c:${m.hex}"></i>${esc(m.name)} %${p[i]}</span>`).join('')}${r ? `<span><i style="--c:#5c669c"></i>Diğer %${r}</span>` : ''}</div>`; };
// data-orb işaretli tuvalleri doldurur
const orbs = new Map(); let oid = 0;
const orb = (rec, size, cls = '', opt) => { const id = 'o' + (++oid); orbs.set(id, [rec, size, opt]); return `<canvas data-orb="${id}" class="${cls}" style="width:${size}px;height:${size}px"></canvas>`; };
const paint = root => $$('[data-orb]', root).forEach(c => { const o = orbs.get(c.dataset.orb); if (o) { paintOrb(c, o[0], o[1], o[2]); orbs.delete(c.dataset.orb); } });
const put = (el, html) => { el.innerHTML = html; paint(el); };
const slot = (k, size) => {
  const r = store.get(k); if (r) return orb(r, size);
  if (k > store.today) return '<i></i>';
  return k === store.today ? orb(null, size) : orb({ frost: 1 }, size * 0.88);
};

/* ================= Anasayfa ================= */
function renderHome() {
  $('#date').textContent = longDate(store.now);
  const pour = S.pouring, before = stage.offsetTop;
  $('#home').classList.toggle('pouring', pour); $('#tabs').classList.toggle('off', pour);
  $('#topright').innerHTML = `${store.paired && !pour ? `<button class="pairb" id="pairb" aria-label="Eşleşme">${I.duo}${store.partner === 'o' || store.partner === 'iki' ? '<i class="dotg"></i>' : ''}</button>` : ''}${pour ? '' : `<div class="streak" id="streak" aria-label="Günlük seri">${I.flame}<span>${store.streak()}</span></div>`}${pour ? '<button class="gold" id="save">Kaydet</button>' : ''}`;
  const m = monday(store.now);
  put($('#week'), DAYS.map((d, i) => { const k = key(add(m, i)); return `<button class="day ${k === store.today ? 'today' : ''} ${k > store.today ? 'future' : ''}" data-day="${k}" aria-label="${longDate(add(m, i))}" ${k > store.today ? 'disabled' : ''}><span class="slot">${slot(k, 36)}</span>${d}</button>`; }).join(''));
  const d = S.draft, on = { mix: 0, note: d.note, music: d.music, photo: d.photo };
  $('#quick').innerHTML = [['mix', I.drop, 'Renkler'], ['note', I.note, 'Not'], ['music', I.music, 'Müzik'], ['photo', I.photo, 'Fotoğraf']].map(([id, ic, t]) => `<button class="q ${on[id] ? 'on' : ''}" data-q="${id}"><span class="round">${ic}</span>${t}</button>`).join('');
  $('#media').innerHTML = [['note', I.note, 'Not'], ['music', I.music, 'Müzik'], ['photo', I.photo, 'Fotoğraf']].map(([id, ic, t]) => `<button class="${on[id] ? 'on' : ''}" data-q="${id}">${ic}${t}</button>`).join('');
  $('#undo').innerHTML = I.undo; $('#leave').innerHTML = I.x;
  if (pour) renderRow();
  geo.cy += before - stage.offsetTop; // şerit açılıp kapanınca küre yerinden sıçramasın
  live(true);
}
function renderRow() {
  const first = !Object.keys(store.days).length && session.empty;
  $('#row').innerHTML = store.shelf.map((p, i) => `<button class="pot ${first && i === 0 ? 'hintp' : ''}" data-pot="${p.id}" aria-label="${esc(p.name)} dök">${bottle(p.hex, p.shape)}<span>${esc(p.name)}</span></button>`).join('') + '<button class="plus" id="plus" aria-label="İksirleri düzenle"><i>+</i></button>';
  $('#hint').classList.toggle('first', first); $('#hint').textContent = first ? 'Basılı tut' : 'Dökmek için şişeye basılı tut';
}
let lastTxt = '';
function live(force) {
  const p = session.percents(), it = session.items; let pill, line = '';
  if (S.pouring) {
    if (air?.flow) pill = `Dökülüyor: ${air.p.name} %${p[session.active ?? 0] ?? 0}`;
    else pill = session.empty ? 'Bugün nasıl hissettin?' : session.stirring ? 'Karıştırılıyor' : 'Parmağınla karıştır';
    line = it.map((m, i) => `${m.name} %${p[i]}`).join(' · ');
  } else { pill = session.empty ? 'Dökmek için dokun' : pending() ? 'Kaydedilmedi, bitirmek için dokun' : 'Düzenlemek için dokun'; line = session.empty ? (Object.keys(store.days).length ? '' : 'İlk küreni döktüğünde evrenin dolmaya başlayacak') : it.map((m, i) => `${m.name} %${p[i]}`).join(' · '); }
  const t = pill + line + session.history.length + session.empty; if (t === lastTxt && !force) return; lastTxt = t;
  $('#pill').textContent = pill; $('#mixline').textContent = line; $('#undo').disabled = !session.history.length;
  const s = $('#save'); if (s) s.disabled = session.empty;
}
const pending = () => session.history.length > 0 && !session.empty; // kaydedilmemiş döküm var
const leavePour = () => { if (!busy()) { S.pouring = false; renderHome(); } };
const enterPour = () => { S.pouring = true; go('home'); };
function go(tab) {
  S.tab = tab; if (tab !== 'home') S.pouring = false;
  for (const id of ['home', 'cal', 'prof']) $('#' + id).hidden = id !== tab;
  $('#tabs').innerHTML = [['cal', I.cal, 'Takvim'], ['home', I.planet, 'Anasayfa'], ['prof', I.helmet, 'Profil']].map(([id, ic, t]) => `<button data-tab="${id}" ${id === tab ? 'aria-current="page"' : ''}>${ic}${t}</button>`).join('');
  if (tab === 'home') renderHome(); else { $('#tabs').classList.remove('off'); tab === 'cal' ? renderCal() : renderProf(); }
}

/* ---------- döküm hareketi ---------- */
const stage = $('#stage'), cv = $('#orb'), gl = new OrbRenderer(cv);
let geo = { cx: 200, cy: 200, R: 120 }, open = 0, air = null, stream = null, glow = 0, clock = 0;
const mouthY = () => geo.cy - geo.R - 30;
const landAir = () => { air.el.remove(); air.btn.classList.remove('up'); snd.clink(); snd.buzz(12); air = null; $('#hint').classList.remove('first'); $('#hint').textContent = 'Dökmek için şişeye basılı tut'; live(true); };
const busy = () => { if (air?.back) landAir(); return !!air; }; // rafa dönen şişe yeni dokunuşu bekletmez
function press(id, btn) {
  if (busy()) return; const p = store.potion(id);
  if (!session.canPour(p)) { btn.classList.remove('no'); void btn.offsetWidth; btn.classList.add('no'); snd.buzz(30); toast(`Bir kürede en fazla ${MAX_COLORS} renk olur. Var olan bir rengi dökebilir ya da son adımı geri alabilirsin.`); return; }
  const b = btn.querySelector('.bottle').getBoundingClientRect(), s = stage.getBoundingClientRect(), el = document.createElement('div');
  el.className = 'air'; el.innerHTML = bottle(p.hex, p.shape); $('#flying').append(el);
  const from = [b.left - s.left + b.width / 2, b.top - s.top + b.height / 2, 0, b.width / 62];
  air = { p, btn, el, from, pos: from.slice(), vel: [0, 0, 0, 0], t: 0, flow: false, up: false, held: 0 }; btn.classList.add('up'); $$('.hintp').forEach(e => e.classList.remove('hintp')); snd.pop(); snd.buzz(8);
}
const release = () => { if (air) air.up = true; };
function airStep(dt) {
  if (!air) return; const a = air; a.t += dt; const W = 62, H = W * 94 / 64;
  const ang = 112 + (a.flow ? Math.min(14, a.held * 9) + Math.sin(clock * 9) * 1.2 : 0), th = ang * Math.PI / 180, arm = H * 0.44, my = mouthY();
  // Şişenin ağzı hep döküm halkasının üstünde kalır.
  const to = a.back ? a.from : [geo.cx - Math.sin(th) * arm, my + Math.cos(th) * arm, ang, 1];
  const k = a.back ? 210 : 330, c = a.back ? 17 : 31, n = 3, h = dt / n;
  for (let s = 0; s < n; s++) for (let i = 0; i < 4; i++) { a.vel[i] += ((to[i] - a.pos[i]) * k - a.vel[i] * c) * h; a.pos[i] += a.vel[i] * h; }
  a.el.style.transform = `translate(${a.pos[0] - W / 2}px,${a.pos[1] - H / 2}px) rotate(${a.pos[2]}deg) scale(${a.pos[3]})`;
  if (!a.cork && a.t > 0.07) { a.cork = true; const q = a.el.querySelector('.cork'); q.style.transition = 'transform .3s, opacity .3s'; q.style.transform = 'translate(-14px,-26px) rotate(-50deg)'; q.style.opacity = 0; }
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
const row = $('#row'); let arm = null;
row.addEventListener('pointerdown', e => { const b = e.target.closest('.pot'); if (!b || busy() || (e.pointerType === 'mouse' && e.button)) return; const a = arm = { b, x: e.clientX, id: e.pointerId, go: false }; a.timer = setTimeout(() => { a.go = true; press(b.dataset.pot, b); }, e.pointerType === 'mouse' ? 0 : 110); });
addEventListener('pointermove', e => { if (arm && !arm.go && Math.abs(e.clientX - arm.x) > 9) { clearTimeout(arm.timer); arm = null; } });
addEventListener('pointerup', e => { if (!arm || e.pointerId !== arm.id) return; if (!arm.go) { clearTimeout(arm.timer); press(arm.b.dataset.pot, arm.b); } arm = null; release(); });
addEventListener('pointercancel', () => { if (arm && !arm.go) clearTimeout(arm.timer); arm = null; release(); });
addEventListener('blur', () => { arm = null; release(); });
row.addEventListener('touchmove', e => { if (arm?.go || air) e.preventDefault(); }, { passive: false });
row.addEventListener('keydown', e => { const b = e.target.closest('.pot'); if (b && (e.key === ' ' || e.key === 'Enter')) { e.preventDefault(); if (!e.repeat) press(b.dataset.pot, b); } });
row.addEventListener('keyup', e => { if (e.key === ' ' || e.key === 'Enter') release(); });
row.addEventListener('wheel', e => { if (!e.deltaX) row.scrollLeft += e.deltaY; }, { passive: true });
phone.addEventListener('contextmenu', e => e.preventDefault());

/* ---------- karıştırma ---------- */
let stir = null;
const local = e => { const r = cv.getBoundingClientRect(); return [(e.clientX - r.left - geo.cx) / geo.R, -(e.clientY - r.top - geo.cy) / geo.R]; };
cv.addEventListener('pointerdown', e => { if (!S.pouring || session.empty) return; const p = local(e); if (Math.hypot(...p) > 1.05) return; cv.setPointerCapture(e.pointerId); stir = { p, moved: false }; });
cv.addEventListener('pointermove', e => {
  if (!stir) return; const p = local(e), dx = p[0] - stir.p[0], dy = p[1] - stir.p[1]; if (Math.hypot(dx, dy) < 0.012) return;
  if (!stir.moved) { stir.moved = true; session.mark(); session.stirring = true; session.flow = []; }
  const L = Math.hypot(...p); if (L < 1.1) session.stir(stir.p[0], stir.p[1], dx, dy);
  if (!calm && Math.random() < 0.3 && L < 0.95) spark(geo.cx + p[0] * geo.R, geo.cy - p[1] * geo.R, '#ffffff', 10);
  stir.d = (stir.d || 0) + Math.hypot(dx, dy); if (stir.d > 0.5) { stir.d = 0; snd.buzz(4); } stir.p = p;
});
const stirEnd = () => { if (!stir) return; stir = null; session.stirring = false; live(true); };
cv.addEventListener('pointerup', stirEnd); cv.addEventListener('pointercancel', stirEnd);
{ // geri al: dokun = bir adım, basılı tut = sıfırla
  const u = $('#undo'); let t = 0, long = false;
  u.addEventListener('pointerdown', () => { long = false; t = setTimeout(() => { long = true; $('#wipe').hidden = false; snd.buzz(15); }, 480); });
  for (const ev of ['pointerup', 'pointerleave', 'pointercancel']) u.addEventListener(ev, () => clearTimeout(t));
  u.addEventListener('click', () => { if (long || busy()) return; if (session.undo()) snd.drop(); live(true); });
  $('#wipeNo').onclick = () => { $('#wipe').hidden = true; }; $('#wipeYes').onclick = () => { $('#wipe').hidden = true; session.clear(); live(true); };
}

/* ---------- kare döngüsü ---------- */
let q = Math.min(2, devicePixelRatio || 1), slow = 0, prev = performance.now(), haloC = '';
function frame(t) {
  requestAnimationFrame(frame); const dt = Math.min(0.05, (t - prev) / 1000), raw = t - prev; prev = t; clock += dt; fxStep(dt);
  if (S.tab === 'cal' && S.view === 'fanus' && fan && $('#overlay').hidden) fan.frame();
  if (S.tab !== 'home' || !$('#studio').hidden || !$('#overlay').hidden) return;
  const W = stage.clientWidth, H = stage.clientHeight; if (!W || !H) return;
  const P = S.pouring, R = P ? Math.min(W * 0.37, (H - 148) / 2) : Math.min(W * 0.39, (H - 84) / 2), to = { cx: W / 2, cy: P ? 84 + R : (H - 62) / 2, R }, e = 1 - Math.exp(-dt * 9);
  for (const k in to) geo[k] += (to[k] - geo[k]) * e;
  open += ((P ? 1 : 0) - open) * e;
  airStep(dt); streamStep(dt); session.step(dt, clock); glow *= Math.exp(-dt * 2.2); if (air || session.stirring) live();
  // Kare süresi uzarsa çözünürlüğü kademeli düşür
  if (raw > 26 && raw < 200) { if (++slow > 25 && q > 1) { q = Math.max(1, q - 0.25); slow = 0; } } else slow = Math.max(0, slow - 0.5);
  const w = Math.round(W * q), h = Math.round(H * q); if (cv.width !== w || cv.height !== h) { cv.width = w; cv.height = h; }
  gl.clear(); gl.draw({ field: session.field, colors: session.colors, level: session.level, tex: S.draft.tex, plume: session.plume, stream, slosh: calm ? 0 : session.slosh, open, time: calm ? 0 : clock, glow }, [0, 0, w, h], geo.R * q, [(W / 2 - geo.cx) / geo.R, (geo.cy - H / 2) / geo.R]);
  const hit = $('#orbhit').style; hit.left = geo.cx - geo.R + 'px'; hit.top = geo.cy - geo.R + 'px'; hit.width = hit.height = geo.R * 2 + 'px';
  const r = session.ratios, c = session.empty ? '#4a4fa8' : session.items[r.indexOf(Math.max(...r))].hex, ha = $('#halo'); if (c !== haloC) { haloC = c; ha.style.background = `radial-gradient(closest-side,${c}88,${c}2e 55%,transparent)`; }
  ha.style.transform = `translate(${geo.cx - 50}px,${geo.cy - 50}px) scale(${geo.R * 3.1 / 100})`;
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

/* ---------- kaydet ---------- */
function save() {
  if (session.empty || busy()) return; const before = store.streak(), fresh = !Object.keys(store.days).length;
  const d = S.draft, rec = session.record(store.today, { tex: d.tex, ...(d.note && { note: d.note }), ...(d.music && { music: d.music }), ...(d.photo && { photo: d.photo }) });
  closeSheet(); session.full = true; session.history = []; $('#wipe').hidden = true;
  const img = paintOrb(document.createElement('canvas'), rec, 280), a = [geo.cx + stage.offsetLeft, geo.cy + stage.offsetTop, geo.R * 2 / 0.985];
  S.pouring = false; if (S.tab !== 'home') { store.put(store.today, rec); saved = true; go(S.tab); snd.chime(); toast('Kaydedildi'); return; }
  renderHome(); const now = $('.day.today .slot'); rings.push({ x: a[0], y: a[1], r: geo.R, t: 0 }); glow = 1; snd.chime(); snd.buzz([10, 40, 18]);
  flight = { t: 0, dur: calm ? 0.05 : 1.25, img, a, b: at(now), c: rec.mix[0].hex, done() {
    store.put(store.today, rec); saved = true; renderHome(); $('.day.today .slot').classList.add('land'); snd.clink(0.14, 1700);
    if (store.streak() !== before) $('#streak').classList.add('bump');
    if (fresh) { const t = $('#tip'); t.hidden = false; t.innerHTML = '<span>Bu palet senin. Renkleri ve adları değiştirebilirsin.</span><button id="tipgo">Düzenle</button><button id="tipx" aria-label="Kapat">Kapat</button>'; $('#tipgo').onclick = () => { t.hidden = true; openStudio(); }; $('#tipx').onclick = () => { t.hidden = true; }; }
    if (store.partner === 'o') toast('Partnerinin küresi açıldı');
    if (store.partner === 'o' || store.partner === 'ben') store.partner = store.partner === 'o' ? 'iki' : 'ben'; renderLab();
  } };
}

/* ================= Alttan açılan paneller ================= */
const sheet = $('#sheet'); let onClose = null, back = null;
sheet.addEventListener('click', e => { if (e.target === sheet) closeSheet(); });
function openSheet(html, close) { back = document.activeElement; put(sheet, html); sheet.hidden = $('#veil').hidden = false; sheet.scrollTop = 0; onClose = close || null; sheet.querySelector('[data-close]')?.focus({ preventScroll: true }); }
function closeSheet() { if (sheet.hidden) return; sheet.hidden = $('#veil').hidden = true; const f = onClose; onClose = null; f?.(); back?.focus?.({ preventScroll: true }); }
$('#veil').onclick = closeSheet;
const HERO = 156;
const head = (rec, title, badge, photo) => `<div class="hero">${photo ? `<img src="${photo}" alt="">` : ''}<span id="mini">${orb(rec, HERO)}</span></div><div class="sbody"><div class="sbar"><button class="round" data-close aria-label="Kapat">${I.x}</button></div><div class="shead2"><h3>${title}</h3>${badge}</div>`;

function openEdit(focus) {
  const fromPour = S.pouring, D = S.draft, base = JSON.stringify(D), day = session;
  const draw = () => {
    const p = day.percents(), it = day.items;
    put(sheet, `${head(it.length ? day.record(store.today, { tex: D.tex }) : null, longDate(store.now), '<span class="badge">Düzenlenebilir</span>', D.photo)}
${it.length ? `<div class="sec"><h3>Renkler ve oranlar</h3><span><button id="fromb">Şişeden dök</button></span></div><div id="mixes">${it.map((m, i) => `<div class="mix" style="--c:${m.hex}"><span class="nm"><i></i>${esc(m.name)}</span><input type="range" id="mix${i}" min="1" max="99" value="${p[i]}" style="--v:${p[i]}%" aria-label="${esc(m.name)} oranı" ${it.length < 2 ? 'disabled' : ''}><output>%${p[i]}</output><button class="x" data-rm="${i}" aria-label="${esc(m.name)} rengini kaldır" ${it.length < 2 ? 'disabled' : ''}>${I.x}</button></div>`).join('')}</div>
${it.length < MAX_COLORS ? '<div id="adder"><button class="ghost wide" id="addc" style="min-height:46px;font-size:15px">+ Renk ekle</button></div>' : ''}
<div class="sec"><h3>Doku</h3></div><div class="texs">${TEXTURES.map((t, i) => `<button class="tex" data-tex="${i}" aria-pressed="${D.tex === i}" ${store.texOpen(i) ? '' : 'disabled'}>${orb({ ...day.record(store.today), tex: i }, 58)}${t.name}${store.texOpen(i) ? '' : `<small>${t.need} gün seri</small>`}</button>`).join('')}</div>` : ''}
<div class="sec"><h3>Not</h3></div><textarea id="note" maxlength="600" placeholder="Bugün neler hissettin?">${esc(D.note)}</textarea>
<div class="two"><button class="mbtn ${D.music ? 'on' : ''}" id="mus">${I.music}<span>${esc(D.music || 'Müzik ekle')}</span></button><button class="mbtn ${D.photo ? 'on' : ''}" id="pho">${D.photo ? `<img src="${D.photo}" alt="">Kaldır` : `${I.photo}<span>Fotoğraf ekle</span>`}</button></div>
<div id="musbox" hidden><div class="chips">${SOUNDS.map(s => `<button class="chip" data-snd="${s}" aria-pressed="${D.music === s}">${s}</button>`).join('')}</div><input type="url" id="link" placeholder="ya da şarkı bağlantısı yapıştır" style="margin:10px 0 14px" value="${D.music && !SOUNDS.includes(D.music) ? esc(D.music) : ''}"></div>
<input type="file" id="file" accept="image/*" hidden><button class="gold wide" id="ok">${it.length ? 'Kaydet' : 'Tamam'}</button></div>`);
  };
  let raf = 0; const mini = () => { cancelAnimationFrame(raf); raf = requestAnimationFrame(() => { const c = $('#mini canvas'); if (c) paintOrb(c, day.record(store.today, { tex: D.tex }), HERO); }); };
  openSheet('', () => { cancelAnimationFrame(raf); if (!fromPour && saved && S.tab === 'home' && !flight) { if (!sheet._ok) loadToday(); renderHome(); } else if (S.tab === 'home') renderHome(); sheet._ok = false; });
  draw(); sheet.querySelector('[data-close]')?.focus({ preventScroll: true });
  if (focus === 'note') $('#note').focus(); if (focus === 'music') $('#musbox').hidden = false; if (focus === 'photo') $('#pho').focus();
  sheet.oninput = e => {
    if (e.target.id === 'note') D.note = e.target.value; if (e.target.id === 'link') { D.music = e.target.value.trim(); $('#mus span').textContent = D.music || 'Müzik ekle'; }
    if (e.target.type === 'range') { // diğer renkler kendi aralarındaki oranı koruyarak dengelenir
      const i = +e.target.id.slice(3), v = Math.min(e.target.value / 100, 1 - 0.01 * (day.items.length - 1)), r = day.ratios, rest = 1 - r[i];
      day.setRatios(r.map((x, j) => j === i ? v : rest > 0.0005 ? Math.max(0.01, x / rest * (1 - v)) : (1 - v) / (r.length - 1)));
      const p = day.percents(); $$('.mix', sheet).forEach((el, j) => { const s = el.querySelector('input'); if (j !== i) s.value = p[j]; s.style.setProperty('--v', p[j] + '%'); el.querySelector('output').textContent = '%' + p[j]; }); mini();
    }
  };
  sheet.onclick = async e => {
    const b = e.target.closest('button'); if (!b) return;
    if (b.dataset.close !== undefined) closeSheet();
    else if (b.dataset.rm) { day.removeAt(+b.dataset.rm); draw(); }
    else if (b.dataset.tex) { D.tex = +b.dataset.tex; snd.clink(0.07); draw(); }
    else if (b.dataset.snd) { D.music = D.music === b.dataset.snd ? '' : b.dataset.snd; draw(); }
    else if (b.id === 'mus') $('#musbox').hidden = !$('#musbox').hidden;
    else if (b.id === 'pho') { if (D.photo) { D.photo = ''; draw(); } else $('#file').click(); }
    else if (b.id === 'fromb') { sheet._ok = true; closeSheet(); enterPour(); }
    else if (b.id === 'addc') $('#adder').innerHTML = `<div class="pots">${store.shelf.filter(p => !day.items.some(m => m.id === p.id && m.hex === p.hex)).map(p => `<button class="pot" data-add="${p.id}">${bottle(p.hex, p.shape)}<span>${esc(p.name)}</span></button>`).join('')}</div>`;
    else if (b.dataset.add) { const p = store.potion(b.dataset.add), r = day.ratios; day.items.push({ id: p.id, name: p.name, hex: p.hex, a: 0 }); day.setRatios([...r.map(x => x * 0.8), 0.2]); draw(); }
    else if (b.id === 'ok') { if (day.items.length) { sheet._ok = true; save(); } else closeSheet(); }
  };
  $('#sheet').onchange = e => { if (e.target.id !== 'file' || !e.target.files[0]) return; const im = new Image(), url = URL.createObjectURL(e.target.files[0]); im.onload = () => { const k = Math.min(1, 720 / Math.max(im.width, im.height)), c = document.createElement('canvas'); c.width = im.width * k; c.height = im.height * k; c.getContext('2d').drawImage(im, 0, 0, c.width, c.height); D.photo = c.toDataURL('image/jpeg', 0.8); URL.revokeObjectURL(url); draw(); }; im.onerror = () => toast('Bu görsel açılamadı'); im.src = url; };
}
const refreshAll = () => { if (S.tab === 'home') renderHome(); else if (S.tab === 'cal') renderCal(); else renderProf(); };

function openPast(k) {
  const r = store.get(k), d = parse(k);
  if (!r) { openSheet(`${head({ frost: 1 }, longDate(d), `<span class="badge lock">${I.lock}Salt okunur</span>`)}<p class="empty">Bu gün sessiz geçmiş.</p></div>`); sheet.onclick = e => { if (e.target.closest('[data-close]')) closeSheet(); }; return; }
  const p = pct(r.mix); let ask = false;
  const draw = () => put(sheet, `${head(r, longDate(d), `<span class="badge lock">${I.lock}Salt okunur</span>`, r.photo)}<div class="feel">${r.mix.map((m, i) => `<span style="--c:${m.hex}"><i></i>${esc(m.name)} %${p[i]}</span>`).join('')}</div>${r.note ? `<p class="note">${esc(r.note)}</p>` : ''}${r.music ? `<div class="chips" style="margin-top:12px"><span class="mbtn on" style="min-height:44px">${I.music}<span>${esc(r.music)}</span></span></div>` : ''}${r.photo ? `<img class="photo" src="${r.photo}" alt="Günün fotoğrafı">` : ''}
${ask ? '<p class="center" style="margin:18px 0 10px">Bu küre kalıcı olarak silinecek ve bu gün yeniden doldurulamayacak.</p><div class="two"><button class="ghost" id="no">Vazgeç</button><button class="ghost red" id="yes">Kalıcı olarak sil</button></div>' : '<p class="sub center" style="margin:18px 0 10px">Geçmiş günler düzenlenemez.</p><button class="ghost red wide" id="del">Kaydı sil</button>'}</div>`);
  openSheet(''); draw(); sheet.querySelector('[data-close]')?.focus({ preventScroll: true }); sheet.oninput = null;
  sheet.onclick = e => { const b = e.target.closest('button'); if (!b) return; if (b.dataset.close !== undefined) closeSheet(); if (b.id === 'del' || b.id === 'no') { ask = b.id === 'del'; draw(); } if (b.id === 'yes') { store.remove(k); closeSheet(); refreshAll(); toast('Kayıt silindi'); } };
}
const openDay = k => { if (k > store.today) return; if (k < store.today) return openPast(k); if (session.empty || !saved || pending()) enterPour(); else openEdit(); };

/* ================= Takvim ================= */
let fan = null;
const nowY = store.now.getFullYear(), nowM = store.now.getMonth();
function renderCal() {
  const el = $('#cal'), F = S.view === 'fanus', yr = F ? store.scope !== 'ay' : S.span === 'yil', all = F && store.scope === 'hepsi', firstY = Math.min(nowY, ...Object.keys(store.days).map(k => +k.slice(0, 4)));
  const recs = F ? (all ? store.all() : yr ? store.year(S.y) : store.month(S.y, S.m)) : [], label = all ? 'Tüm zamanlar' : yr ? S.y : `${MONL[S.m]} ${S.y}`;
  const atEnd = all || (yr ? S.y >= nowY : S.y === nowY && S.m >= nowM), atStart = all || (yr ? S.y <= firstY : S.y === firstY && S.m === 0);
  el.style.overflowY = F ? 'hidden' : 'auto';
  const seg = (name, val, opts) => `<div class="seg">${opts.map(([v, t]) => `<button data-${name}="${v}" aria-pressed="${v === val}">${t}</button>`).join('')}</div>`;
  let html = `<header class="top"><div><h2>${F ? 'Koleksiyonum' : 'Takvim'}</h2>${F ? `<span class="sub">${recs.length} küre</span>` : ''}</div>${seg('view', S.view, [['liste', 'Liste'], ['fanus', '3D Fanus']])}</header><div style="padding:8px 14px 0">${F ? seg('scope', store.scope, [['ay', 'Ay'], ['yil', 'Yıl'], ['hepsi', 'Tümü']]) : seg('span', S.span, [['ay', 'Aylık'], ['yil', 'Yıllık']])}</div><div class="period"><button data-step="-1" aria-label="Önceki" ${atStart ? 'disabled' : ''}>${I.l}</button><b>${label}</b><button data-step="1" aria-label="Sonraki" ${atEnd ? 'disabled' : ''}>${I.r}</button></div>`;
  if (F) {
    html += `<div class="fan"><canvas id="fan" tabindex="0" aria-label="3D küre fanusu. Ok tuşlarıyla döndür."></canvas></div><div class="fctl"><button class="round" data-z="-1" aria-label="Uzaklaş">−</button><button class="round" data-z="1" aria-label="Yakınlaş">+</button><button class="chip" id="shake">${I.shake}Karıştır</button><button class="chip" id="stars" aria-pressed="false">${I.stars}Takımyıldızı</button></div><div class="card" id="pick"><p class="empty" style="padding:14px">${recs.length ? 'Bir küreye dokun, o günü gör.' : 'Bu dönemde küre yok.'}</p></div>`;
    put(el, html); fan = new Fanus($('#fan'), pickCard); fan.load(recs); return;
  }
  fan = null; const id = s => [...s].reduce((a, c) => a * 31 + c.charCodeAt(0) >>> 0, 7) % 9999;
  if (S.span === 'ay') {
    const f = new Date(S.y, S.m, 1), n = new Date(S.y, S.m + 1, 0).getDate();
    html += `<div class="card"><div class="grid7">${DAYS.map(d => `<b>${d}</b>`).join('')}${'<span></span>'.repeat(dow(f))}${Array.from({ length: n }, (_, i) => { const k = key(new Date(S.y, S.m, i + 1)), both = store.paired && store.get(k) && id(k) % 3 && k < store.today; return `<button class="cell ${k === store.today ? 'today' : ''} ${k > store.today ? 'future' : ''}" data-day="${k}" aria-label="${longDate(parse(k))}" ${k > store.today ? 'disabled' : ''}><span class="slot ${both ? 'both' : ''}">${slot(k, 36)}</span>${i + 1}</button>`; }).join('')}</div></div>`;
    const wk = S.sum === 'hafta', w = S.week, rs = wk ? store.week(w) : store.month(S.y, S.m), s = store.summary(rs, id(wk ? key(w) : `${S.y}-${S.m}`)), e = add(w, 6);
    html += sumCard(s, wk ? 'Haftanın Küresi' : 'Ayın Küresi', wk ? `${w.getDate()} ${MON[w.getMonth()]} – ${e.getDate()} ${MON[e.getMonth()]}` : `${MONL[S.m]} ${S.y}`, rs, seg('sum', S.sum, [['ay', 'Ay'], ['hafta', 'Hafta']]) + (wk ? `<div class="period" style="margin:0;gap:0"><button data-wk="-7" aria-label="Önceki hafta">${I.l}</button><button data-wk="7" aria-label="Sonraki hafta" ${add(w, 7) > store.now ? 'disabled' : ''}>${I.r}</button></div>` : ''));
  } else {
    html += `<div class="card"><div class="months">${MONL.map((m, i) => { const s = store.summary(store.month(S.y, i), id(`${S.y}-${i}`)), fut = S.y === nowY && i > nowM; return `<button class="mm ${S.y === nowY && i === nowM ? 'now' : ''}" data-mo="${i}" aria-label="${m} ayını aç" ${fut ? 'disabled' : ''}><span>${s ? orb(s, 20) : ''}${m}</span><canvas data-m="${i}"></canvas></button>`; }).join('')}</div></div>`;
    const rs = store.year(S.y); html += sumCard(store.summary(rs, S.y), 'Yılın Küresi', String(S.y), rs, '');
  }
  put(el, html); if (S.span === 'yil') paintYear(el);
}
// Yılın tüm günleri tek dokudan mini aylara kopyalanır.
function paintYear(el) {
  const cell = 40, recs = store.year(S.y), A = atlas(recs, cell), ix = new Map(recs.map((r, i) => [r.date, i])), G = A.at(A.gloss);
  $$('.mm>canvas', el).forEach(c => {
    const m = +c.dataset.m, g = c.getContext('2d'), n = new Date(S.y, m + 1, 0).getDate(), off = dow(new Date(S.y, m, 1)); c.width = 7 * 44; c.height = 6 * 44;
    for (let d = 1; d <= n; d++) {
      const p = off + d - 1, x = (p % 7) * 44 + 2, y = Math.floor(p / 7) * 44 + 2, k = key(new Date(S.y, m, d)), i = ix.get(k);
      if (i !== undefined) { const a = A.at(i); for (const s of [a, G]) g.drawImage(A.canvas, s[0], s[1], cell, cell, x, y, cell, cell); }
      else { g.beginPath(); g.arc(x + 20, y + 20, k > store.today ? 5 : 17, 0, 7); g.fillStyle = k > store.today ? 'rgba(150,162,220,.32)' : 'rgba(176,192,240,.20)'; g.fill(); }
      if (k === store.today) { g.beginPath(); g.arc(x + 20, y + 20, 19.5, 0, 7); g.lineWidth = 4; g.strokeStyle = '#ffd36b'; g.stroke(); }
    }
  });
}
let cur = null;
function sumCard(s, title, period, recs, top) {
  cur = s && { s, title, period, recs };
  return `<div class="card">${top ? `<div class="sumtop">${top}</div>` : ''}${s ? `<div class="sum"><button id="merge" aria-label="${title} birleşimini izle">${orb(s, 112, 'big')}</button><div><h3>${title}</h3><small>${s.count} gün kaydedildi</small>${legend(s.shares, s.rest)}</div></div><div class="two" style="margin-bottom:0"><button class="ghost" id="merge2">Birleşimi izle</button><button class="ghost" id="share">Paylaş</button></div>` : '<p class="empty">Bu dönemde küre yok. İlk küreni döktüğünde evrenin dolmaya başlayacak.</p>'}</div>`;
}
function pickCard(r) { const p = pct(r.mix); put($('#pick'), `<div class="pick">${orb(r, 58)}<div><h3>${longDate(parse(r.date))}</h3><div class="legend">${r.mix.slice(0, 3).map((m, i) => `<span><i style="--c:${m.hex}"></i>${esc(m.name)} %${p[i]}</span>`).join('')}</div></div><button data-day="${r.date}">Detaylar</button></div>`); }
$('#cal').addEventListener('click', e => {
  const b = e.target.closest('button'); if (!b) return; const d = b.dataset;
  if (d.view) { S.view = d.view; renderCal(); } else if (d.scope) { store.scope = d.scope; store.save(); renderCal(); } else if (d.span) { S.span = d.span; renderCal(); } else if (d.sum) { S.sum = d.sum; if (d.sum === 'hafta') S.week = monday(S.y === nowY && S.m === nowM ? store.now : new Date(S.y, S.m + 1, 0)); renderCal(); }
  else if (d.wk) { S.week = add(S.week, +d.wk); renderCal(); }
  else if (d.step) { if ((S.view === 'fanus' ? store.scope : S.span) === 'yil') S.y += +d.step; else { const x = new Date(S.y, S.m + +d.step, 1); S.y = x.getFullYear(); S.m = x.getMonth(); } if (S.y === nowY && S.m > nowM) S.m = nowM; if (S.sum === 'hafta') S.week = monday(new Date(S.y, S.m, 7)); renderCal(); }
  else if (d.mo) { S.m = +d.mo; S.span = 'ay'; S.sum = 'ay'; renderCal(); $('#cal').scrollTop = 0; } else if (d.day) openDay(d.day);
  else if (d.z) fan.setZoom(fan.zoom * (d.z > 0 ? 1.2 : 0.83)); else if (b.id === 'shake') { if (fan.stars) toggleStars(); fan.shake(); } else if (b.id === 'stars') toggleStars();
  else if (b.id === 'merge' || b.id === 'merge2') merge(cur); else if (b.id === 'share') share(cur);
});
const toggleStars = () => { fan.stars = !fan.stars; $('#stars').setAttribute('aria-pressed', fan.stars); };

/* ---------- birleşme ve paylaşım ---------- */
const ov = $('#overlay'); const shut = () => { ov.hidden = true; ov.innerHTML = ''; };
function merge(c) {
  if (!c) return; ov.hidden = false; ov.innerHTML = `<button class="round x" data-x aria-label="Kapat">${I.x}</button><canvas id="mg" style="width:340px;height:340px;max-width:100%"></canvas><div class="meta" id="mt" style="opacity:0;transition:opacity .5s"><h2>${c.title}</h2><p class="sub">${c.period}, ${c.s.count} gün</p>${legend(c.s.shares, c.s.rest)}<div style="height:16px"></div><button class="gold" id="sh">Paylaş</button></div>`;
  const cv = $('#mg'), d = Math.min(2, devicePixelRatio || 1); cv.width = cv.height = 340 * d; const g = cv.getContext('2d'), step = Math.max(1, Math.ceil(c.recs.length / 40)), rs = c.recs.filter((_, i) => i % step === 0), im = rs.map(r => paintOrb(document.createElement('canvas'), r, 44)), big = paintOrb(document.createElement('canvas'), c.s, 230);
  const t0 = performance.now(); let rung = 0, chimed = false; const tick = () => {
    if (ov.hidden || !cv.isConnected) return; const t = calm ? 9 : (performance.now() - t0) / 1000; g.setTransform(d, 0, 0, d, 0, 0); g.clearRect(0, 0, 340, 340);
    const B = Math.max(0, Math.min(1, (t - 1.35) / 0.75)), s = B < 1 ? 1 - Math.pow(1 - B, 3) * Math.cos(B * 7) : 1; if (B > 0) { const r = 230 * s, sp = (1 - B) * 1.6; g.save(); g.translate(170, 170); g.rotate(sp); g.globalAlpha = Math.min(1, B * 2.5); g.drawImage(big, -r / 2, -r / 2, r, r); g.restore(); }
    im.forEach((m, i) => { const k = Math.max(0, Math.min(1, (t - i / im.length * 0.55) / 1.25)), e = k * k * k; if (k >= 1) { if (i >= rung) { rung = i + 1; if (i % 4 === 0) snd.clink(0.04, 1600 + i * 40); } return; } const a = i * 2.399 + e * 6.5, r = (60 + 92 * Math.sqrt((i + 0.5) / im.length)) * (1 - e), z = 42 * (1 - e * 0.55); g.drawImage(m, 170 + Math.cos(a) * r - z / 2, 170 + Math.sin(a) * r - z / 2, z, z); });
    if (t > 1.55 && !chimed) { chimed = true; if (!calm) snd.chime(); snd.buzz(20); $('#mt').style.opacity = 1; } if (t < 2.4) requestAnimationFrame(tick);
  }; tick(); ov.onclick = e => { if (e.target.closest('[data-x]')) shut(); if (e.target.closest('#sh')) share(c); };
}
function share(c) {
  if (!c) return; let names = true; ov.hidden = false; const draw = () => put(ov, `<button class="round x" data-x aria-label="Kapat">${I.x}</button><div class="story"><div><h3>${c.title}</h3><p class="sub center">${c.period}</p></div>${orb(c.s, 206)}<div>${names ? legend(c.s.shares, c.s.rest) : legend(c.s.shares, c.s.rest).split('<div class="legend">')[0]}<p class="sub center" style="margin-top:10px">Opalia</p></div></div><button class="chip" id="nm" aria-pressed="${names}">Duygu adlarını göster</button><p class="sub center">Notlar ve fotoğraflar karta hiçbir zaman eklenmez.</p>`);
  draw(); ov.onclick = e => { if (e.target.closest('[data-x]')) shut(); if (e.target.closest('#nm')) { names = !names; draw(); } };
}

/* ================= İksir stüdyosu ================= */
let ed = null;
function openStudio(id) { ed = null; $('#studio').hidden = false; $('#studio').scrollTop = 0; pickPotion(id || null); }
function pickPotion(id) { const p = id && store.potion(id); const [L, C, h] = hexToLch(p ? p.hex : '#7BE0C8'); ed = { id: p ? id : null, name: p ? p.name : '', h, s: Math.round(Math.min(1, C / 0.25) * 100), l: L }; renderStudio(); }
const edHex = () => legible(lchToHex([ed.l + (0.5 - ed.s / 100) * 0.02, 0.05 + ed.s / 100 * 0.21, ed.h]));
function renderStudio() {
  const el = $('#studio'), top = el.scrollTop, p = ed.id && store.potion(ed.id), e0 = p && EMOTIONS.find(e => e.id === p.id), demo = ['nese', 'sevgi', 'odak', 'uzgun'];
  put(el, `<header class="top"><div><h2>Kendi duygu sözlüğün</h2></div><button class="gold" data-done>Tamam</button></header>
<div class="card"><h3>${p ? 'İksiri düzenle' : 'Yeni iksir'}</h3><input type="text" id="pname" maxlength="18" placeholder="Duygunun adı, ör. Tatlı Telaş" value="${esc(ed.name)}" style="margin-top:10px" aria-label="Duygunun adı"><div class="mixer"><div class="wheel" id="wheel" tabindex="0" role="slider" aria-label="Renk tonu" aria-valuemin="0" aria-valuemax="359" aria-valuenow="${Math.round(ed.h)}"><canvas width="300" height="300" style="width:150px;height:150px"></canvas><span class="knob" id="knob"></span></div><div class="prev" id="prev"></div></div>
<label class="sub" for="sat">Doygunluk</label><input type="range" id="sat" min="0" max="100" value="${ed.s}"><label class="sub" for="lum">Parlaklık</label><input type="range" id="lum" min="52" max="92" value="${Math.round(ed.l * 100)}"><p class="why" id="why"></p>
<button class="gold wide" id="psave" style="margin-top:12px">${p ? 'Değişiklikleri kaydet' : 'Sözlüğe ve rafa ekle'}</button>${p ? `<div class="two" style="margin-bottom:0"><button class="ghost" id="arch">${p.off ? 'Rafa geri koy' : 'Arşivle'}</button><button class="ghost" id="newp">Yeni iksir</button></div>` : ''}</div>
<div class="card"><div class="sec" style="margin-top:0"><h3>Benim iksirlerim</h3><button id="reset">Varsayılana dön</button></div><div class="pots">${store.potions.map(p => `<button class="pot ${p.id === ed.id ? 'sel' : ''} ${p.off ? 'arch' : ''}" data-p="${p.id}" aria-label="${esc(p.name)} iksirini düzenle">${bottle(p.hex, p.shape)}<span>${esc(p.name)}</span></button>`).join('')}</div></div>
<div class="sec" style="margin:20px 18px 6px"><h3>Hazır paletler</h3></div><div class="themes">${THEMES.map(t => `<button class="theme" data-theme="${t.id}" aria-pressed="${store.theme === t.id}">${orb({ seed: 8, tex: 0, mix: demo.map((d, i) => ({ hex: themed(EMOTIONS.find(e => e.id === d).hex, t.id), r: [0.3, 0.28, 0.22, 0.2][i] })) }, 92)}<span>${t.name}</span><small>${t.note}</small><span class="sw">${EMOTIONS.map(e => `<i style="--c:${themed(e.hex, t.id)}"></i>`).join('')}</span></button>`).join('')}</div>
<p class="sub" style="padding:0 18px">Palet yalnızca elle düzenlemediğin varsayılan iksirleri değiştirir. Geçmiş küreler olduğu gibi kalır.</p>
<div class="card"><h3>Seri dokuları</h3><div class="texs" style="margin-top:10px">${TEXTURES.map((t, i) => `<div class="tex">${orb({ seed: 8, tex: i, mix: demo.map((d, j) => ({ hex: themed(EMOTIONS.find(e => e.id === d).hex, store.theme), r: [0.3, 0.28, 0.22, 0.2][j] })) }, 82)}${t.name}<small>${store.texOpen(i) ? 'Açık' : `${t.need} gün seri`}</small></div>`).join('')}</div></div>`);
  el.scrollTop = top; drawWheel(); preview(e0);
}
function drawWheel() { const c = $('#wheel canvas'), g = c.getContext('2d'); for (let a = 0; a < 360; a += 1) { g.beginPath(); g.arc(150, 150, 124, (a - 0.8) * Math.PI / 180, (a + 1.2) * Math.PI / 180); g.lineWidth = 46; g.strokeStyle = lchToHex([0.74, 0.17, a]); g.stroke(); } }
let prevRaf = 0;
function preview() {
  const hex = edHex(), a = ed.h * Math.PI / 180, k = $('#knob'); k.style.left = 75 + Math.cos(a) * 62 + 'px'; k.style.top = 75 + Math.sin(a) * 62 + 'px'; k.style.setProperty('--c', hex); $('#wheel').setAttribute('aria-valuenow', Math.round(ed.h));
  for (const id of ['sat', 'lum']) { const s = $('#' + id); s.style.setProperty('--c', hex); s.style.setProperty('--v', (s.value - s.min) / (s.max - s.min) * 100 + '%'); }
  cancelAnimationFrame(prevRaf); prevRaf = requestAnimationFrame(() => { if ($('#studio').hidden) return; const p = ed.id && store.potion(ed.id); put($('#prev'), orb({ seed: 21, tex: 0, mix: [{ hex, r: 1 }] }, 112) + bottle(hex, p ? p.shape : store.potions.length % 4)); });
  const near = store.shelf.filter(p => p.id !== ed.id).map(p => [distance(p.hex, hex), p]).sort((x, y) => x[0] - y[0])[0], base = ed.id && EMOTIONS.find(e => e.id === ed.id), w = $('#why');
  const close = near && near[0] < 0.07; w.classList.toggle('warn', !!close); w.textContent = close ? `Bu renk ${near[1].name} iksirine çok benziyor. Kürede karışabilir.` : base ? `${base.tone}: ${base.why}` : '';
}
{
  const el = $('#studio'); let drag = false; const hue = e => { const r = $('#wheel').getBoundingClientRect(); ed.h = (Math.atan2(e.clientY - r.top - r.height / 2, e.clientX - r.left - r.width / 2) * 180 / Math.PI + 360) % 360; preview(); };
  el.addEventListener('pointerdown', e => { if (e.target.closest('#wheel')) { drag = true; $('#wheel').setPointerCapture(e.pointerId); hue(e); } }); el.addEventListener('pointermove', e => { if (drag) hue(e); }); for (const n of ['pointerup', 'pointercancel']) el.addEventListener(n, () => { drag = false; });
  el.addEventListener('keydown', e => { if (e.target.id !== 'wheel') return; const d = { ArrowRight: 4, ArrowUp: 4, ArrowLeft: -4, ArrowDown: -4 }[e.key]; if (d) { e.preventDefault(); ed.h = (ed.h + d + 360) % 360; preview(); } });
  el.addEventListener('input', e => { if (e.target.id === 'pname') ed.name = e.target.value; if (e.target.id === 'sat') { ed.s = +e.target.value; preview(); } if (e.target.id === 'lum') { ed.l = e.target.value / 100; preview(); } });
  el.addEventListener('click', e => {
    const b = e.target.closest('button'); if (!b) return;
    if (b.dataset.done !== undefined) { el.hidden = true; refreshAll(); }
    else if (b.dataset.p) { pickPotion(b.dataset.p); el.scrollTo({ top: 0, behavior: calm ? 'auto' : 'smooth' }); }
    else if (b.dataset.theme) { store.setTheme(b.dataset.theme); snd.clink(0.07); pickPotion(ed.id); }
    else if (b.id === 'newp') pickPotion(null);
    else if (b.id === 'arch') { const p = store.potion(ed.id); if (!p.off && store.shelf.length < 2) return toast('Rafta en az bir iksir kalmalı'); p.off = !p.off; store.save(); renderStudio(); toast(p.off ? `${p.name} raftan kalktı, geçmiş kürelerde duruyor` : `${p.name} rafa döndü`); }
    else if (b.id === 'reset') { store.resetPotions(); store.save(); pickPotion(null); toast('Varsayılan iksirler geri geldi. Özel iksirlerin duruyor.'); }
    else if (b.id === 'psave') { const n = ed.name.trim(); if (!n) { $('#pname').focus(); return toast('Önce duyguna bir ad ver'); } if (ed.id) { const p = store.potion(ed.id), hx = edHex(); if (distance(hx, p.hex) > 0.012) p.hex = hx; p.name = n; if (!p.custom) p.edited = true; store.save(); renderStudio(); toast('Kaydedildi. Geçmiş küreler değişmedi.'); } else { const p = store.addPotion(n, edHex()); pickPotion(p.id); toast(`${n} rafa eklendi`); } }
  });
}

/* ================= Profil ================= */
const PARTNER = { seed: 4412, tex: 0, mix: [{ id: 'a', hex: '#FF66B0', r: 0.45 }, { id: 'b', hex: '#3CE3FA', r: 0.33 }, { id: 'c', hex: '#9478FF', r: 0.22 }] };
function renderProf() {
  const n = Object.keys(store.days).length, st = store.streak(), best = store.best(), nx = TEXTURES.find((t, i) => !store.texOpen(i)), mine = store.get(store.today), P = store.partner, his = P === 'o' || P === 'iki', both = mine && his;
  let pair; if (!store.paired) pair = `<h3>Eşleşme</h3><p class="sub">Tek bir kişiyle kürelerinizi paylaşın.</p><div class="code">A7K-92M</div><div class="two" style="margin-bottom:0"><button class="gold" data-pair>Davet paylaş</button><button class="ghost" data-pair>Kod gir</button></div>`;
  else {
    const joint = both && store.summary([mine, { ...PARTNER }], 77), msg = both ? 'Ortak Küre doğdu' : mine ? 'Partnerin bekleniyor' : his ? 'Partnerin doldurdu. Görmek için seninkini tamamla.' : 'Bugün ilk küreyi kim dökecek?';
    pair = `<h3>Eşleşme</h3><span class="sub">Birlikte 42. gün, 8 gün ortak seri</span><div class="duo"><div>${orb(mine, 96)}Sen</div>${both ? `<div class="joint">${orb(joint, 128)}<b>Ortak Küre</b></div>` : ''}<div><div class="${his && !both ? 'mist' : ''}">${orb(his ? PARTNER : null, 96)}</div>Partnerin</div></div><p class="center" style="margin-bottom:10px">${msg}</p>${both ? '' : mine ? '<button class="gold wide" id="light">Işık gönder</button>' : '<button class="gold wide" id="fill">Küreni doldur</button>'}<p class="sub center" style="margin-top:12px">Notların ve duygu isimlerin yalnızca cihazında kalır.</p>`;
  }
  const rows = [['Bildirimler', 'Günde tek hatırlatma', 'Bu ayar iOS sürümünde çalışacak'], ['İksir koleksiyonu', `${store.shelf.length} iksir`, 'studio'], ['Sesler', store.sound ? 'Açık' : 'Kapalı', 'sound'], ['Tema', 'Uzay', 'İlk sürümde tek tema: Uzay'], ['Gizlilik', 'Yalnızca cihazda', 'Partnere yalnızca renk, oran, doku ve paylaştığın şarkı gider'], ['iCloud yedekleme', 'Kapalı', 'Bu ayar iOS sürümünde çalışacak'], ['Prototip ayarları', '', 'lab']];
  put($('#prof'), `<header class="top"><h2>Profil</h2></header><div class="card"><div class="who">${I.astro}<h3>Profilim</h3><span class="sub">${n} küre</span></div><div class="stats"><div><b>${st}${I.flame}</b>Gün seri</div><div><b>${store.pass()}${I.snow}</b>Boş gün hakkı</div></div>${nx ? `<div class="prog"><i style="width:${Math.min(100, st / nx.need * 100)}%"></i></div><span class="sub">${nx.name} dokusuna ${Math.max(0, nx.need - st)} gün</span>` : `<p class="sub" style="margin-top:10px">Tüm dokular açık. En uzun serin ${best} gün.</p>`}</div><div class="card">${pair}</div><div class="card">${rows.map(r => `<button class="set" data-set="${r[2]}">${r[0]}<small>${r[1]}</small></button>`).join('')}</div>`);
}
$('#prof').addEventListener('click', e => { const b = e.target.closest('button'); if (!b) return;
  if (b.dataset.pair !== undefined) { store.paired = true; store.partner = 'yok'; store.save(); renderProf(); renderLab(); toast('Eşleşme örneği açıldı'); } else if (b.id === 'fill') enterPour();
  else if (b.id === 'light') { const [x, y] = at(b); for (let i = 0; i < 46; i++) spark(x, y, i % 3 ? '#ffd97a' : '#ffffff', 170, true); rings.push({ x, y, r: 60, t: 0 }); snd.chime(); b.disabled = true; b.textContent = 'Işığın yola çıktı'; }
  else if (b.dataset.set === 'studio') openStudio(); else if (b.dataset.set === 'sound') { store.sound = !store.sound; snd.setSound(store.sound); store.save(); renderProf(); } else if (b.dataset.set === 'lab') { openSheet(`<div class="sbody"><div class="sbar" style="margin-bottom:12px"><button class="round" data-close aria-label="Kapat">${I.x}</button><h3>Prototip ayarları</h3></div>${labHtml()}</div>`); sheet.oninput = null; sheet.onclick = ev => { if (ev.target.closest('[data-close]')) closeSheet(); else labClick(ev); }; } else if (b.dataset.set) toast(b.dataset.set); });

/* ================= Prototip kontrolleri ================= */
const labHtml = () => { const c = (k, v, t, on) => `<button class="chip" data-lab="${k}:${v}" ${on === undefined ? '' : `aria-pressed="${on}"`}>${t}</button>`, first = !Object.keys(store.days).length;
  return `<div class="labg"><b>Başlangıç</b><div class="chips">${c('data', 'ilk', 'İlk açılış')}${c('data', 'dolu', 'Dolu arşiv, bugün boş')}</div></div><div class="labg"><b>Partnerin durumu</b><div class="chips">${c('p', 'tek', 'Eşleşme yok', !store.paired)}${c('p', 'ben', 'Henüz doldurmadı', store.paired && !['o', 'iki'].includes(store.partner))}${c('p', 'o', 'Doldurdu', store.paired && ['o', 'iki'].includes(store.partner))}</div></div><div class="labg"><b>Dokular</b><div class="chips">${c('tex', 1, 'Tüm kilitleri aç', store.unlock)}</div></div><div class="labg"><b>Ses</b><div class="chips">${c('snd', 1, store.sound ? 'Açık' : 'Kapalı', store.sound)}</div></div>`; };
const renderLab = () => { $('#lab').innerHTML = labHtml(); };
function labClick(e) { const b = e.target.closest('[data-lab]'); if (!b) return; const [k, v] = b.dataset.lab.split(':');
  if (k === 'data') { closeSheet(); shut(); $('#studio').hidden = true; $('#tip').hidden = true; if (v === 'ilk') { store.days = {}; store.lastTex = 0; store.save(); } else store.demo(); loadToday(); S.y = nowY; S.m = nowM; renderLab(); v === 'ilk' ? enterPour() : (S.pouring = false, go('home')); return; }
  if (k === 'p') { store.paired = v !== 'tek'; store.partner = v; } if (k === 'tex') store.unlock = !store.unlock; if (k === 'snd') { store.sound = !store.sound; snd.setSound(store.sound); }
  store.save(); renderLab(); if (!sheet.hidden && sheet.contains(b)) closeSheet(); if (sheet.hidden && !air) refreshAll(); }
$('#lab').addEventListener('click', labClick);

/* ================= Olaylar ve açılış ================= */
$('#tabs').addEventListener('click', e => { const b = e.target.closest('[data-tab]'); if (b) go(b.dataset.tab); });
$('#home').addEventListener('click', e => { const b = e.target.closest('button'); if (!b) return;
  if (b.id === 'save') save(); else if (b.id === 'plus') openStudio(); else if (b.id === 'pairb') go('prof'); else if (b.id === 'orbhit') openDay(store.today); else if (b.id === 'leave') leavePour();
  else if (b.dataset.day) { if (b.dataset.day === store.today && S.pouring) return; openDay(b.dataset.day); } else if (b.dataset.q) { if (b.dataset.q === 'mix' && session.empty) enterPour(); else openEdit(b.dataset.q); } });
addEventListener('keydown', e => { if (e.key !== 'Escape') return; if (!ov.hidden) shut(); else if (!sheet.hidden) closeSheet(); else if (!$('#studio').hidden) { $('#studio').hidden = true; refreshAll(); } else if (S.pouring) leavePour(); });

function sky() {
  const c = $('#sky'), W = phone.clientWidth, H = phone.clientHeight, d = Math.min(2, devicePixelRatio || 1); c.width = W * d; c.height = H * d; const g = c.getContext('2d'); g.scale(d, d); let r = 11; const R = () => (r = (r * 16807) % 2147483647) / 2147483647;
  const b = g.createLinearGradient(0, 0, 0, H); b.addColorStop(0, '#141a4a'); b.addColorStop(0.5, '#0c1034'); b.addColorStop(1, '#080b22'); g.fillStyle = b; g.fillRect(0, 0, W, H);
  for (const [x, y, s, c1] of [[0.9, 0.16, 0.8, '86,62,170'], [0.02, 0.5, 0.75, '40,72,176'], [0.85, 0.85, 0.8, '92,50,140']]) { const n = g.createRadialGradient(x * W, y * H, 0, x * W, y * H, s * W); n.addColorStop(0, `rgba(${c1},.36)`); n.addColorStop(1, `rgba(${c1},0)`); g.fillStyle = n; g.fillRect(0, 0, W, H); }
  for (let i = 0; i < 150; i++) { g.fillStyle = `rgba(${R() < 0.2 ? '255,226,180' : '225,232,255'},${0.15 + R() * 0.6})`; g.beginPath(); g.arc(R() * W, R() * H, 0.4 + R() * 0.95, 0, 7); g.fill(); }
  g.strokeStyle = 'rgba(170,186,255,.13)'; g.fillStyle = 'rgba(210,222,255,.5)'; for (const pts of [[[0.06, 0.30], [0.15, 0.24], [0.24, 0.29], [0.21, 0.37]], [[0.78, 0.60], [0.88, 0.55], [0.95, 0.63], [0.86, 0.70], [0.78, 0.60]]]) { g.beginPath(); pts.forEach(([x, y], i) => g[i ? 'lineTo' : 'moveTo'](x * W, y * H)); g.stroke(); pts.forEach(([x, y]) => { g.beginPath(); g.arc(x * W, y * H, 1.5, 0, 7); g.fill(); }); }
}
const skyRO = new ResizeObserver(sky); skyRO.observe(phone);
if (!Object.keys(store.days).length) S.pouring = true;
renderLab(); go('home'); requestAnimationFrame(frame);
// Sayfa güncellenirse yazılmakta olan taslak kaybolmasın
window.claude?.hot?.snapshot?.(() => ({ note: S.draft.note, music: S.draft.music }));
window.claude?.hot?.ready?.(d => { for (const k of ['note', 'music']) if (d?.[k]) S.draft[k] = d[k]; if (S.tab === 'home') renderHome(); });
window.__opalia = { S, store, get session() { return session; }, get fan() { return fan; }, get air() { return air; } };
