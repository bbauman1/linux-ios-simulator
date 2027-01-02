import Foundation
import Metal
import QuartzCore
import UIKit
import simd

/// Shaders of an app's own that draw a geometry or a material instead of SceneKit's. Each of their arguments gets its value by its name.
open class SCNProgram: NSObject, NSCopying, @unchecked Sendable {
  open var vertexFunctionName: String? { didSet { Changes.note() } }
  open var fragmentFunctionName: String? { didSet { Changes.note() } }
  /// Without one, the functions come from the app's own library.
  open var library: (any MTLLibrary)? { didSet { Changes.note() } }
  open var isOpaque = true { didSet { Changes.note() } }
  open weak var delegate: (any SCNProgramDelegate)?
  // OpenGL's, which isn't drawn
  open var vertexShader: String? { didSet { old() } }
  open var fragmentShader: String? { didSet { old() } }
  open var geometryShader: String?, tessellationControlShader: String?, tessellationEvaluationShader: String?
  private func old() { if vertexFunctionName == nil { Missing.tell("a program's OpenGL shaders aren't drawn. Programs need Metal functions.") } }
  private var semantics: [String: String] = [:]
  open func setSemantic(_ semantic: String?, forSymbol symbol: String, options: [String: Any]? = nil) { semantics[symbol] = semantic }
  open func semantic(forSymbol symbol: String) -> String? { semantics[symbol] }

  var handlers: [String: (often: SCNBufferFrequency, run: SCNBufferBindingBlock)] = [:]
  open func handleBinding(ofBufferNamed name: String, frequency: SCNBufferFrequency, handler block: @escaping SCNBufferBindingBlock) { handlers[name] = (frequency, block); Changes.note() }

  public override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any {
    let c = SCNProgram(); (c.vertexFunctionName, c.fragmentFunctionName, c.library, c.isOpaque, c.delegate, c.handlers, c.semantics) = (vertexFunctionName, fragmentFunctionName, library, isOpaque, delegate, handlers, semantics)
    (c.geometryShader, c.tessellationControlShader, c.tessellationEvaluationShader) = (geometryShader, tessellationControlShader, tessellationEvaluationShader); return c
  }
  /// Whether its time moves, so that every frame is drawn
  var moving: Bool { !handlers.isEmpty || used?.usesTime == true }
  private(set) var used: Shaders?

  // MARK: Its pipelines

  /// Functions, and what they ask for
  final class Shaders {
    let state: any MTLRenderPipelineState, vertex: [any MTLBinding], fragment: [any MTLBinding], attributes: [Int]
    init(_ state: any MTLRenderPipelineState, _ r: MTLRenderPipelineReflection?, _ attributes: [Int]) { (self.state, vertex, fragment, self.attributes) = (state, r?.vertexBindings ?? [], r?.fragmentBindings ?? [], attributes) }
    var usesTime: Bool { (vertex + fragment).contains { $0.name == "scn_frame" } }
  }
  private struct Key: Hashable { var library: ObjectIdentifier, vertex: String, fragment: String?, way: Way }
  private static let lock = NSLock()
  nonisolated(unsafe) private static var known: [Key: Shaders] = [:], failed: Set<Key> = []
  nonisolated(unsafe) private static var apps: (any MTLLibrary)??

  private static let formats: [MTLVertexFormat] = [.float3, .float3, .float4, .float4, .float4, .float4, .float2, .float2, .float2, .float2]
  /// Where the vertex attributes' buffers begin. They count downwards from Metal's last one.
  static func slot(_ attribute: Int) -> Int { 30 - attribute }

