// Ceviz raf ve fanusun kaidesi ile camı. Bir kez çizilir, görüntü olarak saklanır.
#include <metal_stdlib>
#include "ShaderTypes.h"
#include "Lighting.h"
using namespace metal;

namespace furniture {
static float hash31(float3 p) { p = fract(p * .3183 + .1); p *= 17.; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }

static float noise3(float3 x) {
    float3 i = floor(x), f = fract(x);
    f = f * f * (3. - 2. * f);
    float a = mix(mix(hash31(i), hash31(i + float3(1, 0, 0)), f.x), mix(hash31(i + float3(0, 1, 0)), hash31(i + float3(1, 1, 0)), f.x), f.y);
    float b = mix(mix(hash31(i + float3(0, 0, 1)), hash31(i + float3(1, 0, 1)), f.x), mix(hash31(i + float3(0, 1, 1)), hash31(i + float3(1, 1, 1)), f.x), f.y);
    return mix(a, b, f.z);
}

static float smoothMin(float a, float b, float k) { float h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * k * .25; }
static float torus(float3 p, float R, float r) { return length(float2(length(p.xz) - R, p.y)) - r; }

static float disc(float3 p, float r, float low, float high, float e) {
    float2 d = float2(length(p.xz) - r + e, abs(p.y - (low + high) * .5) - (high - low) * .5 + e);
    return min(max(d.x, d.y), 0.) + length(max(d, 0.)) - e;
}

static float box(float3 p, float3 b, float e) {
    float3 q = abs(p) - b + e;
    return length(max(q, 0.)) + min(max(q.x, max(q.y, q.z)), 0.) - e;
}
}

struct Furniture {
    enum Part { shelf, baseBack, baseFront, glassBack, glassFront };
    constant FurnitureUniforms &u;

    bool isShelf() const { return u.part == shelf; }

    float wood(float3 p) const {
        if (isShelf()) return furniture::box(p, u.board, .045);
        float d = furniture::smoothMin(furniture::disc(p, .735, -1.06, -.79, .02), furniture::disc(p, .90, -1.20, -1.02, .035), .13);
        return max(d, 1.045 - length(p)); // camın oturduğu oyuk
    }
    float brass(float3 p) const {
        if (isShelf()) return 1e3;
        float d = min(furniture::torus(p - float3(0., -.785, 0.), .715, .040), furniture::torus(p - float3(0., -1.012, 0.), .835, .013));
        d = min(d, furniture::box(p - float3(0., -1.11, .895), float3(.25, .058, .022), .016)); // isim plakası
        return max(d, 1.030 - length(p));
    }
    float surface(float3 p) const { return min(wood(p), brass(p)); }
    float material(float3 p, bool isWood) const { return isWood ? wood(p) : brass(p); }
    float3 normalAt(float3 p, bool isWood) const {
        float2 e = float2(.0015, -.0015);
        return normalize(e.xyy * material(p + e.xyy, isWood) + e.yyx * material(p + e.yyx, isWood) + e.yxy * material(p + e.yxy, isWood) + e.xxx * material(p + e.xxx, isWood));
    }

    float3 walnut(float3 p) const {
        float3 q = isShelf() ? float3(p.x * .55, p.y * 3.2, p.z * 3.2) : float3(atan2(p.x, p.z) * 1.1, p.y * 5., length(p.xz) * 4.);
        float warp = furniture::noise3(q * 1.3 + 3.) * 1.6 + furniture::noise3(q * float3(.6, 2., 2.)) * .8;
        float line = .5 + .5 * sin((q.y + q.z * .8 + warp) * 9.), fine = furniture::noise3(float3(q.x * 6., q.y * 26., q.z * 26.));
        float pore = smoothstep(.70, .86, furniture::noise3(float3(q.x * 9., q.y * 44., q.z * 44.)));
        return mix(float3(.115, .060, .034), float3(.335, .185, .100), line * .62 + fine * .38) * (1. - pore * .45);
    }

