@_exported import CoreGraphics
@_exported import CoreVideo
import Foundation
@_exported import ImageIO

// A picture is a recipe: nothing is computed until a CIContext draws it, and then only the part that is asked for.
// The numbers are linear light, premultiplied by alpha, as Core Image does it by default. y grows upwards.

struct Area: Equatable {
  var x: Int, y: Int, width: Int, height: Int
  /// The whole pixels that a rectangle touches
  init(_ rect: CGRect) {
    let r = rect.integral, limit = 1e6 as CGFloat
    let x0 = max(r.minX, -limit), y0 = max(r.minY, -limit)
    x = Int(x0); y = Int(y0); width = Int(max(min(r.maxX, limit) - x0, 0)); height = Int(max(min(r.maxY, limit) - y0, 0))
  }
  init(x: Int, y: Int, width: Int, height: Int) { self.x = x; self.y = y; self.width = width; self.height = height }
  func grown(_ by: Int) -> Area { .init(x: x - by, y: y - by, width: width + 2 * by, height: height + 2 * by) }
}
/// Writes one row of a picture, whose y is given, from the left edge of the area that was asked for. Several rows may be made at once.
typealias Line = (Int, UnsafeMutablePointer<SIMD4<Float>>) -> Void
struct Pixels {
  let area: Area
  var data: [SIMD4<Float>]
  init(_ area: Area) { self.area = area; data = .init(repeating: .zero, count: area.width * area.height) }
  init(_ area: Area, _ color: (Int, Int) -> SIMD4<Float>) {
    self.init(area)
    data.withUnsafeMutableBufferPointer { data in
      rows(area.height, area.width) { row in var i = row * area.width; for x in area.x..<(area.x + area.width) { data[i] = color(x, area.y + row); i += 1 } }
    }
  }
  init(_ area: Area, _ line: @escaping Line) {
    self.area = area; let count = area.width * area.height
    data = .init(unsafeUninitializedCapacity: count) { data, made in
      made = count; guard let start = data.baseAddress, count > 0 else { return }
      rows(area.height, area.width) { line(area.y + $0, start + $0 * area.width) }
    }
  }
  func at(_ x: Int, _ y: Int) -> SIMD4<Float> {
    let i = x - area.x, j = y - area.y
    return i >= 0 && j >= 0 && i < area.width && j < area.height ? data[j * area.width + i] : .zero
  }
  /// Between pixels, whose middles are at .5
  func near(_ x: Float, _ y: Float) -> SIMD4<Float> {
    let u = x - 0.5, v = y - 0.5, i = u.rounded(.down), j = v.rounded(.down), s = u - i, t = v - j, a = Int(i), b = Int(j)
    let low = at(a, b) * (1 - s) + at(a + 1, b) * s, high = at(a, b + 1) * (1 - s) + at(a + 1, b + 1) * s
    return low * (1 - t) + high * t
  }
}
private let linearTable = (0...255).map { linear(Float($0) / 255) }
/// On while a context without a working color space draws: pictures and colors then keep their numbers as they are.
var unmanaged: Bool {
  get { Thread.current.threadDictionary["CIContext.unmanaged"] != nil }
  set { Thread.current.threadDictionary["CIContext.unmanaged"] = newValue ? true : nil }
}

public struct CIImageOption: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
  public static let applyOrientationProperty = Self(rawValue: "kCIImageApplyOrientationProperty"), colorSpace = Self(rawValue: "CIImageColorSpace"), properties = Self(rawValue: "CIImageProperties")
  // Pictures have 8 bits per color here, and are kept once drawn, so these change nothing
  public static let cacheImmediately = Self(rawValue: "kCIImageCacheImmediately"), toneMapHDRtoSDR = Self(rawValue: "kCIImageToneMapHDRtoSDR"), expandToHDR = Self(rawValue: "kCIImageExpandToHDR") }
public struct CIFormat: RawRepresentable, Hashable, Sendable { public let rawValue: Int32; public init(rawValue: Int32) { self.rawValue = rawValue }
  public static let ARGB8 = Self(rawValue: 265), BGRA8 = Self(rawValue: 266), RGBA8 = Self(rawValue: 264), RGBAh = Self(rawValue: 2056), RGBAf = Self(rawValue: 2312), ABGR8 = Self(rawValue: 267), R8 = Self(rawValue: 261), Rh = Self(rawValue: 2053), Rf = Self(rawValue: 2309)
  public static let RG8 = Self(rawValue: 262), RGh = Self(rawValue: 2054), RGf = Self(rawValue: 2310), A8 = Self(rawValue: 257), L8 = Self(rawValue: 259), R16 = Self(rawValue: 1797), RGBA16 = Self(rawValue: 1800)
  public static let A16 = Self(rawValue: 1793), Ah = Self(rawValue: 2049), Af = Self(rawValue: 2305), L16 = Self(rawValue: 1795), Lh = Self(rawValue: 2051), Lf = Self(rawValue: 2307), LA8 = Self(rawValue: 260), LA16 = Self(rawValue: 1796), LAh = Self(rawValue: 2052), LAf = Self(rawValue: 2308), RG16 = Self(rawValue: 1798) }

