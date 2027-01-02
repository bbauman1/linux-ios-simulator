import Foundation
import simd
@_implementationOnly import CBullet

// Bodies, contacts, joints, vehicles and fields. Bullet does the counting.

public enum SCNPhysicsBodyType: Int, Sendable { case `static`, dynamic, kinematic }
public struct SCNPhysicsCollisionCategory: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let `default` = Self(rawValue: 1), `static` = Self(rawValue: 2), all = Self(rawValue: .max)
}

private func floats(_ v: SIMD3<Float>) -> [Float] { [v.x, v.y, v.z] }
private func floats(_ m: simd_float4x4) -> [Float] { [m.columns.0, m.columns.1, m.columns.2, m.columns.3].flatMap { [$0.x, $0.y, $0.z, $0.w] } }
private func matrix(_ f: [Float]) -> simd_float4x4 { func c(_ i: Int) -> SIMD4<Float> { SIMD4(f[i], f[i + 1], f[i + 2], f[i + 3]) }; return simd_float4x4(columns: (c(0), c(4), c(8), c(12))) }
private func three(_ t: (Float, Float, Float)) -> SIMD3<Float> { SIMD3(t.0, t.1, t.2) }
/// Without the size: Bullet knows only places and turns.
private func stiff(_ m: simd_float4x4) -> simd_float4x4 { let p = m.parts; return simd_float4x4(position: p.position, p.turn, scale: .one) }

// MARK: Shapes

open class SCNPhysicsShape: NSObject, NSCopying {
  public struct Option: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let type = Self(rawValue: "SCNPhysicsShapeTypeKey"), keepAsCompound = Self(rawValue: "SCNPhysicsShapeKeepAsCompoundKey"), scale = Self(rawValue: "SCNPhysicsShapeScaleKey"), collisionMargin = Self(rawValue: "SCNPhysicsShapeCollisionMarginKey")
  }
  public struct ShapeType: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let boundingBox = Self(rawValue: "boundingBox"), convexHull = Self(rawValue: "convexHull"), concavePolyhedron = Self(rawValue: "concaveMesh")
  }
  public let sourceObject: Any, options: [Option: Any]?, transforms: [NSValue]?
  private let build: (Bool) -> OpaquePointer?
  private init(source: Any, options: [Option: Any]?, transforms: [NSValue]? = nil, _ build: @escaping (Bool) -> OpaquePointer?) { (sourceObject, self.options, self.transforms, self.build) = (source, options, transforms, build); super.init() }
  public convenience init(geometry: SCNGeometry, options: [Option: Any]? = nil) {
    self.init(source: geometry, options: options) { _ in let all = bulletCompound(); SCNPhysicsShape.add(geometry, .same, options, all); return all }
  }
  public convenience init(node: SCNNode, options: [Option: Any]? = nil) {
    self.init(source: node, options: options) { _ in
      let all = bulletCompound(), apart = (options?[.keepAsCompound] as? NSNumber)?.boolValue ?? options?[.keepAsCompound] as? Bool ?? true; var points: [SIMD3<Float>] = []
      func visit(_ n: SCNNode, _ m: simd_float4x4) {
        if let g = n.geometry { if apart { SCNPhysicsShape.add(g, m, options, all) } else { points += g.mesh.points.map(m.point) } }
        for c in n.childNodes { visit(c, m * c.local(c.pose)) }
      }
      visit(node, node.simdPivot.inverse)
      if !points.isEmpty { SCNPhysicsShape.hull(points, SCNPhysicsShape.scale(options), all) }
      return all
    }
  }
  public convenience init(shapes: [SCNPhysicsShape], transforms: [NSValue]?) {
    self.init(source: shapes, options: nil, transforms: transforms) { concave in
      let all = bulletCompound()
      for (i, s) in shapes.enumerated() { if let part = s.made(concave) { bulletCompoundAdd(all, part, floats(transforms.flatMap { i < $0.count ? simd_float4x4($0[i].scnMatrix4Value) : nil } ?? .same)); bulletShapeFree(part) } }
      return all
    }
  }
  open func copy(with zone: NSZone? = nil) -> Any { self }
  func made(_ concave: Bool) -> OpaquePointer? { build(concave) }

  private static func scale(_ options: [Option: Any]?) -> SIMD3<Float> {
    switch options?[.scale] { case let v as NSValue where !(v is NSNumber): SIMD3(v.scnVector3Value); case let v as SCNVector3: SIMD3(v); case let n as NSNumber: SIMD3(repeating: n.floatValue); default: .one }
  }
  private static func hull(_ points: [SIMD3<Float>], _ scale: SIMD3<Float>, _ all: OpaquePointer) {
    var seen = Set<SIMD3<Float>>(); let flat = points.filter { seen.insert($0).inserted }.flatMap { floats($0 * scale) }; guard !flat.isEmpty else { return }
    let part = bulletHull(flat, Int32(flat.count / 3)); bulletCompoundAdd(all, part, floats(simd_float4x4.same)); bulletShapeFree(part)
  }
  private static func add(_ g: SCNGeometry, _ place: simd_float4x4, _ options: [Option: Any]?, _ all: OpaquePointer) {
    let parts = place.parts, s = scale(options) * parts.scale, kind = options?[.type] as? ShapeType ?? (options?[.type] as? String ?? (options?[.type] as? NSString).map { "\($0)" }).map(ShapeType.init(rawValue:)) ?? .convexHull
    func put(_ shape: OpaquePointer, _ middle: SIMD3<Float> = .zero) { bulletCompoundAdd(all, shape, floats(simd_float4x4(position: parts.position * scale(options) + parts.turn.act(middle * s), parts.turn, scale: .one))); bulletShapeFree(shape) }
    let even = s.x == s.y && s.y == s.z, around = s.x == s.z
    if g is SCNFloor { return put(bulletGround()) }
    if kind == .concavePolyhedron {
      let mesh = g.mesh, faces = mesh.parts.filter { $0.type != .line && $0.type != .point }.flatMap(\.faces); guard !faces.isEmpty else { return }
      return put(bulletMesh(mesh.points.flatMap { floats($0 * s) }, Int32(mesh.points.count), faces, Int32(faces.count)))
    }
    if kind == .convexHull {
      switch g {
      case let b as SCNBox: return put(bulletBox(Float(b.width) * s.x, Float(b.height) * s.y, Float(b.length) * s.z))
      case let b as SCNSphere where even: return put(bulletSphere(Float(b.radius) * s.x))
      case let b as SCNCylinder where around: return put(bulletCylinder(Float(b.radius) * s.x, Float(b.height) * s.y))
      case let b as SCNCapsule where even: return put(bulletCapsule(Float(b.capRadius) * s.x, Float(b.height) * s.x))
      case let b as SCNCone where around && b.topRadius == 0: return put(bulletCone(Float(b.bottomRadius) * s.x, Float(b.height) * s.y))
      default: break
      }
    }
    let box = g.mesh.box, size = box.max - box.min; if g.mesh.points.isEmpty { return }
    if kind == .boundingBox || size.min() * s.min() < 1e-4 { let least = max(size.max() / 1000, 1e-3); return put(bulletBox(max(size.x, least) * s.x, max(size.y, least) * s.y, max(size.z, least) * s.z), (box.min + box.max) / 2) }
    var seen = Set<SIMD3<Float>>(); let flat = g.mesh.points.filter { seen.insert($0).inserted }.flatMap { floats($0 * s) }; put(bulletHull(flat, Int32(flat.count / 3)))
  }
}

