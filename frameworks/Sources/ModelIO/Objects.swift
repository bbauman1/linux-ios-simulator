import Foundation

// The tree of an asset, with its transforms.

public protocol MDLComponent: NSObjectProtocol {}
public protocol MDLObjectContainerComponent: MDLComponent {
  var objects: [MDLObject] { get }
  func add(_ object: MDLObject)
  func remove(_ object: MDLObject)
  var count: Int { get }
  subscript(_ i: Int) -> MDLObject { get }
}
open class MDLObjectContainer: NSObject, MDLObjectContainerComponent, @unchecked Sendable {
  open internal(set) var objects: [MDLObject] = []
  weak var owner: MDLObject?
  open func add(_ o: MDLObject) { objects.append(o); o.parent = owner }
  open func remove(_ o: MDLObject) { objects.removeAll { $0 === o }; if o.parent === owner { o.parent = nil } }
  open var count: Int { objects.count }
  open subscript(_ i: Int) -> MDLObject { objects[i] }
}
public protocol MDLNamed: NSObjectProtocol { var name: String { get set } }

open class MDLObject: NSObject, MDLNamed, @unchecked Sendable {
  open var name = ""
  open weak var parent: MDLObject?
  open var hidden = false, instance: MDLObject?
  open var transform: (any MDLTransformComponent)?
  open var children: any MDLObjectContainerComponent = MDLObjectContainer() { didSet { (children as? MDLObjectContainer)?.owner = self } }
  public override init() { super.init(); (children as! MDLObjectContainer).owner = self }
  var more: [String: any MDLComponent] = [:]
  open var components: [any MDLComponent] { [transform as (any MDLComponent)?, children].compactMap { $0 } + more.values }
  open func addChild(_ child: MDLObject) { children.add(child) }
  open var path: String { (parent?.path ?? "") + "/" + name }
  open func atPath(_ path: String) -> MDLObject? {
    var at: MDLObject? = self, parts = path.split(separator: "/")
    if path.hasPrefix("/") {  // from the top, as `path` gives it
      while let up = at?.parent as? MDLObject { at = up }
      guard let first = parts.first, at?.name == String(first) else { return nil }
      parts.removeFirst()
    }
    for part in parts { at = at?.children.objects.first { $0.name == part } }
    return at
  }
  open func enumerateChildObjects(of kind: AnyClass, root: MDLObject, using block: (MDLObject, UnsafeMutablePointer<ObjCBool>) -> Void, stopPointer stop: UnsafeMutablePointer<ObjCBool>) {
    for c in root.children.objects where !stop.pointee.boolValue {
      if c.isKind(of: kind) { block(c, stop) }
      if !stop.pointee.boolValue { enumerateChildObjects(of: kind, root: c, using: block, stopPointer: stop) }
    }
  }
  open func boundingBox(atTime time: TimeInterval) -> MDLAxisAlignedBoundingBox {
    var box = MDLAxisAlignedBoundingBox.none
    if let mesh = self as? MDLMesh, mesh.vertexCount > 0 { box.add(mesh.boundingBox, matrix_identity_float4x4) }
    for c in children.objects { box.add(c.boundingBox(atTime: time), c.transform?.localTransform(atTime: time) ?? matrix_identity_float4x4) }
    return box.isEmpty ? MDLAxisAlignedBoundingBox() : box
  }
}
public struct MDLAxisAlignedBoundingBox: Sendable {
  public var maxBounds = SIMD3<Float>(), minBounds = SIMD3<Float>()
  public init() {}
  public init(maxBounds: SIMD3<Float>, minBounds: SIMD3<Float>) { self.maxBounds = maxBounds; self.minBounds = minBounds }
  static var none: Self { Self(maxBounds: SIMD3(repeating: -.infinity), minBounds: SIMD3(repeating: .infinity)) }
  var isEmpty: Bool { minBounds.x > maxBounds.x }
  mutating func add(_ p: SIMD3<Float>) { maxBounds = simd_max(maxBounds, p); minBounds = simd_min(minBounds, p) }
  mutating func add(_ b: Self, _ m: simd_float4x4) {
    guard !b.isEmpty else { return }
    for i in 0..<8 { let p = m * SIMD4<Float>(i & 1 == 0 ? b.minBounds.x : b.maxBounds.x, i & 2 == 0 ? b.minBounds.y : b.maxBounds.y, i & 4 == 0 ? b.minBounds.z : b.maxBounds.z, 1); add(SIMD3(p.x, p.y, p.z)) }
  }
}

