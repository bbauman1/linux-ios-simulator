#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;
[[ stitchable ]] half4 bands(float2 position, half4 color, float size) {
    return fract(position.x / size) < 0.5 ? color : half4(color.a, color.a * 0.5, 0, color.a);
}
[[ stitchable ]] float2 wave(float2 position, float height) {
    return position + float2(0, sin(position.x / 6) * height);
}
[[ stitchable ]] half4 stripes(float2 position, float size) {
    return fract((position.x + position.y) / size) < 0.5 ? half4(0, 0.4, 1, 1) : half4(1, 0.5, 0, 1);
}
