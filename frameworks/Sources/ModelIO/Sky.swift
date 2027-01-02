import CoreGraphics
import Dispatch
import Foundation
import simd

/// A sky by day, as the six sides of a cube: light scattered by air and by haze, over ground that reflects some of it.
///
/// The formula is the usual one for a single scattering. Its constants are fitted to the numbers that Apple's simulator gives for 18
/// settings, and are 1 to 3% off for most, up to 13% where `upperAtmosphereScattering` is 1.
open class MDLSkyCubeTexture: MDLTexture, @unchecked Sendable {
  open var turbidity: Float = 0, sunElevation: Float = 0, sunAzimuth: Float = 0, upperAtmosphereScattering: Float = 0, groundAlbedo: Float = 0
  open var horizonElevation: Float = 0, groundColor: CGColor?
  open var gamma: Float = 0.45454547, exposure: Float = 0, brightness: Float = 0, contrast: Float = 0, saturation: Float = 0
  open var highDynamicRangeCompression = SIMD2<Float>(4, 16000)

  public init(name: String? = nil, channelEncoding: MDLTextureChannelEncoding, textureDimensions: vector_int2, turbidity: Float, sunElevation: Float, sunAzimuth: Float, upperAtmosphereScattering: Float, groundAlbedo: Float) {
    super.init(); self.name = name ?? ""; isCube = true; encoding = channelEncoding == .uInt8 || channelEncoding == .float32 ? channelEncoding : .float16
    let side = max(textureDimensions.x, 1); size = [side, side * 6]; stride = Int(side) * 4 * width
    if encoding == .uInt8 { gamma = 0.298437; highDynamicRangeCompression = [2.5, 7.499349] }
    (self.turbidity, self.sunElevation, self.sunAzimuth, self.upperAtmosphereScattering, self.groundAlbedo) = (turbidity, sunElevation, sunAzimuth, upperAtmosphereScattering, groundAlbedo)
  }
  public convenience init(name: String? = nil, channelEncoding: MDLTextureChannelEncoding, textureDimensions: vector_int2, turbidity: Float, sunElevation: Float, upperAtmosphereScattering: Float, groundAlbedo: Float) {
    self.init(name: name, channelEncoding: channelEncoding, textureDimensions: textureDimensions, turbidity: turbidity, sunElevation: sunElevation, sunAzimuth: 0, upperAtmosphereScattering: upperAtmosphereScattering, groundAlbedo: groundAlbedo)
  }
  private var width: Int { encoding == .uInt8 ? 1 : encoding == .float32 ? 4 : 2 }

  // MARK: The light

