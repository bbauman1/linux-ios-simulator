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
public protocol CoordinateSpace3DFloat: CoordinateSpace3D {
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
public protocol ProjectiveTransformable3DFloat: ProjectiveTransformable3D {
}
public struct WorldReferenceCoordinateSpace: @unchecked Sendable {
  init() {}
}
public protocol ClampableWithinRectProtocol {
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
public protocol Scalable3DProtocol {
}
public protocol Shearable3DProtocol {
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
public protocol Transform3DProtocol: SpatialTypeProtocol {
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
public protocol VolumetricProtocol {
  func contains(_ a: Self) -> Bool
  func formIntersection(_ a: Self)
  func formUnion(_ a: Self)
  func intersection(_ a: Self) -> Self?
  func union(_ a: Self) -> Self
}
