// İlk açılış: ad ve yaş sorulur, sonra ilk küre gerçek ekranda birlikte doldurulur.
// Anlatım kullanıcının yaptığını izler; adımlar düğmeyle değil, hareketi yapınca ilerler.
import { I } from './icons.js';

const AGE = { min: 7, max: 99, first: 25 }, NAME = 16, STIR = 1.6; // STIR: küre yarıçapı cinsinden parmak yolu
const STEPS = ['pour', 'blend', 'stir', 'save'];
const TEXT = {
  pour: ['En çok ne hissettin?', 'O şişeye basılı tut, küreye dökülsün.'],
  blend: ['Yanına bir duygu daha', 'Bugüne karışan ne varsa onu da dök.', 'Bu kadar yeter'],
  stir: ['Şimdi karıştır', 'Parmağını kürenin üstünde gezdir.', 'Geç'],
  save: ['Küren hazır', 'Kaydet’e dokun, bugünün yerine uçsun.'],
};
const HAND = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M9.2 11V4.300a1.700 1.700 0 0 1 3.400 0V9.600l5.300 1.100a2.300 2.300 0 0 1 1.800 2.600l-.7 4.500a4 4 0 0 1-4 3.400h-2.600a4 4 0 0 1-3.200-1.600L5.500 14.800a1.500 1.500 0 0 1 2.300-1.900l1.400 1.300z"/></svg>';
const clamp = (v, a, b) => Math.min(b, Math.max(a, v)), smooth = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

