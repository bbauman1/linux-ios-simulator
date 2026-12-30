import CoreGraphics
import UIKit

extension SKNode {
  public enum _Outline { case bounds, body, texture(Float) }
  /// The shape around a node in the scene's coordinates, for GameplayKit's obstacles. Hollows of pictures and bodies are filled.
  public func _outline(_ kind: _Outline) -> [CGPoint] {
    let above = parent?.worldTransform ?? .identity
    switch kind {
    case .bounds:
      let r = frame; return [(r.minX, r.minY), (r.maxX, r.minY), (r.maxX, r.maxY), (r.minX, r.maxY)].map { CGPoint(x: $0.0, y: $0.1).applying(above) }
    case .body:
      guard let physicsBody else { return [] }
      // Bodies already have the node's scale.
      let place = CGAffineTransform(translationX: position.x, y: position.y).rotated(by: zRotation).concatenating(above)
      return convexHull(physicsBody.shapes.flatMap { shape -> [CGPoint] in
        switch shape {
        case .circle(let c, let r): (0..<16).map { let a = CGFloat($0) * .pi / 8; return CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a)) }
        case .polygon(let p): p
        case .edge(let a, let b): [a, b]
        }
      }).map { $0.applying(place) }
    case .texture(let accuracy):
      guard let sprite = self as? SKSpriteNode, let texture = sprite.texture else { return [] }
      let whole = CGSize(width: sprite.size.width / (xScale == 0 ? 1 : abs(xScale)), height: sprite.size.height / (yScale == 0 ? 1 : abs(yScale)))
      let points = texture.alpha.pieces(whole).flatMap { $0 }, most = max(4, Int(4 + 28 * min(max(accuracy, 0), 1)))
      return thinned(convexHull(points), to: most).map { CGPoint(x: $0.x + (0.5 - sprite.anchorPoint.x) * whole.width, y: $0.y + (0.5 - sprite.anchorPoint.y) * whole.height).applying(worldTransform) }
    }
  }
}
