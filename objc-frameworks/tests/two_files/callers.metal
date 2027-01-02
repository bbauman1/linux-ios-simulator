// Both functions call one that another file defines.
#include "flip.h"
fragment half4 turned(float4 p [[position]]) { return half4(flip(half3(half(p.x), half(p.y), 0.5h)), 1.0h); }
[[stitchable]] half4 inverted(float2 p, half4 c) { return half4(flip(c.rgb), c.a); }
namespace One { [[stitchable]] half4 main(float2 p, half4 c) { return c; } }
namespace Two { [[stitchable]] half4 main(float2 p, half4 c) { return half4(flip(c.rgb), c.a); } }
