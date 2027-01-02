import CoreGraphics
import ImageIO
import Metal
import SceneKit

public protocol Material { typealias Color = UIColor; var name: String? { get set }; func _node() -> SCNMaterial }
extension Material {
  public var name: String? { get { nil } set {} }
  /// A material that this module knows only by name is drawn in grey.
  public func _node() -> SCNMaterial { let m = SCNMaterial(); m.lightingModel = .physicallyBased; m.diffuse.contents = UIColor(white: 0.6, alpha: 1); m.roughness.contents = 0.6; return m }
}

@preconcurrency @MainActor public class TextureResource: Hashable, @unchecked Sendable {
  public enum Semantic: Hashable, Sendable { case color, scalar, normal, hdrColor, raw }
  public enum MipmapsMode: Hashable, Sendable { case none, allocateAll, allocateAndGenerateAll }
  public struct CreateOptions: Sendable { public var semantic: Semantic?, mipmapsMode: MipmapsMode; public init(semantic: Semantic?, mipmapsMode: MipmapsMode = .allocateAndGenerateAll) { self.semantic = semantic; self.mipmapsMode = mipmapsMode } }
  private(set) var image: CGImage
  public private(set) var semantic: Semantic?
  init(_ image: CGImage, _ semantic: Semantic?) { self.image = image; self.semantic = semantic }
  nonisolated public static func == (a: TextureResource, b: TextureResource) -> Bool { a === b }
  nonisolated public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
  public var width: Int { image.width }
  public var height: Int { image.height }
  public var mipmapLevelCount: Int { Int(log2(Double(max(width, height)))) + 1 }
  private static func read(_ url: URL) throws -> CGImage { guard let s = CGImageSourceCreateWithURL(url as CFURL, nil), let i = CGImageSourceCreateImageAtIndex(s, 0, nil) else { throw CocoaError(FileManager.default.fileExists(atPath: url.path) ? .fileReadCorruptFile : .fileNoSuchFile, userInfo: [NSFilePathErrorKey: url.path]) }; return i }
  private static func find(_ name: String, _ bundle: Bundle?) throws -> CGImage {
    if let i = UIImage(named: name, in: bundle, compatibleWith: nil)?.cgImage { return i }; for kind in ["", "png", "jpg", "jpeg", "heic"] { if let url = (bundle ?? .main).url(forResource: name, withExtension: kind) { return try read(url) } }
    throw CocoaError(.fileNoSuchFile, userInfo: [NSLocalizedDescriptionKey: "Failed to find resource with name \"\(name)\" in bundle"])
  }
  public static func load(named name: String, in bundle: Bundle? = nil, options: CreateOptions = .init(semantic: nil)) throws -> TextureResource { .init(try find(name, bundle), options.semantic) }
  public static func load(contentsOf url: URL, withName name: String? = nil, options: CreateOptions = .init(semantic: nil)) throws -> TextureResource { .init(try read(url), options.semantic) }
  public static func generate(from image: CGImage, withName name: String? = nil, options: CreateOptions) throws -> TextureResource { .init(image, options.semantic) }
  public static func generate(from image: CGImage, options: CreateOptions) throws -> TextureResource { .init(image, options.semantic) }
  public convenience init(named name: String, in bundle: Bundle? = nil, options: CreateOptions = .init(semantic: nil)) async throws { self.init(try Self.find(name, bundle), options.semantic) }
  public convenience init(contentsOf url: URL, withName name: String? = nil, options: CreateOptions = .init(semantic: nil)) async throws { self.init(try Self.read(url), options.semantic) }
  public convenience init(image: CGImage, withName name: String? = nil, options: CreateOptions) async throws { self.init(image, options.semantic) }
  public convenience init(image: CGImage, withName name: String? = nil, options: CreateOptions) throws { self.init(image, options.semantic) }
  public func replace(withImage new: CGImage, options: CreateOptions) throws { image = new; semantic = options.semantic }
}
public enum MaterialParameters {
  public struct Texture: Hashable, @unchecked Sendable {
    /// How a picture goes on past its edges, and how it is made larger and smaller
    public struct Sampler: Hashable, @unchecked Sendable {
      private var descriptor: MTLSamplerDescriptor?
      public init() {}
      public init(_ descriptor: MTLSamplerDescriptor) { self.descriptor = descriptor.copy() as? MTLSamplerDescriptor }
      public func access<R>(_ body: (MTLSamplerDescriptor) throws -> R) rethrows -> R { try body(descriptor ?? Self.standard) }
      public mutating func modify(_ body: (MTLSamplerDescriptor) throws -> Void) rethrows { let d = access { $0.copy() as? MTLSamplerDescriptor } ?? Self.standard; try body(d); descriptor = d }
      private static var standard: MTLSamplerDescriptor { let d = MTLSamplerDescriptor(); d.sAddressMode = .repeat; d.tAddressMode = .repeat; d.magFilter = .linear; d.minFilter = .linear; d.mipFilter = .linear; return d }
      private var key: [UInt] { access { [$0.sAddressMode.rawValue, $0.tAddressMode.rawValue, $0.magFilter.rawValue, $0.minFilter.rawValue, $0.mipFilter.rawValue] } }
      public static func == (a: Self, b: Self) -> Bool { a.key == b.key }
      public func hash(into h: inout Hasher) { h.combine(key) }
      func set(_ p: SCNMaterialProperty) {
        func wrap(_ m: MTLSamplerAddressMode) -> SCNWrapMode { switch m { case .repeat: .repeat; case .mirrorRepeat: .mirror; case .clampToZero, .clampToBorderColor: .clampToBorder; default: .clamp } }
        access { p.wrapS = wrap($0.sAddressMode); p.wrapT = wrap($0.tAddressMode); p.magnificationFilter = $0.magFilter == .nearest ? .nearest : .linear; p.minificationFilter = $0.minFilter == .nearest ? .nearest : .linear }
      }
    }
    public var resource: TextureResource, sampler: Sampler, uvIndex = 0
    public init(_ resource: TextureResource, sampler: Sampler = .init()) { self.resource = resource; self.sampler = sampler }
  }
}
/// The older way to give a colour or a picture
public enum MaterialColorParameter: Hashable, @unchecked Sendable { case color(UIColor), texture(TextureResource) }
public enum MaterialScalarParameter: Hashable, @unchecked Sendable, ExpressibleByFloatLiteral, ExpressibleByIntegerLiteral { case float(Float), texture(TextureResource); public init(floatLiteral x: Float) { self = .float(x) }; public init(integerLiteral x: Int) { self = .float(Float(x)) } }

