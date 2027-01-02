import CoreGraphics
import CoreImage
import Foundation
import Metal
import UIKit
import simd

/// A value that a shader sees under a name, the same for every node with that shader
open class SKUniform: NSObject, NSCopying {
  public let name: String
  open private(set) var uniformType = SKUniformType.none
  /// Columns of numbers, whatever the type
  private(set) var columns = [SIMD4<Float>](repeating: .zero, count: 4)
  open var textureValue: SKTexture? { didSet { given(.texture) } }
  private func given(_ type: SKUniformType) { if uniformType == .none { uniformType = type } }
  open var floatValue: Float { get { columns[0].x } set { columns[0].x = newValue; given(.float) } }
  open var vectorFloat2Value: SIMD2<Float> { get { columns[0].lowHalf } set { columns[0].lowHalf = newValue; given(.floatVector2) } }
  open var vectorFloat3Value: SIMD3<Float> { get { simd_make_float3(columns[0]) } set { columns[0] = SIMD4(newValue, 0); given(.floatVector3) } }
  open var vectorFloat4Value: SIMD4<Float> { get { columns[0] } set { columns[0] = newValue; given(.floatVector4) } }
  open var matrixFloat2x2Value: matrix_float2x2 {
    get { matrix_float2x2(columns[0].lowHalf, columns[1].lowHalf) } set { columns[0].lowHalf = newValue.columns.0; columns[1].lowHalf = newValue.columns.1; given(.floatMatrix2) }
  }
  open var matrixFloat3x3Value: matrix_float3x3 {
    get { matrix_float3x3(simd_make_float3(columns[0]), simd_make_float3(columns[1]), simd_make_float3(columns[2])) }
    set { columns[0] = SIMD4(newValue.columns.0, 0); columns[1] = SIMD4(newValue.columns.1, 0); columns[2] = SIMD4(newValue.columns.2, 0); given(.floatMatrix3) }
  }
  open var matrixFloat4x4Value: matrix_float4x4 {
    get { matrix_float4x4(columns[0], columns[1], columns[2], columns[3]) } set { columns = [newValue.columns.0, newValue.columns.1, newValue.columns.2, newValue.columns.3]; given(.floatMatrix4) }
  }
  public init(name: String) { self.name = name }
  public convenience init(name: String, float value: Float) { self.init(name: name); floatValue = value; uniformType = .float }
  public convenience init(name: String, texture: SKTexture?) { self.init(name: name); textureValue = texture; uniformType = .texture }
  public convenience init(name: String, vectorFloat2 value: SIMD2<Float>) { self.init(name: name); vectorFloat2Value = value; uniformType = .floatVector2 }
  public convenience init(name: String, vectorFloat3 value: SIMD3<Float>) { self.init(name: name); vectorFloat3Value = value; uniformType = .floatVector3 }
  public convenience init(name: String, vectorFloat4 value: SIMD4<Float>) { self.init(name: name); vectorFloat4Value = value; uniformType = .floatVector4 }
  public convenience init(name: String, matrixFloat2x2 value: matrix_float2x2) { self.init(name: name); matrixFloat2x2Value = value; uniformType = .floatMatrix2 }
  public convenience init(name: String, matrixFloat3x3 value: matrix_float3x3) { self.init(name: name); matrixFloat3x3Value = value; uniformType = .floatMatrix3 }
  public convenience init(name: String, matrixFloat4x4 value: matrix_float4x4) { self.init(name: name); matrixFloat4x4Value = value; uniformType = .floatMatrix4 }
  open func copy(with zone: NSZone? = nil) -> Any { let copy = SKUniform(name: name); (copy.columns, copy.textureValue, copy.uniformType) = (columns, textureValue, uniformType); return copy }
}

public enum SKAttributeType: Int, Sendable { case none = 0, float, vectorFloat2, vectorFloat3, vectorFloat4, halfFloat, vectorHalfFloat2, vectorHalfFloat3, vectorHalfFloat4 }

