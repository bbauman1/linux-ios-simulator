import Dispatch
import ImageIO

public final class MTKTextureLoader: NSObject, @unchecked Sendable {
  public struct Option: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    init(_ s: String) { rawValue = "MTKTextureLoaderOption" + s }
    public static let allocateMipmaps = Self("AllocateMipmaps"), generateMipmaps = Self("GenerateMipmaps"), SRGB = Self("SRGB"), textureUsage = Self("TextureUsage"), textureCPUCacheMode = Self("TextureCPUCacheMode")
    public static let textureStorageMode = Self("TextureStorageMode"), cubeLayout = Self("CubeLayout"), origin = Self("Origin"), loadAsArray = Self("LoadAsArray")
  }
  public struct Origin: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let topLeft = Self(rawValue: "MTKTextureLoaderOriginTopLeft"), bottomLeft = Self(rawValue: "MTKTextureLoaderOriginBottomLeft"), flippedVertically = Self(rawValue: "MTKTextureLoaderOriginFlippedVertically")
  }
  public struct CubeLayout: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let vertical = Self(rawValue: "MTKTextureLoaderCubeLayoutVertical")
  }
  public struct Error: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let domain = Self(rawValue: "MTKTextureLoaderErrorDomain"), key = Self(rawValue: "MTKTextureLoaderErrorKey")
  }
  public typealias Callback = @Sendable ((any MTLTexture)?, (any Swift.Error)?) -> Void
  public typealias ArrayCallback = @Sendable ([any MTLTexture], (any Swift.Error)?) -> Void

  public let device: any MTLDevice
  public init(device: any MTLDevice) { self.device = device }
  private func error(_ what: String) -> NSError { NSError(domain: Error.domain.rawValue, code: 0, userInfo: [NSLocalizedDescriptionKey: what, Error.key.rawValue: what]) }

  public func newTexture(cgImage image: CGImage, options: [Option: Any]? = nil) throws -> any MTLTexture {
    // Values arrive as Swift's types or in NSNumber.
    func flag(_ o: Option) -> Bool? { (options?[o] as? Bool) ?? (options?[o] as? NSNumber)?.boolValue }
    func number(_ o: Option) -> UInt? { let v = options?[o]; return (v as? NSNumber)?.uintValue ?? v as? UInt ?? (v as? Int).map { UInt($0) } ?? (v as? any RawRepresentable)?.rawValue as? UInt }
    func word<T: RawRepresentable>(_ o: Option, _: T.Type) -> String? where T.RawValue == String { (options?[o] as? T)?.rawValue ?? options?[o] as? String }
    let w = image.width, h = image.height, stride = w * 4, sRGB = flag(.SRGB) ?? true, mips = flag(.generateMipmaps) ?? false, room = mips || flag(.allocateMipmaps) ?? false
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: sRGB ? .rgba8Unorm_srgb : .rgba8Unorm, width: w, height: h, mipmapped: room)
    let cube = options?[.cubeLayout] != nil
    if cube {
      guard h == w * 6 else { throw error("A cube's image needs six squares above each other.") }
      d.textureType = .typeCube; d.height = w; if room { d.mipmapLevelCount = Int(log2(Double(w))) + 1 }
    } else if flag(.loadAsArray) == true { d.textureType = .type2DArray }
    if let u = number(.textureUsage) { d.usage = MTLTextureUsage(rawValue: u) }
    if let m = number(.textureStorageMode).flatMap(MTLStorageMode.init(rawValue:)) { d.storageMode = m }
    if let m = number(.textureCPUCacheMode).flatMap(MTLCPUCacheMode.init(rawValue:)) { d.cpuCacheMode = m }
    guard let t = device.makeTexture(descriptor: d) else { throw error("The image is too large for a texture.") }
    let bytes = UnsafeMutableRawPointer.allocate(byteCount: stride * h, alignment: 16); defer { bytes.deallocate() }
    guard image._simRead(into: bytes, bytesPerRow: stride) else { throw error("The image can't be read.") }
    let origin = word(.origin, Origin.self), flip = origin == Origin.bottomLeft.rawValue || origin == Origin.flippedVertically.rawValue, side = cube ? w : h
    for face in 0..<h / side {
      let start = bytes + face * side * stride, region = MTLRegionMake2D(0, 0, w, side)
      if flip { for y in 0..<side { t.replace(region: MTLRegionMake2D(0, side - 1 - y, w, 1), mipmapLevel: 0, slice: face, withBytes: start + y * stride, bytesPerRow: stride, bytesPerImage: 0) } }
      else { t.replace(region: region, mipmapLevel: 0, slice: face, withBytes: start, bytesPerRow: stride, bytesPerImage: stride * side) }
    }
    if mips, t.mipmapLevelCount > 1, let b = device.makeCommandQueue()?.makeCommandBuffer(), let e = b.makeBlitCommandEncoder() { e.generateMipmaps(for: t); e.endEncoding(); b.commit(); b.waitUntilCompleted() }
    return t
  }
  public func newTexture(data: Data, options: [Option: Any]? = nil) throws -> any MTLTexture {
    func number(_ o: Option) -> UInt? { let v = options?[o]; return (v as? NSNumber)?.uintValue ?? v as? UInt ?? (v as? any RawRepresentable)?.rawValue as? UInt }
    do {
      if let t = try _simTexture(file: data, device: device, srgb: (options?[.SRGB] as? Bool) ?? (options?[.SRGB] as? NSNumber)?.boolValue, { d in
        if let u = number(.textureUsage) { d.usage = MTLTextureUsage(rawValue: u) }
        if let m = number(.textureStorageMode).flatMap(MTLStorageMode.init(rawValue:)) { d.storageMode = m }
      }) { return t }
    } catch _SimTextureFileError.format { throw error("tapsim doesn't know the pixel format of this KTX or PVR file.") } catch { throw self.error("The texture file is damaged.") }
    guard let source = CGImageSourceCreateWithData(data as CFData, nil), let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { throw error("Image decoding failed") }
    return try newTexture(cgImage: image, options: options)
  }
  public func newTexture(URL url: URL, options: [Option: Any]? = nil) throws -> any MTLTexture { let t = try newTexture(data: Data(contentsOf: url), options: options); t.label = url.lastPathComponent; return t }
  public func newTexture(name: String, scaleFactor: CGFloat, bundle: Bundle? = nil, options: [Option: Any]? = nil) throws -> any MTLTexture {
    if let (pictures, folder) = TextureAsset.named(name, bundle ?? .main, scale: scaleFactor) {
      func number(_ o: Option) -> UInt? { let v = options?[o]; return (v as? NSNumber)?.uintValue ?? v as? UInt ?? (v as? any RawRepresentable)?.rawValue as? UInt }
      guard let t = newTexture(pictures, in: folder, set: { d in
        if let u = number(.textureUsage) { d.usage = MTLTextureUsage(rawValue: u) }
        if let m = number(.textureStorageMode).flatMap(MTLStorageMode.init(rawValue:)) { d.storageMode = m }
        if let m = number(.textureCPUCacheMode).flatMap(MTLCPUCacheMode.init(rawValue:)) { d.cpuCacheMode = m }
      }) else { throw error("Image decoding failed") }
      t.label = name; return t
    }
    guard let image = UIImage(named: name, in: bundle, compatibleWith: UITraitCollection(displayScale: scaleFactor)) else {
      if let data = NSDataAsset(name: name, bundle: bundle ?? .main)?.data { return try newTexture(data: data, options: options) }
      throw error("Image not found.")
    }
    guard let picture = image.cgImage else { throw error("Image decoding failed") }
    let t = try newTexture(cgImage: picture, options: options); t.label = name; return t
  }
  public func newTextures(URLs: [URL], options: [Option: Any]? = nil, error: UnsafeMutablePointer<NSError?>?) -> [any MTLTexture] { URLs.compactMap { do { return try newTexture(URL: $0, options: options) } catch let e { error?.pointee = e as NSError; return nil } } }

  private func later(_ done: @escaping Callback, _ make: @escaping () throws -> any MTLTexture) {
    nonisolated(unsafe) let make = make
    DispatchQueue.global().async { do { done(try make(), nil) } catch { done(nil, error) } }
  }
  private func later(_ makes: [() throws -> any MTLTexture], _ done: @escaping ArrayCallback) {
    nonisolated(unsafe) let makes = makes
    DispatchQueue.global().async { var all: [any MTLTexture] = [], bad: (any Swift.Error)?; for m in makes { do { all.append(try m()) } catch { bad = error } }; done(all, bad) }
  }
  public func newTexture(cgImage: CGImage, options: [Option: Any]? = nil, completionHandler done: @escaping Callback) { later(done) { try self.newTexture(cgImage: cgImage, options: options) } }
  public func newTexture(data: Data, options: [Option: Any]? = nil, completionHandler done: @escaping Callback) { later(done) { try self.newTexture(data: data, options: options) } }
  public func newTexture(URL url: URL, options: [Option: Any]? = nil, completionHandler done: @escaping Callback) { later(done) { try self.newTexture(URL: url, options: options) } }
  public func newTexture(name: String, scaleFactor: CGFloat, bundle: Bundle? = nil, options: [Option: Any]? = nil, completionHandler done: @escaping Callback) { later(done) { try self.newTexture(name: name, scaleFactor: scaleFactor, bundle: bundle, options: options) } }
  public func newTextures(URLs: [URL], options: [Option: Any]? = nil, completionHandler done: @escaping ArrayCallback) { later(URLs.map { u in { try self.newTexture(URL: u, options: options) } }, done) }
  public func newTextures(names: [String], scaleFactor: CGFloat, bundle: Bundle? = nil, options: [Option: Any]? = nil, completionHandler done: @escaping ArrayCallback) { later(names.map { n in { try self.newTexture(name: n, scaleFactor: scaleFactor, bundle: bundle, options: options) } }, done) }
  // The names that Swift's async calls go by
  public func newTexture(cgImage: CGImage, options: [Option: Any]? = nil) async throws -> any MTLTexture { try make(cgImage, options) }
  public func newTexture(data: Data, options: [Option: Any]? = nil) async throws -> any MTLTexture { try make(data, options) }
  public func newTexture(URL url: URL, options: [Option: Any]? = nil) async throws -> any MTLTexture { try make(url, options) }
  public func newTexture(name: String, scaleFactor: CGFloat, bundle: Bundle? = nil, options: [Option: Any]? = nil) async throws -> any MTLTexture { try make(name, scaleFactor, bundle, options) }
  public func newTextures(URLs: [URL], options: [Option: Any]? = nil) async throws -> [any MTLTexture] { try URLs.map { try make($0, options) } }
  public func newTextures(names: [String], scaleFactor: CGFloat, bundle: Bundle? = nil, options: [Option: Any]? = nil) async throws -> [any MTLTexture] { try names.map { try make($0, scaleFactor, bundle, options) } }
  private func make(_ i: CGImage, _ o: [Option: Any]?) throws -> any MTLTexture { try newTexture(cgImage: i, options: o) }
  private func make(_ d: Data, _ o: [Option: Any]?) throws -> any MTLTexture { try newTexture(data: d, options: o) }
  private func make(_ u: URL, _ o: [Option: Any]?) throws -> any MTLTexture { try newTexture(URL: u, options: o) }
  private func make(_ n: String, _ s: CGFloat, _ b: Bundle?, _ o: [Option: Any]?) throws -> any MTLTexture { try newTexture(name: n, scaleFactor: s, bundle: b, options: o) }
}
