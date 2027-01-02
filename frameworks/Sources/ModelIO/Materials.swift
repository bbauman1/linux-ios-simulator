import Foundation
import ImageIO

public enum MDLMaterialPropertyType: UInt, Sendable { case none, string, URL, texture, color, float, float2, float3, float4, matrix44, buffer }
open class MDLMaterialProperty: NSObject, MDLNamed, NSCopying, @unchecked Sendable {
  open var name: String, semantic: MDLMaterialSemantic
  open private(set) var type = MDLMaterialPropertyType.none
  private var numbers = SIMD4<Float>(), whole = matrix_identity_float4x4, thing: Any?
  public init(name: String, semantic: MDLMaterialSemantic) { self.name = name; self.semantic = semantic }
  public convenience init(name: String, semantic: MDLMaterialSemantic, float: Float) { self.init(name: name, semantic: semantic); floatValue = float }
  public convenience init(name: String, semantic: MDLMaterialSemantic, float2: SIMD2<Float>) { self.init(name: name, semantic: semantic); float2Value = float2 }
  public convenience init(name: String, semantic: MDLMaterialSemantic, float3: SIMD3<Float>) { self.init(name: name, semantic: semantic); float3Value = float3 }
  public convenience init(name: String, semantic: MDLMaterialSemantic, float4: SIMD4<Float>) { self.init(name: name, semantic: semantic); float4Value = float4 }
  public convenience init(name: String, semantic: MDLMaterialSemantic, matrix4x4: matrix_float4x4) { self.init(name: name, semantic: semantic); self.matrix4x4 = matrix4x4 }
  public convenience init(name: String, semantic: MDLMaterialSemantic, url: URL?) { self.init(name: name, semantic: semantic); urlValue = url }
  public convenience init(name: String, semantic: MDLMaterialSemantic, string: String?) { self.init(name: name, semantic: semantic); stringValue = string }
  public convenience init(name: String, semantic: MDLMaterialSemantic, textureSampler: MDLTextureSampler?) { self.init(name: name, semantic: semantic); textureSamplerValue = textureSampler }
  public convenience init(name: String, semantic: MDLMaterialSemantic, color: CGColor) { self.init(name: name, semantic: semantic); self.color = color }
  open func setProperties(_ p: MDLMaterialProperty) { name = p.name; semantic = p.semantic; take(p) }
  func take(_ p: MDLMaterialProperty) { type = p.type; numbers = p.numbers; whole = p.whole; thing = p.thing }
  open func copy(with zone: NSZone? = nil) -> Any { let p = MDLMaterialProperty(name: name, semantic: semantic); p.take(self); return p }
  // Setting a value decides the type.
  open var floatValue: Float { get { numbers.x } set { numbers = SIMD4(newValue, 0, 0, 0); type = .float } }
  open var float2Value: SIMD2<Float> { get { SIMD2(numbers.x, numbers.y) } set { numbers = SIMD4(newValue.x, newValue.y, 0, 0); type = .float2 } }
  open var float3Value: SIMD3<Float> { get { SIMD3(numbers.x, numbers.y, numbers.z) } set { numbers = SIMD4(newValue, 0); type = .float3 } }
  open var float4Value: SIMD4<Float> { get { numbers } set { numbers = newValue; type = .float4 } }
  open var matrix4x4: matrix_float4x4 { get { whole } set { whole = newValue; type = .matrix44 } }
  open var luminance: Float { get { type == .float ? numbers.x : numbers.x * 0.2126 + numbers.y * 0.7152 + numbers.z * 0.0722 } set { floatValue = newValue } }
  open var stringValue: String? { get { thing as? String ?? (thing as? URL)?.absoluteString } set { thing = newValue; type = .string } }
  open var urlValue: URL? { get { thing as? URL } set { thing = newValue; type = .URL } }
  open var textureSamplerValue: MDLTextureSampler? { get { thing as? MDLTextureSampler } set { thing = newValue; type = .texture } }
  open var color: CGColor? {
    get { type == .color ? thing as! CGColor? : type == .float3 || type == .float4 ? CGColor(red: CGFloat(numbers.x), green: CGFloat(numbers.y), blue: CGFloat(numbers.z), alpha: type == .float4 ? CGFloat(numbers.w) : 1) : nil }
    set { thing = newValue; type = .color; let c = (newValue?.components ?? []).map { Float($0) }; numbers = c.count == 4 ? SIMD4(c[0], c[1], c[2], c[3]) : c.count == 2 ? SIMD4(c[0], c[0], c[0], c[1]) : .zero }
  }
}
open class MDLScatteringFunction: NSObject, MDLNamed, @unchecked Sendable {
  open var name = ""
  public let baseColor = MDLMaterialProperty(name: "baseColor", semantic: .baseColor, float3: SIMD3(repeating: 0.18)), emission = MDLMaterialProperty(name: "emission", semantic: .emission, float3: .zero), specular = MDLMaterialProperty(name: "specular", semantic: .specular, float: 0)
  public let materialIndexOfRefraction = MDLMaterialProperty(name: "materialIndexOfRefraction", semantic: .materialIndexOfRefraction, float: 1.5), interfaceIndexOfRefraction = MDLMaterialProperty(name: "interfaceIndexOfRefraction", semantic: .interfaceIndexOfRefraction, float: 1)
  public let normal = MDLMaterialProperty(name: "normal", semantic: .tangentSpaceNormal), ambientOcclusion = MDLMaterialProperty(name: "ambientOcclusion", semantic: .ambientOcclusion), ambientOcclusionScale = MDLMaterialProperty(name: "ambientOcclusionScale", semantic: .ambientOcclusionScale, float: 1)
  public override init() {}
  var all: [MDLMaterialProperty] { [baseColor, emission, specular, materialIndexOfRefraction, interfaceIndexOfRefraction, normal, ambientOcclusion, ambientOcclusionScale] }
}
open class MDLPhysicallyPlausibleScatteringFunction: MDLScatteringFunction, @unchecked Sendable {
  public let version = 1
  private static func p(_ n: String, _ s: MDLMaterialSemantic, _ v: Float) -> MDLMaterialProperty { MDLMaterialProperty(name: n, semantic: s, float: v) }
  public let subsurface = p("subsurface", .subsurface, 0), metallic = p("metallic", .metallic, 0), specularAmount = p("specularAmount", .specular, 0), specularTint = p("specularTint", .specularTint, 0), roughness = p("roughness", .roughness, 0.9), anisotropic = p("anisotropic", .anisotropic, 0)
  public let anisotropicRotation = p("anisotropicRotation", .anisotropicRotation, 0), sheen = p("sheen", .sheen, 0), sheenTint = p("sheenTint", .sheenTint, 0), clearcoat = p("clearcoat", .clearcoat, 0), clearcoatGloss = p("clearcoatGloss", .clearcoatGloss, 0)
  override var all: [MDLMaterialProperty] { super.all + [subsurface, metallic, specularAmount, specularTint, roughness, anisotropic, anisotropicRotation, sheen, sheenTint, clearcoat, clearcoatGloss] }
}
open class MDLMaterial: NSObject, MDLNamed, @unchecked Sendable {
  open var name: String, base: MDLMaterial?, materialFace = MDLMaterialFace.front
  /// Its colors count light, as USD's do, and aren't as a screen shows them.
  public var _isLinear = false
  public let scatteringFunction: MDLScatteringFunction
  private var list: [MDLMaterialProperty]
  public init(name: String, scatteringFunction: MDLScatteringFunction) { self.name = name; self.scatteringFunction = scatteringFunction; list = scatteringFunction.all }
  open func setProperty(_ p: MDLMaterialProperty) { list.removeAll { $0.name == p.name }; list.append(p) }
  open func remove(_ p: MDLMaterialProperty) { list.removeAll { $0 === p } }
  open func removeAllProperties() { list = [] }
  open func propertyNamed(_ name: String) -> MDLMaterialProperty? { list.last { $0.name == name } }
  /// A property that the file or the app has set comes before one that only has its first value.
  open func properties(with s: MDLMaterialSemantic) -> [MDLMaterialProperty] { let own = Set(scatteringFunction.all.map(ObjectIdentifier.init)), a = list.filter { $0.semantic == s }; return a.filter { !own.contains(ObjectIdentifier($0)) } + a.filter { own.contains(ObjectIdentifier($0)) } }
  open func property(with s: MDLMaterialSemantic) -> MDLMaterialProperty? { properties(with: s).first }
  open subscript(_ i: Int) -> MDLMaterialProperty? { i < list.count ? list[i] : nil }
  open subscript(_ name: String) -> MDLMaterialProperty? { propertyNamed(name) }
  open var count: Int { list.count }
  open func resolveTextures(with r: any MDLAssetResolver) { for p in list where p.type == .string { if let s = p.stringValue, r.canResolveAssetNamed(s) { p.urlValue = r.resolveAssetNamed(s) } } }
  open func loadTextures(using r: any MDLAssetResolver) {
    resolveTextures(with: r)
    for p in list where p.type == .URL { if let u = p.urlValue { let s = MDLTextureSampler(); s.texture = MDLURLTexture(url: u, name: u.lastPathComponent); p.textureSamplerValue = s } }
  }
}
public protocol MDLAssetResolver: NSObjectProtocol {
  func canResolveAssetNamed(_ name: String) -> Bool
  func resolveAssetNamed(_ name: String) -> URL
}
open class MDLPathAssetResolver: NSObject, MDLAssetResolver, @unchecked Sendable {
  open var path: String
  public init(path: String) { self.path = path }
  open func resolveAssetNamed(_ name: String) -> URL { name.hasPrefix("/") ? URL(fileURLWithPath: name) : URL(fileURLWithPath: path).appendingPathComponent(name) }
  open func canResolveAssetNamed(_ name: String) -> Bool { FileManager.default.fileExists(atPath: resolveAssetNamed(name).path) }
}
open class MDLRelativeAssetResolver: NSObject, MDLAssetResolver, @unchecked Sendable {
  open weak var asset: MDLAsset?
  public init(asset: MDLAsset) { self.asset = asset }
  private var folder: MDLPathAssetResolver { MDLPathAssetResolver(path: asset?.url?.deletingLastPathComponent().path ?? "/") }
  open func resolveAssetNamed(_ name: String) -> URL { folder.resolveAssetNamed(name) }
  open func canResolveAssetNamed(_ name: String) -> Bool { folder.canResolveAssetNamed(name) }
}
open class MDLBundleAssetResolver: NSObject, MDLAssetResolver, @unchecked Sendable {
  open var path: String
  public init(bundle path: String) { self.path = path }
  open func resolveAssetNamed(_ name: String) -> URL { (Bundle(path: path) ?? .main).url(forResource: name, withExtension: nil) ?? URL(fileURLWithPath: path).appendingPathComponent(name) }
  open func canResolveAssetNamed(_ name: String) -> Bool { FileManager.default.fileExists(atPath: resolveAssetNamed(name).path) }
}