/// A value that a shader sees under a name, with its own for every node
open class SKAttribute: NSObject {
  public let name: String, type: SKAttributeType
  public init(name: String, type: SKAttributeType) { (self.name, self.type) = (name, type) }
}
open class SKAttributeValue: NSObject, NSCopying {
  var all = SIMD4<Float>.zero
  public override init() {}
  public convenience init(float value: Float) { self.init(); floatValue = value }
  public convenience init(vectorFloat2 value: SIMD2<Float>) { self.init(); vectorFloat2Value = value }
  public convenience init(vectorFloat3 value: SIMD3<Float>) { self.init(); vectorFloat3Value = value }
  public convenience init(vectorFloat4 value: SIMD4<Float>) { self.init(); vectorFloat4Value = value }
  open var floatValue: Float { get { all.x } set { all.x = newValue } }
  open var vectorFloat2Value: SIMD2<Float> { get { all.lowHalf } set { all.lowHalf = newValue } }
  open var vectorFloat3Value: SIMD3<Float> { get { simd_make_float3(all) } set { all = SIMD4(newValue, 0) } }
  open var vectorFloat4Value: SIMD4<Float> { get { all } set { all = newValue } }
  open func copy(with zone: NSZone? = nil) -> Any { SKAttributeValue(vectorFloat4: all) }
}

/// An app's own way to color pixels, in OpenGL's shading language. It runs as Metal.
open class SKShader: NSObject, NSCopying {
  open var source: String? 
  open var uniforms: [SKUniform] = []
  open var attributes: [SKAttribute] = []
  public override init() {}
  public init(source: String) { self.source = source }
  public init(source: String, uniforms: [SKUniform]) { self.source = source; self.uniforms = uniforms }
  public convenience init(fileNamed name: String) {
    let base = name.hasSuffix(".fsh") ? String(name.dropLast(4)) : name, file = Bundle.main.url(forResource: base, withExtension: "fsh")
    if file == nil { NSLog("%@", "tapsim: SpriteKit: there is no shader file \(base).fsh in the app.") }
    self.init(source: file.flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? "")
  }
  open func addUniform(_ uniform: SKUniform) { uniforms.append(uniform) }
  open func uniformNamed(_ name: String) -> SKUniform? { uniforms.first { $0.name == name } }
  open func removeUniformNamed(_ name: String) { uniforms.removeAll { $0.name == name } }
  open func copy(with zone: NSZone? = nil) -> Any { let copy = SKShader(source: source ?? "", uniforms: uniforms); copy.attributes = attributes; return copy }

  // MARK: Building

  /// Ready to run, or nil inside if it can't be built, which is said once.
  struct Built { let state: (any MTLRenderPipelineState)?, text: ShaderText }
  private var built: Built?
  /// How much coarser than the screen it is drawn, so that heavy ones still move
  var coarse: CGFloat = 1
  nonisolated(unsafe) private static var known: [String: any MTLRenderPipelineState] = [:]

