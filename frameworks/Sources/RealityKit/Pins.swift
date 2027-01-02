// Pins: named places on entities and on the joints of their skeletons. Physics joints that hold two of them together, and entities that follow one.
import Foundation
@_spi(USD) import SceneKit
import simd

public struct GeometricPin: Hashable, @unchecked Sendable {
  public internal(set) weak var entity: Entity?
  public var name: String, offsetPosition: SIMD3<Float>, offsetOrientation: simd_quatf
  var joint: String?
  public init(named name: String, offsetPosition: SIMD3<Float> = .zero, offsetOrientation: simd_quatf = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)) { self.name = name; self.offsetPosition = offsetPosition; self.offsetOrientation = offsetOrientation }
  public init(named name: String, skeletalJointName: String, offsetPosition: SIMD3<Float> = .zero, offsetOrientation: simd_quatf = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)) {
    self.init(named: name, offsetPosition: offsetPosition, offsetOrientation: offsetOrientation); joint = skeletalJointName
  }
  public static func == (a: Self, b: Self) -> Bool { a.entity === b.entity && a.name == b.name && a.joint == b.joint && a.offsetPosition == b.offsetPosition && a.offsetOrientation.vector == b.offsetOrientation.vector }
  public func hash(into hasher: inout Hasher) { hasher.combine(name); hasher.combine(joint); hasher.combine(offsetPosition); hasher.combine(offsetOrientation.vector) }

  /// In the space of its entity. A pin that belongs to none is only its offset.
  @MainActor var place: Transform? {
    var base = matrix_identity_float4x4
    if let joint { guard let entity, let bones = entity.bones, let i = bones.places[joint] else { return nil }; base = entity.node.simdConvertTransform(matrix_identity_float4x4, from: bones.nodes[i]) }
    let all = Transform(matrix: base); return Transform(rotation: (all.rotation * offsetOrientation).normalized, translation: (base * SIMD4(offsetPosition, 1)).xyz)
  }
  @MainActor public var position: SIMD3<Float>? { place?.translation }
  @MainActor public var orientation: simd_quatf? { place?.rotation }
  @MainActor public func position(relativeTo other: Entity?) -> SIMD3<Float>? { place.map { p in entity.map { $0.convert(position: p.translation, to: other) } ?? p.translation } }
  @MainActor public func orientation(relativeTo other: Entity?) -> simd_quatf? { place.map { p in entity.map { $0.convert(transform: p, to: other).rotation.normalized } ?? p.rotation } }
}
extension SIMD4<Float> { fileprivate var xyz: SIMD3<Float> { SIMD3(x, y, z) } }

public struct GeometricPinsComponent: Component, @unchecked Sendable {
  public private(set) var pins: Set<GeometricPin> = []
  public init() {}
  public mutating func set(pin: GeometricPin) { removePin(named: pin.name); pins.insert(pin) }
  @discardableResult public mutating func removePin(named name: String) -> GeometricPin? { pins.first { $0.name == name }.flatMap { pins.remove($0) } }
  public subscript(name: String) -> GeometricPin? { pins.first { $0.name == name } }
}
@MainActor public struct EntityGeometricPins: @preconcurrency Sequence {
  public let entity: Entity
  public typealias Element = GeometricPin
  public struct Iterator: IteratorProtocol { var rest: [GeometricPin]; public mutating func next() -> GeometricPin? { rest.isEmpty ? nil : rest.removeFirst() } }
  private var all: [GeometricPin] { (entity.components[GeometricPinsComponent.self]?.pins ?? []).sorted { $0.name < $1.name }.map { var one = $0; one.entity = entity; return one } }
  public var count: Int { all.count }
  public var isEmpty: Bool { all.isEmpty }
  public func makeIterator() -> Iterator { Iterator(rest: all) }
  public subscript(name: String) -> GeometricPin? { all.first { $0.name == name } }
  public func remove(named name: String) { guard var c = entity.components[GeometricPinsComponent.self], c.removePin(named: name) != nil else { return }; entity.components.set(c) }
  private func add(_ pin: GeometricPin) -> GeometricPin { var pin = pin; pin.entity = entity; var c = entity.components[GeometricPinsComponent.self] ?? .init(); c.set(pin: pin); entity.components.set(c); return pin }
  @discardableResult public func set(named name: String, position: SIMD3<Float> = .zero, orientation: simd_quatf = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)) -> GeometricPin { add(.init(named: name, offsetPosition: position, offsetOrientation: orientation)) }
  @discardableResult public func set(named name: String, position: SIMD3<Float> = .zero, orientation: simd_quatf = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1), relativeTo other: Entity?) -> GeometricPin {
    let here = entity.convert(transform: Transform(rotation: orientation, translation: position), from: other); return add(.init(named: name, offsetPosition: here.translation, offsetOrientation: here.rotation.normalized))
  }
  @discardableResult public func set(named name: String, skeletalJointName: String, position: SIMD3<Float> = .zero, orientation: simd_quatf = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)) -> GeometricPin { add(.init(named: name, skeletalJointName: skeletalJointName, offsetPosition: position, offsetOrientation: orientation)) }
}

