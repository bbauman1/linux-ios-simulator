import simd

// Under Apple's names.
extension Point3D { public var simd: simd_double3 { vector }; public var animatableData: Vector3D { get { Vector3D(vector) } set { vector = newValue.vector } } }
extension Size3D { public var simd: simd_double3 { vector } }
extension RotationAxis3D { public var simd: simd_double3 { vector } }
extension SphericalCoordinates3D { public var vector: simd_double3 { simd_double3(radius, inclination.radians, azimuth.radians) } }
extension SphericalCoordinates3DFloat { public var vector: simd_float3 { simd_float3(radius, inclination.radians, azimuth.radians) } }
extension Rect3D { public func contains(anyOf points: [Point3D]) -> Bool { points.contains { contains(point: $0) } } }
extension Rect3DFloat { public func contains(anyOf points: [Point3DFloat]) -> Bool { points.contains { contains(point: $0) } } }
extension Size3D { public func contains(anyOf points: [Point3D]) -> Bool { points.contains { contains(point: $0) } } }
extension Size3DFloat { public func contains(anyOf points: [Point3DFloat]) -> Bool { points.contains { contains(point: $0) } } }