  func ready() -> Built {
    var values: [ShaderText.Value] = [], pictures: [String] = []
    for u in uniforms {
      switch u.uniformType {
      case .float: values.append(.init(name: u.name, type: "float", slots: 1))
      case .floatVector2: values.append(.init(name: u.name, type: "float2", slots: 1))
      case .floatVector3: values.append(.init(name: u.name, type: "float3", slots: 1))
      case .floatVector4: values.append(.init(name: u.name, type: "float4", slots: 1))
      case .floatMatrix2: values.append(.init(name: u.name, type: "float2x2", slots: 2))
      case .floatMatrix3: values.append(.init(name: u.name, type: "float3x3", slots: 3))
      case .floatMatrix4: values.append(.init(name: u.name, type: "float4x4", slots: 4))
      case .texture: pictures.append(u.name)
      default: continue
      }
    }
    for a in attributes {
      let type = switch a.type { case .vectorFloat2, .vectorHalfFloat2: "float2"; case .vectorFloat3, .vectorHalfFloat3: "float3"; case .vectorFloat4, .vectorHalfFloat4: "float4"; default: "float" }
      values.append(.init(name: a.name, type: type, slots: 1))
    }
    let text = ShaderText(source: source ?? "", values: values, pictures: pictures)
    // Apps may set the uniforms in every frame. Only other names, kinds or words need another build.
    if let built, built.text == text { return built }
    let metal = text.metal
    var state = Self.known[metal]
    if state == nil, let device = ShaderPainter.device {
      do {
        let library = try device.makeLibrary(source: metal, options: nil), d = MTLRenderPipelineDescriptor()
        d.vertexFunction = library.makeFunction(name: "sk_corner"); d.fragmentFunction = library.makeFunction(name: "sk_pixel"); d.colorAttachments[0].pixelFormat = .rgba8Unorm
        state = try device.makeRenderPipelineState(descriptor: d); Self.known[metal] = state
      } catch { NSLog("%@", "tapsim: SpriteKit: a shader can't be built, so its nodes show their normal picture: \(error.localizedDescription)") }
    }
    let made = Built(state: state, text: text); built = made; return made
  }
}

/// Runs shaders over a rectangle
@MainActor enum ShaderPainter {
  nonisolated(unsafe) static let device = MTLCreateSystemDefaultDevice()
  private static let queue = device?.makeCommandQueue()
  private static var target: (any MTLTexture)?
  private static let samplers: [(any MTLSamplerState)?] = [MTLSamplerMinMagFilter.linear, .nearest].map { filter in
    let d = MTLSamplerDescriptor(); d.minFilter = filter; d.magFilter = filter; return device?.makeSamplerState(descriptor: d)
  }
  /// `gl_FragCoord` counts from the picture's top in a view and a renderer, but from below where a view makes a texture. Both measured.
  static var below: CGFloat?
  private static let white = SKTexture(SKTexture.picture([255, 255, 255, 255], 1, 1), points: CGSize(width: 1, height: 1))

  /// The lines of a path, for shaders that ask how far along it a pixel is
  struct Path {
    var lines: [SIMD4<Float>] = [], starts: [Float] = [], length: Float = 0
    init(_ path: CGPath) {
      let track = Track(path), step = max(1, track.points.count / 256); length = Float(track.length)
      let some = track.points.enumerated().filter { $0.offset % step == 0 || $0.offset == track.points.count - 1 }.map(\.element)
      for (a, b) in zip(some, some.dropFirst()) { lines.append(SIMD4(Float(a.point.x), Float(a.point.y), Float(b.point.x), Float(b.point.y))); starts.append(Float(a.way)) }
    }
  }

  /// All that a picture depends on
  struct Kept {
    let state: any MTLRenderPipelineState, values: [SIMD4<Float>], pictures: [(any MTLTexture)?], sharp: [Bool], lines: [SIMD4<Float>], width: Int, height: Int
    func same(_ b: Kept) -> Bool {
      state === b.state && width >= b.width && height >= b.height && values == b.values && sharp == b.sharp && lines == b.lines && zip(pictures, b.pictures).allSatisfy { $0 === $1 }
    }
  }
  private static func time(_ node: SKNode, _ text: ShaderText) -> Float { text.usesTime ? Float(node.scene?.elapsed ?? 0) : 0 }

