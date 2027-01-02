import CoreGraphics
import CoreImage
import Metal
import UIKit

open class SKTexture: NSObject, NSCopying {
  private(set) var image: CGImage?
  let points: CGSize
  /// The part of another texture that this one shows, in units of it with y upwards.
  let part: CGRect
  /// The one that it is a part of. Shaders see all of that.
  private(set) var whole: SKTexture?
  open var filteringMode = SKTextureFilteringMode.linear, usesMipmaps = false
  /// Copies with the image's colors multiplied, by color.
  private var tints: [SIMD3<UInt8>: CGImage] = [:]
  lazy var alpha = AlphaMask(image)
  var made: (any MTLTexture)?

  init(_ image: CGImage?, points: CGSize, part: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1)) { (self.image, self.points, self.part) = (image, points, part) }
  /// Empty: a sprite with it shows nothing.
  public convenience override init() { self.init(nil, points: .zero) }
  public convenience init(image: UIImage) { self.init(image.cgImage, points: image.size) }
  public convenience init(cgImage image: CGImage) { self.init(image, points: CGSize(width: image.width, height: image.height)) }
  public convenience init(imageNamed name: String) {
    let image = Self.named(name)
    self.init(image?.cgImage, points: image?.size ?? CGSize(width: 128, height: 128))
  }
  public convenience init(rect: CGRect, in texture: SKTexture) {
    let r = CGRect(x: rect.minX, y: 1 - rect.maxY, width: rect.width, height: rect.height)
    let crop = texture.image.flatMap { image in
      image.cropping(to: CGRect(x: r.minX * CGFloat(image.width), y: r.minY * CGFloat(image.height), width: r.width * CGFloat(image.width), height: r.height * CGFloat(image.height)))
    }
    self.init(crop, points: CGSize(width: texture.points.width * rect.width, height: texture.points.height * rect.height), part: rect)
    filteringMode = texture.filteringMode; whole = texture
  }
  public convenience init(data: Data, size: CGSize) { self.init(Self.picture([UInt8](data), Int(size.width), Int(size.height)), points: size) }
  public convenience init(data: Data, size: CGSize, flipped: Bool) {
    let w = Int(size.width), h = Int(size.height), bytes = [UInt8](data)
    guard flipped, w > 0, h > 0, bytes.count >= w * h * 4 else { self.init(data: data, size: size); return }
    self.init(Self.picture((0..<h).reversed().flatMap { bytes[$0 * w * 4..<($0 + 1) * w * 4] }, w, h), points: size)
  }
  /// The rows are `rowLength` pixels apart, and each begins at a multiple of `alignment` bytes.
  public convenience init(data: Data, size: CGSize, rowLength: UInt32, alignment: UInt32) {
    let w = Int(size.width), h = Int(size.height), bytes = [UInt8](data), even = max(Int(alignment), 1), row = (max(Int(rowLength), w) * 4 + even - 1) / even * even
    guard w > 0, h > 0, bytes.count >= (h - 1) * row + w * 4 else { self.init(nil, points: size); return }
    self.init(Self.picture((0..<h).flatMap { bytes[$0 * row..<$0 * row + w * 4] }, w, h), points: size)
  }
  public convenience init(vectorNoiseWithSmoothness smoothness: CGFloat, size: CGSize) { self.init(noiseWithSmoothness: smoothness, size: size, grayscale: false) }
  public convenience init(noiseWithSmoothness smoothness: CGFloat, size: CGSize, grayscale: Bool) {
    let width = max(Int(size.width), 1), height = max(Int(size.height), 1), cell = max(1, Int(1 + smoothness * 32)), across = width / cell + 2, down = height / cell + 2
    let seeds = (0..<across * down * 3).map { _ in Float.random(in: 0...255) }
    var bytes = [UInt8](repeating: 255, count: width * height * 4)
    for y in 0..<height { for x in 0..<width {
      let cx = x / cell, cy = y / cell, fx = Float(x % cell) / Float(cell), fy = Float(y % cell) / Float(cell)
      for c in 0..<3 {
        let k = grayscale ? 0 : c
        func seed(_ x: Int, _ y: Int) -> Float { seeds[(y * across + x) * 3 + k] }
        let top = seed(cx, cy) * (1 - fx) + seed(cx + 1, cy) * fx, bottom = seed(cx, cy + 1) * (1 - fx) + seed(cx + 1, cy + 1) * fx
        bytes[(y * width + x) * 4 + c] = UInt8(top * (1 - fy) + bottom * fy)
      }
    } }
    self.init(Self.picture(bytes, width, height), points: CGSize(width: width, height: height))
  }

  open func size() -> CGSize { points }
  open func textureRect() -> CGRect { part }
  open func cgImage() -> CGImage { image ?? Self.picture([0, 0, 0, 0], 1, 1)! }
  open func applying(_ filter: CIFilter) -> SKTexture {
    guard let image else { return self }
    let given = CIImage(cgImage: image); filter.setValue(given, forKey: kCIInputImageKey)
    guard let result = filter.outputImage, let made = CIContext().createCGImage(result, from: given.extent) else { return self }
    let new = SKTexture(made, points: points); new.filteringMode = filteringMode; return new
  }
  /// Shows other pixels from now on
  func show(_ new: CGImage?) { image = new; tints = [:]; made = nil; alpha = AlphaMask(new) }
  open func generatingNormalMap() -> SKTexture { generatingNormalMap(withSmoothness: 0, contrast: 1) }
  open func generatingNormalMap(withSmoothness smoothness: CGFloat, contrast: CGFloat) -> SKTexture {
    let map = SKTexture(bumps(smoothness, contrast), points: points); map.filteringMode = filteringMode; return map
  }
  open func preload(completionHandler done: @escaping () -> Void) { let done = UnsafeSend(done); DispatchQueue.main.async { done.value() } }
  open func preload() async {}
  open class func preload(_ textures: [SKTexture], withCompletionHandler done: @escaping () -> Void) { let done = UnsafeSend(done); DispatchQueue.main.async { done.value() } }
  open class func preload(_ textures: [SKTexture]) async {}
  open func copy(with zone: NSZone? = nil) -> Any { let copy = SKTexture(image, points: points, part: part); copy.filteringMode = filteringMode; copy.whole = whole; return copy }

  /// The image with its colors multiplied, as a sprite's `color` and `colorBlendFactor` ask for.
  func tinted(_ color: SIMD3<Float>) -> CGImage? {
    // Particles change color all the time, so near colors share a copy.
    let c = (color.clamped(lowerBound: .zero, upperBound: .one) * 31).rounded(.toNearestOrEven)
    let key = SIMD3<UInt8>(UInt8(c.x), UInt8(c.y), UInt8(c.z))
    guard key != SIMD3(31, 31, 31), let image else { return image }
    if let known = tints[key] { return known }
    guard var bytes = Self.bytes(image) else { return image }
    let m = SIMD3<Int>(Int(c.x) * 256 / 31, Int(c.y) * 256 / 31, Int(c.z) * 256 / 31)
    bytes.withUnsafeMutableBufferPointer { p in
      for i in stride(from: 0, to: p.count, by: 4) {
        p[i] = UInt8(Int(p[i]) * m.x >> 8); p[i + 1] = UInt8(Int(p[i + 1]) * m.y >> 8); p[i + 2] = UInt8(Int(p[i + 2]) * m.z >> 8)
      }
    }
    if tints.count > 256 { tints = [:] }
    let result = Self.picture(bytes, image.width, image.height)
    tints[key] = result
    return result
  }

  static func bytes(_ image: CGImage) -> [UInt8]? {
    var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
    let drawn = bytes.withUnsafeMutableBytes { p in
      guard let context = CGContext(data: p.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4,
                                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
      context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
      return context.data != nil
    }
    return drawn ? bytes : nil
  }
  static func picture(_ bytes: [UInt8], _ width: Int, _ height: Int) -> CGImage? {
    guard width > 0, height > 0, bytes.count >= width * height * 4, let provider = CGDataProvider(data: Data(bytes) as CFData) else { return nil }
    return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                   bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
  }

  /// An image of the app, or one inside any of its `.atlas` folders.
  static func named(_ name: String) -> UIImage? { UIImage(named: name) ?? SKTextureAtlas.image(name) }
}

