// RealityKit on top of our SceneKit: an entity owns a node, and its components set what the node shows.
@_exported import ARKit
@_exported import Combine
@_exported import Foundation
@_exported import UIKit
@_exported import simd
import SceneKit

extension simd_quatf { static let still = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1) }
extension simd_float4x4 {
  var place: SIMD3<Float> { SIMD3(columns.3.x, columns.3.y, columns.3.z) }
  func point(_ p: SIMD3<Float>) -> SIMD3<Float> { let q = self * SIMD4(p, 1); return SIMD3(q.x, q.y, q.z) / q.w }
  func direction(_ p: SIMD3<Float>) -> SIMD3<Float> { let q = self * SIMD4(p, 0); return SIMD3(q.x, q.y, q.z) }
}

/// A value kept by an entity. Systems find entities by the kinds of components that they have.
public protocol Component { static func registerComponent() }
extension Component { public static func registerComponent() {} }
/// A component that shows in the picture or the physics
protocol Visible: Component { func show(on entity: Entity); static func hide(on entity: Entity) }

public struct Transform: Component, Hashable, Sendable, Codable, CustomStringConvertible {
  public var scale: SIMD3<Float>, rotation: simd_quatf, translation: SIMD3<Float>
  public static let identity = Transform()
  public init() { scale = SIMD3(1, 1, 1); rotation = .still; translation = .zero }
  public init(scale: SIMD3<Float> = SIMD3(1, 1, 1), rotation: simd_quatf = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1), translation: SIMD3<Float> = .zero) { self.scale = scale; self.rotation = rotation; self.translation = translation }
  /// Turns about x, then y, then z of the parent
  public init(pitch x: Float = 0, yaw y: Float = 0, roll z: Float = 0) {
    self.init(rotation: simd_quatf(angle: y, axis: [0, 1, 0]) * simd_quatf(angle: x, axis: [1, 0, 0]) * simd_quatf(angle: z, axis: [0, 0, 1]))
  }
  public init(matrix m: float4x4) {
    var x = SIMD3(m.columns.0.x, m.columns.0.y, m.columns.0.z), y = SIMD3(m.columns.1.x, m.columns.1.y, m.columns.1.z), z = SIMD3(m.columns.2.x, m.columns.2.y, m.columns.2.z)
    var s = SIMD3(simd_length(x), simd_length(y), simd_length(z)); if simd_dot(simd_cross(x, y), z) < 0 { s.x = -s.x }
    x = s.x == 0 ? [1, 0, 0] : x / s.x; y = s.y == 0 ? [0, 1, 0] : y / s.y; z = s.z == 0 ? [0, 0, 1] : z / s.z
    self.init(scale: s, rotation: simd_quatf(simd_float3x3(columns: (x, y, z))).normalized, translation: m.place)
  }
  public var matrix: float4x4 {
    get { var m = simd_float4x4(rotation); m.columns.0 *= scale.x; m.columns.1 *= scale.y; m.columns.2 *= scale.z; m.columns.3 = SIMD4(translation, 1); return m }
    set { self = Transform(matrix: newValue) }
  }
  public var description: String { "Transform(scale: \(scale), rotation: \(rotation.vector), translation: \(translation))" }
  public static func == (a: Self, b: Self) -> Bool { a.scale == b.scale && a.rotation.vector == b.rotation.vector && a.translation == b.translation }
  public func hash(into h: inout Hasher) { h.combine(scale); h.combine(rotation.vector); h.combine(translation) }
  public init(from d: any Decoder) throws { var c = try d.unkeyedContainer(); scale = try c.decode(SIMD3<Float>.self); rotation = simd_quatf(vector: try c.decode(SIMD4<Float>.self)); translation = try c.decode(SIMD3<Float>.self) }
  public func encode(to e: any Encoder) throws { var c = e.unkeyedContainer(); try c.encode(scale); try c.encode(rotation.vector); try c.encode(translation) }
}

final class EntityNode: SCNNode { weak var entity: Entity? }

@preconcurrency @MainActor public protocol HasHierarchy: Entity {}
public protocol HasTransform: Entity {}
@preconcurrency @MainActor public protocol HasSynchronization: Entity {}

@preconcurrency @MainActor open class Entity: Identifiable, Hashable, CustomDebugStringConvertible, @unchecked Sendable {
  let node = EntityNode()
  public required init() { node.entity = self; node.name = nil }
  public convenience init(components: [any Component]) { self.init(); self.components.set(components) }
  @_disfavoredOverload public convenience init(components: any Component...) { self.init(); self.components.set(components) }

  open var name = ""
  nonisolated public var id: UInt64 { UInt64(UInt(bitPattern: ObjectIdentifier(self))) }
  nonisolated public static func == (a: Entity, b: Entity) -> Bool { a === b }
  nonisolated public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
  open var debugDescription: String { tree("") }
  private func tree(_ indent: String) -> String { "\(indent)▿ '\(name)' : \(type(of: self))\n" + kids.map { $0.tree(indent + "  ") }.joined() }

