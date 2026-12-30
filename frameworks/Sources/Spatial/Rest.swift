// Names of Spatial that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import simd

func _missing<T>(_ what: String = #function) -> T { fatalError("Spatial: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("Spatial: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension Vector3D {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public func unapplying(_ a: AffineTransform3D) -> Vector3D { _missing("unapplying") }
  public func scaledBy(x: Double, y: Double, z: Double) -> Vector3D { _missing("scaledBy") }
  public func uniformlyScaled(by: Double) -> Vector3D { _missing("uniformlyScaled") }
}
extension Vector3DFloat {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public func unapplying(_ a: ScaledPose3DFloat) -> Vector3DFloat { _missing("unapplying") }
  public func unapplying(_ a: AffineTransform3DFloat) -> Vector3DFloat { _missing("unapplying") }
  public func unapplying(_ a: Pose3DFloat) -> Vector3DFloat { _missing("unapplying") }
  public func scaledBy(x: Float, y: Float, z: Float) -> Vector3DFloat { _missing("scaledBy") }
  public func uniformlyScaled(by: Float) -> Vector3DFloat { _missing("uniformlyScaled") }
}
extension Axis3D {
}
extension Angle2D {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
}
extension Angle2DFloat {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
}
extension Point3D {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
}
extension Point3DFloat {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public func unapplying(_ a: ScaledPose3DFloat) -> Point3DFloat { _missing("unapplying") }
  public func unapplying(_ a: Pose3DFloat) -> Point3DFloat { _missing("unapplying") }
}
extension Size3D {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public func unapplying(_ a: AffineTransform3D) -> Size3D { _missing("unapplying") }
  public func contains(anyOf: [Point3D]) -> Bool { _idle(); return false }
  public func containsAny(of: [Point3D]) -> Bool { _idle(); return false }
  public func scaledBy(x: Double, y: Double, z: Double) -> Size3D { _missing("scaledBy") }
}
extension Size3DFloat {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public func unapplying(_ a: ScaledPose3DFloat) -> Size3DFloat { _missing("unapplying") }
  public func unapplying(_ a: Pose3DFloat) -> Size3DFloat { _missing("unapplying") }
  public func unapplying(_ a: AffineTransform3DFloat) -> Size3DFloat { _missing("unapplying") }
  public func scaledBy(x: Float, y: Float, z: Float) -> Size3DFloat { _missing("scaledBy") }
  public func contains(anyOf: [Point3DFloat]) -> Bool { _idle(); return false }
}
extension Rect3D {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public func scaledBy(x: Double, y: Double, z: Double) -> Rect3D { _missing("scaledBy") }
  public func unapplying(_ a: AffineTransform3D) -> Rect3D { _missing("unapplying") }
  public func contains(anyOf: [Point3D]) -> Bool { _idle(); return false }
  public func containsAny(of: [Point3D]) -> Bool { _idle(); return false }
}
extension Rect3DFloat {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public func unapplying(_ a: ScaledPose3DFloat) -> Rect3DFloat { _missing("unapplying") }
  public func unapplying(_ a: AffineTransform3DFloat) -> Rect3DFloat { _missing("unapplying") }
  public func unapplying(_ a: Pose3DFloat) -> Rect3DFloat { _missing("unapplying") }
  public func scaledBy(x: Float, y: Float, z: Float) -> Rect3DFloat { _missing("scaledBy") }
  public func contains(anyOf: [Point3DFloat]) -> Bool { _idle(); return false }
}
extension Rotation3D {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
}
extension EulerAngles {
}
extension Rotation3DFloat {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
}
extension RotationAxis3D {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }; public func hash(into h: inout Hasher) { _idle(); return h.combine(String(describing: self)) }
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
}
extension RotationAxis3DFloat {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }; public func hash(into h: inout Hasher) { _idle(); return h.combine(String(describing: self)) }
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
}
extension Pose3DFloat {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
}
extension ScaledPose3DFloat {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
}
extension SphericalCoordinates3D {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }; public func hash(into h: inout Hasher) { _idle(); return h.combine(String(describing: self)) }
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
}
extension SphericalCoordinates3DFloat {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }; public func hash(into h: inout Hasher) { _idle(); return h.combine(String(describing: self)) }
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
}
extension Ray3DFloat {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public func unapplying(_ a: ScaledPose3DFloat) -> Ray3DFloat { _missing("unapplying") }
  public func apply(_ a: Pose3DFloat) { _idle() }
  public func unapplying(_ a: Pose3DFloat) -> Ray3DFloat { _missing("unapplying") }
  public func unapplying(_ a: AffineTransform3DFloat) -> Ray3DFloat { _missing("unapplying") }
}
extension AffineTransform3D {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public func scaledBy(x: Double, y: Double, z: Double) -> AffineTransform3D { _missing("scaledBy") }
}
extension Dimension3DSet {
}
extension AffineTransform3DFloat {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public func scaledBy(x: Float, y: Float, z: Float) -> AffineTransform3DFloat { _missing("scaledBy") }
}
public protocol CoordinateSpace3D {
  associatedtype AncestorCoordinateSpace
  var ancestorSpace: Self.AncestorCoordinateSpace? { get }
  func convert<T>(value: T, from: Self) throws -> T
  func convert<T, Space>(value: T, from: Space) throws -> T
  func convert<T, Space>(value: T, to: Space) throws -> T
  func convert<T>(value: T, to: Self) throws -> T
  static var worldReference: WorldReferenceCoordinateSpace { get }
}
extension CoordinateSpace3D {
  public var ancestorSpace: Self.AncestorCoordinateSpace? { nil }
  public func convert<T>(value: T, from: Self) throws -> T { throw _unavailable() }
  public func convert<T, Space>(value: T, from: Space) throws -> T { throw _unavailable() }
  public func convert<T, Space>(value: T, to: Space) throws -> T { throw _unavailable() }
  public func convert<T>(value: T, to: Self) throws -> T { throw _unavailable() }
}
public protocol CoordinateSpace3DFloat {
  func convert<T, Space>(value: T, from: Space) throws -> T
  func convert<T, Space>(value: T, to: Space) throws -> T
}
extension CoordinateSpace3DFloat {
  public func convert<T, Space>(value: T, from: Space) throws -> T { throw _unavailable() }
  public func convert<T, Space>(value: T, to: Space) throws -> T { throw _unavailable() }
}
public protocol CoordinateSpaceValue3D {
  associatedtype Value
  func resolve<Space>(in a: Space) throws -> Self.Value
}
extension CoordinateSpaceValue3D {
  public func resolve<Space>(in a: Space) throws -> Self.Value { throw _unavailable() }
}
public protocol ProjectiveTransformable3D {
}
public protocol ProjectiveTransformable3DFloat {
}
public struct WorldReferenceCoordinateSpace: @unchecked Sendable {
  init() {}
}
extension Primitive3D {
}
extension Rotatable3D {
}
extension Scalable3D {
}
extension Shearable3D {
}
extension Translatable3D {
}
extension Volumetric {
}
public protocol ClampableWithinRectProtocol {
}
extension ClampableWithinRectProtocol {
}
public protocol Primitive3DProtocol {
  var isFinite: Bool { get }
  var isNaN: Bool { get }
  var isZero: Bool { get }
  static var infinity: Self { get }
  static var zero: Self { get }
}
extension Primitive3DProtocol {
  public var isFinite: Bool { false }
  public var isNaN: Bool { false }
  public var isZero: Bool { false }
}
public protocol Rotatable3DProtocol {
}
extension Rotatable3DProtocol {
}
public protocol Scalable3DProtocol {
}
extension Scalable3DProtocol {
}
public protocol Shearable3DProtocol {
}
extension Shearable3DProtocol {
}
public protocol SpatialTypeProtocol {
  associatedtype AffineTransform
  associatedtype AxisEnumeration
  associatedtype Point
  associatedtype Pose
  associatedtype ProjectiveTransform
  associatedtype Quaternion
  associatedtype Rect
  associatedtype Rotation
  associatedtype Scalar
  associatedtype Size
  associatedtype Vector
}
public protocol Transform3DProtocol {
  var inverse: Self? { get }
  var isIdentity: Bool { get }
  var isRectilinear: Bool { get }
  var isTranslation: Bool { get }
  var isUniform: Bool { get }
  func concatenating(_ a: Self) -> Self
  func flip(along: Axis3D)
  func flipped(along: Axis3D) -> Self
  func isUniform(overDimensions: Dimension3DSet) -> Bool
  static var identity: Self { get }
}
extension Transform3DProtocol {
  public var inverse: Self? { nil }
  public var isIdentity: Bool { false }
  public var isRectilinear: Bool { false }
  public var isTranslation: Bool { false }
  public var isUniform: Bool { false }
  public func flip(along: Axis3D) {  }
  public func isUniform(overDimensions: Dimension3DSet) -> Bool { false }
}
public protocol Translatable3DProtocol {
}
extension Translatable3DProtocol {
}
public protocol VolumetricProtocol {
  func contains(_ a: Self) -> Bool
  func formIntersection(_ a: Self)
  func formUnion(_ a: Self)
  func intersection(_ a: Self) -> Self?
  func union(_ a: Self) -> Self
}
extension VolumetricProtocol {
  public func contains(_ a: Self) -> Bool { false }
  public func formIntersection(_ a: Self) {  }
  public func formUnion(_ a: Self) {  }
  public func intersection(_ a: Self) -> Self? { nil }
}
extension EulerAnglesFloat {
}
public func *<T>(_ a: Rotation3D, _ b: T) -> T { _missing("*") }
public func cosh(_ a: Angle2D) -> Double { _idle(); return 0 }
public func cosh(_ a: Angle2DFloat) -> Float { _idle(); return 0 }
public func sinh(_ a: Angle2D) -> Double { _idle(); return 0 }
public func sinh(_ a: Angle2DFloat) -> Float { _idle(); return 0 }
public func tanh(_ a: Angle2D) -> Double { _idle(); return 0 }
public func tanh(_ a: Angle2DFloat) -> Float { _idle(); return 0 }
public let x: Axis3D = []
public let y: Axis3D = []
public let z: Axis3D = []
