@_exported import CoreGraphics
@_exported import Foundation
@_exported import GLKit  // whose math Apple's SceneKit brings along
@_exported import QuartzCore
@_exported import UIKit
@_exported import simd

// MARK: Vectors and matrices. A matrix has the layout of simd's: m11 to m14 are its first column.

public typealias SCNFloat = Float
public struct SCNVector3: Sendable {
  public var x: Float, y: Float, z: Float
  public init() { (x, y, z) = (0, 0, 0) }
  public init(x: Float, y: Float, z: Float) { (self.x, self.y, self.z) = (x, y, z) }
  public init(_ x: Float, _ y: Float, _ z: Float) { (self.x, self.y, self.z) = (x, y, z) }
  public init(_ x: Double, _ y: Double, _ z: Double) { (self.x, self.y, self.z) = (Float(x), Float(y), Float(z)) }
  public init(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) { (self.x, self.y, self.z) = (Float(x), Float(y), Float(z)) }
  public init(_ x: Int, _ y: Int, _ z: Int) { (self.x, self.y, self.z) = (Float(x), Float(y), Float(z)) }
  public init(_ v: simd_float3) { (x, y, z) = (v.x, v.y, v.z) }
  public init(_ v: simd_double3) { (x, y, z) = (Float(v.x), Float(v.y), Float(v.z)) }
}
public struct SCNVector4: Sendable {
  public var x: Float, y: Float, z: Float, w: Float
  public init() { (x, y, z, w) = (0, 0, 0, 0) }
  public init(x: Float, y: Float, z: Float, w: Float) { (self.x, self.y, self.z, self.w) = (x, y, z, w) }
  public init(_ x: Float, _ y: Float, _ z: Float, _ w: Float) { (self.x, self.y, self.z, self.w) = (x, y, z, w) }
  public init(_ x: Double, _ y: Double, _ z: Double, _ w: Double) { self.init(Float(x), Float(y), Float(z), Float(w)) }
  public init(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat, _ w: CGFloat) { self.init(Float(x), Float(y), Float(z), Float(w)) }
  public init(_ x: Int, _ y: Int, _ z: Int, _ w: Int) { self.init(Float(x), Float(y), Float(z), Float(w)) }
  public init(_ v: simd_float4) { self.init(v.x, v.y, v.z, v.w) }
  public init(_ v: simd_double4) { self.init(v.x, v.y, v.z, v.w) }
}
public typealias SCNQuaternion = SCNVector4
public struct SCNMatrix4: Sendable {
  public var m11: Float = 0, m12: Float = 0, m13: Float = 0, m14: Float = 0, m21: Float = 0, m22: Float = 0, m23: Float = 0, m24: Float = 0
  public var m31: Float = 0, m32: Float = 0, m33: Float = 0, m34: Float = 0, m41: Float = 0, m42: Float = 0, m43: Float = 0, m44: Float = 0
  public init() {}
  public init(m11: Float, m12: Float, m13: Float, m14: Float, m21: Float, m22: Float, m23: Float, m24: Float, m31: Float, m32: Float, m33: Float, m34: Float, m41: Float, m42: Float, m43: Float, m44: Float) {
    (self.m11, self.m12, self.m13, self.m14, self.m21, self.m22, self.m23, self.m24) = (m11, m12, m13, m14, m21, m22, m23, m24)
    (self.m31, self.m32, self.m33, self.m34, self.m41, self.m42, self.m43, self.m44) = (m31, m32, m33, m34, m41, m42, m43, m44)
  }
  public init(_ m: simd_float4x4) {
    let (a, b, c, d) = m.columns
    self.init(m11: a.x, m12: a.y, m13: a.z, m14: a.w, m21: b.x, m22: b.y, m23: b.z, m24: b.w, m31: c.x, m32: c.y, m33: c.z, m34: c.w, m41: d.x, m42: d.y, m43: d.z, m44: d.w)
  }
}
extension SIMD3 where Scalar == Float {
  public init(_ v: SCNVector3) { self.init(v.x, v.y, v.z) }
}
extension SIMD3 where Scalar == Double {
  public init(_ v: SCNVector3) { self.init(Double(v.x), Double(v.y), Double(v.z)) }
}
extension SIMD4 where Scalar == Float {
  public init(_ v: SCNVector4) { self.init(v.x, v.y, v.z, v.w) }
  var xyz: SIMD3<Float> { SIMD3(x, y, z) }
}
extension simd_float4x4 {
  public init(_ m: SCNMatrix4) {
    self.init(columns: (SIMD4(m.m11, m.m12, m.m13, m.m14), SIMD4(m.m21, m.m22, m.m23, m.m24), SIMD4(m.m31, m.m32, m.m33, m.m34), SIMD4(m.m41, m.m42, m.m43, m.m44)))
  }
  static let same = simd_float4x4(1)
  init(position p: SIMD3<Float>, _ q: simd_quatf, scale s: SIMD3<Float>) {
    let r = simd_float3x3(q)
    self.init(columns: (SIMD4(r.columns.0 * s.x, 0), SIMD4(r.columns.1 * s.y, 0), SIMD4(r.columns.2 * s.z, 0), SIMD4(p, 1)))
  }
  /// The three parts that `init(position:_:scale:)` puts together. Skew is lost.
  var parts: (position: SIMD3<Float>, turn: simd_quatf, scale: SIMD3<Float>) {
    var a = columns.0.xyz, b = columns.1.xyz, c = columns.2.xyz
    var s = SIMD3(simd_length(a), simd_length(b), simd_length(c))
    if simd_dot(simd_cross(a, b), c) < 0 { s.x = -s.x }
    a = s.x == 0 ? SIMD3(1, 0, 0) : a / s.x; b = s.y == 0 ? SIMD3(0, 1, 0) : b / s.y; c = s.z == 0 ? SIMD3(0, 0, 1) : c / s.z
    return (columns.3.xyz, simd_quatf(simd_float3x3(a, b, c)), s)
  }
  func point(_ p: SIMD3<Float>) -> SIMD3<Float> { (self * SIMD4(p, 1)).xyz }
  func vector(_ v: SIMD3<Float>) -> SIMD3<Float> { (self * SIMD4(v, 0)).xyz }
}

