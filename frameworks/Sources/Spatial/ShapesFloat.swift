// Made from Shapes.swift by scripts/spatial-float.sh.


/// Rounds away what is left of a calculation when two values are compared
private let tiny: Float = 1e-4

public struct Angle2DFloat: Hashable, Codable, Sendable, Comparable {
  public var radians: Float
  public init() { radians = 0 }
  public init(radians: Float) { self.radians = radians }
  public init(degrees: Float) { radians = degrees * .pi / 180 }
  @_disfavoredOverload public init<T: BinaryFloatingPoint>(radians: T) { self.radians = Float(radians) }
  @_disfavoredOverload public init<T: BinaryFloatingPoint>(degrees: T) { self.init(degrees: Float(degrees)) }
  public var degrees: Float { get { radians * 180 / .pi } set { radians = newValue * .pi / 180 } }
  public static func radians(_ v: Float) -> Self { .init(radians: v) }
  public static func degrees(_ v: Float) -> Self { .init(degrees: v) }
  public static let zero = Self()
  /// The same direction between -π and π
  public var normalized: Self { .init(radians: Foundation.atan2(Foundation.sin(radians), Foundation.cos(radians))) }
  public static func acos(_ v: Float) -> Self { .init(radians: Foundation.acos(v)) }
  public static func asin(_ v: Float) -> Self { .init(radians: Foundation.asin(v)) }
  public static func atan(_ v: Float) -> Self { .init(radians: Foundation.atan(v)) }
  public static func acosh(_ v: Float) -> Self { .init(radians: Foundation.acosh(v)) }
  public static func asinh(_ v: Float) -> Self { .init(radians: Foundation.asinh(v)) }
  public static func atanh(_ v: Float) -> Self { .init(radians: Foundation.atanh(v)) }
  public static func atan2(y: Float, x: Float) -> Self { .init(radians: Foundation.atan2(y, x)) }
  public static func < (a: Self, b: Self) -> Bool { a.radians < b.radians }
  public static prefix func + (a: Self) -> Self { a }
  public static prefix func - (a: Self) -> Self { .init(radians: -a.radians) }
  public static func + (a: Self, b: Self) -> Self { .init(radians: a.radians + b.radians) }
  public static func - (a: Self, b: Self) -> Self { .init(radians: a.radians - b.radians) }
  public static func += (a: inout Self, b: Self) { a = a + b }
  public static func -= (a: inout Self, b: Self) { a = a - b }
}
public func cos(_ a: Angle2DFloat) -> Float { Foundation.cos(a.radians) }
public func sin(_ a: Angle2DFloat) -> Float { Foundation.sin(a.radians) }
public func cosh(_ a: Angle2DFloat) -> Float { Foundation.cosh(a.radians) }
public func sinh(_ a: Angle2DFloat) -> Float { Foundation.sinh(a.radians) }
public func tanh(_ a: Angle2DFloat) -> Float { Foundation.tanh(a.radians) }
public func tan(_ a: Angle2DFloat) -> Float { Foundation.tan(a.radians) }

// MARK: What shapes have in common

public protocol Primitive3DFloat {
  static var zero: Self { get }
  static var infinity: Self { get }
  var isFinite: Bool { get }
  var isNaN: Bool { get }
  var isZero: Bool { get }
  func applying(_ t: AffineTransform3DFloat) -> Self
  func applying(_ t: ProjectiveTransform3DFloat) -> Self
  func applying(_ p: Pose3DFloat) -> Self
  func applying(_ p: ScaledPose3DFloat) -> Self
}
extension Primitive3DFloat {
  public func applying(_ p: Pose3DFloat) -> Self { applying(AffineTransform3DFloat(pose: p)) }
  public func applying(_ p: ScaledPose3DFloat) -> Self { applying(AffineTransform3DFloat(scaledPose: p)) }
  public func unapplying(_ t: AffineTransform3DFloat) -> Self { t.inverse.map { applying($0) } ?? self }
  public func unapplying(_ t: ProjectiveTransform3DFloat) -> Self { t.inverse.map { applying($0) } ?? self }
  public func unapplying(_ p: Pose3DFloat) -> Self { applying(p.inverse) }
  public func unapplying(_ p: ScaledPose3DFloat) -> Self { applying(p.inverse) }
  public mutating func apply(_ t: AffineTransform3DFloat) { self = applying(t) }
  public mutating func apply(_ t: ProjectiveTransform3DFloat) { self = applying(t) }
  public mutating func apply(_ p: Pose3DFloat) { self = applying(p) }
  public mutating func apply(_ p: ScaledPose3DFloat) { self = applying(p) }
  public mutating func unapply(_ t: AffineTransform3DFloat) { self = unapplying(t) }
  public mutating func unapply(_ t: ProjectiveTransform3DFloat) { self = unapplying(t) }
  public mutating func unapply(_ p: Pose3DFloat) { self = unapplying(p) }
}
public protocol Translatable3DFloat { func translated(by v: Vector3DFloat) -> Self }
extension Translatable3DFloat {
  public func translated(by s: Size3DFloat) -> Self { translated(by: Vector3DFloat(s)) }
  public mutating func translate(by v: Vector3DFloat) { self = translated(by: v) }
  public mutating func translate(by s: Size3DFloat) { self = translated(by: s) }
}
public protocol Rotatable3DFloat { func rotated(by r: Rotation3DFloat) -> Self }
extension Rotatable3DFloat {
  public func rotated(by q: simd_quatf) -> Self { rotated(by: Rotation3DFloat(q)) }
  public mutating func rotate(by r: Rotation3DFloat) { self = rotated(by: r) }
  public mutating func rotate(by q: simd_quatf) { self = rotated(by: q) }
}
public protocol Scalable3DFloat { func scaled(by s: Size3DFloat) -> Self }
extension Scalable3DFloat {
  public func scaledBy(x: Float = 1, y: Float = 1, z: Float = 1) -> Self { scaled(by: Size3DFloat(width: x, height: y, depth: z)) }
  public func uniformlyScaled(by k: Float) -> Self { scaled(by: Size3DFloat(width: k, height: k, depth: k)) }
  public mutating func scale(by s: Size3DFloat) { self = scaled(by: s) }
  public mutating func scaleBy(x: Float = 1, y: Float = 1, z: Float = 1) { self = scaledBy(x: x, y: y, z: z) }
  public mutating func uniformlyScale(by k: Float) { self = uniformlyScaled(by: k) }
}
public enum AxisWithFactorsFloat: Hashable, Sendable {
  case xAxis(yShearFactor: Float, zShearFactor: Float), yAxis(xShearFactor: Float, zShearFactor: Float), zAxis(xShearFactor: Float, yShearFactor: Float)
  var matrix: simd_float3x3 {
    switch self {
    case .xAxis(let y, let z): return simd_float3x3(simd_float3(1, y, z), simd_float3(0, 1, 0), simd_float3(0, 0, 1))
    case .yAxis(let x, let z): return simd_float3x3(simd_float3(1, 0, 0), simd_float3(x, 1, z), simd_float3(0, 0, 1))
    case .zAxis(let x, let y): return simd_float3x3(simd_float3(1, 0, 0), simd_float3(0, 1, 0), simd_float3(x, y, 1))
    }
  }
}
public protocol Shearable3DFloat { func sheared(_ shear: AxisWithFactorsFloat) -> Self }
extension Shearable3DFloat { public mutating func shear(_ s: AxisWithFactorsFloat) { self = sheared(s) } }
public protocol VolumetricFloat {
  var size: Size3DFloat { get }
  func contains(_ other: Self) -> Bool
  func contains(point: Point3DFloat) -> Bool
  func intersection(_ other: Self) -> Self?
  func union(_ other: Self) -> Self
}
extension VolumetricFloat {
  public func contains(anyOf points: [Point3DFloat]) -> Bool { points.contains { contains(point: $0) } }
  public func containsAny(of points: [Point3DFloat]) -> Bool { contains(anyOf: points) }
  public mutating func formUnion(_ other: Self) { self = union(other) }
  public mutating func formIntersection(_ other: Self) { if let both = intersection(other) { self = both } }
}
/// ThreeFloat numbers, whatever they mean
protocol ThreeFloat: Codable, Hashable { var vector: simd_float3 { get set }; init(vector: simd_float3) }
extension ThreeFloat {
  func near(_ other: Self, _ by: Float) -> Bool { let d = simd_abs(vector - other.vector); return d.x <= by && d.y <= by && d.z <= by }
  var finite: Bool { vector.x.isFinite && vector.y.isFinite && vector.z.isFinite }
  var nan: Bool { vector.x.isNaN || vector.y.isNaN || vector.z.isNaN }
}

