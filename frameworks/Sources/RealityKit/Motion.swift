import SceneKit
import SwiftUI

// MARK: Values that can move
public protocol BindableData {}
public protocol AnimatableData: BindableData { static func _mix(_ a: Self, _ b: Self, _ t: Float) -> Self; static func _add(_ a: Self, _ b: Self) -> Self; static var _none: Self { get } }
extension Float: AnimatableData { public static func _mix(_ a: Self, _ b: Self, _ t: Float) -> Self { a + (b - a) * t }; public static func _add(_ a: Self, _ b: Self) -> Self { a + b }; public static var _none: Self { 0 } }
extension Double: AnimatableData { public static func _mix(_ a: Self, _ b: Self, _ t: Float) -> Self { a + (b - a) * Double(t) }; public static func _add(_ a: Self, _ b: Self) -> Self { a + b }; public static var _none: Self { 0 } }
extension SIMD2: BindableData, AnimatableData where Scalar == Float { public static func _mix(_ a: Self, _ b: Self, _ t: Float) -> Self { a + (b - a) * t }; public static func _add(_ a: Self, _ b: Self) -> Self { a + b }; public static var _none: Self { .zero } }
extension SIMD3: BindableData, AnimatableData where Scalar == Float { public static func _mix(_ a: Self, _ b: Self, _ t: Float) -> Self { a + (b - a) * t }; public static func _add(_ a: Self, _ b: Self) -> Self { a + b }; public static var _none: Self { .zero } }
extension SIMD4: BindableData, AnimatableData where Scalar == Float { public static func _mix(_ a: Self, _ b: Self, _ t: Float) -> Self { a + (b - a) * t }; public static func _add(_ a: Self, _ b: Self) -> Self { a + b }; public static var _none: Self { .zero } }
extension simd_quatf: AnimatableData { public static func _mix(_ a: Self, _ b: Self, _ t: Float) -> Self { simd_slerp(a, b, t) }; public static func _add(_ a: Self, _ b: Self) -> Self { b * a }; public static var _none: Self { simd_quatf(ix: 0, iy: 0, iz: 0, r: 1) } }
extension Transform: AnimatableData {
  public static func _mix(_ a: Self, _ b: Self, _ t: Float) -> Self { .init(scale: a.scale + (b.scale - a.scale) * t, rotation: simd_slerp(a.rotation, b.rotation, t), translation: a.translation + (b.translation - a.translation) * t) }
  public static func _add(_ a: Self, _ b: Self) -> Self { .init(scale: a.scale * b.scale, rotation: b.rotation * a.rotation, translation: a.translation + b.translation) }
  public static var _none: Self { .identity }
}
public struct BindableValue<Value: BindableData> { public var value: Value; public init(_ value: Value) { self.value = value } }
extension Entity {
  public struct ParameterSet {
    var all: [String: any BindableData] = [:]
    public subscript<V: BindableData>(_ name: String) -> BindableValue<V>? { get { (all[name] as? V).map(BindableValue.init) } set { all[name] = newValue?.value } }
    public subscript<V: BindableData>(_ name: String, _ kind: V.Type) -> V? { get { all[name] as? V } set { all[name] = newValue } }
  }
}

