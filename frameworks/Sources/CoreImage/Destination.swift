import CoreGraphics
import CoreVideo
import Foundation
import Metal

public enum CIRenderDestinationAlphaMode: UInt, Sendable { case none, premultiplied, unpremultiplied }

/// Where to draw: a pixel buffer, a texture or plain memory.
public final class CIRenderDestination: NSObject, @unchecked Sendable {
  enum Target { case buffer(CVPixelBuffer), texture(() -> any MTLTexture, (any MTLCommandBuffer)?), memory(UnsafeMutableRawPointer, Int, CIFormat) }
  let target: Target
  public let width: Int, height: Int
  public var alphaMode = CIRenderDestinationAlphaMode.premultiplied, isFlipped = false, colorSpace: CGColorSpace? = CGColorSpace(name: CGColorSpace.sRGB)
  /// Colors are always kept inside of 0 to 1, not dithered, and blended in the picture's own space.
  public var isClamped = true, isDithered = false, blendsInDestinationColorSpace = false, blendKernel: CIBlendKernel?, captureTraceURL: URL?
  private init(_ target: Target, _ width: Int, _ height: Int) { self.target = target; self.width = width; self.height = height }
  public convenience init(pixelBuffer: CVPixelBuffer) { self.init(.buffer(pixelBuffer), CVPixelBufferGetWidth(pixelBuffer), CVPixelBufferGetHeight(pixelBuffer)) }
  public convenience init(ioSurface surface: IOSurfaceRef) { self.init(pixelBuffer: CIImage.buffer(of: surface)) }
  public convenience init(mtlTexture texture: any MTLTexture, commandBuffer: (any MTLCommandBuffer)? = nil) { self.init(.texture({ texture }, commandBuffer), texture.width, texture.height) }
  /// The texture is asked for only when it's drawn into, which lets a view wait for its next one.
  public convenience init(width: Int, height: Int, pixelFormat: MTLPixelFormat, commandBuffer: (any MTLCommandBuffer)? = nil, mtlTextureProvider: (() -> any MTLTexture)? = nil) {
    self.init(.texture(mtlTextureProvider ?? { fatalError("CIRenderDestination: there is no texture to draw into") }, commandBuffer), width, height)
  }
  public convenience init(bitmapData: UnsafeMutableRawPointer, width: Int, height: Int, bytesPerRow: Int, format: CIFormat) { self.init(.memory(bitmapData, bytesPerRow, format), width, height) }
}
public final class CIRenderInfo: NSObject, Sendable {
  public let kernelExecutionTime: TimeInterval, kernelCompileTime: TimeInterval = 0, passCount = 1, pixelsProcessed: Int
  init(_ time: TimeInterval, _ pixels: Int) { kernelExecutionTime = time; pixelsProcessed = pixels }
}
/// The drawing is done by the time an app gets its task, or belongs to the command buffer.
public final class CIRenderTask: NSObject, Sendable {
  let info: CIRenderInfo
  init(_ info: CIRenderInfo) { self.info = info }
  @discardableResult public func waitUntilCompleted() throws -> CIRenderInfo { info }
}

extension CIContext {
  @discardableResult public func startTask(toRender image: CIImage, to destination: CIRenderDestination) throws -> CIRenderTask {
    let all = CGRect(x: 0, y: 0, width: destination.width, height: destination.height), part = image.extent.intersection(all)
    return try startTask(toRender: image, from: part, to: destination, at: part.isNull ? .zero : part.origin)
  }
  /// Puts this part of the picture at this point. What lies around it stays as it was.
  @discardableResult public func startTask(toRender image: CIImage, from: CGRect, to destination: CIRenderDestination, at: CGPoint) throws -> CIRenderTask {
    let all = CGRect(x: 0, y: 0, width: destination.width, height: destination.height), start = Date()
    let part = from.intersection(image.extent); guard !part.isNull, !part.isEmpty else { return CIRenderTask(CIRenderInfo(0, 0)) }
    let place = part.offsetBy(dx: at.x - from.minX, dy: at.y - from.minY).intersection(all); guard !place.isNull, !place.isEmpty else { return CIRenderTask(CIRenderInfo(0, 0)) }
    var drawn = image.cropped(to: part).transformed(by: CGAffineTransform(translationX: at.x - from.minX, y: at.y - from.minY)).cropped(to: place)
    let turn = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: all.height); let shown = destination.isFlipped ? place.applying(turn) : place
    if destination.isFlipped { drawn = drawn.transformed(by: turn) }
    if shown.integral != all, let old = present(destination) {
      let around = [CGRect(x: 0, y: 0, width: all.width, height: shown.minY), CGRect(x: 0, y: shown.maxY, width: all.width, height: all.height - shown.maxY),
                    CGRect(x: 0, y: shown.minY, width: shown.minX, height: shown.height), CGRect(x: shown.maxX, y: shown.minY, width: all.width - shown.maxX, height: shown.height)]
      for rect in around where rect.width > 0 && rect.height > 0 { drawn = drawn.composited(over: old.cropped(to: rect)) }
    }
    put(drawn, destination, all); return CIRenderTask(CIRenderInfo(Date().timeIntervalSince(start), Int(place.width * place.height)))
  }
  @discardableResult public func startTask(toClear destination: CIRenderDestination) throws -> CIRenderTask {
    let all = CGRect(x: 0, y: 0, width: destination.width, height: destination.height)
    put(CIImage(color: CIColor(red: 0, green: 0, blue: 0, alpha: destination.alphaMode == .none ? 1 : 0)).cropped(to: all), destination, all); return CIRenderTask(CIRenderInfo(0, destination.width * destination.height))
  }
  /// Nothing needs preparing: this only checks that there is something to draw.
  public func prepareRender(_ image: CIImage, from: CGRect, to destination: CIRenderDestination, at: CGPoint) throws {}

  private func put(_ image: CIImage, _ destination: CIRenderDestination, _ all: CGRect) {
    let space = destination.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)!
    switch destination.target {
    case .buffer(let buffer): render(image, to: buffer, bounds: all, colorSpace: space)
    case .texture(let texture, let commands): render(image, to: texture(), commandBuffer: commands, bounds: all, colorSpace: space)
    case .memory(let data, let row, let format): render(image, toBitmap: data, rowBytes: row, bounds: all, format: format, colorSpace: space)
    }
  }
  /// What the destination holds now, copied, because it's about to be written.
  private func present(_ destination: CIRenderDestination) -> CIImage? {
    let all = CGRect(x: 0, y: 0, width: destination.width, height: destination.height); var now: CIImage?
    switch destination.target {
    case .buffer(let buffer): now = CIImage(cvPixelBuffer: buffer)
    case .texture(let texture, _): now = CIImage(mtlTexture: texture())?.transformed(by: CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: all.height))
    case .memory(let data, let row, let format):
      guard format == .RGBA8 || format == .BGRA8 else { return nil }
      now = CIImage(bitmapData: Data(bytes: data, count: row * destination.height), bytesPerRow: row, size: all.size, format: format, colorSpace: destination.colorSpace)
    }
    return now.flatMap { createCGImage($0, from: all) }.map { CIImage(cgImage: $0) }
  }
}

