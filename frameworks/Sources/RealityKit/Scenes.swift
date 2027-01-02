import SceneKit

// MARK: Events
public protocol Event {}
/// What can send events: the scene, an entity
public protocol EventSource: AnyObject {}
extension Entity: EventSource {}
public struct EventSubscription: Cancellable { let end: () -> Void; public func cancel() { end() } }
public enum SceneEvents {
  public struct Update: Event { public let scene: Scene, deltaTime: TimeInterval }
  public struct DidAddEntity: Event { public let entity: Entity }
  public struct WillRemoveEntity: Event { public let entity: Entity }
  public struct DidReparentEntity: Event { public let child: Entity, previousParent: Entity? }
  public struct DidActivateEntity: Event { public let entity: Entity }
  public struct WillDeactivateEntity: Event { public let entity: Entity }
  public struct AnchoredStateChanged: Event { public let anchor: any HasAnchoring, isAnchored: Bool }
}
public enum ComponentEvents {
  public struct DidAdd: Event { public let entity: Entity, componentType: any Component.Type }
  public struct DidChange: Event { public let entity: Entity, componentType: any Component.Type }
  public struct WillRemove: Event { public let entity: Entity, componentType: any Component.Type }
}
public enum AnimationEvents {
  public struct PlaybackStarted: Event { public let playbackController: AnimationPlaybackController }
  public struct PlaybackCompleted: Event { public let playbackController: AnimationPlaybackController }
  public struct PlaybackLooped: Event { public let playbackController: AnimationPlaybackController }
  public struct PlaybackTerminated: Event { public let playbackController: AnimationPlaybackController }
}
public struct Contact: Sendable { public let point: SIMD3<Float>, normal: SIMD3<Float>, impulse: Float, impulseDirection: SIMD3<Float>, penetrationDistance: Float }
public enum CollisionEvents {
  public struct Began: Event { public let entityA: Entity, entityB: Entity, position: SIMD3<Float>, impulse: Float, impulseDirection: SIMD3<Float>, penetrationDistance: Float, contacts: [Contact] }
  public struct Updated: Event { public let entityA: Entity, entityB: Entity, position: SIMD3<Float>, impulse: Float, impulseDirection: SIMD3<Float>, penetrationDistance: Float, contacts: [Contact] }
  public struct Ended: Event { public let entityA: Entity, entityB: Entity }
}
public enum PhysicsSimulationEvents {
  public struct WillSimulate: Event { public let simulationRootEntity: Entity?, deltaTime: TimeInterval }
  public struct DidSimulate: Event { public let simulationRootEntity: Entity?, deltaTime: TimeInterval }
}

// MARK: Queries and systems
public struct QueryPredicate<Value>: @unchecked Sendable {
  let test: (Value) -> Bool
  public static func && (a: Self, b: Self) -> Self { .init { a.test($0) && b.test($0) } }
  public static func || (a: Self, b: Self) -> Self { .init { a.test($0) || b.test($0) } }
  public static prefix func ! (a: Self) -> Self { .init { !a.test($0) } }
}
extension QueryPredicate where Value == Entity { public static func has(_ kind: any Component.Type) -> Self { .init { $0.components.has(kind) } } }
public struct EntityQuery: Sendable { let predicate: QueryPredicate<Entity>?; public init() { predicate = nil }; public init(where predicate: QueryPredicate<Entity>) { self.predicate = predicate } }
public struct QueryResult<Element>: Sequence { let all: [Element]; public func makeIterator() -> IndexingIterator<[Element]> { all.makeIterator() } }
public struct SystemUpdateCondition: Equatable, Sendable { public static let rendering = Self() }
public struct SceneUpdateContext {
  public let scene: Scene, deltaTime: TimeInterval
  public func entities(matching query: EntityQuery, updatingSystemWhen when: SystemUpdateCondition) -> QueryResult<Entity> { scene.performQuery(query) }
}
public enum SystemDependency { case before(any System.Type), after(any System.Type) }
public protocol System {
  @preconcurrency @MainActor init(scene: Scene)
  static var dependencies: [SystemDependency] { get }
  @preconcurrency @MainActor mutating func update(context: SceneUpdateContext)
}
nonisolated(unsafe) private var systems: [any System.Type] = []
extension System {
  public static var dependencies: [SystemDependency] { [] }
  @preconcurrency @MainActor public mutating func update(context: SceneUpdateContext) {}
  @preconcurrency @MainActor public static func registerSystem() { if !systems.contains(where: { $0 == self }) { systems.append(self) } }
}
/// In the order in which they were registered, except where one asks to be before or after another
private func ordered() -> [any System.Type] {
  var out: [any System.Type] = [], seen = Set<ObjectIdentifier>()
  func visit(_ one: any System.Type) {
    guard seen.insert(ObjectIdentifier(one)).inserted else { return }
    for d in one.dependencies { if case .after(let other) = d, systems.contains(where: { $0 == other }) { visit(other) } }
    for other in systems { for d in other.dependencies { if case .before(let me) = d, me == one { visit(other) } } }
    out.append(one)
  }
  systems.forEach(visit); return out
}