open class SKTextureAtlas: NSObject {
  private let images: [String: UIImage]
  open var textureNames: [String] { images.keys.sorted() }
  private init(images: [String: UIImage]) { self.images = images }
  public convenience init(named name: String) { self.init(images: Self.folders[name] ?? [:]) }
  public convenience init(dictionary: [String: Any]) {
    self.init(images: dictionary.compactMapValues { $0 as? UIImage ?? ($0 as? String).flatMap { UIImage(contentsOfFile: $0) } })
  }
  open func textureNamed(_ name: String) -> SKTexture {
    let base = Self.base(name)
    return images[base].map { SKTexture(image: $0) } ?? SKTexture(imageNamed: name)
  }
  open func preload(completionHandler done: @escaping () -> Void) { let done = UnsafeSend(done); DispatchQueue.main.async { done.value() } }
  open class func preloadTextureAtlases(_ atlases: [SKTextureAtlas], withCompletionHandler done: @escaping () -> Void) { let done = UnsafeSend(done); DispatchQueue.main.async { done.value() } }
  open class func preloadTextureAtlasesNamed(_ names: [String], withCompletionHandler done: @escaping ((any Error)?, [SKTextureAtlas]) -> Void) {
    let atlases = UnsafeSend(names.map { SKTextureAtlas(named: $0) }), done = UnsafeSend(done)
    DispatchQueue.main.async { done.value(nil, atlases.value) }
  }

