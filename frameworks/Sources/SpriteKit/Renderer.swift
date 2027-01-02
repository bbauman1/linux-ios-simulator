import CoreGraphics
import Metal
import UIKit

/// Draws a scene into an app's own Metal pass. The nodes are painted into a texture, which then covers the viewport.
/// A guess: the scene's background color isn't drawn, because the pass has a clear color of its own.
open class SKRenderer: NSObject {
  private static let source = """
  #include <metal_stdlib>
  using namespace metal;
  struct Corner { float4 position [[position]]; float2 place; };
  vertex Corner corner(uint i [[vertex_id]]) { float2 p(i & 1, i >> 1); return {float4(p.x * 2 - 1, 1 - p.y * 2, 0, 1), p}; }
  fragment float4 pixel(Corner in [[stage_in]], texture2d<float> scene [[texture(0)]]) { constexpr sampler s(filter::nearest); return scene.sample(s, in.place); }
  """
  private let device: any MTLDevice
  private var states: [[UInt]: any MTLRenderPipelineState] = [:], library: (any MTLLibrary)?, last: TimeInterval?

  public init(device: any MTLDevice) { self.device = device }
  open var scene: SKScene? { didSet { if scene !== oldValue { last = nil } } }
  open var ignoresSiblingOrder = false, shouldCullNonVisibleNodes = true
  open var showsDrawCount = false, showsNodeCount = false, showsQuadCount = false, showsPhysics = false, showsFields = false

  open func update(atTime currentTime: TimeInterval) {
    let seconds = last.map { max(currentTime - $0, 0) } ?? 0; last = currentTime
    onMain { $0.scene?.frame(currentTime, seconds) }
  }
  open func render(withViewport viewport: CGRect, commandBuffer: any MTLCommandBuffer, renderPassDescriptor: MTLRenderPassDescriptor) {
    guard let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor) else { return }
    draw(viewport, encoder, renderPassDescriptor); encoder.endEncoding()
  }
  open func render(withViewport viewport: CGRect, renderCommandEncoder: any MTLRenderCommandEncoder, renderPassDescriptor: MTLRenderPassDescriptor, commandQueue: any MTLCommandQueue) {
    draw(viewport, renderCommandEncoder, renderPassDescriptor)
  }

  /// Nodes belong to the main actor, but apps may draw on a thread of their own, as long as nobody changes the scene meanwhile.
  private func onMain<R>(_ body: @MainActor (SKRenderer) -> R) -> R { withoutActuallyEscaping(body) { unsafeBitCast($0, to: ((SKRenderer) -> R).self)(self) } }

  private func draw(_ viewport: CGRect, _ encoder: any MTLRenderCommandEncoder, _ pass: MTLRenderPassDescriptor) {
    let width = Int(viewport.width.rounded()), height = Int(viewport.height.rounded())
    guard scene != nil, width > 0, height > 0, let target = pass.colorAttachments[0].texture else { return }
    let bytes = onMain { $0.pixels(width, height) }
    let light = [.rgba8Unorm_srgb, .bgra8Unorm_srgb, .bgr10_xr_srgb].contains(target.pixelFormat)
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: light ? .rgba8Unorm_srgb : .rgba8Unorm, width: width, height: height, mipmapped: false)
    guard let bytes, let texture = device.makeTexture(descriptor: d), let state = state(pass, target) else { return }
    bytes.withUnsafeBytes { texture.replace(region: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0, withBytes: $0.baseAddress!, bytesPerRow: width * 4) }
    encoder.setViewport(MTLViewport(originX: viewport.minX, originY: viewport.minY, width: viewport.width, height: viewport.height, znear: 0, zfar: 1))
    encoder.setRenderPipelineState(state); encoder.setFragmentTexture(texture, index: 0)
    encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
  }
  @MainActor private func pixels(_ width: Int, _ height: Int) -> [UInt32]? {
    guard let scene else { return nil }
    let size = CGSize(width: width, height: height); var all = [UInt32](repeating: 0, count: width * height)
    let drawn = all.withUnsafeMutableBytes { raw -> Bool in
      guard let context = CGContext(data: raw.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
      context.translateBy(x: 0, y: CGFloat(height)); context.scaleBy(x: 1, y: -1)
      UIGraphicsPushContext(context); defer { UIGraphicsPopContext() }
      let t = scene.toView(size)
      if scene.scaleMode == .aspectFit, scene.camera == nil { context.clip(to: scene.frame.applying(t)) }
      Lighting.begin(scene, t, size); Painter.paint(scene, context, t, scene.alpha, itself: false)
      context.flush(); return true
    }
    return drawn ? all : nil
  }
  private func state(_ pass: MTLRenderPassDescriptor, _ target: any MTLTexture) -> (any MTLRenderPipelineState)? {
    let depth = pass.depthAttachment.texture?.pixelFormat ?? .invalid, stencil = pass.stencilAttachment.texture?.pixelFormat ?? .invalid
    let key = [UInt(target.pixelFormat.rawValue), UInt(depth.rawValue), UInt(stencil.rawValue), UInt(target.sampleCount)]
    if let known = states[key] { return known }
    do {
      let library = try library ?? device.makeLibrary(source: Self.source, options: nil); self.library = library
      let d = MTLRenderPipelineDescriptor()
      d.vertexFunction = library.makeFunction(name: "corner"); d.fragmentFunction = library.makeFunction(name: "pixel"); d.rasterSampleCount = target.sampleCount
      d.depthAttachmentPixelFormat = depth; d.stencilAttachmentPixelFormat = stencil
      let c = d.colorAttachments[0]!; c.pixelFormat = target.pixelFormat; c.isBlendingEnabled = true
      c.sourceRGBBlendFactor = .one; c.sourceAlphaBlendFactor = .one; c.destinationRGBBlendFactor = .oneMinusSourceAlpha; c.destinationAlphaBlendFactor = .oneMinusSourceAlpha
      let made = try device.makeRenderPipelineState(descriptor: d); states[key] = made; return made
    } catch { print("tapsim: SKRenderer can't draw: \(error)"); return nil }
  }
}
