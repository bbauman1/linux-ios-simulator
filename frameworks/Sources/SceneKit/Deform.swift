import ModelIO
import Foundation
import UIKit
import simd

// Geometries that change their shape: a morpher mixes them with others, and a skinner moves their points with bones.

public enum SCNMorpherCalculationMode: Int, Sendable { case normalized, additive }

open class SCNMorpher: NSObject, NSCopying, SCNAnimatable {
  open var targets: [SCNGeometry] = [] { didSet { while given.count < targets.count { given.append(0) }; Changes.note() } }
  open var calculationMode = SCNMorpherCalculationMode.normalized { didSet { Changes.note() } }
  open var unifiesNormals = false { didSet { Changes.note() } }
  private var given: [Float] = [], tweens = Tweens()
  weak var owner: SCNNode?

  public override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = SCNMorpher(); (c.targets, c.calculationMode, c.unifiesNormals, c.given) = (targets, calculationMode, unifiesNormals, given); return c }
  open var weights: [NSNumber] { get { given.prefix(targets.count).map { NSNumber(value: $0) } } set { for (i, w) in newValue.enumerated() { setWeight(CGFloat(w.doubleValue), forTargetAt: i) } } }
  open func weight(forTargetAt index: Int) -> CGFloat { given.indices.contains(index) ? CGFloat(given[index]) : 0 }
  open func setWeight(_ weight: CGFloat, forTargetAt index: Int) {
    guard index >= 0, index < 1 << 16 else { return }; while given.count <= index { given.append(0) }
    let old = tweens.seen("\(index)", SIMD4(repeating: given[index])); given[index] = Float(weight); tweens.change("\(index)", from: old)
  }
  private func place(_ name: String) -> Int? { targets.firstIndex { $0.name == name } }
  open func weight(forTargetNamed name: String) -> CGFloat { place(name).map { weight(forTargetAt: $0) } ?? 0 }
  open func setWeight(_ weight: CGFloat, forTargetNamed name: String) { if let i = place(name) { setWeight(weight, forTargetAt: i) } }

  // Animations of the morpher's own belong to its node, under the same paths.
  open func addAnimation(_ animation: SCNAnimationProtocol, forKey key: String?) { owner?.addAnimation(animation, forKey: key) }
  open func removeAnimation(forKey key: String) { owner?.removeAnimation(forKey: key) }
  open func removeAllAnimations() { owner?.removeAllAnimations() }
  open var animationKeys: [String] { owner?.animationKeys ?? [] }

  func active(at time: Double) -> Bool { tweens.active(at: time) }
  func seen(at time: Double) -> [Float] { targets.indices.map { tweens.seen("\($0)", SIMD4(repeating: given[$0]), at: time).x } }
  func index(_ part: Substring) -> Int? {
    guard part.hasPrefix("weights["), part.hasSuffix("]") else { return nil }; let inner = part.dropFirst(8).dropLast()
    return Int(inner) ?? place(inner.trimmingCharacters(in: CharacterSet(charactersIn: "\"'")))
  }
  func mix(_ base: Mesh, _ weights: [Float]) -> Mesh {
    var points = base.points, normals = base.normals, turned = false
    if calculationMode == .normalized { let rest = 1 - weights.reduce(0, +); if rest != 1 { points = points.map { $0 * rest }; normals = normals.map { $0 * rest }; turned = true } }
    for (target, w) in zip(targets, weights) where w != 0 {
      let m = target.mesh; for i in 0..<min(points.count, m.points.count) { points[i] += m.points[i] * w }
      if !unifiesNormals, target.hasNormals { for i in 0..<min(normals.count, m.normals.count) { normals[i] += m.normals[i] * w }; turned = true }
      // Its base's normals stand in for the ones it lacks.
      else if calculationMode == .normalized { for i in 0..<normals.count { normals[i] += base.normals[i] * w } }
    }
    return Mesh(base, points, unifiesNormals ? nil : turned ? normals.map { simd_length_squared($0) > 0 ? simd_normalize($0) : $0 } : normals)
  }
}

open class SCNSkinner: NSObject {
  open weak var skeleton: SCNNode?
  open var baseGeometry: SCNGeometry? { didSet { Changes.note() } }
  open var baseGeometryBindTransform = SCNMatrix4Identity { didSet { Changes.note() } }
  open private(set) var boneInverseBindTransforms: [NSValue]?, bones: [SCNNode]
  public let boneWeights: SCNGeometrySource, boneIndices: SCNGeometrySource
  /// Four bones for each point, then the next four where a point has more.
  private let sets: [(weights: [SIMD4<Float>], places: [SIMD4<Float>])], back: [simd_float4x4]
  private static func set(_ s: SCNGeometrySource, from first: Int) -> [SIMD4<Float>] {
    if s.componentsPerVector <= 4 { return s.vectors() }
    return SCNGeometrySource(data: s.data, semantic: s.semantic, vectorCount: s.vectorCount, usesFloatComponents: s.usesFloatComponents, componentsPerVector: min(4, s.componentsPerVector - first), bytesPerComponent: s.bytesPerComponent, dataOffset: s.dataOffset + first * s.bytesPerComponent, dataStride: s.dataStride).vectors()
  }