  static func image(_ name: String) -> UIImage? { folders.values.lazy.compactMap { $0[base(name)] }.first }
  /// `player@2x.png` is found as `player`.
  private static func base(_ file: String) -> String {
    var name = (file as NSString).pathExtension.lowercased() == "png" || (file as NSString).pathExtension.lowercased().hasPrefix("jp") ? (file as NSString).deletingPathExtension : file
    for end in ["~iphone", "~ipad", "@2x", "@3x"] where name.hasSuffix(end) { name = String(name.dropLast(end.count)) }
    return name
  }
  /// The images of every atlas folder in the app, the sharpest of each.
  nonisolated(unsafe) private static let folders: [String: [String: UIImage]] = {
    var all: [String: [String: UIImage]] = [:]
    for case let path as String in FileManager.default.enumerator(atPath: Bundle.main.bundlePath) ?? .init() {
      let folder = (path as NSString).deletingLastPathComponent, file = (path as NSString).lastPathComponent
      // A folder inside an atlas belongs to it, whatever it is called.
      let atlases = folder.split(separator: "/").filter { $0.hasSuffix(".atlas") }.map { String($0.dropLast(6)) }
      guard !atlases.isEmpty, ["png", "jpg", "jpeg"].contains((file as NSString).pathExtension.lowercased()) else { continue }
      let name = base(file)
      guard let image = UIImage(contentsOfFile: Bundle.main.bundlePath + "/" + path) else { continue }
      for atlas in atlases {
        if let known = all[atlas]?[name], known.scale >= image.scale { continue }
        all[atlas, default: [:]][name] = image
      }
    }
    // Atlases in an asset catalog. A folder with a namespace puts its name in front of the image's.
    let index = Bundle.main.bundlePath + "/Assets.simassets/index.json"
    let compiled = FileManager.default.contents(atPath: index).flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
    for (atlas, names) in compiled?["atlases"] as? [String: [String]] ?? [:] {
      for name in names { if let image = UIImage(named: name) { all[atlas, default: [:]][(name as NSString).lastPathComponent] = image } }
    }
    return all
  }()
}

/// Which pixels of an image are more than half opaque, on a grid of at most 64 cells a side.
struct AlphaMask {
  var width = 0, height = 0, solid: [Bool] = []
  lazy var contour = traced()
  /// How large a pixel of the image is here
  private(set) var texel = CGPoint(x: 1, y: 1)
  init(_ image: CGImage?, threshold: Float = 0.5, longest: Int = 64) {
    guard let image, let bytes = SKTexture.bytes(image), image.width > 0, image.height > 0 else { return }
    let step = max(1, Double(max(image.width, image.height)) / Double(longest))
    width = max(1, Int(Double(image.width) / step)); height = max(1, Int(Double(image.height) / step))
    texel = CGPoint(x: Double(width) / Double(image.width), y: Double(height) / Double(image.height))
    solid = [Bool](repeating: false, count: width * height)
    for y in 0..<height { for x in 0..<width {
      let px = min(Int((Double(x) + 0.5) * Double(image.width) / Double(width)), image.width - 1)
      let py = min(Int((Double(y) + 0.5) * Double(image.height) / Double(height)), image.height - 1)
      solid[y * width + x] = Float(bytes[(py * image.width + px) * 4 + 3]) / 255 >= threshold
    } }
  }
  private func at(_ x: Int, _ y: Int) -> Bool { x >= 0 && y >= 0 && x < width && y < height && solid[y * width + x] }