// MARK: Bodies

open class SCNPhysicsBody: NSObject, NSCopying {
  /// Nobody walks through a scene for bodies before there is one.
  nonisolated(unsafe) static var exist = false
  open class func `static`() -> Self { make(.static) }
  open class func dynamic() -> Self { make(.dynamic) }
  open class func kinematic() -> Self { make(.kinematic) }
  private class func make(_ t: SCNPhysicsBodyType) -> Self { SCNPhysicsBody(type: t, shape: nil) as! Self }
  public init(type: SCNPhysicsBodyType, shape: SCNPhysicsShape?) {
    (self.type, physicsShape, mass, categoryBitMask) = (type, shape, type == .dynamic ? 1 : 0, type == .static ? 2 : 1); super.init(); SCNPhysicsBody.exist = true
  }
  open var type: SCNPhysicsBodyType { didSet { if type == .dynamic, mass == 0 { mass = 1 }; stale = true } }
  open var physicsShape: SCNPhysicsShape? { didSet { free() } }
  open var mass: CGFloat { didSet { stale = true } }
  open var momentOfInertia = SCNVector3Zero { didSet { usesDefaultMomentOfInertia = false; stale = true } }
  open var usesDefaultMomentOfInertia = true { didSet { stale = true } }
  open var charge: CGFloat = 0
  open var friction: CGFloat = 0.5 { didSet { stale = true } }
  open var restitution: CGFloat = 0.5 { didSet { stale = true } }
  open var rollingFriction: CGFloat = 0 { didSet { stale = true } }
  open var damping: CGFloat = 0.1 { didSet { stale = true } }
  open var angularDamping: CGFloat = 0.1 { didSet { stale = true } }
  open var velocityFactor = SCNVector3(1, 1, 1) { didSet { stale = true } }
  open var angularVelocityFactor = SCNVector3(1, 1, 1) { didSet { stale = true } }
  open var categoryBitMask: Int { didSet { stale = true } }
  open var collisionBitMask = -1 { didSet { stale = true } }
  open var contactTestBitMask = 0 { didSet { stale = true } }
  open var isAffectedByGravity = true { didSet { stale = true } }
  open var allowsResting = true { didSet { stale = true } }
  open var continuousCollisionDetectionThreshold: CGFloat = 0 { didSet { stale = true } }
  open var centerOfMassOffset = SCNVector3Zero
  open var linearRestingThreshold: CGFloat = 0.1, angularRestingThreshold: CGFloat = 0.1

  private var straight = SIMD3<Float>.zero, turning = SIMD3<Float>.zero
  private func speeds() { guard let handle else { return }; var a = [Float](repeating: 0, count: 3), b = a; bulletBodyVelocity(handle, &a, &b); (straight, turning) = (SIMD3(a[0], a[1], a[2]), SIMD3(b[0], b[1], b[2])) }
  open var velocity: SCNVector3 {
    get { speeds(); return SCNVector3(straight) }
    set { straight = SIMD3(newValue); if let handle { bulletBodySetVelocity(handle, floats(straight), nil) } }
  }
  /// An axis, and how fast the body turns around it.
  open var angularVelocity: SCNVector4 {
    get { speeds(); let l = simd_length(turning); return l > 0 ? SCNVector4(turning.x / l, turning.y / l, turning.z / l, l) : SCNVector4Zero }
    set { let axis = SIMD3(newValue.x, newValue.y, newValue.z), l = simd_length(axis); turning = l > 0 ? axis / l * newValue.w : .zero; if let handle { bulletBodySetVelocity(handle, nil, floats(turning)) } }
  }
  open var isResting: Bool { type == .dynamic && handle.map { bulletBodyRests($0) } ?? false }
  open func setResting(_ resting: Bool) { if let handle { bulletBodyRest(handle, resting) } }

