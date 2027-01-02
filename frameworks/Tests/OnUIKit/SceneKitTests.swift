import SceneKit

/// Moves the simulator's clock.
let clock = unsafeBitCast(dlsym(nil, "SIMHostAdvance"), to: (@convention(c) (Double) -> Void).self)

final class Watcher: NSObject, SCNSceneRendererDelegate {
  var steps: [String] = []
  func renderer(_ renderer: any SCNSceneRenderer, updateAtTime time: TimeInterval) { if steps.count < 999 { steps.append("update") } }
  func renderer(_ renderer: any SCNSceneRenderer, didApplyAnimationsAtTime time: TimeInterval) { if steps.count < 999 { steps.append("animations") } }
  func renderer(_ renderer: any SCNSceneRenderer, willRenderScene scene: SCNScene, atTime time: TimeInterval) { if steps.count < 999 { steps.append("draw") } }
}

/// Only init() is its own, so it gets the ones with sizes, as with Apple's shapes.
final class Letter: SCNPlane {
  override init() { super.init(); name = "letter" }
  required init?(coder: NSCoder) { nil }
}
final class Block: SCNGeometry {
  override init() { super.init(); name = "block" }
  required init?(coder: NSCoder) { nil }
}
final class Page: UIViewController { override func loadView() { view = SCNView() } }

final class Rocket: SCNNode {
  var fuel = 1
  override init() { super.init(); fuel = 7 }
  required init?(coder: NSCoder) { nil }
}