  /// False if it can't be drawn this way. `mix` is the node's color with its alpha, which the shader decides about.
  static func draw(_ shader: SKShader, _ node: SKNode, texture: SKTexture?, mix: SIMD4<Float>, in bounds: CGRect, _ context: CGContext, path: Path? = nil, width lineWidth: CGFloat = 0) -> Bool {
    let built = shader.ready()
    guard let state = built.state, let device, let queue, bounds.width > 0, bounds.height > 0 else { return false }
    // Contexts that only record, as a view's do, count in points. Others count in pixels, from the bottom.
    let recording = context.width == 0, density = recording ? UIScreen.main.scale : 1, m = context.ctm.concatenating(CGAffineTransform(scaleX: density, y: density)), across = hypot(m.a, m.b), up = hypot(m.c, m.d), box = CGRect(x: 0, y: 0, width: bounds.width * across, height: bounds.height * up)
    guard box.width >= 0.01, box.height >= 0.01 else { return true }
    // Only what is seen, if the sides are straight. `part` is that, in units of the bounds.
    var part = CGRect(x: 0, y: 0, width: 1, height: 1), width = box.width, height = box.height
    if abs(m.b) < 1e-6, abs(m.c) < 1e-6, m.a != 0, m.d != 0 {
      let all = bounds.applying(m), seen = all.intersection(context.boundingBoxOfClipPath.applying(m))
      guard !seen.isNull, seen.width > 0, seen.height > 0 else { return true }
      let whole = seen.integral, left = m.a > 0 ? whole.minX - all.minX : all.maxX - whole.maxX, low = m.d > 0 ? whole.minY - all.minY : all.maxY - whole.maxY
      // Edges between two pixels stay soft, so the picture isn't larger than what it shows.
      if all.contains(whole) { part = CGRect(x: left / all.width, y: low / all.height, width: whole.width / all.width, height: whole.height / all.height); width = whole.width; height = whole.height }
    }
    let isLight = shader is Lighting.Shader, began = DispatchTime.now().uptimeNanoseconds
    let coarse = max(isLight ? Lighting.coarse : shader.coarse, max(width, height) / 4096), w = max(1, Int((width / coarse).rounded())), h = max(1, Int((height / coarse).rounded()))
    let now = time(node, built.text), picture = texture?.whole ?? texture, part0 = texture?.whole == nil ? CGRect(x: 0, y: 0, width: 1, height: 1) : texture!.part
    let zero = CGPoint(x: bounds.minX, y: bounds.minY).applying(m), high = recording ? below.map { $0 * density } : CGFloat(context.height), flip: CGFloat = high == nil ? 1 : -1
    var values: [SIMD4<Float>] = [
      SIMD4(Float(m.a * bounds.width), Float(flip * m.b * bounds.width), Float(m.c * bounds.height), Float(flip * m.d * bounds.height)), SIMD4(Float(zero.x), Float(high.map { $0 - zero.y } ?? zero.y), Float(bounds.width), Float(bounds.height)),
      mix, SIMD4(now, path?.length ?? 0, Float(built.text.usesPath ? path?.lines.count ?? 0 : 0), 0), SIMD4(Float(part.minX), Float(part.minY), Float(part.width), Float(part.height)),
      SIMD4(Float(part0.minX), Float(part0.minY), Float(part0.width), Float(part0.height)), SIMD4(0, 0, Float(lineWidth), 0),
    ]
    for u in shader.uniforms {
      let count = switch u.uniformType { case .none, .texture: 0; case .floatMatrix2: 2; case .floatMatrix3: 3; case .floatMatrix4: 4; default: 1 }
      values += u.columns.prefix(count)
    }
    for a in shader.attributes { values.append(node.attributes[a.name]?.all ?? .zero) }
    let pictures = ([picture] + shader.uniforms.filter { $0.uniformType == .texture }.map(\.textureValue)).map { ($0?.metal == nil ? white : $0!) }
    // The same picture as in the last frame isn't worked out again, nor one that is sharper than asked for.
    let kept = Kept(state: state, values: values, pictures: pictures.map(\.metal), sharp: pictures.map { $0.filteringMode == .nearest }, lines: path?.lines ?? [], width: w, height: h)
    func show(_ image: CGImage) {
      context.setAlpha(1); context.interpolationQuality = coarse > 1 ? .default : .none
      if abs(m.b) >= 1e-6 || abs(m.c) >= 1e-6 { context.interpolationQuality = .default }
      context.draw(image, in: CGRect(x: bounds.minX + part.minX * bounds.width, y: bounds.minY + part.minY * bounds.height, width: part.width * bounds.width, height: part.height * bounds.height))
    }
    if let (old, image) = node.shaded[path == nil ? 0 : 1], old.same(kept) { show(image); return true }
    if target?.width != w || target?.height != h {
      let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: w, height: h, mipmapped: false); d.usage = [.renderTarget, .shaderRead]; target = device.makeTexture(descriptor: d)
    }
    guard let target, let buffer = queue.makeCommandBuffer() else { return false }
    let pass = MTLRenderPassDescriptor(); pass.colorAttachments[0].texture = target; pass.colorAttachments[0].loadAction = .clear; pass.colorAttachments[0].storeAction = .store
    pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
    guard let e = buffer.makeRenderCommandEncoder(descriptor: pass) else { return false }