  // MARK: Components
  var parts: [ObjectIdentifier: any Component] = [:]
  public var components: ComponentSet { get { ComponentSet(entity: self) } set {} }
  func put(_ new: any Component) {
    if let to = new as? Transform { transform = to; return }
    let kind = type(of: new), key = ObjectIdentifier(kind), old = parts[key]; parts[key] = new; (new as? any Visible)?.show(on: self); scene?.wake()
    if old == nil { scene?.send(ComponentEvents.DidAdd(entity: self, componentType: kind), self) } else { scene?.send(ComponentEvents.DidChange(entity: self, componentType: kind), self) }
  }
  func drop(_ kind: any Component.Type) {
    guard parts[ObjectIdentifier(kind)] != nil else { return }; scene?.send(ComponentEvents.WillRemove(entity: self, componentType: kind), self)
    parts[ObjectIdentifier(kind)] = nil; (kind as? any Visible.Type)?.hide(on: self); scene?.wake()
  }
  public struct ComponentSet: Collection {
    let entity: Entity
    public subscript<T: Component>(_ kind: T.Type) -> T? {
      get { kind == Transform.self ? entity.transform as? T : entity.parts[ObjectIdentifier(kind)] as? T }
      nonmutating set { if let newValue { entity.put(newValue) } else { entity.drop(kind) } }
    }
    @_disfavoredOverload public subscript(_ kind: any Component.Type) -> (any Component)? { get { kind == Transform.self ? entity.transform : entity.parts[ObjectIdentifier(kind)] } nonmutating set { if let newValue { entity.put(newValue) } else { entity.drop(kind) } } }
    public subscript<T: Component>(_ kind: T.Type, default other: @autoclosure () -> T) -> T { get { self[kind] ?? other() } nonmutating set { entity.put(newValue) } }
    public func has(_ kind: any Component.Type) -> Bool { kind == Transform.self || entity.parts[ObjectIdentifier(kind)] != nil }
    public func set<T: Component>(_ one: T) { entity.put(one) }
    public func set(_ all: [any Component]) { all.forEach(entity.put) }
    public func remove(_ kind: any Component.Type) { entity.drop(kind) }
    public func removeAll() { for one in entity.parts.values { entity.drop(type(of: one)) } }
    private var all: [any Component] { [entity.transform] + entity.parts.sorted { $0.key < $1.key }.map(\.value) }
    public var startIndex: Int { 0 }
    public var endIndex: Int { entity.parts.count + 1 }
    public func index(after i: Int) -> Int { i + 1 }
    public subscript(position: Int) -> any Component { all[position] }
  }

  // MARK: The tree
  private(set) var kids: [Entity] = []
  public private(set) weak var parent: Entity?
  weak var home: Scene?
  var sounds: [WeakSound] = []
  var cloud: RunningEmitter?
  /// What stands for the joints of the entity's mesh
  var bones: Bones?
  /// How far each shape of the mesh is on
  var forms: [Float] = [] { didSet { guard let m = node.morpher else { return }; for (i, w) in forms.enumerated() where i < m.targets.count { m.setWeight(CGFloat(w), forTargetAt: i) }; scene?.wake() } }
  public var scene: Scene? { home ?? parent?.scene }
  public var children: ChildCollection { get { ChildCollection(entity: self) } set {} }
  open func addChild(_ child: Entity, preservingWorldTransform keep: Bool = false) { insert(child, kids.count, keep) }
  func insert(_ child: Entity, _ at: Int, _ keep: Bool) {
    var up: Entity? = self; while let one = up { precondition(one !== child, "An entity can't be its own descendant"); up = one.parent }
    let world = child.transformMatrix(relativeTo: nil), old = child.scene, before = child.parent; if old !== scene { child.leave() }
    before?.kids.removeAll { $0 === child }; child.home?.drop(child); child.node.removeFromParentNode()
    kids.insert(child, at: Swift.min(at, kids.count)); child.parent = self; node.addChildNode(child.node); if keep { child.setTransformMatrix(world, relativeTo: nil) }
    if let scene { if old !== scene { child.enter(scene) } else { scene.send(SceneEvents.DidReparentEntity(child: child, previousParent: before), child) }; scene.wake() }
  }
  open func removeChild(_ child: Entity, preservingWorldTransform keep: Bool = false) {
    guard child.parent === self else { return }; let world = child.transformMatrix(relativeTo: nil); child.leave(); kids.removeAll { $0 === child }; child.parent = nil; child.node.removeFromParentNode(); if keep { child.transform = Transform(matrix: world) }; scene?.wake()
  }
  open func removeFromParent(preservingWorldTransform keep: Bool = false) { if let parent { parent.removeChild(self, preservingWorldTransform: keep) } else { home?.remove(self) } }
  open func setParent(_ new: Entity?, preservingWorldTransform keep: Bool = false) { if let new { new.addChild(self, preservingWorldTransform: keep) } else { removeFromParent(preservingWorldTransform: keep) } }
  func enter(_ scene: Scene) { scene.links.isStale = true; scene.send(SceneEvents.DidAddEntity(entity: self), self); if isActive { scene.send(SceneEvents.DidActivateEntity(entity: self), self) }; scene.motions += motions.filter { !$0.isComplete }; for kid in kids { kid.enter(scene) } }
  func leave() { guard let scene else { return }; scene.links.isStale = true; for kid in kids { kid.leave() }; if isActive { scene.send(SceneEvents.WillDeactivateEntity(entity: self), self) }; scene.send(SceneEvents.WillRemoveEntity(entity: self), self); scene.motions.removeAll { $0.entity === self } }
  open func findEntity(named name: String) -> Entity? { if self.name == name { return self }; for kid in kids { if let found = kid.findEntity(named: name) { return found } }; return nil }
  func walk(_ visit: (Entity) -> Void) { visit(self); for kid in kids { kid.walk(visit) } }

