import CoreGraphics
import Foundation

extension CIImage {
  /// From an app's own rows, the top one first. Without a color space the numbers are taken as they are.
  public convenience init(bitmapData d: Data, bytesPerRow: Int, size: CGSize, format f: CIFormat, colorSpace: CGColorSpace?) {
    let w = Int(size.width), h = Int(size.height), curved = colorSpace.map { $0.name as String? != CGColorSpace.linearSRGB as String && $0.name as String? != CGColorSpace.extendedLinearSRGB as String } ?? false, bytes = [UInt8](d)
    let pixel = switch f { case .RGBAf: 16; case .RGBAh, .RGBA16, .RGf: 8; case .Rf, .RGh: 4; case .R8, .A8, .L8: 1; case .RG8, .Rh, .R16: 2; default: 4 }
    func value(_ p: UnsafeRawBufferPointer, _ i: Int) -> SIMD4<Float> {
      func byte(_ k: Int) -> Float { Float(p[i + k]) / 255 }
      func half(_ k: Int) -> Float { Float(Float16(bitPattern: p.loadUnaligned(fromByteOffset: i + 2 * k, as: UInt16.self))) }
      func whole(_ k: Int) -> Float { p.loadUnaligned(fromByteOffset: i + 4 * k, as: Float.self) }
      func wide(_ k: Int) -> Float { Float(p.loadUnaligned(fromByteOffset: i + 2 * k, as: UInt16.self)) / 65535 }
      return switch f {
      case .RGBA8: .init(byte(0), byte(1), byte(2), byte(3))
      case .BGRA8: .init(byte(2), byte(1), byte(0), byte(3))
      case .ARGB8: .init(byte(1), byte(2), byte(3), byte(0))
      case .ABGR8: .init(byte(3), byte(2), byte(1), byte(0))
      case .RGBAf: .init(whole(0), whole(1), whole(2), whole(3))
      case .RGBAh: .init(half(0), half(1), half(2), half(3))
      case .RGBA16: .init(wide(0), wide(1), wide(2), wide(3))
      case .R8: .init(byte(0), 0, 0, 1)
      case .RG8: .init(byte(0), byte(1), 0, 1)
      case .Rh: .init(half(0), 0, 0, 1)
      case .RGh: .init(half(0), half(1), 0, 1)
      case .Rf: .init(whole(0), 0, 0, 1)
      case .RGf: .init(whole(0), whole(1), 0, 1)
      case .R16: .init(wide(0), 0, 0, 1)
      case .A8: .init(0, 0, 0, byte(0))
      case .L8: .init(byte(0), byte(0), byte(0), 1)
      default: .zero
      }
    }
    self.init(CGRect(x: 0, y: 0, width: w, height: h)) { area in
      bytes.withUnsafeBytes { p in
        Pixels(area) { x, y in
          guard x >= 0, y >= 0, x < w, y < h else { return .zero }
          let i = (h - 1 - y) * bytesPerRow + x * pixel
          guard i + pixel <= p.count else { return .zero }
          let v = value(p, i), a = v.w
          guard curved, a > 0 else { return v }
          return .init(linear(v.x / a) * a, linear(v.y / a) * a, linear(v.z / a) * a, a)
        }
      }
    }
  }
}