/// What an animation changes
public indirect enum BindTarget: Hashable, Sendable {
  case transform, jointTransforms, opacity, parameter(String), _of(String, BindTarget), blendShapeWeights, blendShapeWeightsAtIndex(Int), blendShapeWeightsWithID(String), skeletalPose(String)
  public struct EntityPath: Sendable {
    let names: [String]
    private func at(_ t: BindTarget) -> BindTarget { names.reversed().reduce(t) { ._of($1, $0) } }
    public var transform: BindTarget { at(.transform) }
    public var opacity: BindTarget { at(.opacity) }
    public var jointTransforms: BindTarget { at(.jointTransforms) }
    public func blendShapeWeights() -> BindTarget { at(.blendShapeWeights) }
    public func blendShapeWeightsAtIndex(_ i: Int = 0) -> BindTarget { at(.blendShapeWeightsAtIndex(i)) }
    public func blendShapeWeightsWithID(_ id: BlendShapeWeightsData.ID) -> BindTarget { at(.blendShapeWeightsWithID(id)) }
    public func skeletalPose(_ name: SkeletalPose.ID) -> BindTarget { at(.skeletalPose(name)) }
    public func parameter(_ name: String) -> BindTarget { at(.parameter(name)) }
    public func entity(_ name: String) -> EntityPath { .init(names: names + [name]) }
  }
  public static func entity(_ name: String) -> EntityPath { .init(names: [name]) }
  public static func anchorEntity(_ name: String) -> EntityPath { .init(names: [name]) }
  func read(_ e: Entity) -> Any? { switch self { case .transform: e.transform; case .jointTransforms, .skeletalPose: e.joints([]); case .blendShapeWeights, .blendShapeWeightsAtIndex, .blendShapeWeightsWithID: BlendShapeWeights(e.forms); case .opacity: e.components[OpacityComponent.self]?.opacity ?? 1; case .parameter(let n): e.parameters.all[n]; case ._of(let n, let t): e.findEntity(named: n).flatMap(t.read) } }
  func write(_ e: Entity, _ v: any BindableData) {
    switch self {
    case .transform: if let v = v as? Transform { e.transform = v } else if let v = v as? SIMD3<Float> { e.position = v } else if let v = v as? simd_quatf { e.orientation = v }
    case .opacity: if let v = v as? Float { e.components.set(OpacityComponent(opacity: v)) }
    case .parameter(let n): e.parameters.all[n] = v
    case .jointTransforms, .skeletalPose: if let v = v as? JointTransforms { e.setJoints(v.all) }
    case .blendShapeWeights, .blendShapeWeightsAtIndex, .blendShapeWeightsWithID: if let v = v as? BlendShapeWeights, v.count == e.forms.count { e.forms = v.all }
    case ._of(let n, let t): if let e = e.findEntity(named: n) { t.write(e, v) }
    }
  }
}

public struct AnimationTimingFunction: Hashable, Sendable {
  let a: SIMD2<Float>, b: SIMD2<Float>
  public static func cubicBezier(controlPoint1: SIMD2<Float>, controlPoint2: SIMD2<Float>) -> Self { .init(a: controlPoint1, b: controlPoint2) }
  public static let linear = Self(a: [0, 0], b: [1, 1]), easeIn = Self(a: [0.42, 0], b: [1, 1]), easeOut = Self(a: [0, 0], b: [0.58, 1]), easeInOut = Self(a: [0.42, 0], b: [0.58, 1]), `default` = Self(a: [0.25, 0.1], b: [0.25, 1])
  func at(_ x: Float) -> Float {
    if a.x == a.y, b.x == b.y { return x }; if x <= 0 || x >= 1 { return min(max(x, 0), 1) }; var low: Float = 0, high: Float = 1, t = x
    func f(_ p: Float, _ q: Float, _ t: Float) -> Float { let u = 1 - t; return 3 * u * u * t * p + 3 * u * t * t * q + t * t * t }
    for _ in 0..<24 { t = (low + high) / 2; if f(a.x, b.x, t) < x { low = t } else { high = t } }; return f(a.y, b.y, t)
  }
}
public enum AnimationRepeatMode: Hashable, Sendable { case none, `repeat`, autoReverse, cumulative }
public struct AnimationFillMode: OptionSet, Hashable, Sendable { public let rawValue: Int8; public init(rawValue: Int8) { self.rawValue = rawValue }; public static let none: Self = [], forwards = Self(rawValue: 1), backwards = Self(rawValue: 2), both: Self = [.forwards, .backwards] }
public enum TweenMode: Hashable, Sendable { case hold, linear }
public enum AnimationHandoffType: Hashable, Sendable { case snapshotAndReplace, replace, stop, compose }