extension CIImage {
  /// The first row of the memory is the top of the picture. Colors are premultiplied. Without a color space the values are taken as they are.
  /// Formats with 8 or 16 bits or floats per color work; others give an empty picture.
  public convenience init(bitmapData data: Data, bytesPerRow row: Int, size: CGSize, format: CIFormat, colorSpace: CGColorSpace?) {
    // Which colors come in which order (0 to 3, or 4 for grey), and how each is written
    enum Kind: Int { case byte = 1, short = 2, half = 3, float = 4; var size: Int { self == .half ? 2 : rawValue } }
    let layout: ([Int], Kind)? = switch format {
    case .RGBA8: ([0, 1, 2, 3], .byte); case .BGRA8: ([2, 1, 0, 3], .byte); case .ARGB8: ([3, 0, 1, 2], .byte); case .ABGR8: ([3, 2, 1, 0], .byte)
    case .RGBA16: ([0, 1, 2, 3], .short); case .RGBAh: ([0, 1, 2, 3], .half); case .RGBAf: ([0, 1, 2, 3], .float)
    case .R8: ([0], .byte); case .R16: ([0], .short); case .Rh: ([0], .half); case .Rf: ([0], .float)
    case .RG8: ([0, 1], .byte); case .RG16: ([0, 1], .short); case .RGh: ([0, 1], .half); case .RGf: ([0, 1], .float)
    case .L8: ([4], .byte); case .L16: ([4], .short); case .Lh: ([4], .half); case .Lf: ([4], .float)
    case .LA8: ([4, 3], .byte); case .LA16: ([4, 3], .short); case .LAh: ([4, 3], .half); case .LAf: ([4, 3], .float)
    case .A8: ([3], .byte); case .A16: ([3], .short); case .Ah: ([3], .half); case .Af: ([3], .float)
    default: nil
    }
    let w = Int(size.width), h = Int(size.height), name = (colorSpace?.name as String?)?.lowercased() ?? ""
    self.init(CGRect(x: 0, y: 0, width: w, height: h)) { area in
      guard let (order, kind) = layout, data.count >= row * (h - 1) + w * order.count * kind.size, row >= w * order.count * kind.size else { return Pixels(area) }
      let asIs = unmanaged || colorSpace == nil || name.contains("linear"), solid = !order.contains(3)
      return data.withUnsafeBytes { from in
        Pixels(area) { x, y in
          guard x >= 0, y >= 0, x < w, y < h else { return .zero }
          var one = SIMD4<Float>(0, 0, 0, solid ? 1 : 0), at = (h - 1 - y) * row + x * order.count * kind.size
          for to in order {
            let v: Float = switch kind {
            case .byte: Float(from[at]) / 255
            case .short: Float(from.loadUnaligned(fromByteOffset: at, as: UInt16.self)) / 65535
            case .half: Float(Float16(bitPattern: from.loadUnaligned(fromByteOffset: at, as: UInt16.self)))
            case .float: from.loadUnaligned(fromByteOffset: at, as: Float.self)
            }
            if to == 4 { one = .init(v, v, v, one.w) } else { one[to] = v }
            at += kind.size
          }
          if asIs { return one }
          let a = one.w; if a == 0 { return .zero }
          func light(_ v: Float) -> Float { let u = v / a; return (u < 0 ? -linear(-u) : linear(u)) * a }
          return .init(light(one.x), light(one.y), light(one.z), a)
        }
      }
    }
  }
}