public struct Point3DFloat: ThreeFloat, Hashable, Codable, Sendable, Primitive3DFloat, Translatable3DFloat, Rotatable3DFloat, Scalable3DFloat, Shearable3DFloat {
  public var vector: simd_float3
  public init() { vector = .zero }
  public init(vector: simd_float3) { self.vector = vector }
  public init(_ v: simd_float3) { vector = v }
  public init(x: Float = 0, y: Float = 0, z: Float = 0) { vector = .init(x, y, z) }
  @_disfavoredOverload public init<T: BinaryFloatingPoint>(x: T = 0, y: T = 0, z: T = 0) { vector = .init(Float(x), Float(y), Float(z)) }
  public init(_ v: Vector3DFloat) { vector = v.vector }
  public init(_ s: Size3DFloat) { vector = s.vector }
  public init(_ c: SphericalCoordinates3DFloat) { self.init(Vector3DFloat(c)) }
  public var x: Float { get { vector.x } set { vector.x = newValue } }
  public var y: Float { get { vector.y } set { vector.y = newValue } }
  public var z: Float { get { vector.z } set { vector.z = newValue } }
  public static let zero = Self(), infinity = Self(vector: .init(repeating: .infinity))
  public var isFinite: Bool { finite }
  public var isNaN: Bool { nan }
  public var isZero: Bool { vector == .zero }
  public var magnitudeSquared: Float { simd_length_squared(vector) }
  public func distance(to p: Self) -> Float { simd_distance(vector, p.vector) }
  public func isApproximatelyEqual(to p: Self, tolerance: Float = sqrt(.ulpOfOne)) -> Bool { near(p, tolerance) }
  public func applying(_ t: AffineTransform3DFloat) -> Self { .init(t.matrix * simd_float4(vector, 1)) }
  public func applying(_ t: ProjectiveTransform3DFloat) -> Self { let v = t.matrix * simd_float4(vector, 1); return .init(simd_float3(v.x, v.y, v.z) / v.w) }
  public func translated(by v: Vector3DFloat) -> Self { .init(vector + v.vector) }
  public func rotated(by r: Rotation3DFloat) -> Self { .init(r.quaternion.act(vector)) }
  public func rotated(by r: Rotation3DFloat, around p: Point3DFloat) -> Self { .init(r.quaternion.act(vector - p.vector) + p.vector) }
  public func rotated(by q: simd_quatf, around p: Point3DFloat) -> Self { rotated(by: Rotation3DFloat(q), around: p) }
  public func scaled(by s: Size3DFloat) -> Self { .init(vector * s.vector) }
  public mutating func scale(by k: Float) { vector *= k }
  public func sheared(_ s: AxisWithFactorsFloat) -> Self { .init(s.matrix * vector) }
  public mutating func clamp(to r: Rect3DFloat) { vector = simd_clamp(vector, r.min.vector, r.max.vector) }
  public func clamped(to r: Rect3DFloat) -> Self { var p = self; p.clamp(to: r); return p }
  public func rotation(to p: Self) -> Rotation3DFloat { Vector3DFloat(self).rotation(to: Vector3DFloat(p)) }
  public static prefix func - (a: Self) -> Self { .init(-a.vector) }
  public static func + (a: Self, b: Vector3DFloat) -> Self { .init(a.vector + b.vector) }
  public static func + (a: Self, b: Size3DFloat) -> Self { .init(a.vector + b.vector) }
  public static func - (a: Self, b: Vector3DFloat) -> Self { .init(a.vector - b.vector) }
  public static func - (a: Self, b: Size3DFloat) -> Self { .init(a.vector - b.vector) }
  public static func - (a: Self, b: Self) -> Vector3DFloat { .init(a.vector - b.vector) }
  public static func += (a: inout Self, b: Vector3DFloat) { a = a + b }
  public static func += (a: inout Self, b: Size3DFloat) { a = a + b }
  public static func -= (a: inout Self, b: Vector3DFloat) { a = a - b }
  public static func -= (a: inout Self, b: Size3DFloat) { a = a - b }
  public static func * (a: Self, k: Float) -> Self { .init(a.vector * k) }
  public static func * (k: Float, a: Self) -> Self { .init(a.vector * k) }
  public static func / (a: Self, k: Float) -> Self { .init(a.vector / k) }
  public static func *= (a: inout Self, k: Float) { a = a * k }
  public static func /= (a: inout Self, k: Float) { a = a / k }
  public static func * (t: AffineTransform3DFloat, a: Self) -> Self { a.applying(t) }
  public static func * (t: ProjectiveTransform3DFloat, a: Self) -> Self { a.applying(t) }
  public static func * (p: Pose3DFloat, a: Self) -> Self { a.applying(p) }
  public static func * (p: ScaledPose3DFloat, a: Self) -> Self { a.applying(p) }
}