    e.setRenderPipelineState(state)
    e.setVertexBytes(&values, length: values.count * 16, index: 0); e.setFragmentBytes(&values, length: values.count * 16, index: 0)
    var lines = [SIMD4<Float>.zero], starts: [Float] = [0]
    if let path, !path.lines.isEmpty { lines = path.lines.map { SIMD4($0.x - Float(bounds.minX), $0.y - Float(bounds.minY), $0.z - Float(bounds.minX), $0.w - Float(bounds.minY)) }; starts = path.starts }
    if let b = device.makeBuffer(bytes: lines, length: lines.count * 16), let c = device.makeBuffer(bytes: starts, length: starts.count * 4) { e.setFragmentBuffer(b, offset: 0, index: 1); e.setFragmentBuffer(c, offset: 0, index: 2) }
    for (i, one) in pictures.enumerated() { e.setFragmentTexture(one.metal, index: i); e.setFragmentSamplerState(samplers[one.filteringMode == .nearest ? 1 : 0], index: i) }
    e.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4); e.endEncoding()
    let start = DispatchTime.now().uptimeNanoseconds
    buffer.commit(); buffer.waitUntilCompleted()
    let took = Double(DispatchTime.now().uptimeNanoseconds - start) / 1e6, size = CGFloat(w * h)
    if built.text.usesTime {
      if took > 24, size > 20_000, shader.coarse < 4 { shader.coarse = min(shader.coarse * 1.5, 4) } else if took < 5, shader.coarse > 1 { shader.coarse = max(shader.coarse / 1.5, 1) }
    }
    var bytes = [UInt8](repeating: 0, count: w * h * 4)
    bytes.withUnsafeMutableBytes { target.getBytes($0.baseAddress!, bytesPerRow: w * 4, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0) }
    guard let image = SKTexture.picture(bytes, w, h) else { return false }
    if isLight { Lighting.spent += Double(DispatchTime.now().uptimeNanoseconds - began) / 1e6 }
    if !built.text.usesTime { node.shaded[path == nil ? 0 : 1] = (kept, image) }; show(image)
    return true
  }
}

extension SKTexture {
  /// What it shows, as a texture for shaders. Made once.
  @MainActor var metal: (any MTLTexture)? {
    if let made { return made }
    guard let image, let device = ShaderPainter.device, let bytes = Self.bytes(image) else { return nil }
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: image.width, height: image.height, mipmapped: false)
    guard let texture = device.makeTexture(descriptor: d) else { return nil }
    bytes.withUnsafeBytes { texture.replace(region: MTLRegionMake2D(0, 0, image.width, image.height), mipmapLevel: 0, withBytes: $0.baseAddress!, bytesPerRow: image.width * 4) }
    made = texture; return texture
  }
}