// MARK: Definitions
public struct _Timing: Sendable { public var speed: Float = 1, delay = 0.0, offset = 0.0, trimStart: Double?, trimEnd: Double?, trimDuration: Double?, count = 1.0 }
public protocol AnimationDefinition {
  var name: String { get set }
  var blendLayer: Int32 { get set }
  var bindTarget: BindTarget { get set }
  var fillMode: AnimationFillMode { get set }
  var repeatMode: AnimationRepeatMode { get set }
  var duration: TimeInterval { get }
  var _timing: _Timing { get set }
  /// What puts the entity where it is after some seconds. It is asked once, when the animation begins.
  func _begin(_ entity: Entity) -> (_ time: TimeInterval, _ round: Int) -> Void
  /// What it changes, so that a later animation of the same things can take over
  @MainActor func _targets(_ entity: Entity) -> [(Entity, BindTarget)]
}
extension AnimationDefinition {
  @MainActor public func _targets(_ e: Entity) -> [(Entity, BindTarget)] { var e = e, t = bindTarget; while case ._of(let n, let inner) = t { guard let next = e.findEntity(named: n) else { return [] }; e = next; t = inner }; return [(e, t)] }
  public var speed: Float { get { _timing.speed } set { _timing.speed = newValue } }
  public var delay: TimeInterval { get { _timing.delay } set { _timing.delay = newValue } }
  public var offset: TimeInterval { get { _timing.offset } set { _timing.offset = newValue } }
  public var trimStart: TimeInterval? { get { _timing.trimStart } set { _timing.trimStart = newValue } }
  public var trimEnd: TimeInterval? { get { _timing.trimEnd } set { _timing.trimEnd = newValue } }
  public var trimDuration: TimeInterval? { get { _timing.trimDuration } set { _timing.trimDuration = newValue } }
  public func trimmed(start: TimeInterval? = nil, end: TimeInterval? = nil, duration: TimeInterval? = nil) -> Self { var c = self; (c.trimStart, c.trimEnd, c.trimDuration) = (start, end, duration); return c }
  public func repeated(count: Double) -> Self { var c = self; c._timing.count = count; if c.repeatMode == .none { c.repeatMode = .repeat }; return c }
  public func repeated(count: Int) -> Self { repeated(count: Double(count)) }
  public func repeatingForever() -> Self { repeated(count: .infinity) }
  /// One round, without the delay
  var round: Double { let s = trimStart ?? 0; return Swift.max(min(trimEnd ?? duration, trimDuration.map { $0 + s } ?? .infinity) - s, 0) }
  var rounds: Double { repeatMode == .none ? 1 : _timing.count == 1 ? .infinity : _timing.count }
  /// Seconds as a clock shows them
  var length: Double { round * rounds / Double(Swift.max(speed, 1e-6)) + delay }
  func player(_ entity: Entity) -> (Double) -> Void {
    var play: ((Double, Int) -> Void)?; let round = round, rounds = rounds
    return { clock in
      let t = (clock - delay) * Double(speed); if t < 0 { if fillMode.contains(.backwards) { if play == nil { play = _begin(entity) }; play!(trimStart ?? 0, 0) }; return }; if play == nil { play = _begin(entity) }
      let end = round * rounds, at = min(t + offset, end); var n = round > 0 ? Int(at / round) : 0, x = round > 0 ? at - Double(n) * round : round; if at >= end, x < 1e-9, n > 0 { n -= 1; x = round }; if repeatMode == .autoReverse, n % 2 == 1 { x = round - x }
      play!((trimStart ?? 0) + x, repeatMode == .cumulative ? n : 0)
    }
  }
}
/// Reads and writes what an animation changes: the whole value, or the joints with some names
struct Hand<Value: AnimatableData> {
  let target: BindTarget, entity: Entity, names: [String], parts: (Bool, Bool, Bool)
  init(_ t: BindTarget, _ e: Entity, _ n: [String], _ s: Bool, _ r: Bool, _ p: Bool) { target = t; entity = e; names = n; parts = (s, r, p) }
  private var owner: Entity { var e = entity, t = target; while case ._of(let n, let inner) = t { e = e.findEntity(named: n) ?? e; t = inner }; return e.bones == nil ? e.bearer(of: names) ?? e : e }
  func read() -> Value { (names.isEmpty ? target.read(entity) : owner.joints(names)) as? Value ?? ._none }
  func write(_ v: Value) {
    if names.isEmpty { target.write(entity, v) } else if let v = v as? JointTransforms {
      let e = owner; if parts == (true, true, true) { e.setJoints(v.all, names: names) } else if let now = e.joints(names) { e.setJoints(zip(now, v).map { Transform(scale: parts.0 ? $1.scale : $0.scale, rotation: parts.1 ? $1.rotation : $0.rotation, translation: parts.2 ? $1.translation : $0.translation) }, names: names) }
    }
  }
}
extension FromToByAnimation where Value == JointTransforms {
  public init(jointNames: [String], name: String = "", isScaleAnimated: Bool = true, isRotationAnimated: Bool = true, isTranslationAnimated: Bool = true, from: Value? = nil, to: Value? = nil, by: Value? = nil, duration: TimeInterval = 1, timing: AnimationTimingFunction = .linear, isAdditive: Bool = false, bindTarget: BindTarget? = nil, blendLayer: Int32 = 0, repeatMode: AnimationRepeatMode = .none, fillMode: AnimationFillMode = [], trimStart: TimeInterval? = nil, trimEnd: TimeInterval? = nil, trimDuration: TimeInterval? = nil, offset: TimeInterval = 0, delay: TimeInterval = 0, speed: Float = 1) {
    self.init(name: name, from: from, to: to, by: by, duration: duration, timing: timing, isAdditive: isAdditive, bindTarget: bindTarget ?? .jointTransforms, blendLayer: blendLayer, repeatMode: repeatMode, fillMode: fillMode, trimStart: trimStart, trimEnd: trimEnd, trimDuration: trimDuration, offset: offset, delay: delay, speed: speed); self.jointNames = jointNames; self.isScaleAnimated = isScaleAnimated; self.isRotationAnimated = isRotationAnimated; self.isTranslationAnimated = isTranslationAnimated
  }
}
extension SampledAnimation where Value == JointTransforms {
  public init(jointNames: [String], frames: [Value], name: String = "", tweenMode: TweenMode = .linear, frameInterval: Float = 1 / 30, isAdditive: Bool = false, isScaleAnimated: Bool = true, isRotationAnimated: Bool = true, isTranslationAnimated: Bool = true, bindTarget: BindTarget? = nil, blendLayer: Int32 = 0, repeatMode: AnimationRepeatMode = .none, fillMode: AnimationFillMode = [], trimStart: TimeInterval? = nil, trimEnd: TimeInterval? = nil, trimDuration: TimeInterval? = nil, offset: TimeInterval = 0, delay: TimeInterval = 0, speed: Float = 1) {
    self.init(name: name, frames: frames, tweenMode: tweenMode, frameInterval: frameInterval, isAdditive: isAdditive, bindTarget: bindTarget ?? .jointTransforms, blendLayer: blendLayer, repeatMode: repeatMode, fillMode: fillMode, trimStart: trimStart, trimEnd: trimEnd, trimDuration: trimDuration, offset: offset, delay: delay, speed: speed); self.jointNames = jointNames; self.isScaleAnimated = isScaleAnimated; self.isRotationAnimated = isRotationAnimated; self.isTranslationAnimated = isTranslationAnimated
  }
}
public struct FromToByAnimation<Value: AnimatableData>: AnimationDefinition {
  public var name: String, blendLayer: Int32, bindTarget: BindTarget, fillMode: AnimationFillMode, repeatMode: AnimationRepeatMode, duration: TimeInterval, _timing = _Timing()
  public var fromValue: Value?, toValue: Value?, byValue: Value?, timing: AnimationTimingFunction, isAdditive: Bool, jointNames: [String] = [], isScaleAnimated = true, isRotationAnimated = true, isTranslationAnimated = true
  public init(name: String = "", from: Value? = nil, to: Value? = nil, by: Value? = nil, duration: TimeInterval = 1, timing: AnimationTimingFunction = .linear, isAdditive: Bool = false, bindTarget: BindTarget? = nil, blendLayer: Int32 = 0, repeatMode: AnimationRepeatMode = .none, fillMode: AnimationFillMode = [], trimStart: TimeInterval? = nil, trimEnd: TimeInterval? = nil, trimDuration: TimeInterval? = nil, offset: TimeInterval = 0, delay: TimeInterval = 0, speed: Float = 1) {
    self.name = name; fromValue = from; toValue = to; byValue = by; self.duration = duration; self.timing = timing; self.isAdditive = isAdditive; self.bindTarget = bindTarget ?? .transform; self.blendLayer = blendLayer; self.repeatMode = repeatMode; self.fillMode = fillMode
    _timing = _Timing(speed: speed, delay: delay, offset: offset, trimStart: trimStart, trimEnd: trimEnd, trimDuration: trimDuration)
  }
  public func _begin(_ entity: Entity) -> (TimeInterval, Int) -> Void {
    let hand = Hand<Value>(bindTarget, entity, jointNames, isScaleAnimated, isRotationAnimated, isTranslationAnimated), now = hand.read(), from = fromValue ?? (isAdditive ? ._none : now), to = toValue ?? byValue.map { ._add(from, $0) } ?? now, timing = timing, length = duration, add = isAdditive
    return { t, n in var v = Value._mix(from, to, length > 0 ? timing.at(Float(t / length)) : 1); for _ in 0..<n { v = ._add(v, byValue ?? to) }; hand.write(add ? ._add(now, v) : v) }
  }
}
public struct SampledAnimation<Value: AnimatableData>: AnimationDefinition {
  public var name: String, blendLayer: Int32, bindTarget: BindTarget, fillMode: AnimationFillMode, repeatMode: AnimationRepeatMode, _timing = _Timing()
  public var frames: [Value], tweenMode: TweenMode, frameInterval: Float, isAdditive: Bool, jointNames: [String] = [], isScaleAnimated = true, isRotationAnimated = true, isTranslationAnimated = true
  public var duration: TimeInterval { Double(frameInterval) * Double(frames.count) }
  public init(name: String = "", frames: [Value], tweenMode: TweenMode = .linear, frameInterval: Float = 1 / 60, isAdditive: Bool = false, bindTarget: BindTarget? = nil, blendLayer: Int32 = 0, repeatMode: AnimationRepeatMode = .none, fillMode: AnimationFillMode = [], trimStart: TimeInterval? = nil, trimEnd: TimeInterval? = nil, trimDuration: TimeInterval? = nil, offset: TimeInterval = 0, delay: TimeInterval = 0, speed: Float = 1) {
    self.name = name; self.frames = frames; self.tweenMode = tweenMode; self.frameInterval = frameInterval; self.isAdditive = isAdditive; self.bindTarget = bindTarget ?? .transform; self.blendLayer = blendLayer; self.repeatMode = repeatMode; self.fillMode = fillMode
    _timing = _Timing(speed: speed, delay: delay, offset: offset, trimStart: trimStart, trimEnd: trimEnd, trimDuration: trimDuration)
  }
  public func _begin(_ entity: Entity) -> (TimeInterval, Int) -> Void {
    let hand = Hand<Value>(bindTarget, entity, jointNames, isScaleAnimated, isRotationAnimated, isTranslationAnimated), now = hand.read(), one = self
    return { t, _ in guard !one.frames.isEmpty else { return }; let x = Float(t) / one.frameInterval, i = min(Int(x), one.frames.count - 1), next = min(i + 1, one.frames.count - 1), v = one.tweenMode == .hold ? one.frames[i] : Value._mix(one.frames[i], one.frames[next], min(x - Float(i), 1)); hand.write(one.isAdditive ? ._add(now, v) : v) }
  }
}
/// Around the parent's origin
public struct OrbitAnimation: AnimationDefinition {
  public var name: String, blendLayer: Int32, bindTarget: BindTarget, fillMode: AnimationFillMode, repeatMode: AnimationRepeatMode, duration: TimeInterval, _timing = _Timing()
  public var axis: SIMD3<Float>, startTransform: Transform, spinClockwise: Bool, orientToPath: Bool, rotationCount: Float, isAdditive: Bool
  public init(name: String = "", duration: TimeInterval = 1, axis: SIMD3<Float> = [0, 1, 0], startTransform: Transform = .identity, spinClockwise: Bool = true, orientToPath: Bool = false, rotationCount: Float = 1, bindTarget: BindTarget? = nil, blendLayer: Int32 = 0, repeatMode: AnimationRepeatMode = .none, fillMode: AnimationFillMode = [], isAdditive: Bool = false, trimStart: TimeInterval? = nil, trimEnd: TimeInterval? = nil, trimDuration: TimeInterval? = nil, offset: TimeInterval = 0, delay: TimeInterval = 0, speed: Float = 1) {
    self.name = name; self.duration = duration; self.axis = axis; self.startTransform = startTransform; self.spinClockwise = spinClockwise; self.orientToPath = orientToPath; self.rotationCount = rotationCount; self.bindTarget = bindTarget ?? .transform; self.blendLayer = blendLayer; self.repeatMode = repeatMode; self.fillMode = fillMode; self.isAdditive = isAdditive
    _timing = _Timing(speed: speed, delay: delay, offset: offset, trimStart: trimStart, trimEnd: trimEnd, trimDuration: trimDuration)
  }
  public func _begin(_ entity: Entity) -> (TimeInterval, Int) -> Void {
    let one = self; return { t, _ in
      let q = simd_quatf(angle: (one.spinClockwise ? -1 : 1) * 2 * .pi * one.rotationCount * Float(t / Swift.max(one.duration, 1e-9)), axis: simd_normalize(one.axis)); var v = one.startTransform; v.translation = q.act(v.translation); if one.orientToPath { v.rotation = q * v.rotation }; one.bindTarget.write(entity, v)
    }
  }
}
public struct AnimationGroup: AnimationDefinition {
  public var name: String, blendLayer: Int32 = 0, bindTarget = BindTarget.transform, fillMode: AnimationFillMode, repeatMode: AnimationRepeatMode, _timing = _Timing(), group: [any AnimationDefinition]
  public var duration: TimeInterval { group.map(\.length).max() ?? 0 }
  @MainActor public func _targets(_ e: Entity) -> [(Entity, BindTarget)] { group.flatMap { $0._targets(e) } }
  public init(group: [any AnimationDefinition], name: String = "", repeatMode: AnimationRepeatMode = .none, fillMode: AnimationFillMode = [], trimStart: TimeInterval? = nil, trimEnd: TimeInterval? = nil, trimDuration: TimeInterval? = nil, offset: TimeInterval = 0, delay: TimeInterval = 0, speed: Float = 1) { self.group = group; self.name = name; self.repeatMode = repeatMode; self.fillMode = fillMode; _timing = _Timing(speed: speed, delay: delay, offset: offset, trimStart: trimStart, trimEnd: trimEnd, trimDuration: trimDuration) }
  public func _begin(_ entity: Entity) -> (TimeInterval, Int) -> Void { let all = group.map { $0.player(entity) }; return { t, _ in all.forEach { $0(t) } } }
}
private struct Sequence_: AnimationDefinition {
  var name = "", blendLayer: Int32 = 0, bindTarget = BindTarget.transform, fillMode = AnimationFillMode.none, repeatMode = AnimationRepeatMode.none, _timing = _Timing(), all: [any AnimationDefinition]
  var duration: TimeInterval { all.reduce(0) { $0 + $1.length } }
  @MainActor func _targets(_ e: Entity) -> [(Entity, BindTarget)] { all.flatMap { $0._targets(e) } }
  func _begin(_ entity: Entity) -> (TimeInterval, Int) -> Void {
    var players: [(Double) -> Void] = [], done = 0; return { t, _ in
      var from = 0.0; for (i, one) in all.enumerated() { if t < from, i > 0 { break }; if i >= players.count { players.append(one.player(entity)) }; if i >= done { players[i](min(t - from, one.length)) }; from += one.length; if t >= from { done = max(done, i + 1) } else { done = min(done, i); break } }
    }
  }
}
/// Steps of an action, from 0 to 1
private struct Steps: AnimationDefinition {
  var name = "", blendLayer: Int32 = 0, bindTarget = BindTarget.transform, fillMode = AnimationFillMode.none, repeatMode = AnimationRepeatMode.none, duration: TimeInterval, _timing = _Timing(), make: (Entity) -> (Double) -> Void
  @MainActor func _targets(_ e: Entity) -> [(Entity, BindTarget)] { [] }
  func _begin(_ entity: Entity) -> (TimeInterval, Int) -> Void { let f = make(entity), d = duration; return { t, _ in f(d > 0 ? t / d : 1) } }
}

