import Foundation
internal import SimSound

public enum SCNActionTimingMode: Int, Sendable { case linear, easeIn, easeOut, easeInEaseOut }
public typealias SCNActionTimingFunction = (Float) -> Float

open class SCNAction: NSObject, NSCopying {
  indirect enum Kind {
    case now((SCNNode) -> Void)
    /// Called once when it starts, then with the progress from 0 to 1.
    /// The second part gets the node again, because keeping it would keep it alive.
    case over((SCNNode) -> (SCNNode, Float) -> Void)
    case sequence([SCNAction]), group([SCNAction]), times(SCNAction, Int?)
  }
  let kind: Kind
  private let back: (() -> SCNAction)?
  open var duration: TimeInterval, speed: CGFloat = 1, timingMode = SCNActionTimingMode.linear, timingFunction: SCNActionTimingFunction?
  init(_ kind: Kind, _ duration: TimeInterval, back: (() -> SCNAction)? = nil) { (self.kind, self.duration, self.back) = (kind, duration, back); super.init() }
  public required init?(coder: NSCoder) { nil }
  open func copy(with zone: NSZone? = nil) -> Any { dressed(SCNAction(kind, duration, back: back)) }
  private func dressed(_ a: SCNAction) -> SCNAction { (a.speed, a.timingMode, a.timingFunction) = (speed, timingMode, timingFunction); return a }
  /// An action that can't be turned around is returned as it is.
  open func reversed() -> SCNAction {
    switch kind {
    case .sequence(let all): dressed(.sequence(all.reversed().map { $0.reversed() }))
    case .group(let all): dressed(.group(all.map { $0.reversed() }))
    case .times(let a, let n): dressed(n.map { .repeat(a.reversed(), count: $0) } ?? .repeatForever(a.reversed()))
    default: dressed(back?() ?? (copy() as! SCNAction))
    }
  }
  func ease(_ t: Float) -> Float {
    if let timingFunction { return timingFunction(t) }
    return switch timingMode { case .linear: t; case .easeIn: t * t; case .easeOut: t * (2 - t); case .easeInEaseOut: t * t * (3 - 2 * t) }
  }