  public var isEnabled = true { didSet { node.isHidden = !isEnabled; if oldValue != isEnabled, let scene { walk { one in if isEnabled ? one.isActive : one.isEnabled { isEnabled ? scene.send(SceneEvents.DidActivateEntity(entity: one), one) : scene.send(SceneEvents.WillDeactivateEntity(entity: one), one) } }; scene.wake() } } }
  public var isEnabledInHierarchy: Bool { isEnabled && (parent?.isEnabledInHierarchy ?? true) }
  public var isActive: Bool { scene != nil && isEnabledInHierarchy && isAnchored }
  public var isAnchored: Bool { scene != nil }
  public var anchor: (any HasAnchoring)? { self as? any HasAnchoring ?? parent?.anchor }

  open func clone(recursive: Bool) -> Self {
    let new = type(of: self).init(); new.name = name; new.isEnabled = isEnabled; new.transform = transform; new.parts = [:]; for one in parts.values { new.put(one) }; if let bones { new.setJoints(bones.pose) }; if !forms.isEmpty { new.forms = forms }; new.library = library
    if recursive { new.kids.forEach { $0.removeFromParent() }; for kid in kids { new.addChild(kid.clone(recursive: true)) } }
    new.didClone(from: self); return new
  }
  open func didClone(from source: Entity) {}

  // MARK: Where it is
  private var own = Transform()
  /// Physics moves the node, so a body that moves is asked where it is.
  open var transform: Transform {
    get { guard let body = node.physicsBody, body.type != .static, home != nil || parent != nil else { return own }; var now = Transform(matrix: node.presentation.simdTransform); now.scale = own.scale; return now }
    set { own = newValue; node.simdPosition = newValue.translation; node.simdOrientation = newValue.rotation; node.simdScale = newValue.scale; node.physicsBody?.resetTransform(); scene?.wake() }
  }
  public var position: SIMD3<Float> { get { transform.translation } set { transform.translation = newValue } }
  public var orientation: simd_quatf { get { transform.rotation } set { transform.rotation = newValue } }
  public var scale: SIMD3<Float> { get { transform.scale } set { transform.scale = newValue } }
  /// From this entity to `other`, or to the world
  public func transformMatrix(relativeTo other: Entity?) -> float4x4 {
    if other === self { return matrix_identity_float4x4 }; if let parent, other === parent { return transform.matrix }
    var m = transform.matrix, up = parent; while let one = up { m = one.transform.matrix * m; up = one.parent }
    return other.map { $0.transformMatrix(relativeTo: nil).inverse * m } ?? m
  }
  public func setTransformMatrix(_ m: float4x4, relativeTo other: Entity?) {
    if other === self { transform.matrix = transform.matrix * m; return }; if let parent, other === parent { transform.matrix = m; return }
    let world = (other?.transformMatrix(relativeTo: nil) ?? matrix_identity_float4x4) * m; transform.matrix = (parent?.transformMatrix(relativeTo: nil).inverse ?? matrix_identity_float4x4) * world
  }
  private func at(_ other: Entity?) -> Transform { Transform(matrix: transformMatrix(relativeTo: other)) }
  public func position(relativeTo other: Entity?) -> SIMD3<Float> { transformMatrix(relativeTo: other).place }
  public func orientation(relativeTo other: Entity?) -> simd_quatf { at(other).rotation }
  public func scale(relativeTo other: Entity?) -> SIMD3<Float> { at(other).scale }
  private func change(_ other: Entity?, _ edit: (inout Transform) -> Void) { if let parent, other === parent { edit(&transform) } else { var t = at(other); edit(&t); setTransformMatrix(t.matrix, relativeTo: other) } }
  public func setPosition(_ p: SIMD3<Float>, relativeTo other: Entity?) { change(other) { $0.translation = p } }
  public func setOrientation(_ q: simd_quatf, relativeTo other: Entity?) { change(other) { $0.rotation = q } }
  public func setScale(_ s: SIMD3<Float>, relativeTo other: Entity?) { change(other) { $0.scale = s } }
  private func way(_ other: Entity?) -> float4x4 { transformMatrix(relativeTo: other) }
  public func convert(position p: SIMD3<Float>, from other: Entity?) -> SIMD3<Float> { way(other).inverse.point(p) }
  public func convert(position p: SIMD3<Float>, to other: Entity?) -> SIMD3<Float> { way(other).point(p) }
  public func convert(direction p: SIMD3<Float>, from other: Entity?) -> SIMD3<Float> { way(other).inverse.direction(p) }
  public func convert(direction p: SIMD3<Float>, to other: Entity?) -> SIMD3<Float> { way(other).direction(p) }
  public func convert(normal p: SIMD3<Float>, from other: Entity?) -> SIMD3<Float> { simd_normalize(way(other).transpose.direction(p)) }
  public func convert(normal p: SIMD3<Float>, to other: Entity?) -> SIMD3<Float> { simd_normalize(way(other).inverse.transpose.direction(p)) }
  public func convert(transform t: Transform, from other: Entity?) -> Transform { Transform(matrix: way(other).inverse * t.matrix) }
  public func convert(transform t: Transform, to other: Entity?) -> Transform { Transform(matrix: way(other) * t.matrix) }

