// Gece göğü: çapraz geçen Samanyolu, koyu toz damarları ve yıldızlar. Görsel dosyası yok;
// açılışta bir kez çizilir, aynı ölçüde hep aynı gökyüzü çıkar.
const N = 256, T = new Float32Array(N * N);
{ let r = 7; for (let i = 0; i < T.length; i++) T[i] = (r = (r * 16807) % 2147483647) / 2147483647; }
const noise = (x, y) => {
  const i = Math.floor(x), j = Math.floor(y); let u = x - i, v = y - j; u *= u * (3 - 2 * u); v *= v * (3 - 2 * v);
  const a = i & 255, b = (i + 1) & 255, c = (j & 255) * N, d = ((j + 1) & 255) * N, p = T[c + a], q = T[d + a];
  return p + (T[c + b] - p) * u + (q + (T[d + b] - q) * u - p - (T[c + b] - p) * u) * v;
};
const fbm = (x, y, n) => { let s = 0, a = 0.5; for (; n--; a *= 0.5) { s += a * noise(x, y); const t = 1.6 * x + 1.2 * y; y = -1.2 * x + 1.6 * y + 9.7; x = t + 3.1; } return s; };
const step = (a, b, x) => { x = Math.max(0, Math.min(1, (x - a) / (b - a))); return x * x * (3 - 2 * x); };

const CORE = 0.60; // çekirdeğin ekran yüksekliğindeki yeri
const axis = v => 0.30 + 0.62 * step(-0.15, 1.15, v) + 0.05 * Math.sin(v * 5); // kuşağın ekseni, genişliğe oranla
const across = (u, v) => (u - axis(v)) * 0.88;

function milkyWay(w, h) {
  const c = document.createElement('canvas'); c.width = w; c.height = h; const g = c.getContext('2d'), im = g.createImageData(w, h), o = im.data; let seed = 99;
  for (let y = 0, k = 0; y < h; y++) for (let x = 0; x < w; x++, k += 4) {
    const u = x / w, v = y / h, X = u * 3, Y = v * 3 * h / w, bend = fbm(X * 0.9, Y * 0.9, 3) - 0.45, d = across(u, v) + bend * 0.20;
    const core = Math.exp(-(((v - CORE) / 0.17) ** 2)), wide = Math.exp(-((d / 0.34) ** 2)), band = Math.exp(-((d / (0.13 + 0.05 * core)) ** 2));
    let R = 3 + 9 * wide, G = 3 + 8.4 * wide, B = 4.5 + 8.6 * wide;
    if (band > 0.01) {
      const cloud = fbm(X * 2.6 + bend * 2, Y * 2.6, 6), lane = fbm(X * 2.1 + 40 + bend * 3, Y * 1.7 + 11, 6), fine = fbm(X * 7 + 5, Y * 7 + 80, 4);
      const dust = step(0.44, 0.60, lane + 0.13 * Math.exp(-(((d + 0.02) / 0.06) ** 2)) + (fine - 0.47) * 0.22), lum = band * (0.35 + 1.5 * step(0.26, 0.74, cloud)) * (1 - 0.88 * dust), hot = lum * core * step(0.38, 0.66, cloud);
      R += lum * 27 + hot * 74 + dust * band * 5; G += lum * 22 + hot * 37 + dust * band * 1.5; B += lum * 20 + hot * 27 - dust * band * 1.5;
    }
    const j = (seed = (seed * 16807) % 2147483647) / 2147483647 - 0.5; o[k] = R + j; o[k + 1] = G + j; o[k + 2] = B + j; o[k + 3] = 255; // küçük gürültü renk basamaklarını gizler
  }
  g.putImageData(im, 0, 0); return c;
}

export function paintSky(c, W, H, d) {
  c.width = W * d; c.height = H * d; const g = c.getContext('2d'); g.scale(d, d); g.imageSmoothingQuality = 'high';
  g.drawImage(milkyWay(Math.round(W * 0.7), Math.round(H * 0.7)), 0, 0, W, H);
  let r = 4211; const R = () => (r = (r * 16807) % 2147483647) / 2147483647, n = Math.round(W * H / 520);
  for (let i = 0; i < n; i++) {
    let x = R(), y = R(); const near = R() < 0.35; if (near) x = axis(y) + (R() + R() - 1) * 0.26; // kuşağa yakın yerler daha kalabalık
    const m = R() ** 16, t = R(), s = 0.30 + m * 0.75; g.fillStyle = `rgba(${t < 0.12 ? '255,196,150' : t < 0.34 ? '176,202,255' : '244,244,250'},${(0.16 + 0.26 * R() + m * 0.62).toFixed(2)})`;
    g.beginPath(); g.arc(x * W, y * H, s, 0, 7); g.fill();
    if (m > 0.72) { const q = g.createRadialGradient(x * W, y * H, 0, x * W, y * H, 5); q.addColorStop(0, 'rgba(210,222,255,.20)'); q.addColorStop(1, 'rgba(210,222,255,0)'); g.fillStyle = q; g.fillRect(x * W - 5, y * H - 5, 10, 10); }
  }
}
