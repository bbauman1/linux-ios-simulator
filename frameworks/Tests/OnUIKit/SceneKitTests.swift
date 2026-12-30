import SceneKit

/// Moves the simulator's clock.
let clock = unsafeBitCast(dlsym(nil, "SIMHostAdvance"), to: (@convention(c) (Double) -> Void).self)

final class Watcher: NSObject, SCNSceneRendererDelegate {
  var steps: [String] = []
  func renderer(_ renderer: any SCNSceneRenderer, updateAtTime time: TimeInterval) { if steps.count < 999 { steps.append("update") } }
  func renderer(_ renderer: any SCNSceneRenderer, didApplyAnimationsAtTime time: TimeInterval) { if steps.count < 999 { steps.append("animations") } }
  func renderer(_ renderer: any SCNSceneRenderer, willRenderScene scene: SCNScene, atTime time: TimeInterval) { if steps.count < 999 { steps.append("draw") } }
}

@main struct SceneKitTests {
  @MainActor static func main() {
    func near(_ a: Float, _ b: Float, _ what: String, _ by: Float = 0.001) { check(abs(a - b) <= by, "\(what): \(a), not \(b)") }
    func near(_ a: SCNVector3, _ b: SCNVector3, _ what: String, _ by: Float = 0.001) { check(simd_length(SIMD3<Float>(a) - SIMD3<Float>(b)) <= by, "\(what): \(a), not \(b)") }
    func wait(_ seconds: Double) { for _ in 0..<Int((seconds * 60).rounded()) { clock(1.0 / 60) } }
    func pixels(_ image: UIImage) -> (Int, Int) -> [Int] {
      let c = image.cgImage!, w = c.width, h = c.height; var bytes = [UInt8](repeating: 0, count: w * h * 4)
      bytes.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(c, in: CGRect(x: 0, y: 0, width: w, height: h)) }
      return { x, y in (0..<4).map { Int(bytes[(y * w + x) * 4 + $0]) } }
    }
    func close(_ a: [Int], _ b: [Int], _ what: String, _ by: Int = 3) { check(zip(a, b).allSatisfy { abs($0 - $1) <= by }, "\(what): \(a), not \(b)") }

    // Vectors and matrices
    near(SCNMatrix4Mult(SCNMatrix4MakeTranslation(1, 2, 3), SCNMatrix4MakeScale(2, 2, 2)).m41, 2, "the first change happens first")
    let there = SCNMatrix4Rotate(SCNMatrix4MakeTranslation(1, 0, 0), .pi / 2, 0, 0, 1); near(there.m42, 1, "turned after it moved")
    check(SCNMatrix4EqualToMatrix4(SCNMatrix4Invert(SCNMatrix4MakeTranslation(1, 2, 3)), SCNMatrix4MakeTranslation(-1, -2, -3)), "inverse"); check(SCNMatrix4IsIdentity(SCNNode().transform), "identity")
    near(NSValue(scnVector3: SCNVector3(1, 2, 3)).scnVector3Value, SCNVector3(1, 2, 3), "NSValue")

    // The tree and its coordinates
    let parent = SCNNode(), child = SCNNode(), leaf = SCNNode(); parent.addChildNode(child); child.addChildNode(leaf); leaf.name = "leaf"
    parent.position = SCNVector3(10, 0, 0); parent.eulerAngles = SCNVector3(0, Float.pi / 2, 0); child.position = SCNVector3(0, 0, 1); child.scale = SCNVector3(2, 2, 2); leaf.position = SCNVector3(0, 1, 0)
    near(leaf.worldPosition, SCNVector3(11, 2, 0), "world position"); near(leaf.convertPosition(SCNVector3(0, 0, 0), to: parent), SCNVector3(0, 2, 1), "to its grandparent"); near(parent.convertPosition(SCNVector3(0, 2, 1), to: leaf), SCNVector3(0, 0, 0), "and back")
    check(parent.childNode(withName: "leaf", recursively: true) === leaf && parent.childNode(withName: "leaf", recursively: false) == nil, "search")
    near(parent.eulerAngles, SCNVector3(0, Float.pi / 2, 0), "angles"); near(parent.rotation.w, .pi / 2, "axis and angle")
    let twin = parent.clone(); check(twin.childNodes.count == 1 && twin.childNodes[0].childNodes[0].name == "leaf" && twin.childNodes[0] !== child, "clone")
    let looker = SCNNode(); looker.position = SCNVector3(0, 0, 5); looker.look(at: SCNVector3(5, 0, 5)); near(looker.worldFront, SCNVector3(1, 0, 0), "look(at:)")
    child.removeFromParentNode(); check(parent.childNodes.isEmpty && child.parent == nil, "removed")

