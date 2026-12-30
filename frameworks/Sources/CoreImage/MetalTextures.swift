import CoreGraphics
import Foundation
import Metal

extension CIImage {
  /// Row 0 of the texture is at the bottom, so a picture that starts at the top comes out upside down, as on Apple.
  public convenience init?(mtlTexture t: any MTLTexture, options: [CIImageOption: Any]? = nil) {
    let w = t.width, h = t.height
    guard t.textureType == .type2D, _simPixels(t, opaque: false, linear: false, { _, _ in true }) == true else { return nil }
    self.init(width: w, height: h) {
      _simPixels(t, opaque: false, linear: false) { from, row in
        [UInt8](unsafeUninitializedCapacity: w * h * 4) { to, n in for y in 0..<h { memcpy(to.baseAddress! + (h - 1 - y) * w * 4, from + y * row, w * 4) }; n = w * h * 4 }
      } ?? .init(repeating: 0, count: w * h * 4)
    }
    texture = t as AnyObject
  }
  /// The texture that the picture was made of.
  public var metalTexture: (any MTLTexture)? { texture as? any MTLTexture }
}
extension CIContext {
  public convenience init(mtlDevice: any MTLDevice, options: [CIContextOption: Any]? = nil) { self.init(options: options) }
  public convenience init(mtlCommandQueue: any MTLCommandQueue, options: [CIContextOption: Any]? = nil) { self.init(options: options) }
  /// The bottom of the picture goes into row 0, as in Apple's simulator, so a texture that becomes a picture and is drawn again stays the right way up. With a command buffer it's drawn when that runs, after what comes before it.
  public func render(_ image: CIImage, to texture: any MTLTexture, commandBuffer: (any MTLCommandBuffer)?, bounds: CGRect, colorSpace: CGColorSpace) {
    let area = bounds.integral, w = min(Int(area.width), texture.width), h = min(Int(area.height), texture.height)
    guard w > 0, h > 0 else { return }
    nonisolated(unsafe) let texture = texture
    let draw: @Sendable () -> Void = { [self] in
      let format: CIFormat? = switch texture.pixelFormat { case .rgba8Unorm, .rgba8Unorm_srgb: .RGBA8; case .bgra8Unorm, .bgra8Unorm_srgb: .BGRA8; case .rgba16Float: .RGBAh; case .rgba32Float: .RGBAf; case .r8Unorm: .R8; default: nil }
      guard let format else { NSLog("tapsim: Core Image can't draw into the pixel format %lu", texture.pixelFormat.rawValue); return }
      let size = format == .RGBAh ? 8 : format == .RGBAf ? 16 : format == .R8 ? 1 : 4
      var bytes = [UInt8](repeating: 0, count: w * h * size)
      bytes.withUnsafeMutableBytes {
        render(image, toBitmap: $0.baseAddress!, rowBytes: w * size, bounds: CGRect(x: area.minX, y: area.minY, width: CGFloat(w), height: CGFloat(h)), format: format, colorSpace: colorSpace)
        for y in 0..<h { texture.replace(region: MTLRegionMake2D(0, h - 1 - y, w, 1), mipmapLevel: 0, withBytes: $0.baseAddress! + y * w * size, bytesPerRow: w * size) }
      }
    }
    if let commandBuffer { _simRun(commandBuffer, draw) } else { draw() }
  }
}