@preconcurrency @MainActor public final class AnimationResource: Hashable, @unchecked Sendable {
  public let definition: any AnimationDefinition
  public var name: String? { definition.name.isEmpty ? nil : definition.name }
  init(_ d: any AnimationDefinition) { definition = d }
  nonisolated public static func == (a: AnimationResource, b: AnimationResource) -> Bool { a === b }
  nonisolated public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
  public static func generate(with d: any AnimationDefinition) throws -> AnimationResource { .init(d) }
  public static func sequence(with all: [AnimationResource]) throws -> AnimationResource { .init(Sequence_(all: all.map(\.definition))) }
  public static func group(with all: [AnimationResource]) throws -> AnimationResource { .init(AnimationGroup(group: all.map(\.definition))) }
  public func `repeat`(count: Int) -> AnimationResource { .init(AnimationGroup(group: [definition]).repeated(count: count)) }
  public func `repeat`(duration: TimeInterval = .infinity) -> AnimationResource { .init(AnimationGroup(group: [definition]).repeated(count: duration / Swift.max(definition.length, 1e-9))) }
  @available(*, deprecated) public func `repeat`() -> AnimationResource { self.repeat(duration: .infinity) }
  public func store(in entity: Entity) { entity.library.append(self) }
}
public struct AnimationLibraryComponent: Component { public var animations: [String: AnimationResource]; public var defaultKey: String?; public init(animations: [String: AnimationResource] = [:]) { self.animations = animations }; public subscript(name: String) -> AnimationResource? { get { animations[name] } set { animations[name] = newValue } } }

