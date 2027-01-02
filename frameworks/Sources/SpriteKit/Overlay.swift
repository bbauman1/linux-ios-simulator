import CoreGraphics
import UIKit

/// Touches go to the topmost node that wants them, or to the scene, and stay with it.
@MainActor final class TouchRoutes {
  private let scene: () -> SKScene?
  /// It keeps the touches, which otherwise may come as another object the next time.
  private var holders: [UITouch: SKNode] = [:]
  init(_ scene: @escaping () -> SKScene?) { self.scene = scene }

  private func holder(_ touch: UITouch, _ view: UIView) -> SKNode? {
    guard let scene = scene() else { return nil }
    let place = scene.convertPoint(fromView: touch.location(in: view))
    return scene.nodes(at: place).first { $0.isUserInteractionEnabled } ?? (scene.isUserInteractionEnabled ? scene : nil)
  }
  private func deliver(_ touches: Set<UITouch>, ends: Bool = false, _ body: (SKNode, Set<UITouch>) -> Void) {
    var groups: [(SKNode, Set<UITouch>)] = []
    for touch in touches {
      guard let node = holders[touch] else { continue }
      if let i = groups.firstIndex(where: { $0.0 === node }) { groups[i].1.insert(touch) } else { groups.append((node, [touch])) }
      if ends { holders[touch] = nil }
    }
    for (node, touches) in groups { body(node, touches) }
  }
  /// A node that doesn't handle a touch passes it on to the view, which must not give it back: then this is false.
  private var delivering = false
  private func once(_ body: () -> Void) -> Bool { if delivering { return false }; delivering = true; body(); delivering = false; return true }
  func began(_ touches: Set<UITouch>, _ event: UIEvent?, _ view: UIView) -> Bool {
    once { for touch in touches { holders[touch] = holder(touch, view) }; deliver(touches) { $0.touchesBegan($1, with: event) } }
  }
  func holds(_ touches: Set<UITouch>) -> Bool { touches.contains { holders[$0] != nil } }
  func moved(_ touches: Set<UITouch>, _ event: UIEvent?) -> Bool { once { deliver(touches) { $0.touchesMoved($1, with: event) } } }
  func ended(_ touches: Set<UITouch>, _ event: UIEvent?) -> Bool { once { deliver(touches, ends: true) { $0.touchesEnded($1, with: event) } } }
  func cancelled(_ touches: Set<UITouch>, _ event: UIEvent?) -> Bool { once { deliver(touches, ends: true) { $0.touchesCancelled($1, with: event) } } }
}

/// A scene that lies over something else, as SceneKit's `overlaySKScene` does. Its background isn't drawn.
@MainActor public final class _SKOverlay {
  public let scene: SKScene
  /// While one draws. Plain colors then never add up, also not with `.add`, as measured.
  static var painting = false
  private lazy var touching = TouchRoutes { [scene] in scene }
  public init(_ scene: SKScene, over view: UIView?) { self.scene = scene; scene.view?.presentScene(nil); scene.over = view }
  public func leave() { scene.over = nil }

  /// One frame of what moves in it
  public func frame(_ now: TimeInterval, _ seconds: Double, _ size: CGSize) {
    if scene.scaleMode == .resizeFill, size.width > 0, size.height > 0, scene.size != size { scene.size = size }
    scene.frame(now, seconds)
  }
  public func paint(_ context: CGContext, _ size: CGSize) {
    let t = scene.toView(size)
    context.saveGState(); Self.painting = true; defer { Self.painting = false }
    if scene.scaleMode == .aspectFit, scene.camera == nil { context.clip(to: scene.frame.applying(t)) }
    Painter.paint(scene, context, t, scene.alpha, itself: false)
    context.restoreGState()
  }
  /// A number that stays the same while the picture does. Nil if that can't be told, as with particles.
  public func look(_ size: CGSize) -> Int? {
    var all = Hasher(), known = true
    all.combine(size.width); all.combine(size.height); all.combine(scene.alpha); all.combine(scene.scaleMode)
    func number(_ t: CGAffineTransform) { for v in [t.a, t.b, t.c, t.d, t.tx, t.ty] { all.combine(v) } }
    func object(_ o: AnyObject?) { all.combine(o.map(ObjectIdentifier.init)) }
    number(scene.toView(size))
    func walk(_ node: SKNode) {
      guard known, !node.isHidden else { return all.combine(0) }
      number(node.transform); all.combine(node.alpha); all.combine(node.zPosition); all.combine(node.children.count)
      switch node {
      case let n as SKSpriteNode:
        if n.warpGeometry != nil || n.shader != nil { known = false }
        object(n.texture); all.combine(n.color); all.combine(n.colorBlendFactor); all.combine(n.blendMode)
        for v in [n.size.width, n.size.height, n.anchorPoint.x, n.anchorPoint.y, n.centerRect.minX, n.centerRect.minY, n.centerRect.width, n.centerRect.height] { all.combine(v) }
      case let n as SKLabelNode:
        all.combine(n.text); all.combine(n.attributedText); all.combine(n.fontName); all.combine(n.fontColor); all.combine(n.color); all.combine(n.blendMode); all.combine(n.numberOfLines)
        for v in [n.fontSize, n.preferredMaxLayoutWidth, n.colorBlendFactor, CGFloat(n.horizontalAlignmentMode.rawValue), CGFloat(n.verticalAlignmentMode.rawValue), CGFloat(n.lineBreakMode.rawValue)] { all.combine(v) }
      case let n as SKShapeNode:
        if n.fillShader != nil || n.strokeShader != nil { known = false }
        object(n.path); object(n.fillTexture); object(n.strokeTexture); all.combine(n.fillColor); all.combine(n.strokeColor); all.combine(n.blendMode)
        let box = n.path?.boundingBox ?? .zero
        for v in [n.lineWidth, n.glowWidth, n.miterLimit, CGFloat(n.lineCap.rawValue), CGFloat(n.lineJoin.rawValue), box.minX, box.minY, box.width, box.height] { all.combine(v) }
      case let n as SKCropNode: if let mask = n.maskNode { walk(mask) }
      case let n as SKEffectNode: if n.shouldEnableEffects { known = false }
      case is SKEmitterNode, is SKTileMapNode: known = false
      default: break
      }
      for child in node.children { walk(child) }
    }
    for child in scene.children { walk(child) }
    return known ? all.finalize() : nil
  }

  /// These are false if the view should take the touches itself.
  public func began(_ touches: Set<UITouch>, _ event: UIEvent?, _ view: UIView) -> Bool { touching.began(touches, event, view) && touching.holds(touches) }
  public func moved(_ touches: Set<UITouch>, _ event: UIEvent?) -> Bool { touching.holds(touches) && touching.moved(touches, event) }
  public func ended(_ touches: Set<UITouch>, _ event: UIEvent?) -> Bool { touching.holds(touches) && touching.ended(touches, event) }
  public func cancelled(_ touches: Set<UITouch>, _ event: UIEvent?) -> Bool { touching.holds(touches) && touching.cancelled(touches, event) }
}
