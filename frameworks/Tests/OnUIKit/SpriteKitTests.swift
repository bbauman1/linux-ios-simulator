import Metal
import SpriteKit
import SwiftUI
import UIKit

/// Moves the simulator's clock.
let clock = unsafeBitCast(dlsym(nil, "SIMHostAdvance"), to: (@convention(c) (Double) -> Void).self)

final class Game: SKScene, SKPhysicsContactDelegate {
  var steps: [String] = [], contacts = 0
  override func didMove(to view: SKView) { steps.append("moved"); physicsWorld.contactDelegate = self }
  override func update(_ currentTime: TimeInterval) { if steps.count < 6 { steps.append("update") } }
  override func didEvaluateActions() { if steps.count < 6 { steps.append("actions") } }
  override func didSimulatePhysics() { if steps.count < 6 { steps.append("physics") } }
  override func didFinishUpdate() { if steps.count < 6 { steps.append("finish") } }
  func didBegin(_ contact: SKPhysicsContact) { contacts += 1 }
}

final class Badge: SKSpriteNode {
  var found = ""
  required init?(coder: NSCoder) { super.init(coder: coder); found = "\(name ?? "-") \((size.width, size.height)) \(position.x)" }
}

final class Coin: SKSpriteNode {
  var worth = 1
  init() { super.init(texture: nil, color: .red, size: CGSize(width: 9, height: 9)); worth = 5 }
  required init?(coder: NSCoder) { nil }
}