  // What comes before the first step is kept until there is something to push.
  private var waiting: [(OpaquePointer) -> Void] = []
  private func push(_ work: @escaping (OpaquePointer) -> Void) { guard type == .dynamic else { return }; if let handle, !stale { work(handle) } else { waiting.append(work) }; Changes.note() }
  open func applyForce(_ direction: SCNVector3, asImpulse impulse: Bool) { push { bulletBodyPush($0, floats(SIMD3(direction)), nil, impulse) } }
  open func applyForce(_ direction: SCNVector3, at position: SCNVector3, asImpulse impulse: Bool) { push { bulletBodyPush($0, floats(SIMD3(direction)), floats(SIMD3(position)), impulse) } }
  open func applyTorque(_ torque: SCNVector4, asImpulse impulse: Bool) { let t = SIMD3(torque.x, torque.y, torque.z) * torque.w; push { bulletBodyTwist($0, floats(t), impulse) } }
  open func clearAllForces() { waiting = []; if let handle { bulletBodyClear(handle) } }
  /// Moves the body to where its node is.
  open func resetTransform() { owner?.simulated = nil; moved = true; Changes.note() }

  open func copy(with zone: NSZone? = nil) -> Any {
    let c = SCNPhysicsBody(type: type, shape: physicsShape)
    (c.mass, c.charge, c.friction, c.restitution, c.rollingFriction, c.damping, c.angularDamping, c.velocityFactor, c.angularVelocityFactor) = (mass, charge, friction, restitution, rollingFriction, damping, angularDamping, velocityFactor, angularVelocityFactor)
    (c.categoryBitMask, c.collisionBitMask, c.contactTestBitMask, c.isAffectedByGravity, c.allowsResting, c.continuousCollisionDetectionThreshold, c.velocity, c.angularVelocity) = (categoryBitMask, collisionBitMask, contactTestBitMask, isAffectedByGravity, allowsResting, continuousCollisionDetectionThreshold, velocity, angularVelocity)
    if !usesDefaultMomentOfInertia { c.momentOfInertia = momentOfInertia }
    return c
  }

  // MARK: In Bullet

  weak var owner: SCNNode? { didSet { if owner !== oldValue { free() } } }
  fileprivate(set) var handle: OpaquePointer?
  fileprivate weak var world: SCNPhysicsWorld?
  fileprivate var above = simd_float4x4.same, placed = simd_float4x4.same, moved = false, round = 0
  private var stale = true
  private func free() { speeds(); if let handle { world?.forget(handle); bulletBodyFree(handle) }; handle = nil; stale = true }
  deinit { if let handle { world?.forget(handle); bulletBodyFree(handle) } }

  /// Before a step. `m` is where the node is.
  fileprivate func ready(_ node: SCNNode, _ m: simd_float4x4, in new: SCNPhysicsWorld) {
    if world !== new { free(); world = new }
    if handle == nil {
      // A shape made here is as large as the node looks. One from the app keeps its own size.
      let size = m.parts.scale, options: [SCNPhysicsShape.Option: Any] = [.scale: SCNVector3(size)]
      let concave = type != .dynamic, fallback = physicsShape ?? node.geometry.map { SCNPhysicsShape(geometry: $0, options: options) } ?? SCNPhysicsShape(node: node, options: options)
      guard let shape = fallback.made(concave) else { return }
      // The geometry lies away from the node's own place when the node has a pivot.
      let turned = bulletCompound(), aside: simd_float4x4 = if fallback.sourceObject is SCNGeometry { { p in simd_float4x4(position: p.position * size, p.turn, scale: .one) }(node.simdPivot.inverse.parts) } else { .same }; bulletCompoundAdd(turned, shape, floats(aside)); bulletShapeFree(shape)
      let made = bulletBody(turned, floats(stiff(m))); bulletShapeFree(turned)
      handle = made; placed = m; stale = true; moved = true; new.keep(self, made)
    }
    guard let handle else { return }
    if stale {
      stale = false
      func t(_ v: SCNVector3) -> (Float, Float, Float) { (v.x, v.y, v.z) }
      var s = BulletBodySettings(kind: Int32(type.rawValue), mass: Float(mass), friction: Float(friction), restitution: Float(restitution), rolling: Float(rollingFriction), damping: Float(damping), angularDamping: Float(angularDamping), sweep: Float(continuousCollisionDetectionThreshold),
        inertia: t(momentOfInertia), factor: t(velocityFactor), angularFactor: t(angularVelocityFactor), ownInertia: !usesDefaultMomentOfInertia, gravity: isAffectedByGravity, rests: allowsResting, category: Int64(categoryBitMask), collides: Int64(collisionBitMask), tests: Int64(contactTestBitMask))
      bulletBodySet(handle, &s); bulletBodyAdd(new.handle, handle)
    }
    if type != .dynamic { if moved || m != placed { bulletBodyPlace(handle, floats(stiff(m)), moved || type == .static); placed = m } }
    else if moved { bulletBodyPlace(handle, floats(stiff(m)), true) }
    if moved { bulletBodySetVelocity(handle, floats(straight), floats(turning)) }
    moved = false
    for work in waiting { work(handle) }; waiting = []
  }
  fileprivate func leave() { free(); owner?.simulated = nil }
  fileprivate var place: simd_float4x4? { guard let handle else { return nil }; var m = [Float](repeating: 0, count: 16); bulletBodyWhere(handle, &m); return matrix(m) }
  /// The app moved the node while the body was moving it.
  func nodeMoved() { if type == .dynamic { speeds(); owner?.simulated = nil; moved = true } }
}

// MARK: The world