// MARK: Textures

public enum MDLTextureChannelEncoding: Int, Sendable {
  case uInt8 = 1, uInt16 = 2, uInt24 = 3, uInt32 = 4, float16 = 0x102, float32 = 0x104, float16SR = 0x302
  public static var uint8: Self { .uInt8 }
  public static var uint16: Self { .uInt16 }
  public static var uint24: Self { .uInt24 }
  public static var uint32: Self { .uInt32 }
  var size: Int { rawValue & 0xff }
}
open class MDLTexture: NSObject, MDLNamed, @unchecked Sendable {
  open var name = "", isCube = false, hasAlphaValues = false
  open var dimensions: SIMD2<Int32> { ready(); return size }
  open var rowStride: Int { ready(); return stride }
  open var channelCount: Int { ready(); return channels }
  open var channelEncoding: MDLTextureChannelEncoding { ready(); return encoding }
  open var mipLevelCount: Int { 1 }
  // Top row first
  var size = SIMD2<Int32>(), stride = 0, channels = 4, encoding = MDLTextureChannelEncoding.uInt8, bytes: Data?
  func ready() {}
  public override init() {}
  public init(data: Data?, topLeftOrigin: Bool, name: String?, dimensions: SIMD2<Int32>, rowStride: Int, channelCount: Int, channelEncoding: MDLTextureChannelEncoding, isCube: Bool) {
    super.init(); self.name = name ?? ""; size = dimensions; stride = rowStride; channels = channelCount; encoding = channelEncoding; self.isCube = isCube; hasAlphaValues = channelCount == 4
    bytes = topLeftOrigin ? data : data.map(flipped)
  }
  public convenience init?(named name: String, bundle: Bundle?) {
    guard let image = MDLTexture.image((bundle ?? .main).url(forResource: name, withExtension: nil) ?? ["png", "jpg", "jpeg"].compactMap { (bundle ?? .main).url(forResource: name, withExtension: $0) }.first) else { return nil }
    self.init(); self.name = name; take(image)
  }
  public convenience init?(named name: String) { self.init(named: name, bundle: nil) }
  public convenience init?(named name: String, assetResolver r: any MDLAssetResolver) { guard r.canResolveAssetNamed(name), let i = MDLTexture.image(r.resolveAssetNamed(name)) else { return nil }; self.init(); self.name = name; take(i) }
  /// Six images, one above the other: +x, -x, +y, -y, +z, -z
  public convenience init?(cubeWithImagesNamed names: [String], bundle: Bundle?) {
    let faces = names.compactMap { MDLTexture(named: $0, bundle: bundle) }; guard faces.count == names.count, let f = faces.first, faces.allSatisfy({ $0.size == f.size }), faces.count == 6 || faces.count == 1 else { return nil }
    self.init(data: faces.reduce(Data()) { $0 + $1.bytes! }, topLeftOrigin: true, name: names[0], dimensions: [f.size.x, f.size.y * Int32(faces.count)], rowStride: f.stride, channelCount: 4, channelEncoding: .uInt8, isCube: true)
  }
  public convenience init?(cubeWithImagesNamed names: [String]) { self.init(cubeWithImagesNamed: names, bundle: nil) }
  static func image(_ url: URL?) -> CGImage? { url.flatMap { USDPlace.data(at: $0) }.flatMap { CGImageSourceCreateWithData($0 as CFData, nil) }.flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) } }
  func take(_ i: CGImage) {
    size = [Int32(i.width), Int32(i.height)]; stride = i.width * 4; channels = 4; encoding = .uInt8; hasAlphaValues = ![.none, .noneSkipLast, .noneSkipFirst].contains(i.alphaInfo)
    var d = Data(count: stride * i.height); d.withUnsafeMutableBytes { _ = i._simRead(into: $0.baseAddress!, bytesPerRow: stride) }; bytes = d
  }
  private func flipped(_ d: Data) -> Data { var out = Data(capacity: d.count); for y in (0..<Int(size.y)).reversed() where (y + 1) * stride <= d.count { out.append(d.subdata(in: d.startIndex + y * stride..<d.startIndex + (y + 1) * stride)) }; return out }
  open func texelDataWithTopLeftOrigin() -> Data? { ready(); return bytes }
  open func texelDataWithBottomLeftOrigin() -> Data? { ready(); return bytes.map(flipped) }
  open func texelDataWithTopLeftOrigin(atMipLevel level: Int, create: Bool) -> Data? { level == 0 ? texelDataWithTopLeftOrigin() : nil }
  open func texelDataWithBottomLeftOrigin(atMipLevel level: Int, create: Bool) -> Data? { level == 0 ? texelDataWithBottomLeftOrigin() : nil }
  private func picture() -> CGImage? {
    guard let d = texelDataWithTopLeftOrigin(), encoding == .uInt8, [1, 4].contains(channels) else { return nil }
    return CGDataProvider(data: d as CFData).flatMap { CGImage(width: Int(size.x), height: Int(size.y), bitsPerComponent: 8, bitsPerPixel: channels * 8, bytesPerRow: stride, space: channels == 1 ? CGColorSpaceCreateDeviceGray() : CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: (channels == 1 ? CGImageAlphaInfo.none : .premultipliedLast).rawValue), provider: $0, decode: nil, shouldInterpolate: true, intent: .defaultIntent) }
  }
  open func imageFromTexture() -> Unmanaged<CGImage>? { picture().map { .passRetained($0) } }
  open func imageFromTexture(atLevel level: Int) -> Unmanaged<CGImage>? { level == 0 ? imageFromTexture() : nil }
  open func write(to url: URL, type: CFString) -> Bool {
    guard let i = picture(), let d = CGImageDestinationCreateWithURL(url as CFURL, type, 1, nil) else { return false }
    CGImageDestinationAddImage(d, i, nil); return CGImageDestinationFinalize(d)
  }
  open func write(to url: URL) -> Bool { write(to: url, type: (["jpg", "jpeg"].contains(url.pathExtension.lowercased()) ? "public.jpeg" : "public.png") as NSString as! CFString) }
  open func write(to url: URL, level: Int) -> Bool { level == 0 && write(to: url) }
  open func write(to url: URL, type: CFString, level: Int) -> Bool { level == 0 && write(to: url, type: type) }
  /// The same light from everywhere: the average color
  public class func irradianceTextureCube(with t: MDLTexture, name: String?, dimensions: SIMD2<Int32>) -> MDLTexture {
    var sum = SIMD4<Double>(), n = 0.0
    if let d = t.texelDataWithTopLeftOrigin(), t.encoding == .uInt8, t.channels == 4 { d.withUnsafeBytes { p in for i in Swift.stride(from: 0, to: p.count - 3, by: 4) { sum += SIMD4(Double(p[i]), Double(p[i + 1]), Double(p[i + 2]), Double(p[i + 3])); n += 1 } } }
    let c = (0..<4).map { UInt8(n > 0 ? sum[$0] / n : 0) }; let side = Int(dimensions.x)
    return MDLTexture(data: Data((0..<side * side * 6).flatMap { _ in c }), topLeftOrigin: true, name: name, dimensions: [dimensions.x, dimensions.x * 6], rowStride: side * 4, channelCount: 4, channelEncoding: .uInt8, isCube: true)
  }
  public class func irradianceTextureCube(with t: MDLTexture, name: String?, dimensions: SIMD2<Int32>, roughness: Float) -> MDLTexture { irradianceTextureCube(with: t, name: name, dimensions: dimensions) }
  func fill(_ name: String?, _ d: SIMD2<Int32>, _ color: (Float, Float) -> SIMD4<Float>) {
    self.name = name ?? ""; size = d; stride = Int(d.x) * 4; var out = Data(capacity: stride * Int(d.y))
    for y in 0..<Int(d.y) { for x in 0..<Int(d.x) { let c = simd_clamp(color((Float(x) + 0.5) / Float(d.x), (Float(y) + 0.5) / Float(d.y)), .zero, .one) * 255; for i in 0..<4 { out.append(UInt8(c[i].rounded())) } } }
    bytes = out
  }
}
open class MDLURLTexture: MDLTexture, @unchecked Sendable {
  open var url: URL { didSet { bytes = nil } }
  public init(url: URL, name: String?) { self.url = url; super.init(); self.name = name ?? url.lastPathComponent }
  override func ready() { if bytes == nil, let i = MDLTexture.image(url) { take(i) } }
}
func rgba(_ c: CGColor?) -> SIMD4<Float> { let c = (c?.components ?? []).map { Float($0) }; return c.count == 4 ? SIMD4(c[0], c[1], c[2], c[3]) : c.count == 2 ? SIMD4(c[0], c[0], c[0], c[1]) : SIMD4(0, 0, 0, 1) }
open class MDLCheckerboardTexture: MDLTexture, @unchecked Sendable {
  open var divisions: Float { didSet { draw() } }
  open var color1: CGColor? { didSet { draw() } }
  open var color2: CGColor? { didSet { draw() } }
  public init(divisions: Float, name: String?, dimensions: SIMD2<Int32>, channelCount: Int32, channelEncoding: MDLTextureChannelEncoding, color1: CGColor, color2: CGColor) { self.divisions = divisions; self.color1 = color1; self.color2 = color2; super.init(); self.name = name ?? ""; size = dimensions; draw() }
  private func draw() { let a = rgba(color1), b = rgba(color2), n = divisions; fill(name, size) { (Int($0 * n) + Int($1 * n)) % 2 == 0 ? a : b } }
}
open class MDLColorSwatchTexture: MDLTexture, @unchecked Sendable {
  public init(colorGradientFrom a: CGColor, to b: CGColor, name: String?, textureDimensions d: SIMD2<Int32>) { super.init(); let a = rgba(a), b = rgba(b); fill(name, d) { a + (b - a) * $1 + $0 * 0 } }
  public init(colorTemperatureGradientFrom a: Float, toColorTemperature b: Float, name: String?, textureDimensions d: SIMD2<Int32>) {
    super.init()
    fill(name, d) { _, v in  // a common fit of a black body's color
      let t = (a + (b - a) * v) / 100, r = t <= 66 ? 255 : 329.7 * pow(t - 60, -0.1332), g = t <= 66 ? 99.47 * log(t) - 161.12 : 288.12 * pow(t - 60, -0.0755), b = t >= 66 ? 255 : t <= 19 ? 0 : 138.52 * log(t - 10) - 305.04; return SIMD4(r / 255, g / 255, b / 255, 1)
    }
  }
}
open class MDLNoiseTexture: MDLTexture, @unchecked Sendable {
  private static func noise(_ x: Float, _ y: Float, _ n: Int, _ seed: UInt32) -> Float {
    func at(_ i: Int, _ j: Int) -> Float { var h = UInt32(i % n) &* 374761393 &+ UInt32(j % n) &* 668265263 &+ seed &* 2246822519; h = (h ^ (h >> 13)) &* 1274126177; return Float((h ^ (h >> 16)) & 0xffff) / 65535 }
    let i = Int(x), j = Int(y), u = x - Float(i), v = y - Float(j), s = u * u * (3 - 2 * u), t = v * v * (3 - 2 * v)
    return (at(i, j) * (1 - s) + at(i + 1, j) * s) * (1 - t) + (at(i, j + 1) * (1 - s) + at(i + 1, j + 1) * s) * t
  }
  private static func cells(_ smoothness: Float, _ d: SIMD2<Int32>) -> Int { max(2, Int(Float(max(d.x, d.y)) * (1 - min(max(smoothness, 0), 1)))) }
  public init(scalarNoiseWithSmoothness s: Float, name: String?, textureDimensions d: SIMD2<Int32>, channelCount: Int32, channelEncoding: MDLTextureChannelEncoding, grayscale: Bool) { super.init(); let n = Self.cells(s, d), k = Float(n); fill(name, d) { x, y in let v = (0..<3).map { Self.noise(x * k, y * k, n, grayscale ? 1 : UInt32($0) + 1) }; return SIMD4(v[0], v[1], v[2], 1) } }
  public init(vectorNoiseWithSmoothness s: Float, name: String?, textureDimensions d: SIMD2<Int32>, channelEncoding: MDLTextureChannelEncoding) { super.init(); let n = Self.cells(s, d), k = Float(n); fill(name, d) { x, y in let v = simd_normalize(SIMD3(Self.noise(x * k, y * k, n, 1) - 0.5, Self.noise(x * k, y * k, n, 2) - 0.5, 0.5)); return SIMD4(v * 0.5 + 0.5, 1) } }
  public init(cellularNoiseWithFrequency f: Float, name: String?, textureDimensions d: SIMD2<Int32>, channelEncoding: MDLTextureChannelEncoding) {
    super.init(); let n = max(2, Int(f)), k = Float(n)
    fill(name, d) { x, y in
      var near: Float = 9; let i = Int(x * k), j = Int(y * k)
      for a in i - 1...i + 1 { for b in j - 1...j + 1 { let u = Float((a + n) % n), v = Float((b + n) % n), px = Float(a) + Self.noise(u, v, n, 3), py = Float(b) + Self.noise(u, v, n, 4); near = min(near, hypot(px - x * k, py - y * k)) } }
      return SIMD4(near, near, near, 1)
    }
  }
}
open class MDLNormalMapTexture: MDLTexture, @unchecked Sendable {
  public init(byGeneratingNormalMapWith t: MDLTexture, name: String?, smoothness: Float, contrast: Float) {
    super.init(); let d = t.dimensions, w = Int(d.x), h = Int(d.y), step = t.rowStride, c = t.channelCount
    guard let p = t.texelDataWithTopLeftOrigin().map({ [UInt8]($0) }), t.encoding == .uInt8 else { return }
    func at(_ x: Int, _ y: Int) -> Float { Float(p[(y + h) % h * step + (x + w) % w * c]) / 255 }
    fill(name, d) { u, v in let x = Int(u * Float(w)), y = Int(v * Float(h)), n = simd_normalize(SIMD3((at(x - 1, y) - at(x + 1, y)) * contrast * 4, (at(x, y + 1) - at(x, y - 1)) * contrast * 4, 1)); return SIMD4(n * 0.5 + 0.5, 1) }
  }
}
open class MDLTextureFilter: NSObject, @unchecked Sendable {
  open var sWrapMode = MDLMaterialTextureWrapMode.clamp, tWrapMode = MDLMaterialTextureWrapMode.clamp, rWrapMode = MDLMaterialTextureWrapMode.clamp
  open var minFilter = MDLMaterialTextureFilterMode.linear, magFilter = MDLMaterialTextureFilterMode.linear, mipFilter = MDLMaterialMipMapFilterMode.linear
}
open class MDLTextureSampler: NSObject, @unchecked Sendable { open var texture: MDLTexture?, hardwareFilter: MDLTextureFilter?, transform: MDLTransform? }
/// A color that counts light, as a screen's numbers
public func _display(_ c: SIMD3<Float>) -> SIMD3<Float> { func f(_ x: Float) -> Float { x <= 0.0031308 ? max(x, 0) * 12.92 : 1.055 * pow(x, 1 / 2.4) - 0.055 }; return SIMD3(f(c.x), f(c.y), f(c.z)) }