  public enum ForwardDirection: Hashable, Sendable { case negativeZ, positiveZ }
  /// Turns the entity's front, its negative z axis, to a point. The scale stays.
  public func look(at target: SIMD3<Float>, from place: SIMD3<Float>, upVector up: SIMD3<Float> = [0, 1, 0], relativeTo other: Entity?, forward: ForwardDirection = .negativeZ) {
    let away = forward == .negativeZ ? place - target : target - place; guard simd_length(away) > 0 else { setPosition(place, relativeTo: other); return }
    let z = simd_normalize(away); var x = simd_cross(up, z); if simd_length(x) < 1e-6 { x = simd_cross(abs(z.x) < 0.9 ? [1, 0, 0] : [0, 0, 1], z) }; x = simd_normalize(x)
    let t = Transform(scale: scale(relativeTo: other), rotation: simd_quatf(simd_float3x3(columns: (x, simd_cross(z, x), z))), translation: place); setTransformMatrix(t.matrix, relativeTo: other)
  }
  public func visualBounds(recursive: Bool = true, relativeTo other: Entity?, excludeInactive: Bool = false) -> BoundingBox {
    var box = BoundingBox.empty; let base = other?.transformMatrix(relativeTo: nil).inverse ?? matrix_identity_float4x4
    func add(_ one: Entity) {
      if excludeInactive, !one.isEnabled { return }
      if let model = one.components[ModelComponent.self] { box.formUnion(model.mesh.bounds.transformed(by: base * one.transformMatrix(relativeTo: nil))) }; if recursive { one.kids.forEach(add) }
    }
    add(self); return box
  }
  /// A box around each model, as Apple's do
  open func generateCollisionShapes(recursive: Bool) {
    if let model = components[ModelComponent.self] { let b = model.mesh.bounds; components.set(CollisionComponent(shapes: [.generateBox(size: b.extents).offsetBy(translation: b.center)])) }
    if recursive { kids.forEach { $0.generateCollisionShapes(recursive: true) } }
  }

  // MARK: Movement: see Motion.swift
  var motions: [AnimationPlaybackController] = [], library: [AnimationResource] = []
  open var availableAnimations: [AnimationResource] { library }
  /// Values that animations can change by name, `entity.parameters["speed"] = BindableValue(1)`
  public var parameters = ParameterSet()

  // MARK: Files
  // See Models.swift.
  public convenience init(named name: String, in bundle: Bundle? = nil) async throws { self.init(); let url = try ModelFile.find(name, bundle); take(try await ModelFile.open(url, name, asOne: self is ModelEntity)) }
  public convenience init(contentsOf url: URL, withName name: String? = nil) async throws { self.init(); take(try await ModelFile.open(url, name, asOne: self is ModelEntity)) }
  public static func load(named name: String, in bundle: Bundle? = nil) throws -> Entity { try ModelFile.open(ModelFile.find(name, bundle), name) }
  public static func load(contentsOf url: URL, withName name: String? = nil) throws -> Entity { try ModelFile.open(url, name) }
  public static func loadModel(named name: String, in bundle: Bundle? = nil) throws -> ModelEntity { try ModelFile.openModel(ModelFile.find(name, bundle)) }
  public static func loadModel(contentsOf url: URL, withName name: String? = nil) throws -> ModelEntity { try ModelFile.openModel(url) }
  public static func loadAnchor(named name: String, in bundle: Bundle? = nil) throws -> AnchorEntity { let a = AnchorEntity(); a.addChild(try load(named: name, in: bundle)); return a }
  public static func loadAnchor(contentsOf url: URL, withName name: String? = nil) throws -> AnchorEntity { let a = AnchorEntity(); a.addChild(try load(contentsOf: url, withName: name)); return a }
  public static func loadAsync(named name: String, in bundle: Bundle? = nil) -> LoadRequest<Entity> { .init { try await Entity(named: name, in: bundle) } }
  public static func loadAsync(contentsOf url: URL, withName name: String? = nil) -> LoadRequest<Entity> { .init { try await Entity(contentsOf: url, withName: name) } }
  public static func loadModelAsync(named name: String, in bundle: Bundle? = nil) -> LoadRequest<ModelEntity> { .init { try await ModelEntity(named: name, in: bundle) } }
  public static func loadModelAsync(contentsOf url: URL, withName name: String? = nil) -> LoadRequest<ModelEntity> { .init { try await ModelEntity(contentsOf: url, withName: name) } }
  public static func loadAnchorAsync(named name: String, in bundle: Bundle? = nil) -> LoadRequest<AnchorEntity> { .init { let e = try await Entity(named: name, in: bundle), a = AnchorEntity(); a.addChild(e); return a } }
  public static func loadAnchorAsync(contentsOf url: URL, withName name: String? = nil) -> LoadRequest<AnchorEntity> { .init { let e = try await Entity(contentsOf: url, withName: name), a = AnchorEntity(); a.addChild(e); return a } }
  /// Becomes what a file holds
  private func take(_ other: Entity) { name = other.name; transform = other.transform; for one in other.parts.values { put(one) }; if let b = other.bones { setJoints(b.pose) }; for kid in other.kids { addChild(kid) }; library = other.library }