public struct Vector3DFloat: ThreeFloat, Hashable, Codable, Sendable, Primitive3DFloat, Rotatable3DFloat, Scalable3DFloat, Shearable3DFloat {
  public var vector: simd_float3
  public init() { vector = .zero }
  public init(vector: simd_float3) { self.vector = vector }
  public init(_ v: simd_float3) { vector = v }
  public init(x: Float = 0, y: Float = 0, z: Float = 0) { vector = .init(x, y, z) }
  @_disfavoredOverload public init<T: BinaryFloatingPoint>(x: T = 0, y: T = 0, z: T = 0) { vector = .init(Float(x), Float(y), Float(z)) }
  public init(_ p: Point3DFloat) { vector = p.vector }
  public init(_ s: Size3DFloat) { vector = s.vector }
  public init(_ a: RotationAxis3DFloat) { vector = a.vector }
  public init(_ c: SphericalCoordinates3DFloat) { let r = c.radius * sin(c.inclination); vector = .init(r * cos(c.azimuth), r * sin(c.azimuth), c.radius * cos(c.inclination)) }
  public var x: Float { get { vector.x } set { vector.x = newValue } }
  public var y: Float { get { vector.y } set { vector.y = newValue } }
  public var z: Float { get { vector.z } set { vector.z = newValue } }
  public static let zero = Self(), infinity = Self(vector: .init(repeating: .infinity)), right = Self(x: 1), up = Self(y: 1), forward = Self(z: 1)
  public var isFinite: Bool { finite }
  public var isNaN: Bool { nan }
  public var isZero: Bool { vector == .zero }
  public var length: Float { simd_length(vector) }
  public var lengthSquared: Float { simd_length_squared(vector) }
  public var normalized: Self { let l = length; return l > 0 ? .init(vector / l) : self }
  public mutating func normalize() { self = normalized }
  public func dot(_ v: Self) -> Float { simd_dot(vector, v.vector) }
  public func cross(_ v: Self) -> Self { .init(simd_cross(vector, v.vector)) }
  public func rotation(to v: Self) -> Rotation3DFloat { .init(simd_quatf(from: normalized.vector, to: v.normalized.vector)) }
  public func projected(_ v: Self) -> Self { let l = v.lengthSquared; return l > 0 ? .init(v.vector * (dot(v) / l)) : .zero }
  public func reflected(_ n: Self) -> Self { let n = n.normalized; return .init(vector - 2 * dot(n) * n.vector) }
  public func isApproximatelyEqual(to p: Self, tolerance: Float = sqrt(.ulpOfOne)) -> Bool { near(p, tolerance) }
  public func applying(_ t: AffineTransform3DFloat) -> Self { .init(t.matrix3x3 * vector) }
  public func applying(_ t: ProjectiveTransform3DFloat) -> Self { let v = t.matrix * simd_float4(vector, 0); return .init(simd_float3(v.x, v.y, v.z)) }
  public func rotated(by r: Rotation3DFloat) -> Self { .init(r.quaternion.act(vector)) }
  public func scaled(by s: Size3DFloat) -> Self { .init(vector * s.vector) }
  public func sheared(_ s: AxisWithFactorsFloat) -> Self { .init(s.matrix * vector) }
  public static func lerp(from a: Self, to b: Self, t: Self) -> Self { .init(a.vector + (b.vector - a.vector) * t.vector) }
  public static func smoothstep(edge0: Self, edge1: Self, x: Self) -> Self { let t = simd_clamp((x.vector - edge0.vector) / (edge1.vector - edge0.vector), .zero, .one); return .init(t * t * (3 - 2 * t)) }
  public static prefix func - (a: Self) -> Self { .init(-a.vector) }
  public static func + (a: Self, b: Self) -> Self { .init(a.vector + b.vector) }
  public static func - (a: Self, b: Self) -> Self { .init(a.vector - b.vector) }
  public static func + (a: Self, b: Point3DFloat) -> Point3DFloat { .init(a.vector + b.vector) }
  public static func - (a: Self, b: Point3DFloat) -> Point3DFloat { .init(a.vector - b.vector) }
  public static func + (a: Self, b: Size3DFloat) -> Size3DFloat { .init(vector: a.vector + b.vector) }
  public static func - (a: Self, b: Size3DFloat) -> Size3DFloat { .init(vector: a.vector - b.vector) }
  public static func += (a: inout Self, b: Self) { a = a + b }
  public static func -= (a: inout Self, b: Self) { a = a - b }
  public static func * (a: Self, k: Float) -> Self { .init(a.vector * k) }
  public static func * (k: Float, a: Self) -> Self { .init(a.vector * k) }
  public static func / (a: Self, k: Float) -> Self { .init(a.vector / k) }
  public static func *= (a: inout Self, k: Float) { a = a * k }
  public static func /= (a: inout Self, k: Float) { a = a / k }
  public static func * (t: AffineTransform3DFloat, a: Self) -> Self { a.applying(t) }
  public static func * (t: ProjectiveTransform3DFloat, a: Self) -> Self { a.applying(t) }
  public static func * (p: Pose3DFloat, a: Self) -> Self { a.applying(p) }
}

public struct Size3DFloat: ThreeFloat, Hashable, Codable, Sendable, Primitive3DFloat, Rotatable3DFloat, Scalable3DFloat, Shearable3DFloat, VolumetricFloat {
  public var vector: simd_float3
  public init() { vector = .zero }
  public init(vector: simd_float3) { self.vector = vector }
  public init(_ v: simd_float3) { vector = v }
  public init(width: Float = 0, height: Float = 0, depth: Float = 0) { vector = .init(width, height, depth) }
  @_disfavoredOverload public init<T: BinaryFloatingPoint>(width: T = 0, height: T = 0, depth: T = 0) { vector = .init(Float(width), Float(height), Float(depth)) }
  public init(_ v: Vector3DFloat) { vector = v.vector }
  public init(_ p: Point3DFloat) { vector = p.vector }
  public var width: Float { get { vector.x } set { vector.x = newValue } }
  public var height: Float { get { vector.y } set { vector.y = newValue } }
  public var depth: Float { get { vector.z } set { vector.z = newValue } }
  public static let zero = Self(), one = Self(vector: .one), infinity = Self(vector: .init(repeating: .infinity))
  public var isFinite: Bool { finite }
  public var isNaN: Bool { nan }
  public var isZero: Bool { vector == .zero }
  public var size: Size3DFloat { self }
  public func contains(_ s: Self) -> Bool { width >= s.width && height >= s.height && depth >= s.depth }
  public func contains(point p: Point3DFloat) -> Bool { Rect3DFloat(origin: .zero, size: self).contains(point: p) }
  public func intersection(_ s: Self) -> Self? { let v = simd_min(vector, s.vector); return v.x > 0 && v.y > 0 && v.z > 0 ? .init(vector: v) : nil }
  public func union(_ s: Self) -> Self { .init(vector: simd_max(vector, s.vector)) }
  public func applying(_ t: AffineTransform3DFloat) -> Self { .init(Vector3DFloat(self).applying(t)) }
  public func applying(_ t: ProjectiveTransform3DFloat) -> Self { .init(Vector3DFloat(self).applying(t)) }
  public func rotated(by r: Rotation3DFloat) -> Self { .init(Vector3DFloat(self).rotated(by: r)) }
  public func scaled(by s: Size3DFloat) -> Self { .init(vector: vector * s.vector) }
  public func sheared(_ s: AxisWithFactorsFloat) -> Self { .init(vector: s.matrix * vector) }
  public static prefix func - (a: Self) -> Self { .init(vector: -a.vector) }
  public static func + (a: Self, b: Self) -> Self { .init(vector: a.vector + b.vector) }
  public static func - (a: Self, b: Self) -> Self { .init(vector: a.vector - b.vector) }
  public static func + (a: Self, b: Vector3DFloat) -> Self { .init(vector: a.vector + b.vector) }
  public static func - (a: Self, b: Vector3DFloat) -> Self { .init(vector: a.vector - b.vector) }
  public static func + (a: Self, b: Point3DFloat) -> Point3DFloat { .init(a.vector + b.vector) }
  public static func - (a: Self, b: Point3DFloat) -> Point3DFloat { .init(a.vector - b.vector) }
  public static func += (a: inout Self, b: Self) { a = a + b }
  public static func -= (a: inout Self, b: Self) { a = a - b }
  public static func += (a: inout Self, b: Vector3DFloat) { a = a + b }
  public static func -= (a: inout Self, b: Vector3DFloat) { a = a - b }
  public static func * (a: Self, k: Float) -> Self { .init(vector: a.vector * k) }
  public static func * (k: Float, a: Self) -> Self { .init(vector: a.vector * k) }
  public static func / (a: Self, k: Float) -> Self { .init(vector: a.vector / k) }
  public static func *= (a: inout Self, k: Float) { a = a * k }
  public static func /= (a: inout Self, k: Float) { a = a / k }
  public static func * (t: AffineTransform3DFloat, a: Self) -> Self { a.applying(t) }
  public static func * (t: ProjectiveTransform3DFloat, a: Self) -> Self { a.applying(t) }
  public static func * (p: Pose3DFloat, a: Self) -> Self { a.applying(p) }
}