  /// A change by an amount, so that several can run at once.
  private static func by(_ d: TimeInterval, _ change: @escaping (SCNNode, Float) -> Void, back: @escaping () -> SCNAction) -> SCNAction {
    SCNAction(.over { _ in var last: Float = 0; return { change($0, $1 - last); last = $1 } }, d, back: back)
  }
  public class func move(by delta: SCNVector3, duration: TimeInterval) -> SCNAction {
    by(duration, { $0.simdPosition += SIMD3(delta) * $1 }) { move(by: SCNVector3(-SIMD3<Float>(delta)), duration: duration) }
  }
  public class func moveBy(x: CGFloat, y: CGFloat, z: CGFloat, duration: TimeInterval) -> SCNAction { move(by: SCNVector3(x, y, z), duration: duration) }
  public class func move(to place: SCNVector3, duration: TimeInterval) -> SCNAction {
    SCNAction(.over { node in let from = node.simdPosition; return { $0.simdPosition = from + (SIMD3(place) - from) * $1 } }, duration)
  }
  public class func rotateBy(x: CGFloat, y: CGFloat, z: CGFloat, duration: TimeInterval) -> SCNAction {
    let d = SIMD3(Float(x), Float(y), Float(z)), angle = simd_length(d)
    return by(duration, { $0.simdOrientation = turn(angle * $1, d) * $0.simdOrientation }) { rotateBy(x: -x, y: -y, z: -z, duration: duration) }
  }
  public class func rotate(by angle: CGFloat, around axis: SCNVector3, duration: TimeInterval) -> SCNAction {
    by(duration, { $0.simdOrientation = turn(Float(angle) * $1, SIMD3(axis)) * $0.simdOrientation }) { rotate(by: -angle, around: axis, duration: duration) }
  }
  public class func rotateTo(x: CGFloat, y: CGFloat, z: CGFloat, duration: TimeInterval) -> SCNAction { rotateTo(x: x, y: y, z: z, duration: duration, usesShortestUnitArc: false) }
  public class func rotateTo(x: CGFloat, y: CGFloat, z: CGFloat, duration: TimeInterval, usesShortestUnitArc short: Bool) -> SCNAction {
    let to = SIMD3(Float(x), Float(y), Float(z))
    return SCNAction(.over { node in
      if short { let from = node.simdOrientation, end = turn(euler: to); return { $0.simdOrientation = simd_slerp(from, end, $1) } }
      let from = node.simdEulerAngles; return { $0.simdEulerAngles = from + (to - from) * $1 }
    }, duration)
  }
  public class func rotate(toAxisAngle to: SCNVector4, duration: TimeInterval) -> SCNAction {
    SCNAction(.over { node in let from = node.simdOrientation, end = turn(to.w, SIMD3(to.x, to.y, to.z)); return { $0.simdOrientation = simd_slerp(from, end, $1) } }, duration)
  }
  public class func scale(by scale: CGFloat, duration: TimeInterval) -> SCNAction {
    SCNAction(.over { node in let from = node.simdScale; return { $0.simdScale = from * (1 + (Float(scale) - 1) * $1) } }, duration) { self.scale(by: 1 / scale, duration: duration) }
  }
  public class func scale(to scale: CGFloat, duration: TimeInterval) -> SCNAction {
    SCNAction(.over { node in let from = node.simdScale; return { $0.simdScale = from + (SIMD3(repeating: Float(scale)) - from) * $1 } }, duration)
  }
  public class func fadeOpacity(to opacity: CGFloat, duration: TimeInterval) -> SCNAction {
    SCNAction(.over { node in let from = node.opacity; return { $0.opacity = from + (opacity - from) * CGFloat($1) } }, duration)
  }
  public class func fadeOpacity(by delta: CGFloat, duration: TimeInterval) -> SCNAction { by(duration, { $0.opacity += delta * CGFloat($1) }) { fadeOpacity(by: -delta, duration: duration) } }
  public class func fadeIn(duration: TimeInterval) -> SCNAction { SCNAction(fadeOpacity(to: 1, duration: duration).kind, duration) { fadeOut(duration: duration) } }
  public class func fadeOut(duration: TimeInterval) -> SCNAction { SCNAction(fadeOpacity(to: 0, duration: duration).kind, duration) { fadeIn(duration: duration) } }
  public class func hide() -> SCNAction { SCNAction(.now { $0.isHidden = true }, 0) { unhide() } }
  public class func unhide() -> SCNAction { SCNAction(.now { $0.isHidden = false }, 0) { hide() } }
  public class func removeFromParentNode() -> SCNAction { SCNAction(.now { $0.removeFromParentNode() }, 0) }
  public class func wait(duration: TimeInterval) -> SCNAction { SCNAction(.over { _ in { _, _ in } }, duration) }
  public class func wait(duration: TimeInterval, withRange range: TimeInterval) -> SCNAction { wait(duration: max(0, duration + .random(in: -range / 2...max(range / 2, -range / 2)))) }
  public class func run(_ block: @escaping (SCNNode) -> Void) -> SCNAction { SCNAction(.now(block), 0) }
  public class func run(_ block: @escaping (SCNNode) -> Void, queue: DispatchQueue) -> SCNAction { SCNAction(.now { node in queue.async { block(node) } }, 0) }
  public class func customAction(duration: TimeInterval, action: @escaping (SCNNode, CGFloat) -> Void) -> SCNAction { SCNAction(.over { _ in { action($0, CGFloat(Double($1) * duration)) } }, duration) }
  public class func sequence(_ all: [SCNAction]) -> SCNAction { SCNAction(.sequence(all), all.reduce(0) { $0 + $1.duration / Double(max($1.speed, 1e-9)) }) }
  public class func group(_ all: [SCNAction]) -> SCNAction { SCNAction(.group(all), all.map { $0.duration / Double(max($0.speed, 1e-9)) }.max() ?? 0) }
  public class func `repeat`(_ action: SCNAction, count: Int) -> SCNAction { SCNAction(.times(action, count), action.duration * Double(count)) }
  public class func repeatForever(_ action: SCNAction) -> SCNAction { SCNAction(.times(action, nil), .infinity) }
  public class func playAudio(_ source: SCNAudioSource, waitForCompletion wait: Bool) -> SCNAction {
    let start = SCNAction(.now { $0.addAudioPlayer(SCNAudioPlayer(source: source)) }, 0)
    return wait ? .group([start, .wait(duration: source.length / Double(max(source.rate, 0.05)))]) : start
  }
  public class func javaScriptAction(withScript script: String, duration: TimeInterval) -> SCNAction { wait(duration: duration) }
}
/// It sounds the same from every place in the scene.
open class SCNAudioSource: NSObject {
  open var volume: Float = 1, rate: Float = 1, loops = false, isPositional = true, shouldStream = false, reverbBlend: Float = 0
  let location: String
  private(set) lazy var length = simsound_length(location)
  private var ready: Sound?
  public init?(fileNamed name: String) { guard let path = Bundle.main.path(forResource: name, ofType: nil) ?? (name.hasPrefix("/") && FileManager.default.fileExists(atPath: name) ? name : nil) else { return nil }; location = path; super.init() }
  public init?(url: URL) { location = url.isFileURL ? url.path : url.absoluteString; super.init() }
  open func load() { ready = Sound(location) }
}
/// A sound that goes on for as long as somebody keeps this, or to its end.
final class Sound: @unchecked Sendable {
  private let player: OpaquePointer
  private final class End: @unchecked Sendable { var call: (() -> Void)? }
  private let end = End()
  init(_ location: String) { player = simsound_player_open(location); simsound_player_prepare(player, 0) }
  deinit { simsound_player_close(player) }
  func play(_ source: SCNAudioSource, _ done: @escaping () -> Void) {
    end.call = done
    simsound_player_on_end(player, { context in let end = Unmanaged<End>.fromOpaque(context!).takeUnretainedValue(); DispatchQueue.main.async { end.call?() } }, Unmanaged.passUnretained(end).toOpaque())
    simsound_player_set_volume(player, source.volume, 0, 0)
    simsound_player_play(player, 0, Double(source.rate), source.loops ? -1 : 0)
  }
}
open class SCNAudioPlayer: NSObject {
  public let audioSource: SCNAudioSource?
  open var willStartPlayback: (() -> Void)?, didFinishPlayback: (() -> Void)?
  private var sound: Sound?
  public init(source: SCNAudioSource) { audioSource = source; super.init() }
  func start(_ done: @escaping () -> Void) {
    guard let audioSource else { return }
    willStartPlayback?(); sound = Sound(audioSource.location)
    sound!.play(audioSource) { [weak self] in self?.sound = nil; self?.didFinishPlayback?(); done() }
  }
  func stop() { sound = nil }
}
extension SCNNode {
  public func addAudioPlayer(_ player: SCNAudioPlayer) {
    audioPlayers.append(player); player.start { [weak self, weak player] in self?.audioPlayers.removeAll { $0 === player } }
  }
  public func removeAudioPlayer(_ player: SCNAudioPlayer) { if audioPlayers.contains(where: { $0 === player }) { player.stop(); audioPlayers.removeAll { $0 === player } } }
  public func removeAllAudioPlayers() { for player in audioPlayers { player.stop() }; audioPlayers = [] }
}