// MARK: The scene
@preconcurrency @MainActor public final class Scene: EventSource, @unchecked Sendable {
  let stage = SCNScene(); private let contacts = Contacts()
  public let name = ""
  var motions: [AnimationPlaybackController] = [], changed: () -> Void = {}
  /// Where the person who looks and listens is
  var ear: () -> float4x4? = { nil }
  private var roots: [any HasAnchoring] = [], running: [(any System.Type, any System)] = [], listeners: [ObjectIdentifier: [(id: Int, on: AnyObject?, kind: (any Component.Type)?, tell: (Any) -> Void)]] = [:], next = 0
  init() { contacts.scene = self; stage.physicsWorld.contactDelegate = contacts; stage.lightingEnvironment.contents = UIColor(white: 0.5, alpha: 1) }
  nonisolated let links = Links()
  func wake() { changed() }

  public var anchors: AnchorCollection { get { AnchorCollection(scene: self) } set {} }
  public func addAnchor(_ one: any HasAnchoring) {
    guard !roots.contains(where: { $0 === one }) else { return }; one.removeFromParent(); roots.append(one); one.home = self; stage.rootNode.addChildNode(one.node); one.enter(self); send(SceneEvents.AnchoredStateChanged(anchor: one, isAnchored: true), one); wake()
  }
  public func removeAnchor(_ one: any HasAnchoring) { remove(one) }
  func remove(_ one: Entity) { guard one.home === self else { return }; one.leave(); drop(one); wake() }
  func drop(_ one: Entity) { roots.removeAll { $0 === one }; one.home = nil; one.node.removeFromParentNode() }
  public func findEntity(named name: String) -> Entity? { for one in roots { if let found = one.findEntity(named: name) { return found } }; return nil }
  public func performQuery(_ query: EntityQuery) -> QueryResult<Entity> { var all: [Entity] = []; for one in roots { one.walk { if query.predicate?.test($0) ?? true { all.append($0) } } }; return QueryResult(all: all) }
  public struct AnchorCollection: RandomAccessCollection {
    let scene: Scene
    public var startIndex: Int { 0 }
    public var endIndex: Int { scene.roots.count }
    public subscript(i: Int) -> any HasAnchoring { scene.roots[i] }
    public func append(_ one: any HasAnchoring) { scene.addAnchor(one) }
    public func append<S: Sequence>(contentsOf all: S) where S.Element: HasAnchoring { for one in all { scene.addAnchor(one) } }
    public func remove(_ one: any HasAnchoring) { scene.removeAnchor(one) }
    public func remove(at i: Int) { scene.removeAnchor(scene.roots[i]) }
    public func removeAll(keepCapacity: Bool = false) { for one in scene.roots { scene.removeAnchor(one) } }
    public func replaceAll<S: Sequence>(_ all: S) where S.Element: HasAnchoring { removeAll(); append(contentsOf: all) }
  }