public struct Rect3DFloat: Hashable, Codable, Sendable, Primitive3DFloat, Translatable3DFloat, Rotatable3DFloat, Scalable3DFloat, Shearable3DFloat, VolumetricFloat {
  public var origin: Point3DFloat, size: Size3DFloat
  public init() { origin = .zero; size = .zero }
  public init(origin: Point3DFloat = .zero, size: Size3DFloat = .zero) { self.origin = origin; self.size = size }
  public init(origin: Vector3DFloat, size: Vector3DFloat) { self.init(origin: Point3DFloat(origin), size: Size3DFloat(size)) }
  public init(origin: simd_float3, size: simd_float3) { self.init(origin: Point3DFloat(origin), size: Size3DFloat(size)) }
  public init(center: Point3DFloat, size: Size3DFloat) { self.init(origin: Point3DFloat(center.vector - size.vector / 2), size: size) }
  public init(center: Vector3DFloat, size: Vector3DFloat) { self.init(center: Point3DFloat(center), size: Size3DFloat(size)) }
  public init(center: simd_float3, size: simd_float3) { self.init(center: Point3DFloat(center), size: Size3DFloat(size)) }
  /// The smallest box around some points
  public init(points: [Point3DFloat]) {
    guard var low = points.first?.vector else { self.init(); return }
    var high = low; for p in points { low = simd_min(low, p.vector); high = simd_max(high, p.vector) }
    self.init(origin: Point3DFloat(low), size: Size3DFloat(high - low))
  }
  public static let zero = Self(), null = Self(origin: Point3DFloat.infinity, size: Size3DFloat.zero), infinity = Self(origin: Point3DFloat(vector: simd_float3(repeating: -Float.infinity)), size: Size3DFloat.infinity)
  public var isFinite: Bool { origin.isFinite && size.isFinite }
  public var isNaN: Bool { origin.isNaN || size.isNaN }
  public var isZero: Bool { origin.isZero && size.isZero }
  public var isEmpty: Bool { size.width <= 0 || size.height <= 0 || size.depth <= 0 }
  public var min: Point3DFloat { .init(simd_min(origin.vector, origin.vector + size.vector)) }
  public var max: Point3DFloat { .init(simd_max(origin.vector, origin.vector + size.vector)) }
  public var center: Point3DFloat { get { .init(origin.vector + size.vector / 2) } set { origin = .init(newValue.vector - size.vector / 2) } }
  public var minX: Float { min.x }
  public var minY: Float { min.y }
  public var minZ: Float { min.z }
  public var maxX: Float { max.x }
  public var maxY: Float { max.y }
  public var maxZ: Float { max.z }
  public var midX: Float { center.x }
  public var midY: Float { center.y }
  public var midZ: Float { center.z }
  public var cornerPoints: [Point3DFloat] { let a = min, b = max; return [a.x, b.x].flatMap { x in [a.y, b.y].flatMap { y in [a.z, b.z].map { Point3DFloat(x: x, y: y, z: $0) } } } }
  public var standardized: Self { .init(origin: min, size: Size3DFloat(simd_abs(size.vector))) }
  public var integral: Self { let low = simd_float3(floor(minX), floor(minY), floor(minZ)); return .init(origin: Point3DFloat(low), size: Size3DFloat(simd_float3(ceil(maxX), ceil(maxY), ceil(maxZ)) - low)) }
  public func inset(by s: Size3DFloat) -> Self { .init(origin: Point3DFloat(origin.vector + s.vector), size: Size3DFloat(size.vector - 2 * s.vector)) }
  public mutating func formInset(by s: Size3DFloat) { self = inset(by: s) }
  public func contains(point p: Point3DFloat) -> Bool { let a = min, b = max; return p.x >= a.x && p.y >= a.y && p.z >= a.z && p.x <= b.x && p.y <= b.y && p.z <= b.z }
  public func contains(_ r: Self) -> Bool { contains(point: r.min) && contains(point: r.max) }
  public func intersection(_ r: Self) -> Self? {
    let low = simd_max(min.vector, r.min.vector), high = simd_min(max.vector, r.max.vector), d = high - low
    return d.x >= 0 && d.y >= 0 && d.z >= 0 ? .init(origin: Point3DFloat(low), size: Size3DFloat(d)) : nil
  }
  public func intersects(_ r: Self) -> Bool { intersection(r) != nil }
  public func union(_ r: Self) -> Self { .init(points: [min, max, r.min, r.max]) }
  /// The gap between two boxes, 0 if they touch
  public func distance(to r: Self) -> Float { simd_length(simd_max(simd_max(min.vector - r.max.vector, r.min.vector - max.vector), .zero)) }
  public func rotation(to r: Self) -> Rotation3DFloat { center.rotation(to: r.center) }
  public func applying(_ t: AffineTransform3DFloat) -> Self { .init(points: cornerPoints.map { $0.applying(t) }) }
  public func applying(_ t: ProjectiveTransform3DFloat) -> Self { .init(points: cornerPoints.map { $0.applying(t) }) }
  public func translated(by v: Vector3DFloat) -> Self { .init(origin: origin + v, size: size) }
  public func rotated(by r: Rotation3DFloat) -> Self { .init(points: cornerPoints.map { $0.rotated(by: r) }) }
  public func rotated(by r: Rotation3DFloat, around p: Point3DFloat) -> Self { .init(points: cornerPoints.map { $0.rotated(by: r, around: p) }) }
  public func rotated(by q: simd_quatf, around p: Point3DFloat) -> Self { rotated(by: Rotation3DFloat(q), around: p) }
  public func scaled(by s: Size3DFloat) -> Self { .init(origin: origin.scaled(by: s), size: size.scaled(by: s)) }
  public func sheared(_ s: AxisWithFactorsFloat) -> Self { .init(points: cornerPoints.map { $0.sheared(s) }) }
  public static func * (t: AffineTransform3DFloat, a: Self) -> Self { a.applying(t) }
  public static func * (t: ProjectiveTransform3DFloat, a: Self) -> Self { a.applying(t) }
  public static func * (p: Pose3DFloat, a: Self) -> Self { a.applying(p) }
}

// MARK: Turning

