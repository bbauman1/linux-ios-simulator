import Foundation
import Spatial

@main struct SpatialTests {
  static func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 1e-9 }
  static func main() throws {
    let p = Point3D(x: 1, y: 2, z: 3), quarter = Rotation3D(angle: .degrees(90), axis: .z)
    same(Angle2D(degrees: 180).radians, .pi, "degrees"); check(near(Angle2D(degrees: 270).normalized.degrees, -90), "normalized angle"); check(near(sin(Angle2D(degrees: 30)), 0.5), "sine of an angle")
    check(Point3D(x: 1).rotated(by: quarter).isApproximatelyEqual(to: Point3D(y: 1)), "a quarter turn"); check(near(quarter.angle.degrees, 90), "its angle"); check(quarter.axis == .z, "its axis")
    same(p + Vector3D(x: 1), Point3D(x: 2, y: 2, z: 3), "point and vector"); same(p - Point3D(x: 1, y: 1, z: 1), Vector3D(x: 0, y: 1, z: 2), "between points"); same(Vector3D(x: 3, y: 4).length, 5, "length")
    same(Vector3D(x: 1, y: 1).projected(Vector3D(x: 2)), Vector3D(x: 1), "projected"); same(Vector3D(x: 1, y: -1).reflected(.up), Vector3D(x: 1, y: 1), "reflected")
    // transforms: first scale, then turn, then move
    let t = AffineTransform3D(scale: Size3D(width: 2, height: 3, depth: 4), rotation: quarter, translation: Vector3D(x: 10))
    check(p.applying(t).isApproximatelyEqual(to: Point3D(x: 4, y: 2, z: 12)), "scale, turn, move"); check(p.applying(t).unapplying(t).isApproximatelyEqual(to: p), "back again")
    check(t.rotation!.isApproximatelyEqual(to: quarter) && near(t.scale.height, 3) && t.translation == Vector3D(x: 10), "parts of a transform"); check(AffineTransform3D(shear: .xAxis(yShearFactor: 1, zShearFactor: 0)).rotation == nil, "no turn in a slanted transform")
    check(!t.isUniform(overDimensions: .all) && AffineTransform3D.identity.isUniform(overDimensions: [.x, .z]), "uniform"); check(AffineTransform3D(scale: .zero).inverse == nil, "flat has no inverse"); check(AffineTransform3D.identity.isIdentity, "identity")
    check((ProjectiveTransform3D(t).inverse! * ProjectiveTransform3D(t)).isApproximatelyEqual(to: .identity), "inverse of a projection")
    let camera = ProjectiveTransform3D(fovY: .degrees(90), aspectRatio: 2, nearZ: 1, farZ: 100), back = ProjectiveTransform3D(fovY: .degrees(90), aspectRatio: 2, nearZ: 1, farZ: 100, reverseZ: true)
    check(Point3D(x: 2, y: 1, z: 1).applying(camera).isApproximatelyEqual(to: Point3D(x: 1, y: 1, z: 0)) && near(Point3D(z: 100).applying(camera).z, 1), "a camera's corner"); check(near(Point3D(z: 1).applying(back).z, 1) && near(Point3D(z: 100).applying(back).z, 0), "depth the other way"); check(!camera.isAffine && AffineTransform3D(projectiveTransform: camera) == nil, "not affine")
    // poses
    let a = Pose3D(position: p, rotation: quarter), b = Pose3D(position: Point3D(y: 5), rotation: Rotation3D(angle: .degrees(30), axis: .xy))
    check((a * a.inverse).isApproximatelyEqual(to: .identity), "pose and inverse"); check(p.applying(a * b).isApproximatelyEqual(to: p.applying(b).applying(a)), "poses one after the other"); check(Pose3D(a.matrix)!.isApproximatelyEqual(to: a), "pose from a matrix"); check(Pose3D(transform: t) == nil, "a pose has no scale")
    let s = ScaledPose3D(position: p, rotation: quarter, scale: 2); check((s * s.inverse).isApproximatelyEqual(to: .identity), "scaled pose and inverse"); check(ScaledPose3D(transform: AffineTransform3D(scaledPose: s))!.isApproximatelyEqual(to: s), "scaled pose from a transform")
    let f = AffineTransform3D(pose: b).flipped(along: .x); check(f.rotation != nil, "a mirrored transform still turns")
    let mirrored = Point3D(x: -p.x, y: p.y, z: p.z).applying(b), byPose = p.applying(b.flipped(along: .x)); check(byPose.isApproximatelyEqual(to: Point3D(x: -mirrored.x, y: mirrored.y, z: mirrored.z)), "a mirrored pose")
    // turns
    let e = EulerAngles(x: .degrees(10), y: .degrees(20), z: .degrees(30), order: .xyz), r = Rotation3D(eulerAngles: e)
    for order in [EulerAngles.Order.xyz, .zxy] { check(Rotation3D(eulerAngles: r.eulerAngles(order: order)).isApproximatelyEqual(to: r), "angles and back, \(order)") }
    check(simd_distance(r.eulerAngles(order: .xyz).angles, e.angles) < 1e-9, "the same angles")
    let (swing, twist) = r.swingTwist(twistAxis: .y); check((swing * twist).isApproximatelyEqual(to: r) && simd_length(simd_cross(twist.axis.vector, .init(0, 1, 0))) < 1e-9, "swing and twist")
    check(near(Rotation3D.slerp(from: .identity, to: quarter, t: 0.5).angle.degrees, 45), "half way"); check(near(abs(Rotation3D.slerp(from: .identity, to: quarter, t: 0.5, along: .longest).angle.degrees), 135), "half way, the long way round")
    let far = Rotation3D(angle: .degrees(180), axis: .z), less = Rotation3D(angle: .degrees(-90), axis: .z), m = Rotation3D.spline(leftEndpoint: less, from: .identity, to: quarter, rightEndpoint: far, t: 0.5); check(near(m.angle.degrees, 45), "spline at even steps")
    check(Vector3D.forward.rotated(by: Rotation3D(position: .zero, target: Point3D(x: 5))).isApproximatelyEqual(to: .right), "looking at a point"); check(Vector3D.forward.rotated(by: Rotation3D(forward: .up)).isApproximatelyEqual(to: .up), "looking straight up"); check(Vector3D.right.rotated(by: Vector3D.right.rotation(to: .up)).isApproximatelyEqual(to: .up), "from one direction to another")
    // boxes and rays
    let box = Rect3D(origin: Point3D(x: 0, y: 0, z: 0), size: Size3D(width: 2, height: 2, depth: 2)), other = Rect3D(center: Point3D(x: 2, y: 2, z: 2), size: Size3D(width: 2, height: 2, depth: 2))
    same(box.intersection(other), Rect3D(origin: Point3D(x: 1, y: 1, z: 1), size: .one), "common part"); same(box.union(other).max, Point3D(x: 3, y: 3, z: 3), "union"); check(box.contains(point: Point3D(x: 1, y: 1, z: 1)) && !box.contains(other), "contains"); same(box.distance(to: Rect3D(origin: Point3D(x: 5), size: .one)), 3, "gap"); check(box.intersection(Rect3D(origin: Point3D(x: 5), size: .one)) == nil, "apart")
    check(box.rotated(by: quarter).center.isApproximatelyEqual(to: Point3D(x: -1, y: 1, z: 1)), "turned box"); same(Rect3D(origin: Point3D(x: 0.5), size: .one).integral.size.width, 2, "whole numbers"); same(box.cornerPoints.count, 8, "corners"); same(Point3D(x: 9, y: 1, z: -4).clamped(to: box), Point3D(x: 2, y: 1, z: 0), "clamped")
    check(Ray3D(origin: Point3D(x: -5, y: 1, z: 1), direction: .right).intersects(box) && !Ray3D(origin: Point3D(x: -5, y: 3, z: 1), direction: .right).intersects(box) && !Ray3D(origin: Point3D(x: 5, y: 1, z: 1), direction: .right).intersects(box), "rays and a box"); check(Ray3D(direction: .forward).intersects(sphereOrigin: Point3D(x: 0.9, z: 5), sphereRadius: 1) && !Ray3D(direction: .forward).intersects(sphereOrigin: Point3D(x: 1.1, z: 5), sphereRadius: 1), "rays and a ball")
    check(Point3D(SphericalCoordinates3D(p)).isApproximatelyEqual(to: p), "round coordinates and back")
    // Float, and saving
    check(simd_distance(Point3DFloat(p).applying(AffineTransform3DFloat(t)).vector, simd_float3(4, 2, 12)) < 1e-5, "Float types"); same(Point3D(simd_float3(1, 2, 3)), p, "from Float")
    same(try JSONDecoder().decode(Pose3D.self, from: JSONEncoder().encode(a)), a, "saved and read"); same(Set([p, p, .zero]).count, 2, "in a set")
    let mirror = ScaledPose3D(position: p, rotation: quarter, scale: -2); same(ScaledPose3D(transform: AffineTransform3D(scaledPose: mirror))?.scale, -2, "negative scale"); check(ScaledPose3D(mirror.matrix)?.isApproximatelyEqual(to: mirror) == true, "mirrored and back")
    // Those that every shape gets from its protocol
    same(Vector3D(x: 1, y: 2, z: 3).uniformlyScaled(by: 2), Vector3D(x: 2, y: 4, z: 6), "a vector scaled"); same(Vector3D(x: 1, y: 2, z: 3).scaledBy(x: 1, y: 2, z: 3), Vector3D(x: 1, y: 4, z: 9), "by three factors"); same(Point3DFloat(x: 3, y: 0, z: 0).unapplying(Pose3DFloat(position: Point3DFloat(x: 1, y: 0, z: 0), rotation: .identity)), Point3DFloat(x: 2, y: 0, z: 0), "a point taken back")
    same(Size3D(width: 1, height: 2, depth: 3).unapplying(AffineTransform3D(scale: Size3D(width: 2, height: 2, depth: 2))), Size3D(width: 0.5, height: 1, depth: 1.5), "a size taken back"); check(abs(cosh(Angle2D(radians: 1)) - Foundation.cosh(1.0)) < 1e-12, "cosh")
    finish("Spatial")
  }
}
