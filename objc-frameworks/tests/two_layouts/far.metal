// Two files of a library may each have a struct of this name. It is large and used twice, so that the compiler doesn't inline what describes it.
#include <metal_stdlib>
using namespace metal;
struct Node { float4 tint; float4x4 world, view, both, turned; float2x3 box; };
kernel void farTint(constant Node &node [[buffer(0)]], device float4 *out [[buffer(1)]], uint i [[thread_position_in_grid]]) { out[i] = node.tint; }
kernel void farTurned(constant Node &node [[buffer(0)]], device float4 *out [[buffer(1)]], uint i [[thread_position_in_grid]]) { out[i] = node.turned * node.tint; }