  /// One color channel's constants: how bright, how much air and haze scatter, how thick they are toward the horizon and the sun...
  private struct Channel {
    let E, r0, r1, m0, m1, off, so, gm, ms, gr, ga, pw, mb, sb, hp, k0, k1, ag: Float
    init(_ v: [Float]) { (E, r0, r1, m0, m1, off, so, gm, ms) = (v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8]); (gr, ga, pw, mb, sb, hp, k0, k1, ag) = (v[9], v[10], v[11], v[12], v[13], v[14], v[15], v[16], v[17]) }
  }
  private static let above = [
    Channel([-2.183, -1.644, 0.4229, -8.017, 6.186, -1.953, -3.398, 0.7189, 1.853, 0, 0.1202, 1.873, -0.05902, 0, -5.632, 0.1409, 1.351, -0.02809]),
    Channel([-0.8553, -2.557, 1.679, -6.635, 4.199, 0.2051, -9.664, 0.8813, 1.789, 0, 0.3015, 0.9917, -0.9284, 0, -2.048, 0.06201, -0.00474, -0.06498]),
    Channel([1.448, -6.966, 0.933, -7.452, -1.765, 0.08391, -4.611, 0.1692, 4.671, 0, 0.02573, 3.277, -4.74, 0, -3.995, -0.02083, 0.8382, -0.007128])]
  private static let below = [
    Channel([3.013, -2.616, -2.695, -2.368, -4.137, 0.013, 0.3845, 0.7686, 0.8001, 0, 0.7832, 0.6141, -0.1531, 0, -1.757, -0.01046, 0.9837, -0.1821]),
    Channel([-1.724, -0.8877, 4.912, -0.07109, 2.484, 2.999, -10.33, 0.7878, 1.437, 0, 0.3126, 1.0, -0.5922, 0, -0.7218, 0.001913, 0.01671, -0.03502]),
    Channel([-3.212, -1.39, 5.907, 0.1916, 2.875, 3.001, -16.18, -0.032, 3.179, 0, 0.06122, 2.718, -1.755, 0, -0.6321, 0.001595, 0.006888, -0.009539])]

  /// What doesn't depend on the direction, worked out once
  private struct Ready { var R, M, a, sun, G, p, soft, off, k0, k1, power: Float }
  private func ready(_ c: Channel, _ e: Float) -> Ready {
    let R = exp(c.r0) * (0.02 + pow(max(upperAtmosphereScattering, 0) + 1e-3, exp(c.hp)) * exp(c.r1)), M = exp(c.m0) * (0.02 + turbidity * exp(c.m1))
    let path = (e > 0 ? 1 / (sin(e) * sin(e) + 0.01).squareRoot() : 10) * exp(c.so)
    return Ready(R: R, M: M, a: exp(c.E) * (1 + c.ga * groundAlbedo + c.ag * groundAlbedo * groundAlbedo), sun: exp(-(R + M) * path), G: tanh(c.gm) * 0.95, p: 0, soft: exp(c.ms) + c.mb * turbidity, off: exp(min(max(c.off, -5), 3)), k0: c.k0, k1: c.k1, power: exp(c.pw))
  }
  private func light(_ q: Ready, _ up: Float, _ g: Float) -> Float {
    let pr = 0.75 * (1 + g * g), pm = (1 - q.G * q.G) / pow(1 + q.G * q.G - 2 * q.G * g, 1.5), all = q.R + q.M
    let l = q.a * (1 + q.k0 * exp(-6 * up) + q.k1 * up) * ((q.R * pr + q.M * pm) / all * q.sun + q.soft) * (1 - exp(-all / (up + q.off)))
    return pow(max(l, 1e-6), q.power)
  }
  /// Exposure and what follows, as measured
  private func finished(_ c: SIMD3<Float>) -> SIMD3<Float> {
    let weights = SIMD3<Float>(0.213, 0.715, 0.072); var v = c * exp2(0.753 * exposure)
    if brightness != 0 { v = v * (1 + 0.8 * brightness) + 1.296 * brightness * simd_dot(v, weights) }
    if contrast != 0 { v = 0.5 + (v - 0.5) * (1 + contrast) }
    if saturation != 0 {
      let own: Float = 1 + 0.227 * saturation, mixed: Float = 0.1078 * saturation * simd_dot(v, weights), whole: Float = exp2(0.17 * saturation) / max(1 + 0.119 * saturation, 0.1)
      v = (v * own - mixed) * whole
    }
    v = simd_max(v, .zero)
    let k = 1 + ((encoding == .uInt8 ? gamma + 0.15610847 : gamma) - 0.45454547) * 1.8; if abs(k - 1) > 1e-4, k > 0 { v = SIMD3(pow(v.x, k), pow(v.y, k), pow(v.z, k)) }
    if encoding != .uInt8, highDynamicRangeCompression.y < 100 { v = simd_min(v, SIMD3(repeating: 0.338 * pow(max(highDynamicRangeCompression.y, 1e-3), 0.385))) }
    return v
  }

  open override var hasAlphaValues: Bool { get { true } set {} }
  override func ready() { if bytes == nil { update() } }
  open func update() {
    let side = Int(size.x), width = width, e = (sunElevation - 0.5) * .pi, sun = SIMD3<Float>(sin(sunAzimuth) * cos(e), sin(e), -cos(sunAzimuth) * cos(e))
    let above = Self.above.map { ready($0, e) }, below = Self.below.map { ready($0, e) }, paint = groundColor.map { c in let v = rgba(c); return SIMD3(pow(v.x, 2.2), pow(v.y, 2.2), pow(v.z, 2.2)) * 2.7 }
    var out = Data(count: side * side * 6 * 4 * width)
    out.withUnsafeMutableBytes { raw in
      nonisolated(unsafe) let raw = raw
      DispatchQueue.concurrentPerform(iterations: side * 6) { row in
        let face = row / side, v = 1 - (Float(row % side) + 0.5) * 2 / Float(side)
        for x in 0..<side {
          let u = (Float(x) + 0.5) * 2 / Float(side) - 1
          let d = simd_normalize([SIMD3(1, v, -u), SIMD3(-1, v, u), SIMD3(u, 1, -v), SIMD3(u, -1, v), SIMD3(u, v, 1), SIMD3(-u, v, -1)][face]), g = simd_dot(d, sun), up = abs(d.y), set = d.y > 0 ? above : below
          let c = d.y <= 0 && paint != nil ? paint! * pow(up, 0.65) : SIMD3(self.light(set[0], up, g), self.light(set[1], up, g), self.light(set[2], up, g))
          let f = SIMD4(self.finished(c), 1), at = (row * side + x) * 4 * width
          for i in 0..<4 {
            switch width {
            case 4: raw.storeBytes(of: f[i], toByteOffset: at + i * 4, as: Float.self)
            case 2: raw.storeBytes(of: Float16(f[i]).bitPattern, toByteOffset: at + i * 2, as: UInt16.self)
            default:
              let l = log(max(f[i], 1e-4)); raw.storeBytes(of: i == 3 ? 255 : UInt8(min(max(exp(((-0.0026 * l + 0.0357) * l + 0.8608) * l + 0.1856) * 255, 0), 255)), toByteOffset: at + i, as: UInt8.self)
            }
          }
        }
      }
    }
    bytes = out
  }
}

extension MDLTexture {
  /// The texture as a picture. Numbers with more than 8 bits are colors too, cut off at 1.
  public var _simPicture: CGImage? {
    if let plain = imageFromTexture() { return plain.takeRetainedValue() }
    guard let d = texelDataWithTopLeftOrigin(), channels >= 1, encoding == .float16 || encoding == .float32 || encoding == .uInt8 else { return nil }
    let w = Int(size.x), h = Int(size.y), each = encoding == .uInt8 ? 1 : encoding == .float32 ? 4 : 2; guard d.count >= stride * h else { return nil }
    var out = [UInt8](repeating: 255, count: w * h * 4)
    d.withUnsafeBytes { raw in
      for y in 0..<h { for x in 0..<w { for c in 0..<4 {
        if c >= channels, c == 3 || channels > 1 { if c < 3 { out[(y * w + x) * 4 + c] = 0 }; continue }
        let at = y * stride + (x * channels + min(c, channels - 1)) * each
        let v: Float = each == 1 ? Float(raw[at]) / 255 : each == 4 ? raw.loadUnaligned(fromByteOffset: at, as: Float.self) : Float(Float16(bitPattern: raw.loadUnaligned(fromByteOffset: at, as: UInt16.self)))
        out[(y * w + x) * 4 + c] = UInt8(min(max(v, 0), 1) * 255 + 0.5)
      } } }
    }
    return CGDataProvider(data: Data(out) as CFData).flatMap { CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue), provider: $0, decode: nil, shouldInterpolate: true, intent: .defaultIntent) }
  }
}
