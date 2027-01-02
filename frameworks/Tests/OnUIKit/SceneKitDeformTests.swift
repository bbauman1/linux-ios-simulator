import SceneKit

let clock = unsafeBitCast(dlsym(nil, "SIMHostAdvance"), to: (@convention(c) (Double) -> Void).self)

@main struct SceneKitDeformTests {
  @MainActor static func main() {
    func near(_ a: Float, _ b: Float, _ what: String, _ by: Float = 0.02) { check(abs(a - b) <= by, "\(what): \(a), not \(b)") }
    /// A square of two units in the plane, `up` above the center
    func square(_ up: Float) -> SCNGeometry {
      let p = [SCNVector3(-1, up - 1, 0), SCNVector3(1, up - 1, 0), SCNVector3(1, up + 1, 0), SCNVector3(-1, up + 1, 0)]
      return SCNGeometry(sources: [SCNGeometrySource(vertices: p), SCNGeometrySource(normals: Array(repeating: SCNVector3(0, 0, 1), count: 4))], elements: [SCNGeometryElement(indices: [Int32(0), 1, 2, 0, 2, 3], primitiveType: .triangles)])
    }
    /// How high the node is hit in the column at x, from below
    func hit(_ root: SCNNode, _ x: Float, _ y: Float) -> Bool { !root.hitTestWithSegment(from: SCNVector3(x, y, 5), to: SCNVector3(x, y, -5)).isEmpty }

    clock(0.01)  // from here on the simulator's own clock counts
    // Shape changes
    let root = SCNNode(), node = SCNNode(geometry: square(0)), morpher = SCNMorpher(), high = square(10), wide = square(0)
    root.addChildNode(node); high.name = "high"; wide.name = "wide"
    morpher.targets = [high, wide]; node.morpher = morpher
    same(morpher.weights.map(\.doubleValue), [0, 0], "weights start at zero"); check(hit(root, 0, 0) && !hit(root, 0, 10), "nothing changed yet")
    morpher.setWeight(1, forTargetNamed: "high"); check(!hit(root, 0, 0) && hit(root, 0, 10), "takes the shape of the target")
    morpher.setWeight(0.5, forTargetAt: 0); check(hit(root, 0, 5) && !hit(root, 0, 6.5), "half way, as large as before"); same(morpher.weight(forTargetNamed: "high"), 0.5, "by name")
    morpher.calculationMode = .additive; check(hit(root, 1.4, 5) && !hit(root, 1.6, 5), "added: one and a half times as wide")
    node.setValue(0.25, forKeyPath: "morpher.weights[0]"); same(morpher.weight(forTargetAt: 0), 0.25, "by path")
    root.setValue(0.75, forKeyPath: "childNodes[0].morpher.weights[1]"); same((root.value(forKeyPath: "childNodes[0].morpher.weights[1]") as? NSNumber)?.doubleValue, 0.75, "through its parent")
    let copy = node.clone(); same(copy.morpher?.weight(forTargetAt: 1), 0.75, "a clone has the weights"); copy.morpher?.setWeight(0, forTargetAt: 1); same(morpher.weight(forTargetAt: 1), 0.75, "of its own")

    // Animated
    morpher.calculationMode = .normalized; morpher.weights = [0, 0]
    SCNTransaction.begin(); SCNTransaction.animationDuration = 1; SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .linear); morpher.setWeight(1, forTargetAt: 0); SCNTransaction.commit()
    clock(0.5); check(hit(root, 0, 5) && !hit(root, 0, 10), "a transaction moves the weights"); clock(0.6); check(hit(root, 0, 10), "to the end")
    morpher.weights = [0, 0]; let a = CABasicAnimation(keyPath: "childNodes[0].morpher.weights[0]"); (a.fromValue, a.toValue, a.duration) = (0, 1, 2); root.addAnimation(a, forKey: "grow")
    clock(1); check(hit(root, 0, 5), "an animation of the parent"); clock(1.1); check(hit(root, 0, 0), "and back")