public struct RotationAxis3DFloat: ThreeFloat, Hashable, Codable, Sendable {
  public var vector: simd_float3
  public init() { vector = .zero }
  public init(vector: simd_float3) { self.vector = vector }
  public init(_ v: simd_float3) { vector = v }
  public init(_ v: Vector3DFloat) { vector = v.vector }
  public init(x: Float = 0, y: Float = 0, z: Float = 0) { vector = .init(x, y, z) }
  @_disfavoredOverload public init<T: BinaryFloatingPoint>(x: T = 0, y: T = 0, z: T = 0) { vector = .init(Float(x), Float(y), Float(z)) }
  public var x: Float { get { vector.x } set { vector.x = newValue } }
  public var y: Float { get { vector.y } set { vector.y = newValue } }
  public var z: Float { get { vector.z } set { vector.z = newValue } }
  public var isZero: Bool { vector == .zero }
  private static let half = Float(2).squareRoot() / 2, third = 1 / Float(3).squareRoot()
  public static let zero = Self(), x = Self(x: 1), y = Self(y: 1), z = Self(z: 1), xy = Self(x: half, y: half), yz = Self(y: half, z: half), xz = Self(x: half, z: half), xyz = Self(x: third, y: third, z: third)
}
public struct EulerAnglesFloat: Hashable, Sendable {
  public enum Order: UInt32, Sendable { case xyz = 1, zxy; public static let pitchYawRoll = Order.xyz }
  public var angles: simd_float3, order: Order
  public init() { angles = .zero; order = .xyz }
  public init(angles: simd_float3, order: Order) { self.angles = angles; self.order = order }
  public init(x: Angle2DFloat, y: Angle2DFloat, z: Angle2DFloat, order: Order) { self.init(angles: .init(x.radians, y.radians, z.radians), order: order) }
  public init(_ x: Angle2DFloat, _ y: Angle2DFloat, _ z: Angle2DFloat, order: Order) { self.init(x: x, y: y, z: z, order: order) }
}
public struct Rotation3DFloat: Hashable, Codable, Sendable, Rotatable3DFloat {
  public var quaternion: simd_quatf
  public init() { quaternion = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1) }
  public init(_ q: simd_quatf) { quaternion = q }
  public init(quaternion q: simd_quatf) { quaternion = q }
  public init(angle: Angle2DFloat, axis: RotationAxis3DFloat) { let l = simd_length(axis.vector); self.init(l > 0 ? simd_quatf(angle: angle.radians, axis: axis.vector / l) : simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)) }
  public init(axis: RotationAxis3DFloat, angle: Angle2DFloat) { self.init(angle: angle, axis: axis) }
  /// Turns around x first, then y, then z, or z, x, y
  public init(eulerAngles e: EulerAnglesFloat) {
    let x = simd_quatf(angle: e.angles.x, axis: .init(1, 0, 0)), y = simd_quatf(angle: e.angles.y, axis: .init(0, 1, 0)), z = simd_quatf(angle: e.angles.z, axis: .init(0, 0, 1))
    self.init(e.order == .xyz ? z * y * x : y * x * z)
  }
  /// Brings the z axis to `forward` and the y axis as near to `up` as it goes
  public init(forward: Vector3DFloat, up: Vector3DFloat = .up) {
    let z = forward.normalized.vector; var x = simd_cross(up.vector, z)
    if simd_length_squared(x) < tiny * tiny { x = simd_cross(Swift.abs(z.x) < 0.9 ? simd_float3(1, 0, 0) : simd_float3(0, 0, 1), z) }
    x = simd_normalize(x); self.init(simd_quatf(simd_float3x3(x, simd_cross(z, x), z)))
  }
  public init(position: Point3DFloat, target: Point3DFloat, up: Vector3DFloat = .up) { self.init(forward: target - position, up: up) }
  public init(eye: Point3DFloat, target: Point3DFloat, up: Vector3DFloat = .up) { self.init(position: eye, target: target, up: up) }
  public static let identity = Self(), zero = Self()
  public var vector: simd_float4 { get { quaternion.vector } set { quaternion = simd_quatf(vector: newValue) } }
  public var angle: Angle2DFloat { get { .init(radians: 2 * atan2(simd_length(quaternion.imag), quaternion.real)) } set { self = .init(angle: newValue, axis: axis) } }
  public var axis: RotationAxis3DFloat { get { let v = quaternion.imag, l = simd_length(v); return l > 0 ? .init(v / l) : .y } set { self = .init(angle: angle, axis: newValue) } }
  public var isIdentity: Bool { quaternion.vector == simd_float4(0, 0, 0, 1) }
  public var isZero: Bool { isIdentity }
  public var inverse: Self { .init(quaternion.inverse) }
  public func isApproximatelyEqual(to r: Self, tolerance: Float = sqrt(.ulpOfOne)) -> Bool {
    let a = simd_abs(vector - r.vector), b = simd_abs(vector + r.vector); return Swift.min(a.max(), b.max()) <= tolerance  // q and -q are the same turn
  }
  public func rotated(by r: Rotation3DFloat) -> Self { .init(r.quaternion * quaternion) }
  public func eulerAngles(order: EulerAnglesFloat.Order) -> EulerAnglesFloat {
    let m = simd_float3x3(quaternion), c = m.columns
    if order == .xyz { let y = asin(Swift.max(-1, Swift.min(1, -c.0.z))); return Swift.abs(c.0.z) < 1 - tiny ? .init(angles: .init(atan2(c.1.z, c.2.z), y, atan2(c.0.y, c.0.x)), order: order) : .init(angles: .init(atan2(-c.2.y, c.1.y), y, 0), order: order) }
    let x = asin(Swift.max(-1, Swift.min(1, -c.2.y))); return Swift.abs(c.2.y) < 1 - tiny ? .init(angles: .init(x, atan2(c.2.x, c.2.z), atan2(c.0.y, c.1.y)), order: order) : .init(angles: .init(x, atan2(-c.0.z, c.0.x), 0), order: order)
  }
  /// The part of the turn around an axis, and what is left: `self == swing * twist`
  public func swingTwist(twistAxis a: RotationAxis3DFloat) -> (swing: Rotation3DFloat, twist: Rotation3DFloat) {
    let n = simd_normalize(a.vector), p = simd_dot(quaternion.imag, n), l = (p * p + quaternion.real * quaternion.real).squareRoot()
    let twist = l > 0 ? simd_quatf(real: quaternion.real / l, imag: n * (p / l)) : simd_quatf(ix: 0, iy: 0, iz: 0, r: 1); return (.init(quaternion * twist.inverse), .init(twist))
  }
  public func swing(twistAxis a: RotationAxis3DFloat) -> Self { swingTwist(twistAxis: a).swing }
  public func twist(twistAxis a: RotationAxis3DFloat) -> Self { swingTwist(twistAxis: a).twist }
  public enum SlerpPath: Sendable { case automatic, shortest, longest }
  public static func slerp(from a: Self, to b: Self, t: Float, along path: SlerpPath = .shortest) -> Self {
    var to = b.vector, d = simd_dot(a.vector, to); if (path == .longest) == (d >= 0) { to = -to; d = -d }
    let whole = acos(Swift.max(-1, Swift.min(1, d))); if whole < tiny { return .init(simd_quatf(vector: simd_normalize(a.vector + (to - a.vector) * t))) }
    return .init(simd_quatf(vector: (a.vector * Foundation.sin((1 - t) * whole) + to * Foundation.sin(t * whole)) / Foundation.sin(whole)))
  }
  /// A smooth way through four turns, between the two in the middle
  public static func spline(leftEndpoint l: Self, from a: Self, to b: Self, rightEndpoint r: Self, t: Float) -> Self {
    func log(_ q: simd_quatf) -> simd_float3 { let q = q.real < 0 ? simd_quatf(vector: -q.vector) : q, n = simd_length(q.imag); return n > 0 ? q.imag / n * atan2(n, q.real) : .zero }
    func inner(_ p: simd_quatf, _ q: simd_quatf, _ n: simd_quatf) -> Self { let v = (log(q.inverse * n) + log(q.inverse * p)) / -4, k = simd_length(v); return .init(q * (k > 0 ? simd_quatf(real: Foundation.cos(k), imag: v / k * Foundation.sin(k)) : simd_quatf(ix: 0, iy: 0, iz: 0, r: 1))) }
    return slerp(from: slerp(from: a, to: b, t: t), to: slerp(from: inner(l.quaternion, a.quaternion, b.quaternion), to: inner(a.quaternion, b.quaternion, r.quaternion), t: t), t: 2 * t * (1 - t))
  }
  public static func * (a: Self, b: Self) -> Self { .init(a.quaternion * b.quaternion) }
  public static func *= (a: inout Self, b: Self) { a = a * b }
  /// A part of the turn, or several of it
  public static func * (a: Self, k: Float) -> Self { .init(angle: .init(radians: a.angle.radians * k), axis: a.axis) }
  public static func * (k: Float, a: Self) -> Self { a * k }
}

