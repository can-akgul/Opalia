// Kürenin renk alanı (görüntüden bağımsız mantık, Swift'e birebir taşınabilir).
//
// Her rengin bir "skor" yüzeyi vardır; bir noktada skoru en yüksek renk görünür.
// solve(), renk başına bir ofset bularak görünen alanı tam olarak istenen orana
// eşitler. Parmak yalnızca "warp" ızgarasını (hangi nokta nereden örneklenir)
// kaydırır; bu yüzden oran değişse de sarmalın biçimi korunur ve renkler
// hiçbir zaman ortalanıp çamurlaşmaz.

export const NOISE = 256;
export const GRID = 72;
export const EXT = 1.08;          // ızgara [-EXT, EXT] aralığını kaplar
export const MAX_COLORS = 6;

export function rng(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

// Döşenebilir, yumuşak gürültü dokusu. Değerler yaklaşık 0..1.
export const noiseData = (() => {
  const out = new Float32Array(NOISE * NOISE), r = rng(77);
  const smooth = t => t * t * t * (t * (t * 6 - 15) + 10);
  let amp = 1, sum = 0;
  for (const cells of [5, 11, 23]) {
    const ang = Float32Array.from({ length: cells * cells }, () => r() * Math.PI * 2);
    for (let y = 0; y < NOISE; y++) for (let x = 0; x < NOISE; x++) {
      const fx = x / NOISE * cells, fy = y / NOISE * cells;
      const ix = Math.floor(fx), iy = Math.floor(fy), dx = fx - ix, dy = fy - iy;
      const g = (i, j) => { const a = ang[((iy + j) % cells) * cells + (ix + i) % cells]; return Math.cos(a) * (dx - i) + Math.sin(a) * (dy - j); };
      const u = smooth(dx), v = smooth(dy);
      const top = g(0, 0) * (1 - u) + g(1, 0) * u, bot = g(0, 1) * (1 - u) + g(1, 1) * u;
      out[y * NOISE + x] += (top * (1 - v) + bot * v) * amp;
    }
    sum += amp; amp *= 0.34;
  }
  for (let i = 0; i < out.length; i++) out[i] = 0.5 + out[i] / sum * 0.95;
  return out;
})();

function noise(u, v) {
  u = (u - Math.floor(u)) * NOISE - 0.5; v = (v - Math.floor(v)) * NOISE - 0.5;
  const x = Math.floor(u), y = Math.floor(v), fx = u - x, fy = v - y, M = NOISE - 1;
  const a = noiseData[(y & M) * NOISE + (x & M)], b = noiseData[(y & M) * NOISE + ((x + 1) & M)];
  const c = noiseData[((y + 1) & M) * NOISE + (x & M)], d = noiseData[((y + 1) & M) * NOISE + ((x + 1) & M)];
  return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy;
}

// Shader'daki pattern() ile aynı formül.
export const params = seed => {
  const r = rng(seed * 2654435761);
  return { ox: r(), oy: r(), twist: (r() < 0.5 ? -1 : 1) * (1.7 + r() * 1.5), cx: (r() - 0.5) * 0.4, cy: (r() - 0.5) * 0.4, rot: r() * 6.283 };
};
const OFF = [[0, 0], [0.37, 0.61], [0.71, 0.23], [0.13, 0.83], [0.59, 0.41], [0.89, 0.09]];
export const OFFSETS = OFF;

export class Field {
  constructor(seed = 1, warp = null) {
    this.seed = seed; this.p = params(seed);
    this.warp = new Float32Array(GRID * GRID * 2);
    this.tmp = new Float32Array(GRID * GRID * 2);
    this.offs = new Float32Array(MAX_COLORS);
    this.touched = false; this.version = 0;
    warp ? this.unpack(warp) : this.reset();
  }
  // Cam küre merceği: ortası hafif büyük görünür.
  reset() {
    for (let j = 0, k = 0; j < GRID; j++) for (let i = 0; i < GRID; i++) {
      const x = (i / (GRID - 1) * 2 - 1) * EXT, y = (j / (GRID - 1) * 2 - 1) * EXT, l = 0.66 + 0.34 * (x * x + y * y);
      this.warp[k++] = x * l; this.warp[k++] = y * l;
    }
    this.touched = false; this.version++;
  }
  sample(x, y, out) {
    const g = Math.min(GRID - 1.001, Math.max(0, (x / EXT + 1) / 2 * (GRID - 1)));
    const h = Math.min(GRID - 1.001, Math.max(0, (y / EXT + 1) / 2 * (GRID - 1)));
    const i = g | 0, j = h | 0, fx = g - i, fy = h - j, k = (j * GRID + i) * 2, w = this.warp, r = GRID * 2;
    for (let c = 0; c < 2; c++)
      out[c] = (w[k + c] * (1 - fx) + w[k + 2 + c] * fx) * (1 - fy) + (w[k + r + c] * (1 - fx) + w[k + r + 2 + c] * fx) * fy;
  }
  // Sıvıyı (x,y) çevresinde (dx,dy) kadar iter.
  push(x, y, dx, dy, radius = 0.36) {
    const len = Math.hypot(dx, dy); if (len < 1e-5) return;
    const steps = Math.min(6, Math.ceil(len / 0.07)); dx /= steps; dy /= steps;
    const s = [0, 0];
    for (let n = 0; n < steps; n++) {
      const cx = x + dx * n, cy = y + dy * n;
      this.tmp.set(this.warp);
      for (let j = 0; j < GRID; j++) for (let i = 0; i < GRID; i++) {
        const px = (i / (GRID - 1) * 2 - 1) * EXT, py = (j / (GRID - 1) * 2 - 1) * EXT;
        const d2 = ((px - cx) ** 2 + (py - cy) ** 2) / (radius * radius);
        if (d2 > 5) continue;
        const r2 = px * px + py * py;
        let f = Math.exp(-d2 * 1.5) * 0.92, vx = dx * f, vy = dy * f;
        // Cam çeperinde akış içeri taşmaz, kenar boyunca döner.
        if (r2 > 0.35) { const k = Math.min(1, (r2 - 0.35) / 0.6), dot = (vx * px + vy * py) / r2; vx -= px * dot * k; vy -= py * dot * k; }
        this.sample(px - vx, py - vy, s);
        const k = (j * GRID + i) * 2; this.tmp[k] = s[0]; this.tmp[k + 1] = s[1];
      }
      [this.warp, this.tmp] = [this.tmp, this.warp];
    }
    this.touched = true; this.version++;
  }
  scores(x, y, n, out, s) {
    this.sample(x, y, s);
    const P = this.p; let qx = s[0] - P.cx, qy = s[1] - P.cy;
    const a = P.rot + P.twist * Math.exp(-(qx * qx + qy * qy) * 1.7), c = Math.cos(a), t = Math.sin(a);
    const rx = c * qx - t * qy, ry = t * qx + c * qy;
    const wx = noise(rx * 0.16 + P.oy, ry * 0.16 + P.ox) - 0.5, wy = noise(rx * 0.16 + P.ox + 0.5, ry * 0.16 + P.oy + 0.2) - 0.5;
    const ux = rx * 0.105 + wx * 0.16 + P.ox, uy = ry * 0.235 + wy * 0.16 + P.oy;
    for (let i = 0; i < n; i++) out[i] = noise(ux + OFF[i][0], uy + OFF[i][1]) + 0.11 * noise(x * 0.15 + OFF[i][1], y * 0.15 + OFF[i][0]);
  }
  // ratios: toplamı 1 olan dizi. plume: döküm sırasında yeni rengin aktığı bölge.
  solve(ratios, { level = 1, plume = null, iters = 8, cold = false, N = 40 } = {}) {
    const n = ratios.length; if (!n) return this.offs;
    if (cold) this.offs.fill(0);
    const S = this._S || (this._S = new Float32Array(40 * 40 * MAX_COLORS)), sc = [0, 0, 0, 0, 0, 0], s = [0, 0];
    const top = level * 2.04 - 1.02; let m = 0;
    for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) {
      const x = (i + 0.5) / N * 2 - 1, y = (j + 0.5) / N * 2 - 1;
      if (x * x + y * y > 0.99 || y > top) continue;
      this.scores(x, y, n, sc, s);
      if (plume && plume.i < n) sc[plume.i] += plumeAt(plume, x, y);
      for (let c = 0; c < n; c++) S[m++] = sc[c];
    }
    const cnt = m / n; if (!cnt) return this.offs;
    const T = 0.006, w = [0, 0, 0, 0, 0, 0], a = [0, 0, 0, 0, 0, 0];
    for (let it = 0; it < iters; it++) {
      a.fill(0);
      for (let k = 0; k < m; k += n) {
        let mx = -9; for (let c = 0; c < n; c++) { w[c] = S[k + c] + this.offs[c]; if (w[c] > mx) mx = w[c]; }
        let z = 0; for (let c = 0; c < n; c++) z += (w[c] = Math.exp((w[c] - mx) / T));
        for (let c = 0; c < n; c++) a[c] += w[c] / z;
      }
      let mean = 0;
      for (let c = 0; c < n; c++) {
        const step = (it < iters * 0.5 ? 0.06 : 0.025) * Math.log((ratios[c] + 2e-4) / (a[c] / cnt + 2e-4));
        this.offs[c] += Math.max(-0.14, Math.min(0.14, step)); mean += this.offs[c] / n;
      }
      for (let c = 0; c < n; c++) this.offs[c] -= mean;
    }
    return this.offs;
  }
  // Kalıcı kayıt: 24×24 kaydırma vektörü, bayt başına bir bileşen (1152 bayt).
  pack() {
    if (!this.touched) return null;
    const P = 24, out = new Int8Array(P * P * 2), s = [0, 0];
    for (let j = 0, k = 0; j < P; j++) for (let i = 0; i < P; i++) {
      const x = (i / (P - 1) * 2 - 1) * EXT, y = (j / (P - 1) * 2 - 1) * EXT;
      this.sample(x, y, s);
      out[k++] = Math.round(Math.max(-1, Math.min(1, (s[0] - x) / 2)) * 127);
      out[k++] = Math.round(Math.max(-1, Math.min(1, (s[1] - y) / 2)) * 127);
    }
    return Array.from(out);
  }
  unpack(d) {
    const P = 24;
    for (let j = 0, k = 0; j < GRID; j++) for (let i = 0; i < GRID; i++) {
      const g = Math.min(P - 1.001, i / (GRID - 1) * (P - 1)), h = Math.min(P - 1.001, j / (GRID - 1) * (P - 1));
      const a = g | 0, b = h | 0, fx = g - a, fy = h - b, q = (b * P + a) * 2;
      for (let c = 0; c < 2; c++) {
        const v = (d[q + c] * (1 - fx) + d[q + 2 + c] * fx) * (1 - fy) + (d[q + P * 2 + c] * (1 - fx) + d[q + P * 2 + 2 + c] * fx) * fy;
        this.warp[k++] = ((c ? j : i) / (GRID - 1) * 2 - 1) * EXT + v / 127 * 2;
      }
    }
    this.touched = true; this.version++;
  }
  snapshot() { return { warp: this.warp.slice(), touched: this.touched }; }
  restore(s) { this.warp.set(s.warp); this.touched = s.touched; this.version++; }
}

export const plumeAt = (p, x, y) => {
  const dy = y - p.y, w = 0.13 + Math.max(0, -dy) * 0.22;
  return p.k * 0.55 * Math.exp(-(x * x) / (w * w)) * Math.exp(-(dy * dy) / 0.55);
};
