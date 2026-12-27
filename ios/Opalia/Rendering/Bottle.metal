// 3D iksir şişesi: ışın yürütme (SDF). Sıvı yüzeyi şişe eğilse de yatay kalır.
#include <metal_stdlib>
#include "ShaderTypes.h"
#include "Lighting.h"
using namespace metal;

static float smoothMin(float a, float b, float k) { float h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * k * .25; }

static float cylinder(float3 p, float r, float h, float e) {
    float2 d = float2(length(p.xz) - r + e, abs(p.y) - h + e);
    return min(max(d.x, d.y), 0.) + length(max(d, 0.)) - e;
}

static float torus(float3 p, float R, float r) { return length(float2(length(p.xz) - R, p.y)) - r; }

static float roundedCone(float3 p) {
    float2 q = float2(length(p.xz), p.y + .36), k1 = float2(.10, .52), k2 = float2(-.44, 1.04);
    float2 ca = float2(q.x - min(q.x, q.y < 0. ? .54 : .10), abs(q.y) - .52), cb = q - k1 + k2 * clamp(dot(k1 - q, k2) / dot(k2, k2), 0., 1.);
    float s = cb.x < 0. && ca.y < 0. ? -1. : 1.;
    return s * sqrt(min(dot(ca, ca), dot(cb, cb))) - .09;
}

static float hash31(float3 p) { p = fract(p * .3183 + .1); p *= 17.; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }

static float noise3(float3 x) {
    float3 i = floor(x), f = fract(x);
    f = f * f * (3. - 2. * f);
    float a = mix(mix(hash31(i), hash31(i + float3(1, 0, 0)), f.x), mix(hash31(i + float3(0, 1, 0)), hash31(i + float3(1, 1, 0)), f.x), f.y);
    float b = mix(mix(hash31(i + float3(0, 0, 1)), hash31(i + float3(1, 0, 1)), f.x), mix(hash31(i + float3(0, 1, 1)), hash31(i + float3(1, 1, 1)), f.x), f.y);
    return mix(a, b, f.z);
}

struct Bottle {
    constant BottleUniforms &u;

    float body(float3 p) const {
        switch (u.shape) {
            case 0: return -smoothMin(-(length(p - float3(0., -.36, 0.)) - .62), p.y + .95, .10);
            case 1: return cylinder(p - float3(0., -.36, 0.), .43, .60, .17);
            case 2: return roundedCone(p);
            default: return smoothMin(-smoothMin(-(length(p - float3(0., -.46, 0.)) - .53), p.y + .96, .08), length(p - float3(0., .12, 0.)) - .33, .16);
        }
    }
    float glass(float3 p) const {
        float g = smoothMin(body(p), cylinder(p - float3(0., .44, 0.), .165, .30, .02), .16);
        return min(g, torus(p - float3(0., .72, 0.), .165, .052));
    }
    float cork(float3 p) const { p.y -= .80; return cylinder(p, .130 + .018 * clamp((p.y + .18) / .36, 0., 1.), .19, .035); }
    float ring(float3 p) const { return torus(p - float3(0., .485, 0.), .170, .030); }

    float part(float3 p, int id) const { return id == 0 ? glass(p) : id == 1 ? cork(p) : ring(p); }
    float3 normalAt(float3 p, int id) const {
        float2 e = float2(.002, -.002);
        return normalize(e.xyy * part(p + e.xyy, id) + e.yyx * part(p + e.yyx, id) + e.yxy * part(p + e.yxy, id) + e.xxx * part(p + e.xxx, id));
    }
    float3 corkColor(float3 p, float3 n, float3 L) const {
        float g = noise3(p * float3(26., 34., 26.)) * .6 + noise3(p * 70.) * .4;
        float3 c = mix(float3(.36, .20, .10), float3(.86, .62, .38), smoothstep(.18, .72, g));
        return c * (.22 + .95 * max(dot(n, L), 0.)) + float3(.05, .06, .09) * (.5 + .5 * n.y);
    }
    float wave(float3 p) const { return u.slosh * (.05 * sin(p.x * 5. + u.time * 8.) + .04 * sin(p.z * 6. - u.time * 7.)); }