// MARK: Following a pin
public struct AttachedTransformComponent: Component, Visible, @unchecked Sendable {
  public var source: GeometricPin?, target: GeometricPin
  public init(source: GeometricPin? = nil, target: GeometricPin) { self.source = source; self.target = target }
  func show(on entity: Entity) { Links.used = true; entity.scene?.links.isStale = true; entity.follow() }
  static func hide(on entity: Entity) { entity.scene?.links.isStale = true }
}
extension Entity {
  public var pins: EntityGeometricPins { EntityGeometricPins(entity: self) }
  public func attach(_ source: GeometricPin? = nil, to target: GeometricPin) { components.set(AttachedTransformComponent(source: source, target: target)) }
  func follow() { guard let c = parts[ObjectIdentifier(AttachedTransformComponent.self)] as? AttachedTransformComponent, c.target.entity != nil else { return }; var source = c.source ?? GeometricPin(named: ""); source.entity = self; move(source, to: c.target) }
  @discardableResult fileprivate func move(_ source: GeometricPin, to target: GeometricPin) -> float4x4? {
    guard let at = target.position(relativeTo: nil), let turn = target.orientation(relativeTo: nil), let from = source.position(relativeTo: nil), let way = source.orientation(relativeTo: nil) else { return nil }
    let add = (turn * way.inverse).normalized, here = Transform(matrix: transformMatrix(relativeTo: nil)), old = transform
    setPosition(at + add.act(here.translation - from), relativeTo: nil); setOrientation((add * here.rotation).normalized, relativeTo: nil); return transform.matrix * old.matrix.inverse
  }
}
extension HasTransform { @discardableResult public func align(_ originPin: GeometricPin, to targetPin: GeometricPin) -> float4x4? { originPin.entity === self ? move(originPin, to: targetPin) : nil } }