public let SCNVector3Zero = SCNVector3(), SCNVector4Zero = SCNVector4(), SCNMatrix4Identity = SCNMatrix4(simd_float4x4(1))
public func SCNVector3Make(_ x: Float, _ y: Float, _ z: Float) -> SCNVector3 { SCNVector3(x, y, z) }
public func SCNVector4Make(_ x: Float, _ y: Float, _ z: Float, _ w: Float) -> SCNVector4 { SCNVector4(x, y, z, w) }
public func SCNVector3EqualToVector3(_ a: SCNVector3, _ b: SCNVector3) -> Bool { SIMD3<Float>(a) == SIMD3<Float>(b) }
public func SCNVector4EqualToVector4(_ a: SCNVector4, _ b: SCNVector4) -> Bool { SIMD4<Float>(a) == SIMD4<Float>(b) }
public func SCNVector3ToFloat3(_ v: SCNVector3) -> simd_float3 { SIMD3(v) }
public func SCNVector4ToFloat4(_ v: SCNVector4) -> simd_float4 { SIMD4(v) }
public func SCNMatrix4ToMat4(_ m: SCNMatrix4) -> simd_float4x4 { simd_float4x4(m) }
public func SCNVector3FromFloat3(_ v: simd_float3) -> SCNVector3 { SCNVector3(v) }
public func SCNVector4FromFloat4(_ v: simd_float4) -> SCNVector4 { SCNVector4(v) }
public func SCNMatrix4FromMat4(_ m: simd_float4x4) -> SCNMatrix4 { SCNMatrix4(m) }
public func SCNMatrix4MakeTranslation(_ x: Float, _ y: Float, _ z: Float) -> SCNMatrix4 { var m = SCNMatrix4Identity; (m.m41, m.m42, m.m43) = (x, y, z); return m }
public func SCNMatrix4MakeScale(_ x: Float, _ y: Float, _ z: Float) -> SCNMatrix4 { SCNMatrix4(simd_float4x4(diagonal: SIMD4(x, y, z, 1))) }
public func SCNMatrix4MakeRotation(_ angle: Float, _ x: Float, _ y: Float, _ z: Float) -> SCNMatrix4 {
  SCNMatrix4(simd_float4x4(position: .zero, turn(angle, SIMD3(x, y, z)), scale: .one))
}
/// The first change happens first: `Mult(a, b)` applies `a`, then `b`.
public func SCNMatrix4Mult(_ a: SCNMatrix4, _ b: SCNMatrix4) -> SCNMatrix4 { SCNMatrix4(simd_float4x4(b) * simd_float4x4(a)) }
public func SCNMatrix4Translate(_ m: SCNMatrix4, _ x: Float, _ y: Float, _ z: Float) -> SCNMatrix4 { SCNMatrix4Mult(m, SCNMatrix4MakeTranslation(x, y, z)) }
public func SCNMatrix4Scale(_ m: SCNMatrix4, _ x: Float, _ y: Float, _ z: Float) -> SCNMatrix4 { SCNMatrix4Mult(m, SCNMatrix4MakeScale(x, y, z)) }
public func SCNMatrix4Rotate(_ m: SCNMatrix4, _ angle: Float, _ x: Float, _ y: Float, _ z: Float) -> SCNMatrix4 { SCNMatrix4Mult(m, SCNMatrix4MakeRotation(angle, x, y, z)) }
public func SCNMatrix4Invert(_ m: SCNMatrix4) -> SCNMatrix4 { let a = simd_float4x4(m); return a.determinant == 0 ? m : SCNMatrix4(a.inverse) }
public func SCNMatrix4IsIdentity(_ m: SCNMatrix4) -> Bool { SCNMatrix4EqualToMatrix4(m, SCNMatrix4Identity) }
public func SCNMatrix4EqualToMatrix4(_ a: SCNMatrix4, _ b: SCNMatrix4) -> Bool { simd_float4x4(a) == simd_float4x4(b) }