  /// The program for a pass, or nil if it can't be built, after telling its delegate.
  func shaders(_ way: Way) -> Shaders? {
    guard let vertex = vertexFunctionName else { return nil }
    guard let from = library ?? Self.lock.withLock({ if Self.apps == nil { Self.apps = .some(Drawing.device.makeDefaultLibrary()) }; return Self.apps! }) else { Missing.tell("the app has no Metal library for a program."); return nil }
    let key = Key(library: ObjectIdentifier(from), vertex: vertex, fragment: fragmentFunctionName, way: way)
    if let known = Self.lock.withLock({ Self.known[key] }) { used = known; return known }
    if Self.lock.withLock({ Self.failed.contains(key) }) { return nil }
    do {
      func function(_ name: String) throws -> any MTLFunction {
        if let f = from.makeFunction(name: name) { return f }
        throw NSError(domain: "SCNProgramErrorDomain", code: 1, userInfo: [NSLocalizedDescriptionKey: "the library has no function \(name)"])
      }
      let d = MTLRenderPipelineDescriptor(), first = try function(vertex), asked = first.vertexAttributes?.map(\.attributeIndex).filter { Self.formats.indices.contains($0) } ?? []
      d.vertexFunction = first; d.fragmentFunction = try fragmentFunctionName.map(function); Drawing.describe(d, way)
      if !asked.isEmpty {
        let v = MTLVertexDescriptor()
        for a in asked {
          v.attributes[a].format = Self.formats[a]; v.attributes[a].bufferIndex = Self.slot(a); v.attributes[a].offset = 0
          v.layouts[Self.slot(a)].stride = Self.formats[a] == .float2 ? 8 : 16
        }
        d.vertexDescriptor = v
      }
      var r: MTLRenderPipelineReflection?; let made = Shaders(try Drawing.device.makeRenderPipelineState(descriptor: d, options: [.argumentInfo, .bufferTypeInfo], reflection: &r), r, asked)
      Self.lock.withLock { Self.known[key] = made }; used = made; return made
    } catch {
      Self.lock.withLock { _ = Self.failed.insert(key) }; Missing.tell("a program can't be built: \(error.localizedDescription)"); delegate?.program(self, handleError: error); return nil
    }
  }

  // MARK: Its arguments

  /// Takes what a handler writes.
  final class Stream: NSObject, SCNBufferStream {
    var bytes = Data()
    func writeBytes(_ from: UnsafeRawPointer, count: Int) { bytes.append(from.assumingMemoryBound(to: UInt8.self), count: count) }
  }
  /// What was written for this frame already
  final class Written { var frame: [Name: Data] = [:], node: [Name: Data] = [:], of: ObjectIdentifier? }
  /// Several programs can have a buffer of the same name.
  struct Name: Hashable { var program: ObjectIdentifier, name: String }

  struct Scene { var frame: FrameValues, node: NodeValues, of: SCNNode, geometry: SCNGeometry, material: SCNMaterial?, renderer: SCNRenderer, onMaterial: Bool, bound: SCNTechnique.Bound? = nil }

  func bind(_ e: any MTLRenderCommandEncoder, _ s: Shaders, _ scene: Scene, _ written: Written) {
    var bytes: [String: Data] = [:]
    for (isVertex, list) in [(true, s.vertex), (false, s.fragment)] {
      for b in list {
        switch b {
        case let b as any MTLBufferBinding where b.type == .buffer:
          if isVertex, s.attributes.contains(where: { Self.slot($0) == b.index }) { continue }
          let data = bytes[b.name] ?? self.data(b, scene, written); bytes[b.name] = data
          // Small ones go along with the commands, as Metal allows up to 4 KB.
          if data.count <= 4096 { data.withUnsafeBytes { if isVertex { e.setVertexBytes($0.baseAddress!, length: data.count, index: b.index) } else { e.setFragmentBytes($0.baseAddress!, length: data.count, index: b.index) } } }
          else { let made = data.withUnsafeBytes { Drawing.device.makeBuffer(bytes: $0.baseAddress!, length: data.count, options: []) }; if isVertex { e.setVertexBuffer(made, offset: 0, index: b.index) } else { e.setFragmentBuffer(made, offset: 0, index: b.index) } }
        case let b as any MTLTextureBinding:
          guard let t = texture(b, scene) else { continue }; if isVertex { e.setVertexTexture(t, index: b.index) } else { e.setFragmentTexture(t, index: b.index) }
        case let b where b.type == .sampler:
          // A sampler follows the picture with the same number.
          let p = list.first { $0.type == .texture && $0.index == b.index }.flatMap { scene.bound?.sampler($0.name) ?? value($0.name, scene) as? SCNMaterialProperty } ?? SCNMaterialProperty(contents: UIColor.white), made = Drawing.sampler(p)
          if isVertex { e.setVertexSamplerState(made, index: b.index) } else { e.setFragmentSamplerState(made, index: b.index) }
        default: break
        }
      }
    }
  }
  private func value(_ name: String, _ s: Scene) -> Any? { s.material?.named(name) ?? s.geometry.value(forKey: name) }

