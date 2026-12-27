// Duygu kütüphanesi, tema dönüşümleri ve algısal renk (OKLCH) yardımcıları.

export const EMOTIONS = [
  { id: 'nese',    name: 'Neşe',    hex: '#FFD03A', tone: 'Altın sarısı',    why: 'Aydınlık, hafiflik, içten gelen gülüş' },
  { id: 'heyecan', name: 'Heyecan', hex: '#FF8A1F', tone: 'Turuncu',         why: 'Yükselen nabız, sabırsız enerji' },
  { id: 'umut',    name: 'Umut',    hex: '#FFD0B8', tone: 'Şafak şeftalisi', why: 'Gün doğumu, usulca açılan ihtimal' },
  { id: 'sevgi',   name: 'Sevgi',   hex: '#FF66B0', tone: 'Gül pembesi',     why: 'Yakınlık, şefkat, sıcak bağ' },
  { id: 'gurur',   name: 'Gurur',   hex: '#DB5CFF', tone: 'Ametist',         why: 'Başarmanın dik duruşu, kendine saygı' },
  { id: 'huzur',   name: 'Huzur',   hex: '#10B87A', tone: 'Zümrüt',          why: 'Güven, dinginlik, yavaşlayan nefes' },
  { id: 'odak',    name: 'Odak',    hex: '#3CE3FA', tone: 'Camgöbeği',       why: 'Berrak zihin, akışta olma' },
  { id: 'yorgun',  name: 'Yorgun',  hex: '#9478FF', tone: 'Lavanta',         why: 'Ağırlaşan beden, sönen ışık' },
  { id: 'ozlem',   name: 'Özlem',   hex: '#AFC3DE', tone: 'Sisli gümüş mavi',why: 'Uzaktaki bir şeye bakmak, nostalji' },
  { id: 'uzgun',   name: 'Üzgün',   hex: '#1F50F2', tone: 'Derin kobalt',    why: 'İçe çöken ağırlık, derin su' },
  { id: 'kaygi',   name: 'Kaygı',   hex: '#9CCB12', tone: 'Asit yeşili',     why: 'Diken üstünde olma, ekşi bir huzursuzluk' },
  { id: 'ofke',    name: 'Öfke',    hex: '#E8203A', tone: 'Kızıl',           why: 'Isı, basınç, taşma noktası' },
];

const pull = (h, to, k) => { const d = ((to - h + 540) % 360) - 180; return (h + d * k + 360) % 360; };

export const THEMES = [
  { id: 'kozmik', name: 'Canlı Kozmik',  note: 'Tam doygun, yüksek kontrast', f: c => c },
  { id: 'pastel', name: 'Yumuşak Pastel', note: 'Açık, sütlü, sakin',          f: ([l, c, h]) => [0.80 + (l - 0.72) * 0.60, c * 0.68, h] },
  { id: 'gece',   name: 'Derin Gece',    note: 'Koyu mücevher tonları',       f: ([l, c, h]) => [l * 0.84, c * 0.95, h] },
  { id: 'kutup',  name: 'Kutup Işığı',   note: 'Serin, buzlu parıltı',        f: ([l, c, h]) => [l * 0.94 + 0.05, c * 0.88, pull(h, 215, 0.10)] },
  { id: 'gunbat', name: 'Gün Batımı',    note: 'Sıcak, kehribar ışık',        f: ([l, c, h]) => [l * 0.95 + 0.01, c * 0.95, pull(h, 35, 0.12)] },
];

/* ---------- renk matematiği ---------- */
const lin = v => (v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4);
const gam = v => (v <= 0.0031308 ? v * 12.92 : 1.055 * v ** (1 / 2.4) - 0.055);
const cb = Math.cbrt;

export const hexToRgb = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16) / 255);
export const rgbToHex = c => '#' + c.map(v => Math.round(Math.min(1, Math.max(0, v)) * 255).toString(16).padStart(2, '0')).join('').toUpperCase();

export function rgbToLab(rgb) {
  const [r, g, b] = rgb.map(lin);
  const l = cb(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
  const m = cb(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
  const s = cb(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  return [0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s,
          1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s,
          0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s];
}
function labToLinear([L, a, b]) {
  const l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3;
  const m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3;
  const s = (L - 0.0894841775 * a - 1.291485548 * b) ** 3;
  return [4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
          -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
          -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s];
}
export function hexToLch(hex) {
  const [L, a, b] = rgbToLab(hexToRgb(hex));
  return [L, Math.hypot(a, b), (Math.atan2(b, a) * 180 / Math.PI + 360) % 360];
}
// Gamut dışına taşarsa parlaklığı koruyup yalnızca doygunluğu kısar.
export function lchToHex([L, C, h]) {
  const t = h * Math.PI / 180;
  let c = C;
  for (let i = 0; i < 40; i++) {
    const rgb = labToLinear([L, c * Math.cos(t), c * Math.sin(t)]);
    if (rgb.every(v => v > -0.002 && v < 1.002)) return rgbToHex(rgb.map(v => gam(Math.min(1, Math.max(0, v)))));
    c *= 0.96;
  }
  return rgbToHex([L, L, L]);
}
export const themed = (hex, themeId) => {
  const t = THEMES.find(x => x.id === themeId) || THEMES[0];
  return t.id === 'kozmik' ? hex : lchToHex(t.f(hexToLch(hex)));
};
export const distance = (a, b) => {
  const A = rgbToLab(hexToRgb(a)), B = rgbToLab(hexToRgb(b));
  return Math.hypot(A[0] - B[0], A[1] - B[1], A[2] - B[2]);
};
// Çok koyu ya da gri özel renkleri camda okunacak kadar yukarı çeker (karar 11B).
export function legible(hex) {
  const [L, C, h] = hexToLch(hex);
  const out = [Math.min(0.93, Math.max(0.56, L)), Math.max(0.055, C), h];
  return out[0] === L && out[1] === C ? hex : lchToHex(out);
}
export const inkOn = hex => (hexToLch(hex)[0] > 0.66 ? '#10142B' : '#FFFFFF');

/* Renk körlüğü benzetimi (Machado 2009, tam şiddet) */
const CVD = {
  protan: [0.152286, 1.052583, -0.204868, 0.114503, 0.786281, 0.099216, -0.003882, -0.048116, 1.051998],
  deutan: [0.367322, 0.860646, -0.227968, 0.280085, 0.672501, 0.047413, -0.01182, 0.04294, 0.968881],
  tritan: [1.255528, -0.076749, -0.178779, -0.078411, 0.930809, 0.147602, 0.004733, 0.691367, 0.3039],
};
export function simulate(hex, kind) {
  const m = CVD[kind], c = hexToRgb(hex).map(lin);
  return rgbToHex([0, 3, 6].map(i => gam(Math.min(1, Math.max(0, m[i] * c[0] + m[i + 1] * c[1] + m[i + 2] * c[2])))));
}