    float4 trace(float2 s) const {
        float ca = cos(u.angle), sa = sin(u.angle), pitch = .20;
        float2x2 toBottle = float2x2(float2(ca, sa), float2(-sa, ca)), toWorld = float2x2(float2(ca, -sa), float2(sa, ca));
        float3 rd = float3(0., -sin(pitch), -cos(pitch)), up = float3(0., cos(pitch), -sin(pitch));
        float3 ro = float3(s.x, 0., 0.) + up * s.y - rd * 3.;
        ro.xy = toBottle * ro.xy;
        rd.xy = toBottle * rd.xy;
        float3 g = float3(toBottle * float2(0., 1.), 0.), L = float3(toBottle * normalize(float2(-.52, .60)) * .79, .61);

        float t = 1.6;
        int id = -1;
        bool corked = u.corked > .5;
        for (int i = 0; i < 80; i++) {
            float3 p = ro + rd * t;
            float a = glass(p), b = corked ? cork(p) : 1e3, c = ring(p), d = min(a, min(b, c));
            if (d < .0012) { id = d == a ? 0 : d == b ? 1 : 2; break; }
            t += d * .92;
            if (t > 5.) break;
        }
        if (id < 0) return float4(0.);
        float3 p = ro + rd * t, n = normalAt(p, id);
        if (id == 1) return float4(corkColor(p, n, L), 1.);
        float3 r = reflect(rd, n);
        r.xy = toWorld * r.xy;
        float3 mirror = studio(tilted(r, u.tilt));
        if (id == 2) return float4(mirror * float3(1., .74, .36) * 1.25 + float3(.26, .15, .04), 1.);
        float nv = max(dot(n, -rd), 0.), fresnel = .05 + .95 * pow(1. - nv, 4.);

        // Camın içi
        float3 rr = refract(rd, n, 1. / 1.22), C = float3(0., u.shape == 2 ? -.50 : -.40, 0.);
        float h = dot(C, g) + u.fill, len = 0., st = .04;
        bool top = false, air = false, wet = false, hitCork = false;
        float3 f = float3(0.), q = p, corkTint = float3(0.);
        for (int i = 0; i < 44; i++) {
            q = p + rr * (.03 + st * float(i));
            float d = glass(q);
            if (d > .004) break;
            if (corked && cork(q) < 0.) { hitCork = true; corkTint = corkColor(q, float3(normalize(q.xz + 1e-4), 0.).xzy, L) * .8; break; }
            if (d < -.045) {
                if (dot(q, g) < h + wave(q)) {
                    if (!wet) {
                        wet = true;
                        f = q;
                        top = air;
                        if (top) {
                            float3 lo = q - rr * st, hi = q;
                            for (int k = 0; k < 6; k++) { float3 m = (lo + hi) * .5; if (dot(m, g) < h + wave(m)) hi = m; else lo = m; }
                            f = hi;
                            if (glass(f + g * .012) > -.052) top = false;
                        }
                    }
                    len += st;
                } else air = true;
            }
        }
        float3 col = float3(0.);
        float al = 0.;
        if (wet) {
            float3 c = softened(u.color), deep = c * c * float3(.52, .48, .52) + c * .06;
            col = mix(c * 1.06, deep, (1. - exp(-len * 1.9)) * .92);
            float3 fw = f - C;
            float hy = dot(fw, g);
            col *= .66 + .66 * smoothstep(-.75, .50, hy) + .18 * dot(normalize(fw + 1e-3), L);
            float3 focus = normalize(float3(toBottle * float2(.55, -.62), -.45));
            col += mix(c, float3(1.), .12) * pow(max(dot(normalize(q - C), focus), 0.), 2.6) * .80; // ışık karşı duvarda toplanır
            float cloud = noise3(f * 4.2 + float3(0., u.time * .12, 0.)) * .6 + noise3(f * 9.) * .4;
            col = mix(col * float3(.70, .68, .76), mix(col, float3(1., .95, .88), .17) * 1.06, smoothstep(.36, .70, cloud));
            float3 sc = f * 15. + float3(0., u.time * .25, 0.);
            float sh = hash31(floor(sc) + 2.);
            if (sh > .80) col += mix(c, float3(1., .96, .88), .65) * (1. - smoothstep(0., .36, length(fract(sc) - .5))) * (.25 + .45 * fract(sh * 37.)); // ince sim
            if (top) col = mix(c, float3(1.), .22) * (.92 + .30 * f.x);
            else col = mix(col, mix(c, float3(1.), .6), (1. - smoothstep(0., .030, abs(dot(f, g) - h))) * .7);
            al = 1.;
        }
        if (hitCork) { if (!wet) col = corkTint; al = 1.; }

        // Kabuk: kenar kalınlığı, yansıma, arka duvar parıltısı
        float edge = pow(1. - nv, 2.2);
        float3 rb = reflect(rr, -normalAt(q, 0));
        rb.xy = toWorld * rb.xy;
        float base = al > .5 ? 0. : .13;
        col = mix(col, col * .42, edge * al * .75);
        float3 add = mirror * (.20 + .80 * fresnel) + studio(rb) * .16 + float3(.82, .87, .95) * edge * .30;
        float alpha = clamp(max(max(al, base + edge * .55), max(add.r, max(add.g, add.b)) * .95), 0., 1.);
        return float4(col * al + float3(.62, .67, .75) * base * .35 + add, alpha);
    }
};

vertex QuadVertex bottleVertex(uint id [[vertex_id]], constant BottleUniforms &u [[buffer(0)]]) {
    float2 corner = quadCorner(id);
    return { float4(corner, 0., 1.), corner * u.extent };
}

fragment float4 bottleFragment(QuadVertex in [[stage_in]], constant BottleUniforms &u [[buffer(0)]]) {
    Bottle bottle { u };
    float4 sum = float4(0.);
    for (int j = 0; j < u.samples; j++) {
        for (int i = 0; i < u.samples; i++) {
            float4 c = bottle.trace(in.point + ((float2(i, j) + .5) / float(u.samples) - .5) * u.pixel);
            sum += float4(min(c.rgb, float3(1.)), c.a);
        }
    }
    sum /= float(u.samples * u.samples);
    return float4(min(sum.rgb, float3(sum.a)), sum.a);
}