open class SCNPhysicsContact: NSObject {
  public let nodeA: SCNNode, nodeB: SCNNode, contactPoint: SCNVector3, contactNormal: SCNVector3, collisionImpulse: CGFloat, penetrationDistance: CGFloat, sweepTestFraction: CGFloat
  fileprivate init(_ a: SCNNode, _ b: SCNNode, _ c: BulletContact) {
    (nodeA, nodeB, contactPoint, contactNormal, collisionImpulse, penetrationDistance, sweepTestFraction) = (a, b, SCNVector3(three(c.point)), SCNVector3(three(c.normal)), CGFloat(c.impulse), CGFloat(c.depth), CGFloat(c.fraction)); super.init()
  }
}
public protocol SCNPhysicsContactDelegate: NSObjectProtocol {
  func physicsWorld(_ world: SCNPhysicsWorld, didBegin contact: SCNPhysicsContact)
  func physicsWorld(_ world: SCNPhysicsWorld, didUpdate contact: SCNPhysicsContact)
  func physicsWorld(_ world: SCNPhysicsWorld, didEnd contact: SCNPhysicsContact)
}
extension SCNPhysicsContactDelegate {
  public func physicsWorld(_ world: SCNPhysicsWorld, didBegin contact: SCNPhysicsContact) {}
  public func physicsWorld(_ world: SCNPhysicsWorld, didUpdate contact: SCNPhysicsContact) {}
  public func physicsWorld(_ world: SCNPhysicsWorld, didEnd contact: SCNPhysicsContact) {}
}

