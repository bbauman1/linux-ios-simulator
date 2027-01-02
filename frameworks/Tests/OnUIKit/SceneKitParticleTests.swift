import SceneKit

let clock = unsafeBitCast(dlsym(nil, "SIMHostAdvance"), to: (@convention(c) (Double) -> Void).self)

@main struct SceneKitParticleTests {
  @MainActor static func main() {
    clock(0.01)
    let scene = SCNScene(), camera = SCNNode(); camera.camera = SCNCamera(); camera.camera?.usesOrthographicProjection = true; camera.camera?.orthographicScale = 5; camera.position.z = 20; scene.rootNode.addChildNode(camera)
    let r = SCNRenderer(device: nil, options: nil); r.scene = scene; r.pointOfView = camera; scene.background.contents = UIColor.black; var now = 0.0; r.update(atTime: 0)
    func go(_ seconds: Double) { for _ in 0..<Int((seconds * 60).rounded()) { now += 1.0 / 60; clock(1.0 / 60); r.update(atTime: now) } }
    func pixels() -> [UInt8] {
      let image = r.snapshot(atTime: now, with: CGSize(width: 100, height: 100), antialiasingMode: .none).cgImage!; var b = [UInt8](repeating: 0, count: 40000)
      b.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: 100, height: 100, bitsPerComponent: 8, bytesPerRow: 400, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(image, in: CGRect(x: 0, y: 0, width: 100, height: 100)) }; return b
    }
    /// The color at a place of the scene
    func color(_ x: Double, _ y: Double, _ b: [UInt8]? = nil) -> [Int] { let b = b ?? pixels(), i = (min(99, Int(50 - y * 10)) * 100 + min(99, Int(50 + x * 10))) * 4; return b[i..<i + 3].map(Int.init) }
    func lit() -> Int { let b = pixels(); return stride(from: 0, to: 40000, by: 4).filter { b[$0] > 20 || b[$0 + 1] > 20 || b[$0 + 2] > 20 }.count }
    /// One particle that is born at once
    func single() -> SCNParticleSystem { let s = SCNParticleSystem(); (s.birthRate, s.emissionDuration, s.loops, s.particleLifeSpan, s.particleSize) = (1, 0, false, 2, 1); return s }
    func clear() { scene.rootNode.enumerateChildNodes { n, _ in if n !== camera { n.removeFromParentNode() } }; scene.removeAllParticleSystems(); scene.rootNode.removeAllParticleSystems() }

    let plain = SCNParticleSystem(); same([plain.birthRate, plain.particleLifeSpan, plain.particleSize, plain.speedFactor, plain.particleMass, plain.particleBounce, plain.particleFriction], [1, 1, 1, 1, 1, 0.7, 1], "normal values"); check(plain.loops, "goes on forever")

    // One that flies up
    let node = SCNNode(); scene.rootNode.addChildNode(node); let up = single(); up.particleVelocity = 2; up.particleColor = .red; node.addParticleSystem(up); same(node.particleSystems?.count, 1, "the node has it")
    go(1); var c = color(0, 2); check(c[0] > 200 && c[1] < 20, "two up after a second: \(c)"); same(color(0, 0), [0, 0, 0], "no longer where it began"); check((80...120).contains(lit()), "a square of one unit: \(lit())")
    go(1.2); same(lit(), 0, "gone after its life"); up.reset(); go(0.1); check(lit() > 50, "again after a reset")
    node.removeParticleSystem(up); check(node.particleSystems == nil && lit() == 0, "removed")

    // Moving nodes, and those that stay with them
    for local in [false, true] {
      clear(); let n = SCNNode(); scene.rootNode.addChildNode(n); let s = single(); s.isLocal = local; n.addParticleSystem(s); go(0.1); n.position.x = 3; go(0.1)
      let b = pixels(); check((color(3, 0, b)[0] > 100) == local && (color(0, 0, b)[0] > 100) != local, local ? "goes with its node" : "stays in the world")
    }

    // Forces
    clear(); let fall = single(); fall.isAffectedByGravity = true; scene.addParticleSystem(fall, transform: SCNMatrix4MakeTranslation(1, 4, 0)); same(scene.particleSystems?.count, 1, "the scene has it")
    go(1); check(color(1, -0.9)[0] > 100, "falls 4.9 in a second")
    clear(); let push = single(); push.acceleration = SCNVector3(4, 0, 0); scene.addParticleSystem(push, transform: SCNMatrix4Identity); go(1); check(color(2, 0)[0] > 100, "pushed sideways")
    clear(); let slow = single(); slow.particleVelocity = 4; slow.dampingFactor = 4; scene.addParticleSystem(slow, transform: SCNMatrix4Identity); go(1.5); check(color(0, 1)[0] > 100, "slowed down")
    clear(); let wind = SCNNode(); wind.physicsField = .linearGravity(); wind.physicsField?.direction = SCNVector3(1, 0, 0); wind.physicsField?.strength = 4; scene.rootNode.addChildNode(wind)
    let leaf = single(); leaf.isAffectedByPhysicsFields = true; scene.addParticleSystem(leaf, transform: SCNMatrix4Identity); go(1); check(color(2, 0)[0] > 100, "blown by a field")