public final class CIImage: NSObject, NSCopying, @unchecked Sendable {
  /// Growing keeps the pixels as squares, as with codes
  var keepsSquares = false
  public let extent: CGRect
  let render: (Area) -> Pixels
  /// The same row by row, so that several changes of colors go over the pixels once
  let lines: (Area) -> Line
  public private(set) var cgImage: CGImage?
  /// The picture that this one is, without any filter, and how its pixels lie
  private var written: (picture: CGImage, way: CGImagePropertyOrientation)?
  public internal(set) var pixelBuffer: CVPixelBuffer?
  var texture: AnyObject?
  public private(set) var properties: [String: Any] = [:]
  public var url: URL? { nil }
  public var colorSpace: CGColorSpace? { cgImage?.colorSpace }
  init(_ extent: CGRect, _ render: @escaping (Area) -> Pixels) {
    self.extent = extent; self.render = render
    lines = { area in let all = render(area); return { y, to in all.data.withUnsafeBufferPointer { if let from = $0.baseAddress { to.update(from: from + (y - area.y) * area.width, count: area.width) } } } }
  }
  private init(_ extent: CGRect, _ render: @escaping (Area) -> Pixels, _ lines: @escaping (Area) -> Line) { self.extent = extent; self.render = render; self.lines = lines }
  /// `lines` is called once for each drawing, in the thread that draws; what it returns is called from several.
  init(_ extent: CGRect, lines: @escaping (Area) -> Line) { self.extent = extent; self.lines = lines; render = { Pixels($0, lines($0)) } }
  public func copy(with zone: NSZone? = nil) -> Any { self }

  /// A picture without a size
  public override convenience init() { self.init(.null) { Pixels($0) } }
  public convenience init(cgImage: CGImage, options: [CIImageOption: Any]? = nil) {
    let w = cgImage.width, h = cgImage.height, cache = Cache { () -> [UInt8] in
      var bytes = [UInt8](repeating: 0, count: w * h * 4)
      bytes.withUnsafeMutableBytes {
        CGContext(data: $0.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)?.draw(cgImage, in: CGRect(x: 0, y: 0, width: w, height: h))
      }
      return bytes
    }
    self.init(width: w, height: h) { cache.value }
    self.cgImage = cgImage; written = (cgImage, .up)
  }
  /// From rows of red, green, blue and alpha in sRGB, the top one first
  convenience init(width w: Int, height h: Int, _ read: @escaping () -> [UInt8]) {
    self.init(CGRect(x: 0, y: 0, width: w, height: h), lines: { area in
      let plain = unmanaged, bytes = read(), table = linearTable, left = min(max(-area.x, 0), area.width), right = max(min(w - area.x, area.width), left)
      return { y, to in
        guard y >= 0, y < h else { to.update(repeating: .zero, count: area.width); return }
        to.update(repeating: .zero, count: left); (to + right).update(repeating: .zero, count: area.width - right)
        bytes.withUnsafeBufferPointer { bytes in table.withUnsafeBufferPointer { table in
          var i = ((h - 1 - y) * w + area.x + left) * 4
          for x in left..<right {
            let a = bytes[i + 3]
            if plain { to[x] = SIMD4(Float(bytes[i]), Float(bytes[i + 1]), Float(bytes[i + 2]), Float(a)) / 255 }
            else if a == 255 { to[x] = .init(table[Int(bytes[i])], table[Int(bytes[i + 1])], table[Int(bytes[i + 2])], 1) }
            else if a == 0 { to[x] = .zero }
            else { let alpha = Float(a) / 255; var one = linear(SIMD4(Float(bytes[i]), Float(bytes[i + 1]), Float(bytes[i + 2]), 0) / 255 / alpha) * alpha; one.w = alpha; to[x] = one }
            i += 4
          }
        } }
      }
    })
  }
  public convenience init?(data: Data, options: [CIImageOption: Any]? = nil) {
    guard let source = CGImageSourceCreateWithData(data as NSData, nil), let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
    self.init(source, 0, image, options)
  }
  /// An empty picture if the source has none at that place
  public convenience init(cgImageSource source: CGImageSource, index: Int, options: [CIImageOption: Any]? = nil) {
    if let image = CGImageSourceCreateImageAtIndex(source, index, nil) { self.init(source, index, image, options) } else { self.init() }
  }
  private convenience init(_ source: CGImageSource, _ index: Int, _ image: CGImage, _ options: [CIImageOption: Any]?) {
    let found = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [String: Any] ?? [:]
    let orientation = (found[kCGImagePropertyOrientation as String] as? NSNumber).flatMap { CGImagePropertyOrientation(rawValue: $0.uint32Value) } ?? .up
    if options?[.applyOrientationProperty] as? Bool == true, orientation != .up { let turned = CIImage(cgImage: image).oriented(orientation); self.init(turned.extent, turned.render) } else { self.init(cgImage: image) }
    properties = found
  }
  public convenience init?(contentsOf url: URL, options: [CIImageOption: Any]? = nil) { guard let data = try? Data(contentsOf: url) else { return nil }; self.init(data: data, options: options) }
  public convenience init(color: CIColor) { let value = color.premultiplied, a = Float(color.alpha), plain = SIMD4(Float(color.red) * a, Float(color.green) * a, Float(color.blue) * a, a); self.init(.infinite) { let v = unmanaged ? plain : value; return Pixels($0) { _, _ in v } } }
  public class func empty() -> CIImage { CIImage(.null) { Pixels($0) } }
  public static let black = CIImage(color: .black), white = CIImage(color: .white), clear = CIImage(color: .clear), red = CIImage(color: .red), green = CIImage(color: .green), blue = CIImage(color: .blue)