  public struct ChildCollection: RandomAccessCollection {
    let entity: Entity
    public var startIndex: Int { 0 }
    public var endIndex: Int { entity.kids.count }
    public subscript(i: Int) -> Entity { entity.kids[i] }
    public func append(_ child: Entity, preservingWorldTransform keep: Bool = false) { entity.addChild(child, preservingWorldTransform: keep) }
    public func append<S: Sequence>(contentsOf all: S, preservingWorldTransforms keep: Bool = false) where S.Element: Entity { for one in all { entity.addChild(one, preservingWorldTransform: keep) } }
    public func insert(_ child: Entity, beforeIndex i: Int, preservingWorldTransform keep: Bool = false) { entity.insert(child, i, keep) }
    public func remove(_ child: Entity, preservingWorldTransform keep: Bool = false) { entity.removeChild(child, preservingWorldTransform: keep) }
    public func remove(at i: Int, preservingWorldTransform keep: Bool = false) { entity.removeChild(entity.kids[i], preservingWorldTransform: keep) }
    public func removeAll(preservingWorldTransforms keep: Bool = false) { for one in entity.kids { entity.removeChild(one, preservingWorldTransform: keep) } }
    public func removeAll(where test: (Entity) throws -> Bool, preservingWorldTransforms keep: Bool = false) rethrows { for one in entity.kids where try test(one) { entity.removeChild(one, preservingWorldTransform: keep) } }
    public func replaceAll<S: Sequence>(_ all: S, preservingWorldTransforms keep: Bool = false) where S.Element: Entity { removeAll(); append(contentsOf: all, preservingWorldTransforms: keep) }
  }
}
extension ObjectIdentifier { fileprivate static func < (a: Self, b: Self) -> Bool { UInt(bitPattern: a) < UInt(bitPattern: b) } }
extension Entity: HasHierarchy, HasTransform, HasSynchronization {}

public final class LoadRequest<Output>: Publisher, @unchecked Sendable {
  public typealias Failure = any Error
  private let make: @MainActor () async throws -> Output
  private let lock = NSLock()
  private var done: Result<Output, any Error>?, waiting: [(Result<Output, any Error>) -> Void] = [], runs = false
  init(_ make: @escaping @MainActor () async throws -> Output) { self.make = make }
  private func ask(_ then: @escaping (Result<Output, any Error>) -> Void) {
    lock.lock(); if let done { lock.unlock(); then(done); return }; waiting.append(then); let first = !runs; runs = true; lock.unlock(); guard first else { return }
    Task { @MainActor in
      let r: Result<Output, any Error>; do { r = .success(try await make()) } catch { r = .failure(error) }
      let all = lock.withLock { done = r; defer { waiting = [] }; return waiting }; all.forEach { $0(r) }
    }
  }
  public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == any Error { Deferred { Future { answer in self.ask { answer($0) } } }.receive(subscriber: subscriber) }
}

