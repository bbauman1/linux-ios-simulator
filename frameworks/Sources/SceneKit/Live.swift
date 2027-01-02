import AVFoundation
import Metal
import SpriteKit
import UIKit

/// What a material shows that changes by itself: a SpriteKit scene, or what a player plays.
final class Live {
  private let overlay: _SKOverlay, player: AVPlayer?, film: SKVideoNode?
  private var last: TimeInterval?, look: Int?, drawn: Texture?, plain: Bool

  init?(_ contents: Any?, plain: Bool) {
    self.plain = plain
    if let s = contents as? SKScene { (player, film) = (nil, nil); overlay = anyThread { _SKOverlay(s, over: nil) }; return }
    guard let p = contents as? AVPlayer else { return nil }
    let (f, o) = anyThread { let f = SKVideoNode(avPlayer: p), s = SKScene(size: CGSize(width: 1, height: 1)); s.backgroundColor = .black; f.anchorPoint = .zero; s.addChild(f); return (f, _SKOverlay(s, over: nil)) }
    (player, film, overlay) = (p, f, o)
  }
  var moving: Bool { player.map { $0.rate != 0 || drawn == nil } ?? anyThread { !overlay.scene.isPaused || drawn == nil } }
  var texture: Texture? { anyThread { step() } }

  @MainActor private func step() -> Texture? {
    let now = CACurrentMediaTime(); guard last != now || drawn == nil else { return drawn }
    let scene = overlay.scene; if let film { let size = film.size; if size.width > 0, scene.size != size { scene.size = size } }
    let most = max(scene.size.width, scene.size.height); guard most >= 1 else { return drawn }
    let size = CGSize(width: max(1, scene.size.width.rounded()), height: max(1, scene.size.height.rounded())), scale = min(1, 2048 / most)
    overlay.frame(now, last.map { min(max(now - $0, 0), 0.1) } ?? 0, size); last = now
    let seen = film == nil ? overlay.look(size) : nil; if let seen, seen == look, let drawn { return drawn }; look = seen
    let f = UIGraphicsImageRendererFormat(); f.scale = scale; f.opaque = false
    let picture = UIGraphicsImageRenderer(size: size, format: f).image { c in let c = c.cgContext
      // SceneKit shows a SpriteKit scene upside down, as SpriteKit counts from below. Apps turn theirs around for it. A player's picture stands upright.
      if film == nil { c.translateBy(x: 0, y: size.height); c.scaleBy(x: 1, y: -1) }
      c.setFillColor(scene.backgroundColor.cgColor); c.fill([CGRect(origin: .zero, size: size)]); overlay.paint(c, size)
    }
    if let image = picture.cgImage, let t = Texture(image, plain: plain) { drawn = t }; return drawn
  }
}
