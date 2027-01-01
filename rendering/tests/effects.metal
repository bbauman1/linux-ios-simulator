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
// Large soft patterns, the last two with details that a few rows alone don't show.
static half3 soft(float2 p) { return half3(0.5 + 0.4 * sin(p.x * 0.03 + 2 * sin(p.y * 0.02)), 0.5 + 0.3 * cos(p.y * 0.04), 0.5 + 0.5 * sin((p.x + p.y) * 0.01)); }
[[ stitchable ]] half4 clouds(float2 position, half4 color) { return half4(soft(position), 1) * color.a; }
[[ stitchable ]] half4 ruled(float2 position, half4 color) { return half4(int(position.y) % 20 == 7 ? half3(1) : soft(position), 1); }
[[ stitchable ]] half4 stars(float2 position, half4 color) {
    float2 cell = floor(position / 6), at = position - cell * 6;
    int a = int(cell.x), b = int(cell.y);
    float2 star = float2((a * 7 + b * 3 + a * b) % 5, (a * 2 + b * 11 + a * b) % 6) + 0.5;
    return half4(all(abs(at - star) < 0.6) ? half3(1) : soft(position), 1);
}
// Few and small: the sky between them is soft.
[[ stitchable ]] half4 sky(float2 position, half4 color) {
    float2 cell = floor(position / 31), at = position - cell * 31;
    int a = int(cell.x), b = int(cell.y);
    float2 star = float2((a * 7 + b * 3 + a * b) % 29, (a * 2 + b * 11 + a * b) % 29) + 1.3;
    float glow = (a + b) % 3 ? 0 : a % 2 ? smoothstep(1.6, 0.0, distance(at, star)) : float(all(abs(at - star) < 0.5));
    return half4(soft(position) + half3(glow), 1);
}
// Turned, larger or smaller, and partly from outside the picture
[[ stitchable ]] half4 turned(float2 position, SwiftUI::Layer layer, float4 by) { return layer.sample(float2(position.x * by.x - position.y * by.y, position.x * by.y + position.y * by.x) + by.zw); }
// Reads from the opposite end of the view.
[[ stitchable ]] half4 opposite(float2 position, SwiftUI::Layer layer, float2 size) { return layer.sample(size - position); }
[[ stitchable ]] float2 opposite_place(float2 position, float2 size) { return size - position; }
