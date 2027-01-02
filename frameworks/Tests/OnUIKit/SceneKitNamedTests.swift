import SceneKit

@main struct SceneKitNamedTests {
  @MainActor static func main() {
    // The arguments of shader modifiers, and a material's own properties by their names
    let m = SCNMaterial(); m.shaderModifiers = [.geometry: "#pragma arguments\nfloat waveHeight;\n#pragma body\n_geometry.position.xyz += _geometry.normal * waveHeight;"]
    m.setValue(NSNumber(value: 0.01), forKey: "waveHeight"); m.setValue(Float(2), forKey: "speed"); m.setValue(NSValue(scnVector3: SCNVector3(1, 2, 3)), forKey: "wind")
    same((m.value(forKey: "waveHeight") as? NSNumber)?.floatValue, 0.01, "an argument"); check(m.value(forKey: "speed") as? Float == 2, "a plain number"); same((m.value(forKey: "wind") as? NSValue)?.scnVector3Value.z, 3, "a vector")
    check(m.value(forKey: "nothing") == nil, "not set")
    m.setValue(0.5, forKey: "transparency"); same(m.transparency, 0.5, "a property"); m.setValue(true, forKey: "doubleSided"); check(m.isDoubleSided, "a flag")
    m.setValue(UIColor.red, forKeyPath: "diffuse.contents"); check(m.diffuse.contents as? UIColor == .red, "a path")
    m.setValue(NSNumber(value: 0.25), forKeyPath: "emission.intensity"); same(m.emission.intensity, 0.25, "a number at a path")
    let c = m.copy() as! SCNMaterial; same((c.value(forKey: "waveHeight") as? NSNumber)?.floatValue, 0.01, "copied"); same(c.shaderModifiers?.count, 1, "with its modifiers")
    m.setValue(nil, forKey: "speed"); check(m.value(forKey: "speed") == nil, "taken away")

    // GLKit's math comes along with SceneKit
    let moved = SCNMatrix4ToGLKMatrix4(SCNMatrix4MakeTranslation(1, 2, 3)), there = GLKMatrix4MultiplyVector3WithTranslation(moved, GLKVector3Make(10, 20, 30))
    check(there.x == 11 && there.y == 22 && there.z == 33, "moved as in SceneKit")
    let turned = SCNMatrix4FromGLKMatrix4(GLKMatrix4MakeRotation(0.7, 1, 2, 3)), own = SCNMatrix4MakeRotation(0.7, 1, 2, 3)
    check(abs(turned.m12 - own.m12) < 1e-6 && abs(turned.m21 - own.m21) < 1e-6 && abs(turned.m31 - own.m31) < 1e-6 && turned.m44 == 1, "turned the same way")
    check(SCNMatrix4EqualToMatrix4(SCNMatrix4FromGLKMatrix4(SCNMatrix4ToGLKMatrix4(own)), own), "there and back")
    let v = SCNVector4FromGLKVector4(SCNVector4ToGLKVector4(SCNVector4(1, 2, 3, 4))), w = SCNVector3FromGLKVector3(SCNVector3ToGLKVector3(SCNVector3(5, 6, 7)))
    check(v.x == 1 && v.w == 4 && w.y == 6 && w.z == 7, "vectors")
    finish("SceneKit's names")
  }
}