open class SCNPhysicsWorld: NSObject {
  public struct TestOption: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let backfaceCulling = Self(rawValue: "backfaceCulling"), searchMode = Self(rawValue: "results"), collisionBitMask = Self(rawValue: "collisionBitMask")
  }
  public struct TestSearchMode: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let any = Self(rawValue: "any"), closest = Self(rawValue: "closest"), all = Self(rawValue: "all")
  }
  open var gravity = SCNVector3(0, -9.8, 0) { didSet { bulletGravity(handle, gravity.x, gravity.y, gravity.z) } }
  open var speed: CGFloat = 1, timeStep: TimeInterval = 1 / 60
  open weak var contactDelegate: (any SCNPhysicsContactDelegate)?
  fileprivate let handle = bulletWorld()
  fileprivate weak var scene: SCNScene?
  private struct Weak { weak var body: SCNPhysicsBody? }
  private var bodies: [OpaquePointer: Weak] = [:], behaviors: [SCNPhysicsBehavior] = [], round = 0, time = 0.0
  private struct Pair: Hashable { let a: OpaquePointer, b: OpaquePointer; init(_ x: OpaquePointer, _ y: OpaquePointer) { (a, b) = Int(bitPattern: x) < Int(bitPattern: y) ? (x, y) : (y, x) } }
  private var touching: [Pair: SCNPhysicsContact] = [:]
  init(_ scene: SCNScene) { self.scene = scene; super.init() }
  deinit { for b in behaviors { b.end() }; for w in bodies.values { w.body?.handle.map { bulletBodyFree($0) }; w.body?.handle = nil }; bulletWorldFree(handle) }

  fileprivate func keep(_ body: SCNPhysicsBody, _ h: OpaquePointer) { bodies[h] = Weak(body: body) }
  fileprivate func forget(_ h: OpaquePointer) { bodies[h] = nil; for b in behaviors where b.uses(h) { b.end() } }
  private func node(_ h: OpaquePointer?) -> SCNNode? { h.flatMap { bodies[$0]?.body?.owner } }
  private func contact(_ c: BulletContact) -> SCNPhysicsContact? { guard let a = node(c.a), let b = node(c.b) else { return nil }; return SCNPhysicsContact(a, b, c) }

  /// Brings Bullet up to date with the scene. Gives the fields in it.
  @discardableResult private func gather() -> [(SCNPhysicsField, simd_float4x4)] {
    guard let scene else { return [] }
    round += 1; let now = CACurrentMediaTime(); var fields: [(SCNPhysicsField, simd_float4x4)] = []
    func visit(_ n: SCNNode, _ up: simd_float4x4) {
      let whole = up * n.seen(at: now).matrix, plain = n.constraints?.isEmpty ?? true
      let m = plain ? whole : n.drawnWorld(at: now) * n.simdPivot
      if let body = n.physicsBody { body.above = up; body.round = round; body.ready(n, m, in: self) }
      if let f = n.physicsField, f.isActive { fields.append((f, m)) }
      if n.childNodes.isEmpty { return }
      let inside = m * n.simdPivot.inverse; for c in n.childNodes { visit(c, inside) }
    }
    visit(scene.rootNode, .same)
    for b in bodies.values { if let body = b.body, body.round != round { body.leave() } }
    for b in behaviors { b.ready(handle) }
    return fields
  }
  /// Returns whether something moves.
  func step(_ seconds: Double) -> Bool {
    guard SCNPhysicsBody.exist else { return false }
    let fields = gather(); guard !bodies.isEmpty else { return false }
    time += seconds; if !fields.isEmpty { pull(fields) }
    bulletStep(handle, Float(seconds * speed), Float(timeStep))
    var moving = false
    for b in bodies.values {
      guard let body = b.body, body.type == .dynamic, let n = body.owner else { continue }
      if !body.isResting { moving = true } else if n.simulated != nil { continue }
      if let m = body.place { let p = (body.above.inverse * m).parts; n.simulated = (p.position, p.turn) }
    }
    if moving { Changes.note() }
    var list = [BulletContact](repeating: BulletContact(), count: 1024); let count = Int(bulletContacts(handle, &list, 1024)); if count == 0, touching.isEmpty { return moving }
    let before = touching; touching = [:]; var news: [(Bool, SCNPhysicsContact)] = []
    for c in list.prefix(count) { if let one = contact(c), let a = c.a, let b = c.b { let p = Pair(a, b); touching[p] = one; news.append((before[p] == nil, one)) } }
    let gone = before.filter { touching[$0.key] == nil }
    if contactDelegate != nil { for (new, c) in news { if new { contactDelegate?.physicsWorld(self, didBegin: c) } else { contactDelegate?.physicsWorld(self, didUpdate: c) } }; for c in gone.values { contactDelegate?.physicsWorld(self, didEnd: c) } }
    return moving
  }
  private func pull(_ fields: [(SCNPhysicsField, simd_float4x4)]) {
    for b in bodies.values {
      guard let body = b.body, body.type == .dynamic, let h = body.handle, let place = body.place else { continue }
      let v = SIMD3<Float>(body.velocity); var sum = SIMD3<Float>.zero, only: SIMD3<Float>?
      for (f, m) in fields where f.categoryBitMask & body.categoryBitMask != 0 { if let force = f.force(mass: Float(body.mass), charge: Float(body.charge), at: place.columns.3.xyz, moving: v, from: m, time) { if f.isExclusive { only = force } else { sum += force } } }
      if let only { sum = only }
      if sum != .zero { bulletBodyPush(h, floats(sum), nil, false) }
    }
  }

  open func addBehavior(_ behavior: SCNPhysicsBehavior) { if !behaviors.contains(where: { $0 === behavior }) { behaviors.append(behavior); Changes.note() } }
  open func removeBehavior(_ behavior: SCNPhysicsBehavior) { behavior.end(); behaviors.removeAll { $0 === behavior } }
  open func removeAllBehaviors() { for b in behaviors { b.end() }; behaviors = [] }
  open var allBehaviors: [SCNPhysicsBehavior] { behaviors }
  open func updateCollisionPairs() { gather() }

  private func options(_ o: [TestOption: Any]?) -> (Int64, Bool) {
    let mode = o?[.searchMode] as? TestSearchMode ?? (o?[.searchMode] as? String).map(TestSearchMode.init(rawValue:))
    return (((o?[.collisionBitMask] as? NSNumber)?.int64Value ?? (o?[.collisionBitMask] as? Int).map(Int64.init)) ?? -1, mode == .all)
  }
  private func found(_ most: Int, _ ask: (UnsafeMutablePointer<BulletContact>, Int32) -> Int32) -> [BulletContact] {
    var list = [BulletContact](repeating: BulletContact(), count: most); let n = list.withUnsafeMutableBufferPointer { ask($0.baseAddress!, Int32(most)) }; return Array(list.prefix(Int(n)))
  }
  open func rayTestWithSegment(from a: SCNVector3, to b: SCNVector3, options o: [TestOption: Any]? = nil) -> [SCNHitTestResult] {
    gather(); let (mask, all) = options(o)
    return found(64) { bulletRay(handle, floats(SIMD3(a)), floats(SIMD3(b)), mask, all, $0, $1) }.compactMap { c in
      guard let n = node(c.a) else { return nil }
      let m = n.drawnWorld(at: CACurrentMediaTime()), back = m.inverse, p = three(c.point), normal = three(c.normal)
      return SCNHitTestResult(node: n, part: 0, face: 0, local: back.point(p), world: p, normal: simd_normalize(back.vector(normal)), worldNormal: normal, model: m, place: .zero)
    }
  }
  open func contactTest(with body: SCNPhysicsBody, options o: [TestOption: Any]? = nil) -> [SCNPhysicsContact] {
    gather(); guard let h = body.handle else { return [] }
    return found(256) { bulletTouch(handle, h, nil, options(o).0, $0, $1) }.compactMap(contact)
  }
  open func contactTestBetween(_ a: SCNPhysicsBody, _ b: SCNPhysicsBody, options o: [TestOption: Any]? = nil) -> [SCNPhysicsContact] {
    gather(); guard let x = a.handle, let y = b.handle else { return [] }
    return found(16) { bulletTouch(handle, x, y, options(o).0, $0, $1) }.compactMap(contact)
  }
  open func convexSweepTest(with shape: SCNPhysicsShape, from: SCNMatrix4, to: SCNMatrix4, options o: [TestOption: Any]? = nil) -> [SCNPhysicsContact] {
    gather(); guard let s = shape.made(false) else { return [] }; defer { bulletShapeFree(s) }
    return found(64) { bulletSweep(handle, s, floats(simd_float4x4(from)), floats(simd_float4x4(to)), options(o).0, $0, $1) }.compactMap { c in node(c.a).map { SCNPhysicsContact($0, $0, c) } }
  }
}

// MARK: Joints and vehicles

