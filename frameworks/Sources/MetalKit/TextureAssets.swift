import Foundation
import ImageIO

/// The texture sets of a bundle's asset catalogs, as contracts/compiled-assets.md describes them.
struct TextureAsset: Decodable {
  struct Level: Decodable { let file: String, level: Int }
  struct Traits: Decodable { let idiom: String? }
  let levels: [Level], mipmaps: String?, face: String?, format: String?, interpretation: String?, origin: String?, scale: Double?, traits: Traits?

  private struct Index: Decodable { let textures: [String: [TextureAsset]]? }
  private struct Catalog { let folder: URL, textures: [String: [TextureAsset]] }
  private static let lock = NSLock()
  nonisolated(unsafe) private static var known: [String: Catalog?] = [:]
  private static func catalog(_ bundle: Bundle) -> Catalog? {
    lock.withLock {
      if let c = known[bundle.bundlePath] { return c }
      var found: Catalog?
      if let index = bundle.url(forResource: "index", withExtension: "json", subdirectory: "Assets.simassets"), let data = try? Data(contentsOf: index), let all = (try? JSONDecoder().decode(Index.self, from: data))?.textures {
        found = Catalog(folder: index.deletingLastPathComponent(), textures: all)
      }
      known[bundle.bundlePath] = .some(found)
      return found
    }
  }

  static let faces = ["x+", "x-", "y+", "y-", "z+", "z-"]
  /// The pictures of a texture, one for a flat one and six for a cube, with the folder that holds them.
  static func named(_ name: String, _ bundle: Bundle, scale: CGFloat) -> (pictures: [TextureAsset], folder: URL)? {
    guard let c = catalog(bundle), let all = c.textures[name] else { return nil }
    // Lower is better: made for this kind of device, then the scale nearest from above.
    func cost(_ t: TextureAsset) -> Double {
      let s = t.scale ?? 1, idiom = t.traits?.idiom?.lowercased()
      return (idiom == nil || idiom == "universal" ? 1000 : idiom == "iphone" ? 0 : 1_000_000) + (s >= scale ? s - scale : 100 + scale - s)
    }
    func best(_ of: [TextureAsset]) -> TextureAsset? { of.min { cost($0) < cost($1) } }
    if all.contains(where: { $0.face != nil }) {
      let sides = faces.compactMap { f in best(all.filter { $0.face == f }) }
      return sides.count == 6 ? (sides, c.folder) : nil
    }
    return best(all).map { ([$0], c.folder) }
  }

  /// Eight bits for each of red, green, blue and alpha, turned into what the catalog asks for.
  enum Pixels {
    case bytes(Int), halves(Int)
    var stride: Int { switch self { case .bytes(let n): n; case .halves(let n): n * 2 } }
    func converted(_ p: UnsafeMutableRawPointer, _ count: Int) -> [UInt8] {
      var out = [UInt8](repeating: 0, count: count * stride)
      out.withUnsafeMutableBytes { o in
        switch self {
        case .bytes(let n): for i in 0..<count { for c in 0..<n { o[i * n + c] = p.load(fromByteOffset: i * 4 + c, as: UInt8.self) } }
        case .halves(let n):
          let to = o.bindMemory(to: UInt16.self)
          for i in 0..<count { for c in 0..<n { to[i * n + c] = Float16(Float(p.load(fromByteOffset: i * 4 + c, as: UInt8.self)) / 255).bitPattern } }
        }
      }
      return out
    }
  }
  var pixels: (format: MTLPixelFormat, kind: Pixels) {
    switch format {
    case "r-8-unorm": return (.r8Unorm, .bytes(1))
    case "rg-8-unorm": return (.rg8Unorm, .bytes(2))
    case "r-16-float": return (.r16Float, .halves(1))
    case "rg-16-float": return (.rg16Float, .halves(2))
    case "rgba-16-float": return (.rgba16Float, .halves(4))
    case let f?: return (f.lowercased().hasSuffix("srgb") ? .rgba8Unorm_srgb : .rgba8Unorm, .bytes(4))  // also in place of ASTC and ten bits
    case nil: return (interpretation == "data" ? .rgba8Unorm : .rgba8Unorm_srgb, .bytes(4))
    }
  }
}

extension MTKTextureLoader {
  /// A texture from a texture set. As on Apple's side, the catalog decides on sRGB, smaller copies, the cube and the origin.
  func newTexture(_ pictures: [TextureAsset], in folder: URL, set: (MTLTextureDescriptor) -> Void) -> (any MTLTexture)? {
    func open(_ l: TextureAsset.Level) -> CGImage? {
      CGImageSourceCreateWithURL(folder.appendingPathComponent(l.file) as CFURL, nil).flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }
    }
    guard let first = pictures.first, let whole = first.levels.first(where: { $0.level == 0 }).flatMap(open) else { return nil }
    let (format, kind) = first.pixels, w = whole.width, h = whole.height, full = Int(log2(Double(max(w, h)))) + 1
    let given = (first.levels.map(\.level).max() ?? 0) + 1, count = first.mipmaps == "none" || first.mipmaps == "fixed" ? min(given, full) : full
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format, width: w, height: h, mipmapped: count > 1)
    if pictures.count == 6 { guard w == h else { return nil }; d.textureType = .typeCube }
    d.mipmapLevelCount = count; set(d)
    guard let t = device.makeTexture(descriptor: d) else { return nil }
    func fill(_ side: Int, _ level: Int, _ image: CGImage) -> Bool {
      let w = max(1, w >> level), h = max(1, h >> level), row = w * 4
      guard image.width == w, image.height == h else { return false }
      let bytes = UnsafeMutableRawPointer.allocate(byteCount: row * h, alignment: 16); defer { bytes.deallocate() }
      guard image._simRead(into: bytes, bytesPerRow: row) else { return false }
      let all = kind.converted(bytes, w * h), stride = w * kind.stride
      all.withUnsafeBytes { p in
        for y in 0..<h { t.replace(region: MTLRegionMake2D(0, first.origin == "bottom-left" ? h - 1 - y : y, w, 1), mipmapLevel: level, slice: side, withBytes: p.baseAddress! + y * stride, bytesPerRow: stride, bytesPerImage: 0) }
      }
      return true
    }
    for (side, p) in pictures.enumerated() { guard let image = side == 0 ? whole : p.levels.first(where: { $0.level == 0 }).flatMap(open), fill(side, 0, image) else { return nil } }
    if count > 1, first.mipmaps != "none", let b = device.makeCommandQueue()?.makeCommandBuffer(), let e = b.makeBlitCommandEncoder() { e.generateMipmaps(for: t); e.endEncoding(); b.commit(); b.waitUntilCompleted() }
    for (side, p) in pictures.enumerated() { for l in p.levels where l.level > 0 && l.level < count { if let image = open(l) { _ = fill(side, l.level, image) } } }
    return t
  }
}
