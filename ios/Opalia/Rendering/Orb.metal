// Cam küre. Desen formülü OpaliaCore/ColorField ile aynıdır.
#include <metal_stdlib>
#include "ShaderTypes.h"
#include "Lighting.h"
using namespace metal;

constant float gridCount = 72., gridExtent = 1.08;
constexpr sampler noiseSampler(filter::linear, address::repeat);
constexpr sampler warpSampler(filter::linear, address::clamp_to_edge);

static float hash21(float2 p) {
    p = fract(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

static float2 spin(float2 p, float a) {
    float c = cos(a), s = sin(a);
    return float2(c * p.x - s * p.y, s * p.x + c * p.y);
}

/// Dört kollu yıldız parıltısı
static float glint(float2 d, float size) {
    d /= size;
    float r = length(d);
    return exp(-r * r * 7.) * 1.2 + exp(-abs(d.x) * 26.) * exp(-abs(d.y) * 3.2) * .8 + exp(-abs(d.y) * 26.) * exp(-abs(d.x) * 3.2) * .8;
}

static float starDust(float2 q, float density, float time) {
    float2 s = q * density, cell = floor(s), f = fract(s) - .5;
    float h = hash21(cell + density);
    if (h < .72) return 0.;
    float2 o = (float2(hash21(cell + 3.1), hash21(cell + 7.7)) - .5) * .5;
    float twinkle = .35 + .65 * pow(.5 + .5 * sin(time * (.8 + h * 1.6) + h * 50.), 2.);
    return glint(f - o, .10 + .34 * pow(fract(h * 31.), 3.)) * twinkle * (1. - smoothstep(.3, .5, max(abs(f.x), abs(f.y))));
}

/// Camın içinde süzülen yuvarlak toz tanecikleri. Her biri kendi hücresinde ağır ağır salınır.
static float motes(float2 q, float density, float pixel, float time) {
    float2 s = q * density, cell = floor(s);
    float h = hash21(cell + density * 1.7);
    if (h < .55) return 0.;
    float2 o = (float2(hash21(cell + 5.3), hash21(cell + 9.1)) - .5) * .5 + .14 * float2(sin(time * .23 + h * 40.), cos(time * .19 + h * 70.));
    float size = (.0035 + .0075 * pow(fract(h * 23.), 4.)) + pixel * .6;
    float d = length(fract(s) - .5 - o) / density / size, twinkle = .45 + .55 * (.5 + .5 * sin(time * (.5 + h) + h * 60.));
    return (exp(-d * d * 1.6) + .16 * exp(-d * .9)) * twinkle * (.35 + .65 * fract(h * 47.)) * (1. - smoothstep(4., 6., d));
}

/// Işık gibi üst üste biner: karışım koyulaşmaz, çamurlaşmaz.
static float3 screen(float3 a, float3 b) { return 1. - (1. - min(a, 1.)) * (1. - min(b, 1.)); }

/// Gölge griye değil, rengin koyu haline iner.
static float3 shade(float3 c, float k) {
    k = max(k, -.05);
    float3 deep = c * c * float3(.60, .56, .60) + float3(.008, .009, .013);
    return k < 1. ? mix(deep, c, k) : mix(c, float3(1.), (k - 1.) * .8);
}

/// Bir noktadaki boya: karışmış renk, en baskın iki renk arasındaki fark ve desen koordinatı.
struct Wash { float3 color; float gap; float2 uv; };

struct Orb {
    constant OrbUniforms &u;
    texture2d<float> noise, warp;

    float n(float2 p) const { return noise.sample(noiseSampler, p, level(0)).r; }

    /// Renkler skorlarına göre sulu boya gibi iç içe geçer. En yüksek skor yine baskındır, oranlar korunur.
    Wash wash(float2 p) const {
        float2 q = warp.sample(warpSampler, (p / gridExtent * .5 + .5) * ((gridCount - 1.) / gridCount) + .5 / gridCount, level(0)).rg - u.center;
        q = spin(q, u.swirl.w + u.swirl.z * exp(-dot(q, q) * 1.7));
        float2 w = float2(n(q * .16 + u.swirl.yx), n(q * .16 + u.swirl.xy + float2(.5, .2))) - .5;
        Wash out;
        out.uv = q * float2(.105, .235) + w * .16 + u.swirl.xy;
        float scores[6], best = -9., next = -9.;
        for (int i = 0; i < u.colorCount; i++) {
            float s = n(out.uv + u.origins[i]) + .11 * n(p * .15 + u.origins[i].yx) + u.offsets[i];
            if (i == int(u.plume.x)) {
                float dy = p.y - u.plume.z, wd = .13 + max(0., -dy) * .22;
                s += u.plume.y * .55 * exp(-p.x * p.x / (wd * wd)) * exp(-dy * dy / .55);
            }
            scores[i] = s;
            if (s > best) { next = best; best = s; }
            else if (s > next) { next = s; }
        }
        out.gap = u.colorCount > 1 ? best - next : .2;

        float feather = mix(.022, .058, smoothstep(.34, .66, n(out.uv * float2(.8, 1.5) + .57))) * (u.texture == 1 ? 1.3 : 1.), total = 0.;
        float3 energy = float3(0.), dark = float3(1.);
        for (int i = 0; i < u.colorCount; i++) {
            float weight = exp((scores[i] - best) / feather);
            float3 c = u.colors[i];
            energy += c * c * weight;
            dark *= 1. - c * weight;
            total += weight;
        }
        // Renklerin içi saf kalır; yalnızca kesiştikleri yerde ışık gibi toplanırlar.
        float seam = 1. - 1. / max(total, 1.);
        out.color = mix(sqrt(energy / max(total, 1e-4)), 1. - dark, .75 * seam);
        out.color = max(mix(float3(dot(out.color, float3(.30, .59, .11))), out.color, 1. + .45 * seam), 0.);
        return out;
    }

    /// Işıksız sıvı. `density` sıvının o noktadaki örtücülüğüdür; ince yerlerinden arkası görünür.
    float3 liquid(float2 p, float z, thread float &density, thread float &metalness) const {
        float2 b = p + .010 * float2(sin(u.time * .5 + p.y * 4.), cos(u.time * .43 + p.x * 4.));
        Wash front = wash(b), deep = wash(b * .80 - u.tilt * .05 * z);
        float2 uv = front.uv;
        float3 c = sqrt(mix(front.color * front.color, deep.color * deep.color, .14 * z)); // arkadaki katman derinlik verir

        // Geniş sis dalgaları ve belli belirsiz ipek
        float mist = smoothstep(.30, .70, n(uv * float2(.9, 1.7) + .23 + u.time * .0008)), silk = smoothstep(.36, .70, n(uv * float2(2.1, 5.5) + .3));
        density = .65 + .14 * mist + .06 * silk;
        c = mix(c * mix(float3(.70, .66, .74), float3(1.), c), c, saturate(.15 + .60 * mist + .40 * silk)); // gölge rengin kendi derinidir

        metalness = 0.;
        if (u.texture == 1) {
            float ice = n(p * 1.9 + .2) * .6 + n(p * 4.1) * .4;
            c = mix(c, float3(.86, .93, 1.), .20 + .14 * smoothstep(.40, .70, ice));
        } else if (u.texture == 2) {
            float vein = u.colorCount > 1 ? 1. - smoothstep(.002, .022, front.gap) : 0.;
            float leaf = smoothstep(.630, .710, n(uv * float2(2.2, 7.) + .13)) * smoothstep(.02, .07, front.gap);
            metalness = max(vein * .85, leaf * .8);
        }
        float2 s = p * 11., id = floor(s);
        float h = hash21(id + u.swirl.xy * 9.);
        if (h > .70) {
            float2 d = fract(s) - .5 - .55 * (float2(hash21(id + 3.), hash21(id + 7.)) - .5);
            float twinkle = .45 + .55 * sin(u.time * (.7 + h) + h * 40.);
            c += float3(1., .97, .9) * twinkle * (1. - smoothstep(0., .10 * fract(h * 17.) + .03, length(d))) * .60;
        }
        return c;
    }

    /// Cam kürenin içinden kırılarak, ters görünen küçük evren
    float3 cosmos(float2 q) const {
        float t = u.time;
        float2 w = float2(n(q * .10 + t * .0035), n(q * .10 + float2(.4, .7) - t * .003)) - .5;
        float a = n(q * .13 + w * .30 + t * .002), b = n(q * .21 - w * .35 + .37), c = n(q * .40 + w * .2 + .11);
        float3 col = float3(.022, .026, .036);
        col += float3(.17, .25, .38) * pow(smoothstep(.30, .74, a), 1.4) * .95;
        col += float3(.46, .40, .36) * pow(smoothstep(.40, .76, b), 1.6) * .80;
        col += float3(.22, .42, .48) * pow(smoothstep(.50, .82, a * .6 + c * .4), 2.) * .70;
        col += float3(.80, .62, .38) * pow(smoothstep(.56, .84, b * .55 + c * .45), 2.) * .70;
        return col * (.65 + .7 * c);
    }
};

vertex QuadVertex orbVertex(uint id [[vertex_id]], constant OrbUniforms &u [[buffer(0)]]) {
    float2 corner = quadCorner(id);
    return { float4(corner, 0., 1.), corner * u.view.xy + u.view.zw };
}

fragment float4 orbFragment(QuadVertex in [[stage_in]],
                            constant OrbUniforms &u [[buffer(0)]],
                            texture2d<float> noise [[texture(0)]],
                            texture2d<float> warp [[texture(1)]]) {
    Orb orb { u, noise, warp };
    float2 p = in.point;
    float r = length(p), aa = u.pixel * 1.4;
    float4 col = float4(0.);
    float cover = 1. - smoothstep(1. - aa, 1., r);
    float surf = u.level * 2.06 - 1.03 + u.slosh * (.030 * sin(p.x * 7. + u.time * 7.) + .022 * sin(p.x * 12. - u.time * 9.)) + .10 * u.slosh * p.x * sin(u.time * 5.);
    surf += p.x * u.tilt.x * .35 * (1. - smoothstep(.9, 1., u.level)); // sıvı, telefon eğilse de yatay kalır
    if (u.level > .995) surf = 2.;
    if (u.level < .004) surf = -2.;
    float2 light = normalize(float2(.52, -.80));

    if (r < 1.) {
        float z = sqrt(1. - r * r);
        float3 normal = float3(p, z), L = normalize(float3(-.52, .60, .61));
        float2 outward = normalize(p + 1e-4);
        float fresnel = pow(1. - z, 3.2), facing = dot(outward, light);
        float3 front = room(tilted(float3(2. * z * p, 2. * z * z - 1.), u.tilt)), back = room(tilted(float3(-p * 1.3, -z), -u.tilt));

        // Boş kristal: berrak cam, içinde az toz
        float2 bent = -p * (.55 + 1.15 * pow(r, 5.)) / (.35 + .65 * z);
        float3 c = orb.cosmos(bent * 1.15 + float2(.3, .1) + float2(sin(u.time * .21), cos(u.time * .17)) * .10 + u.tilt * .25);
        c *= 1. - .45 * smoothstep(.55, .97, r);
        float caustic = smoothstep(.30, .88, r) * (1. - .7 * smoothstep(.92, 1., r)) * smoothstep(.10, 1., facing);
        c += float3(.66, .73, .84) * caustic * .30 + float3(1., .88, .70) * pow(caustic, 5.) * .40; // karşı kenarda odaklanan ışık
        c += back * .10;
        float a = mix(.86, .97, r);
        float3 dust = float3(0.);
        if (u.layer != 1 && u.pixel < .03) {
            // Üç derinlik: yakındaki tanecikler hem kürenin dönüşüyle hem eğimle daha çok kayar.
            float2 depth = u.tilt * .12, rise = float2(.3, -1.) * u.time;
            float fine = motes(p * 1.1 - p * z * .2 + rise * .004 - depth * .5, 9., u.pixel, u.time) * .75
                + motes(p * .95 + rise * .007, 6., u.pixel, u.time + 9.)
                + motes(p * .85 + p * z * .25 + rise * .011 + depth, 4., u.pixel, u.time + 4.);
            fine *= 1. - smoothstep(.008, .030, u.pixel); // küçük kürede toz kalabalık etmez
            dust = (float3(.94, .97, 1.) * fine + float3(1., .97, .92) * starDust(p * .9 + p * z * .25 + u.time * .006 + depth, 3.4, u.time) * .55) * (.30 + .70 * z);
            c += dust;
        }
        // İnce film: sabun köpüğü gibi yön değiştikçe renk değiştiren opal kenar
        float3 film = .5 + .5 * cos(6.2832 * (1.35 * (1. - z) + .10 * p.x - .12 * p.y + .03 * sin(u.time * .5) + u.tilt.x * .3 + float3(0., .33, .67)));
        film = mix(float3(.80, .84, .90), film, .34);

        // Sıvının üst yüzeyi: hafif yukarıdan görünen elips
        float halfWidth = sqrt(max(1. - surf * surf, .0001)), ellipse = (p.x * p.x) / (halfWidth * halfWidth) + pow(abs(p.y - surf) / (.085 * halfWidth), 2.);
        float line = 1. - smoothstep(.3, 1.7, abs(ellipse - 1.) / max(fwidth(ellipse), 1e-4));
        line *= 1. - smoothstep(.09, .14, abs(p.y - surf)); // dolarken çizgi tüm sütuna yayılmasın
        bool lid = u.colorCount > 0 && surf > -1. && surf < 1. && ellipse < 1.;
        if (u.colorCount > 0 && (p.y < surf || lid)) {
            // İnce camın içinde kendi ışığıyla parlayan yarı saydam sıvı
            float2 pi = p / .975;
            float ri = min(length(pi), 1.), zi = sqrt(1. - ri * ri);
            float2 sway = float2(sin(u.time * .42), .6 * cos(u.time * .33)) * .075 + u.tilt * .06; // dönen küre hissi
            float density, gold;
            float3 raw = orb.liquid(min(1., 1. / max(length(pi), 1e-4)) * pi + sway * zi, zi, density, gold);
            float ns = dot(normal, L), lit = smoothstep(-.45, 1., ns);
            float3 q = raw * (.58 + .42 * lit + .30 * zi * zi); // ortası içten parlar
            q += dot(max(q - 1., 0.), float3(.30, .59, .11)) * .35;      // taşan ışık beyaza döner, renk kaymaz
            // Karşı kenarda toplanan ışık: kürenin içinden geçip gelir.
            float through = smoothstep(.35, .86, ri) * (1. - .7 * smoothstep(.90, 1., ri)) * smoothstep(.05, 1., facing);
            q = screen(q, raw * through * .50);
            q = mix(q, float3(.86, .57, .20) * (.45 + .75 * lit) + float3(1., .86, .52) * pow(max(ns, 0.), 6.) * .40, gold);
            q *= 1. + u.glow * .35;
            if (lid) q = mix(q, float3(1.), .16 + .08 * p.x);
            if (surf < 1.) q = mix(q, float3(1.), line * .4);
            density = mix(density, .95, gold * .8) * (1. - .55 * smoothstep(.86, 1., r)); // çepere doğru cama karışır
            density = min(density + u.glow * .08, .95);
            // Renk örtmez, zemine ışık olarak eklenir: saydam yerinde bile parlaklığını korur.
            float3 glow = q * mix(density, 1., .40) * (1. - .45 * smoothstep(.88, 1., r));
            if (u.layer == 1) {
                a = clamp(max(density, max(glow.r, max(glow.g, glow.b))), 0., 1.);
                c = glow / max(a, 1e-3);
            } else {
                c = screen(glow, c * (1. - density)) + dust * .26; // tanecikler renklerin arasından seçilir
                a = mix(a, 1., density);
            }
        } else if (u.layer == 1) { a = 0.; }
        if (u.layer == 2) { c = float3(0.); a = 0.; }
        if (u.layer != 1) {
            float soft = u.texture == 1 ? .55 : 1.;
            bool isFilled = u.colorCount > 0;
            float3 add = front * fresnel * .70 * soft;
            // Opal kenar: çeperde ince, içeri doğru hızla sönen renk kırılması
            add += mix(float3(.80, .86, .95), film, .75) * fresnel * .46;
            add += film * smoothstep(.55, .95, r) * (1. - smoothstep(.95, 1., r)) * (isFilled ? .06 : .17);
            float up = .5 + .5 * dot(outward, float2(-.5, .86));
            add += mix(float3(.95, .98, 1.), film, .45) * smoothstep(.945, .975, r) * (1. - smoothstep(.982, 1., r)) * (.10 + .24 * up);
            // Üst solda ince hilal, karşısında onun soluk yankısı
            float2 toLight = normalize(float2(-.62, .78) + u.tilt * .4);
            float arc = smoothstep(0., .10, length(p + toLight * .13) - .885) * (1. - smoothstep(.85, .93, r));
            add += float3(.95, .98, 1.) * arc * smoothstep(.45, 1., dot(outward, toLight)) * .35 * soft;
            float echo = smoothstep(.78, .87, r) * (1. - smoothstep(.87, .94, r)) * smoothstep(.62, 1., -dot(outward, toLight));
            add += mix(float3(.9, .95, 1.), film, .5) * echo * .20 * soft;
            if (u.pixel < .02) {
                float g = glint(p - float2(.60, -.62) + u.tilt * .1, .13) * (.5 + .5 * sin(u.time * 1.1 + 2.));
                add += float3(1., .98, .94) * g * .5;
            }
            c = c * a + add * (1. - .35 * c * a);
            a = clamp(max(a, max(add.r, max(add.g, add.b))), 0., 1.);
            c = min(c, float3(a));
            col = float4(c, a) * cover;
        } else {
            col = float4(c * a, a) * cover;
        }
    }

    // Döküm ağzı: üstte açılan altın halka
    if (u.opening > .01) {
        float2 q = (p - float2(0., .985)) / float2(.23 * u.opening, .055 * u.opening + .002);
        float d = length(q), hole = 1. - smoothstep(.72, .80, d), rim = smoothstep(.70, .80, d) * (1. - smoothstep(1., 1.12, d));
        col = mix(col, float4(.03, .03, .05, 1.), hole * .85 * u.opening);
        float3 gold = mix(float3(.62, .36, .08), float3(1., .90, .55), smoothstep(-1., 1., -q.x * .6 + q.y * .8));
        col = mix(col, float4(gold, 1.), rim * u.opening);
    }

    // Dökülen sıvı
    if (u.stream.x >= 0. && u.stream.y > .001) {
        float top = u.stream.z, bottom = max(u.stream.w, u.level > .004 ? min(surf, 1.) - .03 : u.stream.w);
        float t = top - p.y, x = p.x + .012 * sin(p.y * 9. + u.time * 11.) * smoothstep(0., .5, t);
        float w = u.stream.y * (1. - .28 * smoothstep(0., .9, t)) * (1. + .10 * sin(p.y * 17. + u.time * 22.));
        float body = (1. - smoothstep(w - aa, w, abs(x))) * step(bottom, p.y) * step(p.y, top);
        float3 sc = u.colors[int(u.stream.x)];
        float highlight = 1. - smoothstep(0., w * .35, abs(x + w * .35));
        float3 s = mix(shade(sc, 1.05 - .5 * smoothstep(.2, 1., x / w)), float3(1.), highlight * .65);
        float glow = exp(-abs(x) / (w * 2.2)) * .42 * smoothstep(bottom - .10, bottom + .05, p.y) * (1. - smoothstep(top - .22, top, p.y));
        col.rgb += sc * glow * (1. - body);
        col.a = max(col.a, glow * .7);
        col = mix(col, float4(s, 1.), body);
        float2 splash = (p - float2(0., bottom)) / float2(.22, .06);
        float sp = exp(-dot(splash, splash));
        col.rgb += mix(sc, float3(1.), .5) * sp * .7;
        col.a = max(col.a, sp * .7);
    }
    return float4(min(col.rgb, float3(col.a)), col.a);
}
