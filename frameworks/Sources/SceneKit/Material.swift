@_implementationOnly import CBullet
import ModelIO
import Metal
import SpriteKit
public enum SCNFilterMode: Int, Sendable { case none, nearest, linear }
public enum SCNWrapMode: Int, Sendable { case clamp = 1, `repeat`, clampToBorder, mirror }
public enum SCNFillMode: UInt, Sendable { case fill, lines }
public enum SCNCullMode: Int, Sendable { case back, front }
public enum SCNTransparencyMode: Int, Sendable { case aOne, rgbZero, singleLayer, dualLayer; public static let `default` = SCNTransparencyMode.aOne }
public enum SCNBlendMode: Int, Sendable { case alpha, add, subtract, multiply, screen, replace, max }
public struct SCNColorMask: OptionSet, Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let red = SCNColorMask(rawValue: 8), green = SCNColorMask(rawValue: 4), blue = SCNColorMask(rawValue: 2), alpha = SCNColorMask(rawValue: 1), all = SCNColorMask(rawValue: 15)
}

/// A picture for the shaders, with smaller copies of it.
final class Texture: @unchecked Sendable {
  struct Level { var width: Int, height: Int, pixels: UnsafeMutablePointer<SIMD4<Float>> }
  let picture: any MTLTexture, opaque: Bool
  /// In linear light, for what the processor works out itself. Made when it is needed.
  private(set) lazy var levels: UnsafeMutableBufferPointer<Level> = {
    let all = UnsafeMutableBufferPointer<Level>.allocate(capacity: picture.mipmapLevelCount)
    for i in 0..<picture.mipmapLevelCount {
      let w = max(1, picture.width >> i), h = max(1, picture.height >> i), pixels = UnsafeMutablePointer<SIMD4<Float>>.allocate(capacity: w * h); pixels.initialize(repeating: .zero, count: w * h)
      for y in 0..<h { _simRow(picture, level: i, x: 0, y: y, pixels + y * w, w, write: false) }
      all.initializeElement(at: i, to: Level(width: w, height: h, pixels: pixels))
    }
    hasLevels = true; return all
  }()
  private var hasLevels = false
  deinit { hasSides?.deallocate(); if hasLevels { for l in levels { l.pixels.deallocate() }; levels.deallocate() } }

  init(_ picture: any MTLTexture) { self.picture = picture; opaque = false }
  init?(_ image: CGImage, plain: Bool) {
    let across = max(image.width, image.height) >= min(image.width, image.height) * 5, most = across ? 12288 : 4096, shrink = max(1, Double(max(image.width, image.height)) / Double(most)), w = max(1, Int(Double(image.width) / shrink)), h = max(1, Int(Double(image.height) / shrink))
    var bytes = [UInt8](repeating: 0, count: w * h * 4), solid = true
    let drawn = bytes.withUnsafeMutableBytes { raw -> Bool in
      guard let c = CGContext(data: raw.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
      c.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
      // Without the opacity in the colors
      let p = raw.baseAddress!.assumingMemoryBound(to: UInt8.self)
      for i in 0..<w * h {
        let a = Int(p[i * 4 + 3]); if a == 255 { continue }; solid = false; if a == 0 { continue }
        for k in 0..<3 { p[i * 4 + k] = UInt8(min(255, Int(p[i * 4 + k]) * 255 / a)) }
      }
      return true
    }
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: plain ? .rgba8Unorm : .rgba8Unorm_srgb, width: w, height: h, mipmapped: true)
    guard drawn, let t = Drawing.device.makeTexture(descriptor: d) else { return nil }
    t.replace(region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, withBytes: bytes, bytesPerRow: w * 4)
    Texture.shrink(t); picture = t; opaque = solid
  }
  private static func shrink(_ t: any MTLTexture) {
    guard t.mipmapLevelCount > 1, let b = Drawing.queue.makeCommandBuffer(), let e = b.makeBlitCommandEncoder() else { return }
    e.generateMipmaps(for: t); e.endEncoding(); b.commit(); b.waitUntilCompleted()
  }
  /// The whole picture's average.
  private(set) lazy var average: SIMD4<Float> = { var c = SIMD4<Float>.zero; _simRow(picture, level: picture.mipmapLevelCount - 1, x: 0, y: 0, &c, 1, write: false); return c }()
  /// The light it gives as surroundings, worked out once.
  /// The cube's sides in linear light with their edges twice, for a background. Nothing where they would take much memory.
  private(set) lazy var sides: (pixels: UnsafeMutablePointer<UInt16>, side: Int)? = {
    guard scn_pictures_fit(), let cube, cube.width <= 1536, cube.pixelFormat == .rgba8Unorm_srgb || cube.pixelFormat == .rgba8Unorm, let from = _simMemory(cube) else { return nil }
    let side = cube.width, pixels = UnsafeMutablePointer<UInt16>.allocate(capacity: 6 * (side + 2) * (side + 2) * 4)
    scn_sky_sides(from.bytes.assumingMemoryBound(to: UInt8.self), Int64(from.stride), Int64(from.slice), Int32(side), cube.pixelFormat == .rgba8Unorm_srgb, pixels); hasSides = pixels
    return (pixels, side)
  }()
  private var hasSides: UnsafeMutablePointer<UInt16>?
  var soft: [SIMD4<Float>]?, rough: (any MTLTexture)?

