import Foundation
import QuartzCore
import UIKit
import simd

// Animations of whole characters: one animation moves many nodes below the one it is added to, which its paths name, as in "/Arm.transform". Files
// hold such ones. They can fade into each other, and call blocks on their way.

extension CAAnimation {
  /// How long SceneKit takes from what was seen before to this animation
  public var fadeInDuration: CGFloat { get { _simKept(self, "fadeInDuration") ?? 0 } set { _simKeep(self, "fadeInDuration", newValue) } }
  /// How long SceneKit takes from this animation to what is seen after it
  public var fadeOutDuration: CGFloat { get { _simKept(self, "fadeOutDuration") ?? 0 } set { _simKeep(self, "fadeOutDuration", newValue) } }
  public var usesSceneTimeBase: Bool { get { _simKept(self, "usesSceneTimeBase") ?? false } set { _simKeep(self, "usesSceneTimeBase", newValue) } }
  public var animationEvents: [SCNAnimationEvent]? { get { _simKept(self, "animationEvents") ?? nil } set { _simKeep(self, "animationEvents", newValue) } }
  /// A copy that keeps what is SceneKit's too
  func whole() -> CAAnimation {
    let a = copy() as! CAAnimation; a.delegate = delegate
    (a.fadeInDuration, a.fadeOutDuration, a.usesSceneTimeBase, a.animationEvents) = (fadeInDuration, fadeOutDuration, usesSceneTimeBase, animationEvents); return a
  }
}

/// A block to call when an animation has come to a place between 0, its start, and 1, its end.
open class SCNAnimationEvent: NSObject, @unchecked Sendable {
  let time: Double, block: SCNAnimationEventBlock
  public init(keyTime time: CGFloat, block: @escaping SCNAnimationEventBlock) { (self.time, self.block) = (Double(time), block) }
}

extension SCNAnimation {
  /// The first animation of a scene's file
  public convenience init(contentsOf url: URL) {
    let source = SCNSceneSource(url: url, options: nil); var first = source?.identifiersOfEntries(withClass: CAAnimation.self).lazy.compactMap { source?.entryWithIdentifier($0, withClass: CAAnimation.self) }.first
    if first == nil { (try? source?.scene(options: nil))?.rootNode.enumerateHierarchy { n, stop in if let key = n.animationKeys.first { first = n.animation(forKey: key); stop.pointee = true } } }
    if first == nil { NSLog("SceneKit: no animation in \(url.lastPathComponent)") }
    self.init(caAnimation: first ?? CAAnimation())
  }
  public convenience init(contentsOfURL url: URL) { self.init(contentsOf: url) }
  public convenience init(named name: String) { self.init(contentsOf: Bundle.main.url(forResource: name, withExtension: nil) ?? URL(fileURLWithPath: name)) }
}