    // Many, from a shape
    clear(); let many = SCNParticleSystem(); (many.birthRate, many.particleLifeSpan, many.particleSize) = (100, 1, 0.1); many.emitterShape = SCNSphere(radius: 2); many.birthLocation = .surface; many.birthDirection = .surfaceNormal
    var born = 0, died = 0, far: [Float] = []
    many.handle(.birth, forProperties: [.position]) { data, step, which, count in
      born += count; for i in 0..<count { let p = (data[0] + step[0] * Int(which![i])).assumingMemoryBound(to: Float.self); far.append((p[0] * p[0] + p[1] * p[1] + p[2] * p[2]).squareRoot()) }
    }
    many.handle(.death, forProperties: [.position]) { _, _, _, count in died += count }
    scene.addParticleSystem(many, transform: SCNMatrix4Identity); go(2); check((195...205).contains(born), "100 a second: \(born)"); check((95...105).contains(died), "half of them dead: \(died)")
    check(far.allSatisfy { abs($0 - 2) < 0.05 }, "born on the sphere"); far = []; many.birthLocation = .volume; go(1); check(far.allSatisfy { $0 <= 2 } && far.contains { $0 < 1.5 }, "and inside it")
    clear(); let once = SCNParticleSystem(); born = 0; (once.birthRate, once.emissionDuration, once.loops) = (30, 0.5, false); once.handle(.birth, forProperties: []) { _, _, _, n in born += n }; scene.addParticleSystem(once, transform: SCNMatrix4Identity); go(2); same(born, 0, "no properties, no call")
    clear(); born = 0; once.handle(.birth, forProperties: [.life]) { _, _, _, n in born += n }; scene.addParticleSystem(once, transform: SCNMatrix4Identity); go(2); same(born, 15, "half a second of births")
    clear(); let warm = SCNParticleSystem(); (warm.birthRate, warm.warmupDuration, warm.particleVelocity, warm.particleLifeSpan) = (10, 3, 1, 3); scene.addParticleSystem(warm, transform: SCNMatrix4Identity); go(1.0 / 60); check(color(0, 2)[0] > 100, "warmed up at the first frame")

    // Changes along the life
    clear(); let grow = single(); grow.particleLifeSpan = 1; let keys = CAKeyframeAnimation(); keys.values = [0, 4]; keys.keyTimes = [0, 1]; grow.propertyControllers = [.size: SCNParticlePropertyController(animation: keys)]
    let tint = CABasicAnimation(); (tint.fromValue, tint.toValue) = (UIColor.red, UIColor.blue); grow.propertyControllers?[.color] = SCNParticlePropertyController(animation: tint)
    scene.addParticleSystem(grow, transform: SCNMatrix4Identity); go(0.5); check((350...450).contains(lit()), "two wide in the middle of its life: \(lit())"); go(0.4); c = color(0, 0); check(c[2] > 150 && c[0] < 130 && c[2] > c[0], "turning blue: \(c)")

    // The app's own movement
    clear(); let own = single(); own.addModifier(forProperties: [.position, .color], at: .postDynamics) { data, step, from, to, dt in
      for i in from..<to { let p = (data[0] + step[0] * i).assumingMemoryBound(to: Float.self); p[0] = -3; p[1] = 3; let c = (data[1] + step[1] * i).assumingMemoryBound(to: Float.self); c[0] = 0; c[1] = 1; c[2] = 0 }
    }
    scene.addParticleSystem(own, transform: SCNMatrix4Identity); go(0.1); c = color(-3, 3); check(c[1] > 200 && c[0] < 20, "moved and painted by the app: \(c)")

    // Collisions
    let floor = SCNNode(geometry: SCNBox(width: 10, height: 1, length: 10, chamferRadius: 0)); floor.position.y = -3.5; floor.isHidden = false
    for dies in [false, true] {
      clear(); scene.rootNode.addChildNode(floor); let drop = single(); (drop.isAffectedByGravity, drop.colliderNodes, drop.particleDiesOnCollision, drop.particleBounce) = (true, [floor], dies, 0.8); var hits = 0, spot: Float = 0
      drop.handle(.collision, forProperties: [.contactPoint, .contactNormal]) { data, step, which, n in hits += n; spot = (data[1] + step[1] * Int(which![0])).assumingMemoryBound(to: Float.self)[1] }
      let splash = SCNParticleSystem(); (splash.birthRate, splash.emissionDuration, splash.particleLifeSpan, splash.particleSize, splash.particleColor) = (5, 0, 5, 0.5, .green); drop.systemSpawnedOnCollision = splash
      scene.addParticleSystem(drop, transform: SCNMatrix4Identity); go(1.2); same(hits, 1, "hits the floor once"); same(spot, 1, "which looks up")
      let b = pixels(); c = color(0, -2.9, b); check(c[1] > 200 && c[0] < 60, "a splash where it hit: \(c)"); check((stride(from: 100, to: 60 * 400, by: 4).contains { b[$0] > 200 && b[$0 + 2] > 200 }) != dies, dies ? "gone" : "bounced")
    }

