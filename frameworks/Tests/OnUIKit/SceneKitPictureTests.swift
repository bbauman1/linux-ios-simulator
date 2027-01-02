import SceneKit
import SpriteKit
import UIKit

// Colors that Apple's simulator drew on iOS 18.0 and 27.2 for the same scenes. The numbers are sRGB, from 0 to 255.
@main struct Main {
  @MainActor static func main() {
    func gray(_ v: CGFloat) -> UIColor { UIColor(red: v, green: v, blue: v, alpha: 1) }
    /// A view of 10 x 10 from (0, 0, 10), 100 pixels wide
    final class Stage {
      let scene = SCNScene(), camera = SCNCamera(), renderer = SCNRenderer(device: nil, options: nil)
      init() {
        scene.background.contents = UIColor.black; camera.usesOrthographicProjection = true; camera.orthographicScale = 5; camera.zNear = 0.1
        let eye = SCNNode(); eye.camera = camera; eye.position = SCNVector3(0, 0, 10); scene.rootNode.addChildNode(eye); renderer.scene = scene; renderer.pointOfView = eye
      }
      func add(_ g: SCNGeometry, _ x: Float = 0, _ z: Float = 0, _ make: (SCNMaterial) -> Void) {
        let m = SCNMaterial(); m.lightingModel = .constant; make(m); g.materials = [m]; let n = SCNNode(geometry: g); n.position = SCNVector3(x, 0, z); scene.rootNode.addChildNode(n)
      }
      func light(_ type: SCNLight.LightType, _ intensity: CGFloat = 1000, _ x: Float = 0, _ z: Float = 10) -> SCNLight {
        let n = SCNNode(), l = SCNLight(); l.type = type; l.intensity = intensity; n.light = l; n.position = SCNVector3(x, 0, z); scene.rootNode.addChildNode(n)
        if type != .ambient && type != .omni { n.look(at: SCNVector3Zero) }; return l
      }
      func draw(_ side: Int = 100, at time: Double = 0) -> (Int, Int) -> [Int] {
        let c = renderer.snapshot(atTime: time, with: CGSize(width: side, height: side), antialiasingMode: .none).cgImage!; var bytes = [UInt8](repeating: 0, count: side * side * 4)
        bytes.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(c, in: CGRect(x: 0, y: 0, width: side, height: side)) }
        return { x, y in (0..<3).map { Int(bytes[(y * side + x) * 4 + $0]) } }
      }
    }
    func close(_ a: [Int], _ b: [Int], _ what: String, _ by: Int = 3) { check(zip(a, b).allSatisfy { abs($0 - $1) <= by }, "\(what): \(a), not \(b)") }
    func plane(_ w: CGFloat = 20) -> SCNPlane { SCNPlane(width: w, height: 20) }
    func middle(_ s: Stage) -> [Int] { s.draw()(50, 50) }

