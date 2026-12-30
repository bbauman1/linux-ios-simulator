#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;
[[ stitchable ]] half4 checkers(float2 position, half4 color, float size, half4 other) {
    uint2 cell = uint2(position / size);
    return (cell.x + cell.y) % 2 == 0 ? color : other * color.a;
}
[[ stitchable ]] float2 wave(float2 position, float time, float4 bounds) {
    return position + float2(0, sin(time + position.x / bounds.z * 12) * 6);
}
[[ stitchable ]] half4 split(float2 position, SwiftUI::Layer layer, float by) {
    half4 c = layer.sample(position);
    c.r = layer.sample(position + float2(by, 0)).r;
    c.b = layer.sample(position - float2(by, 0)).b;
    c.a = max(c.a, max(c.r, c.b));
    return c;
}
[[ stitchable ]] half4 rings(float2 position, float4 bounds, device const half4 *colors, int count) {
    float d = distance(position, bounds.xy + bounds.zw / 2) / 8;
    return mix(colors[int(d) % count], colors[(int(d) + 1) % count], half(fract(d)));
}