  /// Without matrices, the bones stand now where the geometry fits them.
  public init(baseGeometry: SCNGeometry?, bones: [SCNNode], boneInverseBindTransforms: [NSValue]?, boneWeights: SCNGeometrySource, boneIndices: SCNGeometrySource) {
    (self.baseGeometry, self.bones, self.boneInverseBindTransforms, self.boneWeights, self.boneIndices) = (baseGeometry, bones, boneInverseBindTransforms, boneWeights, boneIndices)
    // A geometry with one bone for each point leaves its weight out of the four numbers.
    sets = stride(from: 0, to: max(1, min(boneWeights.componentsPerVector, boneIndices.componentsPerVector)), by: 4).map { (Self.set(boneWeights, from: $0), Self.set(boneIndices, from: $0)) }
    back = bones.enumerated().map { i, bone in boneInverseBindTransforms.flatMap { i < $0.count ? simd_float4x4($0[i].scnMatrix4Value) : nil } ?? bone.simdWorldTransform.inverse }
  }
  /// The same skin on other bones
  init(_ other: SCNSkinner, bone: (SCNNode) -> SCNNode) {
    (baseGeometry, baseGeometryBindTransform, boneInverseBindTransforms, boneWeights, boneIndices) = (other.baseGeometry, other.baseGeometryBindTransform, other.boneInverseBindTransforms, other.boneWeights, other.boneIndices)
    (sets, back, bones, skeleton) = (other.sets, other.back, other.bones.map(bone), other.skeleton.map(bone))
  }
  /// The shape in the world's coordinates
  func bend(_ base: Mesh, at time: Double) -> Mesh {
    let bind = simd_float4x4(baseGeometryBindTransform), turns = zip(bones, back).map { $0.drawnWorld(at: time) * $1 * bind }, tilts = turns.map { $0.determinant != 0 ? $0.inverse.transpose : $0 }
    var points = base.points, normals = base.normals
    for i in points.indices {
      var p = SIMD3<Float>.zero, n = SIMD3<Float>.zero, sum: Float = 0
      for (weights, places) in sets where i < weights.count && i < places.count { let w = weights[i], b = places[i]; for c in 0..<4 where w[c] != 0 { let bone = Int(b[c]); guard turns.indices.contains(bone) else { continue }; p += turns[bone].point(base.points[i]) * w[c]; n += tilts[bone].vector(base.normals[i]) * w[c]; sum += w[c] } }
      if sum > 0 { points[i] = p; normals[i] = simd_length_squared(n) > 0 ? simd_normalize(n) : n }
    }
    return Mesh(base, points, normals)
  }
}

extension SCNNode {
  /// What is drawn for a geometry of this node: its shape and where it stands.
  func shape(_ g: SCNGeometry, _ world: simd_float4x4, at time: Double) -> (mesh: Mesh, world: simd_float4x4) {
    guard morpher != nil || skinner != nil else { return (g.mesh(at: time), world) }
    var mesh = g.mesh(at: time)
    if let morpher, !morpher.targets.isEmpty { mesh = morpher.mix(mesh, weights(morpher, at: time)) }
    if let skinner { return (skinner.bend(mesh, at: time), .same) }
    return (mesh, world)
  }
  private func weights(_ morpher: SCNMorpher, at time: Double) -> [Float] {
    var all = morpher.seen(at: time), node: SCNNode = self, prefix = ""
    while true {
      if !node.playing.isEmpty {
        var pose = Pose(position: .zero, orientation: turn(0, .zero), scale: .one, opacity: 1)
        for (i, w) in all.enumerated() { pose.others[prefix + "morpher.weights[\(i)]"] = w; if let name = morpher.targets[i].name { pose.others[prefix + "morpher.weights[\"\(name)\"]"] = w; pose.others[prefix + "morpher.weights[\(name)]"] = w } }
        let before = pose.others; for a in node.playing { a.apply(to: &pose, at: time) }
        for (path, w) in pose.others where w != before[path] { if let i = morpher.index(path.dropFirst(prefix.count + 8)) { all[i] = w } }
      }
      guard let up = node.parent, let i = up.childNodes.firstIndex(where: { $0 === node }) else { return all }
      prefix = "childNodes[\(i)]." + prefix; node = up
    }
  }
}