/* Hangi adımda olduğumuzu yalnızca kürenin haline bakarak bulur. */
export class GuideSteps {
  step = 'pour';
  observe({ colors, pouring, stirred, saved }) {
    if (saved) return this.#to('farewell');
    if (pouring || this.step === 'farewell') return false;
    if (!colors) return this.#to('pour'); // geri alınıp boşaldıysa başa döner
    if (this.step === 'pour') return this.#to('blend');
    if (this.step === 'blend' && colors > 1) return this.#to('stir');
    if (this.step === 'stir' && stirred > STIR) return this.#to('save');
    return false;
  }
  skip() { return this.step === 'blend' ? this.#to('stir') : this.step === 'stir' ? this.#to('save') : false; }
  #to(s) { if (s === this.step) return false; this.step = s; return true; }
}

/* Yatay yaş kadranı: sürükle, dokun, tekerlek ya da ok tuşları. */
class AgeDial {
  #gap = 58; #x; #v = 0; #drag = null; #goal = null; #last = null;
  constructor(el, value, tick) {
    this.el = el; this.tick = tick; this.value = value; this.#x = value;
    el.innerHTML = Array.from({ length: AGE.max - AGE.min + 1 }, (_, i) => `<span>${i + AGE.min}</span>`).join(''); this.cells = [...el.children];
    el.onpointerdown = e => { el.setPointerCapture(e.pointerId); this.#drag = { x: e.clientX, from: this.#x, moved: false, t: performance.now() }; this.#goal = null; this.#v = 0; };
    el.onpointermove = e => { const d = this.#drag; if (!d) return; if (Math.abs(e.clientX - d.x) > 5) d.moved = true; const n = d.from - (e.clientX - d.x) / this.#gap, now = performance.now(); this.#v = this.#v * .6 + (n - this.#x) / Math.max(.004, (now - d.t) / 1000) * .4; d.t = now; this.#x = clamp(n, AGE.min - .4, AGE.max + .4); };
    el.onpointerup = el.onpointercancel = e => { const d = this.#drag; if (!d) return; this.#drag = null; if (performance.now() - d.t > 80) this.#v = 0; const b = el.getBoundingClientRect(); this.#aim(d.moved ? this.#x + this.#v * .18 : this.#x + (e.clientX - b.left - b.width / 2) / this.#gap); };
    el.onwheel = e => { e.preventDefault(); this.#aim((this.#goal ?? this.#x) + Math.sign(e.deltaY || e.deltaX)); };
    el.onkeydown = e => { const k = { ArrowRight: 1, ArrowUp: 1, ArrowLeft: -1, ArrowDown: -1, PageUp: 10, PageDown: -10 }[e.key]; if (k) { e.preventDefault(); this.#aim(this.value + k); } };
    this.step(0);
  }
  #aim(v) { this.#goal = clamp(Math.round(v), AGE.min, AGE.max); }
  step(dt) {
    if (this.#goal !== null) this.#x += (this.#goal - this.#x) * (1 - Math.exp(-dt * 13));
    if (this.#last !== null && Math.abs(this.#last - this.#x) < .0005) return; this.#last = this.#x;
    const v = clamp(Math.round(this.#x), AGE.min, AGE.max); if (v !== this.value) { this.value = v; this.tick(); }
    this.el.setAttribute('aria-valuenow', this.value);
    this.cells.forEach((c, i) => { const d = i + AGE.min - this.#x, a = Math.abs(d); c.style.visibility = a > 4 ? 'hidden' : 'visible'; if (a > 4) return; const k = Math.max(0, 1 - a); c.style.transform = `translateX(${d * this.#gap}px) scale(${1 + k * .9})`; c.style.opacity = clamp(1 - a * .27, 0, 1); c.style.color = k > .5 ? 'var(--gold)' : ''; });
  }
}

export class Onboarding {
  #steps = null; #dial = null; #clock = 0; #question = ''; #farewell = false;
  /* scene: uygulamanın verdiği kancalar { keepOrb, begin, finish, state, orb, bottles, saveButton, slot, glow, tick, still } */
  constructor(phone, store, scene) {
    Object.assign(this, { phone, store, scene });
    this.ask = document.createElement('section'); this.ask.className = 'ask1'; this.ask.hidden = true;
    this.card = document.createElement('div'); this.card.className = 'coach'; this.card.hidden = true; this.card.setAttribute('role', 'status');
    this.hint = document.createElement('div'); this.hint.className = 'hand'; this.hint.innerHTML = `<i></i>${HAND}`; this.hint.hidden = true;
    phone.append(this.ask, this.hint, this.card);
  }
  get asking() { return !!this.#question; }
  get guiding() { return !!this.#steps; }
  get active() { return this.asking || this.guiding; }
  get name() { return this.store.person?.name || ''; }

  /* Uygulama yarıda kapandıysa kaldığı yerden sürer. */
  resume() { this.reset(); if (this.store.stage === 'welcome') this.#show('name'); else if (this.store.stage === 'orb') this.#guide(); }
  reset() { this.#question = ''; this.#steps = null; this.#farewell = false; this.#dial = null; this.ask.hidden = this.card.hidden = this.hint.hidden = true; this.phone.classList.remove('asking', 'guided'); delete this.phone.dataset.step; }

  /* ---------- sorular ---------- */
  #show(q) {
    this.#question = q; this.#dial = null; this.scene.keepOrb(() => this.phone.classList.add('asking')); this.ask.hidden = false;
    const n = esc(this.name), P = this.store.person || {};
    const html = {
      name: `<h2>Merhaba.<br>Sana nasıl seslenelim?</h2><input id="obName" type="text" maxlength="${NAME}" autocomplete="given-name" autocapitalize="words" spellcheck="false" enterkeyhint="next" placeholder="Adın" aria-label="Adın" value="${n}"><div class="row"><button class="gold" data-next>Devam</button></div><button class="skip" data-skip>Geç</button>`,
      age: `<h2>${n ? `Memnun olduk, ${n}.<br>` : ''}Kaç yaşındasın?</h2><div class="dial" role="slider" tabindex="0" aria-label="Yaşın" aria-valuemin="${AGE.min}" aria-valuemax="${AGE.max}"></div><div class="row"><button class="gold" data-next>Devam</button></div><button class="skip" data-skip>Geç</button>`,
      ready: `<h2>${n ? `Hadi ${n}, ilk` : 'Hadi, ilk'} küremizi birlikte dolduralım</h2><p>Bugün hissettiklerin renk olup bu kürede toplanacak.</p><div class="row"><button class="gold" data-next>Başlayalım</button></div>`,
    }[q];
    this.ask.innerHTML = `<div class="q">${html}</div>${q === 'ready' ? '' : `<p class="lock">${I.lock}Adın ve yaşın yalnızca bu telefonda kalır.</p>`}`;
    const next = this.ask.querySelector('[data-next]'), input = this.ask.querySelector('input'), dial = this.ask.querySelector('.dial');
    if (input) { const ok = () => { next.disabled = !input.value.trim(); }; input.oninput = ok; ok(); input.onkeydown = e => { if (e.key === 'Enter' && !next.disabled) next.click(); }; input.focus({ preventScroll: true }); }
    if (dial) { this.#dial = new AgeDial(dial, P.age || AGE.first, () => this.scene.tick()); dial.focus({ preventScroll: true }); }
    next.onclick = () => this.#answer(q, input ? input.value.trim() : this.#dial?.value);
    const skip = this.ask.querySelector('[data-skip]'); if (skip) skip.onclick = () => this.#answer(q, null);
  }
  #answer(q, value) {
    if (q === 'ready') { this.store.stage = 'orb'; this.store.save(); return this.#guide(); }
    const p = { ...this.store.person }; if (value) p[q] = value; else delete p[q]; this.store.person = p; this.store.save();
    if (value) this.scene.glow();
    const el = this.ask.firstElementChild; el.classList.add('out'); setTimeout(() => { if (this.#question === q) this.#show(q === 'name' ? 'age' : 'ready'); }, this.scene.still ? 0 : 240);
  }

  /* ---------- birlikte doldurma ---------- */
  #guide() {
    this.#question = ''; this.ask.hidden = true; this.#steps = new GuideSteps(); this.#clock = 0; this.scene.keepOrb(() => { this.phone.classList.remove('asking'); this.phone.classList.add('guided'); });
    this.scene.begin(); this.#write();
  }
  #write() {
    const s = this.#steps.step; this.phone.dataset.step = s; this.#clock = 0; this.card.hidden = false;
    if (s === 'farewell') { this.phone.classList.remove('guided'); this.card.className = 'coach end'; this.card.innerHTML = `<div class="ct"><b>${this.name ? `İlk küren yerinde, ${esc(this.name)}` : 'İlk küren yerinde'}</b><span>Her gün yenisini doldurursun, haftan yukarıda birikir.</span></div><button class="gold" id="obDone">Tamam</button>`; this.card.querySelector('button').onclick = () => this.end(); return; }
    const [title, detail, skip] = TEXT[s], k = STEPS.indexOf(s);
    this.card.className = 'coach'; this.card.innerHTML = `<div class="ct"><b>${title}</b><span>${detail}</span></div><div class="cb"><span class="dots" aria-label="Adım ${k + 1} / ${STEPS.length}">${STEPS.map((_, i) => `<i class="${i < k ? 'ok' : i === k ? 'on' : ''}"></i>`).join('')}</span>${skip ? `<button class="skip">${skip}</button>` : ''}</div>`;
    const b = this.card.querySelector('.skip'); if (b) b.onclick = () => { if (this.#steps.skip()) this.#write(); };
  }
  /* Bitince ya da dökümden vazgeçince sade ekrana dönülür, bir daha açılmaz. */
  end() { if (!this.guiding) return; const seen = this.#steps.step === 'farewell'; this.reset(); this.store.stage = 'done'; this.store.save(); this.scene.finish(seen); }

  frame(dt) {
    this.#dial?.step(dt); if (!this.guiding) return;
    const st = this.scene.state(), s = this.#steps; this.#clock += dt;
    if (s.observe(st)) { this.#write(); this.scene.tick(); }
    // Şişe havadayken ve kayıt uçuşu sürerken anlatım çekilir.
    if (s.step !== 'farewell') this.card.classList.toggle('away', st.flying || st.pouring);
    this.#point(s.step, st, this.#clock);
  }
  /* Parmak ne yapılacağını gösterir; kullanıcı dokununca çekilir. */
  #point(step, st, t) {
    const h = this.hint, show = !st.touching && !st.flying && ['pour', 'blend', 'stir'].includes(step) && t > .7; h.hidden = !show; if (!show) { if (st.touching) this.#clock = 0; return; }
    t -= .7; const still = this.scene.still; let x, y, press, alpha;
    if (step === 'stir') {
      const o = this.scene.orb(), a = still ? .6 : t * 2.1; x = o.x + Math.cos(a) * o.r * .5; y = o.y + Math.sin(a * 2) * o.r * .26; press = 1; alpha = smooth(0, .4, t);
    } else { // her turda başka bir şişeye uğrar: seçim kullanıcının
      const list = this.scene.bottles(), T = 2.3, k = still ? .5 : (t % T) / T, b = list[(still ? 0 : Math.floor(t / T) * 2) % list.length]; if (!b) { h.hidden = true; return; }
      press = smooth(.14, .26, k) * (1 - smooth(.80, .90, k)); alpha = smooth(0, .12, k) * (1 - smooth(.88, 1, k)); x = b.x; y = b.y + (1 - press) * 16;
      h.style.setProperty('--fill', smooth(.24, .80, k));
    }
    h.classList.toggle('trace', step === 'stir'); h.style.opacity = alpha; h.style.transform = `translate(${x}px,${y}px)`; h.style.setProperty('--press', press);
  }
}