  /// A cube's sides out of a strip or a cross.
  lazy var cube: (any MTLTexture)? = {
    let w = picture.width, h = picture.height; guard let layout = Around.layout(w, h) else { return nil }
    let places: [(Int, Int)], columns: Int, rows: Int
    switch layout {
    case .across: (places, columns, rows) = ((0..<6).map { ($0, 0) }, 6, 1)
    case .down: (places, columns, rows) = ((0..<6).map { (0, $0) }, 1, 6)
    case .cross: (places, columns, rows) = ([(2, 1), (0, 1), (1, 0), (1, 2), (1, 1), (3, 1)], 4, 3)
    case .tallCross: (places, columns, rows) = ([(2, 1), (0, 1), (1, 0), (1, 2), (1, 1), (1, 3)], 3, 4)
    default: return nil
    }
    let side = max(1, min(w / columns, h / rows)), d = MTLTextureDescriptor.textureCubeDescriptor(pixelFormat: picture.pixelFormat, size: side, mipmapped: true); d.usage = .shaderRead
    guard let t = Drawing.device.makeTexture(descriptor: d) else { return nil }
    var bytes = [UInt32](repeating: 0, count: side * side)
    for (face, place) in places.enumerated() {
      picture.getBytes(&bytes, bytesPerRow: side * 4, from: MTLRegionMake2D(place.0 * w / columns, place.1 * h / rows, side, side), mipmapLevel: 0)
      if layout == .tallCross, face == 5 { bytes.reverse() }
      t.replace(region: MTLRegionMake2D(0, 0, side, side), mipmapLevel: 0, slice: face, withBytes: bytes, bytesPerRow: side * 4, bytesPerImage: side * side * 4)
    }
    Texture.shrink(t); return t
  }()
}
func linear(_ c: CGColor) -> SIMD4<Float> {
  let v = c._simComponents; func part(_ x: Double) -> Float { let x = Float(x); return x <= 0.04045 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4) }
  return SIMD4(part(v[0]), part(v[1]), part(v[2]), Float(v[3]))
}

open class SCNMaterialProperty: NSObject {
  public convenience init(contents: Any) { self.init(); self.contents = contents }
  init(_ first: Any?) { given = first; super.init() }
  public override init() { given = nil; super.init() }
  private var given: Any?, made: Texture??, tweens = Tweens(), bright: CGFloat = 1
  public let _moves = _SCNMoves(["contents": "color", "intensity": "intensity"])
  var plain = false   // a normal map or a number, not a color
  open var contents: Any? {
    get { given }
    set { let old = seen; given = newValue; live = Live(newValue, plain: plain); if let t = newValue as? SKTexture { let sharp = t.filteringMode == .nearest; (minificationFilter, magnificationFilter) = sharp ? (.nearest, .nearest) : (.linear, .linear) }; if color != nil { tweens.change("color", from: old) } else { Changes.note() }; made = nil }
  }
  open var intensity: CGFloat {
    get { bright }
    set { let old = tweens.seen("intensity", SIMD4(repeating: Float(bright))); bright = newValue; tweens.change("intensity", from: old) }
  }
  var seenIntensity: Float { _moves.seen("intensity", tweens.seen("intensity", SIMD4(repeating: Float(bright)))).x }
  open var minificationFilter = SCNFilterMode.linear { didSet { Changes.note() } }
  open var magnificationFilter = SCNFilterMode.linear { didSet { Changes.note() } }
  open var mipFilter = SCNFilterMode.none { didSet { Changes.note() } }
  open var contentsTransform = SCNMatrix4Identity { didSet { Changes.note() } }
  open var wrapS = SCNWrapMode.clamp { didSet { Changes.note() } }
  open var wrapT = SCNWrapMode.clamp { didSet { Changes.note() } }
  open var mappingChannel = 0, maxAnisotropy: CGFloat = 1, borderColor: Any?, textureComponents = SCNColorMask.all