public protocol _SCNPaths: NSObjectProtocol {}
extension SCNNode: _SCNPaths {}
extension _SCNPaths where Self: SCNNode {
  // MARK: Values by a path, such as "childNodes[0].morpher.weights[2]" or "position.x"

  private func find(_ path: String) -> (SCNNode, String) {
    var node: SCNNode = self, rest = path[...]
    while rest.hasPrefix("childNodes["), let end = rest.firstIndex(of: "]"), let i = Int(rest[..<end].dropFirst(11)), node.childNodes.indices.contains(i) { node = node.childNodes[i]; rest = rest[rest.index(after: end)...].drop { $0 == "." } }
    if rest.hasPrefix("/"), let dot = rest.firstIndex(of: "."), let other = node.childNode(withName: String(rest[rest.index(after: rest.startIndex)..<dot]), recursively: true) { node = other; rest = rest[rest.index(after: dot)...] }
    return (node, String(rest))
  }
#if !SIM_OBJC_RUNTIME
  public func setValue(_ value: Any?, forKeyPath keyPath: String) { setByPath(value, keyPath) }
  public func value(forKeyPath keyPath: String) -> Any? { byPath(keyPath) }
#endif
  func setByPath(_ value: Any?, _ keyPath: String) {
    let (node, path) = find(keyPath)
    if path.hasPrefix("morpher."), let m = node.morpher, let i = m.index(path.dropFirst(8)), let w = Playing.number(value) { return m.setWeight(CGFloat(w.x), forTargetAt: i) }
    var pose = node.pose
    if let now = pose.value(path), let v = Playing.number(value) {
      _ = now; pose.set(path, v)
      switch path.split(separator: ".").first {
      case "position": node.simdPosition = pose.position
      case "scale": node.simdScale = pose.scale
      case "opacity": node.opacity = CGFloat(pose.opacity)
      default: node.simdOrientation = pose.orientation
      }
    } else { node.setValue(value, forKey: path) }
  }
  func byPath(_ keyPath: String) -> Any? {
    let (node, path) = find(keyPath)
    if path.hasPrefix("morpher."), let m = node.morpher, let i = m.index(path.dropFirst(8)) { return NSNumber(value: Double(m.weight(forTargetAt: i))) }
    if let v = node.pose.value(path) { return path.contains(".") || path == "opacity" ? NSNumber(value: v.x) : path == "rotation" || path == "orientation" ? SCNVector4(v) as Any : SCNVector3(v.xyz) as Any }
    return node.value(forKey: path)
  }
}

extension Mesh {
  /// The same faces with other points. Without normals, the faces give them.
  convenience init(_ other: Mesh, _ points: [SIMD3<Float>], _ normals: [SIMD3<Float>]?) {
    self.init(); (self.points, places, colors, parts) = (points, other.places, other.colors, other.parts); if let normals { self.normals = normals } else { flatNormals() }
  }
}

// MARK: Animations that can be stopped

open class SCNAnimationPlayer: NSObject, SCNAnimatable {
  public let animation: SCNAnimation
  weak var node: SCNNode?; var key = ""
  public init(animation: SCNAnimation) { self.animation = animation }
  public convenience init?(coder: NSCoder) { nil }
  open var paused = false { didSet { if paused != oldValue { renew() } } }
  open var speed: CGFloat = 1 { didSet { if speed != oldValue { renew() } } }
  open var blendFactor: CGFloat = 1 { didSet { if blendFactor != oldValue { node?.share(key, Float(blendFactor)) } } }
  /// How far it had come when it stopped
  private var reached = 0.0, since: Double?
  private func renew() {
    let now = CACurrentMediaTime(); if let since { reached += (now - since) * was }
    was = Double(speed); since = paused || since == nil ? nil : now; if paused { node?.halt(key, at: reached) } else { node?.run(self, from: reached); since = now }
  }
  private var was = 1.0
  /// For an animation that already runs without a player
  func began(at time: Double) { since = time }
  open func play() { paused = false; reached = 0; was = Double(speed); since = CACurrentMediaTime(); if let node { node.run(self, from: 0); animation.animationDidStart?(animation, node) } }
  open func stop() { since = nil; reached = 0; node?.removeRunning(key) }
  open func stop(withBlendOutDuration seconds: TimeInterval) { since = nil; reached = 0; node?.removeRunning(key, seconds) }
  open func addAnimation(_ animation: SCNAnimationProtocol, forKey key: String?) {}
  open func removeAnimation(forKey key: String) {}
  open func removeAllAnimations() {}
  open var animationKeys: [String] { [] }
}

// MARK: Reading files

public enum SCNSceneSourceStatus: Int, Sendable { case error = -1, parsing = 4, validating = 8, processing = 12, complete = 16 }
public typealias SCNSceneSourceStatusHandler = (Float, SCNSceneSourceStatus, (any Error)?, UnsafeMutablePointer<ObjCBool>) -> Void

