#pragma once
#include <metal_stdlib>
using namespace metal;
half3 flip(half3 c);
namespace Mix { half3 both(half3 a, thread const half3 &b); float2 swapped(float2); }