// MARK: Transforms

private func three(_ v: simd_float4) -> simd_float3 { .init(v.x, v.y, v.z) }
private func scaling(_ s: simd_float3) -> simd_float3x3 { .init(simd_float3(s.x, 0, 0), simd_float3(0, s.y, 0), simd_float3(0, 0, s.z)) }

public struct AffineTransform3DFloat: Hashable, Codable, Sendable, Translatable3DFloat, Rotatable3DFloat, Scalable3DFloat, Shearable3DFloat {
  public var matrix: simd_float4x3
  public init() { matrix = .init(simd_float3(1, 0, 0), simd_float3(0, 1, 0), simd_float3(0, 0, 1), .zero) }
  public init(matrix: simd_float4x3) { self.matrix = matrix }
  public init(_ m: simd_float4x3) { matrix = m }
  init(_ m: simd_float3x3, _ t: simd_float3) { matrix = .init(m.columns.0, m.columns.1, m.columns.2, t) }
  public init(truncating m: simd_float4x4) { matrix = .init(three(m.columns.0), three(m.columns.1), three(m.columns.2), three(m.columns.3)) }
  public init(truncating t: ProjectiveTransform3DFloat) { self.init(truncating: t.matrix) }
  public init?(_ m: simd_float4x4) { guard ProjectiveTransform3DFloat(m).isAffine else { return nil }; self.init(truncating: m) }
  public init?(matrix m: simd_float4x4) { self.init(m) }
  public init?(projectiveTransform t: ProjectiveTransform3DFloat) { self.init(t.matrix) }
  public init(scale: Size3DFloat = .one, rotation: Rotation3DFloat = .identity, translation: Vector3DFloat = .zero) { self.init(simd_float3x3(rotation.quaternion) * scaling(scale.vector), translation.vector) }
  public init(scale: Size3DFloat = .one, rotation: Rotation3DFloat = .identity, translation: Size3DFloat) { self.init(scale: scale, rotation: rotation, translation: Vector3DFloat(translation)) }
  public init(pose p: Pose3DFloat) { self.init(rotation: p.rotation, translation: Vector3DFloat(p.position)) }
  public init(scaledPose p: ScaledPose3DFloat) { self.init(scale: Size3DFloat(simd_float3(repeating: p.scale)), rotation: p.rotation, translation: Vector3DFloat(p.position)) }
  public init(shear: AxisWithFactorsFloat) { self.init(shear.matrix, .zero) }
  public static let identity = Self()
  public var isIdentity: Bool { self == .identity }
  public var matrix3x3: simd_float3x3 { get { .init(matrix.columns.0, matrix.columns.1, matrix.columns.2) } set { self = .init(newValue, matrix.columns.3) } }
  public var matrix4x4: simd_float4x4 { .init(simd_float4(matrix.columns.0, 0), simd_float4(matrix.columns.1, 0), simd_float4(matrix.columns.2, 0), simd_float4(matrix.columns.3, 1)) }
  public var translation: Vector3DFloat { get { .init(matrix.columns.3) } set { matrix.columns.3 = newValue.vector } }
  public var offset: Vector3DFloat { get { translation } set { translation = newValue } }
  public var columns: (Vector3DFloat, Vector3DFloat, Vector3DFloat, Vector3DFloat) { let c = matrix.columns; return (.init(c.0), .init(c.1), .init(c.2), .init(c.3)) }
  public var scale: Size3DFloat { let c = matrix.columns; return .init(width: simd_length(c.0), height: simd_length(c.1), depth: simd_length(c.2)) }
  /// Nil if the axes aren't at right angles
  public var rotation: Rotation3DFloat? {
    let c = matrix.columns, s = scale; guard s.width > 0, s.height > 0, s.depth > 0 else { return nil }
    let x = c.0 / s.width, y = c.1 / s.height, z = c.2 / s.depth; guard Swift.abs(simd_dot(x, y)) < tiny * 10, Swift.abs(simd_dot(y, z)) < tiny * 10, Swift.abs(simd_dot(x, z)) < tiny * 10 else { return nil }
    return .init(simd_quatf(simd_dot(simd_cross(x, y), z) < 0 ? simd_float3x3(-x, -y, -z) : simd_float3x3(x, y, z)))
  }
  public var isInvertible: Bool { let c = matrix.columns; return simd_dot(simd_cross(c.0, c.1), c.2) != 0 }
  public var inverse: Self? { guard isInvertible else { return nil }; let m = matrix3x3.inverse; return .init(m, -(m * matrix.columns.3)) }
  public func inverted() -> Self? { inverse }
  public func isUniform(overDimensions d: Dimension3DSet) -> Bool { let s = scale, v = [(Dimension3DSet.x, s.width), (.y, s.height), (.z, s.depth)].filter { d.contains($0.0) }.map(\.1); return (v.max() ?? 0) - (v.min() ?? 0) < tiny * 10 }
  public func isApproximatelyEqual(to t: Self, tolerance: Float = sqrt(.ulpOfOne)) -> Bool { let a = columns, b = t.columns; return a.0.near(b.0, tolerance) && a.1.near(b.1, tolerance) && a.2.near(b.2, tolerance) && a.3.near(b.3, tolerance) }
  public func concatenating(_ t: Self) -> Self { self * t }
  public func translated(by v: Vector3DFloat) -> Self { var t = self; t.matrix.columns.3 += v.vector; return t }
  public func rotated(by r: Rotation3DFloat) -> Self { Self(rotation: r) * self }
  public func scaled(by s: Size3DFloat) -> Self { Self(scale: s) * self }
  public func sheared(_ s: AxisWithFactorsFloat) -> Self { Self(shear: s) * self }
  public func flipped(along a: Axis3D) -> Self { scaled(by: Size3DFloat(a.signsFloat)) }
  public mutating func flip(along a: Axis3D) { self = flipped(along: a) }
  public func changeBasis(from: Self, to: Self) -> Self? { to.inverse.map { $0 * from * self * (from.inverse ?? .identity) * to } }
  public static func * (a: Self, b: Self) -> Self { .init(a.matrix3x3 * b.matrix3x3, a.matrix3x3 * b.matrix.columns.3 + a.matrix.columns.3) }
  public static func *= (a: inout Self, b: Self) { a = a * b }
}