func turn(_ angle: Float, _ axis: SIMD3<Float>) -> simd_quatf { simd_length_squared(axis) == 0 ? simd_quatf(ix: 0, iy: 0, iz: 0, r: 1) : simd_quatf(angle: angle, axis: simd_normalize(axis)) }
/// Euler angles as SceneKit defines them: x turns first, then y, then z.
func turn(euler e: SIMD3<Float>) -> simd_quatf { turn(e.z, SIMD3(0, 0, 1)) * turn(e.y, SIMD3(0, 1, 0)) * turn(e.x, SIMD3(1, 0, 0)) }
func euler(_ q: simd_quatf) -> SIMD3<Float> {
  let m = simd_float3x3(q), (a, b, c) = m.columns
  let y = asin(max(-1, min(1, -a.z)))
  return abs(a.z) < 0.99999 ? SIMD3(atan2(b.z, c.z), y, atan2(a.y, a.x)) : SIMD3(atan2(-c.y, b.y), y, 0)
}
/// A turn that takes `from` to `to`.
func turn(from: SIMD3<Float>, to: SIMD3<Float>) -> simd_quatf {
  let a = simd_normalize(from), b = simd_normalize(to), d = simd_dot(a, b)
  if d > 0.999999 { return turn(0, .zero) }
  if d < -0.999999 { return turn(.pi, simd_length(simd_cross(a, SIMD3(1, 0, 0))) > 0.01 ? simd_cross(a, SIMD3(1, 0, 0)) : simd_cross(a, SIMD3(0, 1, 0))) }
  return turn(acos(d), simd_cross(a, b))
}
extension simd_quatf {
  var bits: SIMD4<Float> { vector }
  /// The axis and the angle.
  var spin: SCNVector4 { let q = vector.w < 0 ? -vector : vector, s = simd_length(q.xyz); return s < 1e-6 ? SCNVector4() : SCNVector4(SIMD4(q.xyz / s, 2 * atan2(s, q.w))) }
}

// MARK: What changes what is seen. A view draws again when the count has moved.

enum Changes {
  nonisolated(unsafe) private(set) static var count = 0
  nonisolated(unsafe) private static var drawing: pthread_t?
  static func note() { if let drawing, pthread_equal(drawing, pthread_self()) != 0 { return }; count &+= 1 }
  /// For what goes on by itself while drawing, and needs another frame.
  static func again() { count &+= 1 }
  /// Lights, cameras and copies that are made only to draw with are no changes, or a scene at rest would be drawn forever.
  static func apart<T>(_ body: () -> T) -> T { let outer = drawing; drawing = pthread_self(); defer { drawing = outer }; return body() }
}

// MARK: Transactions

public class SCNTransaction: NSObject {
  final class Level { var duration = 0.0, timing: CAMediaTimingFunction?, off = false, done: (() -> Void)?, open = 1, values: [String: Any] = [:] }
  nonisolated(unsafe) static var levels: [Level] = []
  nonisolated(unsafe) private static var base = Level()
  static var top: Level { levels.last ?? base }
  public class func begin() { let l = Level(); l.duration = levels.isEmpty ? 0.25 : top.duration; l.timing = top.timing; l.off = top.off; levels.append(l) }
  public class func commit() {
    guard let level = levels.popLast() else { return }
    guard let done = level.done else { return }
    DispatchQueue.main.asyncAfter(deadline: .now() + (level.off ? 0 : level.duration)) { done() }
  }
  public class func flush() {}
  public class func lock() {}
  public class func unlock() {}
  public class var animationDuration: CFTimeInterval { get { top.duration } set { top.duration = newValue } }
  public class var animationTimingFunction: CAMediaTimingFunction? { get { top.timing } set { top.timing = newValue } }
  public class var disableActions: Bool { get { top.off } set { top.off = newValue } }
  public class var completionBlock: (() -> Void)? { get { top.done } set { top.done = newValue } }
  /*override*/ public class func value(forKey key: String) -> Any? { top.values[key] }
  /*override*/ public class func setValue(_ value: Any?, forKey key: String) { top.values[key] = value }
}

