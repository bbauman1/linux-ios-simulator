@_exported import Foundation
import AVFoundation
@_exported import simd
import ModelIO

// What stands in the scene: sources, listeners, things in between, their shapes and what they are made of.

/// Guards everything here. The mixer's thread takes it for each block of sound.
let guarded = NSRecursiveLock()

open class PHASEObject: NSObject, NSCopying, @unchecked Sendable {
  public internal(set) weak var engine: PHASEEngine?
  private var below: [PHASEObject] = [], place = matrix_identity_float4x4
  open internal(set) weak var parent: PHASEObject?
  open var children: [PHASEObject] { guarded.withLock { below } }
  open class var forward: simd_float3 { simd_float3(0, 0, -1) }
  open class var right: simd_float3 { simd_float3(1, 0, 0) }
  open class var up: simd_float3 { simd_float3(0, 1, 0) }
  public init(engine: PHASEEngine) { self.engine = engine }
  init(root engine: PHASEEngine) { self.engine = engine }
  open var transform: simd_float4x4 {
    get { guarded.withLock { place } }
    set { guarded.withLock { place = newValue } }
  }
  open var worldTransform: simd_float4x4 {
    get { guarded.withLock { parent.map { $0.worldTransform * place } ?? place } }
    set { guarded.withLock { place = parent.map { $0.worldTransform.inverse * newValue } ?? newValue } }
  }
  open func addChild(_ child: PHASEObject) throws {
    try guarded.withLock {
      if child.parent === self { return }
      var above: PHASEObject? = self; while let one = above { if one === child { throw PHASEError(.invalidObject) }; above = one.parent }
      guard child.parent == nil, child !== child.engine?.rootObject else { throw PHASEError(.invalidObject) }
      below.append(child); child.parent = self
    }
  }
  open func removeChild(_ child: PHASEObject) { guarded.withLock { if child.parent === self { child.parent = nil; below.removeAll { $0 === child } } } }
  open func removeChildren() { guarded.withLock { below.forEach { $0.parent = nil }; below = [] } }
  /// The same object on its own, without a parent or children.
  open func copy(with zone: NSZone? = nil) -> Any { let new = made(); new.transform = transform; return new }
  func made() -> PHASEObject { PHASEObject(engine: engine!) }
  /// This object and everything below it
  func visit(_ look: (PHASEObject) -> Void) { look(self); below.forEach { $0.visit(look) } }
}
private func part(_ value: Double) -> Double { value.isNaN ? 0 : max(0, min(1, value)) }
open class PHASESource: PHASEObject, @unchecked Sendable {
  private var loud = 1.0
  open var gain: Double { get { guarded.withLock { loud } } set { guarded.withLock { loud = part(newValue) } } }
  open private(set) var shapes: [PHASEShape] = []
  public override init(engine: PHASEEngine) { super.init(engine: engine) }
  public init(engine: PHASEEngine, shapes: [PHASEShape]) { self.shapes = shapes; super.init(engine: engine) }
  override func made() -> PHASEObject { let new = PHASESource(engine: engine!, shapes: shapes); new.gain = gain; return new }
}
open class PHASEListener: PHASEObject, @unchecked Sendable {
  private var loud = 1.0
  open var gain: Double { get { guarded.withLock { loud } } set { guarded.withLock { loud = part(newValue) } } }
  /// Kept. There are no headphones here whose movements could be followed.
  open var automaticHeadTrackingFlags: PHASEAutomaticHeadTrackingFlags = []
  override func made() -> PHASEObject { let new = PHASEListener(engine: engine!); new.gain = gain; new.automaticHeadTrackingFlags = automaticHeadTrackingFlags; return new }
}
open class PHASEOccluder: PHASEObject, @unchecked Sendable {
  open private(set) var shapes: [PHASEShape]
  public init(engine: PHASEEngine, shapes: [PHASEShape]) { self.shapes = shapes; super.init(engine: engine) }
  override func made() -> PHASEObject { PHASEOccluder(engine: engine!, shapes: shapes) }
}