public struct ProjectiveTransform3DFloat: Hashable, Codable, Sendable, Translatable3DFloat, Rotatable3DFloat, Scalable3DFloat, Shearable3DFloat {
  public var matrix: simd_float4x4
  public init() { self.init(AffineTransform3DFloat.identity) }
  public init(matrix: simd_float4x4) { self.matrix = matrix }
  public init(_ m: simd_float4x4) { matrix = m }
  public init(_ t: AffineTransform3DFloat) { matrix = t.matrix4x4 }
  public init(scale: Size3DFloat = .one, rotation: Rotation3DFloat = .identity, translation: Vector3DFloat = .zero) { self.init(AffineTransform3DFloat(scale: scale, rotation: rotation, translation: translation)) }
  public init(scale: Size3DFloat = .one, rotation: Rotation3DFloat = .identity, translation: Size3DFloat) { self.init(scale: scale, rotation: rotation, translation: Vector3DFloat(translation)) }
  public init(pose: Pose3DFloat) { self.init(AffineTransform3DFloat(pose: pose)) }
  public init(scaledPose: ScaledPose3DFloat) { self.init(AffineTransform3DFloat(scaledPose: scaledPose)) }
  public init(shear: AxisWithFactorsFloat) { self.init(AffineTransform3DFloat(shear: shear)) }
  /// What a camera sees that looks along z, with depths from 0 to 1
  public init(leftTangent l: Float, rightTangent r: Float, topTangent t: Float, bottomTangent b: Float, nearZ n: Float, farZ f: Float, reverseZ: Bool = false) {
    let across = r + l, tall = t + b, (k, m) = reverseZ ? (n / (n - f), -n * f / (n - f)) : (f / (f - n), -n * f / (f - n))
    matrix = .init(simd_float4(2 / across, 0, 0, 0), simd_float4(0, 2 / tall, 0, 0), simd_float4(-(r - l) / across, -(t - b) / tall, k, 1), simd_float4(0, 0, m, 0))
  }
  public init(fovY: Angle2DFloat, aspectRatio: Float, nearZ: Float, farZ: Float, reverseZ: Bool = false) { let t = tan(fovY.radians / 2); self.init(leftTangent: t * aspectRatio, rightTangent: t * aspectRatio, topTangent: t, bottomTangent: t, nearZ: nearZ, farZ: farZ, reverseZ: reverseZ) }
  public init(fovyRadians: Float, aspectRatio: Float, nearZ: Float, farZ: Float, reverseZ: Bool = false) { self.init(fovY: .init(radians: fovyRadians), aspectRatio: aspectRatio, nearZ: nearZ, farZ: farZ, reverseZ: reverseZ) }
  public static let identity = Self()
  public var isIdentity: Bool { self == .identity }
  private var affine: AffineTransform3DFloat { .init(truncating: matrix) }
  public var isAffine: Bool { let c = matrix.columns; return simd_float4(c.0.w, c.1.w, c.2.w, c.3.w) == simd_float4(0, 0, 0, 1) }
  public func is3DProjection() -> Bool { !isAffine }
  public var translation: Vector3DFloat { get { affine.translation } set { matrix.columns.3 = simd_float4(newValue.vector, matrix.columns.3.w) } }
  public var offset: Vector3DFloat { get { translation } set { translation = newValue } }
  public var scale: Size3DFloat? { isAffine ? affine.scale : nil }
  public var scaleComponent: Size3DFloat { affine.scale }
  public var rotation: Rotation3DFloat? { isAffine ? affine.rotation : nil }
  public var isInvertible: Bool { matrix.determinant != 0 }
  public var inverse: Self? { isInvertible ? .init(matrix.inverse) : nil }
  public func inverted() -> Self? { inverse }
  public func isUniform(overDimensions d: Dimension3DSet) -> Bool { affine.isUniform(overDimensions: d) }
  public func isApproximatelyEqual(to t: Self, tolerance: Float = sqrt(.ulpOfOne)) -> Bool { let a = matrix.columns, b = t.matrix.columns; return [a.0 - b.0, a.1 - b.1, a.2 - b.2, a.3 - b.3].allSatisfy { simd_abs($0).max() <= tolerance } }
  public func concatenating(_ t: Self) -> Self { self * t }
  public func translated(by v: Vector3DFloat) -> Self { Self(translation: v) * self }
  public func rotated(by r: Rotation3DFloat) -> Self { Self(rotation: r) * self }
  public func scaled(by s: Size3DFloat) -> Self { Self(scale: s) * self }
  public func sheared(_ s: AxisWithFactorsFloat) -> Self { Self(shear: s) * self }
  public func flipped(along a: Axis3D) -> Self { scaled(by: Size3DFloat(a.signsFloat)) }
  public mutating func flip(along a: Axis3D) { self = flipped(along: a) }
  public static func * (a: Self, b: Self) -> Self { .init(a.matrix * b.matrix) }
  public static func *= (a: inout Self, b: Self) { a = a * b }
}

