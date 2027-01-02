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