  public func cropped(to rect: CGRect) -> CIImage {
    let kept = extent.intersection(rect), inside = Area(kept), lines = lines
    return CIImage(kept, lines: { area in
      let line = lines(area), left = min(max(inside.x - area.x, 0), area.width), right = max(min(inside.x + inside.width - area.x, area.width), left)
      return { y, to in
        guard y >= inside.y, y < inside.y + inside.height, left < right else { to.update(repeating: .zero, count: area.width); return }
        line(y, to); to.update(repeating: .zero, count: left); (to + right).update(repeating: .zero, count: area.width - right)
      }
    })
  }
  public func transformed(by matrix: CGAffineTransform) -> CIImage {
    if matrix.isIdentity { return self }
    let render = render, extent = extent
    // Whole steps need no mixing of pixels.
    if matrix.a == 1, matrix.b == 0, matrix.c == 0, matrix.d == 1, matrix.tx == matrix.tx.rounded(), matrix.ty == matrix.ty.rounded() {
      let dx = Int(matrix.tx), dy = Int(matrix.ty), lines = lines
      return CIImage(extent.isInfinite ? extent : extent.applying(matrix), lines: { area in let line = lines(.init(x: area.x - dx, y: area.y - dy, width: area.width, height: area.height)); return { y, to in line(y - dy, to) } })
    }
    if keepsSquares {
      let back = matrix.inverted()
      return CIImage(extent.isInfinite ? extent : extent.applying(matrix)) { area in
        let all = render(Area(CGRect(x: area.x, y: area.y, width: area.width, height: area.height).applying(back).insetBy(dx: -1, dy: -1)))
        return Pixels(area) { x, y in let p = CGPoint(x: Double(x) + 0.5, y: Double(y) + 0.5).applying(back); return all.at(Int(p.x.rounded(.down)), Int(p.y.rounded(.down))) }
      }
    }
    let back = matrix.inverted(), a = Float(back.a), b = Float(back.b), c = Float(back.c), d = Float(back.d), tx = Float(back.tx), ty = Float(back.ty)
    // Going down in size, every pixel is the mean of several places, or thin lines would be lost.
    let shrink = max((back.a * back.a + back.b * back.b).squareRoot(), (back.c * back.c + back.d * back.d).squareRoot()), steps = min(max(Int(shrink.rounded(.up)), 1), 8)
    return CIImage(extent.isInfinite ? extent : extent.applying(matrix)) { area in
      let source = CGRect(x: area.x, y: area.y, width: area.width, height: area.height).applying(back).insetBy(dx: -1, dy: -1)
      let all = render(Area(extent.isInfinite ? source : source.intersection(extent.insetBy(dx: -1, dy: -1))))
      // Upright pictures go on with their last pixels up to the edge.
      let flat = !extent.isInfinite && matrix.b == 0 && matrix.c == 0, x0 = Float(extent.minX) + 0.5, x1 = max(Float(extent.maxX) - 0.5, x0), y0 = Float(extent.minY) + 0.5, y1 = max(Float(extent.maxY) - 0.5, y0)
      let inside = Area(extent.isInfinite ? .infinite : extent.applying(matrix))
      return Pixels(area) { x, y in
        var sum = SIMD4<Float>.zero
        if flat { if x < inside.x || y < inside.y || x >= inside.x + inside.width || y >= inside.y + inside.height { return sum }
          for i in 0..<steps { for j in 0..<steps {
            let u = a * (Float(x) + (Float(i) + 0.5) / Float(steps)) + tx, v = d * (Float(y) + (Float(j) + 0.5) / Float(steps)) + ty
            sum += all.near(min(max(u, x0), x1), min(max(v, y0), y1))
          } }
          return sum / Float(steps * steps)
        }
        for i in 0..<steps { for j in 0..<steps {
          let u = Float(x) + (Float(i) + 0.5) / Float(steps), v = Float(y) + (Float(j) + 0.5) / Float(steps)
          sum += all.near(a * u + c * v + tx, b * u + d * v + ty)
        } }
        return sum / Float(steps * steps)
      }
    }
  }
  public func transformed(by matrix: CGAffineTransform, highQualityDownsample: Bool) -> CIImage { transformed(by: matrix) }
  public func samplingNearest() -> CIImage { let other = CIImage(extent, render); other.keepsSquares = true; return other }
  public func samplingLinear() -> CIImage { self }
  /// The same picture with other facts, which are written into a file made from it
  public func settingProperties(_ properties: [AnyHashable: Any]) -> CIImage {
    let other = CIImage(extent, render, lines)
    (other.keepsSquares, other.cgImage, other.written, other.pixelBuffer, other.texture) = (keepsSquares, cgImage, written, pixelBuffer, texture)
    other.properties = Dictionary(uniqueKeysWithValues: properties.compactMap { key, value in (key.base as? String).map { ($0, value) } })
    return other
  }
  /// A hint to keep the picture at this step. Here only whole pictures are kept.
  public func insertingIntermediate() -> CIImage { self }
  public func insertingIntermediate(cache: Bool) -> CIImage { self }
  public func oriented(_ orientation: CGImagePropertyOrientation) -> CIImage {
    if orientation == .up { return self }
    let out = transformed(by: orientationTransform(for: orientation)); if let cgImage { out.written = (cgImage, orientation) }
    return out
  }
  /// Draws the picture over a whole context, without the way through linear light. Not for one that a filter changed: then nothing happens.
  public func _drawWritten(in c: CGContext) -> Bool {
    guard let (picture, way) = written else { return false }
    c.saveGState(); defer { c.restoreGState() }
    c.scaleBy(x: CGFloat(c.width) / extent.width, y: CGFloat(c.height) / extent.height); c.concatenate(way._upright(picture.width, picture.height))
    c.draw(picture, in: CGRect(x: 0, y: 0, width: picture.width, height: picture.height)); return true
  }
  public func oriented(forExifOrientation orientation: Int32) -> CIImage { oriented(CGImagePropertyOrientation(rawValue: UInt32(orientation)) ?? .up) }
  public func orientationTransform(for orientation: CGImagePropertyOrientation) -> CGAffineTransform {
    let w = extent.width, h = extent.height
    let turn: CGAffineTransform = switch orientation {
    case .up: .identity
    case .upMirrored: .init(a: -1, b: 0, c: 0, d: 1, tx: w, ty: 0)
    case .down: .init(a: -1, b: 0, c: 0, d: -1, tx: w, ty: h)
    case .downMirrored: .init(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: h)
    case .leftMirrored: .init(a: 0, b: -1, c: -1, d: 0, tx: h, ty: w)
    case .right: .init(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: w)
    case .rightMirrored: .init(a: 0, b: 1, c: 1, d: 0, tx: 0, ty: 0)
    case .left: .init(a: 0, b: 1, c: -1, d: 0, tx: h, ty: 0)
    }
    return CGAffineTransform(translationX: -extent.minX, y: -extent.minY).concatenating(turn)
  }
  /// The pixels of the edge go on for ever.
  public func clampedToExtent() -> CIImage {
    guard !extent.isInfinite, !extent.isEmpty else { return self }
    let edge = Area(extent), render = render
    return CIImage(.infinite) { area in
      let x0 = min(max(area.x, edge.x), edge.x + edge.width - 1), x1 = min(max(area.x + area.width - 1, edge.x), edge.x + edge.width - 1)
      let y0 = min(max(area.y, edge.y), edge.y + edge.height - 1), y1 = min(max(area.y + area.height - 1, edge.y), edge.y + edge.height - 1)
      let all = render(.init(x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0 + 1))
      return Pixels(area) { all.at(min(max($0, x0), x1), min(max($1, y0), y1)) }
    }
  }
  public func clamped(to rect: CGRect) -> CIImage { cropped(to: rect).clampedToExtent() }
  public func composited(over below: CIImage) -> CIImage { blended(with: below) { $0 + $1 * (1 - $0.w) } }
  func blended(with below: CIImage, _ mix: @escaping (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float>) -> CIImage {
    let a = lines, b = below.lines
    return CIImage(extent.union(below.extent), lines: { area in
      let top = a(area), bottom = b(area)
      return { y, to in top(y, to); spare(area.width) { under in bottom(y, under); for x in 0..<area.width { to[x] = mix(to[x], under[x]) } } }
    })
  }
  /// Changes each color by itself, without its alpha in it.
  func mapped(_ change: @escaping (SIMD4<Float>) -> SIMD4<Float>) -> CIImage { mapped(later: { change }) }
  /// The same, where `make` works something out first. It is called once for each drawing.
  func mapped(later make: @escaping () -> (SIMD4<Float>) -> SIMD4<Float>) -> CIImage {
    let lines = lines
    return CIImage(extent, lines: { area in
      let line = lines(area), change = make()
      return { y, to in
        line(y, to)
        for x in 0..<area.width {
          let one = to[x], alpha = one.w
          if alpha == 0 { continue }
          var plain = one / alpha; plain.w = alpha
          var new = change(plain); let a = min(max(new.w, 0), 1); new *= a; new.w = a; to[x] = new
        }
      }
    })
  }
  /// Changes each color, premultiplied, by its place.
  func placed(_ change: @escaping (Int, Int, SIMD4<Float>) -> SIMD4<Float>) -> CIImage {
    let lines = lines
    return CIImage(extent, lines: { area in let line = lines(area); return { y, to in line(y, to); for x in 0..<area.width { to[x] = change(area.x + x, y, to[x]) } } })
  }
  public func settingAlphaOne(in extent: CGRect) -> CIImage { mapped { .init($0.x, $0.y, $0.z, 1) }.cropped(to: extent) }
  public func premultiplyingAlpha() -> CIImage { self }
  public func unpremultiplyingAlpha() -> CIImage { self }
  public func applyingGaussianBlur(sigma: Double) -> CIImage { blurred(Float(sigma)) }
  func blurred(_ sigma: Float) -> CIImage {
    guard sigma > 0.01 else { return self }
    let reach = Int((3 * sigma).rounded(.up)), render = render, lines = lines
    let weights = (-reach...reach).map { exp(-Float($0 * $0) / (2 * sigma * sigma)) }, sum = weights.reduce(0, +), kernel = weights.map { $0 / sum }
    return CIImage(extent.isInfinite ? extent : extent.insetBy(dx: -CGFloat(reach), dy: -CGFloat(reach))) { area in
      let large = coarse(sigma)
      return large > 1 ? softened(lines, large, kernel, area) : convolved(render(area.grown(reach)), kernel, area)
    }
  }
  public func applyingFilter(_ name: String, parameters: [String: Any] = [:]) -> CIImage {
    guard let filter = CIFilter(name: name, parameters: parameters) else { return self }
    if filter.inputKeys.contains(kCIInputImageKey) { filter.setValue(self, forKey: kCIInputImageKey) }
    return filter.outputImage ?? self
  }
  public override var description: String { "<CIImage extent [\(extent.minX) \(extent.minY) \(extent.width) \(extent.height)]>" }
}
/// Room for one row
func spare(_ width: Int, _ work: (UnsafeMutablePointer<SIMD4<Float>>) -> Void) {
  withUnsafeTemporaryAllocation(of: SIMD4<Float>.self, capacity: max(width, 1)) { room in room.initialize(repeating: .zero); work(room.baseAddress!) }
}
/// Rows of a big picture, shared out among the processors
func rows(_ count: Int, _ width: Int, _ work: (Int) -> Void) {
  if count * width < 20_000 { for y in 0..<count { work(y) }; return }
  let part = max(count / 32, 1)
  DispatchQueue.concurrentPerform(iterations: (count + part - 1) / part) { for y in ($0 * part)..<min(($0 + 1) * part, count) { work(y) } }
}
/// Across and then up. `all` reaches over `area` by half of the kernel on each side.
func convolved(_ all: Pixels, _ kernel: [Float], _ area: Area) -> Pixels {
  let n = kernel.count, w = all.area.width
  var across = [SIMD4<Float>](repeating: .zero, count: area.width * all.area.height), out = Pixels(area)
  kernel.withUnsafeBufferPointer { kernel in
    all.data.withUnsafeBufferPointer { source in across.withUnsafeMutableBufferPointer { to in
      rows(all.area.height, area.width) { y in
        for x in 0..<area.width {
          var sum = SIMD4<Float>.zero; let start = y * w + x
          for k in 0..<n { sum += source[start + k] * kernel[k] }
          to[y * area.width + x] = sum
        }
      }
    } }
    across.withUnsafeBufferPointer { source in out.data.withUnsafeMutableBufferPointer { out in
      rows(area.height, area.width) { y in
        let to = y * area.width
        for k in 0..<n { let weight = kernel[k], from = (y + k) * area.width; for x in 0..<area.width { out[to + x] += source[from + x] * weight } }
      }
    } }
  }
  return out
}
final class Cache<Value>: @unchecked Sendable {
  private let lock = NSLock(), make: () -> Value
  private var made: Value?
  init(_ make: @escaping () -> Value) { self.make = make }
  var value: Value { lock.withLock { if made == nil { made = make() }; return made! } }
}

public final class CIColor: NSObject, @unchecked Sendable {
  public let red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat
  public override convenience init() { self.init(red: 0, green: 0, blue: 0, alpha: 1) }
  public init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat = 1) { self.red = red; self.green = green; self.blue = blue; self.alpha = alpha; space = nil }
  /// Nil if the space isn't one of red, green and blue
  public init?(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat = 1, colorSpace: CGColorSpace) { guard colorSpace.model == .rgb else { return nil }; self.red = red; self.green = green; self.blue = blue; self.alpha = alpha; space = colorSpace }
  private let space: CGColorSpace?
  public convenience init(cgColor: CGColor) {
    let c = cgColor.converted(to: CGColorSpace(name: CGColorSpace.sRGB)!, intent: .defaultIntent, options: nil)?.components ?? [0, 0, 0, 1]
    self.init(red: c[0], green: c.count > 3 ? c[1] : c[0], blue: c.count > 3 ? c[2] : c[0], alpha: c.last!)
  }
  public static let black = CIColor(red: 0, green: 0, blue: 0), white = CIColor(red: 1, green: 1, blue: 1), clear = CIColor(red: 0, green: 0, blue: 0, alpha: 0), gray = CIColor(red: 0.5, green: 0.5, blue: 0.5)
  public static let red = CIColor(red: 1, green: 0, blue: 0), green = CIColor(red: 0, green: 1, blue: 0), blue = CIColor(red: 0, green: 0, blue: 1), yellow = CIColor(red: 1, green: 1, blue: 0), cyan = CIColor(red: 0, green: 1, blue: 1), magenta = CIColor(red: 1, green: 0, blue: 1)
  public var numberOfComponents: Int { 4 }
  /// Red, green, blue and alpha, for as long as the color lives
  public private(set) lazy var components: UnsafePointer<CGFloat> = { let all = UnsafeMutablePointer<CGFloat>.allocate(capacity: 4); all.initialize(from: [red, green, blue, alpha], count: 4); made = all; return UnsafePointer(all) }()
  private var made: UnsafeMutablePointer<CGFloat>?
  deinit { made?.deallocate() }
  public var colorSpace: CGColorSpace { space ?? CGColorSpace(name: CGColorSpace.sRGB)! }
  var light: SIMD4<Float> {
    func whole(_ v: CGFloat) -> Float { v < 0 ? -linear(Float(-v)) : linear(Float(v)) }
    guard let space, let name = (space.name as String?)?.lowercased(), !name.hasSuffix("extendedsrgb"), !name.hasSuffix("colorspacesrgb") else { return .init(whole(red), whole(green), whole(blue), Float(alpha)) }
    if name.contains("linearsrgb") { return .init(Float(red), Float(green), Float(blue), Float(alpha)) }
    guard let c = CGColor(colorSpace: space, components: [red, green, blue, alpha])?.converted(to: CGColorSpace(name: CGColorSpace.sRGB)!, intent: .defaultIntent, options: nil)?.components, c.count == 4 else { return .init(whole(red), whole(green), whole(blue), Float(alpha)) }
    return .init(whole(c[0]), whole(c[1]), whole(c[2]), Float(alpha))
  }
  var premultiplied: SIMD4<Float> { var v = light * Float(alpha); v.w = Float(alpha); return v }
  public override func isEqual(_ object: Any?) -> Bool { (object as? CIColor).map { ($0.red, $0.green, $0.blue, $0.alpha) == (red, green, blue, alpha) } ?? false }
  public override var hash: Int { [red, green, blue, alpha].hashValue }
}
public final class CIVector: NSObject, @unchecked Sendable {
  let values: [CGFloat]
  public init(values: [CGFloat]) { self.values = values }
  public init(values: UnsafePointer<CGFloat>, count: Int) { self.values = Array(UnsafeBufferPointer(start: values, count: count)) }
  public convenience init(x: CGFloat) { self.init(values: [x]) }
  public convenience init(x: CGFloat, y: CGFloat) { self.init(values: [x, y]) }
  public convenience init(x: CGFloat, y: CGFloat, z: CGFloat) { self.init(values: [x, y, z]) }
  public convenience init(x: CGFloat, y: CGFloat, z: CGFloat, w: CGFloat) { self.init(values: [x, y, z, w]) }
  public convenience init(cgPoint: CGPoint) { self.init(x: cgPoint.x, y: cgPoint.y) }
  public convenience init(cgRect: CGRect) { self.init(x: cgRect.minX, y: cgRect.minY, z: cgRect.width, w: cgRect.height) }
  public var count: Int { values.count }
  public func value(at index: Int) -> CGFloat { values.indices.contains(index) ? values[index] : 0 }
  public var x: CGFloat { value(at: 0) }
  public var y: CGFloat { value(at: 1) }
  public var z: CGFloat { value(at: 2) }
  public var w: CGFloat { value(at: 3) }
  public var cgPointValue: CGPoint { .init(x: x, y: y) }
  public var cgRectValue: CGRect { .init(x: x, y: y, width: z, height: w) }
}

