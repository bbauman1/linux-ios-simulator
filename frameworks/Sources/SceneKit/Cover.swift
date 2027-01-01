import CoreGraphics
import Dispatch
import SpriteKit
import UIKit

/// How a 2D scene mixes with the 3D one below. SceneKit mixes light, not the numbers of colors, and the scene's pixels become light with
/// their alpha: black at 0.5 lets 0.786 of the light through. All measured on Apple's simulator.
final class Cover {
  private static let light: [Float] = (0..<256).map { let v = Float($0) / 255; return v <= 0.04045 ? v / 12.92 : powf((v + 0.055) / 1.055, 2.4) }
  private static let steps = 4095
  private static let bytes: [UInt8] = (0...steps).map { let v = Float($0) / Float(steps); return UInt8(((v <= 0.0031308 ? v * 12.92 : 1.055 * powf(v, 1 / 2.4) - 0.055) * 255).rounded()) }
  @inline(__always) private static func byte(_ v: Float, _ table: UnsafePointer<UInt8>) -> UInt32 { UInt32(table[Int(min(max(v, 0), 1) * Float(steps) + 0.5)]) }

  let width: Int, height: Int
  private var pixels: [UInt32], rows = 0..<0
  /// Whether areas of it are colored and see-through. How those look depends on what is below.
  private(set) var needsBelow = false

  @MainActor init?(_ overlay: _SKOverlay, _ size: CGSize, _ width: Int, _ height: Int) {
    guard width > 0, height > 0, size.width > 0, size.height > 0 else { return nil }
    (self.width, self.height) = (width, height); pixels = [UInt32](repeating: 0, count: width * height)
    let drawn = pixels.withUnsafeMutableBytes { raw -> Bool in
      guard let context = CGContext(data: raw.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
      context.translateBy(x: 0, y: CGFloat(height)); context.scaleBy(x: CGFloat(width) / size.width, y: -CGFloat(height) / size.height)
      UIGraphicsPushContext(context); overlay.paint(context, size); UIGraphicsPopContext(); context.flush(); return true
    }
    guard drawn else { return nil }
    var first = height, last = -1, areas = 0
    pixels.withUnsafeBufferPointer { p in
      for y in 0..<height {
        var any = false, before: UInt32 = 0
        for x in 0..<width {
          let v = p[y * width + x]; if v == 0 { before = 0; continue }
          any = true; if v == before, v >> 24 < 255, v & 0xffffff != 0 { areas += 1 }; before = v
        }
        if any { first = min(first, y); last = y }
      }
    }
    rows = first <= last ? first..<(last + 1) : 0..<0; needsBelow = areas > 64
  }

  /// Goes over the used rows on all cores.
  private func work(_ body: @escaping (Int) -> Void) {
    let parts = min(8, rows.count); guard parts > 0 else { return }
    let from = rows.lowerBound, count = rows.count
    DispatchQueue.concurrentPerform(iterations: parts) { i in for y in (from + count * i / parts)..<(from + count * (i + 1) / parts) { body(y) } }
  }

  /// The pixels as a layer of their own. Black is right over everything, other see-through colors are right over a middle gray.
  func alone() -> CGImage? { made { v, _, _, light, bytes in
    let a = v >> 24, keep = 0.2140 * (1 - light[Int(a)]); var sum: Float = 0, own: Float = 0
    for shift in [UInt32(0), 8, 16] { let c = v >> shift & 255; sum += Float(Self.byte(light[Int(c)] + keep, bytes)); own += Float(c) }
    let most = max(v & 255, v >> 8 & 255, v >> 16 & 255), through = min(max((sum - own) / 3 / 127.5, 0), 1)
    return v & 0xffffff | max(UInt32((1 - through) * 255 + 0.5), most) << 24
  } }
  /// The same, with what is below already mixed in where it matters
  func over(_ below: Below) -> CGImage? { made { v, x, y, light, bytes in
    let b = below.at(x, y, self.width, self.height); return Self.mix(v, b, light, bytes)
  } }
  @inline(__always) private static func mix(_ v: UInt32, _ b: UInt32, _ light: UnsafePointer<Float>, _ bytes: UnsafePointer<UInt8>) -> UInt32 {
    let keep = 1 - light[Int(v >> 24)]; var out: UInt32 = 0
    for shift in [UInt32(0), 8, 16] { out |= byte(light[Int(v >> shift & 255)] + light[Int(b >> shift & 255)] * keep, bytes) << shift }
    let a = v >> 24, under = b >> 24; return out | (a + under * (255 - a) / 255) << 24
  }
  private func made(_ change: @escaping (UInt32, Int, Int, UnsafePointer<Float>, UnsafePointer<UInt8>) -> UInt32) -> CGImage? {
    var out = pixels; let width = width
    return out.withUnsafeMutableBufferPointer { p in
      nonisolated(unsafe) let p = p
      Self.light.withUnsafeBufferPointer { light in Self.bytes.withUnsafeBufferPointer { bytes in
        nonisolated(unsafe) let light = light.baseAddress!, bytes = bytes.baseAddress!
        work { y in
          var x = y * width; let end = x + width, start = x
          while x < end { let v = p[x], a = v >> 24; if a != 0, a != 255 { p[x] = change(v, x - start, y, light, bytes) }; x += 1 }
        }
      } }
      return CGImage._sim(rgba: UnsafeRawPointer(p.baseAddress!), width: width, height: height, bytesPerRow: width * 4, opaque: false)
    }
  }
  /// Everything in one picture, of the same size
  func onto(_ below: UnsafeMutablePointer<UInt32>, _ row: Int) {
    nonisolated(unsafe) let below = below; let width = width
    pixels.withUnsafeBufferPointer { p in
      nonisolated(unsafe) let p = p
      Self.light.withUnsafeBufferPointer { light in Self.bytes.withUnsafeBufferPointer { bytes in
        nonisolated(unsafe) let light = light.baseAddress!, bytes = bytes.baseAddress!
        work { y in for x in 0..<width { let v = p[y * width + x]; if v != 0 { below[y * row + x] = Self.mix(v, below[y * row + x], light, bytes) } } }
      } }
    }
  }
}

/// The 3D scene's picture, for the 2D scene over it. It can have fewer pixels.
struct Below {
  let pixels: [UInt32], width: Int, height: Int
  init(_ from: UnsafeRawPointer, _ width: Int, _ height: Int, _ row: Int) {
    (self.width, self.height) = (width, height)
    pixels = [UInt32](unsafeUninitializedCapacity: width * height) { p, count in for y in 0..<height { memcpy(p.baseAddress! + y * width, from + y * row, width * 4) }; count = width * height }
  }
  @inline(__always) func at(_ x: Int, _ y: Int, _ w: Int, _ h: Int) -> UInt32 { w == width && h == height ? pixels[y * width + x] : pixels[y * height / h * width + x * width / w] }
}
