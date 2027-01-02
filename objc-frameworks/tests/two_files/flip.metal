#include "flip.h"
half3 flip(half3 c) { return 1.0h - c; }
namespace Mix { half3 both(half3 a, thread const half3 &b) { half3 sum(a + b); return sum * 0.5h; } float2 swapped(float2 p) { float2 q(float(p.y), p.x); return q; } }