    // Shapes: size, and faces that look outwards
    let shapes: [(SCNGeometry, SCNVector3, Int)] = [
      (SCNBox(width: 2, height: 4, length: 6, chamferRadius: 0), SCNVector3(2, 4, 6), 6), (SCNBox(width: 2, height: 4, length: 6, chamferRadius: 0.5), SCNVector3(2, 4, 6), 6), (SCNSphere(radius: 1), SCNVector3(2, 2, 2), 1),
      (SCNCylinder(radius: 1, height: 3), SCNVector3(2, 3, 2), 3), (SCNCone(topRadius: 0, bottomRadius: 1, height: 3), SCNVector3(2, 3, 2), 2), (SCNTube(innerRadius: 0.5, outerRadius: 1, height: 3), SCNVector3(2, 3, 2), 4),
      (SCNCapsule(capRadius: 1, height: 4), SCNVector3(2, 4, 2), 1), (SCNTorus(ringRadius: 2, pipeRadius: 0.5), SCNVector3(5, 1, 5), 1), (SCNPyramid(width: 2, height: 3, length: 4), SCNVector3(2, 3, 4), 5),
      (SCNShape(path: UIBezierPath(rect: CGRect(x: 0, y: 0, width: 3, height: 2)), extrusionDepth: 1), SCNVector3(3, 2, 1), 3), (SCNPlane(width: 2, height: 3), SCNVector3(2, 3, 0), 1)]
    for (g, size, parts) in shapes {
      let name = "\(type(of: g))", b = g.boundingBox; near(SCNVector3(b.max.x - b.min.x, b.max.y - b.min.y, b.max.z - b.min.z), size, name); same(g.elementCount, parts, "\(name)'s parts")
      let v = g.sources(for: .vertex)[0], n = g.sources(for: .normal)[0]; same(v.vectorCount, n.vectorCount, "\(name)'s normals")
      func list(_ s: SCNGeometrySource) -> [SIMD3<Float>] { s.data.withUnsafeBytes { raw in (0..<s.vectorCount).map { i in SIMD3((0..<3).map { raw.loadUnaligned(fromByteOffset: i * 12 + $0 * 4, as: Float.self) }) } } }
      let points = list(v), normals = list(n); var wrong = 0, volume: Float = 0
      for e in g.elements { let f = e.data.withUnsafeBytes { Array($0.bindMemory(to: Int32.self)).map(Int.init) }; for i in stride(from: 0, to: f.count, by: 3) {
        let (a, b, c) = (points[f[i]], points[f[i + 1]], points[f[i + 2]]), out = simd_cross(b - a, c - a); volume += simd_dot(a, simd_cross(b, c)) / 6
        if simd_length(out) > 1e-6, simd_dot(out, normals[f[i]] + normals[f[i + 1]] + normals[f[i + 2]]) <= 0 { wrong += 1 }
      } }
      same(wrong, 0, "\(name)'s faces"); if !(g is SCNPlane) { check(volume > 0, "\(name)'s volume \(volume)") }
      if g is SCNBox, size.x == 2, (g as! SCNBox).chamferRadius == 0 { near(volume, 48, "a box is closed", 0.01) }
    }
    let ring = UIBezierPath(ovalIn: CGRect(x: -2, y: -2, width: 4, height: 4)); ring.append(UIBezierPath(ovalIn: CGRect(x: -1, y: -1, width: 2, height: 2))); ring.usesEvenOddFillRule = true
    let holed = SCNNode(geometry: SCNShape(path: ring, extrusionDepth: 1)); same(holed.hitTestWithSegment(from: SCNVector3(0, 0, 5), to: SCNVector3(0, 0, -5)).count, 0, "a hole"); same(holed.hitTestWithSegment(from: SCNVector3(1.5, 0, 5), to: SCNVector3(1.5, 0, -5)).count, 1, "beside it")
    let text = SCNText(string: "Hi\nyou", extrusionDepth: 2); text.font = .systemFont(ofSize: 10); let t = text.boundingBox; check(t.max.x > 10 && t.max.x < 30 && t.max.y > 15 && t.max.y < 26 && t.max.z == 2, "text \(t)")
    let own = SCNGeometry(sources: [SCNGeometrySource(vertices: [SCNVector3(0, 0, 0), SCNVector3(1, 0, 0), SCNVector3(0, 1, 0), SCNVector3(1, 1, 0)])], elements: [SCNGeometryElement(indices: [0, 1, 2, 3] as [Int32], primitiveType: .triangleStrip)])
    same(own.elements[0].primitiveCount, 2, "a strip"); same(SCNNode(geometry: own).hitTestWithSegment(from: SCNVector3(0.8, 0.8, 1), to: SCNVector3(0.8, 0.8, -1)).first?.faceIndex, 1, "its second face")