/// An action on its way in one node.
final class Running {
  private let action: SCNAction
  private var time = 0.0, apply: ((SCNNode, Float) -> Void)?, parts: [Running?] = [], at = 0, started = false
  init(_ action: SCNAction) { self.action = action }
  /// Goes on by some seconds. Returns those that are left when it is done, or nil when it isn't.
  func step(_ seconds: Double, _ node: SCNNode) -> Double? {
    let speed = Double(action.speed), seconds = seconds * speed
    func rest(_ s: Double) -> Double { speed > 0 ? s / speed : 0 }
    switch action.kind {
    case .now(let body): body(node); return rest(seconds)
    case .over(let start):
      if apply == nil { apply = start(node) }
      time += seconds
      guard time < action.duration else { apply!(node, action.ease(1)); return rest(time - action.duration) }
      apply!(node, action.ease(Float(time / action.duration))); return nil
    case .sequence(let all):
      var left = seconds
      while at < all.count {
        if parts.isEmpty { parts = [Running(all[at])] }
        guard let more = parts[0]!.step(left, node) else { return nil }
        left = more; parts = []; at += 1
      }
      return rest(left)
    case .group(let all):
      if !started { started = true; parts = all.map { Running($0) }; time = .infinity }
      for i in parts.indices { if let part = parts[i], let left = part.step(seconds, node) { parts[i] = nil; time = min(time, left) } else if parts[i] == nil { time = min(time, seconds) } }
      return parts.allSatisfy { $0 == nil } ? rest(time == .infinity ? seconds : time) : nil
    case .times(let one, let count):
      var left = seconds, rounds = 0
      while count.map({ at < $0 }) ?? true {
        if parts.isEmpty { parts = [Running(one)] }
        guard let more = parts[0]!.step(left, node) else { return nil }
        // An endless action that takes no time runs once in a frame.
        rounds = more == left ? rounds + 1 : 0; left = more; parts = []; at += 1
        if count == nil, rounds > 0 { return nil }
      }
      return rest(left)
    }
  }
}

// MARK: Core Animation's animations on a node

