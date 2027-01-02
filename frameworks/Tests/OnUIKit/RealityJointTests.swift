import RealityKit
import UIKit

func near(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ what: String, _ off: Float = 1e-3, line: Int = #line) { check(simd_length(a - b) <= off, "\(what): \(a), not \(b)", line: line) }
let z: SIMD3<Float> = [0, 0, 1]
/// Turns the x axis of a pin to another
func along(_ axis: SIMD3<Float>) -> simd_quatf { simd_quatf(from: [1, 0, 0], to: axis) }

@main struct RealityJointTests {
  @MainActor static func block(_ at: SIMD3<Float>, _ mode: PhysicsBodyMode = .dynamic, in parent: Entity, gravity: Bool = true) -> ModelEntity {
    let one = ModelEntity(mesh: .generateBox(size: 0.1)); one.components.set(CollisionComponent(shapes: [.generateBox(size: [0.1, 0.1, 0.1])])); var body = PhysicsBodyComponent(massProperties: .default, material: .default, mode: mode); body.isAffectedByGravity = gravity; body.angularDamping = 0; body.linearDamping = 0
    one.components.set(body); one.position = at; parent.addChild(one); return one
  }
  @MainActor static func world() -> (RealityKit.Scene, AnchorEntity) { let view = ARView(frame: CGRect(x: 0, y: 0, width: 100, height: 100)); views.append(view); let root = AnchorEntity(world: .zero); view.scene.addAnchor(root); return (view.scene, root) }
  @MainActor static var views: [ARView] = []
  @MainActor static func main() throws {
    // Pins
    let a = Entity(), b = Entity(); a.position = [1, 0, 0]; a.scale = [2, 2, 2]; b.position = [0, 5, 0]; b.orientation = simd_quatf(angle: .pi / 2, axis: z)
    let pin = a.pins.set(named: "top", position: [0, 1, 0]); near(pin.position!, [0, 1, 0], "on the entity"); near(pin.position(relativeTo: nil)!, [1, 2, 0], "in the world"); near(pin.position(relativeTo: b)!, [-3, -1, 0], "seen from another")
    a.pins.set(named: "there", position: [1, 4, 0], relativeTo: nil); near(a.pins["there"]!.offsetPosition, [0, 2, 0], "given in the world"); same(a.pins.count, 2, "two"); same(a.pins.map(\.name), ["there", "top"], "names"); check(a.pins["top"] == pin && a.pins["none"] == nil, "by name")
    a.pins.set(named: "top"); same(a.pins.count, 2, "the same name"); a.pins.remove(named: "top"); same(a.components[GeometricPinsComponent.self]?.pins.count, 1, "one left"); check(a.pins.set(named: "x", skeletalJointName: "arm").position == nil, "no such joint")
    near(GeometricPin(named: "loose", offsetPosition: [1, 2, 3]).position!, [1, 2, 3], "without an entity")
    let end = b.pins.set(named: "end", position: [1, 0, 0]); a.scale = [1, 1, 1]; let low = a.pins.set(named: "low", position: [0, -1, 0]); check(a.align(low, to: end) != nil, "aligned"); near(low.position(relativeTo: nil)!, [0, 6, 0], "pins meet"); near(a.orientation(relativeTo: nil).act([1, 0, 0]), [0, 1, 0], "and point the same way")

    // A pendulum: a hinge around z, 0.5 long
    let (scene, root) = world(); let still = block([0, 2, 0], .static, in: root), bob = block([0.5, 2, 0], in: root)
    let hinge = PhysicsRevoluteJoint(pin0: still.pins.set(named: "hinge", orientation: along(z)), pin1: bob.pins.set(named: "hinge", position: [-0.5, 0, 0], orientation: along(z))); check(hinge.isActive, "active")
    let owner = try hinge.addToSimulation(); check(owner === root, "goes to the top"); same(root.components[PhysicsJointsComponent.self]?.joints.count, 1, "kept there")
    scene._run(0.35); let down = bob.position(relativeTo: nil); check(abs(simd_distance(down, [0, 2, 0]) - 0.5) < 0.02 && down.y < 1.8 && down.x > 0, "swings down: \(down)"); scene._run(0.55); let over = bob.position(relativeTo: nil); check(over.x < -0.3 && abs(over.z) < 0.01, "and up on the other side: \(over)")
    // With limits it stops early, on the side that the limit says
    for (range, from) in [(Float(-0.5)...0.2, "down"), (-0.2...0.5, "up")] {
      let (scene, root) = world(), still = block([0, 2, 0], .static, in: root), bob = block([0.5, 2, 0], in: root, gravity: false)
      try PhysicsRevoluteJoint(pin0: still.pins.set(named: "h", orientation: along(z)), pin1: bob.pins.set(named: "h", position: [-0.5, 0, 0], orientation: along(z)), angularLimit: range).addToSimulation()
      scene._run(0.02); bob.physicsMotion = PhysicsMotionComponent(linearVelocity: [0, from == "up" ? 1 : -1, 0], angularVelocity: [0, 0, from == "up" ? 2 : -2]); var most = Float(0)
      for _ in 0..<60 { scene._run(1 / 60); let p = bob.position(relativeTo: nil) - [0, 2, 0], angle = atan2(p.y, p.x); if abs(angle) > abs(most) { most = angle } }
      check(abs(most - (from == "up" ? 0.5 : -0.5)) < 0.08, "a hinge that goes \(from) until \(most)")
    }
    // A drawer slides along x only, at most 0.3
    do {
      let (scene, root) = world(), still = block([0, 1, 0], .static, in: root), drawer = block([0, 1, 0.3], in: root); try PhysicsPrismaticJoint(pin0: still.pins.set(named: "d"), pin1: drawer.pins.set(named: "d", position: [0, 0, -0.3]), linearLimit: 0...0.3).addToSimulation()
      scene._run(0.1); near(drawer.position(relativeTo: nil), [0, 1, 0.3], "held against gravity", 0.01); for _ in 0..<60 { drawer.applyLinearImpulse([0.05, 0, 0], relativeTo: nil); scene._run(1 / 60) }; near(drawer.position(relativeTo: nil), [0.3, 1, 0.3], "pulled out", 0.02)
      for _ in 0..<60 { drawer.applyLinearImpulse([-0.05, 0, 0], relativeTo: nil); scene._run(1 / 60) }; near(drawer.position(relativeTo: nil), [0, 1, 0.3], "pushed in", 0.02)
    }
    // A rope lets a thing fall until it is tight, a fixed joint doesn't; a ball joint swings any way
    do {
      let (scene, root) = world(), still = block([0, 3, 0], .static, in: root), one = block([0, 2.9, 0.2], in: root); let rope = PhysicsDistanceJoint(pin0: still.pins.set(named: "r"), pin1: one.pins.set(named: "r"), distanceLimit: 0...1); try rope.addToSimulation()
      var far = Float(0); for _ in 0..<180 { scene._run(1 / 60); far = max(far, simd_distance(one.position(relativeTo: nil), [0, 3, 0])) }; check(far < 1.08 && far > 0.95, "a rope: \(far)"); check(one.position(relativeTo: nil).y < 2.2, "hangs")
      let hook = block([2, 3, 0], .static, in: root), sign = block([2.3, 3, 0], in: root); try PhysicsFixedJoint(pin0: hook.pins.set(named: "f", position: [0.3, 0, 0]), pin1: sign.pins.set(named: "f")).addToSimulation(); scene._run(0.5); near(sign.position(relativeTo: nil), [2.3, 3, 0], "fixed", 0.01)
      let top = block([4, 3, 0], .static, in: root), ball = block([4, 3, 0.4], in: root); try PhysicsSphericalJoint(pin0: top.pins.set(named: "b"), pin1: ball.pins.set(named: "b", position: [0, 0, -0.4])).addToSimulation(); scene._run(0.3); let p = ball.position(relativeTo: nil); check(p.y < 2.8 && abs(simd_distance(p, [4, 3, 0]) - 0.4) < 0.02, "a ball joint: \(p)")
      // In a cone around the x axis, a stick that starts along x can't hang down
      let wall = block([6, 3, 0], .static, in: root), stick = block([6.4, 3, 0], in: root); try PhysicsSphericalJoint(pin0: wall.pins.set(named: "b"), pin1: stick.pins.set(named: "b", position: [-0.4, 0, 0]), angularLimitInYZ: (0.1, 0.4)).addToSimulation(); scene._run(1.5); let q = stick.position(relativeTo: nil) - [6, 3, 0]; check(abs(atan2(-q.y, q.x) - 0.4) < 0.1, "a cone: \(q)")
      // Taken away, things fall again
      root.components.remove(PhysicsJointsComponent.self); scene._run(0.5); check(sign.position(relativeTo: nil).y < 2.5, "let go")
    }
    do { _ = try PhysicsFixedJoint(pin0: .init(named: "a"), pin1: .init(named: "b")).addToSimulation(); check(false, "pins without entities") } catch { check(true, "pins without entities") }
    // One that follows another's pin
    do {
      let (scene, root) = world(), hand = Entity(), cup = Entity(); root.addChild(hand); root.addChild(cup); cup.attach(to: hand.pins.set(named: "palm", position: [0, 0.1, 0])); near(cup.position, [0, 0.1, 0], "at once"); hand.position = [1, 0, 0]; scene._run(1 / 60, physics: false); near(cup.position, [1, 0.1, 0], "follows")
      cup.components.remove(AttachedTransformComponent.self); hand.position = [2, 0, 0]; scene._run(1 / 60, physics: false); near(cup.position, [1, 0.1, 0], "stays")
    }
    finish("RealityKit joints")
  }
}
