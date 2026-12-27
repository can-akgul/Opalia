// Tüm sesler anlık sentezlenir; ses dosyası yoktur.
let ac = null, out = null, pour = null, on = true;
const boot = () => {
  if (!on) return false;
  if (!ac) { const C = window.AudioContext || window.webkitAudioContext; if (!C) return false; ac = new C(); out = ac.createGain(); out.gain.value = 0.5; out.connect(ac.destination); }
  if (ac.state === 'suspended') ac.resume().catch(() => {});
  return true;
};
const tone = (f, t0, dur, vol, type = 'sine', to = f) => {
  const o = ac.createOscillator(), g = ac.createGain(), t = ac.currentTime + t0;
  o.type = type; o.frequency.setValueAtTime(f, t); if (to !== f) o.frequency.exponentialRampToValueAtTime(to, t + dur);
  g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(vol, t + 0.004); g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
  o.connect(g).connect(out); o.start(t); o.stop(t + dur + 0.02);
};
export const buzz = ms => { try { navigator.vibrate?.(ms); } catch { /* yok */ } };
export const setSound = v => { on = v; if (!v) stopPour(); };
export function startPour() {
  if (!boot() || pour) return;
  const len = ac.sampleRate * 2, b = ac.createBuffer(1, len, ac.sampleRate), d = b.getChannelData(0);
  for (let i = 0, l = 0; i < len; i++) { l = l * 0.93 + (Math.random() * 2 - 1) * 0.07; d[i] = l * 3; }
  const s = ac.createBufferSource(), f = ac.createBiquadFilter(), g = ac.createGain();
  s.buffer = b; s.loop = true; f.type = 'bandpass'; f.frequency.value = 520; f.Q.value = 1.3; g.gain.value = 0;
  g.gain.linearRampToValueAtTime(0.5, ac.currentTime + 0.12); s.connect(f).connect(g).connect(out); s.start();
  pour = { s, f, g, next: 0 };
}
export function pourTick(level) {
  if (!pour) return; const t = ac.currentTime;
  pour.f.frequency.setTargetAtTime(420 + level * 950, t, 0.1);
  if (t > pour.next) { const f = 260 + level * 520 + Math.random() * 260; tone(f, 0, 0.07, 0.10, 'sine', f * 1.6); pour.next = t + 0.05 + Math.random() * 0.11; }
}
export function stopPour() { if (!pour) return; const p = pour, t = ac.currentTime; pour = null; p.g.gain.cancelScheduledValues(t); p.g.gain.setTargetAtTime(0, t, 0.05); p.s.stop(t + 0.35); }
export function clink(v = 0.12, f = 2100) { if (!boot()) return; tone(f, 0, 0.35, v); tone(f * 1.52, 0, 0.22, v * 0.5); tone(f * 2.31, 0, 0.12, v * 0.3); }
export function pop() { if (boot()) tone(320, 0, 0.09, 0.22, 'sine', 720); }
export function chime() { if (boot()) [523.25, 659.25, 783.99, 1046.5].forEach((f, i) => { tone(f, i * 0.09, 1.3, 0.11); tone(f * 2, i * 0.09, 0.7, 0.03); }); }
export function drop() { if (boot()) tone(480, 0, 0.12, 0.16, 'sine', 1150); }
export function rustle() { // kâğıt hışırtısı
  if (!boot()) return; const n = ac.sampleRate * 0.45, b = ac.createBuffer(1, n, ac.sampleRate), d = b.getChannelData(0);
  for (let i = 0; i < n; i++) { const t = i / n; d[i] = (Math.random() * 2 - 1) * Math.sin(Math.PI * t) ** 1.5 * (0.5 + 0.5 * Math.sin(t * 60 + Math.sin(t * 23) * 4)); }
  const s = ac.createBufferSource(), f = ac.createBiquadFilter(), g = ac.createGain(); s.buffer = b; f.type = 'highpass'; f.frequency.value = 2400; g.gain.value = 0.14; s.connect(f).connect(g).connect(out); s.start();
}