// MARK: Models
public struct ModelComponent: Component, Visible, @unchecked Sendable {
  public var mesh: MeshResource, materials: [any Material], boundsMargin: Float = 0
  public init(mesh: MeshResource, materials: [any Material]) { self.mesh = mesh; self.materials = materials }
  func show(on entity: Entity) { let g = mesh.geometry.copy() as! SCNGeometry; g.materials = materials.isEmpty ? [missing()] : materials.map { $0._node() }; entity.node.geometry = g
    if let skin = mesh.skin {
      if entity.bones?.mesh !== mesh { let old = entity.bones; old?.leave(); let new = Bones(mesh, skin, on: entity); if let old, old.joints.map(\.name) == new.joints.map(\.name) { new.pose = old.pose; new.apply() }; entity.bones = new }
      entity.node.skinner = entity.bones!.skinner
    } else if let old = entity.bones { old.leave(); entity.bones = nil; entity.node.skinner = nil }
    if !mesh.forms.isEmpty { let m = SCNMorpher(); m.targets = mesh.targets; entity.node.morpher = m; let old = entity.forms; entity.forms = old.count == mesh.forms.count ? old : Array(repeating: 0, count: mesh.forms.count) } else if entity.node.morpher != nil { entity.node.morpher = nil; entity.forms = [] }
    guard mesh.source != nil else { return }
    mesh.shownOn[ObjectIdentifier(entity)] = { [weak entity, weak mesh] in
      guard let entity, let mesh, let now = entity.components[ModelComponent.self], now.mesh === mesh else { return false }; now.show(on: entity); return true
    }
  }
  static func hide(on entity: Entity) { entity.node.geometry = nil; entity.node.skinner = nil; entity.node.morpher = nil; entity.bones?.leave(); entity.bones = nil; entity.forms = [] }
  /// A model without a material is striped in Apple's RealityKit too, in pink.
  private func missing() -> SCNMaterial { let m = SCNMaterial(); m.lightingModel = .constant; m.diffuse.contents = UIColor.magenta; return m }
}
public struct OpacityComponent: Component, Visible, Sendable {
  public var opacity: Float
  public init(opacity: Float = 1) { self.opacity = opacity }
  func show(on entity: Entity) { entity.node.opacity = CGFloat(opacity) }
  static func hide(on entity: Entity) { entity.node.opacity = 1 }
}
/// Always turned to the camera, by `blendFactor` of the way
public struct BillboardComponent: Component, Visible, Sendable {
  public var blendFactor: Float = 1
  public init() {}
  func show(on entity: Entity) { let c = SCNBillboardConstraint(); c.influenceFactor = CGFloat(blendFactor); entity.node.constraints = [c] }
  static func hide(on entity: Entity) { entity.node.constraints = nil }
}
@preconcurrency @MainActor public protocol HasModel: HasTransform {}
extension HasModel { public var model: ModelComponent? { get { components[ModelComponent.self] } set { components[ModelComponent.self] = newValue } } }

@preconcurrency @MainActor open class ModelEntity: Entity, HasModel, HasPhysics, @unchecked Sendable {
  public required init() { super.init() }
  public convenience init(mesh: MeshResource, materials: [any Material] = []) { self.init(); model = ModelComponent(mesh: mesh, materials: materials) }
  public convenience init(mesh: MeshResource, materials: [any Material] = [], collisionShape: ShapeResource, mass: Float) { self.init(mesh: mesh, materials: materials, collisionShapes: [collisionShape], mass: mass) }
  public convenience init(mesh: MeshResource, materials: [any Material] = [], collisionShapes: [ShapeResource], mass: Float) {
    self.init(mesh: mesh, materials: materials); collision = CollisionComponent(shapes: collisionShapes); physicsBody = PhysicsBodyComponent(shapes: collisionShapes, mass: mass, mode: mass == 0 ? .static : .dynamic)
  }
}