/// Values on their way from what was seen to what was set.
struct Tweens {
  struct Tween { var from: SIMD4<Float>, start: Double, duration: Double, curve: (Float) -> Float, turns: Bool }
  private var all: [String: Tween] = [:]
  var isEmpty: Bool { all.isEmpty }
  /// Called before the value changes. A turn takes the short way round.
  mutating func change(_ key: String, from seen: @autoclosure () -> SIMD4<Float>, turns: Bool = false) {
    Changes.note()
    let level = SCNTransaction.top
    guard level.duration > 0, !level.off else { if !all.isEmpty { all[key] = nil }; return }
    all[key] = Tween(from: seen(), start: CACurrentMediaTime(), duration: level.duration, curve: easing(level.timing), turns: turns)
  }
  func seen(_ key: String, _ model: SIMD4<Float>, at time: Double = CACurrentMediaTime()) -> SIMD4<Float> {
    guard !all.isEmpty, let t = all[key] else { return model }
    let p = Float((time - t.start) / t.duration)
    if p >= 1 { return model }
    let e = t.curve(max(p, 0))
    return t.turns ? simd_slerp(simd_quatf(vector: t.from), simd_quatf(vector: model), e).vector : t.from + (model - t.from) * e
  }
  /// Whether something still moves.
  mutating func active(at time: Double) -> Bool { if !all.isEmpty { all = all.filter { time < $0.value.start + $0.value.duration + 0.05 } }; return !all.isEmpty }
}
func easing(_ f: CAMediaTimingFunction?) -> (Float) -> Float {
  guard let f else { return { $0 * $0 * (3 - 2 * $0) } }
  var a: [Float] = [0, 0], b: [Float] = [0, 0]
  f.getControlPoint(at: 1, values: &a); f.getControlPoint(at: 2, values: &b)
  return { [a, b] x in
    if a[0] == a[1], b[0] == b[1] { return x }
    func at(_ t: Float, _ i: Int) -> Float { let u = 1 - t; return 3 * u * u * t * a[i] + 3 * u * t * t * b[i] + t * t * t }
    var low: Float = 0, high: Float = 1
    for _ in 0..<20 { let m = (low + high) / 2; if at(m, 0) < x { low = m } else { high = m } }
    return at((low + high) / 2, 1)
  }
}

// MARK: GLKit's forms

public func SCNVector3ToGLKVector3(_ vector: SCNVector3) -> GLKVector3 { GLKVector3Make(vector.x, vector.y, vector.z) }
public func SCNVector3FromGLKVector3(_ vector: GLKVector3) -> SCNVector3 { SCNVector3(x: vector.x, y: vector.y, z: vector.z) }
public func SCNVector4ToGLKVector4(_ vector: SCNVector4) -> GLKVector4 { GLKVector4Make(vector.x, vector.y, vector.z, vector.w) }
public func SCNVector4FromGLKVector4(_ vector: GLKVector4) -> SCNVector4 { SCNVector4(x: vector.x, y: vector.y, z: vector.z, w: vector.w) }
public func SCNMatrix4ToGLKMatrix4(_ mat: SCNMatrix4) -> GLKMatrix4 {
  GLKMatrix4Make(mat.m11, mat.m12, mat.m13, mat.m14, mat.m21, mat.m22, mat.m23, mat.m24, mat.m31, mat.m32, mat.m33, mat.m34, mat.m41, mat.m42, mat.m43, mat.m44)
}
public func SCNMatrix4FromGLKMatrix4(_ mat: GLKMatrix4) -> SCNMatrix4 {
  SCNMatrix4(m11: mat.m00, m12: mat.m01, m13: mat.m02, m14: mat.m03, m21: mat.m10, m22: mat.m11, m23: mat.m12, m24: mat.m13,
             m31: mat.m20, m32: mat.m21, m33: mat.m22, m34: mat.m23, m41: mat.m30, m42: mat.m31, m43: mat.m32, m44: mat.m33)
}
