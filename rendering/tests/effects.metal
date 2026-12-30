#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

[[ stitchable ]] half4 swapped(float2 position, half4 color, float amount) {
    return mix(color, color.bgra, half(amount));
}
[[ stitchable ]] half4 places(float2 position, half4 color, float4 bounds) {
    return half4(half2(position / bounds.zw), 0.0, 1.0);
}
[[stitchable]] float2 shifted(float2 position, float2 by) { return position + by; }
[[ stitchable ]] half4 widest(float2 position, SwiftUI::Layer layer, float reach) {
    return max(layer.sample(position - float2(reach, 0)), max(layer.sample(position), layer.sample(position + float2(reach, 0))));
}
[[ stitchable ]] half4 stripes(float2 position, float width, device const half4 *colors, int count) {
    return colors[int(position.x / width) % count];
}
[[ stitchable ]] half4 looked_up(float2 position, half4 color, texture2d<half> table, device const float *shifts, int count) {
    constexpr sampler s(filter::nearest, address::clamp_to_edge);
    return table.sample(s, float2(shifts[count - 1], 0.5));
}
[[ stitchable ]] half4 steep(float2 position, half4 color) { return half4(dfdx(position.x) == 0.5 ? 1.0 : 0.0, color.gba); }
// Neighbouring pixels take different numbers of turns and different branches.
[[ stitchable ]] half4 parting(float2 position, half4 color) {
    half n = 0;
    for (int i = 0; i < int(position.x) % 5; i++) n += 0.2;
    if (position.x > 21 && int(position.x) != 30) { n = 1.0; }
    half2 both = half2(n, 0);
    both.yx = both.xy;
    return half4(both, position.x < 7 ? 1.0 : 0.0, 1.0);
}
half4 helper(half4 c) { return c; }