open class PHASEShape: NSObject, NSCopying, @unchecked Sendable {
  open class Element: NSObject, @unchecked Sendable {
    open var material: PHASEMaterial?
    let triangles: [(SIMD3<Float>, SIMD3<Float>, SIMD3<Float>)]
    init(_ triangles: [(SIMD3<Float>, SIMD3<Float>, SIMD3<Float>)]) { self.triangles = triangles }
  }
  open private(set) var elements: [Element]
  /// The corners of the box around it
  let low: SIMD3<Float>, high: SIMD3<Float>
  private init(_ elements: [Element], _ low: SIMD3<Float>, _ high: SIMD3<Float>) { self.elements = elements; self.low = low; self.high = high }
  public init(engine: PHASEEngine, mesh: MDLMesh) {
    let box = mesh.boundingBox; (low, high) = (box.minBounds, box.maxBounds)
    let points: [SIMD3<Float>] = mesh.vertexAttributeData(forAttributeNamed: MDLVertexAttributePosition, as: .float3).map { (data: MDLVertexAttributeData) -> [SIMD3<Float>] in
      (0..<mesh.vertexCount).map { i in let p = data.dataStart + i * data.stride; return SIMD3(p.loadUnaligned(as: Float.self), p.loadUnaligned(fromByteOffset: 4, as: Float.self), p.loadUnaligned(fromByteOffset: 8, as: Float.self)) }
    } ?? []
    let parts: [MDLSubmesh] = (mesh.submeshes ?? []).compactMap { $0 as? MDLSubmesh }
    elements = parts.map { part in
      let buffer = part.indexBuffer(asIndexType: .uInt32), map = buffer.map()
      let numbers: [SIMD3<Float>?] = (0..<part.indexCount).map { Int(map.bytes.loadUnaligned(fromByteOffset: $0 * 4, as: UInt32.self)) }.map { $0 < points.count ? points[$0] : nil }
      let strip = part.geometryType == .triangleStrips, step = strip ? 1 : 3
      guard strip || part.geometryType == .triangles, numbers.count >= 3 else { return Element([]) }
      return Element(stride(from: 0, through: numbers.count - 3, by: step).compactMap { i -> (SIMD3<Float>, SIMD3<Float>, SIMD3<Float>)? in
        guard let a = numbers[i], let b = numbers[i + 1], let c = numbers[i + 2] else { return nil }; return (a, b, c)
      })
    }
  }
  /// One material for each part of the mesh. What is left over gets the last one.
  public convenience init(engine: PHASEEngine, mesh: MDLMesh, materials: [PHASEMaterial]) {
    self.init(engine: engine, mesh: mesh); for (i, element) in elements.enumerated() { element.material = i < materials.count ? materials[i] : materials.last }
  }
  open func copy(with zone: NSZone? = nil) -> Any { PHASEShape(elements.map { let new = Element($0.triangles); new.material = $0.material; return new }, low, high) }
  /// What gets through on the way between two points, in low, middle and high tones. Nil if it isn't in the way.
  func passes(_ from: SIMD3<Float>, _ to: SIMD3<Float>) -> SIMD3<Float>? {
    let way = to - from; var near: Float = 0, far: Float = 1
    for i in 0..<3 {
      if abs(way[i]) < 1e-9 { if from[i] < low[i] || from[i] > high[i] { return nil }; continue }
      let a = (low[i] - from[i]) / way[i], b = (high[i] - from[i]) / way[i]; near = max(near, min(a, b)); far = min(far, max(a, b))
    }
    guard near <= far + 1e-6 else { return nil }
    var left: SIMD3<Float>?
    for element in elements where element.triangles.contains(where: { Self.hits($0, from, way) }) {
      let through = element.material?.through ?? PHASEMaterial.usual; left = left.map { simd_min($0, through) } ?? through
    }
    return left
  }
  private static func hits(_ t: (SIMD3<Float>, SIMD3<Float>, SIMD3<Float>), _ from: SIMD3<Float>, _ way: SIMD3<Float>) -> Bool {
    let a = t.1 - t.0, b = t.2 - t.0, p = simd_cross(way, b), d = simd_dot(a, p); guard abs(d) > 1e-12 else { return false }
    let s = from - t.0, u = simd_dot(s, p) / d; guard u >= 0, u <= 1 else { return false }
    let q = simd_cross(s, a), v = simd_dot(way, q) / d; guard v >= 0, u + v <= 1 else { return false }
    let at = simd_dot(b, q) / d; return at > 0 && at < 1
  }
}
open class PHASEMaterial: NSObject, @unchecked Sendable {
  let through: SIMD3<Float>
  /// How much of low, middle and high tones gets past a wall of it. Apple doesn't say its numbers; heavier is quieter here.
  static let usual = SIMD3<Float>(0.25, 0.1, 0.04)
  public init(engine: PHASEEngine, preset: PHASEMaterialPreset) {
    through = switch preset {
    case .cardboard: SIMD3(0.8, 0.55, 0.3); case .glass: SIMD3(0.45, 0.25, 0.15); case .drywall: SIMD3(0.45, 0.2, 0.08)
    case .wood: SIMD3(0.4, 0.2, 0.08); case .brick: SIMD3(0.2, 0.08, 0.03); case .concrete: SIMD3(0.15, 0.05, 0.02)
    }
  }
}
open class PHASEMedium: NSObject, @unchecked Sendable { public init(engine: PHASEEngine, preset: PHASEMedium.Preset) {} }