open class SCNPhysicsBehavior: NSObject {
  fileprivate var joint: OpaquePointer?, stale = true
  fileprivate var bodies: [SCNPhysicsBody] { [] }
  fileprivate func make() -> OpaquePointer? { nil }
  fileprivate func adjust(_ joint: OpaquePointer) {}
  fileprivate func uses(_ h: OpaquePointer) -> Bool { bodies.contains { $0.handle == h } }
  fileprivate func ready(_ world: OpaquePointer) {
    if joint == nil { guard bodies.allSatisfy({ $0.handle != nil }), let made = make() else { return }; joint = made; adjust(made); bulletJointAdd(world, made); stale = false }
    else if stale, let joint { adjust(joint); stale = false }
  }
  fileprivate func end() { if let joint { bulletJointFree(joint) }; joint = nil }
  deinit { if let joint { bulletJointFree(joint) } }
  fileprivate func again() { end(); Changes.note() }
}
open class SCNPhysicsHingeJoint: SCNPhysicsBehavior {
  public let bodyA: SCNPhysicsBody, bodyB: SCNPhysicsBody?
  open var axisA: SCNVector3 { didSet { again() } }
  open var axisB: SCNVector3 { didSet { again() } }
  open var anchorA: SCNVector3 { didSet { again() } }
  open var anchorB: SCNVector3 { didSet { again() } }
  public init(bodyA: SCNPhysicsBody, axisA: SCNVector3, anchorA: SCNVector3, bodyB: SCNPhysicsBody, axisB: SCNVector3, anchorB: SCNVector3) { (self.bodyA, self.axisA, self.anchorA, self.bodyB, self.axisB, self.anchorB) = (bodyA, axisA, anchorA, bodyB, axisB, anchorB) }
  public init(body: SCNPhysicsBody, axis: SCNVector3, anchor: SCNVector3) { (bodyA, axisA, anchorA, bodyB, axisB, anchorB) = (body, axis, anchor, nil, axis, anchor) }
  fileprivate override var bodies: [SCNPhysicsBody] { [bodyA, bodyB].compactMap { $0 } }
  fileprivate override func make() -> OpaquePointer? { bulletHinge(bodyA.handle!, floats(SIMD3(axisA)), floats(SIMD3(anchorA)), bodyB?.handle, floats(SIMD3(axisB)), floats(SIMD3(anchorB))) }
}
open class SCNPhysicsBallSocketJoint: SCNPhysicsBehavior {
  public let bodyA: SCNPhysicsBody, bodyB: SCNPhysicsBody?
  open var anchorA: SCNVector3 { didSet { again() } }
  open var anchorB: SCNVector3 { didSet { again() } }
  public init(bodyA: SCNPhysicsBody, anchorA: SCNVector3, bodyB: SCNPhysicsBody, anchorB: SCNVector3) { (self.bodyA, self.anchorA, self.bodyB, self.anchorB) = (bodyA, anchorA, bodyB, anchorB) }
  public init(body: SCNPhysicsBody, anchor: SCNVector3) { (bodyA, anchorA, bodyB, anchorB) = (body, anchor, nil, anchor) }
  fileprivate override var bodies: [SCNPhysicsBody] { [bodyA, bodyB].compactMap { $0 } }
  fileprivate override func make() -> OpaquePointer? { bulletBall(bodyA.handle!, floats(SIMD3(anchorA)), bodyB?.handle, floats(SIMD3(anchorB))) }
}
open class SCNPhysicsSliderJoint: SCNPhysicsBehavior {
  public let bodyA: SCNPhysicsBody, bodyB: SCNPhysicsBody?
  open var axisA: SCNVector3 { didSet { again() } }
  open var axisB: SCNVector3 { didSet { again() } }
  open var anchorA: SCNVector3 { didSet { again() } }
  open var anchorB: SCNVector3 { didSet { again() } }
  open var minimumLinearLimit: CGFloat = 0 { didSet { stale = true } }
  open var maximumLinearLimit: CGFloat = 0 { didSet { stale = true } }
  open var minimumAngularLimit: CGFloat = 0 { didSet { stale = true } }
  open var maximumAngularLimit: CGFloat = 0 { didSet { stale = true } }
  open var motorTargetLinearVelocity: CGFloat = 0 { didSet { stale = true } }
  open var motorMaximumForce: CGFloat = 0 { didSet { stale = true } }
  open var motorTargetAngularVelocity: CGFloat = 0 { didSet { stale = true } }
  open var motorMaximumTorque: CGFloat = 0 { didSet { stale = true } }
  public init(bodyA: SCNPhysicsBody, axisA: SCNVector3, anchorA: SCNVector3, bodyB: SCNPhysicsBody, axisB: SCNVector3, anchorB: SCNVector3) { (self.bodyA, self.axisA, self.anchorA, self.bodyB, self.axisB, self.anchorB) = (bodyA, axisA, anchorA, bodyB, axisB, anchorB) }
  public init(body: SCNPhysicsBody, axis: SCNVector3, anchor: SCNVector3) { (bodyA, axisA, anchorA, bodyB, axisB, anchorB) = (body, axis, anchor, nil, axis, anchor) }
  fileprivate override var bodies: [SCNPhysicsBody] { [bodyA, bodyB].compactMap { $0 } }
  fileprivate override func make() -> OpaquePointer? { bulletSlider(bodyA.handle!, floats(SIMD3(axisA)), floats(SIMD3(anchorA)), bodyB?.handle, floats(SIMD3(axisB)), floats(SIMD3(anchorB))) }
  fileprivate override func adjust(_ j: OpaquePointer) {
    bulletSliderSet(j, Float(minimumLinearLimit), Float(maximumLinearLimit), Float(minimumAngularLimit), Float(maximumAngularLimit), Float(motorTargetLinearVelocity), Float(motorMaximumForce), Float(motorTargetAngularVelocity), Float(motorMaximumTorque))
  }
}
open class SCNPhysicsConeTwistJoint: SCNPhysicsBehavior {
  public let bodyA: SCNPhysicsBody, bodyB: SCNPhysicsBody?
  open var frameA: SCNMatrix4 { didSet { again() } }
  open var frameB: SCNMatrix4 { didSet { again() } }
  open var maximumAngularLimit1 = CGFloat.pi { didSet { stale = true } }
  open var maximumAngularLimit2 = CGFloat.pi { didSet { stale = true } }
  open var maximumTwistAngle = CGFloat.pi { didSet { stale = true } }
  public init(bodyA: SCNPhysicsBody, frameA: SCNMatrix4, bodyB: SCNPhysicsBody, frameB: SCNMatrix4) { (self.bodyA, self.frameA, self.bodyB, self.frameB) = (bodyA, frameA, bodyB, frameB) }
  public init(body: SCNPhysicsBody, frame: SCNMatrix4) { (bodyA, frameA, bodyB, frameB) = (body, frame, nil, frame) }
  fileprivate override var bodies: [SCNPhysicsBody] { [bodyA, bodyB].compactMap { $0 } }
  fileprivate override func make() -> OpaquePointer? { bulletConeTwist(bodyA.handle!, floats(simd_float4x4(frameA)), bodyB?.handle, floats(simd_float4x4(frameB))) }
  fileprivate override func adjust(_ j: OpaquePointer) { bulletConeTwistSet(j, Float(maximumAngularLimit1), Float(maximumAngularLimit2), Float(maximumTwistAngle)) }
}
/// For RealityKit's joints: two frames and what may move between them
@_spi(USD) public final class SCNPhysicsFrameJoint: SCNPhysicsBehavior {
  public enum Kind { case six(low: [Float], high: [Float]), cone(y: Float, z: Float), distance(ClosedRange<Float>) }
  let a: SCNPhysicsBody, b: SCNPhysicsBody, frameA: simd_float4x4, frameB: simd_float4x4, kind: Kind, touch: Bool
  public init(_ a: SCNPhysicsBody, _ frameA: simd_float4x4, _ b: SCNPhysicsBody, _ frameB: simd_float4x4, _ kind: Kind, touch: Bool) { (self.a, self.frameA, self.b, self.frameB, self.kind, self.touch) = (a, frameA, b, frameB, kind, touch) }
  fileprivate override var bodies: [SCNPhysicsBody] { [a, b] }
  fileprivate override func make() -> OpaquePointer? {
    guard let x = a.handle, let y = b.handle else { return nil }; let made: OpaquePointer?
    switch kind {
    case .six(let low, let high): made = bulletSix(x, floats(frameA), y, floats(frameB), low, high)
    case .cone(let swingY, let swingZ): made = bulletConeTwist(x, floats(frameA), y, floats(frameB)); if let made { bulletConeTwistSet(made, swingZ, swingY, 2 * .pi) }
    case .distance(let range): made = bulletDistance(x, floats(frameA.columns.3.xyz), y, floats(frameB.columns.3.xyz), range.lowerBound, range.upperBound)
    }
    if let made, !touch { bulletJointApart(made) }; return made
  }
}
open class SCNPhysicsVehicleWheel: NSObject, NSCopying {
  public let node: SCNNode
  open var connectionPosition: SCNVector3, steeringAxis = SCNVector3(0, -1, 0), axle = SCNVector3(-1, 0, 0), radius: CGFloat
  open var suspensionStiffness: CGFloat = 2, suspensionCoefficient: CGFloat = 4.4, suspensionCompression: CGFloat = 4.4, suspensionDamping: CGFloat = 2.3, maximumSuspensionTravel: CGFloat = 500, frictionSlip: CGFloat = 1, maximumSuspensionForce: CGFloat = 6000, suspensionRestLength: CGFloat = 1.6
  public convenience init(node: SCNNode) { let b = node.box ?? (.zero, .one); self.init(node: node, connectionPosition: node.convertPosition(SCNVector3Zero, to: node.parent), axle: SCNVector3(-1, 0, 0), radius: CGFloat((b.max.y - b.min.y) / 2)) }
  init(node: SCNNode, connectionPosition: SCNVector3, axle: SCNVector3, radius: CGFloat) { (self.node, self.connectionPosition, self.axle, self.radius) = (node, connectionPosition, axle, radius) }
  open func copy(with zone: NSZone? = nil) -> Any { SCNPhysicsVehicleWheel(node: node, connectionPosition: connectionPosition, axle: axle, radius: radius) }
}
open class SCNPhysicsVehicle: SCNPhysicsBehavior {
  public let chassisBody: SCNPhysicsBody, wheels: [SCNPhysicsVehicleWheel]
  private var drive: [(engine: Float, brake: Float, steering: Float)], vehicle: OpaquePointer?
  public init(chassisBody: SCNPhysicsBody, wheels: [SCNPhysicsVehicleWheel]) { (self.chassisBody, self.wheels, drive) = (chassisBody, wheels, wheels.map { _ in (0, 0, 0) }) }
  open var speedInKilometersPerHour: CGFloat { vehicle.map { CGFloat(bulletVehicleSpeed($0)) } ?? 0 }
  open func applyEngineForce(_ value: CGFloat, forWheelAt i: Int) { if drive.indices.contains(i) { drive[i].engine = Float(value) } }
  open func applyBrakingForce(_ value: CGFloat, forWheelAt i: Int) { if drive.indices.contains(i) { drive[i].brake = Float(value) } }
  open func setSteeringAngle(_ value: CGFloat, forWheelAt i: Int) { if drive.indices.contains(i) { drive[i].steering = Float(value) } }
  fileprivate override var bodies: [SCNPhysicsBody] { [chassisBody] }
  fileprivate override func ready(_ world: OpaquePointer) {
    guard let chassis = chassisBody.handle else { return }
    func t(_ v: SCNVector3) -> (Float, Float, Float) { (v.x, v.y, v.z) }
    if vehicle == nil {
      let made = bulletVehicle(world, chassis); vehicle = made
      for w in wheels {
        var s = BulletWheel(connection: t(w.connectionPosition), direction: t(w.steeringAxis), axle: t(w.axle), rest: Float(w.suspensionRestLength), radius: Float(w.radius), stiffness: Float(w.suspensionStiffness), compression: Float(w.suspensionCompression), damping: Float(w.suspensionDamping), travel: Float(w.maximumSuspensionTravel), force: Float(w.maximumSuspensionForce), slip: Float(w.frictionSlip))
        bulletVehicleWheel(made, &s)
      }
    }
    guard let vehicle else { return }
    for (i, d) in drive.enumerated() {
      bulletVehicleDrive(vehicle, Int32(i), d.engine, d.brake, d.steering)
      var m = [Float](repeating: 0, count: 16); bulletVehicleWhere(vehicle, Int32(i), &m)
      let n = wheels[i].node, up = n.parent?.drawnWorld(at: CACurrentMediaTime()) ?? .same, p = (up.inverse * matrix(m)).parts; n.simulated = (p.position, p.turn)
    }
  }
  fileprivate override func end() { if let vehicle { bulletVehicleFree(vehicle) }; vehicle = nil }
  deinit { if let vehicle { bulletVehicleFree(vehicle) } }
}

