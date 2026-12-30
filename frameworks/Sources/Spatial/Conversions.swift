import simd

// Between the Double and the Float types
extension Axis3D { var signsFloat: simd_float3 { simd_float3(signs) } }
private func up(_ m: simd_float4x4) -> simd_double4x4 { let c = m.columns; return .init(simd_double4(c.0), simd_double4(c.1), simd_double4(c.2), simd_double4(c.3)) }
private func up(_ m: simd_float4x3) -> simd_double4x3 { let c = m.columns; return .init(simd_double3(c.0), simd_double3(c.1), simd_double3(c.2), simd_double3(c.3)) }
private func down(_ m: simd_double4x4) -> simd_float4x4 { let c = m.columns; return .init(simd_float4(c.0), simd_float4(c.1), simd_float4(c.2), simd_float4(c.3)) }
private func down(_ m: simd_double4x3) -> simd_float4x3 { let c = m.columns; return .init(simd_float3(c.0), simd_float3(c.1), simd_float3(c.2), simd_float3(c.3)) }
extension Point3D { public init(_ v: Point3DFloat) { self.init(vector: simd_double3(v.vector)) }; public init(_ v: simd_float3) { self.init(vector: simd_double3(v)) } }
extension Point3DFloat { public init(_ v: Point3D) { self.init(vector: simd_float3(v.vector)) }; public init(_ v: simd_double3) { self.init(vector: simd_float3(v)) } }
extension Vector3D { public init(_ v: Vector3DFloat) { self.init(vector: simd_double3(v.vector)) }; public init(_ v: simd_float3) { self.init(vector: simd_double3(v)) } }
extension Vector3DFloat { public init(_ v: Vector3D) { self.init(vector: simd_float3(v.vector)) }; public init(_ v: simd_double3) { self.init(vector: simd_float3(v)) } }
extension Size3D { public init(_ v: Size3DFloat) { self.init(vector: simd_double3(v.vector)) }; public init(_ v: simd_float3) { self.init(vector: simd_double3(v)) } }
extension Size3DFloat { public init(_ v: Size3D) { self.init(vector: simd_float3(v.vector)) }; public init(_ v: simd_double3) { self.init(vector: simd_float3(v)) } }
extension RotationAxis3D { public init(_ v: RotationAxis3DFloat) { self.init(vector: simd_double3(v.vector)) }; public init(_ v: simd_float3) { self.init(vector: simd_double3(v)) } }
extension RotationAxis3DFloat { public init(_ v: RotationAxis3D) { self.init(vector: simd_float3(v.vector)) }; public init(_ v: simd_double3) { self.init(vector: simd_float3(v)) } }
extension Angle2D { public init(_ a: Angle2DFloat) { self.init(radians: Double(a.radians)) } }
extension Angle2DFloat { public init(_ a: Angle2D) { self.init(radians: Float(a.radians)) } }
extension Rotation3D { public init(_ r: Rotation3DFloat) { self.init(r.quaternion) }; public init(_ q: simd_quatf) { self.init(simd_quatd(vector: simd_double4(q.vector))) }; public init(quaternion q: simd_quatf) { self.init(q) } }
extension Rotation3DFloat { public init(_ r: Rotation3D) { self.init(simd_quatf(vector: simd_float4(r.vector))) }; public init(_ q: simd_quatd) { self.init(Rotation3D(q)) } }
extension Rect3D { public init(_ r: Rect3DFloat) { self.init(origin: Point3D(r.origin), size: Size3D(r.size)) }; public init(origin: simd_float3, size: simd_float3) { self.init(origin: Point3D(origin), size: Size3D(size)) }; public init(center: simd_float3, size: simd_float3) { self.init(center: Point3D(center), size: Size3D(size)) } }
extension Rect3DFloat { public init(_ r: Rect3D) { self.init(origin: Point3DFloat(r.origin), size: Size3DFloat(r.size)) } }
extension AffineTransform3D { public init(_ t: AffineTransform3DFloat) { self.init(up(t.matrix)) }; public init(_ m: simd_float4x3) { self.init(up(m)) }; public init(matrix m: simd_float4x3) { self.init(up(m)) }; public init?(_ m: simd_float4x4) { self.init(up(m)) }; public init?(matrix m: simd_float4x4) { self.init(up(m)) }; public init(truncating m: simd_float4x4) { self.init(truncating: up(m)) } }
extension AffineTransform3DFloat { public init(_ t: AffineTransform3D) { self.init(down(t.matrix)) } }
extension ProjectiveTransform3D { public init(_ t: ProjectiveTransform3DFloat) { self.init(up(t.matrix)) }; public init(_ m: simd_float4x4) { self.init(up(m)) }; public init(matrix m: simd_float4x4) { self.init(up(m)) } }
extension ProjectiveTransform3DFloat { public init(_ t: ProjectiveTransform3D) { self.init(down(t.matrix)) } }
extension Pose3D { public init(_ p: Pose3DFloat) { self.init(position: Point3D(p.position), rotation: Rotation3D(p.rotation)) }; public init(position: simd_float3, rotation: simd_quatf) { self.init(position: Point3D(position), rotation: Rotation3D(rotation)) }; public init?(_ m: simd_float4x4) { self.init(up(m)) }; public init?(matrix m: simd_float4x4) { self.init(up(m)) } }
extension Pose3DFloat { public init(_ p: Pose3D) { self.init(position: Point3DFloat(p.position), rotation: Rotation3DFloat(p.rotation)) } }
extension ScaledPose3D { public init(_ p: ScaledPose3DFloat) { self.init(position: Point3D(p.position), rotation: Rotation3D(p.rotation), scale: Double(p.scale)) }; public init(position: simd_float3, rotation: simd_quatf, scale: Float) { self.init(position: Point3D(position), rotation: Rotation3D(rotation), scale: Double(scale)) }; public init?(_ m: simd_float4x4) { self.init(up(m)) } }
extension ScaledPose3DFloat { public init(_ p: ScaledPose3D) { self.init(position: Point3DFloat(p.position), rotation: Rotation3DFloat(p.rotation), scale: Float(p.scale)) } }
extension Ray3D { public init(_ r: Ray3DFloat) { self.init(origin: Point3D(r.origin), direction: Vector3D(r.direction)) }; public init(origin: simd_float3, direction: simd_float3) { self.init(origin: Point3D(origin), direction: Vector3D(direction)) } }
extension Ray3DFloat { public init(_ r: Ray3D) { self.init(origin: Point3DFloat(r.origin), direction: Vector3DFloat(r.direction)) } }
extension SphericalCoordinates3D { public init(_ c: SphericalCoordinates3DFloat) { self.init(radius: Double(c.radius), inclination: Angle2D(c.inclination), azimuth: Angle2D(c.azimuth)) } }
extension SphericalCoordinates3DFloat { public init(_ c: SphericalCoordinates3D) { self.init(radius: Float(c.radius), inclination: Angle2DFloat(c.inclination), azimuth: Angle2DFloat(c.azimuth)) } }
