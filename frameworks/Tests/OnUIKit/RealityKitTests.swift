import RealityKit
import SwiftUI
import _SwiftUI_UIKit
import UIKit

struct Speed: Component { var value: Float = 0 }
struct Mark: Component {}
nonisolated(unsafe) var log: [String] = []
struct Mover: System {
  static let query = EntityQuery(where: .has(Speed.self) && !.has(Mark.self))
  init(scene: RealityKit.Scene) { log.append("made") }
  func update(context: SceneUpdateContext) { for e in context.entities(matching: Self.query, updatingSystemWhen: .rendering) { e.position.x += e.components[Speed.self]!.value * Float(context.deltaTime) } }
}
struct Late: System { static var dependencies: [SystemDependency] { [.after(Mover.self)] }; init(scene: RealityKit.Scene) { log.append("late") } }
final class Robot: Entity, HasModel, HasCollision { required init() { super.init(); name = "robot" } }

func near(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ what: String, _ off: Float = 1e-3, line: Int = #line) { check(simd_length(a - b) <= off, "\(what): \(a), not \(b)", line: line) }
func color(_ image: UIImage?, _ x: Int, _ y: Int) -> [Int] {
  guard let i = image?.cgImage else { return [] }; var p = [UInt8](repeating: 0, count: 4); let c = CGContext(data: &p, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  let k = Double(i.width) / Double(image!.size.width); c.draw(i, in: CGRect(x: -Double(x) * k, y: Double(y) * k + 1 - Double(i.height), width: Double(i.width), height: Double(i.height))); return p.prefix(3).map(Int.init)
}
func save(_ image: UIImage?, _ name: String) { if let to = ProcessInfo.processInfo.environment["PICTURES"] { try? image?.pngData()?.write(to: URL(fileURLWithPath: "\(to)/reality-\(name).png")) } }

@main struct RealityKitTests {
  static func main() async throws {
    // Transforms
    let t = Transform(scale: [1, 2, 3], rotation: simd_quatf(angle: 0.5, axis: [0, 1, 0]), translation: [4, 5, 6]), back = Transform(matrix: t.matrix); near(back.scale, t.scale, "scale"); near(back.translation, t.translation, "translation"); near(back.rotation.act([1, 0, 0]), t.rotation.act([1, 0, 0]), "rotation")
    near(Transform(pitch: 0, yaw: .pi / 2, roll: 0).rotation.act([0, 0, -1]), [-1, 0, 0], "yaw turns left")
    let a = Entity(), b = Entity(), c = Entity(); a.name = "a"; b.name = "b"; c.name = "c"; a.addChild(b); b.addChild(c); a.position = [1, 0, 0]; b.scale = [2, 2, 2]; c.position = [1, 0, 0]
    near(c.position(relativeTo: nil), [3, 0, 0], "in the world"); near(c.position(relativeTo: a), [2, 0, 0], "in a"); near(a.position(relativeTo: c), [-1, 0, 0], "a in c"); c.setPosition([0, 0, 0], relativeTo: nil); near(c.position, [-0.5, 0, 0], "set in the world"); near(c.convert(position: [0, 0, 0], to: a), [-1, 0, 0], "convert")
    a.addChild(c, preservingWorldTransform: true); near(c.position(relativeTo: nil), .zero, "kept in place"); same(b.children.count, 0, "left b"); same(a.children.map(\.name), ["b", "c"], "children"); same(a.findEntity(named: "c") === c, true, "find")
    c.look(at: [0, 0, -5], from: [0, 0, 5], relativeTo: nil); near(c.orientation(relativeTo: nil).act([0, 0, -1]), [0, 0, -1], "look ahead"); c.look(at: [5, 0, 0], from: .zero, relativeTo: nil); near(c.orientation(relativeTo: nil).act([0, 0, -1]), [1, 0, 0], "look right")
    // Components and copies
    a.components.set(Speed(value: 3)); same(a.components[Speed.self]?.value, 3, "component"); a.components[Speed.self]?.value = 4; same(a.components[Speed.self]?.value, 4, "changed in place"); same(a.components.has(Mark.self), false, "has"); let twin = a.clone(recursive: true); same(twin.children.map(\.name), ["b", "c"], "clone"); twin.components.remove(Speed.self); same([a, twin].map { $0.components.has(Speed.self) }, [true, false], "of its own")
    let robot = Robot(); robot.model = ModelComponent(mesh: .generateSphere(radius: 1), materials: []); same(type(of: robot.clone(recursive: true)) == Robot.self, true, "a clone of the same class"); same(robot.model?.mesh.expectedMaterialCount, 1, "materials")
    // Meshes
    near(MeshResource.generateBox(size: [1, 2, 3]).bounds.extents, [1, 2, 3], "box"); near(MeshResource.generatePlane(width: 2, depth: 4).bounds.extents, [2, 0, 4], "floor"); near(MeshResource.generateCone(height: 2, radius: 1).bounds.extents, [2, 2, 2], "cone", 0.02); same(MeshResource.generateBox(width: 1, height: 1, depth: 1, splitFaces: true).expectedMaterialCount, 6, "six faces")
    let words = MeshResource.generateText("Hi", extrusionDepth: 0.02, font: .systemFont(ofSize: 0.2)).bounds.extents; check(words.y > 0.1 && words.y < 0.2 && abs(words.z - 0.02) < 0.001, "text in metres: \(words)")
    var d = MeshDescriptor(name: "quad"); d.positions = MeshBuffers.Positions([[0, 0, 0], [1, 0, 0], [1, 1, 0], [0, 1, 0]]); d.primitives = .polygons([4], [0, 1, 2, 3]); let quad = try MeshResource.generate(from: [d]); near(quad.bounds.max, [1, 1, 0], "from a descriptor"); same(quad.contents.models.first?.parts.first?.triangleIndices?.elements, [0, 1, 2, 0, 2, 3], "triangles")
    d.primitives = .triangles([0, 1, 9]); check((try? MeshResource.generate(from: [d])) == nil, "a corner that isn't there"); same(MeshResource.generateSphere(radius: 1).contents.models.first!.parts.first!.positions.count > 100, true, "the mesh of a sphere")
    do { _ = try await Entity(named: "nothing"); check(false, "no file") } catch { check("\(error.localizedDescription)".contains("nothing"), "a file that isn't there: \(error)") }

    // A view
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 300)), view = ARView(frame: window.bounds, cameraMode: .nonAR, automaticallyConfigureSession: false); window.addSubview(view); window.isHidden = false; view.environment.background = .color(.white)
    let anchor = AnchorEntity(world: .zero), box = ModelEntity(mesh: .generateBox(size: 0.5), materials: [UnlitMaterial(color: .red)]); box.name = "box"; anchor.addChild(box); view.scene.anchors.append(anchor); same([box.isActive, box.scene === view.scene, box.anchor === anchor], [true, true, true], "in the scene")
    let camera = PerspectiveCamera(); camera.position = [0, 0, 3]; anchor.addChild(camera); let picture = { () -> UIImage? in view._picture() }
    var shot = picture(); save(shot, "box"); same(color(shot, 150, 150), [213, 0, 0], "a red box"); same(color(shot, 10, 10), [255, 255, 255], "the background")
    if let p = view.project([0, 0, 0]) { near([Float(p.x), Float(p.y), 0], [150, 150, 0], "the middle", 0.5) } else { check(false, "project") }; near(view.unproject(CGPoint(x: 150, y: 150), ontoPlane: Transform(pitch: .pi / 2).matrix) ?? [9, 9, 9], .zero, "unproject", 0.01)
    same(view.entity(at: CGPoint(x: 150, y: 150)) == nil, true, "without a shape it isn't hit"); box.generateCollisionShapes(recursive: true); same(view.entity(at: CGPoint(x: 150, y: 150))?.name, "box", "hit"); same(view.entity(at: CGPoint(x: 5, y: 5)) == nil, true, "beside it")
    let hit = view.scene.raycast(origin: [0, 0, 3], direction: [0, 0, -1]).first; near(hit?.position ?? .zero, [0, 0, 0.25], "ray", 0.01); near(hit?.normal ?? .zero, [0, 0, 1], "normal", 0.01); near([hit?.distance ?? 0, 0, 0], [2.75, 0, 0], "distance", 0.01)
    box.model?.materials = [UnlitMaterial(color: .blue)]; shot = picture(); same(color(shot, 150, 150), [0, 0, 213], "another material"); box.isEnabled = false; same(color(picture(), 150, 150), [255, 255, 255], "off"); box.isEnabled = true
    box.model?.materials = [SimpleMaterial(color: .green, roughness: 0.4, isMetallic: false)]; let sun = DirectionalLight(); sun.look(at: .zero, from: [1, 2, 3], relativeTo: nil); anchor.addChild(sun); box.orientation = simd_quatf(angle: 0.6, axis: simd_normalize([1, 1, 0])); shot = picture(); save(shot, "lit"); let lit = color(shot, 150, 150); check(lit.count == 3 && lit[1] > 60 && lit[0] < lit[1] / 2, "lit in green: \(lit)")
    box.orientation = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1); sun.removeFromParent(); same(sun.scene == nil, true, "gone")

    // Time: events, systems and animations
    Mover.registerSystem(); Late.registerSystem(); box.components.set(Speed(value: 1)); var updates = 0, ended: [String] = []; let scene = view.scene
    let one = scene.subscribe(to: SceneEvents.Update.self) { _ in updates += 1 }; let two = scene.subscribe(to: AnimationEvents.PlaybackCompleted.self, on: box) { _ in ended.append("move") }
    scene._run(0.5, physics: false); near(box.position, [0.5, 0, 0], "a system"); same(log, ["made", "late"], "in order"); same(updates, 1, "update"); box.components.set(Mark()); scene._run(0.5, physics: false); near(box.position, [0.5, 0, 0], "no longer matched")
    let play = box.move(to: Transform(translation: [0, 1, 0]), relativeTo: anchor, duration: 1, timingFunction: .linear); same(play.isPlaying, true, "plays"); scene._run(0.5, physics: false); near(box.position, [0.25, 0.5, 0], "half way"); play.pause(); scene._run(0.5, physics: false); near(box.position, [0.25, 0.5, 0], "paused"); play.resume(); scene._run(0.6, physics: false); near(box.position, [0, 1, 0], "there"); same([play.isComplete, play.isPlaying], [true, false], "complete"); same(ended, ["move"], "told once")
    let spin = try AnimationResource.generate(with: FromToByAnimation<Transform>(from: .identity, to: Transform(translation: [1, 0, 0]), duration: 1, bindTarget: .transform)); let twice = try AnimationResource.sequence(with: [spin, AnimationResource.generate(with: FromToByAnimation<Transform>(to: Transform(translation: [1, 1, 0]), duration: 1, bindTarget: .transform))])
    box.playAnimation(twice); scene._run(0.5, physics: false); near(box.position, [0.5, 0, 0], "first"); scene._run(1, physics: false); near(box.position, [1, 0.5, 0], "second"); scene._run(1, physics: false); near(box.position, [1, 1, 0], "end")
    let forever = box.playAnimation(spin.repeat()); for _ in 0..<5 { scene._run(0.5, physics: false) }; near(box.position, [0.5, 0, 0], "again and again"); forever.stop(); same(forever.isValid, false, "stopped"); let orbit = try AnimationResource.generate(with: OrbitAnimation(duration: 4, axis: [0, 1, 0], startTransform: Transform(translation: [1, 0, 0]), spinClockwise: false)); box.playAnimation(orbit); scene._run(1, physics: false); near(box.position, [0, 0, -1], "a quarter of an orbit"); box.stopAllAnimations()
    box.playAnimation(try AnimationResource.generate(with: FromToByAnimation<Float>(from: 1, to: 0, duration: 1, bindTarget: .opacity))); scene._run(0.25, physics: false); near([box.components[OpacityComponent.self]?.opacity ?? 9, 0, 0], [0.75, 0, 0], "opacity"); box.stopAllAnimations(); box.components.remove(OpacityComponent.self); one.cancel(); scene._run(0.1, physics: false); same(updates < 20, true, "cancelled"); _ = two

    // Physics
    box.components.remove(Speed.self); box.position = [5, 0, 0]; let floor = ModelEntity(mesh: .generatePlane(width: 4, depth: 4), materials: [SimpleMaterial()]); floor.collision = CollisionComponent(shapes: [.generateBox(width: 4, height: 0.02, depth: 4)]); floor.physicsBody = PhysicsBodyComponent(massProperties: .default, material: nil, mode: .static); floor.position.y = -0.5
    let ball = ModelEntity(mesh: .generateSphere(radius: 0.1), materials: [SimpleMaterial(color: .orange, isMetallic: false)], collisionShape: .generateSphere(radius: 0.1), mass: 1); ball.position = [0, 1, 0]; ball.physicsBody?.material = .generate(friction: 0.5, restitution: 0); anchor.addChild(floor); anchor.addChild(ball)
    var met: [Entity] = []; let three = scene.subscribe(to: CollisionEvents.Began.self, on: ball) { met += [$0.entityA, $0.entityB] }; let zone = TriggerVolume(shape: .generateBox(size: [1, 0.1, 1])); zone.position = [0, 0.4, 0]; anchor.addChild(zone); scene._run(0.3); check(ball.position.y < 0.7 && ball.position.y > 0.4, "falls: \(ball.position.y)"); scene._run(2.5); near(ball.position, [0, -0.39, 0], "lands", 0.03); same(met.contains { $0 === floor }, true, "touched the floor"); same(met.contains { $0 === zone }, true, "went through the zone")
    ball.applyLinearImpulse([1, 0, 0], relativeTo: nil); scene._run(0.2); check(ball.position.x > 0.05, "pushed: \(ball.position.x)"); check((ball.physicsMotion?.linearVelocity.x ?? 0) > 0 || ball.physicsMotion == nil, "speed"); ball.position = [0, 2, 0]; near(ball.position, [0, 2, 0], "put back"); three.cancel(); save(picture(), "physics")

    // SwiftUI
    let host = UIHostingController(rootView: RealityView { content in let e = ModelEntity(mesh: .generateSphere(radius: 0.5), materials: [UnlitMaterial(color: .purple)]); e.name = "ball"; e.components.set(InputTargetComponent()); e.generateCollisionShapes(recursive: false); content.add(e); log.append("content \(content.entities.count)") } update: { _ in log.append("update") }.realityViewCameraControls(.orbit).gesture(SpatialTapGesture().targetedToAnyEntity().onEnded { log.append($0.entity.name) }))
    let other = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200)); other.rootViewController = host; other.isHidden = false; host.view.layoutIfNeeded(); for _ in 0..<20 where !log.contains("update") { try await Task.sleep(nanoseconds: 50_000_000); host.view.setNeedsLayout(); host.view.layoutIfNeeded() }; check(log.contains("content 1") && log.contains("update"), "RealityView makes its content: \(log)")
    finish("RealityKit")
  }
}
