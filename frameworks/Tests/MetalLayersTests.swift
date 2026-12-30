import Foundation
import Metal

// One pass that draws into several layers of a texture at once, with more than one sample per pixel and with depth
@main struct Main {
  static let source = """
  #include <metal_stdlib>
  using namespace metal;
  struct Out { float4 position [[position]]; float4 color; uint layer [[render_target_array_index]]; };
  vertex Out corner(uint v [[vertex_id]], uint i [[instance_id]], constant float &depth [[buffer(0)]]) {
    float2 p = float2(v == 1 ? 3 : -1, v == 2 ? 3 : -1);
    return { float4(p, depth, 1), float4(i == 0, i == 1, i == 2, 1), i };
  }
  vertex Out half_(uint v [[vertex_id]], uint i [[instance_id]]) {  // the left half, up to the middle of the third pixel
    float2 p = float2(v & 1 ? -1 + 2 * 2.5 / 8 : -1, v & 2 ? 1 : -1);
    return { float4(p, 0.25, 1), float4(1), i };
  }
  fragment float4 paint(Out in [[stage_in]]) { return in.color; }
  """
  static func main() throws {
    let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!, library = try device.makeLibrary(source: source, options: nil)
    for samples in [1, 4] {
      func pipeline(_ v: String) throws -> any MTLRenderPipelineState {
        let d = MTLRenderPipelineDescriptor(); d.vertexFunction = library.makeFunction(name: v); d.fragmentFunction = library.makeFunction(name: "paint"); d.colorAttachments[0].pixelFormat = .rgba8Unorm
        d.depthAttachmentPixelFormat = .depth32Float; d.rasterSampleCount = samples; d.inputPrimitiveTopology = .triangle; return try device.makeRenderPipelineState(descriptor: d)
      }
      func layers(_ f: MTLPixelFormat, _ n: Int, _ mode: MTLStorageMode) -> any MTLTexture {
        let d = MTLTextureDescriptor(); d.textureType = n > 1 ? .type2DMultisampleArray : .type2DArray; d.pixelFormat = f; d.width = 8; d.height = 4; d.arrayLength = 3; d.sampleCount = n; d.usage = [.renderTarget, .shaderRead]; d.storageMode = mode
        return device.makeTexture(descriptor: d)!
      }
      let end = layers(.rgba8Unorm, 1, .shared), pass = MTLRenderPassDescriptor(), whole = try pipeline("corner"), left = try pipeline("half_")
      pass.renderTargetArrayLength = 3; pass.colorAttachments[0].loadAction = .clear; pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
      if samples > 1 { pass.colorAttachments[0].texture = layers(.rgba8Unorm, samples, .private); pass.colorAttachments[0].resolveTexture = end; pass.colorAttachments[0].storeAction = .multisampleResolve }
      else { pass.colorAttachments[0].texture = end; pass.colorAttachments[0].storeAction = .store }
      pass.depthAttachment.texture = layers(.depth32Float, samples, .private); pass.depthAttachment.loadAction = .clear; pass.depthAttachment.clearDepth = 1; pass.depthAttachment.storeAction = .dontCare
      let near = MTLDepthStencilDescriptor(); near.depthCompareFunction = .less; near.isDepthWriteEnabled = true
      let b = queue.makeCommandBuffer()!, e = b.makeRenderCommandEncoder(descriptor: pass)!; e.setDepthStencilState(device.makeDepthStencilState(descriptor: near))
      e.setRenderPipelineState(whole); var depth: Float = 0.5; e.setVertexBytes(&depth, length: 4, index: 0); e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3, instanceCount: 3)
      // White is nearer and only goes to the first two layers. What comes last lies behind and must not show.
      e.setRenderPipelineState(left); e.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: 2)
      e.setRenderPipelineState(whole); depth = 0.75; e.setVertexBytes(&depth, length: 4, index: 0); e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3, instanceCount: 3)
      e.endEncoding(); b.commit(); b.waitUntilCompleted(); check(b.error == nil, "\(samples) samples: \(String(describing: b.error))")
      let colors: [[UInt8]] = [[255, 0, 0, 255], [0, 255, 0, 255], [0, 0, 255, 255]]
      for l in 0..<3 {
        var p = [UInt8](repeating: 9, count: 8 * 4 * 4); end.getBytes(&p, bytesPerRow: 32, bytesPerImage: 128, from: MTLRegionMake2D(0, 0, 8, 4), mipmapLevel: 0, slice: l)
        func at(_ x: Int, _ y: Int) -> [UInt8] { Array(p[(y * 8 + x) * 4..<(y * 8 + x) * 4 + 4]) }
        for y in 0..<4 {
          same(at(0, y), l < 2 ? [255, 255, 255, 255] : colors[l], "\(samples) samples, layer \(l), row \(y), left"); same(at(3, y), colors[l], "\(samples) samples, layer \(l), row \(y), right of the edge"); same(at(7, y), colors[l], "\(samples) samples, layer \(l), row \(y), far right")
          // Two of the four samples lie left of the middle.
          if samples == 4, l < 2 { let other = Int(at(2, y)[1 - l]); check(abs(other - 128) <= 1, "layer \(l), row \(y): half covered, not \(other)") }
        }
      }
    }
    finish("layers")
  }
}
