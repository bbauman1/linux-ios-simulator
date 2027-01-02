import SceneKit

let clock = unsafeBitCast(dlsym(nil, "SIMHostAdvance"), to: (@convention(c) (Double) -> Void).self)

final class Watcher: NSObject, SCNAvoidOccluderConstraintDelegate {
  var allowed = true, avoided: [String?] = []
  func avoidOccluderConstraint(_ constraint: SCNAvoidOccluderConstraint, shouldAvoidOccluder occluder: SCNNode, for node: SCNNode) -> Bool { allowed }
  func avoidOccluderConstraint(_ constraint: SCNAvoidOccluderConstraint, didAvoidOccluder occluder: SCNNode, for node: SCNNode) { avoided.append(occluder.name) }
}

@main struct SceneKitConstraintTests {
  @MainActor static func main() {
    func near(_ a: SCNVector3, _ x: Float, _ y: Float, _ z: Float, _ what: String, _ by: Float = 0.02) { check(abs(a.x - x) <= by && abs(a.y - y) <= by && abs(a.z - z) <= by, "\(what): \(a.x) \(a.y) \(a.z), not \(x) \(y) \(z)") }
    clock(0.01)
    // An arm of three parts, each two long
    let scene = SCNScene(), shoulder = SCNNode(), elbow = SCNNode(), wrist = SCNNode(), hand = SCNNode(); scene.rootNode.addChildNode(shoulder); shoulder.addChildNode(elbow); elbow.addChildNode(wrist); wrist.addChildNode(hand)
    shoulder.position = SCNVector3(1, 0, 0); for n in [elbow, wrist, hand] { n.position.y = 2 }
    let reach = SCNIKConstraint.inverseKinematicsConstraint(chainRootNode: shoulder); hand.constraints = [reach]
    func at(_ n: SCNNode) -> SCNVector3 { n.presentation.worldPosition }
    reach.targetPosition = SCNVector3(4, 2, 1); near(at(hand), 4, 2, 1, "the hand is at the target"); near(hand.worldPosition, 1, 6, 0, "its own place stays")
    let e = at(elbow), w = at(wrist); func far(_ a: SCNVector3, _ b: SCNVector3) -> Float { simd_length(SIMD3<Float>(a) - SIMD3<Float>(b)) }
    check(abs(far(e, w) - 2) < 0.01 && abs(far(w, at(hand)) - 2) < 0.01 && abs(far(e, at(shoulder)) - 2) < 0.01, "the bones keep their length")
    reach.targetPosition = SCNVector3(21, 0, 0); near(at(hand), 7, 0, 0, "too far: stretched towards it", 0.1)
    reach.targetPosition = SCNVector3(4, 2, 1); reach.influenceFactor = 0; near(at(hand), 1, 6, 0, "no influence"); reach.influenceFactor = 1
    SCNTransaction.begin(); SCNTransaction.animationDuration = 1; SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .linear); reach.targetPosition = SCNVector3(4, -2, 1); SCNTransaction.commit()
    clock(0.5); near(at(hand), 4, 0, 1, "moves with a transaction"); clock(0.6); near(at(hand), 4, -2, 1, "to its end")
    shoulder.eulerAngles.z = 1; near(at(hand), 4, -2, 1, "whatever the parent does"); shoulder.eulerAngles.z = 0
    same(reach.maxAllowedRotationAngle(forJoint: elbow), 180, "any angle at first"); for n in [shoulder, elbow, wrist] { reach.setMaxAllowedRotationAngle(10, forJoint: n) }; same(reach.maxAllowedRotationAngle(forJoint: elbow), 10, "a limit")
    let q = elbow.presentation.simdOrientation; check(abs(q.angle) < 10.1 * .pi / 180, "stiff joints: \(q.angle)"); hand.constraints = nil; near(at(hand), 1, 6, 0, "straight again")

    // A camera that sees past a wall
    let target = SCNNode(), eye = SCNNode(), wall = SCNNode(geometry: SCNBox(width: 4, height: 4, length: 1, chamferRadius: 0)); target.position = SCNVector3(20, 0, 0); eye.position = SCNVector3(20, 0, 10); wall.position = SCNVector3(20, 0, 5); wall.name = "wall"
    for n in [target, eye, wall] { scene.rootNode.addChildNode(n) }
    let avoid = SCNAvoidOccluderConstraint(target: target), watcher = Watcher(); avoid.delegate = watcher; eye.constraints = [avoid]
    near(at(eye), 20, 0, 4.5, "in front of the wall"); same(watcher.avoided.last ?? nil, "wall", "and says so"); watcher.allowed = false; near(at(eye), 20, 0, 10, "unless the app says no"); watcher.allowed = true
    wall.categoryBitMask = 2; near(at(eye), 20, 0, 10, "only for its kinds of nodes"); wall.categoryBitMask = 1; wall.position.x = 30; near(at(eye), 20, 0, 10, "nothing in between")