/// A picture times a colour. A picture is multiplied into the colour once, when the material is made.
private func paint(_ p: SCNMaterialProperty, _ color: UIColor, _ texture: MaterialParameters.Texture?, _ uv: MaterialParameterTypes.TextureCoordinateTransform) {
  guard let texture else { p.contents = color; return }; p.contents = tinted(texture.resource.image, color); texture.sampler.set(p); p.contentsTransform = uv.matrix
}
/// Cloth and clay send light back in the color of their sheen too. This makes their color lighter everywhere, not just at the edges.
private func mixed(_ a: UIColor, _ b: UIColor) -> UIColor {
  func parts(_ c: UIColor) -> [Double] { var (r, g, b, a) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0)); c.getRed(&r, green: &g, blue: &b, alpha: &a); return [r, g, b].map { pow(Double(max($0, 0)), 2.2) } }
  let all = zip(parts(a), parts(b)).map { CGFloat(pow($0 * 0.5 + $1 * 0.5, 1 / 2.2)) }; return UIColor(red: all[0], green: all[1], blue: all[2], alpha: 1)
}
private func tinted(_ image: CGImage, _ color: UIColor) -> CGImage {
  var (r, g, b, a) = (CGFloat(1), CGFloat(1), CGFloat(1), CGFloat(1)); color.getRed(&r, green: &g, blue: &b, alpha: &a); if r == 1, g == 1, b == 1 { return image }
  guard let c = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return image }
  let box = CGRect(x: 0, y: 0, width: image.width, height: image.height); c.draw(image, in: box); c.setBlendMode(.multiply); c.clip(to: box, mask: image); c.setFillColor(CGColor(red: r, green: g, blue: b, alpha: 1)); c.fill(box); return c.makeImage() ?? image
}
/// White that is as opaque as the picture is bright
private func clear(_ image: CGImage) -> CGImage {
  let w = image.width, h = image.height; var gray = [UInt8](repeating: 0, count: w * h), out = [UInt8](repeating: 0, count: w * h * 4)
  gray.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)?.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h)) }
  for i in gray.indices { for c in 0..<4 { out[4 * i + c] = gray[i] } }
  return CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: CGDataProvider(data: Data(out) as CFData)!, decode: nil, shouldInterpolate: true, intent: .defaultIntent) ?? image
}
private func amount(_ p: SCNMaterialProperty, _ scale: Float, _ texture: MaterialParameters.Texture?, _ uv: MaterialParameterTypes.TextureCoordinateTransform) { if let texture { p.contents = texture.resource.image; p.intensity = CGFloat(scale); texture.sampler.set(p); p.contentsTransform = uv.matrix } else { p.contents = scale } }

