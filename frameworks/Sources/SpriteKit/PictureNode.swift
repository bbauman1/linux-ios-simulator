import CoreGraphics
import UIKit

/// A node that shows pictures which another framework makes, such as SceneKit's for `SK3DNode`.
@preconcurrency @MainActor open class SKSimPictureNode: SKNode {
  /// Around the node's place, as large as this and moved by the anchor point
  open var _area: CGSize { .zero }
  open var _anchor: CGPoint { CGPoint(x: 0.5, y: 0.5) }
  /// What to show now, at about this many pixels for each point
  open func _picture(_ sharpness: CGFloat) -> CGImage? { nil }
  /// Called once a frame while the scene runs
  open func _pass(_ seconds: Double) {}
  override func advance(_ time: Double) { _pass(time) }
  override var contentBounds: CGRect { let s = _area; return s.width > 0 && s.height > 0 ? CGRect(x: -_anchor.x * s.width, y: -_anchor.y * s.height, width: s.width, height: s.height) : .null }
  override func draw(_ context: CGContext, alpha: CGFloat) {
    let box = contentBounds, m = context.ctm
    guard !box.isNull, box.intersects(context.boundingBoxOfClipPath), let image = _picture(max(hypot(m.a, m.b), hypot(m.c, m.d))) else { return }
    context.setBlendMode(.normal); context.setAlpha(alpha); context.interpolationQuality = .default; context.draw(image, in: box)
  }
}