/// What an animation says, read once, because asking Core Animation's objects for it in every frame takes too long for a character with many bones.
final class Curve {
  struct Timing {
    var begin = 0.0, duration = 0.0, speed = 1.0, offset = 0.0, count = 1.0, length = 0.0, back = false, removed = true, before = false, after = false
    init() {}
    init(_ a: CAAnimation) {
      (begin, duration, speed, offset) = (max(a.beginTime, 0), a.duration, Double(a.speed), a.timeOffset); (count, length, back, removed) = (a.repeatCount > 0 ? Double(a.repeatCount) : 1, a.repeatDuration, a.autoreverses, a.isRemovedOnCompletion)
      (before, after) = (a.fillMode == .backwards || a.fillMode == .both, a.fillMode == .forwards || a.fillMode == .both)
    }
    func one(_ whole: Double?) -> Double { duration > 0 ? duration : whole ?? 0.25 }
    func total(_ whole: Double?) -> Double { length > 0 ? length : one(whole) * (back ? 2 : 1) * count }
    /// Where it is between its start and its end, or nil before and after. `whole` is the length of the group that it is in.
    func progress(_ elapsed: Double, _ whole: Double?) -> Double? {
      let one = one(whole), time = (elapsed - begin) * speed + offset, total = total(whole)
      if time < 0 { return before ? 0 : nil }
      // The last moment of a group is still one of its parts.
      if time >= total { return !removed && after || whole != nil && time - total < 1e-6 ? (back ? 0 : 1) : nil }
      let t = time.truncatingRemainder(dividingBy: back ? one * 2 : one) / one; return t > 1 ? 2 - t : t
    }
  }
  enum Kind { case group([Curve]), change(String, from: SIMD4<Float>?, to: SIMD4<Float>?, by: SIMD4<Float>?), keys(String, [Float], [SIMD4<Float>], steps: Bool), nothing }
  let timing: Timing, kind: Kind, ease: ((Float) -> Float)?
  init(_ timing: Timing, _ kind: Kind, _ ease: ((Float) -> Float)?) { (self.timing, self.kind, self.ease) = (timing, kind, ease) }
  convenience init(_ a: CAAnimation) {
    let ease = a.timingFunction.map { easing($0) }, path = (a as? CAPropertyAnimation)?.keyPath, inner = path.map { Curve.parts($0) }
    // Everything that a transform says, as three curves that keep the time of the one
    func parts(_ make: (String, (simd_float4x4) -> SIMD4<Float>) -> Kind) -> Kind {
      let start = (inner?.node.map { "/\($0)." } ?? "") + (inner!.path.dropLast(inner!.path.hasSuffix("simdTransform") ? 13 : 9))
      return .group([("position", { SIMD4($0.parts.position, 0) }), ("orientation", { $0.parts.turn.vector }), ("scale", { SIMD4($0.parts.scale, 0) })].map { name, read in Curve(Timing(), make(start + name, read), nil) })
    }
    let whole = inner.map { ["transform", "simdTransform"].contains($0.path) || $0.path.hasSuffix("].transform") } ?? false
    func matrix(_ v: Any?) -> simd_float4x4? { v as? simd_float4x4 ?? (v as? SCNMatrix4).map { simd_float4x4($0) } ?? (v as? NSValue).flatMap { String(cString: $0.objCType) == "[16f]" ? simd_float4x4($0.scnMatrix4Value) : nil } }
    switch a {
    case let g as CAAnimationGroup: self.init(Timing(a), .group((g.animations ?? []).map(Curve.init)), ease)
    case let b as CABasicAnimation where whole:
      self.init(Timing(a), parts { .change($0, from: matrix(b.fromValue).map($1), to: matrix(b.toValue).map($1), by: nil) }, ease)
    case let b as CABasicAnimation: self.init(Timing(a), path.map { .change($0, from: Playing.number(b.fromValue), to: Playing.number(b.toValue), by: Playing.number(b.byValue)) } ?? .nothing, ease)
    case let k as CAKeyframeAnimation:
      let matrices = whole ? (k.values ?? []).compactMap(matrix) : [], values = whole ? [] : (k.values ?? []).compactMap(Playing.number), count = max(matrices.count, values.count)
      let times = k.keyTimes.flatMap { $0.count == count ? $0.map(\.floatValue) : nil } ?? (0..<count).map { count > 1 ? Float($0) / Float(count - 1) : 0 }, steps = k.calculationMode == .discrete
      if count == 0 || path == nil { self.init(Timing(a), .nothing, ease) }
      else if whole { self.init(Timing(a), parts { .keys($0, times, Curve.near(matrices.map($1), $0), steps: steps) }, ease) } else { self.init(Timing(a), .keys(path!, times, values, steps: steps), ease) }
    default: self.init(Timing(a), .nothing, ease)
    }
  }
  /// Two rotations are the same turn. The one near the last keeps the way short.
  private static func near(_ all: [SIMD4<Float>], _ path: String) -> [SIMD4<Float>] {
    guard path.hasSuffix("orientation") else { return all }; var out = all; for i in out.indices.dropFirst() where simd_dot(out[i - 1], out[i]) < 0 { out[i] = -out[i] }; return out
  }
  private static let known: Set = ["position", "rotation", "scale", "orientation", "eulerAngles", "opacity", "transform", "simdTransform", "morpher"]
  /// "/Arm.L.position.x" is the path position.x of the node Arm.L.
  static func parts(_ path: String) -> (node: String?, path: String) {
    guard path.hasPrefix("/") else { return (nil, path) }; let rest = path.dropFirst(); var at = rest.startIndex
    while let dot = rest[at...].firstIndex(of: ".") { at = rest.index(after: dot); if known.contains(String(rest[at...].prefix { $0 != "." && $0 != "[" })) { return (String(rest[..<dot]), String(rest[at...])) } }
    return (nil, path)
  }
  /// What it says to each node that it names, with paths from there. What it says to the node that has it isn't part of it.
  func limbs() -> [String: Curve] {
    switch kind {
    case .nothing: return [:]
    case .change(let p, let from, let to, let by): let (n, rest) = Curve.parts(p); return n.map { [$0: Curve(timing, .change(rest, from: from, to: to, by: by), ease)] } ?? [:]
    case .keys(let p, let times, let values, let steps): let (n, rest) = Curve.parts(p); return n.map { [$0: Curve(timing, .keys(rest, times, values, steps: steps), ease)] } ?? [:]
    case .group(let all):
      var out: [String: [Curve]] = [:]; for one in all { for (n, c) in one.limbs() { out[n, default: []].append(c) } }
      return out.mapValues { Curve(timing, .group($0), ease) }
    }
  }
  /// Hands on what it says now. `value` gives what a path has without it, or nil for one that isn't meant.
  func follow(_ elapsed: Double, whole: Double? = nil, _ value: (String) -> SIMD4<Float>?, _ set: (String, SIMD4<Float>) -> Void) {
    guard let t = timing.progress(elapsed, whole) else { return }; let e = ease?(Float(t)) ?? Float(t)
    switch kind {
    case .nothing: break
    case .group(let all): let long = timing.one(whole); for c in all { c.follow((ease == nil ? t : Double(e)) * long, whole: long, value, set) }
    case .change(let path, let from, let to, let by):
      guard let now = value(path) else { return }
      let start = from ?? (to != nil && by != nil ? to! - by! : now), end = to ?? (by != nil ? start + by! : now); set(path, start + (end - start) * e)
    case .keys(let path, let times, let values, let steps):
      guard value(path) != nil else { return }; let last = values.count - 1; guard last > 0 else { return set(path, values[0]) }
      var low = 0, high = last - 1; while low < high { let m = (low + high + 1) / 2; if times[m] <= e { low = m } else { high = m - 1 } }
      let part = times[low + 1] > times[low] ? max(0, min(1, (e - times[low]) / (times[low + 1] - times[low]))) : 1
      set(path, steps ? values[part >= 1 ? low + 1 : low] : values[low] + (values[low + 1] - values[low]) * part)
    }
  }
}