  /// The contents when they are one color or number, in linear light.
  var color: SIMD4<Float>? {
    switch given {
    case let c as UIColor: linear(c.cgColor)
    case let c as CGColor where isTruly(c, CGColor.self): linear(c)
    case let n as NSNumber: SIMD4(n.floatValue, n.floatValue, n.floatValue, 1)
    case let n as Double: SIMD4(Float(n), Float(n), Float(n), 1)
    case let n as Float: SIMD4(n, n, n, 1)
    case let n as CGFloat: SIMD4(Float(n), Float(n), Float(n), 1)
    case let n as Int: SIMD4(Float(n), Float(n), Float(n), 1)
    default: nil
    }
  }
  var seen: SIMD4<Float> { let c = _moves.seen("color", tweens.seen("color", color ?? texture?.average ?? SIMD4(0, 0, 0, 1))); return SIMD4(c.xyz * seenIntensity, c.w) }
  var moving: Bool { let now = CACurrentMediaTime(), a = tweens.active(at: now), b = _moves.active(at: now); return a || b || live?.moving == true }
  /// A SpriteKit scene or a player
  private lazy var live = Live(given, plain: plain)
  var texture: Texture? {
    if let live { return live.texture }
    if let made { return made }
    guard color == nil else { made = .some(nil); return nil }
    // Materials of one scene often name the same file.
    let name = (given as? URL ?? (given as? MDLURLTexture)?.url).map { $0.path + (plain ? " plain" : "") }
    if let name, let t = Self.shared[name]?.texture { made = .some(t); return t }
    let t = (given as? any MTLTexture).map { Texture($0) } ?? picture.flatMap { Texture($0, plain: plain) }; made = .some(t)
    if let name, let t { Self.shared = Self.shared.filter { $0.value.texture != nil }; Self.shared[name] = Shared(texture: t) }
    return t
  }
  private static func strip(_ six: [Any]) -> CGImage? {
    let all = six.compactMap { SCNMaterialProperty($0).picture }; guard all.count == 6, let side = all.map(\.width).max() else { return all.first }
    guard let c = CGContext(data: nil, width: side * 6, height: side, bitsPerComponent: 8, bytesPerRow: side * 24, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    for (i, one) in all.enumerated() { c.draw(one, in: CGRect(x: i * side, y: 0, width: side, height: side)) }
    return c.makeImage()
  }
  /// Six pictures, or six names of pictures, for the sides of a cube.
  var wholeCube: Bool { (given as? [Any])?.count == 6 }
  private struct Shared { weak var texture: Texture? }
  nonisolated(unsafe) private static var shared: [String: Shared] = [:]
  var picture: CGImage? {
    switch given {
    case let six as [Any]: Self.strip(six)
    case let i as UIImage: i.cgImage
    case let i as CGImage where isTruly(i, CGImage.self): i
    case let s as String: (UIImage(named: s) ?? UIImage(contentsOfFile: s) ?? Bundle.main.path(forResource: s, ofType: nil).flatMap { UIImage(contentsOfFile: $0) })?.cgImage
    case let u as URL: (UIImage(contentsOfFile: u.path) ?? _usdData(at: u).flatMap { UIImage(data: $0) })?.cgImage
    case let t as MDLTexture: t._simPicture
    case let t as SKTexture: anyThread { t.cgImage() }
    case let v as UIView: anyThread { v.layoutIfNeeded(); return UIGraphicsImageRenderer(size: v.bounds.size).image { v.layer.render(in: $0.cgContext) }.cgImage }
    case let l as CALayer:
      UIGraphicsImageRenderer(size: l.bounds.size).image { l.render(in: $0.cgContext) }.cgImage
    default: nil
    }
  }
}

open class SCNMaterial: NSObject, NSCopying {
  public struct LightingModel: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let phong = Self(rawValue: "SCNLightingModelPhong"), blinn = Self(rawValue: "SCNLightingModelBlinn"), lambert = Self(rawValue: "SCNLightingModelLambert")
    public static let constant = Self(rawValue: "SCNLightingModelConstant"), physicallyBased = Self(rawValue: "SCNLightingModelPhysicallyBased"), shadowOnly = Self(rawValue: "SCNLightingModelShadowOnly")
  }
  open var name: String?
  public let diffuse = SCNMaterialProperty(UIColor.white), ambient = SCNMaterialProperty(UIColor.white), specular = SCNMaterialProperty(UIColor.black), emission = SCNMaterialProperty(UIColor.black)
  public let transparent = SCNMaterialProperty(), reflective = SCNMaterialProperty(UIColor.black), multiply = SCNMaterialProperty(UIColor.white), normal = SCNMaterialProperty(), displacement = SCNMaterialProperty()
  public let ambientOcclusion = SCNMaterialProperty(), selfIllumination = SCNMaterialProperty(UIColor.black), metalness = SCNMaterialProperty(0.0), roughness = SCNMaterialProperty(0.2), clearCoat = SCNMaterialProperty(), clearCoatRoughness = SCNMaterialProperty(), clearCoatNormal = SCNMaterialProperty()
  open var lightingModel = LightingModel.blinn { didSet { Changes.note() } }
  open var shininess: CGFloat = 1 { didSet { Changes.note() } }
  /// Whether bright colors get duller, as RealityKit draws them
  public var _toned = false
  open var locksAmbientWithDiffuse = true, fresnelExponent: CGFloat = 0, isLitPerPixel = true
  private var alpha: CGFloat = 1, tweens = Tweens()
  public let _moves = _SCNMoves(["transparency": "t"], rest: true)
  func change(argument name: String, from old: SIMD4<Float>) { tweens.change("argument " + name, from: old) }
  func seen(argument name: String, _ model: SIMD4<Float>) -> SIMD4<Float> { _moves.seen(name, tweens.seen("argument " + name, model)) }
  open var transparency: CGFloat {
    get { alpha }
    set { let old = tweens.seen("t", SIMD4(repeating: Float(alpha))); alpha = newValue; tweens.change("t", from: old) }
  }
  var seenTransparency: Float { _moves.seen("t", tweens.seen("t", SIMD4(repeating: Float(alpha)))).x }
  open var transparencyMode = SCNTransparencyMode.aOne { didSet { Changes.note() } }
  open var isDoubleSided = false { didSet { Changes.note() } }
  open var fillMode = SCNFillMode.fill { didSet { Changes.note() } }
  open var cullMode = SCNCullMode.back { didSet { Changes.note() } }
  open var blendMode = SCNBlendMode.alpha { didSet { Changes.note() } }
  open var writesToDepthBuffer = true { didSet { Changes.note() } }
  open var readsFromDepthBuffer = true { didSet { Changes.note() } }
  open var colorBufferWriteMask = SCNColorMask.all { didSet { Changes.note() } }
  open var shaderModifiers: [SCNShaderModifierEntryPoint: String]? { didSet { Changes.note() } }
  open var program: SCNProgram? { didSet { Changes.note() } }
  /// What the shader modifiers' own arguments are.
  var arguments: [String: Any] = [:]
  /*override*/ open func setValue(_ value: Any?, forKey key: String) { set(value, key) }
  /*override*/ open func value(forKey key: String) -> Any? { get(key) }
  /*override*/ open func setValue(_ value: Any?, forKeyPath path: String) { set(value, path: path) }
  public override init() { super.init(); normal.plain = true; metalness.plain = true; roughness.plain = true; ambientOcclusion.plain = true }
  public required init?(coder: NSCoder) { nil }
  var all: [SCNMaterialProperty] { [diffuse, ambient, specular, emission, transparent, reflective, multiply, normal, displacement, ambientOcclusion, selfIllumination, metalness, roughness, clearCoat, clearCoatRoughness, clearCoatNormal] }
  var moving: Bool { let now = CACurrentMediaTime(); var any = tweens.active(at: now); if _moves.active(at: now) { any = true }; for p in all where p.moving { any = true }; return any || program?.moving == true }
  /// Many nodes can share a material, which is asked once in each frame.
  func moves(at time: Double) -> Bool { if asked.time != time { asked = (time, moving) }; return asked.moves }
  private var asked = (time: -1.0, moves: false)
  open func copy(with zone: NSZone? = nil) -> Any {
    let c = SCNMaterial()
    for (a, b) in zip(all, c.all) {
      b.contents = a.contents; b.intensity = a.intensity; b.contentsTransform = a.contentsTransform; (b.wrapS, b.wrapT, b.minificationFilter, b.magnificationFilter, b.mipFilter) = (a.wrapS, a.wrapT, a.minificationFilter, a.magnificationFilter, a.mipFilter)
    }
    (c.name, c.lightingModel, c.shininess, c.transparency, c.transparencyMode, c.isDoubleSided, c.fillMode, c.cullMode, c.blendMode) = (name, lightingModel, shininess, transparency, transparencyMode, isDoubleSided, fillMode, cullMode, blendMode)
    (c.shaderModifiers, c.program, c.arguments, c.fresnelExponent) = (shaderModifiers, program, arguments, fresnelExponent)
    c._toned = _toned; (c.writesToDepthBuffer, c.readsFromDepthBuffer, c.locksAmbientWithDiffuse, c.colorBufferWriteMask) = (writesToDepthBuffer, readsFromDepthBuffer, locksAmbientWithDiffuse, colorBufferWriteMask)
    return c
  }
}