// MARK: Physics joints
public protocol PhysicsJoint: Equatable {
  var pin0: GeometricPin { get set }
  var pin1: GeometricPin { get set }
  var checksForInternalCollisions: Bool { get }
}
/// The ways that are free, held or kept in a range, and what the physics engine makes of it
private protocol Link { var kind: SCNPhysicsFrameJoint.Kind { get } }
extension PhysicsJoint {
  /// It moves something, and both of its entities are in a scene.
  @MainActor public var isActive: Bool {
    guard let a = pin0.entity, let b = pin1.entity, a !== b, a.isActive, b.isActive, a.scene != nil, a.scene === b.scene, let x = a.node.physicsBody, let y = b.node.physicsBody else { return false }; return x.type == .dynamic || y.type == .dynamic
  }
  /// The joint goes to the nearest parent of the first entity that has joints, or else to the top one.
  @discardableResult @MainActor public func addToSimulation() throws -> Entity {
    guard var at = pin0.entity, pin1.entity != nil else { throw CocoaError(.keyValueValidation, userInfo: [NSLocalizedDescriptionKey: "A physics joint needs two pins that belong to entities."]) }
    while !at.components.has(PhysicsJointsComponent.self), !at.components.has(PhysicsSimulationComponent.self), let up = at.parent { at = up }
    var c = at.components[PhysicsJointsComponent.self] ?? .init(); c.joints.append(self); at.components.set(c); return at
  }
}
private func six(_ x: PhysicsCustomJoint.MotionLimit, _ y: PhysicsCustomJoint.MotionLimit, _ z: PhysicsCustomJoint.MotionLimit, _ ax: PhysicsCustomJoint.MotionLimit, _ ay: PhysicsCustomJoint.MotionLimit, _ az: PhysicsCustomJoint.MotionLimit) -> SCNPhysicsFrameJoint.Kind {
  let all = [x, y, z, ax, ay, az].map { switch $0 { case .fixed: (Float(0), Float(0)); case .range(let r): (r.lowerBound, r.upperBound); case .unlimited: (Float(1), Float(-1)) } }; return .six(low: all.map(\.0), high: all.map(\.1))
}
/// A hinge around the x axis of its pins
public struct PhysicsRevoluteJoint: PhysicsJoint, Link, @unchecked Sendable {
  public var pin0: GeometricPin, pin1: GeometricPin, angularLimit: ClosedRange<Float>?, checksForInternalCollisions: Bool
  public init(pin0: GeometricPin, pin1: GeometricPin, angularLimit: ClosedRange<Float>? = nil, checksForInternalCollisions: Bool = false) { self.pin0 = pin0; self.pin1 = pin1; self.angularLimit = angularLimit; self.checksForInternalCollisions = checksForInternalCollisions }
  var kind: SCNPhysicsFrameJoint.Kind { six(.fixed, .fixed, .fixed, angularLimit.map { .range($0) } ?? .unlimited, .fixed, .fixed) }
}
/// A drawer along the x axis of its pins
public struct PhysicsPrismaticJoint: PhysicsJoint, Link, @unchecked Sendable {
  public var pin0: GeometricPin, pin1: GeometricPin, linearLimit: ClosedRange<Float>?, checksForInternalCollisions: Bool
  public init(pin0: GeometricPin, pin1: GeometricPin, linearLimit: ClosedRange<Float>? = nil, checksForInternalCollisions: Bool = false) { self.pin0 = pin0; self.pin1 = pin1; self.linearLimit = linearLimit; self.checksForInternalCollisions = checksForInternalCollisions }
  var kind: SCNPhysicsFrameJoint.Kind { six(linearLimit.map { .range($0) } ?? .unlimited, .fixed, .fixed, .fixed, .fixed, .fixed) }
}
/// A ball in its socket, with a cone around the x axis of the first pin when it has limits
public struct PhysicsSphericalJoint: PhysicsJoint, Link, @unchecked Sendable {
  public var pin0: GeometricPin, pin1: GeometricPin, angularLimitInYZ: (Float, Float)?, checksForInternalCollisions: Bool
  public init(pin0: GeometricPin, pin1: GeometricPin, angularLimitInYZ: (Float, Float)? = nil, checksForInternalCollisions: Bool = false) { self.pin0 = pin0; self.pin1 = pin1; self.angularLimitInYZ = angularLimitInYZ; self.checksForInternalCollisions = checksForInternalCollisions }
  public static func == (a: Self, b: Self) -> Bool { a.pin0 == b.pin0 && a.pin1 == b.pin1 && a.checksForInternalCollisions == b.checksForInternalCollisions && a.angularLimitInYZ?.0 == b.angularLimitInYZ?.0 && a.angularLimitInYZ?.1 == b.angularLimitInYZ?.1 }
  var kind: SCNPhysicsFrameJoint.Kind { angularLimitInYZ.map { .cone(y: $0.0, z: $0.1) } ?? six(.fixed, .fixed, .fixed, .unlimited, .unlimited, .unlimited) }
}
public struct PhysicsCustomJoint: PhysicsJoint, Link, @unchecked Sendable {
  public enum MotionLimit: Sendable, Equatable { case fixed, range(ClosedRange<Float>), unlimited }
  public var pin0: GeometricPin, pin1: GeometricPin, checksForInternalCollisions: Bool
  public var linearMotionAlongX: MotionLimit, linearMotionAlongY: MotionLimit, linearMotionAlongZ: MotionLimit, angularMotionAroundX: MotionLimit, angularMotionAroundY: MotionLimit, angularMotionAroundZ: MotionLimit
  public init(pin0: GeometricPin, pin1: GeometricPin, linearMotionAlongX: MotionLimit = .fixed, linearMotionAlongY: MotionLimit = .fixed, linearMotionAlongZ: MotionLimit = .fixed, angularMotionAroundX: MotionLimit = .fixed, angularMotionAroundY: MotionLimit = .fixed, angularMotionAroundZ: MotionLimit = .fixed, checksForInternalCollisions: Bool = false) {
    self.pin0 = pin0; self.pin1 = pin1; self.linearMotionAlongX = linearMotionAlongX; self.linearMotionAlongY = linearMotionAlongY; self.linearMotionAlongZ = linearMotionAlongZ
    self.angularMotionAroundX = angularMotionAroundX; self.angularMotionAroundY = angularMotionAroundY; self.angularMotionAroundZ = angularMotionAroundZ; self.checksForInternalCollisions = checksForInternalCollisions
  }
  var kind: SCNPhysicsFrameJoint.Kind { six(linearMotionAlongX, linearMotionAlongY, linearMotionAlongZ, angularMotionAroundX, angularMotionAroundY, angularMotionAroundZ) }
}
/// A rope, or a rod when both limits are the same
public struct PhysicsDistanceJoint: PhysicsJoint, Link, @unchecked Sendable {
  public var pin0: GeometricPin, pin1: GeometricPin, distanceLimit: ClosedRange<Float>, tolerance: Float = 0, checksForInternalCollisions: Bool
  public init(pin0: GeometricPin, pin1: GeometricPin, distanceLimit: ClosedRange<Float>, checksForInternalCollisions: Bool = false) { self.pin0 = pin0; self.pin1 = pin1; self.distanceLimit = distanceLimit; self.checksForInternalCollisions = checksForInternalCollisions }
  var kind: SCNPhysicsFrameJoint.Kind { let t = max(0, tolerance), low = max(0, distanceLimit.lowerBound * (1 - t)); return .distance(low...max(low, distanceLimit.upperBound * (1 + t))) }
}
public struct PhysicsFixedJoint: PhysicsJoint, Link, @unchecked Sendable {
  public var pin0: GeometricPin, pin1: GeometricPin
  public let checksForInternalCollisions = false
  public init(pin0: GeometricPin, pin1: GeometricPin) { self.pin0 = pin0; self.pin1 = pin1 }
  var kind: SCNPhysicsFrameJoint.Kind { six(.fixed, .fixed, .fixed, .fixed, .fixed, .fixed) }
}
public struct PhysicsJoints: RandomAccessCollection, RangeReplaceableCollection, ExpressibleByArrayLiteral, @unchecked Sendable {
  private var all: [any PhysicsJoint]
  public init() { all = [] }
  public init(_ sequence: any Sequence<any PhysicsJoint>) { all = Array(sequence) }
  public init(arrayLiteral joints: any PhysicsJoint...) { all = joints }
  public var startIndex: Int { 0 }
  public var endIndex: Int { all.count }
  public subscript(i: Int) -> any PhysicsJoint { all[i] }
  public mutating func replaceSubrange<C: Collection>(_ range: Range<Int>, with new: C) where C.Element == any PhysicsJoint { all.replaceSubrange(range, with: new) }
}
public struct PhysicsJointsComponent: Component, Visible, @unchecked Sendable {
  public var joints = PhysicsJoints()
  public init() {}
  func show(on entity: Entity) { Links.used = true; entity.scene?.links.isStale = true }
  static func hide(on entity: Entity) { entity.scene?.links.isStale = true }
}