/// An animation that runs in a node, a material or something else.
struct Playing {
  let animation: CAAnimation, curve: Curve, start: Double, key: String
  /// What the app added, if that was SceneKit's own kind
  var source: SCNAnimation?
  var over = false
  /// A part of an animation that a node further up has, for this node alone
  var limb = false, hasLimbs = false
  var fadeIn: Double, fadeOut: Double, share: Float = 1
  /// Since when it goes away, how long that takes, and whether it gets weaker. One that another replaces stays below it until that is fully there.
  var leaving: (since: Double, long: Double, fades: Bool)?
  /// How far its events were called
  var told = -Double.infinity

  init(animation: CAAnimation, start: Double, key: String, curve: Curve? = nil, source: SCNAnimation? = nil) {
    (self.animation, self.start, self.key, self.source) = (animation, start, key, source); self.curve = curve ?? Curve(animation); (fadeIn, fadeOut) = (Double(animation.fadeInDuration), Double(animation.fadeOutDuration))
  }
  /// From when its own `beginTime` counts, if it is added now
  static func begin(_ a: CAAnimation) -> Double { let now = CACurrentMediaTime(); return now + a.delay(at: now) - max(0, a.beginTime) }
  /// For one node of those that it names
  func limb(_ c: Curve) -> Playing { var p = Playing(animation: animation, start: start, key: key, curve: c); (p.limb, p.fadeIn, p.fadeOut, p.share) = (true, fadeIn, fadeOut, share); return p }