public enum MaterialParameterTypes {
  public struct TextureCoordinateTransform: Hashable, Sendable {
    public var offset: SIMD2<Float>, scale: SIMD2<Float>, rotation: Float
    public init(offset: SIMD2<Float> = .zero, scale: SIMD2<Float> = [1, 1], rotation: Float = 0) { self.offset = offset; self.scale = scale; self.rotation = rotation }
    var matrix: SCNMatrix4 { SCNMatrix4Translate(SCNMatrix4Rotate(SCNMatrix4MakeScale(scale.x, scale.y, 1), rotation, 0, 0, 1), offset.x, -offset.y, 0) }
  }
  public enum FaceCulling: Hashable, Sendable { case none, front, back }
  public enum TriangleFillMode: Hashable, Sendable { case fill, lines }
  public struct Opacity: Hashable, @unchecked Sendable, ExpressibleByFloatLiteral { public var scale: Float, texture: MaterialParameters.Texture?; public init(scale: Float = 1, texture: MaterialParameters.Texture? = nil) { self.scale = scale; self.texture = texture }; public init(floatLiteral x: Float) { self.init(scale: x) } }
  public enum Blending: @unchecked Sendable { case opaque, transparent(opacity: Opacity) }
}
extension SCNMaterial {
  fileprivate func finish(_ cull: MaterialParameterTypes.FaceCulling, _ fill: MaterialParameterTypes.TriangleFillMode, _ blend: MaterialParameterTypes.Blending, _ reads: Bool, _ writes: Bool, _ threshold: Float?) -> SCNMaterial {
    isDoubleSided = cull == .none; cullMode = cull == .front ? .front : .back; fillMode = fill == .fill ? .fill : .lines; readsFromDepthBuffer = reads; writesToDepthBuffer = writes; _toned = true
    if case .transparent(let o) = blend { transparency = CGFloat(o.scale); if let t = o.texture { transparent.contents = clear(t.resource.image) } }; return self
  }
}

