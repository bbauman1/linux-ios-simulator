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
    finish("SceneKit's names")
  }
}
