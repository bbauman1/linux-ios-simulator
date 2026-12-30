// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import simd
import Foundation
import FoundationAdditions

extension Vector3D {
  public var customMirror: Mirror { _missing() }
}
extension Vector3DFloat {
  public var customMirror: Mirror { _missing() }
}
extension Angle2D {
  public var customMirror: Mirror { _missing() }
}
extension Angle2DFloat {
  public var customMirror: Mirror { _missing() }
}
extension Point3D {
  public var simd: simd_double3 { _missing() }
  public var animatableData: Vector3D { _missing() }
  public var customMirror: Mirror { _missing() }
}
extension Point3DFloat {
  public var customMirror: Mirror { _missing() }
}
extension Size3D {
  public var simd: simd_double3 { _missing() }
  public var customMirror: Mirror { _missing() }
}
extension Size3DFloat {
  public var customMirror: Mirror { _missing() }
}
extension Rect3D {
  public var customMirror: Mirror { _missing() }
}
extension Rect3DFloat {
  public var isNull: Bool { false }
  public var customMirror: Mirror { _missing() }
}
extension Rotation3D {
  public var customMirror: Mirror { _missing() }
}
extension Rotation3DFloat {
  public var customMirror: Mirror { _missing() }
}
extension RotationAxis3D {
  public var simd: simd_double3 { _missing() }
  public var customMirror: Mirror { _missing() }
}
extension RotationAxis3DFloat {
  public var customMirror: Mirror { _missing() }
}
extension Pose3DFloat {
  public var customMirror: Mirror { _missing() }
}
extension ScaledPose3DFloat {
  public var customMirror: Mirror { _missing() }
}
extension SphericalCoordinates3D {
  public var vector: simd_double3 { _missing() }
  public var customMirror: Mirror { _missing() }
}
extension SphericalCoordinates3DFloat {
  public var vector: simd_float3 { .zero }
  public var customMirror: Mirror { _missing() }
}
extension Ray3DFloat {
  public var customMirror: Mirror { _missing() }
}
extension AffineTransform3D {
  public var customMirror: Mirror { _missing() }
}
extension AffineTransform3DFloat {
  public var customMirror: Mirror { _missing() }
}