public struct UnlitMaterial: Material, @unchecked Sendable {
  public struct BaseColor: Hashable, @unchecked Sendable { public var tint: UIColor, texture: MaterialParameters.Texture?; public init(tint: UIColor = .white, texture: MaterialParameters.Texture? = nil) { self.tint = tint; self.texture = texture } }
  public typealias Blending = MaterialParameterTypes.Blending
  public typealias Opacity = MaterialParameterTypes.Opacity
  public typealias FaceCulling = MaterialParameterTypes.FaceCulling
  public typealias TextureCoordinateTransform = MaterialParameterTypes.TextureCoordinateTransform
  public var name: String?, color: BaseColor, blending = Blending.opaque, opacityThreshold: Float?, faceCulling = FaceCulling.back, triangleFillMode = MaterialParameterTypes.TriangleFillMode.fill, readsDepth = true, writesDepth = true, textureCoordinateTransform = TextureCoordinateTransform()
  public init() { color = .init() }
  public init(color: UIColor) { self.color = .init(tint: color); if color.cgColor.alpha < 1 { blending = .transparent(opacity: .init(scale: Float(color.cgColor.alpha))) } }
  public init(color: UIColor, applyPostProcessToneMap: Bool) { self.init(color: color); toned = applyPostProcessToneMap }
  public init(applyPostProcessToneMap: Bool) { self.init(); toned = applyPostProcessToneMap }
  private var toned = true
  public init(texture: TextureResource) { color = .init(texture: .init(texture)) }
  @available(*, deprecated) public var baseColor: MaterialColorParameter { get { color.texture.map { .texture($0.resource) } ?? .color(color.tint) } set { switch newValue { case .color(let c): color = .init(tint: c); case .texture(let t): color.texture = .init(t) } } }
  @available(*, deprecated) public var tintColor: UIColor { get { color.tint } set { color.tint = newValue } }
  public func _node() -> SCNMaterial { let m = SCNMaterial(); m.name = name; m.lightingModel = .constant; paint(m.diffuse, color.tint.withAlphaComponent(1), color.texture, textureCoordinateTransform); _ = m.finish(faceCulling, triangleFillMode, blending, readsDepth, writesDepth, opacityThreshold); m._toned = toned; return m }
}
public struct PhysicallyBasedMaterial: Material, @unchecked Sendable {
  public typealias Texture = MaterialParameters.Texture
  public typealias Blending = MaterialParameterTypes.Blending
  public typealias Opacity = MaterialParameterTypes.Opacity
  public typealias FaceCulling = MaterialParameterTypes.FaceCulling
  public typealias TextureCoordinateTransform = MaterialParameterTypes.TextureCoordinateTransform
  public struct BaseColor: Hashable, @unchecked Sendable { public var tint: UIColor, texture: Texture?; public init(tint: UIColor = .white, texture: Texture? = nil) { self.tint = tint; self.texture = texture } }
  public struct Amount<Kind>: Hashable, @unchecked Sendable, ExpressibleByFloatLiteral, ExpressibleByIntegerLiteral { public var scale: Float, texture: Texture?; public init(integerLiteral x: Int) { self.init(scale: Float(x)) }; public init(scale: Float = 1, texture: Texture? = nil) { self.scale = scale; self.texture = texture }; public init(floatLiteral x: Float) { self.init(scale: x) } }
  public enum _R {}; public enum _M {}; public enum _S {}; public enum _C {}; public enum _CR {}; public enum _AL {}; public enum _AA {}
  public typealias Roughness = Amount<_R>
  public typealias Metallic = Amount<_M>
  public typealias Specular = Amount<_S>
  public typealias Clearcoat = Amount<_C>
  public typealias ClearcoatRoughness = Amount<_CR>
  public typealias AnisotropyLevel = Amount<_AL>
  public typealias AnisotropyAngle = Amount<_AA>
  public struct EmissiveColor: Hashable, @unchecked Sendable { public var color: UIColor, texture: Texture?; public init(color: UIColor = .black, texture: Texture? = nil) { self.color = color; self.texture = texture } }
  public struct Normal: Hashable, @unchecked Sendable { public var texture: Texture?; public init(texture: Texture? = nil) { self.texture = texture } }
  public struct AmbientOcclusion: Hashable, @unchecked Sendable { public var texture: Texture?; public init(texture: Texture? = nil) { self.texture = texture } }
  public struct SheenColor: Hashable, @unchecked Sendable { public var tint: UIColor, texture: Texture?; public init(tint: UIColor = .white, texture: Texture? = nil) { self.tint = tint; self.texture = texture } }
  public var name: String?, baseColor = BaseColor(), roughness: Roughness = 1, metallic: Metallic = 0, specular: Specular = 0.5, clearcoat: Clearcoat = 0, clearcoatRoughness: ClearcoatRoughness = 0, anisotropyLevel: AnisotropyLevel = 0, anisotropyAngle: AnisotropyAngle = 0
  public var emissiveColor = EmissiveColor(), emissiveIntensity: Float = 1, normal = Normal(), ambientOcclusion = AmbientOcclusion(), sheen: SheenColor?, blending = Blending.opaque, opacityThreshold: Float?, faceCulling = FaceCulling.back
  public var triangleFillMode = MaterialParameterTypes.TriangleFillMode.fill, readsDepth = true, writesDepth = true, textureCoordinateTransform = TextureCoordinateTransform(), secondaryTextureCoordinateTransform = TextureCoordinateTransform()
  public init() {}
  public func _node() -> SCNMaterial {
    let m = SCNMaterial(), uv = textureCoordinateTransform; m.name = name; m.lightingModel = .physicallyBased; paint(m.diffuse, sheen.map { mixed(baseColor.tint, $0.tint) } ?? baseColor.tint.withAlphaComponent(1), baseColor.texture, uv)
    amount(m.roughness, roughness.scale, roughness.texture, uv); amount(m.metalness, metallic.scale, metallic.texture, uv); if clearcoat.scale > 0 { amount(m.clearCoat, clearcoat.scale, clearcoat.texture, uv); amount(m.clearCoatRoughness, clearcoatRoughness.scale, clearcoatRoughness.texture, uv) }
    if let t = normal.texture { m.normal.contents = t.resource.image; m.normal.wrapS = .repeat; m.normal.wrapT = .repeat; m.normal.contentsTransform = uv.matrix }; if let t = ambientOcclusion.texture { m.ambientOcclusion.contents = t.resource.image }
    if emissiveColor.texture != nil || emissiveColor.color != .black { paint(m.emission, emissiveColor.texture != nil && emissiveColor.color == .black ? .white : emissiveColor.color, emissiveColor.texture, uv); m.emission.intensity = CGFloat(emissiveIntensity) }
    return m.finish(faceCulling, triangleFillMode, blending, readsDepth, writesDepth, opacityThreshold)
  }
}
public struct SimpleMaterial: Material, @unchecked Sendable {
  public typealias Color = UIColor
  public typealias BaseColor = PhysicallyBasedMaterial.BaseColor
  private var all = PhysicallyBasedMaterial()
  public init() {}
  public init(color: Color, isMetallic: Bool) { self.init(color: color, roughness: 0.35, isMetallic: isMetallic) }
  public init(color: Color, roughness: MaterialScalarParameter, isMetallic: Bool) { all.baseColor = .init(tint: color); self.roughness = roughness; all.metallic = .init(scale: isMetallic ? 1 : 0); if color.cgColor.alpha < 1 { all.blending = .transparent(opacity: .init(scale: Float(color.cgColor.alpha))) } }
  public var name: String? { get { all.name } set { all.name = newValue } }
  public var color: BaseColor { get { all.baseColor } set { all.baseColor = newValue } }
  public var roughness: MaterialScalarParameter { get { all.roughness.texture.map { .texture($0.resource) } ?? .float(all.roughness.scale) } set { switch newValue { case .float(let x): all.roughness = .init(scale: x); case .texture(let t): all.roughness = .init(texture: .init(t)) } } }
  public var metallic: MaterialScalarParameter { get { all.metallic.texture.map { .texture($0.resource) } ?? .float(all.metallic.scale) } set { switch newValue { case .float(let x): all.metallic = .init(scale: x); case .texture(let t): all.metallic = .init(texture: .init(t)) } } }
  public var faceCulling: MaterialParameterTypes.FaceCulling { get { all.faceCulling } set { all.faceCulling = newValue } }
  public var triangleFillMode: MaterialParameterTypes.TriangleFillMode { get { all.triangleFillMode } set { all.triangleFillMode = newValue } }
  public var readsDepth: Bool { get { all.readsDepth } set { all.readsDepth = newValue } }
  public var writesDepth: Bool { get { all.writesDepth } set { all.writesDepth = newValue } }
  @available(*, deprecated) public var baseColor: MaterialColorParameter { get { color.texture.map { .texture($0.resource) } ?? .color(color.tint) } set { switch newValue { case .color(let c): color = .init(tint: c); case .texture(let t): color.texture = .init(t) } } }
  @available(*, deprecated) public var tintColor: Color { get { color.tint } set { color.tint = newValue } }
  public func _node() -> SCNMaterial { all._node() }
}
/// Hides what is behind it and shows the background
public struct OcclusionMaterial: Material, Sendable {
  public let receivesDynamicLighting: Bool
  public init(receivesDynamicLighting: Bool = false) { self.receivesDynamicLighting = receivesDynamicLighting }
  public func _node() -> SCNMaterial { let m = SCNMaterial(); m.lightingModel = .constant; m.colorBufferWriteMask = []; return m }
}