@main struct SpriteKitTests {
  @MainActor static func main() {
    func near(_ a: CGFloat, _ b: CGFloat, _ by: CGFloat, _ what: String) { check(abs(a - b) <= by, "\(what): \(a), not \(b)") }
    func wait(_ seconds: Double) { for _ in 0..<Int(seconds * 60) { clock(1.0 / 60) } }

    // The tree
    let parent = SKNode(), child = SKNode(), leaf = SKNode()
    parent.position = CGPoint(x: 100, y: 0); parent.zRotation = .pi / 2; child.position = CGPoint(x: 10, y: 0); child.name = "child"; leaf.name = "leaf"
    parent.addChild(child); child.addChild(leaf)
    let root = SKNode(); root.addChild(parent)
    let place = root.convert(.zero, from: child); near(place.x, 100, 0.001, "x"); near(place.y, 10, 0.001, "y")
    check(root.childNode(withName: "//leaf") === leaf && root.childNode(withName: "leaf") == nil, "search")
    var found = 0; root.enumerateChildNodes(withName: "//*") { _, _ in found += 1 }; same(found, 3, "everything")
    child.removeFromParent(); check(child.parent == nil && parent.children.isEmpty, "removed")
    // Turned in space, and shown flat
    let card = SKTransformNode(), mark = SKNode(); card.position = CGPoint(x: 100, y: 50); mark.position = CGPoint(x: 20, y: 10); card.addChild(mark); let table = SKNode(); table.addChild(card)
    card.yRotation = .pi / 3; var at = mark.convert(.zero, to: table); near(at.x, 110, 0.01, "turned around y, x"); near(at.y, 60, 0.01, "turned around y, y")
    card.yRotation = 0; card.xRotation = .pi / 3; at = mark.convert(.zero, to: table); near(at.x, 120, 0.01, "turned around x, x"); near(at.y, 55, 0.01, "turned around x, y")
    card.setEulerAngles(.init(0.3, -0.4, 0.5)); let turn = card.quaternion(), matrix = card.rotationMatrix(); card.setEulerAngles(.zero); card.setQuaternion(turn)
    // Measured at Apple: the angles are in eulerAngles(), while the three properties keep what they were.
    var angles = card.eulerAngles(); near(CGFloat(angles.x), 0.3, 0.001, "x"); near(CGFloat(angles.y), -0.4, 0.001, "y"); near(CGFloat(angles.z), 0.5, 0.001, "z"); near(card.xRotation, 0, 0.001, "its own")
    card.setEulerAngles(.zero); card.setRotationMatrix(matrix); angles = (card.copy() as! SKTransformNode).eulerAngles(); near(CGFloat(angles.y), -0.4, 0.001, "copied")

    // The scene, one frame after another
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 400)), view = SKView(frame: window.bounds)
    window.addSubview(view); window.isHidden = false
    let scene = Game(size: CGSize(width: 100, height: 200)); scene.scaleMode = .aspectFill
    let corner = SKSpriteNode(color: .red, size: CGSize(width: 10, height: 10)); corner.position = CGPoint(x: 5, y: 195); scene.addChild(corner)
    let ground = SKNode(); ground.physicsBody = SKPhysicsBody(edgeFrom: CGPoint(x: 0, y: 20), to: CGPoint(x: 100, y: 20)); scene.addChild(ground)
    let ball = SKShapeNode(circleOfRadius: 5); ball.position = CGPoint(x: 50, y: 60); ball.physicsBody = SKPhysicsBody(circleOfRadius: 5)
    ball.physicsBody?.contactTestBitMask = .max; ball.physicsBody?.restitution = 0; scene.addChild(ball)
    let runner = SKNode(); scene.addChild(runner); var order: [Int] = []
    runner.run(.sequence([.moveBy(x: 30, y: 0, duration: 0.2), .run { order.append(1) }, .group([.wait(forDuration: 0.1), .run { order.append(2) }]), .removeFromParent()])) { order.append(3) }
    let spinner = SKNode(); scene.addChild(spinner); spinner.run(.repeatForever(.rotate(byAngle: 1, duration: 0.1)), withKey: "spin")
    view.presentScene(scene); check(scene.view === view, "shown")
    wait(1.2)
    same(Array(scene.steps.prefix(5)), ["moved", "update", "actions", "physics", "finish"], "order of a frame")
    same(order, [1, 2, 3], "order of actions"); near(runner.position.x, 30, 0.01, "moved"); check(runner.parent == nil, "removed itself")
    check(spinner.zRotation > 2 && spinner.action(forKey: "spin") != nil, "spins"); spinner.removeAllActions(); check(!spinner.hasActions(), "stopped")
    near(ball.position.y, 25, 1, "rests on the ground"); same(scene.contacts, 1, "one contact"); check(ball.physicsBody!.allContactedBodies().contains(ground.physicsBody!), "touches")

    // Points and pixels
    let top = scene.convertPoint(toView: CGPoint(x: 5, y: 195)); near(top.x, 10, 0.01, "view x"); near(top.y, 10, 0.01, "view y")
    check(scene.atPoint(CGPoint(x: 5, y: 195)) === corner && scene.nodes(at: CGPoint(x: 50, y: 150)).isEmpty, "at a point")
    let picture = view.texture(from: corner); same(picture?.size(), CGSize(width: 10, height: 10), "picture of a node")
    do {  // a center outside the texture stretches all of it
      let plate = SKSpriteNode(texture: picture, size: CGSize(width: 20, height: 20)); plate.centerRect = CGRect(x: 1.3, y: 1.3, width: 0.2, height: 0.2)
      let image = view.texture(from: plate)!.cgImage(); var middle: [UInt8] = [0, 0, 0, 0]
      let one = CGContext(data: &middle, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
      one.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1)); check(middle[3] > 200, "a center outside the texture: \(middle)")
    }

    // A sprite pulled out of shape: its right half goes to the middle, so that nothing is left on the right
    let sheet = SKSpriteNode(color: .red, size: CGSize(width: 40, height: 40)); sheet.position = CGPoint(x: 50, y: 150); scene.addChild(sheet)
    func red(_ x: CGFloat, _ y: CGFloat) -> Bool {
      let image = view.texture(from: sheet)!.cgImage(), k = CGFloat(image.width) / 40; var pixel: [UInt8] = [0, 0, 0, 0]
      let context = CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
      context.draw(image, in: CGRect(x: -(x + 20) * k, y: -(y + 20) * k, width: CGFloat(image.width), height: CGFloat(image.height))); return pixel[0] > 200
    }
    check(red(15, 0) && red(-15, 0) , "even"); let even = SKWarpGeometryGrid(columns: 2, rows: 1); same(even.vertexCount, 6, "corners"); same(even.sourcePosition(at: 4), SIMD2(0.5, 1), "the middle of the top")
    let pulled = even.replacingByDestinationPositions(positions: [SIMD2(0, 0), SIMD2(0.25, 0), SIMD2(0.5, 0), SIMD2(0, 1), SIMD2(0.25, 1), SIMD2(0.5, 1)])
    sheet.run(.animate(withWarps: [pulled, even], times: [0.2, 0.6])!); wait(0.1); check(red(5, 0) && !red(18, 0), "half way"); wait(0.1); check(red(-5, 0) && red(-15, 5) && !red(5, 0), "pulled"); wait(0.5); check(red(15, 0), "back again")
    check(SKAction.animate(withWarps: [pulled], times: [1, 2]) == nil, "a time for each"); sheet.removeFromParent()

    view.touchesMoved([], with: nil); scene.touchesMoved([], with: nil)  // goes up to the window, not round in circles

    // Impulses: a body of 150 points square weighs density × 1 m²
    let box = SKPhysicsBody(rectangleOf: CGSize(width: 150, height: 150)); near(box.mass, 1, 0.01, "mass")

    // A body follows its node's scale: a ball twice as large rests higher
    let big = SKNode(); big.position = CGPoint(x: 20, y: 60); big.physicsBody = SKPhysicsBody(circleOfRadius: 5); big.setScale(2); scene.addChild(big); wait(1)
    near(big.position.y, 30, 1, "a scaled body")

    // A new scale alone reaches the body too, and pushes before the first frame are kept
    big.setScale(3); wait(1); near(big.position.y, 35, 1.5, "a body scaled later")
    let pushed = SKNode(); pushed.position = CGPoint(x: 50, y: 300); pushed.physicsBody = SKPhysicsBody(circleOfRadius: 5); pushed.physicsBody!.affectedByGravity = false; pushed.physicsBody!.collisionBitMask = 0
    scene.addChild(pushed); pushed.physicsBody!.applyForce(CGVector(dx: 1, dy: 0)); pushed.physicsBody!.applyAngularImpulse(0.001); wait(0.3)
    check(pushed.physicsBody!.velocity.dx > 0, "a force before the first frame"); check(pushed.physicsBody!.angularVelocity > 0, "a spin before the first frame"); pushed.removeFromParent()

    // A scene file
    guard let loaded = SKScene(fileNamed: "Small"), let ship = loaded.childNode(withName: "ship") as? SKSpriteNode else { check(false, "no scene file"); finish("SpriteKit") }
    same(loaded.size, CGSize(width: 320, height: 480), "size"); same(loaded.anchorPoint, CGPoint(x: 0.5, y: 0.5), "anchor"); same(loaded.scaleMode, .aspectFill, "scale mode")
    same(ship.position, CGPoint(x: 10, y: 20), "position"); same(ship.size, CGSize(width: 30, height: 40), "sprite size"); same(ship.zPosition, 3, "z")
    check((ship.childNode(withName: "badge") as? Badge)?.found == "badge (5.0, 6.0) 1.0", "a node of an app's class knows its name and size in init(coder:): \((ship.childNode(withName: "badge") as? Badge)?.found ?? "-")")
    check(SKScene(fileNamed: "Missing") == nil && Game(fileNamed: "Small") != nil, "missing, and as a class of the app")
    let coin = Coin(); coin.size = CGSize(width: 4, height: 7); coin.color = .blue; coin.name = "c"; coin.worth = 2; coin.addChild(SKNode())
    let second = coin.copy() as? Coin
    check(second?.worth == 5 && second?.size == coin.size && second?.color == .blue && second?.name == "c" && second?.children.count == 1, "a copy has the app's own class")
    let owner = SKScene(size: CGSize(width: 9, height: 9)); owner.addChild(coin); check(coin.next == nil, "a node keeps its touches"); coin.removeFromParent()
    let crop = SKCropNode(); crop.maskNode = SKSpriteNode(color: .red, size: CGSize(width: 3, height: 3))
    check(((crop.copy() as? SKCropNode)?.maskNode as? SKSpriteNode)?.size.width == 3, "a copy has its own mask")
    // As Xcode's first templates read a scene
    let reader = NSKeyedUnarchiver(forReadingWith: try! Data(contentsOf: Bundle.main.url(forResource: "Small", withExtension: "sks")!))
    reader.setClass(Game.self, forClassName: "SKScene")
    let old = reader.decodeObject(forKey: "root") as? Game; reader.finishDecoding()
    same(old?.childNode(withName: "ship")?.position, ship.position, "a scene from an unarchiver"); same(old?.size, loaded.size, "its size")
    check(NSKeyedUnarchiver.unarchiveObject(withFile: Bundle.main.path(forResource: "Small", ofType: "sks")!) is SKScene, "under the name in the file")

    // Particles
    let sparks = SKEmitterNode(); sparks.particleBirthRate = 100; sparks.particleLifetime = 1; sparks.particleSpeed = 50; sparks.numParticlesToEmit = 10
    scene.addChild(sparks); sparks.advanceSimulationTime(0.5); view.presentScene(nil); check(scene.view == nil, "gone")

    // In an app's own pass: nodes over what the pass clears to
    let device = MTLCreateSystemDefaultDevice()!, renderer = SKRenderer(device: device), small = SKScene(size: CGSize(width: 100, height: 100))
    let red = SKSpriteNode(color: .red, size: CGSize(width: 40, height: 40)); red.position = CGPoint(x: 30, y: 70); small.addChild(red); red.run(.moveBy(x: 40, y: 0, duration: 1))
    let t = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: 200, height: 200, mipmapped: false); t.usage = [.renderTarget, .shaderRead]
    let target = device.makeTexture(descriptor: t)!, pass = MTLRenderPassDescriptor(), queue = device.makeCommandQueue()!
    pass.colorAttachments[0].texture = target; pass.colorAttachments[0].loadAction = .clear; pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 1, blue: 0, alpha: 1)
    func pixel(_ x: Int, _ y: Int) -> [UInt8] {
      var out = [UInt8](repeating: 0, count: 4); target.getBytes(&out, bytesPerRow: 800, from: MTLRegionMake2D(x, y, 1, 1), mipmapLevel: 0); return out
    }
    func draw() {
      let buffer = queue.makeCommandBuffer()!
      renderer.render(withViewport: CGRect(x: 0, y: 0, width: 200, height: 200), commandBuffer: buffer, renderPassDescriptor: pass); buffer.commit(); buffer.waitUntilCompleted()
    }
    renderer.scene = small; renderer.update(atTime: 10); draw()
    same(pixel(60, 60), [0, 0, 255, 255], "a sprite in a pass"); same(pixel(160, 160), [0, 255, 0, 255], "what the pass clears to")
    renderer.update(atTime: 10.5); renderer.update(atTime: 11); draw()
    near(red.position.x, 70, 1, "an action by the renderer's clock"); same(pixel(140, 60), [0, 0, 255, 255], "moved"); same(pixel(60, 60), [0, 255, 0, 255], "gone from there")

    // In SwiftUI, a scene comes on the screen once its view has a size.
    final class Measured: SKScene { var size0 = CGSize.zero, times = 0; override func didMove(to view: SKView) { size0 = view.frame.size; times += 1 } }
    let measured = Measured(), stage = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 400)), host = UIHostingController(rootView: SpriteView(scene: measured).frame(width: 200, height: 100))
    stage.rootViewController = host; stage.isHidden = false; stage.layoutIfNeeded()
    same(measured.size0, CGSize(width: 200, height: 100), "the view's size"); same(measured.times, 1, "shown once")
    finish("SpriteKit")
  }
}