    // A picture: a red box in white light from the camera
    let scene = SCNScene(), eye = SCNNode(); eye.camera = SCNCamera(); eye.position = SCNVector3(0, 0, 5); scene.rootNode.addChildNode(eye)
    let box = SCNNode(geometry: SCNBox(width: 2, height: 2, length: 2, chamferRadius: 0)); box.geometry?.firstMaterial?.diffuse.contents = UIColor.red; scene.rootNode.addChildNode(box)
    let sun = SCNNode(); sun.light = SCNLight(); sun.light?.type = .directional; scene.rootNode.addChildNode(sun)
    let renderer = SCNRenderer(device: nil, options: nil); renderer.scene = scene
    let size = CGSize(width: 100, height: 100); func shoot(_ mode: SCNAntialiasingMode = .none) -> (Int, Int) -> [Int] { pixels(renderer.snapshot(atTime: 0, with: size, antialiasingMode: mode)) }
    var p = shoot(); close(p(50, 50), [255, 0, 0, 255], "lit"); close(p(5, 5), [0, 0, 0, 0], "nothing there")
    let edge = renderer.projectPoint(SCNVector3(1, 1, 1)); near(edge.x, 50 + 50 / (4 * tan(.pi / 6)), "projected", 0.01); near(renderer.unprojectPoint(edge), SCNVector3(1, 1, 1), "and back", 0.01)
    close(p(Int(edge.x) - 2, 50), [255, 0, 0, 255], "inside its edge"); close(p(Int(edge.x) + 2, 50), [0, 0, 0, 0], "outside")
    sun.light?.intensity = 500; p = shoot(); close(p(50, 50), [188, 0, 0, 255], "half the light"); sun.light?.intensity = 1000
    sun.eulerAngles = SCNVector3(-Float.pi / 3, 0, 0); p = shoot(); close(p(50, 50), [188, 0, 0, 255], "light from above"); sun.eulerAngles = SCNVector3Zero
    box.geometry?.firstMaterial?.lightingModel = .constant; box.opacity = 0.5; scene.background.contents = UIColor.blue; p = shoot(); close(p(50, 50), [188, 0, 188, 255], "half clear"); close(p(5, 5), [0, 0, 255, 255], "background"); box.opacity = 1
    let hits = renderer.hitTest(CGPoint(x: 50, y: 50), options: nil); check(hits.first?.node === box, "hit"); near(hits[0].worldCoordinates, SCNVector3(0, 0, 1), "where"); near(hits[0].worldNormal, SCNVector3(0, 0, 1), "its normal"); check(renderer.hitTest(CGPoint(x: 5, y: 5)).isEmpty, "miss")
    check(renderer.isNode(box, insideFrustumOf: eye), "in sight"); box.position.x = 50; check(!renderer.isNode(box, insideFrustumOf: eye), "out of sight"); box.position.x = 0
    // Textures: the upper left quarter is green
    let checks = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { c in UIColor.white.setFill(); c.fill(CGRect(x: 0, y: 0, width: 8, height: 8)); UIColor.green.setFill(); c.fill(CGRect(x: 0, y: 0, width: 4, height: 4)) }
    box.geometry?.firstMaterial?.diffuse.contents = checks; p = shoot(); close(p(40, 40), [0, 255, 0, 255], "texture, upper left"); close(p(60, 60), [255, 255, 255, 255], "lower right")
    box.geometry?.firstMaterial?.diffuse.wrapS = .repeat; box.geometry?.firstMaterial?.diffuse.wrapT = .repeat; box.geometry?.firstMaterial?.diffuse.contentsTransform = SCNMatrix4MakeScale(2, 2, 1); p = shoot(); close(p(55, 55), [0, 255, 0, 255], "repeated")
    // One in front of another, and a shadow
    let front = SCNNode(geometry: SCNSphere(radius: 0.5)); front.geometry?.firstMaterial?.diffuse.contents = UIColor.yellow; front.geometry?.firstMaterial?.lightingModel = .constant; front.position = SCNVector3(0, 0, 2); scene.rootNode.addChildNode(front)
    p = shoot(.multisampling4X); close(p(50, 50), [255, 255, 0, 255], "in front")
    box.geometry = SCNPlane(width: 4, height: 4); front.position = SCNVector3(1, 0, 1); sun.light?.castsShadow = true; sun.eulerAngles = SCNVector3(0, -Float.pi / 4, 0); sun.light?.shadowColor = UIColor.black; sun.position = SCNVector3(-3, 0, 3)
    sun.eulerAngles = SCNVector3(0, Float.pi / 4, 0); p = shoot(); close(p(50, 50), [0, 0, 0, 255], "in the shadow"); check(p(50, 25)[0] > 150, "beside it \(p(50, 25))")