/// A node's children as one picture, changed by a Core Image filter, a shader or a grid
@MainActor enum EffectPainter {
  private static let core = CIContext()
  static func wanted(_ node: SKEffectNode) -> Bool {
    node.shouldEnableEffects && (node.filter != nil || node.shader != nil || (node.warpGeometry as? SKWarpGeometryGrid)?.changesNothing == false)
  }
  /// The context is in the node's space. `background` is under the children, as a scene's color is.
  static func draw(_ node: SKEffectNode, _ context: CGContext, alpha: CGFloat, background: UIColor? = nil) {
    var area = (node as? SKScene)?.frame ?? node.children.reduce(CGRect.null) { $0.union($1.calculateAccumulatedFrame()) }
    guard !area.isNull, area.width > 0, area.height > 0 else { return }
    let m = context.ctm, scale = max(hypot(m.a, m.b), hypot(m.c, m.d)), seen = context.boundingBoxOfClipPath
    guard scale > 0 else { return }
    // What lies far outside isn't drawn. A filter may bring some of it in.
    if node.shader == nil, node.warpGeometry == nil, !seen.isNull, !seen.isInfinite { area = area.intersection(seen.insetBy(dx: -200, dy: -200)) }
    guard !area.isNull, area.width > 0, area.height > 0 else { return }
    let k = min(scale, 4096 / max(area.width, area.height)), w = max(1, Int((area.width * k).rounded(.up))), h = max(1, Int((area.height * k).rounded(.up)))
    guard let own = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
    let place = CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: -area.minX * k, ty: -area.minY * k)
    if let background { own.setFillColor(background.cgColor); own.fill(CGRect(x: 0, y: 0, width: w, height: h)) }
    UIGraphicsPushContext(own); Painter.paint(node, own, place, itself: false); UIGraphicsPopContext()
    guard var image = own.makeImage() else { return }
    var box = CGRect(x: area.minX, y: area.minY, width: CGFloat(w) / k, height: CGFloat(h) / k)
    if let filter = node.filter {
      let given = CIImage(cgImage: image); filter.setValue(given, forKey: kCIInputImageKey)
      if node.shouldCenterFilter, filter.inputKeys.contains(kCIInputCenterKey) { filter.setValue(CIVector(x: CGFloat(w) / 2, y: CGFloat(h) / 2), forKey: kCIInputCenterKey) }
      guard let result = filter.outputImage else { return }
      // Blurs reach farther than their children.
      let whole = CGRect(x: 0, y: 0, width: w, height: h), extent = (result.extent.isInfinite ? whole : result.extent).intersection(whole.insetBy(dx: -CGFloat(w) - 300, dy: -CGFloat(h) - 300)).integral
      guard !extent.isNull, extent.width > 0, extent.height > 0, let made = core.createCGImage(result, from: extent) else { return }
      image = made; box = CGRect(x: box.minX + extent.minX / k, y: box.minY + extent.minY / k, width: extent.width / k, height: extent.height / k)
    }
    func picture(_ context: CGContext) {
      if let shader = node.shader, ShaderPainter.draw(shader, node, texture: SKTexture(image, points: box.size), mix: SIMD4(repeating: Float(alpha)), in: box, context) { return }
      context.setAlpha(alpha); context.interpolationQuality = .default; context.draw(image, in: box)
    }
    context.saveGState(); context.setBlendMode(node.blendMode.cg)
    if let grid = node.warpGeometry as? SKWarpGeometryGrid, !grid.changesNothing { grid.draw(box, in: context, picture) } else { picture(context) }
    context.restoreGState()
  }
}

extension SKSpriteNode {
  open var attributeValues: [String: SKAttributeValue] { get { attributes } set { attributes = newValue } }
  open func setValue(_ value: SKAttributeValue, forAttribute key: String) { attributes[key] = value }
  open func value(forAttributeNamed key: String) -> SKAttributeValue? { attributes[key] }
}
extension SKShapeNode {
  open var attributeValues: [String: SKAttributeValue] { get { attributes } set { attributes = newValue } }
  open func setValue(_ value: SKAttributeValue, forAttribute key: String) { attributes[key] = value }
  open func value(forAttributeNamed key: String) -> SKAttributeValue? { attributes[key] }
}
extension SKEffectNode {
  open var attributeValues: [String: SKAttributeValue] { get { attributes } set { attributes = newValue } }
  open func setValue(_ value: SKAttributeValue, forAttribute key: String) { attributes[key] = value }
  open func value(forAttributeNamed key: String) -> SKAttributeValue? { attributes[key] }
}