public protocol SCNAnimatable: NSObjectProtocol {
  func addAnimation(_ animation: SCNAnimationProtocol, forKey key: String?)
  func removeAnimation(forKey key: String)
  func removeAllAnimations()
  var animationKeys: [String] { get }
}
public protocol SCNAnimationProtocol: NSObjectProtocol {}
extension CAAnimation: SCNAnimationProtocol {}
open class SCNAnimation: NSObject, SCNAnimationProtocol {
  let source: CAAnimation
  public init(caAnimation: CAAnimation) { source = caAnimation; super.init(); (duration, repeatCount, autoreverses, isRemovedOnCompletion, timingFunction) = (source.duration, CGFloat(source.repeatCount), source.autoreverses, source.isRemovedOnCompletion, nil)
    (startDelay, timeOffset, fillsForward, fillsBackward, keyPath) = (source.delay(at: CACurrentMediaTime()), source.timeOffset, [.forwards, .both].contains(source.fillMode), [.backwards, .both].contains(source.fillMode), (source as? CAPropertyAnimation)?.keyPath)
  }
  /// The animation with what was set here
  var made: CAAnimation {
    let a = source.copy() as! CAAnimation; (a.delegate, a.duration, a.repeatCount, a.autoreverses, a.isRemovedOnCompletion) = (source.delegate, duration, Float(repeatCount), autoreverses, isRemovedOnCompletion)
    (a.beginTime, a.timeOffset, a.fillMode) = (startDelay, timeOffset, fillsForward ? (fillsBackward ? .both : .forwards) : fillsBackward ? .backwards : .removed)
    if let f = timingFunction as? CAMediaTimingFunction { a.timingFunction = f }
    if let p = a as? CAPropertyAnimation { p.keyPath = keyPath }
    return a
  }
  open var duration = 0.25, keyPath: String?, timingFunction: Any?, blendInDuration = 0.0, blendOutDuration = 0.0, isRemovedOnCompletion = true, isAppliedOnCompletion = false
  open var repeatCount: CGFloat = 0, autoreverses = false, startDelay = 0.0, timeOffset = 0.0, fillsForward = false, fillsBackward = false, usesSceneTimeBase = false, isAdditive = false, isCumulative = false
}

extension CAAnimation {
  /// How long it waits. Apps give a length, or a time of the clock as for a layer: whichever `beginTime` is nearer to.
  func delay(at now: Double) -> Double { abs(beginTime - now) < beginTime ? max(0, beginTime - now) : max(0, beginTime) }
}