/// A scene file. Reads what SCNScene reads: .scn, .dae and .obj files.
open class SCNSceneSource: NSObject {
  public typealias LoadingOption = SCNScene.LoadingOption
  public struct AnimationImportPolicy: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let play = Self(rawValue: "playOnce"), playRepeatedly = Self(rawValue: "playRepeatedly"), doNotPlay = Self(rawValue: "keep"), playUsingSceneTimeBase = Self(rawValue: "playUsingSceneTime")
  }
  open private(set) var url: URL?, data: Data?
  private var read: SCNScene?
  public override init() { super.init() }
  public init?(url: URL, options: [LoadingOption: Any]? = nil) { self.url = url; super.init() }
  public init?(data: Data, options: [LoadingOption: Any]? = nil) { self.data = data; super.init() }
  open func scene(options: [LoadingOption: Any]? = nil) throws -> SCNScene { let it = try url.map { try SCNScene(url: $0, options: options) } ?? SCNScene(_data: data ?? Data(), options); read = it; return it }
  open func scene(options: [LoadingOption: Any]? = nil, statusHandler: SCNSceneSourceStatusHandler?) -> SCNScene? {
    var stop = ObjCBool(false); statusHandler?(0, .parsing, nil, &stop); if stop.boolValue { return nil }
    do { let it = try scene(options: options); statusHandler?(1, .complete, nil, &stop); return it } catch { statusHandler?(0, .error, error, &stop); return nil }
  }

  /// Everything in the file that has a name, with its name
  private var entries: [(name: String, entry: NSObject)] {
    guard let scene = read ?? (try? scene(options: nil)) else { return [] }; var out: [(String, NSObject)] = []
    func add(_ name: String?, _ one: NSObject?) { if let name, let one, !out.contains(where: { $0.1 === one }) { out.append((name, one)) } }
    scene.rootNode.enumerateHierarchy { n, _ in
      add(n.name, n); add(n.geometry?.name, n.geometry); add(n.light?.name, n.light); add(n.camera?.name, n.camera); for m in n.geometry?.materials ?? [] { add(m.name, m) }
      if let s = n.skinner { add(n.name, s) }; if let m = n.morpher { add(n.name, m) }
    }
    for (id, one) in scene.identified.sorted(by: { $0.key < $1.key }) where !out.contains(where: { $0.0 == id && $0.1 === one }) { out.append((id, one)) }
    return out
  }
  open func identifiersOfEntries(withClass entryClass: AnyClass) -> [String] { entries.filter { type(of: $0.entry) == entryClass || _simIsA($0.entry, entryClass) }.map(\.name) }
  open func entryWithIdentifier<T>(_ uid: String, withClass entryClass: T.Type) -> T? { entries.lazy.filter { $0.name == uid }.compactMap { $0.entry as? T }.first }
  open func entries(passingTest predicate: (Any, String, UnsafeMutablePointer<ObjCBool>) -> Bool) -> [Any] {
    var out: [Any] = [], stop = ObjCBool(false); for one in entries { if predicate(one.entry, one.name, &stop) { out.append(one.entry) }; if stop.boolValue { break } }; return out
  }
  open func property(forKey key: String) -> Any? { nil }
}
private func _simIsA(_ object: NSObject, _ type: AnyClass) -> Bool { var c: AnyClass? = Swift.type(of: object); while let now = c { if now == type { return true }; c = _getSuperclass(now) }; return false }
extension SCNScene {
  convenience init(_data data: Data, _ options: [LoadingOption: Any]?) throws {
    if data.starts(with: [0x50, 0x4b]) || data.starts(with: Array("PXR-USDC".utf8)) || data.starts(with: Array("#usda".utf8)) { let file = USDScene(try _USDStage(data, nil)); self.init(); file.fill(self, options: options); return }
    if Collada.fits(data) { let file = try Collada(data, folder: URL(fileURLWithPath: "/"), name: ""); self.init(); file.fill(self, options: options); identified = file.entries; return }
    let file = try SceneFile(data); self.init(); file.fill(self)
  }
}

public typealias SCNAnimationDidStartBlock = (SCNAnimation, any SCNAnimatable) -> Void
public typealias SCNAnimationDidStopBlock = (SCNAnimation, any SCNAnimatable, Bool) -> Void
public typealias SCNAnimationEventBlock = (any SCNAnimationProtocol, Any, Bool) -> Void
public typealias SCNBindingBlock = (UInt32, UInt32, SCNNode?, SCNRenderer) -> Void
public typealias SCNSceneExportProgressHandler = (Float, (any Error)?, UnsafeMutablePointer<ObjCBool>) -> Void