  // MARK: Listening
  func listen<E: Event>(_ kind: E.Type, _ on: AnyObject?, _ component: (any Component.Type)? = nil, _ tell: @escaping (E) -> Void) -> EventSubscription {
    next += 1; let id = next, key = ObjectIdentifier(kind); listeners[key, default: []].append((id, on === self ? nil : on, component, { tell($0 as! E) })); return EventSubscription { [weak self] in self?.listeners[key]?.removeAll { $0.id == id } }
  }
  /// `about` are the entities that the event is about. Events of an entity reach those who listen to one of its parents too, as Apple's collisions don't, but its updates do.
  func send<E: Event>(_ event: E, _ about: Entity?...) { for one in listeners[ObjectIdentifier(E.self)] ?? [] where one.on == nil || about.contains(where: { $0 === one.on }) { if let kind = one.kind, !about.contains(where: { $0?.components.has(kind) ?? false }) { continue }; one.tell(event) } }
  public func subscribe<E: Event>(to kind: E.Type, on source: (any EventSource)? = nil, _ tell: @escaping (E) -> Void) -> any Cancellable { listen(kind, source, nil, tell) }
  public func subscribe<E: Event>(to kind: E.Type, on source: (any EventSource)? = nil, componentType: (any Component.Type)?, _ tell: @escaping (E) -> Void) -> any Cancellable { listen(kind, source, componentType, tell) }
  public func publisher<E: Event>(for kind: E.Type, on source: (any EventSource)? = nil) -> Publisher<E> { .init(scene: self, source: source) }
  public struct Publisher<E: Event>: Combine.Publisher {
    public typealias Output = E
    public typealias Failure = Never
    let scene: Scene, source: (any EventSource)?
    public func receive<S: Subscriber>(subscriber: S) where S.Input == E, S.Failure == Never { let subject = PassthroughSubject<E, Never>(), token = scene.listen(E.self, source) { subject.send($0) }; subject.handleEvents(receiveCancel: { token.cancel() }).receive(subscriber: subscriber) }
  }

  // MARK: Time
  var busy: Bool { !motions.isEmpty || links.isBusy || !systems.isEmpty || !(listeners[ObjectIdentifier(SceneEvents.Update.self)] ?? []).isEmpty }
  func update(_ seconds: TimeInterval) {
    let now = ordered(); running.removeAll { old in !now.contains { $0 == old.0 } }; for kind in now where !running.contains(where: { $0.0 == kind }) { running.append((kind, kind.init(scene: self))) }
    for kind in now { let i = running.firstIndex { $0.0 == kind }!; var one = running[i].1; one.update(context: SceneUpdateContext(scene: self, deltaTime: seconds)); running[i].1 = one }
    send(SceneEvents.Update(scene: self, deltaTime: seconds)); for one in motions { one.advance(seconds) }; motions.removeAll { $0.isComplete || $0.isStopped }; links.update(self, roots)
  }

  /// Lets time pass without a view, for tests.
  public func _run(_ seconds: TimeInterval, physics: Bool = true) {
    guard physics else { update(seconds); return }; let r = SCNRenderer(device: nil); r.scene = stage; var t = 0.0; r.update(atTime: 0)
    for _ in 0..<Int((seconds * 60).rounded()) { t += 1 / 60; update(1 / 60); r.update(atTime: t) }
  }

