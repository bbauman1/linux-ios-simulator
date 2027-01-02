// Objective-C code makes these with class methods, which Swift has as init().
import Foundation
import Metal
import ModelIO
import QuartzCore
import simd

extension SCNScene { @objc(scene) public class func _objc_make() -> Self { unsafeBitCast((self as NSObject.Type).init(), to: Self.self) } }
extension SCNNode { @objc(node) public class func _objc_make() -> Self { unsafeBitCast((self as NSObject.Type).init(), to: Self.self) } }
extension SCNGeometry { @objc(geometry) public class func _objc_empty() -> SCNGeometry { SCNGeometry() } }
extension SCNMaterial { @objc(material) public class func _objc_make() -> SCNMaterial { SCNMaterial() } }
extension SCNLight { @objc(light) public class func _objc_make() -> SCNLight { SCNLight() } }
extension SCNCamera { @objc(camera) public class func _objc_make() -> SCNCamera { SCNCamera() } }
extension SCNFloor { @objc(floor) public class func _objc_make() -> SCNFloor { SCNFloor() } }
extension SCNParticleSystem { @objc(particleSystem) public class func _objc_make() -> SCNParticleSystem { SCNParticleSystem() } }

// What Swift has as tuples. They answer NO where there is nothing to measure.
private typealias Box = (min: SIMD3<Float>, max: SIMD3<Float>)
private func give(_ b: Box?, _ low: UnsafeMutablePointer<SCNVector3>?, _ high: UnsafeMutablePointer<SCNVector3>?) -> Bool {
  low?.pointee = SCNVector3(b?.min ?? .zero); high?.pointee = SCNVector3(b?.max ?? .zero); return b != nil
}
private func give(_ b: Box?, _ center: UnsafeMutablePointer<SCNVector3>?, _ radius: UnsafeMutablePointer<CGFloat>?) -> Bool {
  let b = b ?? (.zero, .zero), some = b.max != b.min
  center?.pointee = SCNVector3((b.min + b.max) / 2); radius?.pointee = CGFloat(simd_length(b.max - b.min) / 2); return some
}
extension SCNNode {
  @objc(getBoundingBoxMin:max:) public func _objc_box(_ low: UnsafeMutablePointer<SCNVector3>?, _ high: UnsafeMutablePointer<SCNVector3>?) -> Bool { give(box, low, high) }
  @objc(getBoundingSphereCenter:radius:) public func _objc_sphere(_ center: UnsafeMutablePointer<SCNVector3>?, _ radius: UnsafeMutablePointer<CGFloat>?) -> Bool { give(box, center, radius) }
  /// Without both corners, the object's own box counts again.
  @objc(setBoundingBoxMin:max:) public func _objc_setBox(_ low: UnsafeMutablePointer<SCNVector3>?, _ high: UnsafeMutablePointer<SCNVector3>?) {
    if let low, let high { boundingBox = (low.pointee, high.pointee) } else { ownBox = nil }
  }
}
extension SCNGeometry {
  @objc(getBoundingBoxMin:max:) public func _objc_box(_ low: UnsafeMutablePointer<SCNVector3>?, _ high: UnsafeMutablePointer<SCNVector3>?) -> Bool { give(box, low, high) }
  @objc(getBoundingSphereCenter:radius:) public func _objc_sphere(_ center: UnsafeMutablePointer<SCNVector3>?, _ radius: UnsafeMutablePointer<CGFloat>?) -> Bool { give(box, center, radius) }
  /// Without both corners, the object's own box counts again.
  @objc(setBoundingBoxMin:max:) public func _objc_setBox(_ low: UnsafeMutablePointer<SCNVector3>?, _ high: UnsafeMutablePointer<SCNVector3>?) {
    if let low, let high { boundingBox = (low.pointee, high.pointee) } else { ownBox = nil }
  }
}