    // In a view: a frame's order, actions, animations and transactions
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200)), view = SCNView(frame: window.bounds), watcher = Watcher(); window.addSubview(view); window.isHidden = false; wait(0.1)
    let stage = SCNScene(), runner = SCNNode(), spinner = SCNNode(), slow = SCNNode(); [runner, spinner, slow].forEach(stage.rootNode.addChildNode); var order: [Int] = []
    view.delegate = watcher; view.scene = stage
    runner.runAction(.sequence([.moveBy(x: 1, y: 0, z: 0, duration: 0.2), .run { _ in order.append(1) }, .group([.wait(duration: 0.1), .run { _ in order.append(2) }]), .removeFromParentNode()])) { order.append(3) }
    spinner.runAction(.repeatForever(.rotateBy(x: 0, y: 1, z: 0, duration: 0.1)), forKey: "spin")
    let turnAround = CABasicAnimation(keyPath: "position.x"); turnAround.fromValue = 0; turnAround.toValue = 10; turnAround.duration = 1; slow.addAnimation(turnAround, forKey: "move")
    wait(0.5); same(Array(watcher.steps.prefix(2)), ["update", "animations"], "order of a frame"); _ = view.snapshot(); check(watcher.steps.contains("draw"), "drawn"); same(order, [1, 2, 3], "order of actions"); near(runner.position.x, 1, "moved"); check(runner.parent == nil, "removed itself")
    near(slow.presentation.position.x, 5, "half way", 0.4); near(slow.position.x, 0, "its own place stays"); check(spinner.hasActions && spinner.actionKeys == ["spin"], "for ever")
    wait(0.6); check(slow.animationKeys.isEmpty, "over"); near(slow.presentation.position.x, 0, "and back")
    var finished = false; SCNTransaction.begin(); SCNTransaction.animationDuration = 1; SCNTransaction.completionBlock = { finished = true }; slow.position = SCNVector3(4, 0, 0); SCNTransaction.commit()
    near(slow.position.x, 4, "set"); wait(0.5); near(slow.presentation.position.x, 2, "on its way", 0.3); wait(0.6); near(slow.presentation.position.x, 4, "there")
    slow.position = SCNVector3(1, 0, 0); near(slow.presentation.position.x, 1, "at once outside a transaction"); _ = finished
    let target = SCNNode(), follower = SCNNode(); target.position = SCNVector3(0, 3, 0); stage.rootNode.addChildNode(target); stage.rootNode.addChildNode(follower); follower.constraints = [SCNLookAtConstraint(target: target)]
    let nose = SCNNode(geometry: SCNSphere(radius: 0.1)); nose.position = SCNVector3(0, 0, -1); follower.addChildNode(nose); wait(0.1)
    check(stage.rootNode.hitTestWithSegment(from: SCNVector3(0, 1, 5), to: SCNVector3(0, 1, -5)).first?.node === nose, "constraint")
    near(nose.presentation.worldPosition.y, 1, "seen through a constraint"); near(follower.presentation.simdWorldFront.y, 1, "turned"); near(nose.worldPosition.y, 0, "its own place is as set")
    let cart = SCNNode(), rider = SCNNode(); cart.addChildNode(rider); stage.rootNode.addChildNode(cart); rider.position.y = 1
    SCNTransaction.begin(); SCNTransaction.animationDuration = 1; cart.position.x = 4; SCNTransaction.commit(); wait(0.5); near(rider.presentation.worldPosition.x, 2, "on a moving parent", 0.4); near(rider.worldPosition.x, 4, "where it goes")

    if let folder = ProcessInfo.processInfo.environment["SCENE_PICTURES"] { show(folder) }
    finish("SceneKit")
  }

  @MainActor static func show(_ folder: String) {
    let scene = SCNScene(), camera = SCNNode(); camera.camera = SCNCamera(); camera.position = SCNVector3(0, 5, 14); camera.look(at: SCNVector3(0, 1, 0)); scene.rootNode.addChildNode(camera); scene.background.contents = UIColor(white: 0.85, alpha: 1)
    let ambient = SCNNode(); ambient.light = SCNLight(); ambient.light?.type = .ambient; ambient.light?.intensity = 250; scene.rootNode.addChildNode(ambient)
    let spot = SCNNode(); spot.light = SCNLight(); spot.light?.type = .directional; spot.light?.castsShadow = true; spot.position = SCNVector3(5, 10, 8); spot.look(at: SCNVector3Zero); scene.rootNode.addChildNode(spot)
    let floor = SCNNode(geometry: SCNFloor()); floor.geometry?.firstMaterial?.diffuse.contents = UIGraphicsImageRenderer(size: CGSize(width: 64, height: 64)).image { c in UIColor(white: 0.9, alpha: 1).setFill(); c.fill(CGRect(x: 0, y: 0, width: 64, height: 64)); UIColor(white: 0.6, alpha: 1).setFill(); c.fill(CGRect(x: 0, y: 0, width: 32, height: 32)); c.fill(CGRect(x: 32, y: 32, width: 32, height: 32)) }
    floor.geometry?.firstMaterial?.diffuse.wrapS = .repeat; floor.geometry?.firstMaterial?.diffuse.wrapT = .repeat; floor.geometry?.firstMaterial?.diffuse.contentsTransform = SCNMatrix4MakeScale(0.5, 0.5, 1); scene.rootNode.addChildNode(floor)
    let all: [SCNGeometry] = [SCNBox(width: 1.6, height: 1.6, length: 1.6, chamferRadius: 0.2), SCNSphere(radius: 0.9), SCNCylinder(radius: 0.7, height: 1.8), SCNCone(topRadius: 0, bottomRadius: 0.8, height: 1.8), SCNTube(innerRadius: 0.4, outerRadius: 0.8, height: 1.6), SCNCapsule(capRadius: 0.5, height: 2), SCNTorus(ringRadius: 0.7, pipeRadius: 0.25), SCNPyramid(width: 1.6, height: 1.6, length: 1.6)]
    let colors: [UIColor] = [.systemRed, .systemBlue, .systemGreen, .systemOrange, .systemPurple, .systemTeal, .systemPink, .systemYellow]
    for (i, g) in all.enumerated() {
      let m = g.firstMaterial!; m.diffuse.contents = colors[i]; m.specular.contents = UIColor.white; if i % 3 == 1 { m.lightingModel = .physicallyBased; m.metalness.contents = 0.3; m.roughness.contents = 0.3 }
      let n = SCNNode(geometry: g); n.position = SCNVector3(Float(i % 4) * 3 - 4.5, i == 7 ? 0 : 1, i < 4 ? 0 : 4); n.eulerAngles.y = 0.6; if i == 6 { n.eulerAngles.x = 0.8 }; scene.rootNode.addChildNode(n)
    }
    let text = SCNText(string: "SceneKit", extrusionDepth: 0.4); text.font = .boldSystemFont(ofSize: 2.4); text.flatness = 0.02; text.firstMaterial?.diffuse.contents = UIColor.systemIndigo; let n = SCNNode(geometry: text); n.position = SCNVector3(-5.2, 1.5, -4); scene.rootNode.addChildNode(n)
    let r = SCNRenderer(device: nil, options: nil); r.scene = scene; _ = r.snapshot(atTime: 0, with: CGSize(width: 1000, height: 700), antialiasingMode: .multisampling4X); let start = Date(), image = r.snapshot(atTime: 0, with: CGSize(width: 1000, height: 700), antialiasingMode: .multisampling4X); print("drawn in", Date().timeIntervalSince(start))
    try? image.pngData()?.write(to: URL(fileURLWithPath: folder + "/scene.png"))
  }
}
