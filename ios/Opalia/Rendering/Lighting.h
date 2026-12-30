// Küre ve şişelerin ortak stüdyo ışığı. Tüm cam yüzeyler aynı sahneyi yansıtır.
#ifndef Lighting_h
#define Lighting_h

#include <metal_stdlib>

struct QuadVertex {
    float4 position [[position]];
    float2 point;
};

static inline float2 quadCorner(uint id) { return float2(id & 1 ? 1.0 : -1.0, id & 2 ? 1.0 : -1.0); }

/// Lambasız oda: yukarıdan inen soğuk ışık ve raftan dönen sıcaklık. İnce camlı küre yalnızca bunu yansıtır.
static inline float3 room(float3 d) {
    using namespace metal;
    d = normalize(d);
    float3 c = mix(float3(.022, .026, .036), float3(.23, .255, .31), smoothstep(-.4, 1., d.y));
    c += float3(.42, .26, .12) * (1. - smoothstep(-1., -.25, d.y)) * .55;           // raftan dönen sıcak ışık
    return c + float3(1., .84, .66) * pow(max(dot(d, normalize(float3(-.80, -.40, .35))), 0.), 18.) * .55; // küçük yan lamba
}

/// Oda ve lambaları: şişelerin, pirincin ve fanus camının keskin yansımaları.
static inline float3 studio(float3 d) {
    using namespace metal;
    d = normalize(d);
    float3 c = room(d);
    float3 key = normalize(float3(-.52, .60, .61)), right = normalize(cross(float3(0, 1, 0), key)), up = cross(key, right);
    float facing = dot(d, key);
    if (facing > 0.) {                                                              // büyük yumuşak pencere
        float2 q = float2(dot(d, right), dot(d, up)) / facing;
        float2 b = abs(q - float2(0., .02)) - float2(.30, .40);
        float inside = 1. - smoothstep(-.03, .07, length(max(b, 0.)) + min(max(b.x, b.y), 0.));
        c += float3(1., .985, .95) * inside * (1.35 + 1.15 * smoothstep(-.4, .45, q.y));
    }
    float3 rim = normalize(float3(.90, .10, .30)), side = normalize(cross(float3(0, 1, 0), rim));
    float edge = dot(d, rim);
    if (edge > 0.) {
        float2 q = float2(dot(d, side), d.y) / edge;
        c += float3(.80, .88, 1.) * (1. - smoothstep(.07, .17, abs(q.x))) * (1. - smoothstep(.45, .85, abs(q.y))) * 1.25;
    }
    c += float3(.86, .94, 1.) * pow(max(dot(d, normalize(float3(.42, .80, .42))), 0.), 160.) * 1.5;
    return c;
}

/// Telefon eğildikçe yansıma cam üzerinde kayar.
static inline float3 tilted(float3 d, float2 tilt) { return d + float3(-tilt.x * .55, tilt.y * .55, 0.); }

/// Düz boya yerine ışık geçiren sıvı: 0 gölgeli, 1 ışık almış ton. Ham renk hafifçe kırılır.
static inline float3 softened(float3 c) { return metal::mix(float3(metal::dot(c, float3(.30, .59, .11))), c, .88); }

#endif