// MARK: Lights and cameras

public enum SCNShadowMode: Int, Sendable { case forward, deferred, modulated }
open class SCNLight: NSObject, NSCopying {
  public struct LightType: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let ambient = Self(rawValue: "ambient"), omni = Self(rawValue: "omni"), directional = Self(rawValue: "directional"), spot = Self(rawValue: "spot")
    public static let IES = Self(rawValue: "ies"), probe = Self(rawValue: "probe"), area = Self(rawValue: "area")
  }
  private var tweens = Tweens(), strength: CGFloat = 1000, tint: Any = UIColor.white
  public let _moves = _SCNMoves(["color": "color", "intensity": "i"])
  open var name: String?
  open var type = LightType.omni { didSet { Changes.note() } }
  open var color: Any { get { tint } set { let old = seenColor; tint = newValue; tweens.change("color", from: old) } }
  open var intensity: CGFloat { get { strength } set { let old = tweens.seen("i", SIMD4(repeating: Float(strength))); strength = newValue; tweens.change("i", from: old) } }
  var seenColor: SIMD4<Float> { _moves.seen("color", tweens.seen("color", (tint as? UIColor).map { linear($0.cgColor) } ?? linear(tint as! CGColor))) }
  /// Its light, where 1 is the usual 1000 lumens.
  var light: SIMD3<Float> { warmth * seenColor.xyz * (_moves.seen("i", tweens.seen("i", SIMD4(repeating: Float(strength)))).x / 1000) }
  var moving: Bool { let now = CACurrentMediaTime(), a = tweens.active(at: now), b = _moves.active(at: now); return a || b }
  open var temperature: CGFloat = 6500 { didSet { Changes.note() } }
  /// The color of something that glows at this temperature, where 6500 K is white, after Kim and others, "Design of Advanced Color Temperature Control System"
  private var warmth: SIMD3<Float> {
    func glow(_ t: Double) -> SIMD3<Double> {
      let t = max(1667, min(25000, t)), x = t < 4000 ? -0.2661239e9 / (t * t * t) - 0.2343589e6 / (t * t) + 0.8776956e3 / t + 0.179910 : -3.0258469e9 / (t * t * t) + 2.1070379e6 / (t * t) + 0.2226347e3 / t + 0.240390
      let c = t < 2222 ? (-1.1063814, -1.34811020, 2.18555832, -0.20219683) : t < 4000 ? (-0.9549476, -1.37418593, 2.09137015, -0.16748867) : (3.0817580, -5.87338670, 3.75112997, -0.37001483)
      let y = ((c.0 * x + c.1) * x + c.2) * x + c.3, a = x / y, b = (1 - x - y) / y
      return SIMD3(3.2406 * a - 1.5372 - 0.4986 * b, -0.9689 * a + 1.8758 + 0.0415 * b, 0.0557 * a - 0.2040 + 1.0570 * b)
    }
    if temperature == 6500 { return .one }
    let c = simd_max(glow(Double(temperature)) / glow(6500), .zero); return SIMD3<Float>(c / max(c.max(), 1e-6))
  }
  open var castsShadow = false { didSet { if castsShadow { Self.anyShadows = true }; Changes.note() } }
  /// Whether any light ever cast shadows. Until then, nothing outside the picture matters.
  nonisolated(unsafe) static var anyShadows = false
  open var shadowColor: Any = UIColor.black { didSet { Changes.note() } }
  open var shadowRadius: CGFloat = 3 { didSet { Changes.note() } }
  open var shadowMapSize = CGSize.zero, shadowSampleCount = 0, shadowMode = SCNShadowMode.forward, shadowBias: CGFloat = 1, automaticallyAdjustsShadowProjection = true, maximumShadowDistance: CGFloat = 100, forcesBackFaceCasters = false, sampleDistributedShadowMaps = false, shadowCascadeCount = 1, shadowCascadeSplittingFactor: CGFloat = 0.15
  open var orthographicScale: CGFloat = 1, zNear: CGFloat = 1, zFar: CGFloat = 100
  open var attenuationStartDistance: CGFloat = 0 { didSet { Changes.note() } }
  open var attenuationEndDistance: CGFloat = 0 { didSet { Changes.note() } }
  open var attenuationFalloffExponent: CGFloat = 2 { didSet { Changes.note() } }
  open var spotInnerAngle: CGFloat = 0 { didSet { Changes.note() } }
  open var spotOuterAngle: CGFloat = 45 { didSet { Changes.note() } }
  open var categoryBitMask = -1, gobo: SCNMaterialProperty?, iesProfileURL: URL?
  public override init() { super.init() }
  public required init?(coder: NSCoder) { nil }
  open func copy(with zone: NSZone? = nil) -> Any {
    let c = SCNLight()
    (c.name, c.type, c.tint, c.strength, c.castsShadow, c.shadowColor, c.shadowRadius, c.categoryBitMask) = (name, type, tint, strength, castsShadow, shadowColor, shadowRadius, categoryBitMask)
    (c.attenuationStartDistance, c.attenuationEndDistance, c.attenuationFalloffExponent, c.spotInnerAngle, c.spotOuterAngle, c.zNear, c.zFar) = (attenuationStartDistance, attenuationEndDistance, attenuationFalloffExponent, spotInnerAngle, spotOuterAngle, zNear, zFar)
    return c
  }
}