  /// When it ends, if it does
  var end: Double? { let t = curve.timing, total = t.total(nil); return t.speed > 0 && total.isFinite && total < 1e30 ? start + t.begin + (total - t.offset) / t.speed : nil }
  func done(at time: Double) -> Bool { end.map { time >= $0 } ?? false }
  func gone(at time: Double) -> Bool { leaving.map { time >= $0.since + $0.long } ?? false }
  func weight(at time: Double) -> Float {
    var w = 1.0; let since = start + curve.timing.begin
    if fadeIn > 0 { w = max(0, min(1, (time - since) / fadeIn)) }
    if let leaving { if leaving.fades { w *= leaving.long > 0 ? max(0, 1 - (time - leaving.since) / leaving.long) : 0 } }
    else if fadeOut > 0, curve.timing.removed, let end { w = min(w, max(0, min(1, (end - time) / fadeOut))) }
    return Float(w) * share
  }
  func apply(to pose: inout Pose, at time: Double) {
    let w = weight(at: time); if w <= 0 { return }
    var p = pose; curve.follow(time - start, { p.value($0) }) { p.set($0, $1) }; pose = w >= 1 ? p : pose.mixed(p, w)
  }
  /// The blocks that it came by since the last call
  mutating func events(at time: Double) -> [(SCNAnimationEvent, Bool)] {
    guard let all = source?.animationEvents ?? animation.animationEvents, !all.isEmpty else { return [] }; let t = curve.timing
    let one = t.one(nil), now = min(((time - start - t.begin) * t.speed + t.offset), t.total(nil)) / one; guard now >= 0 else { return [] }
    let before = told; told = now; guard now > before else { return [] }; var out: [(Double, SCNAnimationEvent, Bool)] = []
    // Of a long pause, only the last round counts.
    for round in max(0, Int(max(before, now - 1).rounded(.down)))...Int(now) { let back = t.back && round % 2 == 1; for e in all { let at = Double(round) + (back ? 1 - e.time : e.time); if at > before, at <= now { out.append((at, e, back)) } } }
    return out.sorted { $0.0 < $1.0 }.map { ($0.1, $0.2) }
  }
  static func number(_ v: Any?) -> SIMD4<Float>? {
    switch v {
    case let v as SCNVector3: SIMD4(v.x, v.y, v.z, 0)
    case let v as SCNVector4: SIMD4(v)
    case let v as SIMD3<Float>: SIMD4(v, 0)
    case let v as SIMD4<Float>: v
    case let v as NSNumber: SIMD4(repeating: v.floatValue)
    case let v as NSValue: SIMD4(v.scnVector4Value)
    case let v as UIColor: linear(v.cgColor)
    case let v as Double: SIMD4(repeating: Float(v))
    case let v as Float: SIMD4(repeating: v)
    case let v as CGFloat: SIMD4(repeating: Float(v))
    case let v as Int: SIMD4(repeating: Float(v))
    case let v?: CFGetTypeID(v as AnyObject) == CGColor.typeID ? linear(v as! CGColor) : nil
    case nil: nil
    }
  }
}
extension Pose {
  func mixed(_ b: Pose, _ w: Float) -> Pose {
    var q = b.orientation; if simd_dot(orientation.vector, q.vector) < 0 { q = simd_quatf(vector: -q.vector) }
    var out = Pose(position: position + (b.position - position) * w, orientation: simd_slerp(orientation, q, w), scale: scale + (b.scale - scale) * w, opacity: opacity + (b.opacity - opacity) * w)
    if !b.others.isEmpty { out.others = b.others; for (k, v) in b.others { if let a = others[k] { out.others[k] = a + (v - a) * w } } }; return out
  }
}

extension SCNNode {
  /// The nodes that the paths of an animation here can name: those below, itself, and the bones of its skins, which can be elsewhere.
  func named(_ wanted: Dictionary<String, Curve>.Keys) -> [String: SCNNode] {
    var out: [String: SCNNode] = [:], skins: [SCNSkinner] = []
    enumerateHierarchy { n, _ in for case let name? in [n.entity, n.name] where out[name] == nil && wanted.contains(name) { out[name] = n }; if let s = n.skinner { skins.append(s) } }
    if out.count < wanted.count { for s in skins { for b in s.bones { for case let name? in [b.entity, b.name] where out[name] == nil && wanted.contains(name) { out[name] = b } } } }
    return out
  }
}