    // Following softly
    let runner = SCNNode(); scene.rootNode.addChildNode(runner); let soft = SCNAccelerationConstraint(); soft.maximumLinearVelocity = 2; soft.damping = 0; runner.constraints = [soft]; near(at(runner), 0, 0, 0, "begins where it is")
    func go(_ seconds: Double) { for _ in 0..<Int(seconds * 60) { clock(1.0 / 60); _ = runner.presentation } }
    runner.position.x = 10; go(1); near(at(runner), 2, 0, 0, "two a second", 0.1); go(5); near(at(runner), 10, 0, 0, "arrives", 0.1)
    soft.maximumLinearVelocity = .greatestFiniteMagnitude; soft.maximumLinearAcceleration = 4; runner.position.x = 20; go(1); near(at(runner), 12, 0, 0, "speeds up slowly", 0.2)

    // Sliding along a wall
    let ball = SCNNode(), slide = SCNSliderConstraint(); scene.rootNode.addChildNode(ball); ball.position = SCNVector3(0, 20, 0); (slide.collisionCategoryBitMask, slide.radius) = (4, 1); ball.constraints = [slide]
    let side = SCNNode(geometry: SCNBox(width: 1, height: 40, length: 40, chamferRadius: 0)); side.position = SCNVector3(5.5, 20, 0); side.categoryBitMask = 4; scene.rootNode.addChildNode(side)
    near(at(ball), 0, 20, 0, "begins where it is"); for i in 1...50 { ball.position = SCNVector3(Float(i) / 5, 20 + Float(i) / 10, 0); clock(1.0 / 60); _ = ball.presentation }
    near(at(ball), 4, 25, 0, "stops at the wall and goes on along it", 0.1); ball.position = SCNVector3(0, 25, 0); clock(0.1); near(at(ball), 0, 25, 0, "and is free again")

