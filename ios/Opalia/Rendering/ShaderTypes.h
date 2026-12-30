// Swift ve Metal'in paylaştığı bellek düzeni.
#ifndef ShaderTypes_h
#define ShaderTypes_h

#include <simd/simd.h>

typedef struct {
    vector_float4 view;     // yarı genişlik, yarı yükseklik, merkez kayması
    vector_float4 swirl;    // origin.xy, twist, rotation
    vector_float4 stream;   // renk sırası, genişlik, üst uç, alt uç
    vector_float3 plume;    // renk sırası, güç, y
    vector_float2 center;
    vector_float2 tilt;     // telefonun eğimi
    vector_float3 colors[6];
    vector_float2 origins[6];
    float offsets[6];
    int colorCount;
    int texture;            // 0 cam, 1 buzlu kristal, 2 sıvı altın
    int layer;              // 0 tam, 1 yalnızca renk, 2 yalnızca cam
    float level;
    float time;
    float slosh;
    float opening;
    float glow;
    float pixel;            // bir pikselin küre birimindeki boyu
} OrbUniforms;

typedef struct {
    vector_float2 extent;
    vector_float2 tilt;
    vector_float3 color;
    int shape;
    int samples;
    float angle;
    float corked;
    float time;
    float slosh;
    float pixel;
    float fill;
} BottleUniforms;

typedef struct {
    vector_float2 position; // ekran noktası
    float radius;
    float opacity;
    vector_float3 color;
} SparkInstance;

typedef struct {
    vector_float3 position; // fanus uzayı
    float roll;
    vector_float2 cell;     // atlastaki hücre
    float selected;
    float veil;             // 0 tam görünür; kilitli kürenin önünü kapatanlar saydamlaşır
} DomeInstance;

typedef struct {
    vector_float2 viewport; // nokta
    vector_float2 center;
    vector_float2 glossCell;
    float scale;
    float orbRadius;
    float cells;
    float pearl;            // 1 fanustaki canlı cam inciler, 0 kürenin kendi hali
} DomeUniforms;

typedef struct {
    vector_float2 position; // yaprak uzayı: y yukarıdan aşağı, z izleyiciye doğru
    vector_float2 normal;
} CurlRow;

typedef struct {
    vector_float2 viewport;
    vector_float2 origin;   // yaprağın sol üst köşesi
    vector_float2 size;
    float distance;         // göz uzaklığı
    int rows;
} CurlUniforms;

typedef struct {
    vector_float2 extent;   // görüş alanının yarısı
    vector_float2 offset;   // görüş alanının merkezi
    vector_float3 board;    // rafın yarı ölçüleri
    float pixel;
    int part;               // FurniturePart ile aynı sıra
} FurnitureUniforms;

#endif