/// The joints of a scene and the entities that follow pins. They are looked up again when a body, a component or the tree changes.
@MainActor final class Links {
  /// No app that has neither pays for looking.
  nonisolated(unsafe) static var used = false
  private struct Held { var joint: any PhysicsJoint, a: SCNPhysicsBody, b: SCNPhysicsBody, scale: [SIMD3<Float>], made: SCNPhysicsFrameJoint }
  private var held: [Held] = [], followers: [Entity] = []
  nonisolated(unsafe) var isStale = true
  nonisolated init() {}
  var isBusy: Bool { Self.used && (isStale || !followers.isEmpty) }
  func update(_ scene: Scene, _ roots: [any HasAnchoring]) {
    guard Self.used else { return }; if isStale { isStale = false; gather(scene, roots) }; for one in followers { one.follow() }
  }
  private func gather(_ scene: Scene, _ roots: [any HasAnchoring]) {
    var joints: [any PhysicsJoint] = []; followers = []
    for root in roots { root.walk { if let c = $0.parts[ObjectIdentifier(PhysicsJointsComponent.self)] as? PhysicsJointsComponent { joints += c.joints }; if $0.parts[ObjectIdentifier(AttachedTransformComponent.self)] != nil { followers.append($0) } } }
    var old = held; held = []; let world = scene.stage.physicsWorld
    for joint in joints where joint.isActive {
      guard let link = joint as? any Link, let a = joint.pin0.entity, let b = joint.pin1.entity, let x = a.node.physicsBody, let y = b.node.physicsBody, let p = joint.pin0.place, let q = joint.pin1.place else { continue }
      let scale = [a.scale(relativeTo: nil), b.scale(relativeTo: nil)]
      if let i = old.firstIndex(where: { $0.a === x && $0.b === y && $0.scale == scale && same($0.joint, joint) }) { held.append(old.remove(at: i)); continue }
      // Bodies have the size of their shapes, but no scale of their own.
      func frame(_ t: Transform, _ s: SIMD3<Float>) -> float4x4 { Transform(rotation: t.rotation, translation: t.translation * s).matrix }
      held.append(Held(joint: joint, a: x, b: y, scale: scale, made: SCNPhysicsFrameJoint(x, frame(p, scale[0]), y, frame(q, scale[1]), link.kind, touch: joint.checksForInternalCollisions)))
      world.addBehavior(held.last!.made)
    }
    for one in old { world.removeBehavior(one.made) }
  }
  private func same(_ a: any PhysicsJoint, _ b: any PhysicsJoint) -> Bool { func equal<T: PhysicsJoint>(_ x: T) -> Bool { x == b as? T }; return equal(a) }
}
