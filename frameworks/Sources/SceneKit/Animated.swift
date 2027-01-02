import Foundation
import QuartzCore
import UIKit
import simd

/// The animations of a material, a light or a camera. A node's own are in Node.swift.
public final class _SCNMoves {
  struct Move { var key: String, playing: Playing, held: Double? }
  private var all: [Move] = []
  /// The names of the values that can move, by the path that an app uses
  private let names: [String: String]
  /// Whether any other path is the name of a value too, such as an argument of a shader modifier
  private let rest: Bool
  init(_ names: [String: String], rest: Bool = false) { self.names = names; self.rest = rest }
  func knows(_ path: String) -> Bool { rest || names[path] != nil }
  private func name(_ path: String) -> String? { names[path] ?? (rest ? path : nil) }

  func seen(_ name: String, _ model: SIMD4<Float>, at time: Double = CACurrentMediaTime()) -> SIMD4<Float> {
    guard !all.isEmpty else { return model }
    var out = model
    for m in all { Playing.follow(m.playing.animation, (m.held ?? time) - m.playing.start, nil, { self.name($0) == name ? out : nil }) { if self.name($0) == name { out = $1 } } }
    return out
  }
  /// Takes out what has ended, and tells its delegate. Returns whether something still moves.
  func active(at time: Double) -> Bool {
    guard !all.isEmpty else { return false }
    for m in all where m.held == nil && !m.playing.over && m.playing.done(at: time) {
      if m.playing.animation.isRemovedOnCompletion { all.removeAll { $0.key == m.key } } else if let i = all.firstIndex(where: { $0.key == m.key }) { all[i].playing.over = true }
      m.playing.animation.delegate?.animationDidStop?(m.playing.animation, finished: true)
    }
    return all.contains { $0.held == nil && !$0.playing.over }
  }
  func add(_ a: CAAnimation, _ key: String?) {
    let key = key ?? UUID().uuidString; all.removeAll { $0.key == key }
    all.append(Move(key: key, playing: Playing(animation: a, start: CACurrentMediaTime(), key: key), held: nil)); Changes.note(); a.delegate?.animationDidStart?(a)
  }
  func remove(_ key: String?) { all.removeAll { key == nil || $0.key == key }; Changes.note() }
  var keys: [String] { all.map(\.key) }
  /// What the animations are for, such as "radius"
  var paths: [String] {
    func inside(_ a: CAAnimation) -> [String] { (a as? CAAnimationGroup)?.animations?.flatMap(inside) ?? (a as? CAPropertyAnimation)?.keyPath.map { [$0] } ?? [] }
    return all.isEmpty ? [] : all.flatMap { inside($0.playing.animation) }
  }
  func find(_ key: String) -> CAAnimation? { all.first { $0.key == key }?.playing.animation }
  func pause(_ key: String, _ stop: Bool) {
    guard let i = all.firstIndex(where: { $0.key == key }), (all[i].held != nil) != stop else { return }; let now = CACurrentMediaTime()
    if let held = all[i].held { let p = all[i].playing; all[i].playing = Playing(animation: p.animation, start: p.start + now - held, key: key, over: p.over); all[i].held = nil } else { all[i].held = now }
    Changes.note()
  }
  func paused(_ key: String) -> Bool { all.first { $0.key == key }?.held != nil }
}