// MARK: Anchors
public struct AnchoringComponent: Component, Equatable, @unchecked Sendable {
  public enum Target: Hashable, @unchecked Sendable {
    public struct Alignment: OptionSet, Hashable, Sendable { public let rawValue: UInt8; public init(rawValue: UInt8) { self.rawValue = rawValue }; public static let horizontal = Self(rawValue: 1), vertical = Self(rawValue: 2), slanted = Self(rawValue: 4), any: Self = [.horizontal, .vertical, .slanted] }
    public struct Classification: OptionSet, Hashable, Sendable { public let rawValue: UInt64; public init(rawValue: UInt64) { self.rawValue = rawValue }; public static let wall = Self(rawValue: 1), floor = Self(rawValue: 2), ceiling = Self(rawValue: 4), table = Self(rawValue: 8), seat = Self(rawValue: 16), any = Self(rawValue: .max) }
    public enum Chirality: Hashable, Sendable { case either, left, right }
    public struct HandLocation: Hashable, Sendable { let name: String; public static let wrist = Self(name: "wrist"), palm = Self(name: "palm"), thumbTip = Self(name: "thumbTip"), indexFingerTip = Self(name: "indexFingerTip"), aboveHand = Self(name: "aboveHand") }
    case world(transform: float4x4), camera, face, body, head
    case plane(Alignment, classification: Classification, minimumBounds: SIMD2<Float>)
    case image(group: String, name: String), object(group: String, name: String), anchor(identifier: UUID), hand(Chirality, location: HandLocation)
    public static func plane(_ a: Alignment) -> Target { .plane(a, classification: .any, minimumBounds: [0, 0]) }
  }
  public struct TrackingMode: Hashable, Sendable { let name: String; public static let continuous = Self(name: "continuous"), once = Self(name: "once"), predicted = Self(name: "predicted") }
  public enum PhysicsSimulation: Hashable, Sendable { case isolated, none }
  public let target: Target
  public var trackingMode: TrackingMode, physicsSimulation: PhysicsSimulation
  public init(_ target: Target, trackingMode: TrackingMode = .continuous, physicsSimulation: PhysicsSimulation = .isolated) { self.target = target; self.trackingMode = trackingMode; self.physicsSimulation = physicsSimulation }
}
@preconcurrency @MainActor public protocol HasAnchoring: HasTransform {}
extension HasAnchoring {
  public var anchoring: AnchoringComponent { get { components[AnchoringComponent.self] ?? .init(.world(transform: matrix_identity_float4x4)) } set { components[AnchoringComponent.self] = newValue } }
  public var anchorIdentifier: UUID? { if case .anchor(let id) = anchoring.target { id } else { nil } }
  public func reanchor(_ target: AnchoringComponent.Target, preservingWorldTransform keep: Bool = true) { let world = transformMatrix(relativeTo: nil); anchoring = .init(target); if case .world(let m) = target, !keep { transform.matrix = m } else if keep { setTransformMatrix(world, relativeTo: nil) } }
}
/// There is no camera and no sensor, as in Apple's simulator, so what waits for a plane, an image or a face stands at the origin.
@preconcurrency @MainActor open class AnchorEntity: Entity, HasAnchoring, @unchecked Sendable {
  public required init() { super.init(); anchoring = .init(.world(transform: matrix_identity_float4x4)) }
  public convenience init(_ target: AnchoringComponent.Target, trackingMode: AnchoringComponent.TrackingMode = .continuous, physicsSimulation: AnchoringComponent.PhysicsSimulation = .isolated) { self.init(); anchoring = .init(target, trackingMode: trackingMode, physicsSimulation: physicsSimulation); if case .world(let m) = target { transform.matrix = m } }
  public convenience init(world m: float4x4) { self.init(.world(transform: m)) }
  public convenience init(world p: SIMD3<Float>) { self.init(world: Transform(translation: p).matrix) }
  public convenience init(plane: AnchoringComponent.Target.Alignment, classification: AnchoringComponent.Target.Classification = .any, minimumBounds: SIMD2<Float> = [0, 0]) { self.init(.plane(plane, classification: classification, minimumBounds: minimumBounds)) }
  public convenience init(anchor: ARAnchor) { self.init(.anchor(identifier: anchor.identifier)); transform.matrix = anchor.transform }
  public convenience init(raycastResult: ARRaycastResult) { self.init(world: raycastResult.worldTransform) }
}

// MARK: Cameras and lights
public enum CameraFieldOfViewOrientation: Hashable, Sendable { case vertical, horizontal }
public struct PerspectiveCameraComponent: Component, Visible, Sendable {
  public var near: Float, far: Float, fieldOfViewInDegrees: Float, fieldOfViewOrientation: CameraFieldOfViewOrientation
  public init(near: Float = 0.01, far: Float = .infinity, fieldOfViewInDegrees: Float = 60, fieldOfViewOrientation: CameraFieldOfViewOrientation = .vertical) { self.near = near; self.far = far; self.fieldOfViewInDegrees = fieldOfViewInDegrees; self.fieldOfViewOrientation = fieldOfViewOrientation }
  func show(on entity: Entity) { let c = SCNCamera(); c.zNear = Double(near); c.zFar = far.isFinite ? Double(far) : Double(max(near, 0.01)) * 1e5; c.fieldOfView = CGFloat(fieldOfViewInDegrees); c.projectionDirection = fieldOfViewOrientation == .vertical ? .vertical : .horizontal; entity.node.camera = c }
  static func hide(on entity: Entity) { entity.node.camera = nil }
}
public struct OrthographicCameraComponent: Component, Visible, Sendable {
  public var near: Float = 0.01, far: Float = .infinity, scale: Float = 1, scaleDirection = CameraFieldOfViewOrientation.vertical
  public init() {}
  func show(on entity: Entity) { let c = SCNCamera(); c.usesOrthographicProjection = true; c.orthographicScale = Double(scale); c.zNear = Double(near); c.zFar = far.isFinite ? Double(far) : 1000; c.projectionDirection = scaleDirection == .vertical ? .vertical : .horizontal; entity.node.camera = c }
  static func hide(on entity: Entity) { entity.node.camera = nil }
}
@preconcurrency @MainActor public protocol HasPerspectiveCamera: HasTransform {}
extension HasPerspectiveCamera { public var camera: PerspectiveCameraComponent { get { components[PerspectiveCameraComponent.self] ?? .init() } set { components.set(newValue) } } }
@preconcurrency @MainActor open class PerspectiveCamera: Entity, HasPerspectiveCamera, @unchecked Sendable { public required init() { super.init(); camera = .init() } }