public struct Pose3DFloat: Hashable, Codable, Sendable, Translatable3DFloat, Rotatable3DFloat {
  public var position: Point3DFloat, rotation: Rotation3DFloat
  public init() { position = .zero; rotation = .identity }
  public init(position: Point3DFloat, rotation: Rotation3DFloat) { self.position = position; self.rotation = rotation }
  public init(position: simd_float3, rotation: simd_quatf) { self.init(position: Point3DFloat(position), rotation: Rotation3DFloat(rotation)) }
  public init(forward: Vector3DFloat, up: Vector3DFloat = .up) { self.init(position: .zero, rotation: .init(forward: forward, up: up)) }
  public init(position: Point3DFloat = .zero, target: Point3DFloat, up: Vector3DFloat = .up) { self.init(position: position, rotation: .init(position: position, target: target, up: up)) }
  public init?(transform t: AffineTransform3DFloat) { let s = t.scale; guard let r = t.rotation, Swift.abs(s.width - 1) < 1e-3, Swift.abs(s.height - 1) < 1e-3, Swift.abs(s.depth - 1) < 1e-3 else { return nil }; self.init(position: Point3DFloat(t.translation), rotation: r) }
  public init?(transform t: ProjectiveTransform3DFloat) { guard let a = AffineTransform3DFloat(projectiveTransform: t) else { return nil }; self.init(transform: a) }
  public init?(_ m: simd_float4x4) { self.init(transform: ProjectiveTransform3DFloat(m)) }
  public init?(matrix m: simd_float4x4) { self.init(m) }
  public static let identity = Self()
  public var isIdentity: Bool { self == .identity }
  public var matrix: simd_float4x4 { AffineTransform3DFloat(pose: self).matrix4x4 }
  public var inverse: Self { let r = rotation.inverse; return .init(position: (-position).rotated(by: r), rotation: r) }
  public func concatenating(_ p: Self) -> Self { self * p }
  public func concatenating(_ p: ScaledPose3DFloat) -> ScaledPose3DFloat { self * p }
  public func translated(by v: Vector3DFloat) -> Self { .init(position: position + v, rotation: rotation) }
  public func rotated(by r: Rotation3DFloat) -> Self { .init(position: position.rotated(by: r), rotation: r * rotation) }
  /// A mirrored place, and the turn as the mirror shows it
  public func flipped(along a: Axis3D) -> Self { let s = a.signsFloat, q = rotation.quaternion, d = s.x * s.y * s.z; return .init(position: Point3DFloat(position.vector * s), rotation: .init(simd_quatf(real: q.real, imag: q.imag * s * d))) }
  public mutating func flip(along a: Axis3D) { self = flipped(along: a) }
  public func isApproximatelyEqual(to p: Self, tolerance: Float = sqrt(.ulpOfOne)) -> Bool { position.near(p.position, tolerance) && rotation.isApproximatelyEqual(to: p.rotation, tolerance: tolerance) }
  public static func * (a: Self, b: Self) -> Self { .init(position: Point3DFloat(a.position.vector + a.rotation.quaternion.act(b.position.vector)), rotation: a.rotation * b.rotation) }
  public static func *= (a: inout Self, b: Self) { a = a * b }
}
public struct ScaledPose3DFloat: Hashable, Codable, Sendable, Translatable3DFloat, Rotatable3DFloat {
  public var position: Point3DFloat, rotation: Rotation3DFloat, scale: Float
  public init() { position = .zero; rotation = .identity; scale = 1 }
  public init(position: Point3DFloat = .zero, rotation: Rotation3DFloat = .identity, scale: Float = 1) { self.position = position; self.rotation = rotation; self.scale = scale }
  public init(position: simd_float3, rotation: simd_quatf, scale: Float) { self.init(position: Point3DFloat(position), rotation: Rotation3DFloat(rotation), scale: scale) }
  public init(forward: Vector3DFloat, scale: Float = 1, up: Vector3DFloat = .up) { self.init(rotation: .init(forward: forward, up: up), scale: scale) }
  public init(position: Point3DFloat = .zero, target: Point3DFloat, scale: Float = 1, up: Vector3DFloat = .up) { self.init(position: position, rotation: .init(position: position, target: target, up: up), scale: scale) }
  public init?(transform t: AffineTransform3DFloat) { guard let r = t.rotation, t.isUniform(overDimensions: .all) else { return nil }; let c = t.matrix.columns; self.init(position: Point3DFloat(t.translation), rotation: r, scale: simd_dot(simd_cross(c.0, c.1), c.2) < 0 ? -t.scale.width : t.scale.width) }
  public init?(transform t: ProjectiveTransform3DFloat) { guard let a = AffineTransform3DFloat(projectiveTransform: t) else { return nil }; self.init(transform: a) }
  public init?(_ m: simd_float4x4) { self.init(transform: ProjectiveTransform3DFloat(m)) }
  public static let identity = Self()
  public var isIdentity: Bool { self == .identity }
  public var matrix: simd_float4x4 { AffineTransform3DFloat(scaledPose: self).matrix4x4 }
  public var inverse: Self { let r = rotation.inverse; return .init(position: Point3DFloat((-position).rotated(by: r).vector / scale), rotation: r, scale: 1 / scale) }
  public func concatenating(_ p: Self) -> Self { self * p }
  public func concatenating(_ p: Pose3DFloat) -> Self { self * p }
  public func translated(by v: Vector3DFloat) -> Self { .init(position: position + v, rotation: rotation, scale: scale) }
  public func rotated(by r: Rotation3DFloat) -> Self { .init(position: position.rotated(by: r), rotation: r * rotation, scale: scale) }
  public func flipped(along a: Axis3D) -> Self { let p = Pose3DFloat(position: position, rotation: rotation).flipped(along: a); return .init(position: p.position, rotation: p.rotation, scale: scale) }
  public mutating func flip(along a: Axis3D) { self = flipped(along: a) }
  public func isApproximatelyEqual(to p: Self, tolerance: Float = sqrt(.ulpOfOne)) -> Bool { position.near(p.position, tolerance) && rotation.isApproximatelyEqual(to: p.rotation, tolerance: tolerance) && Swift.abs(scale - p.scale) <= tolerance }
  public static func * (a: Self, b: Self) -> Self { .init(position: Point3DFloat(a.position.vector + a.rotation.quaternion.act(b.position.vector * a.scale)), rotation: a.rotation * b.rotation, scale: a.scale * b.scale) }
  public static func * (a: Self, b: Pose3DFloat) -> Self { a * Self(position: b.position, rotation: b.rotation, scale: 1) }
  public static func * (a: Pose3DFloat, b: Self) -> Self { Self(position: a.position, rotation: a.rotation, scale: 1) * b }
  public static func *= (a: inout Self, b: Self) { a = a * b }
}

public struct Ray3DFloat: Hashable, Codable, Sendable, Primitive3DFloat, Translatable3DFloat, Rotatable3DFloat {
  public var origin: Point3DFloat, direction: Vector3DFloat
  public init() { origin = .zero; direction = .forward }
  /// The direction is kept at length 1
  public init(origin: Point3DFloat = .zero, direction: Vector3DFloat) { self.origin = origin; self.direction = direction.normalized }
  public init(origin: simd_float3, direction: simd_float3) { self.init(origin: Point3DFloat(origin), direction: Vector3DFloat(direction)) }
  private init(_ o: Point3DFloat, _ d: Vector3DFloat) { origin = o; direction = d }
  public static let zero = Self(.zero, .zero), infinity = Self(.infinity, .infinity)
  public var isFinite: Bool { origin.isFinite && direction.isFinite }
  public var isNaN: Bool { origin.isNaN || direction.isNaN }
  public var isZero: Bool { origin.isZero && direction.isZero }
  public func applying(_ t: AffineTransform3DFloat) -> Self { .init(origin: origin.applying(t), direction: direction.applying(t)) }
  public func applying(_ t: ProjectiveTransform3DFloat) -> Self { let a = origin.applying(t); return .init(origin: a, direction: (origin + direction).applying(t) - a) }
  public func translated(by v: Vector3DFloat) -> Self { .init(origin + v, direction) }
  public func rotated(by r: Rotation3DFloat) -> Self { .init(origin.rotated(by: r), direction.rotated(by: r)) }
  public func rotated(by r: Rotation3DFloat, around p: Point3DFloat) -> Self { .init(origin.rotated(by: r, around: p), direction.rotated(by: r)) }
  public func rotated(by q: simd_quatf, around p: Point3DFloat) -> Self { rotated(by: Rotation3DFloat(q), around: p) }
  public func intersects(_ r: Rect3DFloat) -> Bool {
    var near = -Float.infinity, far = Float.infinity; let low = r.min.vector, high = r.max.vector
    for i in 0..<3 {
      if direction.vector[i] == 0 { if origin.vector[i] < low[i] || origin.vector[i] > high[i] { return false }; continue }
      let a = (low[i] - origin.vector[i]) / direction.vector[i], b = (high[i] - origin.vector[i]) / direction.vector[i]; near = Swift.max(near, Swift.min(a, b)); far = Swift.min(far, Swift.max(a, b))
    }
    return near <= far && far >= 0
  }
  public func intersects(sphereOrigin c: Point3DFloat, sphereRadius r: Float) -> Bool { let to = c - origin, along = to.dot(direction), d = to.lengthSquared; return d <= r * r || (along >= 0 && d - along * along <= r * r) }
  public static func * (p: Pose3DFloat, a: Self) -> Self { a.applying(p) }
}
/// Inclination is measured from z, azimuth from x towards y
public struct SphericalCoordinates3DFloat: Hashable, Codable, Sendable {
  public var radius: Float, inclination: Angle2DFloat, azimuth: Angle2DFloat
  public init() { radius = 0; inclination = .zero; azimuth = .zero }
  public init(radius: Float, inclination: Angle2DFloat, azimuth: Angle2DFloat) { self.radius = radius; self.inclination = inclination; self.azimuth = azimuth }
  public init(_ v: Vector3DFloat) { radius = v.length; inclination = radius > 0 ? .acos(v.z / radius) : .zero; azimuth = .atan2(y: v.y, x: v.x) }
  public init(_ p: Point3DFloat) { self.init(Vector3DFloat(p)) }
  public init(_ v: simd_float3) { self.init(Vector3DFloat(v)) }
}
