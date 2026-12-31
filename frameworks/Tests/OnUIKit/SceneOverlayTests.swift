import SceneKit
import SpriteKit

// A SpriteKit scene over a SceneKit view.
/// Moves the simulator's clock.
let clock = unsafeBitCast(dlsym(nil, "SIMHostAdvance"), to: (@convention(c) (Double) -> Void).self)

final class Button: SKSpriteNode { var touched = 0; override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { touched += 1 } }
final class Hud: SKScene {
  var updates = 0, place = CGPoint.zero
  override func update(_ currentTime: TimeInterval) { updates += 1 }
  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { place = touches.first!.location(in: self) }
}

@main struct SceneOverlayTests {
  static func color(_ image: UIImage, _ x: Int, _ y: Int) -> [Int] {
    var p = [UInt8](repeating: 0, count: 4)
    let c = CGContext(data: &p, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!, i = image.cgImage!, s = image.scale
    c.draw(i, in: CGRect(x: -CGFloat(x) * s, y: CGFloat(y) * s + 1 - CGFloat(i.height), width: CGFloat(i.width), height: CGFloat(i.height)))
    return p.map(Int.init)
  }
  static func near(_ a: [Int], _ b: [Int]) -> Bool { zip(a, b).allSatisfy { abs($0 - $1) < 4 } }

  @MainActor static func main() {
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 100)), view = SCNView(frame: window.bounds)
    let controller = UIViewController(); controller.view = view; window.rootViewController = controller; window.makeKeyAndVisible()
    view.scene = SCNScene(); view.backgroundColor = .blue
    let hud = Hud(size: view.bounds.size), button = Button(color: .red, size: CGSize(width: 20, height: 20)); hud.backgroundColor = .green
    button.position = CGPoint(x: 30, y: 80); button.isUserInteractionEnabled = true; hud.addChild(button)
    let half = SKSpriteNode(color: .white, size: CGSize(width: 20, height: 20)); half.alpha = 0.5; half.position = CGPoint(x: 150, y: 20); hud.addChild(half)
    view.overlaySKScene = hud
    check(view.overlaySKScene === hud && hud.view == nil, "the scene is kept, and has no view of its own")
    check(view.subviews.isEmpty, "it adds no views")
    var picture = view.snapshot()
    check(near(color(picture, 30, 20), [255, 0, 0, 255]), "a sprite near the top: \(color(picture, 30, 20))")
    check(near(color(picture, 150, 80), [128, 128, 255, 255]), "half see-through: \(color(picture, 150, 80))")
    check(near(color(picture, 100, 50), [0, 0, 255, 255]), "the overlay's background isn't drawn: \(color(picture, 100, 50))")
    check(hud.convertPoint(fromView: CGPoint(x: 30, y: 20)) == button.position, "points are converted: \(hud.convertPoint(fromView: CGPoint(x: 30, y: 20)))")
    for _ in 0..<20 { clock(1.0 / 60) }
    check(hud.updates > 3, "it is updated for each frame: \(hud.updates)")
    let shown = UIGraphicsImageRenderer(bounds: window.bounds).image { window.layer.render(in: $0.cgContext) }
    check(near(color(shown, 30, 20), [255, 0, 0, 255]) && near(color(shown, 100, 50), [0, 0, 255, 255]), "on the screen: \(color(shown, 30, 20)) \(color(shown, 100, 50))")
    button.run(.moveTo(x: 60, duration: 0.05)); for _ in 0..<20 { clock(1.0 / 60) }; picture = view.snapshot()
    check(near(color(picture, 60, 20), [255, 0, 0, 255]) && near(color(picture, 30, 20), [0, 0, 255, 255]), "actions run")

    let overlay = _SKOverlay(hud, over: view), size = view.bounds.size, before = overlay.look(size)
    check(before != nil && before == overlay.look(size), "the same picture is known to be the same")
    button.color = .yellow; check(overlay.look(size) != before, "another color isn't")
    let sparks = SKEmitterNode(); hud.addChild(sparks); check(overlay.look(size) == nil, "particles always move"); sparks.removeFromParent()

    let render = SCNRenderer(device: nil); render.scene = SCNScene(); render.overlaySKScene = Hud(size: CGSize(width: 40, height: 40))
    let dot = SKSpriteNode(color: .red, size: CGSize(width: 10, height: 10)); dot.position = CGPoint(x: 5, y: 35); render.overlaySKScene!.addChild(dot)
    let made = render.snapshot(atTime: 0, with: CGSize(width: 40, height: 40), antialiasingMode: .none)
    check(near(color(made, 5, 5), [255, 0, 0, 255]) && color(made, 30, 30)[0] < 4, "a renderer's snapshot: \(color(made, 5, 5)) \(color(made, 30, 30))")

    // Light is mixed as on Apple's simulator, where the numbers come from.
    let mixed = SKScene(size: CGSize(width: 50, height: 10)); render.scene.background.contents = UIColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1); render.overlaySKScene = mixed
    for (i, c) in [UIColor.black.withAlphaComponent(0.9), .black.withAlphaComponent(0.5), .white.withAlphaComponent(0.5), .red.withAlphaComponent(0.5), UIColor(red: 0.3, green: 0.3, blue: 0.3, alpha: 1)].enumerated() {
      let n = SKSpriteNode(color: c, size: CGSize(width: 10, height: 10)); n.position = CGPoint(x: i * 10 + 5, y: 5); if i == 4 { n.blendMode = .add }; mixed.addChild(n)
    }
    let mix = render.snapshot(atTime: 0, with: CGSize(width: 50, height: 10), antialiasingMode: .none), found = (0..<5).map { color(mix, $0 * 10 + 5, 5) }
    check(zip(found, [[60, 60, 60, 255], [113, 113, 113, 255], [165, 165, 165, 255], [165, 113, 113, 255], [76, 76, 76, 255]]).allSatisfy { near($0, $1) }, "see-through colors: \(found)")
    let glass = SKSpriteNode(color: .white.withAlphaComponent(0.5), size: CGSize(width: 40, height: 40)); glass.position = CGPoint(x: 100, y: 40); hud.addChild(glass)
    view.scene!.background.contents = UIColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1); for _ in 0..<4 { clock(1.0 / 60) }
    let live = UIGraphicsImageRenderer(bounds: window.bounds).image { window.layer.render(in: $0.cgContext) }
    check(near(color(live, 100, 40), [165, 165, 165, 255]) && near(color(live, 180, 40), [127, 127, 127, 255]), "also on the screen: \(color(live, 100, 40))")
    view.overlaySKScene = nil; picture = view.snapshot()
    check(near(color(picture, 60, 20), [127, 127, 127, 255]), "and it can go again")
    finish("SceneKit overlay")
  }
}