@main struct SceneKitTests {
  @MainActor static func main() {
    func near(_ a: Float, _ b: Float, _ what: String, _ by: Float = 0.001) { check(abs(a - b) <= by, "\(what): \(a), not \(b)") }
    func near(_ a: SCNVector3, _ b: SCNVector3, _ what: String, _ by: Float = 0.001) { check(simd_length(SIMD3<Float>(a) - SIMD3<Float>(b)) <= by, "\(what): \(a), not \(b)") }
    let letter = Letter(width: 2, height: 3), block = Block(sources: [SCNGeometrySource(vertices: [SCNVector3(1, 2, 3)])], elements: [])
    check(letter.name == "letter" && letter.width == 2 && letter.boundingBox.max.y == 1.5 && block.name == "block" && block.sources.count == 1, "a shape's subclass gets the other initializers")
    check(SCNCone().height == 1 && SCNCapsule().height == 2 && SCNTorus().pipeRadius == 0.25, "sizes of new shapes")
    check(Page().view is SCNView, "a page that is a scene view itself")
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
    let rocket = Rocket(); rocket.fuel = 2; rocket.name = "r"; rocket.addChildNode(SCNNode()); let other: Rocket = rocket.clone()
    check(other !== rocket && other.fuel == 7 && other.name == "r" && other.childNodes.count == 1, "a clone has the app's own class")
    check(type(of: rocket.flattenedClone()) == Rocket.self, "and a flattened one")
    let far = SCNReferenceNode(url: URL(fileURLWithPath: "/none.scn"))!; far.loadingPolicy = .onDemand
    check((far.copy() as? SCNReferenceNode)?.loadingPolicy == .onDemand && far.clone().referenceURL == far.referenceURL, "a clone of a reference")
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
    do {  // an app's own bounding box
      let node = SCNNode(geometry: SCNBox(width: 1, height: 1, length: 1, chamferRadius: 0)), parent = SCNNode(); parent.addChildNode(node)
      node.boundingBox = (SCNVector3(-2, -2, -2), SCNVector3(2, 4, 2))
      check(node.boundingBox.max.y == 4 && node.boundingSphere.center.y == 1 && parent.boundingBox.min.x == -2 && node.geometry!.boundingBox.max.y == 0.5, "a given bounding box")
    }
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
    do { // A scene at rest isn't drawn again and again, also when its light and camera are made only to draw with
      let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 60, height: 60)), view = SCNView(frame: window.bounds), watcher = Watcher(), still = SCNScene(), box = SCNNode(geometry: SCNBox(width: 1, height: 1, length: 1, chamferRadius: 0))
      still.rootNode.addChildNode(box); view.scene = still; view.autoenablesDefaultLighting = true; view.delegate = watcher; window.addSubview(view); window.isHidden = false
      func draws() -> Int { watcher.steps = []; for _ in 0..<30 { clock(1.0 / 60); view.layer.displayIfNeeded() }; return watcher.steps.filter { $0 == "draw" }.count }
      check(draws() > 0, "first drawn"); same(draws(), 0, "a scene at rest"); box.position.x = 1; check(draws() > 0, "a change is drawn"); same(draws(), 0, "and then it rests again"); window.isHidden = true
    }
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

    // A .scn file, from make-3d-scene.py
    let small = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent().appendingPathComponent("Small.scn")
    do {
      let file = try SCNScene(url: small), box = file.rootNode.childNode(withName: "box", recursively: false), triangle = file.rootNode.childNode(withName: "triangle", recursively: true), lamp = file.rootNode.childNode(withName: "lamp", recursively: true)?.light, eye = file.rootNode.childNode(withName: "eye", recursively: true)
      near(triangle?.worldPosition ?? SCNVector3Zero, SCNVector3(1, 3, 0), "places in a file"); check((box?.geometry as? SCNBox)?.width == 2, "a box"); same(triangle?.geometry?.sources.first?.vectorCount, 3, "vertices"); same(box?.geometry?.firstMaterial?.name, "red", "material")
      check(lamp?.type == .spot && lamp?.intensity == 500 && lamp?.castsShadow == true && lamp?.spotOuterAngle == 60, "light"); same((lamp?.color as? UIColor)?.cgColor.components?.prefix(3).map { Double($0) }, [1, 1, 0], "the light's color"); near(Float(eye?.camera?.fieldOfView ?? 0), 40, "lens"); same(box?.actionKeys, ["spin"], "actions")
      let walker = file.rootNode.childNode(withName: "walker", recursively: true), heel = walker?.childNode(withName: "heel", recursively: true); same(walker?.animationKeys, ["walk"], "an animation in a file"); near(Float(walker?.animation(forKey: "walk")?.duration ?? 0), 2, "its length")
      if let p = walker?.animationPlayer(forKey: "walk") { p.paused = true; wait(0.1); let other = SCNNode(), toe = SCNNode(); toe.name = "Armature_heel"; other.addChildNode(toe); p.animation.timeOffset = 0.5; p.speed = 0; other.addAnimationPlayer(p, forKey: "w"); p.play(); near(toe.presentation.position.x, 4, "it moves the node that it names, also elsewhere") } else { check(false, "its player") }
      check(heel?.animationKeys.isEmpty == true, "that node has no key")
      if let suit = walker?.childNode(withName: "suit", recursively: true), let heel {
        func hit(_ x: Float, _ y: Float) -> Bool { file.rootNode.hitTestWithSegment(from: SCNVector3(x, y, 9), to: SCNVector3(x, y, -9), options: nil).contains { $0.node === suit } }
        check(suit.skinner?.skeleton === heel && suit.skinner?.bones.count == 1, "a skin in a file finds its bone"); walker?.removeAllAnimations()
        check(hit(0, -50) && !hit(30, -50) && !hit(5, -50), "the bone places it, the fifth of its bones"); heel.position.x = 5; check(hit(5, -50) && !hit(0, -50), "and moves it")
      } else { check(false, "the skin") }
      let r = SCNRenderer(device: nil, options: nil); r.scene = file; r.pointOfView = eye; box?.removeAllActions(); let look = pixels(r.snapshot(atTime: 0, with: CGSize(width: 100, height: 100), antialiasingMode: .none))
      close(look(60, 50), [255, 0, 0, 255], "the box"); close(look(63, 8), [0, 0, 255, 255], "the triangle"); close(look(10, 50), [0, 255, 0, 255], "behind")
    } catch { check(false, "a .scn file: \(error)") }
    check((try? SCNScene(url: URL(fileURLWithPath: "/nowhere.scn"))) == nil, "no file")

    // Six sides around: right, left, top, bottom, front, back
    let sides: [[Int]] = [[255, 0, 0, 255], [0, 255, 0, 255], [0, 0, 255, 255], [255, 255, 0, 255], [0, 255, 255, 255], [255, 0, 255, 255]]
    func plain(_ c: [Int], _ w: Int = 32) -> UIImage { UIGraphicsImageRenderer(size: CGSize(width: w, height: 32)).image { x in UIColor(red: CGFloat(c[0]) / 255, green: CGFloat(c[1]) / 255, blue: CGFloat(c[2]) / 255, alpha: 1).setFill(); x.fill(CGRect(x: 0, y: 0, width: w, height: 32)) } }
    let sky = SCNScene(), guest = SCNNode(), mirror = SCNNode(geometry: SCNSphere(radius: 1)); guest.camera = SCNCamera(); sky.rootNode.addChildNode(guest); sky.background.contents = sides.map { plain($0) }
    let watch = SCNRenderer(device: nil, options: nil); watch.scene = sky; watch.pointOfView = guest
    func middle() -> [Int] { pixels(watch.snapshot(atTime: 0, with: CGSize(width: 40, height: 40), antialiasingMode: .none))(20, 20) }
    for (i, turn) in [SCNVector3(0, -Float.pi / 2, 0), SCNVector3(0, Float.pi / 2, 0), SCNVector3(Float.pi / 2, 0, 0), SCNVector3(-Float.pi / 2, 0, 0), SCNVector3(0, 0, 0), SCNVector3(0, Float.pi, 0)].enumerated() { guest.eulerAngles = turn; close(middle(), sides[i], "side \(i) of the sky") }
    guest.eulerAngles = SCNVector3Zero; guest.position = SCNVector3(0, 0, 5); sky.background.contents = UIColor.black; sky.rootNode.addChildNode(mirror)
    mirror.geometry?.firstMaterial?.diffuse.contents = UIColor.black; mirror.geometry?.firstMaterial?.lightingModel = .lambert; mirror.geometry?.firstMaterial?.reflective.contents = sides.map { plain($0) }; close(middle(), sides[5], "a mirror shows what is behind the camera", 6)
    mirror.geometry?.firstMaterial?.reflective.contents = nil; mirror.geometry?.firstMaterial?.lightingModel = .physicallyBased; mirror.geometry?.firstMaterial?.diffuse.contents = UIColor.white; mirror.geometry?.firstMaterial?.roughness.contents = 1.0; mirror.geometry?.firstMaterial?.metalness.contents = 0.0
    sky.lightingEnvironment.contents = plain([188, 188, 188], 64); watch.autoenablesDefaultLighting = false; close(middle(), [171, 171, 171, 255], "lit evenly from all around: a rough surface gives back less", 4)

    // Physics
    final class Referee: NSObject, SCNPhysicsContactDelegate {
      var log: [String] = [], last: SCNPhysicsContact?
      func physicsWorld(_ world: SCNPhysicsWorld, didBegin contact: SCNPhysicsContact) { log.append("begin"); last = contact }
      func physicsWorld(_ world: SCNPhysicsWorld, didUpdate contact: SCNPhysicsContact) { if log.last != "update" { log.append("update") } }
      func physicsWorld(_ world: SCNPhysicsWorld, didEnd contact: SCNPhysicsContact) { log.append("end") }
    }
    let yard = SCNScene(), referee = Referee(), game = SCNRenderer(device: nil, options: nil); game.scene = yard; yard.physicsWorld.contactDelegate = referee; var clockTime = 0.0
    func play(_ seconds: Double) { for _ in 0..<Int((seconds * 60).rounded()) { clockTime += 1.0 / 60; game.update(atTime: clockTime) } }
    func body(_ g: SCNGeometry, _ p: SCNVector3, _ b: SCNPhysicsBody?) -> SCNNode { let n = SCNNode(geometry: g); n.position = p; n.physicsBody = b; yard.rootNode.addChildNode(n); return n }
    play(0.1)
    let ground = body(SCNFloor(), SCNVector3Zero, .static()), ball = body(SCNSphere(radius: 0.5), SCNVector3(0, 5, 0), .dynamic()); ball.physicsBody!.damping = 0; ball.physicsBody!.contactTestBitMask = -1
    play(0.5); near(ball.presentation.position.y, 5 - 9.8 * 0.125, "falls", 0.1); near(ball.position.y, 5, "its own place stays"); near(ball.physicsBody!.velocity.y, -4.9, "speed", 0.05); check(referee.log.isEmpty, "nothing touched")
    play(0.7); check(referee.log.first == "begin" && referee.last?.nodeA !== referee.last?.nodeB && [referee.last?.nodeA, referee.last?.nodeB].contains { $0 === ground } && referee.last!.collisionImpulse > 0, "touched the floor"); check(ball.physicsBody!.velocity.y > 0, "bounces")
    play(8); near(ball.presentation.position.y, 0.5, "lies on the floor", 0.02); check(ball.physicsBody!.isResting, "rests")
    ball.position = SCNVector3(3, 2, 0); near(ball.presentation.position, SCNVector3(3, 2, 0), "moved by the app"); play(0.1); check(ball.presentation.position.x == 3 && ball.presentation.position.y < 2, "and falls from there")
    ball.physicsBody!.isAffectedByGravity = false; ball.physicsBody!.velocity = SCNVector3Zero; ball.position = SCNVector3(0, 9, 0); play(0.5); near(ball.presentation.position.y, 9, "without gravity")
    ball.physicsBody!.applyForce(SCNVector3(2, 0, 0), asImpulse: true); play(1); near(ball.presentation.position.x, 2, "pushed", 0.05); near(ball.physicsBody!.velocity.x, 2, "keeps going")
    ball.physicsBody!.velocity = SCNVector3Zero; ball.physicsBody!.velocityFactor = SCNVector3(0, 1, 1); ball.physicsBody!.applyForce(SCNVector3(9, 0, 0), asImpulse: true); play(0.5); near(ball.presentation.position.x, 2, "may not move that way", 0.1)
    // Boxes on boxes, and what doesn't collide
    let stack = (0..<4).map { body(SCNBox(width: 1, height: 1, length: 1, chamferRadius: 0), SCNVector3(10, 0.5 + 1.01 * Float($0), 0), .dynamic()) }
    let ghost = body(SCNSphere(radius: 0.5), SCNVector3(20, 3, 0), .dynamic()), wall = body(SCNBox(width: 4, height: 1, length: 4, chamferRadius: 0), SCNVector3(20, 1, 0), .static()); ghost.physicsBody!.categoryBitMask = 4; wall.physicsBody!.collisionBitMask = 1; ghost.physicsBody!.collisionBitMask = 8; wall.physicsBody!.contactTestBitMask = 4; referee.log = []
    play(2); near(stack[3].presentation.position, SCNVector3(10, 3.5, 0), "a stack stands", 0.05); same(referee.log, ["begin", "update", "end"], "goes through, and tells"); check(ghost.presentation.position.y < -5, "no floor for it: \(ghost.presentation.position.y)")
    // Moved by an action
    let lift = body(SCNBox(width: 2, height: 0.2, length: 2, chamferRadius: 0), SCNVector3(30, 1, 0), .kinematic()), rider2 = body(SCNBox(width: 0.5, height: 0.5, length: 0.5, chamferRadius: 0), SCNVector3(30, 1.36, 0), .dynamic())
    lift.runAction(.moveBy(x: 0, y: 3, z: 0, duration: 2)); play(2.5); near(rider2.presentation.position.y, 4.35, "carried up", 0.05)
    // Rays, tests, shapes
    let hit = yard.physicsWorld.rayTestWithSegment(from: SCNVector3(20, 9, 0), to: SCNVector3(20, -9, 0)); check(hit.first?.node === wall, "ray"); near(hit.first?.worldCoordinates ?? SCNVector3Zero, SCNVector3(20, 1.5, 0), "where", 0.01); near(hit.first?.worldNormal ?? SCNVector3Zero, SCNVector3(0, 1, 0), "normal")
    same(yard.physicsWorld.rayTestWithSegment(from: SCNVector3(10, 9, 0), to: SCNVector3(10, -9, 0), options: [.searchMode: SCNPhysicsWorld.TestSearchMode.all]).count, 5, "all on the way")
    check(yard.physicsWorld.contactTest(with: stack[0].physicsBody!).contains { $0.nodeA === stack[1] || $0.nodeB === stack[1] }, "contact test"); check(yard.physicsWorld.contactTestBetween(stack[0].physicsBody!, stack[2].physicsBody!).isEmpty, "apart")
    let swept = yard.physicsWorld.convexSweepTest(with: SCNPhysicsShape(geometry: SCNSphere(radius: 0.5)), from: SCNMatrix4MakeTranslation(20, 5, 0), to: SCNMatrix4MakeTranslation(20, -5, 0)); near(Float(swept.first?.sweepTestFraction ?? 0), 0.3, "sweep", 0.01)
    let bowl = SCNTorus(ringRadius: 2, pipeRadius: 0.5), hole = body(bowl, SCNVector3(40, 2, 0), .init(type: .static, shape: SCNPhysicsShape(geometry: bowl, options: [.type: SCNPhysicsShape.ShapeType.concavePolyhedron as NSString]))), pearl = body(SCNSphere(radius: 0.4), SCNVector3(40, 5, 0), .dynamic()); play(1.5); check(pearl.presentation.position.y < 1, "through the hole"); _ = hole
    // Joints and fields
    let bob = body(SCNSphere(radius: 0.2), SCNVector3(52, 10, 0), .dynamic()); bob.physicsBody!.damping = 0; yard.physicsWorld.addBehavior(SCNPhysicsHingeJoint(body: bob.physicsBody!, axis: SCNVector3(0, 0, 1), anchor: SCNVector3(-2, 0, 0)))
    var low: Float = 99; for _ in 0..<120 { play(1.0 / 60); let p = bob.presentation.position; low = min(low, p.y); check(abs(hypot(p.x - 50, p.y - 10) - 2) < 0.05, "on its rod") }; near(low, 8, "swings through the bottom", 0.05)
    let magnet = SCNNode(); magnet.position = SCNVector3(60, 10, 0); magnet.physicsField = .radialGravity(); magnet.physicsField!.strength = 20; magnet.physicsField!.halfExtent = SCNVector3(5, 5, 5); yard.rootNode.addChildNode(magnet)
    let nail = body(SCNSphere(radius: 0.2), SCNVector3(63, 10, 0), .dynamic()); nail.physicsBody!.isAffectedByGravity = false; play(0.4); near(nail.presentation.position.x, 61.4, "pulled", 0.15)
    // A car on four wheels
    let car = body(SCNBox(width: 2, height: 0.6, length: 4, chamferRadius: 0), SCNVector3(0, 1.5, 60), .dynamic()); car.physicsBody!.mass = 80; car.physicsBody!.allowsResting = false
    let tires = [(-1, 1.4), (1, 1.4), (-1, -1.4), (1, -1.4)].map { p -> SCNPhysicsVehicleWheel in let w = SCNNode(geometry: SCNCylinder(radius: 0.4, height: 0.2)); w.position = SCNVector3(Float(p.0), -0.2, Float(p.1)); car.addChildNode(w); let t = SCNPhysicsVehicleWheel(node: w); t.radius = 0.4; t.suspensionRestLength = 0.5; t.suspensionStiffness = 20; t.connectionPosition = SCNVector3(Float(p.0), 0, Float(p.1)); return t }
    let vehicle = SCNPhysicsVehicle(chassisBody: car.physicsBody!, wheels: tires); yard.physicsWorld.addBehavior(vehicle); play(2); let rest = car.presentation.position; near(rest.y, 0.8, "stands on its wheels", 0.25)
    vehicle.applyEngineForce(200, forWheelAt: 2); vehicle.applyEngineForce(200, forWheelAt: 3); play(1); check(abs(car.presentation.position.z - rest.z) > 1 && abs(vehicle.speedInKilometersPerHour) > 5, "drives: \(car.presentation.position.z - rest.z)")
    ball.removeFromParentNode(); play(0.1); check(ball.presentation.position.y == 9, "gone from the world")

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
