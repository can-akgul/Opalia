// Parıltılar, fanustaki küreler ve kıvrılan takvim yaprağı.
#include <metal_stdlib>
#include "ShaderTypes.h"
#include "Lighting.h"
using namespace metal;

static float2 clip(float2 point, float2 viewport) { return float2(point.x / viewport.x * 2. - 1., 1. - point.y / viewport.y * 2.); }

// MARK: Parıltı

struct SparkVertex { float4 position [[position]]; float2 point; float4 color; };

vertex SparkVertex sparkVertex(uint id [[vertex_id]], uint instance [[instance_id]],
                               constant SparkInstance *sparks [[buffer(0)]], constant float2 &viewport [[buffer(1)]]) {
    SparkInstance s = sparks[instance];
    float2 corner = quadCorner(id);
    return { float4(clip(s.position + corner * s.radius * 3., viewport), 0., 1.), corner * 3., float4(s.color, s.opacity) };
}

fragment float4 sparkFragment(SparkVertex in [[stage_in]]) {
    float r = length(in.point), a = ((1. - smoothstep(.7, 1.1, r)) + exp(-r * r) * .35) * in.color.a;
    return float4(in.color.rgb * a, a);
}

// MARK: Fanus

struct DomeVertex { float4 position [[position]]; float2 point; float2 cell; float roll; float depth; float selected; float veil; };

static float3 project(float3 p, constant DomeUniforms &u) { // ekran noktası ve ölçek
    float s = 3.6 / (3.6 - p.z);
    return float3(u.center + float2(p.x, -p.y) * s * u.scale, s);
}

vertex DomeVertex domeVertex(uint id [[vertex_id]], uint instance [[instance_id]],
                             constant DomeInstance *orbs [[buffer(0)]], constant DomeUniforms &u [[buffer(1)]]) {
    DomeInstance orb = orbs[instance];
    float3 at = project(orb.position, u);
    float2 corner = quadCorner(id) * 1.3;
    float radius = u.orbRadius * at.z * u.scale * (1. + .18 * orb.selected);
    return { float4(clip(at.xy + float2(corner.x, -corner.y) * radius, u.viewport), 0., 1.), corner, orb.cell, orb.roll, mix(orb.position.z, 1., orb.selected), orb.selected, orb.veil };
}

fragment float4 domeFragment(DomeVertex in [[stage_in]], constant DomeUniforms &u [[buffer(0)]], texture2d<float> atlas [[texture(0)]]) {
    constexpr sampler s(filter::linear, address::clamp_to_edge);
    float r = length(in.point);
    float4 c = float4(0.);
    if (r < 1.) {
        float a = cos(in.roll), b = sin(in.roll);
        float2 turned = float2(a * in.point.x - b * in.point.y, b * in.point.x + a * in.point.y);
        float2 uv = float2(turned.x, -turned.y) * .5 + .5, shine = float2(in.point.x, -in.point.y) * .5 + .5;
        float4 paint = atlas.sample(s, (in.cell + uv) / u.cells), gloss = atlas.sample(s, (u.glossCell + shine) / u.cells);
        float pearl = u.pearl * (1. - in.selected), z = sqrt(1. - r * r);
        if (pearl > 0.) {
            // Cam inci: renk canlı kalır, ortası içten ışır, çeper kürenin kendi renginde derinleşir.
            float3 own = paint.rgb / max(paint.a, 1e-3);
            float grey = dot(own, float3(.30, .59, .11));
            own = max(mix(float3(grey), own, 1. + .06 * pearl), 0.);
            float3 deep = own * mix(float3(.22, .20, .26), float3(.80), own);
            float lit = smoothstep(-.35, .95, dot(float3(in.point, z), normalize(float3(-.45, .55, .70))));
            float through = smoothstep(.45, .85, r) * (1. - smoothstep(.88, 1., r)) * smoothstep(.2, 1., dot(in.point / max(r, 1e-3), float2(.54, -.84)));
            own = mix(own, mix(deep, own, max(lit, through * .9)), pearl);
            paint.a = mix(paint.a, max(paint.a, .93 * smoothstep(0., .35, paint.a)), pearl); // arkadaki kürenin rengi öne pek karışmaz
            paint.rgb = min(own, 1.) * paint.a;
        }
        c = gloss + paint * (1. - gloss.a);
        // Üst solda küçük, yumuşak ışık; küreyle birlikte dönmez.
        float2 spot = (in.point - float2(-.36, .46)) / float2(.24, .17);
        c.rgb += (1. - c.rgb) * exp(-dot(spot, spot) * 1.6) * .50 * pearl;
        c.rgb = min(c.rgb, float3(c.a));
        c.rgb *= 1. - .62 * (1. - (in.depth + 1.) / 2.);
    }
    if (in.selected > .5) {
        // Yaklaşınca halka kalınlaşmaz, ince bir çizgi olarak kalır.
        float wide = clamp(fwidth(r) * 1.6, .012, .045), gap = abs(r - 1.075);
        float ring = 1. - smoothstep(wide * .5, wide, gap) + exp(-gap * 22.) * .28;
        ring = min(ring, 1.);
        c = c * (1. - ring) + float4(float3(1., .85, .48) * ring, ring);
    }
    return c * (1. - in.veil);
}