  // MARK: Rays
  /// Only entities with a CollisionComponent are hit.
  public func raycast(origin: SIMD3<Float>, direction: SIMD3<Float>, length: Float = 100, query: CollisionCastQueryType = .all, mask: CollisionGroup = .all, relativeTo other: Entity? = nil) -> [CollisionCastHit] { let l = simd_length(direction); return l == 0 ? [] : raycast(from: origin, to: origin + direction / l * length, query: query, mask: mask, relativeTo: other) }
  public func raycast(from a: SIMD3<Float>, to b: SIMD3<Float>, query: CollisionCastQueryType = .all, mask: CollisionGroup = .all, relativeTo other: Entity? = nil) -> [CollisionCastHit] {
    let m = other?.transformMatrix(relativeTo: nil) ?? matrix_identity_float4x4, from = m.point(a), to = m.point(b); stage.physicsWorld.updateCollisionPairs()
    let hits = stage.physicsWorld.rayTestWithSegment(from: SCNVector3(from), to: SCNVector3(to), options: [.collisionBitMask: Int(bitPattern: UInt(mask.rawValue)), .searchMode: SCNPhysicsWorld.TestSearchMode.all, .backfaceCulling: false])
    let all = hits.compactMap { hit -> CollisionCastHit? in
      guard let entity = (hit.node as? EntityNode)?.entity, entity.isEnabledInHierarchy else { return nil }; let p = SIMD3<Float>(hit.worldCoordinates), n = SIMD3<Float>(hit.worldNormal), back = m.inverse
      return CollisionCastHit(entity: entity, position: back.point(p), normal: simd_normalize(back.direction(n)), distance: simd_length(back.point(p) - a))
    }.sorted { $0.distance < $1.distance }
    if query == .any || query == .nearest { return Array(all.prefix(1)) }; return all
  }
}
public enum CollisionCastQueryType: Hashable, Sendable { case nearest, all, any }
public struct CollisionCastHit { public let entity: Entity, position: SIMD3<Float>, normal: SIMD3<Float>, distance: Float }

private final class Contacts: NSObject, SCNPhysicsContactDelegate {
  weak var scene: Scene?
  private func pair(_ c: SCNPhysicsContact) -> (Entity, Entity)? { guard let a = (c.nodeA as? EntityNode)?.entity, let b = (c.nodeB as? EntityNode)?.entity else { return nil }; return (a, b) }
  private func tell(_ c: SCNPhysicsContact, _ send: (Entity, Entity, Contact) -> Void) { guard let (a, b) = pair(c) else { return }; let n = SIMD3<Float>(c.contactNormal); send(a, b, Contact(point: SIMD3(c.contactPoint), normal: n, impulse: Float(c.collisionImpulse), impulseDirection: n, penetrationDistance: Float(c.penetrationDistance))) }
  func physicsWorld(_ world: SCNPhysicsWorld, didBegin c: SCNPhysicsContact) { tell(c) { a, b, p in scene?.send(CollisionEvents.Began(entityA: a, entityB: b, position: p.point, impulse: p.impulse, impulseDirection: p.impulseDirection, penetrationDistance: p.penetrationDistance, contacts: [p]), a, b) } }
  func physicsWorld(_ world: SCNPhysicsWorld, didUpdate c: SCNPhysicsContact) { tell(c) { a, b, p in scene?.send(CollisionEvents.Updated(entityA: a, entityB: b, position: p.point, impulse: p.impulse, impulseDirection: p.impulseDirection, penetrationDistance: p.penetrationDistance, contacts: [p]), a, b) } }
  func physicsWorld(_ world: SCNPhysicsWorld, didEnd c: SCNPhysicsContact) { if let (a, b) = pair(c) { scene?.send(CollisionEvents.Ended(entityA: a, entityB: b), a, b) } }
}

