import Foundation
import Metal

// What a shader gets from 0 / 0. A graphics chip's saturate, min and max leave NaN out, and shaders that draw grids count on that.
@main struct MetalNotANumberTests {
  static func main() throws {
    let source = """
    #include <metal_stdlib>
    using namespace metal;
    struct V { float4 position [[position]]; float2 at; float3 normal; };
    vertex V corner(uint i [[vertex_id]]) { V o; float2 p = float2((i & 1) * 4.0 - 1, (i >> 1) * 4.0 - 1); o.position = float4(p, 0, 1); o.at = p * 20; o.normal = float3(0, 0, 1); return o; }
    float cells(thread float3 &p, float3 size) { p = (p - size * floor(p / size)) / size; return p.x; }
    float line(float3 p, float3 side) { return dot(p, side) - 0.01; }
    fragment float4 grid(V in [[stage_in]]) {
      float3 p = float3(in.at, 50);
      cells(p, 10.0);
      const float x = line(p, float3(1, 0, 0)), y = line(p, float3(0, 1, 0)), z = line(p, float3(0, 0, 1));
      float xy = min(x, y) * dot(in.normal, float3(0, 0, 1)); xy = 1.0 - saturate(xy / fwidth(xy));
      float yz = min(y, z) * dot(in.normal, float3(1, 0, 0)); yz = 1.0 - saturate(yz / fwidth(yz));
      float xz = min(x, z) * dot(in.normal, float3(0, 1, 0)); xz = 1.0 - saturate(xz / fwidth(xz));
      return float4(xy, yz, xz, 1);
    }
    kernel void plain(device float *out [[buffer(0)]], constant float &zero [[buffer(1)]]) {
      const float n = zero / zero;
      out[0] = 1.0 - saturate(n); out[1] = max(n, 2.0); out[2] = min(n, 3.0); out[3] = clamp(n, 4.0, 5.0); out[4] = isnan(n) ? 1 : 0;
    }
    """
    let device = MTLCreateSystemDefaultDevice()!, library = try device.makeLibrary(source: source, options: nil), queue = device.makeCommandQueue()!
    let d = MTLRenderPipelineDescriptor()
    d.vertexFunction = library.makeFunction(name: "corner"); d.fragmentFunction = library.makeFunction(name: "grid"); d.colorAttachments[0].pixelFormat = .rgba8Unorm
    let t = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: 64, height: 64, mipmapped: false); t.usage = .renderTarget
    let target = device.makeTexture(descriptor: t)!, pass = MTLRenderPassDescriptor()
    pass.colorAttachments[0].texture = target; pass.colorAttachments[0].loadAction = .clear; pass.colorAttachments[0].storeAction = .store
    let buffer = queue.makeCommandBuffer()!, draw = buffer.makeRenderCommandEncoder(descriptor: pass)!
    draw.setRenderPipelineState(try device.makeRenderPipelineState(descriptor: d)); draw.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3); draw.endEncoding()
    let out = device.makeBuffer(length: 32)!, compute = buffer.makeComputeCommandEncoder()!; var zero: Float = 0
    compute.setComputePipelineState(try device.makeComputePipelineState(function: library.makeFunction(name: "plain")!))
    compute.setBuffer(out, offset: 0, index: 0); compute.setBytes(&zero, length: 4, index: 1)
    compute.dispatchThreads(MTLSize(width: 1, height: 1, depth: 1), threadsPerThreadgroup: MTLSize(width: 1, height: 1, depth: 1)); compute.endEncoding()
    buffer.commit(); buffer.waitUntilCompleted()
    var pixels = [UInt8](repeating: 0, count: 64 * 64 * 4); target.getBytes(&pixels, bytesPerRow: 256, from: MTLRegionMake2D(0, 0, 64, 64), mipmapLevel: 0)
    let every = stride(from: 0, to: pixels.count, by: 4)
    check(every.allSatisfy { pixels[$0 + 1] == 255 && pixels[$0 + 2] == 255 }, "0 / 0 saturates to 0")
    check(every.contains { pixels[$0] > 100 } && every.contains { pixels[$0] == 0 }, "the grid's lines show")
    let n = (0..<5).map { out.contents().load(fromByteOffset: $0 * 4, as: Float.self) }
    check(n == [1, 2, 3, 4, 1], "min, max and clamp leave NaN out: \(n)")
    finish("metal not a number")
  }
}
