import AVFoundation
import CoreVideo
import MetalKit
import SwiftUI

/// Draws a player's frames with a shader. Nothing else shows the video.
struct WavingVideo: UIViewRepresentable {
  let player: AVPlayer, strength: Float
  func makeCoordinator() -> Drawer { Drawer(player) }
  func makeUIView(context: Context) -> MTKView {
    let v = MTKView(frame: .zero, device: context.coordinator.device)
    v.colorPixelFormat = .bgra8Unorm; v.delegate = context.coordinator
    return v
  }
  func updateUIView(_ v: MTKView, context: Context) { context.coordinator.strength = strength }

  final class Drawer: NSObject, MTKViewDelegate {
    let device = MTLCreateSystemDefaultDevice()!
    var strength: Float = 0
    private let output = AVPlayerItemVideoOutput(pixelBufferAttributes: [
      kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange,
      kCVPixelBufferMetalCompatibilityKey as String: true
    ])
    private let queue: MTLCommandQueue, pipeline: MTLRenderPipelineState
    private var cache: CVMetalTextureCache?, luma: CVMetalTexture?, chroma: CVMetalTexture?

    init(_ player: AVPlayer) {
      queue = device.makeCommandQueue()!
      let library = device.makeDefaultLibrary()!, d = MTLRenderPipelineDescriptor()
      d.vertexFunction = library.makeFunction(name: "whole"); d.fragmentFunction = library.makeFunction(name: "waves")
      d.colorAttachments[0].pixelFormat = .bgra8Unorm
      pipeline = try! device.makeRenderPipelineState(descriptor: d)
      CVMetalTextureCacheCreate(nil, nil, device, nil, &cache)
      super.init()
      player.currentItem?.add(output)
    }
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}
    private func texture(_ b: CVPixelBuffer, _ plane: Int, _ format: MTLPixelFormat) -> CVMetalTexture? {
      var t: CVMetalTexture?
      CVMetalTextureCacheCreateTextureFromImage(nil, cache!, b, nil, format, CVPixelBufferGetWidthOfPlane(b, plane), CVPixelBufferGetHeightOfPlane(b, plane), plane, &t)
      return t
    }
    func draw(in view: MTKView) {
      let t = output.itemTime(forHostTime: CACurrentMediaTime())
      if output.hasNewPixelBuffer(forItemTime: t), let b = output.copyPixelBuffer(forItemTime: t, itemTimeForDisplay: nil) {
        luma = texture(b, 0, .r8Unorm); chroma = texture(b, 1, .rg8Unorm)
      }
      guard let luma, let chroma, let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable,
        let buffer = queue.makeCommandBuffer(), let e = buffer.makeRenderCommandEncoder(descriptor: pass) else { return }
      e.setRenderPipelineState(pipeline)
      e.setFragmentTexture(CVMetalTextureGetTexture(luma), index: 0)
      e.setFragmentTexture(CVMetalTextureGetTexture(chroma), index: 1)
      e.setFragmentBytes(&strength, length: 4, index: 0)
      e.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
      e.endEncoding(); buffer.present(drawable); buffer.commit()
    }
  }
}

/// A player layer, whose frames an app's compositor may have changed
struct PlainVideo: UIViewRepresentable {
  let player: AVPlayer
  final class Screen: UIView { override class var layerClass: AnyClass { AVPlayerLayer.self } }
  func makeUIView(context: Context) -> Screen { let v = Screen(); (v.layer as! AVPlayerLayer).player = player; return v }
  func updateUIView(_ v: Screen, context: Context) {}
}

/// A compositor that works with a compute shader
final class RoundWindow: NSObject, AVVideoCompositing {
  let sourcePixelBufferAttributes: [String: any Sendable]? = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferMetalCompatibilityKey as String: true]
  let requiredPixelBufferAttributesForRenderContext: [String: any Sendable] = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferMetalCompatibilityKey as String: true]
  private let queue: MTLCommandQueue, pipeline: MTLComputePipelineState, cache: CVMetalTextureCache

  override init() {
    let device = MTLCreateSystemDefaultDevice()!
    queue = device.makeCommandQueue()!
    pipeline = try! device.makeComputePipelineState(function: device.makeDefaultLibrary()!.makeFunction(name: "window")!)
    var c: CVMetalTextureCache?
    CVMetalTextureCacheCreate(nil, nil, device, nil, &c); cache = c!
    super.init()
  }
  func renderContextChanged(_ newRenderContext: AVVideoCompositionRenderContext) {}
  private func texture(_ b: CVPixelBuffer) -> CVMetalTexture? {
    var t: CVMetalTexture?
    CVMetalTextureCacheCreateTextureFromImage(nil, cache, b, nil, .bgra8Unorm, CVPixelBufferGetWidth(b), CVPixelBufferGetHeight(b), 0, &t)
    return t
  }
  func startRequest(_ r: AVAsynchronousVideoCompositionRequest) {
    guard let id = r.sourceTrackIDs.first, let from = r.sourceFrame(byTrackID: id.int32Value), let to = r.renderContext.newPixelBuffer(),
      let a = texture(from), let b = texture(to), let buffer = queue.makeCommandBuffer(), let e = buffer.makeComputeCommandEncoder() else {
      r.finish(with: NSError(domain: "RoundWindow", code: 1)); return
    }
    e.setComputePipelineState(pipeline)
    e.setTexture(CVMetalTextureGetTexture(a), index: 0); e.setTexture(CVMetalTextureGetTexture(b), index: 1)
    e.dispatchThreadgroups(MTLSize(width: (CVPixelBufferGetWidth(to) + 7) / 8, height: (CVPixelBufferGetHeight(to) + 7) / 8, depth: 1), threadsPerThreadgroup: MTLSize(width: 8, height: 8, depth: 1))
    e.endEncoding()
    buffer.addCompletedHandler { _ in _ = (a, b); r.finish(withComposedVideoFrame: to) }
    buffer.commit()
  }
}