    // Bones
    let world = SCNNode(), hip = SCNNode(), knee = SCNNode(), skin = SCNNode(); world.addChildNode(hip); hip.addChildNode(knee); world.addChildNode(skin); knee.position.y = 2
    let legs = SCNGeometry(sources: [SCNGeometrySource(vertices: [SCNVector3(-1, 0, 0), SCNVector3(1, 0, 0), SCNVector3(1, 4, 0), SCNVector3(-1, 4, 0)])], elements: [SCNGeometryElement(indices: [Int32(0), 1, 2, 0, 2, 3], primitiveType: .triangles)])
    func source(_ s: SCNGeometrySource.Semantic, _ f: [Float]) -> SCNGeometrySource { f.withUnsafeBytes { SCNGeometrySource(data: Data($0), semantic: s, vectorCount: 4, usesFloatComponents: true, componentsPerVector: 2, bytesPerComponent: 4, dataOffset: 0, dataStride: 8) } }
    func bytes(_ s: SCNGeometrySource.Semantic, _ b: [UInt8]) -> SCNGeometrySource { SCNGeometrySource(data: Data(b), semantic: s, vectorCount: 4, usesFloatComponents: false, componentsPerVector: 2, bytesPerComponent: 1, dataOffset: 0, dataStride: 2) }
    let skinner = SCNSkinner(baseGeometry: legs, bones: [hip, knee], boneInverseBindTransforms: [NSValue(scnMatrix4: SCNMatrix4Identity), NSValue(scnMatrix4: SCNMatrix4MakeTranslation(0, -2, 0))], boneWeights: source(.boneWeights, [1, 0, 1, 0, 0, 1, 0, 1]), boneIndices: bytes(.boneIndices, [0, 1, 0, 1, 0, 1, 0, 1]))
    skin.skinner = skinner; skinner.skeleton = hip; check(skin.geometry === legs, "the skin's geometry"); check(hit(world, 0, 3.5) && !hit(world, 3, 2), "as it was bound")
    knee.eulerAngles.z = -.pi / 2; check(!hit(world, 0, 3.5) && hit(world, 1.8, 2), "the knee bends the upper points")
    skin.position.x = 50; check(hit(world, 1.8, 2), "the bones place the skin, not its node"); hip.position.x = 10; check(hit(world, 11.8, 2) && !hit(world, 1.8, 2), "the skeleton walks")

    let twin = world.clone(); check(hit(twin, 11.8, 2), "a copy is bent too"); twin.childNodes[0].position.x = 20
    check(hit(twin, 21.8, 2) && !hit(twin, 11.8, 2) && hit(world, 11.8, 2), "and follows its own bones"); check(twin.childNodes[1].skinner?.skeleton === twin.childNodes[0], "its skeleton"); check(skin.clone().skinner === skinner, "a skin alone keeps its bones")

    // Seen: the bent skin in a picture
    let scene = SCNScene(); hip.position.x = 0; scene.rootNode.addChildNode(world); legs.firstMaterial?.diffuse.contents = UIColor.red; legs.firstMaterial?.lightingModel = .constant; legs.firstMaterial?.isDoubleSided = true; scene.background.contents = UIColor.white
    let camera = SCNNode(); camera.camera = SCNCamera(); camera.camera?.usesOrthographicProjection = true; camera.camera?.orthographicScale = 5; camera.position.z = 10; scene.rootNode.addChildNode(camera)
    let r = SCNRenderer(device: nil, options: nil); r.scene = scene; r.pointOfView = camera
    func red(_ x: Double, _ y: Double) -> Bool {
      let image = r.snapshot(atTime: 0, with: CGSize(width: 100, height: 100), antialiasingMode: .none).cgImage!; var b = [UInt8](repeating: 0, count: 4)
      b.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(image.cropping(to: CGRect(x: 50 + x * 10, y: 50 - y * 10, width: 1, height: 1))!, in: CGRect(x: 0, y: 0, width: 1, height: 1)) }
      return b[0] > 200 && b[1] < 80
    }
    check(red(1.8, 2) && !red(0, 3.5), "drawn bent"); knee.eulerAngles.z = 0; check(!red(1.8, 2) && red(0, 3.5), "drawn straight again")

    // Animations that stop and go on
    let mover = SCNNode(); world.addChildNode(mover); let slide = CABasicAnimation(keyPath: "position.x"); (slide.fromValue, slide.toValue, slide.duration) = (0, 10, 10)
    let player = SCNAnimationPlayer(animation: SCNAnimation(caAnimation: slide)); mover.addAnimationPlayer(player, forKey: "slide")
    clock(2); near(mover.presentation.position.x, 2, "plays by itself", 0.1); player.paused = true; clock(3); near(mover.presentation.position.x, 2, "paused", 0.1)
    player.paused = false; clock(1); near(mover.presentation.position.x, 3, "goes on", 0.1); player.speed = 2; clock(1); near(mover.presentation.position.x, 5, "twice as fast", 0.15)
    check(mover.animationPlayer(forKey: "slide") === player, "found again"); player.stop(); near(mover.presentation.position.x, 0, "stopped")
    player.speed = 1; player.play(); clock(1); near(mover.presentation.position.x, 1, "from the start", 0.1)

    // Files
    let folder = NSTemporaryDirectory() + "deform"; try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
    let file = URL(fileURLWithPath: folder + "/box.obj"); try! "o box\nv 0 0 0\nv 1 0 0\nv 0 1 0\nf 1 2 3\n".write(to: file, atomically: true, encoding: .utf8)
    let files = SCNSceneSource(url: file, options: nil), read = files?.scene(options: nil, statusHandler: nil); check(read?.rootNode.childNodes.isEmpty == false, "a scene from a file")
    check(files?.entries { entry, _, _ in entry is SCNNode }.isEmpty == false || read?.rootNode.childNodes.first?.name == nil, "its entries")
    check((try? SCNSceneSource(data: Data([1, 2, 3]), options: nil)?.scene(options: nil)) == nil, "no scene in three bytes")
    finish("SceneKit shapes that change")
  }
}