struct LineVertex { float4 position [[position]]; float opacity; };

vertex LineVertex constellationVertex(uint id [[vertex_id]], constant float4 *points [[buffer(0)]], constant DomeUniforms &u [[buffer(1)]]) {
    float3 at = project(points[id].xyz, u);
    return { float4(clip(at.xy, u.viewport), 0., 1.), points[id].w * (.10 + .55 * (points[id].z + 1.) / 2.) };
}

fragment float4 constellationFragment(LineVertex in [[stage_in]]) { return float4(float3(1., .89, .63) * in.opacity, in.opacity); }

// MARK: Film katmanı

struct PictureVertex { float4 position [[position]]; float2 uv; };

vertex PictureVertex pictureVertex(uint id [[vertex_id]]) {
    float2 corner = quadCorner(id);
    return { float4(corner, 0., 1.), float2(corner.x, -corner.y) * .5 + .5 };
}

fragment float4 pictureFragment(PictureVertex in [[stage_in]], texture2d<float> picture [[texture(0)]], constant float &opacity [[buffer(0)]]) {
    constexpr sampler s(filter::linear, address::clamp_to_edge);
    return picture.sample(s, in.uv) * opacity;
}

// MARK: Takvim yaprağı

struct CurlVertex { float4 position [[position]]; float2 uv; float light; float facing; float behind; };

vertex CurlVertex curlVertex(uint id [[vertex_id]], constant CurlRow *rows [[buffer(0)]], constant CurlUniforms &u [[buffer(1)]]) {
    uint row = id / 2;
    float x = id & 1 ? 1. : 0.;
    CurlRow r = rows[row];
    float2 middle = float2(u.origin.x + u.size.x / 2., u.origin.y + u.size.y * .2);
    float2 flat = float2(u.origin.x + x * u.size.x, u.origin.y + r.position.x);
    float scale = u.distance / (u.distance - r.position.y);
    float2 at = middle + (flat - middle) * scale;
    float light = dot(normalize(float2(-.42, .91)), r.normal);
    return { float4(clip(at, u.viewport), 0., 1.), float2(x, float(row) / float(u.rows)), light, r.normal.y, r.position.y < -.5 && r.position.x > 0. ? 1. : 0. };
}

fragment float4 curlFragment(CurlVertex in [[stage_in]], texture2d<float> page [[texture(0)]], constant CurlUniforms &u [[buffer(0)]]) {
    constexpr sampler s(filter::linear, address::clamp_to_edge);
    if (in.behind > .5) discard_fragment(); // takvimin arkasına geçen kısım görünmez
    float4 c = page.sample(s, in.uv);
    if (in.facing >= 0.) return float4(c.rgb * (.72 + .28 * max(in.light, 0.)), c.a);
    return float4(float3(.150, .142, .156) * (.75 + .55 * max(-in.light, 0.)) * c.a, c.a); // kâğıdın sırtı
}