    float4 solid(float2 s) const {
        float pitch = .20; // şişelerle aynı bakış açısı
        float3 rd = float3(0., -sin(pitch), -cos(pitch)), up = float3(0., cos(pitch), -sin(pitch)), ro = float3(s.x, 0., 0.) + up * s.y - rd * 5.;
        float t = 2.;
        bool hit = false;
        for (int i = 0; i < 110; i++) {
            float3 p = ro + rd * t;
            if (u.part == baseFront && p.z < 0.) break;
            float d = surface(p);
            if (u.part == baseBack && p.z >= 0.) d = max(d, .01f); // ön yarı camın önüne ayrı çizilir
            if (d < .0008) { hit = true; break; }
            t += d * .9;
            if (t > 9.) break;
        }
        if (!hit) return float4(0.);
        float3 p = ro + rd * t;
        bool isWood = wood(p) < brass(p);
        float3 n = normalAt(p, isWood), r = reflect(rd, n), L = normalize(float3(-.52, .70, .55));
        float shade = 1.;
        for (int i = 1; i < 5; i++) {
            float h = .035 * float(i);
            shade -= (h - min(surface(p + n * h), h)) * (3.2 / float(i));
        }
        shade = clamp(shade, .25, 1.);
        if (!isWood) {
            float3 m = studio(r) * float3(1., .76, .42) * 1.20 + float3(.20, .12, .035);
            m = mix(m, m * float3(.9, .72, .5), furniture::noise3(p * 9.) * .35);
            if (p.y < -1.04) m += float3(.62, .44, .20) * (.55 + .45 * n.y + .35 * furniture::noise3(float3(p.x * 4., p.y * 90., 1.))) * max(n.z, 0.);
            return float4(m * shade, 1.);
        }
        float3 c = walnut(p), col = c * (.30 + 1.15 * max(dot(n, L), 0.)) + c * float3(.55, .62, .80) * .25 * (.5 + .5 * n.y);
        float3 spread = float3(.12, .05, 0.), sheen = (studio(r) + studio(r + spread) + studio(r - spread)) / 3.;
        col += sheen * (.030 + .42 * pow(1. - max(dot(n, -rd), 0.), 4.));
        if (isShelf()) {
            if (n.y > .5) col = col * 1.75 + float3(.030, .018, .008);
            else if (n.z > .5) col *= mix(.55, 1.05, smoothstep(-u.board.y, u.board.y, p.y));
            else col += float3(.20, .12, .06) * max(n.y, 0.);
        }
        return float4(col * shade, 1.);
    }

    float4 glass(float2 s) const {
        float R = 1.03, d = length(s);
        if (d > R) return float4(0.);
        float3 n = float3(s, sqrt(max(R * R - d * d, 0.))) / R;
        float fresnel = .03 + .97 * pow(1. - n.z, 4.2), edge = pow(1. - n.z, 2.4);
        if (u.part == glassBack) {
            float3 back = studio(reflect(float3(0., 0., -1.), float3(-n.xy, n.z))) * float3(.7, .8, 1.) * .11 + float3(.10, .115, .15) * (.35 + .65 * edge);
            return float4(back + float3(1., .72, .36) * smoothstep(.2, 1., -n.y) * .10, .30 + .45 * edge);
        }
        float3 add = studio(reflect(float3(0., 0., -1.), n)) * (.13 + .87 * fresnel) * .85 + float3(.80, .86, .95) * edge * .20;
        add += (1. - smoothstep(0., .030, abs(d - R * .972))) * .16; // camın kalınlığı
        return float4(add, clamp(max(add.r, max(add.g, add.b)) * .92, 0., 1.));
    }
};

vertex QuadVertex furnitureVertex(uint id [[vertex_id]], constant FurnitureUniforms &u [[buffer(0)]]) {
    float2 corner = quadCorner(id);
    return { float4(corner, 0., 1.), corner * u.extent + u.offset };
}

fragment float4 furnitureFragment(QuadVertex in [[stage_in]], constant FurnitureUniforms &u [[buffer(0)]]) {
    Furniture object { u };
    float4 sum = float4(0.);
    for (int j = 0; j < 3; j++) {
        for (int i = 0; i < 3; i++) {
            float2 s = in.point + ((float2(i, j) + .5) / 3. - .5) * u.pixel;
            float4 c = u.part >= Furniture::glassBack ? object.glass(s) : object.solid(s);
            sum += float4(min(c.rgb, float3(1.)), c.a);
        }
    }
    sum /= 9.;
    return float4(min(sum.rgb, float3(sum.a)), sum.a);
}