public enum SCNCameraProjectionDirection: Int, Sendable { case vertical, horizontal }
open class SCNCamera: NSObject, NSCopying, SCNTechniqueSupport {
  open var technique: SCNTechnique? { didSet { Changes.note() } }
  private var tweens = Tweens(), view: CGFloat = 60, scale = 1.0, fixed: simd_float4x4?
  public let _moves = _SCNMoves(["fieldOfView": "fov", "yFov": "fov", "xFov": "fov", "orthographicScale": "scale"], rest: true)
  open var name: String?
  open var fieldOfView: CGFloat { get { view } set { let old = tweens.seen("fov", SIMD4(repeating: Float(view))); view = newValue; fixed = nil; tweens.change("fov", from: old) } }
  open var orthographicScale: Double { get { scale } set { let old = tweens.seen("scale", SIMD4(repeating: Float(scale))); scale = newValue; fixed = nil; tweens.change("scale", from: old) } }
  open var yFov: Double { get { Double(view) } set { fieldOfView = CGFloat(newValue) } }
  open var projectionDirection = SCNCameraProjectionDirection.vertical { didSet { Changes.note() } }
  open var zNear = 1.0 { didSet { fixed = nil; Changes.note() } }
  open var zFar = 100.0 { didSet { fixed = nil; Changes.note() } }
  open var automaticallyAdjustsZRange = false { didSet { Changes.note() } }
  open var usesOrthographicProjection = false { didSet { fixed = nil; Changes.note() } }
  open var focalLength: CGFloat { get { sensorHeight / 2 / tan(view * .pi / 360) } set { fieldOfView = 360 / .pi * atan(sensorHeight / 2 / newValue) } }
  open var sensorHeight: CGFloat = 24
  open var categoryBitMask = -1 { didSet { Changes.note() } }
  open var wantsDepthOfField = false { didSet { Changes.note() } }
  open var wantsHDR = false { didSet { Changes.note() } }
  open var exposureAdaptationBrighteningSpeedFactor: CGFloat = 0.4, exposureAdaptationDarkeningSpeedFactor: CGFloat = 0.6
  open var wantsExposureAdaptation = true { didSet { Changes.note() } }
  open var focalBlurSampleCount = 25 { didSet { Changes.note() } }
  open var bloomIterationCount = 1 { didSet { Changes.note() } }
  open var apertureBladeCount = 6
  // Numbers of its effects. All of them can be animated.
  private var effects: [String: CGFloat] = ["focusDistance": 2.5, "fStop": 5.6, "exposureOffset": 0, "averageGray": 0.18, "whitePoint": 1, "minimumExposure": -15, "maximumExposure": 15, "bloomIntensity": 0, "bloomThreshold": 0.5, "bloomBlurRadius": 4, "bloomIterationSpread": 0, "vignettingIntensity": 1, "vignettingPower": 0, "saturation": 1, "contrast": 0, "colorFringeStrength": 0, "colorFringeIntensity": 1]
  private func set(_ name: String, _ value: CGFloat) { let old = seen(name); effects[name] = value; tweens.change(name, from: SIMD4(repeating: old)) }
  func seen(_ name: String) -> Float { _moves.seen(name, tweens.seen(name, SIMD4(repeating: Float(effects[name]!)))).x }
  open var focusDistance: CGFloat { get { effects["focusDistance"]! } set { set("focusDistance", newValue) } }
  open var fStop: CGFloat { get { effects["fStop"]! } set { set("fStop", newValue) } }
  open var exposureOffset: CGFloat { get { effects["exposureOffset"]! } set { set("exposureOffset", newValue) } }
  open var averageGray: CGFloat { get { effects["averageGray"]! } set { set("averageGray", newValue) } }
  open var whitePoint: CGFloat { get { effects["whitePoint"]! } set { set("whitePoint", newValue) } }
  open var minimumExposure: CGFloat { get { effects["minimumExposure"]! } set { set("minimumExposure", newValue) } }
  open var maximumExposure: CGFloat { get { effects["maximumExposure"]! } set { set("maximumExposure", newValue) } }
  open var bloomIntensity: CGFloat { get { effects["bloomIntensity"]! } set { set("bloomIntensity", newValue) } }
  open var bloomThreshold: CGFloat { get { effects["bloomThreshold"]! } set { set("bloomThreshold", newValue) } }
  open var bloomBlurRadius: CGFloat { get { effects["bloomBlurRadius"]! } set { set("bloomBlurRadius", newValue) } }
  open var bloomIterationSpread: CGFloat { get { effects["bloomIterationSpread"]! } set { set("bloomIterationSpread", newValue) } }
  open var vignettingIntensity: CGFloat { get { effects["vignettingIntensity"]! } set { set("vignettingIntensity", newValue) } }
  open var vignettingPower: CGFloat { get { effects["vignettingPower"]! } set { set("vignettingPower", newValue) } }
  open var saturation: CGFloat { get { effects["saturation"]! } set { set("saturation", newValue) } }
  open var contrast: CGFloat { get { effects["contrast"]! } set { set("contrast", newValue) } }
  open var colorFringeStrength: CGFloat { get { effects["colorFringeStrength"]! } set { set("colorFringeStrength", newValue) } }
  open var colorFringeIntensity: CGFloat { get { effects["colorFringeIntensity"]! } set { set("colorFringeIntensity", newValue) } }
  open var screenSpaceAmbientOcclusionRadius: CGFloat = 5
  open var screenSpaceAmbientOcclusionIntensity: CGFloat = 0 { didSet { if screenSpaceAmbientOcclusionIntensity != 0 { lacks("ambient occlusion on the screen") } } }
  open var motionBlurIntensity: CGFloat = 0 { didSet { if motionBlurIntensity != 0 { lacks("motion blur") } } }
  private func lacks(_ what: String) { Missing.tell("a camera's \(what) isn't drawn yet.") }
  public let colorGrading: SCNMaterialProperty = { let p = SCNMaterialProperty(); p.plain = true; return p }()
  public override init() { super.init() }
  public required init?(coder: NSCoder) { nil }
  var moving: Bool { let now = CACurrentMediaTime(), a = tweens.active(at: now), b = _moves.active(at: now); return a || b }
  open var projectionTransform: SCNMatrix4 { get { SCNMatrix4(projection(1)) } set { fixed = simd_float4x4(newValue); Changes.note() } }
  open func projectionTransform(withViewportSize size: CGSize) -> SCNMatrix4 { SCNMatrix4(projection(size.height > 0 ? Float(size.width / size.height) : 1)) }
  /// To a cube from -1 to 1. `reach` is how near and far there is something to see.
  func projection(_ aspect: Float, reach: (Float, Float)? = nil) -> simd_float4x4 {
    if let fixed { return fixed }
    var near = Float(zNear), far = Float(zFar)
    if automaticallyAdjustsZRange, let reach { far = max(reach.1 * 1.01, 0.001); near = usesOrthographicProjection ? reach.0 : max(reach.0 * 0.99, far / 5000) }
    if usesOrthographicProjection {
      let s = _moves.seen("scale", tweens.seen("scale", SIMD4(repeating: Float(scale)))).x, (x, y) = projectionDirection == .vertical ? (s * aspect, s) : (s, s / aspect)
      return simd_float4x4(columns: (SIMD4(1 / x, 0, 0, 0), SIMD4(0, 1 / y, 0, 0), SIMD4(0, 0, -2 / (far - near), 0), SIMD4(0, 0, -(far + near) / (far - near), 1)))
    }
    let f = 1 / tan(_moves.seen("fov", tweens.seen("fov", SIMD4(repeating: Float(view)))).x * .pi / 360), (x, y) = projectionDirection == .vertical ? (f / aspect, f) : (f, f * aspect)
    return simd_float4x4(columns: (SIMD4(x, 0, 0, 0), SIMD4(0, y, 0, 0), SIMD4(0, 0, -(far + near) / (far - near), -1), SIMD4(0, 0, -2 * far * near / (far - near), 0)))
  }
  open func copy(with zone: NSZone? = nil) -> Any {
    let c = SCNCamera()
    (c.name, c.view, c.scale, c.fixed, c.projectionDirection, c.zNear, c.zFar, c.automaticallyAdjustsZRange, c.usesOrthographicProjection) = (name, view, scale, fixed, projectionDirection, zNear, zFar, automaticallyAdjustsZRange, usesOrthographicProjection)
    c.technique = technique; c.fixed = fixed; c.categoryBitMask = categoryBitMask; c.sensorHeight = sensorHeight; c.effects = effects
    (c.wantsHDR, c.wantsDepthOfField, c.wantsExposureAdaptation, c.focalBlurSampleCount, c.bloomIterationCount, c.apertureBladeCount) = (wantsHDR, wantsDepthOfField, wantsExposureAdaptation, focalBlurSampleCount, bloomIterationCount, apertureBladeCount)
    (c.exposureAdaptationBrighteningSpeedFactor, c.exposureAdaptationDarkeningSpeedFactor) = (exposureAdaptationBrighteningSpeedFactor, exposureAdaptationDarkeningSpeedFactor); c.colorGrading.contents = colorGrading.contents
    return c
  }
}

// A cast to a Core Graphics type takes any object when these are Objective-C's, as with Apple's own.
#if SIM_OBJC_RUNTIME
private func isTruly(_ v: CGColor, _: CGColor.Type) -> Bool { CFGetTypeID(v) == CGColor.typeID }
private func isTruly(_ v: CGImage, _: CGImage.Type) -> Bool { CFGetTypeID(v) == CGImage.typeID }
#else
private func isTruly<T>(_: T, _: T.Type) -> Bool { true }
#endif