    // One after the other, and a trail
    clear(); let rocket = single(); (rocket.particleVelocity, rocket.particleLifeSpan) = (3, 1); let burst = single(); burst.particleColor = .green; rocket.systemSpawnedOnDying = burst; scene.addParticleSystem(rocket, transform: SCNMatrix4Identity)
    go(1.2); c = color(0, 3); check(c[1] > 200 && c[0] < 20, "bursts where it died: \(c)")
    clear(); let tail = SCNParticleSystem(); (tail.birthRate, tail.particleLifeSpan, tail.particleSize, tail.particleColor) = (30, 5, 0.3, .blue); rocket.systemSpawnedOnDying = nil; rocket.systemSpawnedOnLiving = tail; scene.addParticleSystem(rocket, transform: SCNMatrix4Identity); go(1.1)
    let b = pixels(); check([0.5, 1.5, 2.5].allSatisfy { color(0, $0, b)[2] > 100 }, "leaves a trail")

    // Painting
    func paint(_ mode: SCNParticleBlendMode, on back: UIColor) -> [Int] { clear(); scene.background.contents = back; let s = single(); s.blendMode = mode; s.particleColor = UIColor(red: 1, green: 0, blue: 0, alpha: 1); scene.addParticleSystem(s, transform: SCNMatrix4Identity); go(0.1); defer { scene.background.contents = UIColor.black }; return color(0, 0) }
    same(paint(.additive, on: .blue), [255, 0, 255], "added"); same(paint(.alpha, on: .blue), [255, 0, 0], "laid over"); same(paint(.multiply, on: .white), [255, 0, 0], "multiplied"); same(paint(.subtract, on: .white), [0, 255, 255], "taken away")
    clear(); let wide = single(); wide.particleSize = 2; wide.particleAngle = 45; scene.addParticleSystem(wide, transform: SCNMatrix4Identity); go(0.05); check(color(1.2, 0)[0] > 100 && color(0.9, 0.9)[0] == 0, "turned by 45 degrees")
    let film = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 10)).image { g in UIColor.red.setFill(); g.fill(CGRect(x: 0, y: 0, width: 10, height: 10)); UIColor.green.setFill(); g.fill(CGRect(x: 10, y: 0, width: 10, height: 10)) }
    clear(); let movie = single(); (movie.particleImage, movie.imageSequenceColumnCount, movie.imageSequenceFrameRate) = (film, 2, 2); scene.addParticleSystem(movie, transform: SCNMatrix4Identity); go(0.25); c = color(0, 0); check(c[0] > 200 && c[1] < 60, "the first picture: \(c)")
    go(0.5); c = color(0, 0); check(c[1] > 200 && c[0] < 60, "the second: \(c)"); go(0.5); check(color(0, 0)[0] > 200, "and the first again")

    // Behind things
    clear(); let wall = SCNNode(geometry: SCNBox(width: 2, height: 2, length: 1, chamferRadius: 0)); wall.geometry?.firstMaterial?.diffuse.contents = UIColor.blue; wall.geometry?.firstMaterial?.lightingModel = .constant; wall.position.z = 5; scene.rootNode.addChildNode(wall)
    scene.addParticleSystem(single(), transform: SCNMatrix4Identity); go(0.1); same(color(0, 0), [0, 0, 255], "hidden by what is in front"); wall.position.z = -5; same(color(0, 0), [255, 255, 255], "in front of what is behind")
    let twin = up.copy() as! SCNParticleSystem; same([twin.particleVelocity, twin.particleLifeSpan], [2, 2], "a copy"); check(!twin.loops && twin.particleColor == .red, "with everything")

    // A file of Xcode's editor
    clear(); if let fire = SCNParticleSystem(named: "Fire", inDirectory: nil) {
      same([fire.birthRate, fire.particleSize, fire.particleLifeSpan], [1, 2, 1], "numbers of the file"); check(!fire.loops && fire.blendMode == .alpha && fire.birthDirection == .surfaceNormal && fire.emitterShape is SCNSphere, "its choices")
      scene.addParticleSystem(fire, transform: SCNMatrix4Identity); go(0.05); c = color(0, 0); check(c[0] > 150 && c[1] < 120, "red at first: \(c)"); go(0.45); c = color(1.5, 0); check(c[1] > 200 && c[0] < 60, "twice as large and green: \(c)")
    } else { check(false, "reads the file") }
    check(SCNParticleSystem(named: "missing", inDirectory: nil) == nil, "no such file")
    clear(); let few = SCNParticleSystem(); (few.birthRate, few.particleSize, few.particleVelocity, few.particleLifeSpan) = (0, 0.5, 2, 2); let more = CABasicAnimation(keyPath: "birthRate"); (more.fromValue, more.toValue, more.duration) = (20, 20, 1)
    few.addAnimation(more, forKey: "more"); scene.addParticleSystem(few, transform: SCNMatrix4Identity); go(0.9); check(lit() > 50, "an animation makes particles: \(lit())"); same(few.birthRate, 0, "its own value stays"); go(3); same(lit(), 0, "none after its end")
    finish("SceneKit particles")
  }
}