  private func texture(_ b: any MTLTextureBinding, _ s: Scene) -> (any MTLTexture)? {
    if let t = s.bound?.picture(b.name, cube: b.textureType == .typeCube) { return t }
    let given = value(b.name, s), property = given as? SCNMaterialProperty ?? given.map { SCNMaterialProperty(contents: $0) }, isCube = b.textureType == .typeCube
    if let t = property?.contents as? any MTLTexture, t.textureType == b.textureType { return t }
    return b.textureType == .type2D || isCube ? Modifiers.picture(property, cube: isCube) : nil
  }
  private func data(_ b: any MTLBufferBinding, _ s: Scene, _ written: Written) -> Data {
    let size = max(b.bufferDataSize, 16)
    func whole(_ d: Data) -> Data { d.count >= size ? d : d + Data(count: size - d.count) }   // shaders never read beyond the end
    if b.name == "scn_frame" { return whole(withUnsafeBytes(of: s.frame) { Data($0) }) }
    if let d = s.bound?.data(b.name, b.bufferDataType, s) { return whole(d) }
    if let handler = handlers[b.name] {
      let of = ObjectIdentifier(s.of), name = Name(program: ObjectIdentifier(self), name: b.name); if written.of != of { written.of = of; written.node = [:] }
      if handler.often == .perFrame, let d = written.frame[name] { return d }; if handler.often == .perNode, let d = written.node[name] { return d }
      let stream = Stream(), shadable: any SCNShadable = s.onMaterial ? s.material ?? s.geometry : s.geometry; handler.run(stream, s.of, shadable, s.renderer); let d = whole(stream.bytes)
      if handler.often == .perFrame { written.frame[name] = d } else if handler.often == .perNode { written.node[name] = d }
      return d
    }
    let given = value(b.name, s); if let d = given as? Data { return whole(d) }
    if let t = b.bufferStructType {
      var out = Data(count: size); let isNode = b.name == "scn_node"
      for m in t.members {
        if isNode, let d = Self.node(m.name, s.node) { put(d, &out, m.offset) }
        else if let d = s.bound?.data(m.name, m.dataType, s) { put(d, &out, m.offset) }
        else if let list = columns(b.name + "." + m.name, s) { put(Self.bytes(list, m.dataType), &out, m.offset) }
      }
      return out
    }
    return whole(columns(b.name, s).map { Self.bytes($0, b.bufferDataType) } ?? Data())
  }
  private func put(_ d: Data, _ to: inout Data, _ at: Int) { let n = min(d.count, to.count - at); if n > 0 { to.replaceSubrange(at..<at + n, with: d.prefix(n)) } }
  private func columns(_ name: String, _ s: Scene) -> [SIMD4<Float>]? { s.material?.argument(name) ?? Modifiers.columns(s.geometry.value(forKey: name)) }

  static func node(_ name: String, _ n: NodeValues) -> Data? {
    func data<T>(_ v: T) -> Data { withUnsafeBytes(of: v) { Data($0) } }
    return switch name {
    case "modelTransform": data(n.model)
    case "inverseModelTransform": data(n.inverseModel)
    case "modelViewTransform": data(n.modelView)
    case "inverseModelViewTransform": data(n.inverseModelView)
    case "normalTransform": data(n.normal)
    case "modelViewProjectionTransform": data(n.all)
    case "inverseModelViewProjectionTransform": data(n.inverseAll)
    case "boundingBox": data(n.box)
    case "worldBoundingBox": data(n.worldBox)
    default: nil
    }
  }
  /// A value as the shader's type has it in memory
  static func bytes(_ c: [SIMD4<Float>], _ type: MTLDataType) -> Data {
    func floats(_ n: Int) -> Data { (0..<n).map { c[0][$0] }.withUnsafeBytes { Data($0) } }
    func list<T: FixedWidthInteger>(_ n: Int, _: T.Type) -> Data { (0..<n).map { T(clamping: Int(c[0][$0].isFinite ? c[0][$0] : 0)) }.withUnsafeBytes { Data($0) } }
    return switch type {
    case .float: floats(1)
    case .float2: floats(2)
    case .float3: floats(3)
    case .int: list(1, Int32.self)
    case .int2: list(2, Int32.self)
    case .int3: list(3, Int32.self)
    case .int4: list(4, Int32.self)
    case .uint: list(1, UInt32.self)
    case .uint2: list(2, UInt32.self)
    case .uint3: list(3, UInt32.self)
    case .uint4: list(4, UInt32.self)
    case .short: list(1, Int16.self)
    case .ushort: list(1, UInt16.self)
    case .bool: Data([c[0].x != 0 ? 1 : 0])
    default: c.withUnsafeBytes { Data($0) }
    }
  }
}
public typealias SCNBufferBindingBlock = (any SCNBufferStream, SCNNode, any SCNShadable, SCNRenderer) -> Void
extension SCNMaterial: SCNShadable {}
extension SCNGeometry: SCNShadable {}
