#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// Veyra animated aurora backdrop, rendered with SwiftUI's colorEffect.
// Three soft drifting glow blobs + shimmering ribbons over a deep-black violet base.
[[ stitchable ]] half4 veyraAurora(float2 position, half4 color, float2 size, float time) {
    float2 safeSize = max(size, float2(1.0));
    float2 uv = position / safeSize;
    float aspect = safeSize.x / safeSize.y;
    float t = time * 0.22;

    // Drifting glow centres (normalised 0...1, x scaled by aspect for round blobs)
    float2 p1 = float2(0.82 + 0.10 * sin(t * 0.8), 0.06 + 0.05 * cos(t * 0.6));
    float2 p2 = float2(0.08 + 0.08 * cos(t * 0.7), 0.70 + 0.08 * sin(t * 0.9));
    float2 p3 = float2(0.55 + 0.18 * sin(t * 0.5 + 1.7), 0.46 + 0.10 * cos(t * 0.55 + 0.4));

    float2 scaledUv = uv * float2(aspect, 1.0);
    float d1 = distance(scaledUv, p1 * float2(aspect, 1.0));
    float d2 = distance(scaledUv, p2 * float2(aspect, 1.0));
    float d3 = distance(scaledUv, p3 * float2(aspect, 1.0));

    float glow1 = 1.0 - smoothstep(0.0, 0.85, d1);
    float glow2 = 1.0 - smoothstep(0.0, 0.80, d2);
    float glow3 = 1.0 - smoothstep(0.0, 0.55, d3);

    // Slow shimmering ribbons
    float ribbon1 = 0.5 + 0.5 * sin((uv.x * 2.6 + uv.y * 1.4) * 6.2831 + t * 1.6);
    float ribbon2 = 0.5 + 0.5 * sin((uv.y * 3.1 - uv.x * 1.2) * 6.2831 - t * 1.1 + 2.0);
    float ribbons = ribbon1 * ribbon2;

    float3 base = float3(0.016, 0.008, 0.035);
    float3 deepViolet = float3(0.30, 0.13, 0.62);
    float3 brightViolet = float3(0.486, 0.361, 0.965);
    float3 lilac = float3(0.753, 0.518, 0.988);
    float3 magenta = float3(0.52, 0.20, 0.80);

    float3 col = base;
    col += brightViolet * (glow1 * glow1 * (0.52 + 0.18 * ribbon1));
    col += deepViolet * (glow2 * glow2 * (0.70 + 0.20 * ribbon2));
    col += lilac * (glow3 * glow3 * 0.16 * ribbons);
    col += magenta * (0.05 * ribbons * (1.0 - uv.y * 0.6));

    // Keep the bottom deep black
    col *= (1.0 - 0.35 * smoothstep(0.55, 1.0, uv.y));

    // Faint vignette
    float2 centered = uv - float2(0.5, 0.42);
    float vig = 1.0 - smoothstep(0.35, 0.95, length(centered * float2(1.15, 1.0)));
    col *= (0.72 + 0.28 * vig);

    return half4(half3(clamp(col, float3(0.0), float3(1.0))), half(1.0));
}