// MARK: Collisions
public struct CollisionGroup: OptionSet, Hashable, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let `default` = Self(rawValue: 1), sceneUnderstanding = Self(rawValue: 1 << 31), all = Self(rawValue: .max) }
public struct CollisionFilter: Hashable, Sendable { public var group: CollisionGroup, mask: CollisionGroup; public init(group: CollisionGroup, mask: CollisionGroup) { self.group = group; self.mask = mask }; public static let `default` = Self(group: .default, mask: .all), sensor = Self(group: .all, mask: .all) }
public struct CollisionComponent: Component, Visible {
  public enum Mode: Hashable, Sendable { case `default`, trigger, colliding }
  public struct CollisionOptions: OptionSet, Hashable, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let none: Self = [], fullContactInformation = Self(rawValue: 1), `static` = Self(rawValue: 2) }
  public var shapes: [ShapeResource], mode: Mode, filter: CollisionFilter, collisionOptions: CollisionOptions
  public init(shapes: [ShapeResource], mode: Mode = .default, filter: CollisionFilter = .default) { self.shapes = shapes; self.mode = mode; self.filter = filter; collisionOptions = [] }
  public init(shapes: [ShapeResource], mode: Mode = .default, collisionOptions: CollisionOptions, filter: CollisionFilter = .default) { self.init(shapes: shapes, mode: mode, filter: filter); self.collisionOptions = collisionOptions }
  public init(shapes: [ShapeResource], isStatic: Bool, filter: CollisionFilter = .default) { self.init(shapes: shapes, mode: .default, collisionOptions: isStatic ? .static : [], filter: filter) }
  public var isStatic: Bool { get { collisionOptions.contains(.static) } set { if newValue { collisionOptions.insert(.static) } else { collisionOptions.remove(.static) } } }
  func show(on entity: Entity) { entity.embody() }
  static func hide(on entity: Entity) { entity.embody() }
}
@preconcurrency @MainActor public class PhysicsMaterialResource: @unchecked Sendable {
  let friction: Float, restitution: Float
  init(_ f: Float, _ r: Float) { friction = f; restitution = r }
  public static let `default` = PhysicsMaterialResource(0.8, 0.8)
  public static func generate(friction: Float = 0.8, restitution: Float = 0.8) -> PhysicsMaterialResource { .init(friction, restitution) }
  /// One friction for both, the one of things that slide
  public static func generate(staticFriction: Float, dynamicFriction: Float, restitution: Float) -> PhysicsMaterialResource { .init(dynamicFriction, restitution) }
}
public struct PhysicsMassProperties: @unchecked Sendable {
  public static let `default` = PhysicsMassProperties()
  public var mass: Float, inertia: SIMD3<Float>, centerOfMass: (position: SIMD3<Float>, orientation: simd_quatf)
  public init(mass: Float = 1, inertia: SIMD3<Float> = SIMD3(repeating: 0.1), centerOfMass: (position: SIMD3<Float>, orientation: simd_quatf) = (.zero, simd_quatf(ix: 0, iy: 0, iz: 0, r: 1))) { self.mass = mass; self.inertia = inertia; self.centerOfMass = centerOfMass }
  public init(shape: ShapeResource, mass: Float) { let e = shape.bounds.extents, s = e * e; self.init(mass: mass, inertia: SIMD3(s.y + s.z, s.x + s.z, s.x + s.y) * mass / 12) }
  public init(shape: ShapeResource, density: Float) { let e = shape.bounds.extents; self.init(shape: shape, mass: density * e.x * e.y * e.z) }
}
public enum PhysicsBodyMode: Hashable, Sendable { case `static`, kinematic, dynamic }
public struct PhysicsBodyComponent: Component, Visible, @unchecked Sendable {
  public var massProperties: PhysicsMassProperties, material: PhysicsMaterialResource, mode: PhysicsBodyMode
  public var isRotationLocked = (x: false, y: false, z: false), isTranslationLocked = (x: false, y: false, z: false), isContinuousCollisionDetectionEnabled = false, isAffectedByGravity = true, linearDamping: Float = 0, angularDamping: Float = 0.05
  var shapes: [ShapeResource] = []
  public init() { self.init(massProperties: .default) }
  public init(massProperties: PhysicsMassProperties, material: PhysicsMaterialResource? = nil, mode: PhysicsBodyMode = .dynamic) { self.massProperties = massProperties; self.material = material ?? .default; self.mode = mode }
  public init(shapes: [ShapeResource], mass: Float, material: PhysicsMaterialResource? = nil, mode: PhysicsBodyMode = .dynamic) { self.init(massProperties: shapes.first.map { .init(shape: $0, mass: mass) } ?? .init(mass: mass), material: material, mode: mode) }
  public init(shapes: [ShapeResource], density: Float, material: PhysicsMaterialResource? = nil, mode: PhysicsBodyMode = .dynamic) { self.init(massProperties: shapes.first.map { .init(shape: $0, density: density) } ?? .init(), material: material, mode: mode) }
  func show(on entity: Entity) { entity.embody() }
  static func hide(on entity: Entity) { entity.embody() }
}
public struct PhysicsMotionComponent: Component, Visible, Sendable {
  public var linearVelocity: SIMD3<Float>, angularVelocity: SIMD3<Float>
  public init(linearVelocity: SIMD3<Float> = .zero, angularVelocity: SIMD3<Float> = .zero) { self.linearVelocity = linearVelocity; self.angularVelocity = angularVelocity }
  func show(on entity: Entity) { entity.node.physicsBody.map(give) }
  func give(_ body: SCNPhysicsBody) { body.velocity = SCNVector3(linearVelocity); let l = simd_length(angularVelocity); body.angularVelocity = l > 0 ? SCNVector4(angularVelocity.x / l, angularVelocity.y / l, angularVelocity.z / l, l) : SCNVector4Zero }
  static func hide(on entity: Entity) {}
}
extension Entity {
  /// One body for the collision and the physics component. Without the second, things pass through and only events come.
  func embody() {
    scene?.links.isStale = true
    guard let touch = parts[ObjectIdentifier(CollisionComponent.self)] as? CollisionComponent, let shape = ShapeResource.shape(touch.shapes) else { node.physicsBody = nil; return }
    let physics = parts[ObjectIdentifier(PhysicsBodyComponent.self)] as? PhysicsBodyComponent, kind: SCNPhysicsBodyType = physics.map { $0.mode == .dynamic ? .dynamic : $0.mode == .kinematic ? .kinematic : .static } ?? .kinematic
    let body = SCNPhysicsBody(type: kind, shape: shape), mask = Int(touch.filter.mask.rawValue), solid = physics != nil && touch.mode != .trigger
    body.categoryBitMask = Int(touch.filter.group.rawValue); body.collisionBitMask = solid ? mask : 0; body.contactTestBitMask = mask
    if let physics {
      let m = physics.massProperties; if kind == .dynamic { body.mass = CGFloat(max(m.mass, 1e-6)); body.momentOfInertia = SCNVector3(pointwiseMax(m.inertia, SIMD3(repeating: 1e-9))) }
      body.friction = CGFloat(physics.material.friction); body.restitution = CGFloat(physics.material.restitution); body.damping = CGFloat(physics.linearDamping); body.angularDamping = CGFloat(physics.angularDamping); body.isAffectedByGravity = physics.isAffectedByGravity
      let t = physics.isTranslationLocked, r = physics.isRotationLocked; body.velocityFactor = SCNVector3(t.x ? 0 : 1, t.y ? 0 : 1, t.z ? 0 : 1); body.angularVelocityFactor = SCNVector3(r.x ? 0 : 1, r.y ? 0 : 1, r.z ? 0 : 1); if physics.isContinuousCollisionDetectionEnabled { body.continuousCollisionDetectionThreshold = 0.001 }
    }
    node.physicsBody = body; if let motion = parts[ObjectIdentifier(PhysicsMotionComponent.self)] as? PhysicsMotionComponent { motion.give(body) }
  }
}
@preconcurrency @MainActor public protocol HasCollision: HasTransform {}
extension HasCollision { public var collision: CollisionComponent? { get { components[CollisionComponent.self] } set { components[CollisionComponent.self] = newValue } } }
@preconcurrency @MainActor public protocol HasPhysicsMotion: HasTransform {}
extension HasPhysicsMotion {
  public var physicsMotion: PhysicsMotionComponent? {
    get { guard var m = components[PhysicsMotionComponent.self] else { return nil }; if let b = node.physicsBody, b.type == .dynamic { m.linearVelocity = SIMD3(b.velocity); let a = b.angularVelocity; m.angularVelocity = SIMD3(a.x, a.y, a.z) * a.w }; return m }
    set { components[PhysicsMotionComponent.self] = newValue }
  }
}
@preconcurrency @MainActor public protocol HasPhysicsBody: HasCollision {}
extension HasPhysicsBody {
  public var physicsBody: PhysicsBodyComponent? { get { components[PhysicsBodyComponent.self] } set { components[PhysicsBodyComponent.self] = newValue } }
  private func way(_ v: SIMD3<Float>, _ other: Entity?) -> SCNVector3 { SCNVector3(other?.transformMatrix(relativeTo: nil).direction(v) ?? v) }
  private func arm(_ p: SIMD3<Float>, _ other: Entity?) -> SCNVector3 { SCNVector3((other?.transformMatrix(relativeTo: nil).point(p) ?? p) - position(relativeTo: nil)) }
  private func twist(_ v: SIMD3<Float>, _ other: Entity?, _ impulse: Bool) { let t = SIMD3<Float>(way(v, other)), l = simd_length(t); if l > 0 { node.physicsBody?.applyTorque(SCNVector4(t.x / l, t.y / l, t.z / l, l), asImpulse: impulse) } }
  public func addForce(_ f: SIMD3<Float>, relativeTo other: Entity?) { node.physicsBody?.applyForce(way(f, other), asImpulse: false) }
  public func addForce(_ f: SIMD3<Float>, at p: SIMD3<Float>, relativeTo other: Entity?) { node.physicsBody?.applyForce(way(f, other), at: arm(p, other), asImpulse: false) }
  public func addTorque(_ t: SIMD3<Float>, relativeTo other: Entity?) { twist(t, other, false) }
  public func clearForcesAndTorques() { node.physicsBody?.clearAllForces() }
  public func applyLinearImpulse(_ i: SIMD3<Float>, relativeTo other: Entity?) { node.physicsBody?.applyForce(way(i, other), asImpulse: true) }
  public func applyAngularImpulse(_ i: SIMD3<Float>, relativeTo other: Entity?) { twist(i, other, true) }
  public func applyImpulse(_ i: SIMD3<Float>, at p: SIMD3<Float>, relativeTo other: Entity?) { node.physicsBody?.applyForce(way(i, other), at: arm(p, other), asImpulse: true) }
  public func resetPhysicsTransform(_ t: Transform? = nil, recursive: Bool = true) { if let t { transform = t }; node.physicsBody?.velocity = SCNVector3Zero; node.physicsBody?.angularVelocity = SCNVector4Zero; node.physicsBody?.resetTransform(); if recursive { for kid in children { (kid as? any HasPhysicsBody)?.resetPhysicsTransform(recursive: true) } } }
}
@preconcurrency @MainActor public protocol HasPhysics: HasPhysicsBody, HasPhysicsMotion {}
/// Tells when something enters it, and is not seen
@preconcurrency @MainActor open class TriggerVolume: Entity, HasCollision, @unchecked Sendable {
  public required init() { super.init() }
  public convenience init(shape: ShapeResource, filter: CollisionFilter = .sensor) { self.init(shapes: [shape], filter: filter) }
  public convenience init(shapes: [ShapeResource], filter: CollisionFilter = .sensor) { self.init(); collision = CollisionComponent(shapes: shapes, mode: .trigger, filter: filter) }
}