  /// Convex pieces that cover the solid part of a picture of this size, with the origin in its middle and y upwards.
  func pieces(_ size: CGSize) -> [[CGPoint]] {
    guard solid.contains(true) else { return [] }
    let sx = size.width / CGFloat(width), sy = size.height / CGFloat(height)
    func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * sx - size.width / 2, y: size.height / 2 - y * sy) }
    // The outline of each row's solid cells, for a hull. Most sprites of games are nearly convex, and a hull rolls and bounces best.
    var corners: [CGPoint] = [], count = 0
    for y in 0..<height {
      guard let first = (0..<width).first(where: { at($0, y) }), let last = (0..<width).last(where: { at($0, y) }) else { continue }
      for (cx, cy) in [(first, y), (first, y + 1), (last + 1, y), (last + 1, y + 1)] { corners.append(point(CGFloat(cx), CGFloat(cy))) }
      count += (0..<width).reduce(0) { $0 + (at($1, y) ? 1 : 0) }
    }
    let hull = convexHull(corners), solidArea = CGFloat(count) * sx * sy
    if area(hull) < solidArea * 1.3 { return split(thinned(hull, to: 16)) }
    // Otherwise full cells become large rectangles, and a cell at a slope is cut along it.
    var pieces: [[CGPoint]] = [], used = [Bool](repeating: false, count: width * height)
    for y in 0..<height { for x in 0..<width where at(x, y) && !used[y * width + x] {
      let up = at(x, y - 1), down = at(x, y + 1), left = at(x - 1, y), right = at(x + 1, y)
      let l = CGFloat(x), t = CGFloat(y), a = point(l, t), b = point(l + 1, t), c = point(l + 1, t + 1), d = point(l, t + 1)
      let slope: [CGPoint]? = switch (up, right, down, left) {
      case (false, false, true, true): [a, d, c]
      case (false, true, true, false): [b, d, c]
      case (true, false, false, true): [a, d, b]
      case (true, true, false, false): [a, c, b]
      default: nil
      }
      if let slope { used[y * width + x] = true; pieces.append(slope); continue }
      func full(_ x: Int, _ y: Int) -> Bool {
        guard at(x, y), !used[y * width + x] else { return false }
        let up = at(x, y - 1), down = at(x, y + 1), left = at(x - 1, y), right = at(x + 1, y)
        return !((up != down) && (left != right))
      }
      var wide = 1, tall = 1
      while full(x + wide, y) { wide += 1 }
      while (0..<wide).allSatisfy({ full(x + $0, y + tall) }) { tall += 1 }
      for row in y..<y + tall { for column in x..<x + wide { used[row * width + column] = true } }
      let r = l + CGFloat(wide), e = t + CGFloat(tall)
      pieces.append([point(l, e), point(r, e), point(r, t), point(l, t)])
    } }
    return pieces
  }
}

func area(_ p: [CGPoint]) -> CGFloat {
  var sum: CGFloat = 0
  for i in p.indices { let a = p[i], b = p[(i + 1) % p.count]; sum += a.x * b.y - b.x * a.y }
  return abs(sum) / 2
}
/// Counterclockwise.
func convexHull(_ points: [CGPoint]) -> [CGPoint] {
  let p = points.sorted { ($0.x, $0.y) < ($1.x, $1.y) }
  guard p.count > 2 else { return p }
  func half(_ p: [CGPoint]) -> [CGPoint] {
    var h: [CGPoint] = []
    for c in p {
      while h.count > 1, (h[h.count - 1].x - h[h.count - 2].x) * (c.y - h[h.count - 2].y) - (h[h.count - 1].y - h[h.count - 2].y) * (c.x - h[h.count - 2].x) <= 0 { h.removeLast() }
      h.append(c)
    }
    h.removeLast()
    return h
  }
  return half(p) + half(p.reversed())
}
/// Leaves out the corners that matter least.
func thinned(_ hull: [CGPoint], to count: Int) -> [CGPoint] {
  var p = hull
  while p.count > count {
    let least = p.indices.min { area([p[($0 + p.count - 1) % p.count], p[$0], p[($0 + 1) % p.count]]) < area([p[($1 + p.count - 1) % p.count], p[$1], p[($1 + 1) % p.count]]) }!
    p.remove(at: least)
  }
  return p
}
/// Box2D takes convex shapes with up to eight corners.
func split(_ convex: [CGPoint]) -> [[CGPoint]] {
  guard convex.count > 8 else { return convex.count > 2 ? [convex] : [] }
  var pieces: [[CGPoint]] = [], at = 1
  while at < convex.count - 1 { let end = min(at + 6, convex.count - 1); pieces.append([convex[0]] + convex[at...end]); at = end }
  return pieces
}