struct Playing {
  /// From when its own `beginTime` counts, if it is added now
  static func begin(_ a: CAAnimation) -> Double { let now = CACurrentMediaTime(); return now + a.delay(at: now) - max(0, a.beginTime) }
  let animation: CAAnimation, start: Double, key: String
  var over = false
  /// Where it is between its start and its end, or nil after its end.
  static func progress(_ a: CAAnimation, _ elapsed: Double, _ whole: Double?) -> Double? {
    let one = a.duration > 0 ? a.duration : whole ?? 0.25, time = (elapsed - max(a.beginTime, 0)) * Double(a.speed) + a.timeOffset
    if time < 0 { return a.fillMode == .backwards || a.fillMode == .both ? 0 : nil }
    let round = a.autoreverses ? one * 2 : one, total = a.repeatDuration > 0 ? a.repeatDuration : a.repeatCount > 0 ? round * Double(a.repeatCount) : round
    if time >= total { return a.isRemovedOnCompletion ? nil : a.fillMode == .forwards || a.fillMode == .both ? (a.autoreverses ? 0 : 1) : nil }
    let t = time.truncatingRemainder(dividingBy: round) / one
    return t > 1 ? 2 - t : t
  }
  func done(at time: Double) -> Bool {
    let a = animation; if a.repeatCount == .infinity { return false }
    let one = a.duration > 0 ? a.duration : 0.25
    return (time - start - max(a.beginTime, 0)) * Double(a.speed) >= (a.repeatDuration > 0 ? a.repeatDuration : one * (a.autoreverses ? 2 : 1) * Double(a.repeatCount > 0 ? a.repeatCount : 1))
  }
  func apply(to pose: inout Pose, at time: Double) { var p = pose; Playing.follow(animation, time - start, nil, { p.value($0) }) { p.set($0, $1) }; pose = p }
  /// Hands on what an animation says now. `value` gives what a path has without it, or nil for one that isn't meant.
  static func follow(_ a: CAAnimation, _ elapsed: Double, _ whole: Double?, _ value: (String) -> SIMD4<Float>?, _ set: (String, SIMD4<Float>) -> Void) {
    guard let t = progress(a, elapsed, whole) else { return }
    let e = a.timingFunction.map { easing($0)(Float(t)) } ?? Float(t)
    switch a {
    case let g as CAAnimationGroup:
      let long = a.duration > 0 ? a.duration : 0.25
      for child in g.animations ?? [] { follow(child, Double(e) * long, long, value, set) }
    case let b as CABasicAnimation:
      guard let path = b.keyPath, let now = value(path) else { return }
      let from = number(b.fromValue), to = number(b.toValue), by = number(b.byValue)
      let start = from ?? (to != nil && by != nil ? to! - by! : now), end = to ?? (by != nil ? start + by! : now)
      set(path, start + (end - start) * e)
    case let k as CAKeyframeAnimation:
      guard let path = k.keyPath, value(path) != nil else { return }
      let values = (k.values ?? []).compactMap(number); guard let first = values.first else { return }
      let last = values.count - 1; guard last > 0 else { return set(path, first) }
      let times = k.keyTimes.flatMap { $0.count == values.count ? $0.map(\.floatValue) : nil } ?? values.indices.map { Float($0) / Float(last) }
      let i = max(0, min(last - 1, (times.lastIndex { $0 <= e } ?? 0))), part = times[i + 1] > times[i] ? min(1, (e - times[i]) / (times[i + 1] - times[i])) : 1
      set(path, k.calculationMode == .discrete ? values[part >= 1 ? i + 1 : i] : values[i] + (values[i + 1] - values[i]) * part)
    default: break
    }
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
// Four numbers fit into Foundation's rectangle.
extension NSValue {
  public convenience init(scnVector4 v: SCNVector4) { self.init(rect: CGRect(x: Double(v.x), y: Double(v.y), width: Double(v.z), height: Double(v.w))) }
  public convenience init(scnVector3 v: SCNVector3) { self.init(scnVector4: SCNVector4(v.x, v.y, v.z, 0)) }
  public var scnVector4Value: SCNVector4 { let r = rectValue; return SCNVector4(r.origin.x, r.origin.y, r.size.width, r.size.height) }
  public convenience init(scnMatrix4 m: SCNMatrix4) {
    let c = simd_float4x4(m), f = [c.columns.0, c.columns.1, c.columns.2, c.columns.3].flatMap { [$0.x, $0.y, $0.z, $0.w] }; self.init(bytes: f, objCType: "[16f]")
  }
  public var scnMatrix4Value: SCNMatrix4 {
    guard String(cString: objCType) == "[16f]" else { return SCNMatrix4Identity }
    var f = [Float](repeating: 0, count: 16); getValue(&f); func c(_ i: Int) -> SIMD4<Float> { SIMD4(f[i], f[i + 1], f[i + 2], f[i + 3]) }; return SCNMatrix4(simd_float4x4(columns: (c(0), c(4), c(8), c(12))))
  }
  public var scnVector3Value: SCNVector3 { let v = scnVector4Value; return SCNVector3(v.x, v.y, v.z) }
}

/// What an animation can change in a node.
struct Pose {
  var position: SIMD3<Float>, orientation: simd_quatf, scale: SIMD3<Float>, opacity: Float
  /// Numbers with a path of their own, such as the weights of a morpher
  var others: [String: Float] = [:]
  var matrix: simd_float4x4 { simd_float4x4(position: position, orientation, scale: scale) }
  private static let axes: [Substring: Int] = ["x": 0, "y": 1, "z": 2, "w": 3]
  func value(_ path: String) -> SIMD4<Float>? {
    if let one = others[path] { return SIMD4(repeating: one) }
    let parts = path.split(separator: "."), whole: SIMD4<Float>
    switch parts.first {
    case "position": whole = SIMD4(position, 0)
    case "scale": whole = SIMD4(scale, 0)
    case "eulerAngles": whole = SIMD4(euler(orientation), 0)
    case "rotation": whole = SIMD4(orientation.spin)
    case "orientation": whole = orientation.vector
    case "opacity": return SIMD4(repeating: opacity)
    default: return nil
    }
    return parts.count > 1 ? Pose.axes[parts[1]].map { SIMD4(repeating: whole[$0]) } : whole
  }
  mutating func set(_ path: String, _ v: SIMD4<Float>) {
    if others[path] != nil { others[path] = v.x; return }
    let parts = path.split(separator: "."); guard var whole = parts.first.flatMap({ value(String($0)) }) else { return }
    if parts.count > 1, let i = Pose.axes[parts[1]] { whole[i] = v.x } else { whole = v }
    switch parts[0] {
    case "position": position = whole.xyz
    case "scale": scale = whole.xyz
    case "eulerAngles": orientation = turn(euler: whole.xyz)
    case "rotation": orientation = turn(whole.w, whole.xyz)
    case "orientation": orientation = simd_quatf(vector: simd_normalize(whole))
    case "opacity": opacity = whole.x
    default: break
    }
  }
}