    // Animated colors, lights and lenses
    let glow = SCNMaterial(), bulb = SCNLight(), lens = SCNCamera(), thing = SCNNode(geometry: SCNSphere(radius: 1)); thing.geometry?.materials = [glow]; thing.light = bulb; thing.camera = lens; scene.rootNode.addChildNode(thing)
    glow.lightingModel = .constant; glow.diffuse.contents = UIColor.red; thing.position = SCNVector3(100, 0, 0); let r = SCNRenderer(device: nil, options: nil), front = SCNNode(); r.scene = scene; r.pointOfView = front; front.position = SCNVector3(100, 0, 5); front.camera = SCNCamera(); scene.rootNode.addChildNode(front)
    func color() -> [Int] {
      let image = r.snapshot(atTime: 0, with: CGSize(width: 20, height: 20), antialiasingMode: .none).cgImage!; var b = [UInt8](repeating: 0, count: 1600)
      b.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: 20, height: 20, bitsPerComponent: 8, bytesPerRow: 80, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(image, in: CGRect(x: 0, y: 0, width: 20, height: 20)) }; return b[840..<843].map(Int.init)
    }
    let shift = CABasicAnimation(keyPath: "contents"); (shift.fromValue, shift.toValue, shift.duration) = (UIColor.red, UIColor.blue, 2); same(color(), [255, 0, 0], "red"); glow.diffuse.addAnimation(shift, forKey: "shift"); same(glow.diffuse.animationKeys, ["shift"], "its key")
    clock(1.9); var c = color(); check(c[2] > 240 && c[0] < 80, "nearly blue: \(c)"); clock(0.2); same(color(), [255, 0, 0], "red after its end")
    let same2 = CABasicAnimation(keyPath: "geometry.firstMaterial.diffuse.contents"); (same2.fromValue, same2.toValue, same2.duration) = (UIColor.green, UIColor.green, 1); thing.addAnimation(same2, forKey: nil); clock(0.1); same(color(), [0, 255, 0], "through the node's path"); glow.diffuse.removeAllAnimations(); same(color(), [255, 0, 0], "taken away")
    let deep = CABasicAnimation(keyPath: "diffuse.contents"); (deep.fromValue, deep.toValue, deep.duration) = (UIColor.blue, UIColor.blue, 1); glow.addAnimation(deep, forKey: "deep"); clock(0.1); same(color(), [0, 0, 255], "through the material"); glow.pauseAnimation(forKey: "deep"); clock(5); c = color(); same(c, [0, 0, 255], "paused"); check(glow.isAnimationPaused(forKey: "deep"), "and knows it")
    glow.resumeAnimation(forKey: "deep"); clock(0.5); same(color(), [0, 0, 255], "goes on"); clock(0.6); same(color(), [255, 0, 0], "and ends")
    let zoom = CABasicAnimation(keyPath: "fieldOfView"); (zoom.fromValue, zoom.toValue, zoom.duration, zoom.repeatCount) = (60, 20, 1, .infinity); front.camera?.addAnimation(zoom, forKey: "zoom"); clock(0.5); let wide = SCNMatrix4MakeScale(1, 1, 1).m11; check(wide == 1 && abs(1 / front.camera!.projectionTransform.m22 - tan(Float(20) * .pi / 180)) < 0.05, "half way in: \(front.camera!.projectionTransform.m22)")
    let mover = CABasicAnimation(keyPath: "position.x"); (mover.fromValue, mover.toValue, mover.duration) = (0, 10, 10); let car = SCNNode(); scene.rootNode.addChildNode(car); car.addAnimation(mover, forKey: "drive"); clock(1); car.pauseAnimation(forKey: "drive"); clock(3); near(car.presentation.position, 1, 0, 0, "a node's animation paused", 0.1)
    check(car.isAnimationPaused(forKey: "drive"), "known"); car.resumeAnimation(forKey: "drive"); clock(1); near(car.presentation.position, 2, 0, 0, "and resumed", 0.1)
    // Shapes whose size moves. A view from in front of the ball: its edge lies beside the middle, or not.
    glow.diffuse.removeAllAnimations(); glow.diffuse.contents = UIColor.red; front.camera?.removeAllAnimations(); front.camera?.usesOrthographicProjection = true; front.camera?.orthographicScale = 2; let orb = thing.geometry as! SCNSphere
    func width() -> Int { let image = r.snapshot(atTime: 0, with: CGSize(width: 40, height: 40), antialiasingMode: .none).cgImage!; var b = [UInt8](repeating: 0, count: 6400)
      b.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: 40, height: 40, bitsPerComponent: 8, bytesPerRow: 160, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(image, in: CGRect(x: 0, y: 0, width: 40, height: 40)) }
      return (0..<40).filter { b[20 * 160 + $0 * 4] > 200 && b[20 * 160 + $0 * 4 + 1] < 60 }.count }
    func about(_ n: Int, _ what: String) { let w = width(); check(abs(w - n) <= 2, "\(what): \(w) pixels, not \(n)") }
    about(20, "a ball of radius 1"); let grow = CABasicAnimation(keyPath: "radius"); (grow.fromValue, grow.toValue, grow.duration) = (0.5, 1.5, 2); orb.addAnimation(grow, forKey: "grow"); about(10, "animated, at its start"); clock(1); about(20, "half way"); clock(0.9); about(29, "near its end"); same(orb.radius, 1, "its own radius stays"); clock(0.2); about(20, "after its end")
    let wide2 = CABasicAnimation(keyPath: "geometry.radius"); (wide2.fromValue, wide2.toValue, wide2.duration) = (0.5, 0.5, 1); thing.addAnimation(wide2, forKey: nil); about(10, "through the node's path"); orb.removeAllAnimations(); about(20, "taken away")
    SCNTransaction.begin(); SCNTransaction.animationDuration = 2; orb.radius = 0.5; let box = SCNBox(width: 2, height: 2, length: 2, chamferRadius: 0); SCNTransaction.commit(); about(20, "a transaction at its start"); clock(1.999); about(10, "and at its end"); thing.geometry = box; box.materials = [glow]; about(20, "a new shape has its size at once")
    box.widthSegmentCount = 3; same((box.copy() as! SCNBox).widthSegmentCount, 3, "a copy keeps its segments"); check(scene.rootNode.contains(thing) && !thing.contains(scene.rootNode), "a node below another")
    finish("SceneKit constraints")
  }
}