    // What SpriteKit brings to a material
    do {
      let s = Stage(), scene = SKScene(size: CGSize(width: 40, height: 40)), low = SKSpriteNode(color: .blue, size: CGSize(width: 20, height: 20)); scene.backgroundColor = .red; low.position = CGPoint(x: 10, y: 10); scene.addChild(low)
      s.add(SCNPlane(width: 10, height: 10)) { $0.diffuse.contents = scene }; var at = s.draw()
      close(at(25, 25), [0, 0, 255], "a SpriteKit scene stands on its head"); close(at(25, 75), [255, 0, 0], "its background")
      low.position.x = 30; at = s.draw(at: 1); close(at(75, 25), [0, 0, 255], "it goes on"); close(at(25, 25), [255, 0, 0], "and is drawn anew")
      let t = Stage(), image = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).image { UIColor.green.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 2, height: 2)); UIColor.blue.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 2, height: 1)) }
      let texture = SKTexture(image: image); texture.filteringMode = .nearest; t.add(SCNPlane(width: 10, height: 10)) { $0.diffuse.contents = texture; check($0.diffuse.magnificationFilter == .nearest, "a texture brings its filter") }
      at = t.draw(); close(at(50, 20), [0, 0, 255], "a SpriteKit texture stands upright"); close(at(50, 80), [0, 255, 0], "its lower half")
    }

    // Shader modifiers
    func changed(_ what: String, _ to: [Int], _ points: [SCNShaderModifierEntryPoint: String], _ make: (Stage, SCNMaterial) -> Void = { _, _ in }) { let s = Stage(); s.add(plane()) { $0.shaderModifiers = points; make(s, $0) }; close(middle(s), to, what) }
    changed("a color of its own", [188, 188, 188], [.fragment: "_output.color = float4(0.5, 0.5, 0.5, 1.0);"])
    changed("see-through", [255, 188, 188], [.fragment: "#pragma transparent\n#pragma body\n_output.color = float4(0.5, 0.5, 0.5, 0.5);"]) { s, _ in s.scene.background.contents = UIColor.red }
    changed("the surface", [188, 188, 188], [.surface: "_surface.diffuse = float4(0.5, 0.5, 0.5, 1.0);"])
    changed("an argument, whose first value here doesn't count", [0, 124, 0], [.fragment: "#pragma arguments\nfloat x = 0.5;\n#pragma body\n_output.color = float4(x, 0.2, 0.0, 1.0);"])
    changed("an argument with a color", [255, 127, 64], [.fragment: "#pragma arguments\nfloat4 tint;\n#pragma body\n_output.color = tint;"]) { _, m in m.setValue(UIColor(red: 1, green: 0.5, blue: 0.25, alpha: 1), forKey: "tint") }
    changed("one that can't be built", [255, 0, 255], [.fragment: "_output.colour = 1;"])
    changed("light", [188, 188, 188], [.lightingModel: "_lightingContribution.diffuse += _light.intensity.rgb * 0.5;"]) { s, m in m.lightingModel = .lambert; _ = s.light(.directional) }

    // Lights
    func lit(_ model: SCNMaterial.LightingModel, _ color: CGFloat, _ type: SCNLight.LightType) -> Stage { let s = Stage(); s.add(plane()) { $0.lightingModel = model; $0.diffuse.contents = gray(color) }; _ = s.light(type); return s }
    let spot = lit(.lambert, 1, .spot).draw(); for (x, v) in [(0, 0), (10, 78), (20, 178), (30, 224), (40, 248)] { close(spot(x, 50), [v, v, v], "a spot light at \(x)") }
    let omni = lit(.physicallyBased, 0.5, .omni).draw(); for (x, v) in [(0, 186), (10, 196), (20, 205), (30, 215)] { close(omni(x, 50), [v, v, v], "a physical light nearby, at \(x)") }
    let far = lit(.physicallyBased, 0.5, .directional).draw(); for (x, v) in [(0, 129), (10, 131), (20, 137), (30, 160)] { close(far(x, 50), [v, v, v], "a physical light from afar, at \(x)") }
    do { let s = Stage(); s.add(plane()) { $0.lightingModel = .lambert }; s.light(.directional).temperature = 3000; close(middle(s), [255, 187, 109], "warm light") }
    // A scene without lights shows plain colors; ambient light comes on top, once. Any other light, even a dark one, ends that.
    for model in [SCNMaterial.LightingModel.blinn, .phong, .lambert] {
      let make = { (m: SCNMaterial) in m.lightingModel = model; m.diffuse.contents = UIColor(red: 0.8, green: 0.4, blue: 0.2, alpha: 1) }
      do { let s = Stage(); s.add(plane(), 0, 0, make); close(middle(s), [204, 102, 51], "no lights, \(model.rawValue)") }
      do { let s = Stage(); s.add(plane(), 0, 0, make); _ = s.light(.ambient, 300); close(middle(s), [229, 115, 58], "only ambient light, \(model.rawValue)") }
      do { let s = Stage(); s.add(plane(), 0, 0, make); _ = s.light(.directional, 0); close(middle(s), [0, 0, 0], "a light of 0, \(model.rawValue)") }
      do { let s = Stage(); s.add(plane()) { make($0); $0.emission.contents = gray(0.2); $0.multiply.contents = gray(0.5) }; close(middle(s), [103, 53, 32], "with emission and multiply, \(model.rawValue)") }
    }
    do { let s = Stage(); s.add(plane()) { $0.lightingModel = .physicallyBased }; close(middle(s), [0, 0, 0], "a physical surface without lights stays dark") }
    do { let s = Stage(); s.add(plane()) { $0.lightingModel = .physicallyBased }; s.scene.lightingEnvironment.contents = gray(0.5); close(middle(s), [0, 0, 0], "one color around gives no light") }
    do {
      let s = Stage(); s.renderer.autoenablesDefaultLighting = true; s.add(SCNSphere(radius: 4)) { $0.lightingModel = .physicallyBased }; let p = s.draw()
      for (x, v) in [(26, 231), (50, 238), (66, 223)] { close(p(x, 50), [v, v, v], "a physical ball without lights, at \(x)", 6) }
    }
    for (count, edge) in [(1, 235), (16, 192)] {
      let s = Stage(); s.add(plane()) { $0.lightingModel = .lambert }; s.add(SCNBox(width: 2, height: 2, length: 0.2, chamferRadius: 0), 0, 4) { $0.diffuse.contents = UIColor.red }
      let l = s.light(.directional, 1000, 8, 12); l.castsShadow = true; l.shadowSampleCount = count; l.shadowMapSize = CGSize(width: 512, height: 512); let p = s.draw(200)
      close(p(40, 100), [0, 0, 0], "a shadow is black"); close(p(20, 100), [235, 235, 235], "beside it"); check(p(71, 100)[0] >= edge - 60, "the shadow ends, \(count) samples: \(p(71, 100))")
    }
    // The color of a shadow counts only when it is deferred; the box that the map covers can be the app's
    func shaded(_ make: (SCNLight) -> Void) -> (Int, Int) -> [Int] {
      let s = Stage(); s.add(plane()) { $0.lightingModel = .lambert }; s.add(SCNBox(width: 2, height: 2, length: 0.2, chamferRadius: 0), 0, 4) { $0.lightingModel = .constant }
      let l = s.light(.directional, 1000, 8, 12); l.castsShadow = true; l.automaticallyAdjustsShadowProjection = false; l.orthographicScale = 10; make(l); return s.draw(200)
    }
    close(shaded { _ in }(40, 100), [0, 0, 0], "a shadow in the app's own box"); close(shaded { $0.shadowColor = UIColor.blue.withAlphaComponent(0.5) }(40, 100), [173, 173, 173], "half blue")
    close(shaded { $0.shadowColor = UIColor.blue.withAlphaComponent(0.5); $0.shadowMode = .deferred }(40, 100), [173, 173, 245], "half blue, deferred")
    do { let p = shaded { $0.orthographicScale = 2 }; close(p(50, 100), [235, 235, 235], "outside of a small box"); close(p(60, 100), [0, 0, 0], "inside of it") }

    // The camera
    func seen(_ what: String, _ to: [Int], _ color: UIColor = .white, _ bright: CGFloat = 1, at x: Int = 50, by: Int = 3, _ make: (SCNCamera) -> Void) {
      let s = Stage(); s.add(plane()) { $0.diffuse.contents = color; $0.diffuse.intensity = bright }; s.camera.wantsHDR = true; s.camera.wantsExposureAdaptation = false; make(s.camera); close(s.draw()(x, 50), to, what, by)
    }
    seen("one stop darker", [137, 137, 137], .white, 0.5) { $0.exposureOffset = -1 }
    seen("a white point of 2", [207, 207, 207]) { $0.whitePoint = 2 }
    seen("an average gray of 0.36", [203, 203, 203], .white, 0.3) { $0.averageGray = 0.36 }
    seen("darker corners", [123, 123, 123], at: 5) { $0.vignettingIntensity = 1; $0.vignettingPower = 1 }
    seen("no saturation", [104, 104, 104], UIColor(red: 0, green: 0.4, blue: 0.8, alpha: 1)) { $0.saturation = 0 }
    seen("no saturation, without HDR", [104, 104, 104], UIColor(red: 0, green: 0.4, blue: 0.8, alpha: 1)) { $0.wantsHDR = false; $0.saturation = 0 }
    seen("contrast", [0, 85, 208], UIColor(red: 0, green: 0.4, blue: 0.8, alpha: 1)) { $0.contrast = 1 }
    do {
      let s = Stage(); s.add(SCNPlane(width: 2, height: 2)) { _ in }; s.camera.wantsHDR = true; s.camera.wantsExposureAdaptation = false; s.camera.bloomIntensity = 1; let p = s.draw(200)
      for (x, v) in [(118, 255), (120, 142), (124, 80), (128, 27), (134, 0)] { close(p(x, 100), [v, v, v], "bloom at \(x)", 5) }
    }
    do {
      let s = Stage(); s.add(plane()) { _ in }; s.camera.wantsHDR = true; let first = s.draw()(50, 50)[0]; var last = first; for i in 1...20 { last = s.draw(at: Double(i) / 60)(50, 50)[0] }
      check(first > 248 && last < first - 5, "the eye gets used to bright light: \(first), then \(last)")
    }
    let copy = { let c = SCNCamera(); c.wantsHDR = true; c.bloomIntensity = 0.7; return c.copy() as! SCNCamera }(); check(copy.wantsHDR && copy.bloomIntensity == 0.7, "a copied camera keeps its effects")
    finish("SceneKit next to Apple's")
  }
}