public struct CIContextOption: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
  public static let useSoftwareRenderer = Self(rawValue: "software_renderer"), priorityRequestLow = Self(rawValue: "priority_request_low"), workingColorSpace = Self(rawValue: "working_color_space"), outputColorSpace = Self(rawValue: "output_color_space")
  public static let workingFormat = Self(rawValue: "working_format"), cacheIntermediates = Self(rawValue: "kCIContextCacheIntermediates"), highQualityDownsample = Self(rawValue: "high_quality_downsample"), allowLowPower = Self(rawValue: "kCIContextAllowLowPower"), name = Self(rawValue: "kCIContextName"), outputPremultiplied = Self(rawValue: "output_premultiplied"), memoryLimit = Self(rawValue: "kCIContextMemoryLimit") }
public struct CIImageRepresentationOption: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue } }
/// Draws on the processor.
public final class CIContext: NSObject, @unchecked Sendable {
  /// The space that filters work in, nil if colors stay as they are
  public let workingColorSpace: CGColorSpace?
  public let workingFormat: CIFormat
  public init(options: [CIContextOption: Any]? = nil) {
    let space = options?[.workingColorSpace]
    workingColorSpace = space is NSNull ? nil : space.flatMap { CFGetTypeID($0 as AnyObject) == CGColorSpace.typeID ? ($0 as! CGColorSpace) : nil } ?? CGColorSpace(name: CGColorSpace.linearSRGB)
    workingFormat = options?[.workingFormat] as? CIFormat ?? (options?[.workingFormat] as? NSNumber).map { CIFormat(rawValue: $0.int32Value) } ?? .RGBAh
    plain = options?[.workingColorSpace] is NSNull; plainOutput = plain || options?[.outputColorSpace] is NSNull
  }
  /// Without a working space nothing is converted; without one for the output, results keep the light they were worked out in.
  private let plain: Bool, plainOutput: Bool
  private func lines(_ image: CIImage, _ area: Area) -> Line {
    guard plain else { return image.lines(area) }
    unmanaged = true; defer { unmanaged = false }
    return image.lines(area)
  }
  public convenience init(cgContext: CGContext, options: [CIContextOption: Any]? = nil) { self.init(options: options); target = cgContext }
  private var target: CGContext?
  public func createCGImage(_ image: CIImage, from rect: CGRect) -> CGImage? {
    let area = Area(rect)
    guard area.width > 0, area.height > 0, area.width <= 32768, area.height <= 32768 else { return nil }
    if !plain, !plainOutput, rect == image.extent, let space = CGColorSpace(name: CGColorSpace.sRGB),
      let c = CGContext(data: nil, width: area.width, height: area.height, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue), image._drawWritten(in: c) { return c.makeImage() }
    let line = lines(image, area), plain = plain, count = area.width * area.height * 4
    let bytes = [UInt8](unsafeUninitializedCapacity: count) { bytes, made in
      made = count; let start = bytes.baseAddress!
      rows(area.height, area.width) { row in spare(area.width) { from in
        line(area.y + area.height - 1 - row, from)
        var to = start + row * area.width * 4
        for x in 0..<area.width {
          let one = from[x], a = min(max(one.w, 0), 1)
          var new = SIMD4<Float>.zero
          if a > 0 { new = plain ? pointwiseMin(pointwiseMax(one, .zero), .init(repeating: a)) : encoded(pointwiseMin(pointwiseMax(one / a, .zero), .one)) * a; new.w = a }
          // Adding 2^23 rounds, and leaves the whole number in the lowest bits.
          let bits = unsafeBitCast(new * 255 + 8_388_608, to: SIMD4<UInt32>.self) & 255
          UnsafeMutableRawPointer(to).storeBytes(of: bits.x | bits.y << 8 | bits.z << 16 | bits.w << 24, as: UInt32.self)
          to += 4
        }
      } }
    }
    guard let provider = CGDataProvider(data: Data(bytes) as NSData) else { return nil }
    return CGImage(width: area.width, height: area.height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: area.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
  }
  public func createCGImage(_ image: CIImage, from rect: CGRect, format: CIFormat, colorSpace: CGColorSpace?) -> CGImage? { createCGImage(image, from: rect) }
  public func draw(_ image: CIImage, in rect: CGRect, from source: CGRect) { if let target, let made = createCGImage(image, from: source) { target.draw(made, in: rect) } }
  public func render(_ image: CIImage, toBitmap data: UnsafeMutableRawPointer, rowBytes: Int, bounds: CGRect, format: CIFormat, colorSpace: CGColorSpace?) {
    let plain = plain || plainOutput && colorSpace == nil, name = (colorSpace?.name as String?)?.lowercased() ?? "", linear = name.contains("linear"), wide = name.contains("extended")
    let area = Area(bounds); CoreImage.write(Pixels(area, lines(image, area)), to: data, rowBytes: rowBytes, format: format) { one in
      if plain || linear && wide { return one }
      let a = min(max(one.w, 0), 1); if a == 0 { return .zero }
      // A space with "extended" in its name keeps what is darker than black and brighter than white.
      let v = one / a, w = wide ? v : pointwiseMin(pointwiseMax(v, .zero), .one)
      var new = (linear ? w : wide ? encoded(pointwiseMax(w, .zero)) - encoded(pointwiseMax(-w, .zero)) : encoded(w)) * a; new.w = a
      return new
    }
  }
  func file(_ image: CIImage, _ type: String, _ options: [CIImageRepresentationOption: Any]) -> Data? {
    let data = NSMutableData()
    guard let made = createCGImage(image, from: image.extent), let writer = CGImageDestinationCreateWithData(data, type as NSString, 1, nil) else { return nil }
    CGImageDestinationAddImage(writer, made, image.properties.merging(options.map { ($0.key.rawValue, $0.value) }) { $1 } as NSDictionary)
    return CGImageDestinationFinalize(writer) ? data as Data : nil
  }
  public func pngRepresentation(of image: CIImage, format: CIFormat, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) -> Data? { file(image, "public.png", options) }
  public func jpegRepresentation(of image: CIImage, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) -> Data? { file(image, "public.jpeg", options) }
  func write(_ data: Data?, to url: URL) throws {
    guard let data else { throw CocoaError(.fileWriteUnknown, userInfo: [NSFilePathErrorKey: url.path]) }
    try data.write(to: url)
  }
  public func writePNGRepresentation(of image: CIImage, to url: URL, format: CIFormat, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) throws {
    try write(pngRepresentation(of: image, format: format, colorSpace: colorSpace, options: options), to: url)
  }
  public func writeJPEGRepresentation(of image: CIImage, to url: URL, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) throws {
    try write(jpegRepresentation(of: image, colorSpace: colorSpace, options: options), to: url)
  }
  public func clearCaches() {}
}