// MARK: Fields

public enum SCNPhysicsFieldScope: Int, Sendable { case insideExtent, outsideExtent }
public typealias SCNFieldForceEvaluator = (SCNVector3, SCNVector3, Float, Float, TimeInterval) -> SCNVector3
open class SCNPhysicsField: NSObject, NSCopying {
  fileprivate enum Kind { case drag, vortex, radial, linear, noise(CGFloat, CGFloat), turbulence(CGFloat, CGFloat), spring, electric, magnetic, custom(SCNFieldForceEvaluator) }
  private let kind: Kind
  private init(_ kind: Kind) { self.kind = kind; super.init() }
  open class func drag() -> SCNPhysicsField { .init(.drag) }
  open class func vortex() -> SCNPhysicsField { .init(.vortex) }
  open class func radialGravity() -> SCNPhysicsField { .init(.radial) }
  open class func linearGravity() -> SCNPhysicsField { .init(.linear) }
  open class func noiseField(smoothness: CGFloat, animationSpeed speed: CGFloat) -> SCNPhysicsField { .init(.noise(smoothness, speed)) }
  open class func turbulenceField(smoothness: CGFloat, animationSpeed speed: CGFloat) -> SCNPhysicsField { .init(.turbulence(smoothness, speed)) }
  open class func spring() -> SCNPhysicsField { .init(.spring) }
  open class func electric() -> SCNPhysicsField { .init(.electric) }
  open class func magnetic() -> SCNPhysicsField { .init(.magnetic) }
  open class func customField(evaluationBlock block: @escaping SCNFieldForceEvaluator) -> SCNPhysicsField { .init(.custom(block)) }
  open var strength: CGFloat = 1, falloffExponent: CGFloat = 0, minimumDistance: CGFloat = 1e-6, isActive = true, isExclusive = false
  open var halfExtent = SCNVector3(Float.infinity, .infinity, .infinity), usesEllipsoidalExtent = false, scope = SCNPhysicsFieldScope.insideExtent
  open var offset = SCNVector3Zero, direction = SCNVector3(0, -1, 0), categoryBitMask = -1
  open func copy(with zone: NSZone? = nil) -> Any {
    let c = SCNPhysicsField(kind); (c.strength, c.falloffExponent, c.minimumDistance, c.isActive, c.isExclusive, c.halfExtent) = (strength, falloffExponent, minimumDistance, isActive, isExclusive, halfExtent)
    (c.usesEllipsoidalExtent, c.scope, c.offset, c.direction, c.categoryBitMask) = (usesEllipsoidalExtent, scope, offset, direction, categoryBitMask); return c
  }
  func force(mass: Float, charge: Float, at place: SIMD3<Float>, moving v: SIMD3<Float>, from m: simd_float4x4, _ time: Double) -> SIMD3<Float>? {
    let p = m.inverse.point(place) - SIMD3(offset), extent = SIMD3<Float>(halfExtent)
    let inside = usesEllipsoidalExtent ? simd_length(p / extent) <= 1 : simd_reduce_max(simd_abs(p) / extent) <= 1
    guard inside == (scope == .insideExtent) else { return nil }
    let far = max(simd_length(p), Float(minimumDistance)), power = Float(strength) * (falloffExponent == 0 ? 1 : pow(far, -Float(falloffExponent))), way = simd_length(p) > 0 ? p / simd_length(p) : .zero, turn = m.parts.turn, axis = simd_normalize(SIMD3<Float>(direction))
    switch kind {
    case .drag: return -v * power
    case .linear: return turn.act(axis) * (power * mass)
    case .radial: return turn.act(-way) * (power * mass)
    case .spring: return turn.act(-p) * (power * mass)
    case .vortex: return turn.act(simd_cross(axis, p)) * (power * mass)
    case .electric: return turn.act(way) * (power * charge)
    case .magnetic: return simd_cross(v, turn.act(simd_cross(axis, way))) * (power * charge)
    case .noise(let smooth, let speed), .turbulence(let smooth, let speed):
      let t = Float(time * speed), s = 6 * (1.05 - Float(max(0, min(1, smooth)))), a = p * s
      let push = SIMD3(sin(a.y * 1.7 + t * 1.3) + sin(a.z * 2.3 - t), sin(a.z * 1.9 + t * 1.1) + sin(a.x * 2.1 - t * 1.4), sin(a.x * 1.6 + t * 0.9) + sin(a.y * 2.6 - t * 1.2)) / 2
      if case .turbulence = kind { return push * (power * simd_length(v)) }; return push * power
    case .custom(let block): return turn.act(SIMD3(block(SCNVector3(p), SCNVector3(turn.inverse.act(v)), mass, charge, time))) * Float(strength)
    }
  }
}