public protocol MDLTransformComponent: MDLComponent {
  var matrix: matrix_float4x4 { get set }
  var resetsTransform: Bool { get set }
  var minimumTime: TimeInterval { get }
  var maximumTime: TimeInterval { get }
  var keyTimes: [NSNumber] { get }
  func localTransform(atTime time: TimeInterval) -> matrix_float4x4  // optional at Apple
  func setLocalTransform(_ transform: matrix_float4x4, forTime time: TimeInterval)
  func setLocalTransform(_ transform: matrix_float4x4)
}
extension MDLTransformComponent {
  public func setLocalTransform(_ m: matrix_float4x4) { matrix = m }
  public func setLocalTransform(_ m: matrix_float4x4, forTime time: TimeInterval) { matrix = m }
  public func localTransform(atTime time: TimeInterval) -> matrix_float4x4 { matrix }
  public static func globalTransform(with object: MDLObject, atTime time: TimeInterval) -> matrix_float4x4 {
    let own = object.transform?.localTransform(atTime: time) ?? matrix_identity_float4x4
    guard object.transform?.resetsTransform != true, let p = object.parent else { return own }
    return globalTransform(with: p, atTime: time) * own
  }
}
/// Keeps values for points in time and goes straight between them
open class MDLTransform: NSObject, MDLTransformComponent, NSCopying, @unchecked Sendable {
  private struct Track {
    var keys: [(time: TimeInterval, value: SIMD3<Float>)]
    init(_ v: SIMD3<Float>) { keys = [(0, v)] }
    mutating func set(_ v: SIMD3<Float>, _ t: TimeInterval) { if let i = keys.firstIndex(where: { $0.time >= t }) { if keys[i].time == t { keys[i].value = v } else { keys.insert((t, v), at: i) } } else { keys.append((t, v)) } }
    func at(_ t: TimeInterval) -> SIMD3<Float> {
      guard let after = keys.firstIndex(where: { $0.time >= t }) else { return keys.last!.value }
      if after == 0 { return keys[0].value }
      let a = keys[after - 1], b = keys[after]; return a.value + (b.value - a.value) * Float((t - a.time) / (b.time - a.time))
    }
  }
  private var t = Track(.zero), r = Track(.zero), s = Track(.one), h = Track(.zero)
  open var resetsTransform = false
  public override init() {}
  public convenience init(identity: ()) { self.init() }
  public convenience init(matrix: matrix_float4x4) { self.init(); self.matrix = matrix }
  public convenience init(matrix: matrix_float4x4, resetsTransform: Bool) { self.init(matrix: matrix); self.resetsTransform = resetsTransform }
  public convenience init(transformComponent c: any MDLTransformComponent) { self.init(matrix: c.matrix, resetsTransform: c.resetsTransform); if let o = c as? MDLTransform { (t, r, s, h) = (o.t, o.r, o.s, o.h) } }
  public convenience init(transformComponent c: any MDLTransformComponent, resetsTransform: Bool) { self.init(transformComponent: c); self.resetsTransform = resetsTransform }
  open func copy(with zone: NSZone? = nil) -> Any { MDLTransform(transformComponent: self) }
  open func setIdentity() { t = Track(.zero); r = Track(.zero); s = Track(.one); h = Track(.zero) }
  open var translation: SIMD3<Float> { get { t.at(0) } set { t.set(newValue, 0) } }
  /// Angles in radians, turned around x first, then y, then z
  open var rotation: SIMD3<Float> { get { r.at(0) } set { r.set(newValue, 0) } }
  open var scale: SIMD3<Float> { get { s.at(0) } set { s.set(newValue, 0) } }
  open var shear: SIMD3<Float> { get { h.at(0) } set { h.set(newValue, 0) } }
  open func translation(atTime time: TimeInterval) -> SIMD3<Float> { t.at(time) }
  open func rotation(atTime time: TimeInterval) -> SIMD3<Float> { r.at(time) }
  open func scale(atTime time: TimeInterval) -> SIMD3<Float> { s.at(time) }
  open func shear(atTime time: TimeInterval) -> SIMD3<Float> { h.at(time) }
  open func setTranslation(_ v: SIMD3<Float>, forTime time: TimeInterval) { t.set(v, time) }
  open func setRotation(_ v: SIMD3<Float>, forTime time: TimeInterval) { r.set(v, time) }
  open func setScale(_ v: SIMD3<Float>, forTime time: TimeInterval) { s.set(v, time) }
  open func setShear(_ v: SIMD3<Float>, forTime time: TimeInterval) { h.set(v, time) }
  private var times: [TimeInterval] { Array(Set([t, r, s, h].flatMap { $0.keys.map(\.time) })).sorted() }
  open var minimumTime: TimeInterval { times.first ?? 0 }
  open var maximumTime: TimeInterval { times.last ?? 0 }
  open var keyTimes: [NSNumber] { times.map { NSNumber(value: $0) } }
  open func rotationMatrix(atTime time: TimeInterval) -> matrix_float4x4 {
    let a = r.at(time)
    return simd_float4x4(simd_quatf(angle: a.z, axis: [0, 0, 1]) * simd_quatf(angle: a.y, axis: [0, 1, 0]) * simd_quatf(angle: a.x, axis: [1, 0, 0]))
  }
  open func localTransform(atTime time: TimeInterval) -> matrix_float4x4 {
    let k = s.at(time), c = h.at(time)
    var m = rotationMatrix(atTime: time) * simd_float4x4([1, 0, 0, 0], [c.x, 1, 0, 0], [c.y, c.z, 1, 0], [0, 0, 0, 1]) * simd_float4x4(diagonal: SIMD4(k, 1))
    m.columns.3 = SIMD4(t.at(time), 1)
    return m
  }
  open var matrix: matrix_float4x4 { get { localTransform(atTime: 0) } set { setMatrix(newValue, forTime: 0) } }
  open func setLocalTransform(_ m: matrix_float4x4) { setIdentity(); matrix = m }
  open func setLocalTransform(_ m: matrix_float4x4, forTime time: TimeInterval) { setMatrix(m, forTime: time) }
  open func setMatrix(_ m: matrix_float4x4, forTime time: TimeInterval) {
    func v(_ c: SIMD4<Float>) -> SIMD3<Float> { SIMD3(c.x, c.y, c.z) }
    var x = v(m.columns.0), y = v(m.columns.1), z = v(m.columns.2), k = SIMD3<Float>(), c = SIMD3<Float>()
    k.x = simd_length(x); if k.x > 0 { x /= k.x }
    c.x = simd_dot(x, y); y -= x * c.x; k.y = simd_length(y); if k.y > 0 { y /= k.y; c.x /= k.y }
    c.y = simd_dot(x, z); z -= x * c.y; c.z = simd_dot(y, z); z -= y * c.z; k.z = simd_length(z); if k.z > 0 { z /= k.z; c.y /= k.z; c.z /= k.z }
    if simd_dot(simd_cross(x, y), z) < 0 { x = -x; k.x = -k.x; c.x = -c.x; c.y = -c.y }
    t.set(v(m.columns.3), time); s.set(k, time); h.set(c, time)
    let flat = abs(x.z) > 0.99999
    r.set(flat ? SIMD3(atan2(-z.y, y.y), -asin(max(-1, min(1, x.z))), 0) : SIMD3(atan2(y.z, z.z), -asin(x.z), atan2(x.y, x.x)), time)
  }
}