@preconcurrency @MainActor public final class AnimationPlaybackController: Equatable, @unchecked Sendable {
  public private(set) weak var entity: Entity?
  private let play: (Double) -> Void, loop: Double
  public let duration: TimeInterval
  public var speed: Float = 1, blendFactor: Float = 1
  private var clock: TimeInterval = 0
  /// Setting it shows that moment, also while the animation is paused.
  public var time: TimeInterval { get { clock } set { clock = Swift.max(0, newValue); begin(); show(0) } }
  let layer: Int32, targets: [(Entity, BindTarget)]
  /// Seconds over which the animation takes over from what was there before, and that
  private var fade = 0.0, faded = 0.0, before: [(Entity, BindTarget, any AnimatableData)]?
  private func begin() { if before == nil { before = fade > 0 ? targets.compactMap { e, t in (t.read(e) as? any AnimatableData).map { (e, t, $0) } } : [] } }
  private func show(_ seconds: Double) {
    play(min(clock, duration)); guard fade > 0, faded < fade, let before else { return }; faded += seconds; guard faded < fade else { return }; let x = Float(faded / fade)
    func mix<V: AnimatableData>(_ old: V, _ e: Entity, _ t: BindTarget) { if let new = t.read(e) as? V { t.write(e, V._mix(old, new, x)) } }; for (e, t, old) in before { mix(old, e, t) }
  }
  public private(set) var isPaused: Bool, isStopped = false, isComplete = false
  public var isPlaying: Bool { !isPaused && !isStopped && !isComplete }
  public var isValid: Bool { !isStopped && !isComplete && entity != nil }
  private var begun = false
  fileprivate var isMove = false
  init(_ entity: Entity, _ d: any AnimationDefinition, paused: Bool, fade: Double = 0) { self.entity = entity; self.fade = fade; layer = d.blendLayer; targets = d._targets(entity); play = d.player(entity); duration = d.length; loop = d.rounds > 1 ? d.round / Double(Swift.max(d.speed, 1e-6)) : 0; isPaused = paused }
  nonisolated public static func == (a: AnimationPlaybackController, b: AnimationPlaybackController) -> Bool { a === b }
  public func pause() { isPaused = true }
  public func resume() { isPaused = false; entity?.scene?.wake() }
  public func stop() { stop(blendOutDuration: 0) }
  public func stop(blendOutDuration: TimeInterval) { guard !isStopped, !isComplete else { return }; isStopped = true; entity?.motions.removeAll { $0 === self }; entity?.scene?.send(AnimationEvents.PlaybackTerminated(playbackController: self), entity) }
  func advance(_ seconds: Double) {
    guard isPlaying, let entity else { return }; let scene = entity.scene; if !begun { begun = true; scene?.send(AnimationEvents.PlaybackStarted(playbackController: self), entity) }
    begin(); let old = clock; clock = max(0, clock + seconds * Double(speed)); show(seconds); if loop > 0, Int(time / loop) > Int(old / loop), time < duration { scene?.send(AnimationEvents.PlaybackLooped(playbackController: self), entity) }
    if time >= duration { clock = duration; isComplete = true; entity.motions.removeAll { $0 === self }; scene?.send(AnimationEvents.PlaybackCompleted(playbackController: self), entity) }
  }
}
extension Entity {
  @discardableResult private func start(_ d: any AnimationDefinition, _ paused: Bool, fade: Double = 0, composes: Bool = false) -> AnimationPlaybackController {
    let new = AnimationPlaybackController(self, d, paused: paused, fade: fade)
    // A new animation of the same things takes over from the old one.
    if !composes, !new.targets.isEmpty { for old in motions where old.layer == new.layer && !old.targets.isEmpty && old.targets.allSatisfy({ o in new.targets.contains { $0.0 === o.0 && $0.1 == o.1 } }) { old.stop() } }
    motions.append(new); scene?.motions.append(new); scene?.wake(); return new
  }
  @discardableResult public func playAnimation(_ a: AnimationResource, transitionDuration: TimeInterval = 0, startsPaused: Bool = false) -> AnimationPlaybackController { start(a.definition, startsPaused, fade: transitionDuration) }
  @discardableResult public func playAnimation(_ a: AnimationResource, transitionDuration: TimeInterval = 0, blendLayerOffset: Int, separateAnimatedValue: Bool = false, startsPaused: Bool = false, clock: Any? = nil) -> AnimationPlaybackController { var d = a.definition; d.blendLayer += Int32(blendLayerOffset); return start(d, startsPaused, fade: transitionDuration) }
  @discardableResult public func playAnimation(_ a: AnimationResource, transitionDuration: TimeInterval = 0, blendLayerOffset: Int = 0, separateAnimatedValue: Bool = false, startsPaused: Bool = false, clock: Any? = nil, handoffType: AnimationHandoffType) -> AnimationPlaybackController { var d = a.definition; d.blendLayer += Int32(blendLayerOffset); return start(d, startsPaused, fade: handoffType == .snapshotAndReplace ? transitionDuration : 0, composes: handoffType == .compose) }
  @discardableResult public func playAnimation(named name: String, transitionDuration: TimeInterval = 0, startsPaused: Bool = false, recursive: Bool = true) -> AnimationPlaybackController {
    var found: (Entity, AnimationResource)?; func look(_ e: Entity) { if found == nil, let a = e.library.first(where: { $0.name == name }) ?? e.components[AnimationLibraryComponent.self]?[name] { found = (e, a) } }; if recursive { walk(look) } else { look(self) }
    return found.map { $0.start($1.definition, startsPaused, fade: transitionDuration) } ?? { let none = AnimationPlaybackController(self, Steps(duration: 0) { _ in { _ in } }, paused: true); none.stop(); return none }()
  }
  public func stopAllAnimations(recursive: Bool = true) { for one in motions { one.stop() }; if recursive { children.forEach { $0.stopAllAnimations(recursive: true) } } }
  @discardableResult public func move(to t: Transform, relativeTo other: Entity?, duration: TimeInterval, timingFunction: AnimationTimingFunction = .default) -> AnimationPlaybackController {
    for one in motions where one.isMove { one.stop() }; let world = (other?.transformMatrix(relativeTo: nil) ?? matrix_identity_float4x4) * t.matrix, end = other != nil && other === parent ? t : Transform(matrix: (parent?.transformMatrix(relativeTo: nil).inverse ?? matrix_identity_float4x4) * world)
    let c = start(FromToByAnimation(to: end, duration: duration, timing: timingFunction, bindTarget: .transform), false); c.isMove = true; return c
  }
  @discardableResult public func move(to m: float4x4, relativeTo other: Entity?, duration: TimeInterval, timingFunction: AnimationTimingFunction = .default) -> AnimationPlaybackController { move(to: Transform(matrix: m), relativeTo: other, duration: duration, timingFunction: timingFunction) }
  public func move(to t: Transform, relativeTo other: Entity?) { for one in motions where one.isMove { one.stop() }; setTransformMatrix(t.matrix, relativeTo: other) }
  public func move(to m: float4x4, relativeTo other: Entity?) { move(to: Transform(matrix: m), relativeTo: other) }
}