/// What SceneKit makes of a lamp's strength at a distance of one
private let near: Float = 318.30989
/// SceneKit's lights of 1,000 are as bright as RealityKit's 3,142 lux.
private func lamp(_ kind: SCNLight.LightType, _ color: UIColor, _ lux: Float) -> SCNLight { let l = SCNLight(); l.type = kind; l.color = color; l.intensity = CGFloat(lux / .pi); return l }
public struct DirectionalLightComponent: Component, Visible, @unchecked Sendable {
  public typealias Color = UIColor
  public var color: Color, intensity: Float, isRealWorldProxy: Bool
  public init(color: Color = .white, intensity: Float = 2145.7078, isRealWorldProxy: Bool = false) { self.color = color; self.intensity = intensity; self.isRealWorldProxy = isRealWorldProxy }
  func show(on entity: Entity) { entity.node.light = lamp(.directional, color, intensity); entity.components[Shadow.self]?.show(on: entity) }
  static func hide(on entity: Entity) { entity.node.light = nil }
  public struct Shadow: Component, Visible, Sendable {
    public var maximumDistance: Float?, depthBias: Float
    public init(maximumDistance: Float? = 5, depthBias: Float = 1) { self.maximumDistance = maximumDistance; self.depthBias = depthBias }
    func show(on entity: Entity) { guard let l = entity.node.light else { return }; l.castsShadow = true; l.shadowMapSize = CGSize(width: 2048, height: 2048); l.maximumShadowDistance = CGFloat(maximumDistance ?? 100) }
    static func hide(on entity: Entity) { entity.node.light?.castsShadow = false }
  }
}
public struct PointLightComponent: Component, Visible, @unchecked Sendable {
  public typealias Color = UIColor
  public var color: Color, intensity: Float, attenuationRadius: Float, attenuationFalloffExponent: Float = 2
  public init(color: Color = .white, intensity: Float = 26963.76, attenuationRadius: Float = 10) { self.color = color; self.intensity = intensity; self.attenuationRadius = attenuationRadius }
  public init(cgColor: CGColor, intensity: Float = 26963.76, attenuationRadius: Float = 10) { self.init(color: UIColor(cgColor: cgColor), intensity: intensity, attenuationRadius: attenuationRadius) }
  func show(on entity: Entity) { let l = lamp(.omni, color, intensity / (4 * .pi) / near); fade(l, attenuationRadius, attenuationFalloffExponent); entity.node.light = l }
  static func hide(on entity: Entity) { entity.node.light = nil }
}
private func fade(_ l: SCNLight, _ radius: Float, _ power: Float) { l.attenuationStartDistance = 0; l.attenuationEndDistance = CGFloat(radius); l.attenuationFalloffExponent = CGFloat(power) }
public struct SpotLightComponent: Component, Visible, @unchecked Sendable {
  public typealias Color = UIColor
  public var color: Color, intensity: Float, innerAngleInDegrees: Float, outerAngleInDegrees: Float, attenuationRadius: Float, attenuationFalloffExponent: Float = 2
  public init(color: Color = .white, intensity: Float = 6740.94, innerAngleInDegrees: Float = 45, outerAngleInDegrees: Float = 60, attenuationRadius: Float = 10) { self.color = color; self.intensity = intensity; self.innerAngleInDegrees = innerAngleInDegrees; self.outerAngleInDegrees = outerAngleInDegrees; self.attenuationRadius = attenuationRadius }
  func show(on entity: Entity) { let shade = entity.node.light?.castsShadow ?? false, l = lamp(.spot, color, intensity / .pi / near); l.spotInnerAngle = CGFloat(innerAngleInDegrees) * 2; l.spotOuterAngle = CGFloat(outerAngleInDegrees) * 2; l.castsShadow = shade; fade(l, attenuationRadius, attenuationFalloffExponent); entity.node.light = l }
  static func hide(on entity: Entity) { entity.node.light = nil }
  public struct Shadow: Component, Visible, Sendable {
    public init() {}
    func show(on entity: Entity) { entity.node.light?.castsShadow = true }
    static func hide(on entity: Entity) { entity.node.light?.castsShadow = false }
  }
}
@preconcurrency @MainActor public protocol HasDirectionalLight: HasTransform {}
extension HasDirectionalLight {
  public var light: DirectionalLightComponent { get { components[DirectionalLightComponent.self] ?? .init() } set { components.set(newValue) } }
  public var shadow: DirectionalLightComponent.Shadow? { get { components[DirectionalLightComponent.Shadow.self] } set { components[DirectionalLightComponent.Shadow.self] = newValue } }
}
@preconcurrency @MainActor public protocol HasPointLight: HasTransform {}
extension HasPointLight { public var light: PointLightComponent { get { components[PointLightComponent.self] ?? .init() } set { components.set(newValue) } } }
@preconcurrency @MainActor public protocol HasSpotLight: HasTransform {}
extension HasSpotLight {
  public var light: SpotLightComponent { get { components[SpotLightComponent.self] ?? .init() } set { components.set(newValue) } }
  public var shadow: SpotLightComponent.Shadow? { get { components[SpotLightComponent.Shadow.self] } set { components[SpotLightComponent.Shadow.self] = newValue } }
}
@preconcurrency @MainActor open class DirectionalLight: Entity, HasDirectionalLight, @unchecked Sendable { public required init() { super.init(); light = .init() } }
open class PointLight: Entity, HasPointLight { public required init() { super.init(); light = .init() } }
@preconcurrency @MainActor open class SpotLight: Entity, HasSpotLight, @unchecked Sendable { public required init() { super.init(); light = .init() } }