public protocol _SCNAnimated: SCNAnimatable { var _moves: _SCNMoves { get } }
extension _SCNAnimated {
  /// The part that a path leads to, such as "diffuse.contents" of a material
  public func addAnimation(_ animation: SCNAnimationProtocol, forKey key: String?) {
    guard let a = animation as? CAAnimation ?? (animation as? SCNAnimation)?.source else { return }
    if let m = self as? SCNMaterial, let path = (a as? CAPropertyAnimation)?.keyPath, let dot = path.firstIndex(of: "."), let part = m.part(path[..<dot]) {
      let inner = a.copy() as! CAPropertyAnimation; inner.keyPath = String(path[path.index(after: dot)...]); inner.delegate = a.delegate; return part._moves.add(inner, key)
    }
    _moves.add(a, key)
  }
  public func removeAnimation(forKey key: String) { _moves.remove(key); for p in parts { p._moves.remove(key) } }
  public func removeAnimation(forKey key: String, blendOutDuration: CGFloat) { removeAnimation(forKey: key) }
  public func removeAnimation(forKey key: String, fadeOutDuration: CGFloat) { removeAnimation(forKey: key) }
  public func removeAllAnimations() { _moves.remove(nil); for p in parts { p._moves.remove(nil) } }
  public func removeAllAnimations(withBlendOutDuration: CGFloat) { removeAllAnimations() }
  public var animationKeys: [String] { _moves.keys + parts.flatMap { $0._moves.keys } }
  public func animation(forKey key: String) -> CAAnimation? { _moves.find(key) ?? parts.lazy.compactMap { $0._moves.find(key) }.first }
  public func pauseAnimation(forKey key: String) { _moves.pause(key, true); for p in parts { p._moves.pause(key, true) } }
  public func resumeAnimation(forKey key: String) { _moves.pause(key, false); for p in parts { p._moves.pause(key, false) } }
  public func isAnimationPaused(forKey key: String) -> Bool { _moves.paused(key) || parts.contains { $0._moves.paused(key) } }
  private var parts: [SCNMaterialProperty] { (self as? SCNMaterial)?.all ?? [] }
}
extension SCNMaterialProperty: _SCNAnimated {}
extension SCNMaterial: _SCNAnimated {}
extension SCNLight: _SCNAnimated {}
extension SCNCamera: _SCNAnimated {}
extension SCNGeometry: _SCNAnimated {}
extension SCNConstraint: _SCNAnimated {}
extension SCNParticleSystem: _SCNAnimated {}

extension SCNMaterial {
  func part(_ name: Substring) -> SCNMaterialProperty? {
    switch name {
    case "diffuse": diffuse; case "ambient": ambient; case "specular": specular; case "emission": emission; case "transparent": transparent; case "reflective": reflective; case "multiply": multiply; case "normal": normal
    case "ambientOcclusion": ambientOcclusion; case "selfIllumination": selfIllumination; case "metalness": metalness; case "roughness": roughness; case "displacement": displacement; default: nil
    }
  }
}

extension SCNNode {
  /// Who owns the value at the end of a path like "geometry.firstMaterial.diffuse.contents", and what is left of the path there
  func owner(of path: String) -> (any _SCNAnimated, String)? {
    func rest(_ start: String) -> String? { path.hasPrefix(start) ? String(path.dropFirst(start.count)) : nil }
    if let p = rest("light."), let light { return (light, p) }
    if let p = rest("camera."), let camera { return (camera, p) }
    if let p = rest("geometry.firstMaterial."), let m = geometry?.firstMaterial { return (m, p) }
    if let p = rest("geometry.materials["), let end = p.firstIndex(of: "]"), let i = Int(p[..<end]), let all = geometry?.materials, all.indices.contains(i) { return (all[i], String(p[end...].dropFirst(2))) }
    if let p = rest("geometry."), let geometry { return (geometry, p) }
    if let p = rest("constraints["), let end = p.firstIndex(of: "]"), let i = Int(p[..<end]), let constraints, constraints.indices.contains(i) { return (constraints[i], String(p[end...].dropFirst(2))) }
    if let p = rest("particleSystems["), let end = p.firstIndex(of: "]"), let i = Int(p[..<end]), let particleSystems, particleSystems.indices.contains(i) { return (particleSystems[i], String(p[end...].dropFirst(2))) }
    return nil
  }
  open func animation(forKey key: String) -> CAAnimation? { animations(key).first }
  open func pauseAnimation(forKey key: String) { animationPlayer(forKey: key)?.paused = true }
  open func resumeAnimation(forKey key: String) { animationPlayer(forKey: key)?.paused = false }
  open func isAnimationPaused(forKey key: String) -> Bool { animationPlayer(forKey: key)?.paused ?? false }
  open func setAnimationSpeed(_ speed: CGFloat, forKey key: String) { animationPlayer(forKey: key)?.speed = speed }
  open func removeAnimation(forKey key: String, fadeOutDuration: CGFloat) { removeAnimation(forKey: key) }
  open func removeAllAnimations(withBlendOutDuration: CGFloat) { removeAllAnimations() }
}
