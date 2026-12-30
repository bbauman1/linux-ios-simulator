// Pointer effects and shapes, which are enums in Swift. Nothing shows a pointer on an iPhone.
public enum UIPointerEffect {
  case automatic(UITargetedPreview), highlight(UITargetedPreview), lift(UITargetedPreview)
  case hover(UITargetedPreview, preferredTintMode: TintMode = .overlay, prefersShadow: Bool = false, prefersScaledContent: Bool = true)
  public typealias TintMode = UIPointerEffectTintMode
  public var preview: UITargetedPreview {
    switch self { case .automatic(let p), .highlight(let p), .lift(let p), .hover(let p, _, _, _): p }
  }
  @MainActor fileprivate var object: _UIPointerEffect {
    switch self {
    case .automatic(let p): return _UIPointerEffect(preview: p)
    case .highlight(let p): return _UIPointerHighlightEffect(preview: p)
    case .lift(let p): return _UIPointerLiftEffect(preview: p)
    case .hover(let p, let tint, let shadow, let scaled):
      let e = _UIPointerHoverEffect(preview: p)
      e.preferredTintMode = tint; e.prefersShadow = shadow; e.prefersScaledContent = scaled
      return e
    }
  }
}
public enum UIPointerShape {
  case path(UIBezierPath), roundedRect(CGRect, radius: CGFloat = UIPointerShape.defaultCornerRadius), verticalBeam(length: CGFloat), horizontalBeam(length: CGFloat)
  public static let defaultCornerRadius: CGFloat = 8
  @MainActor fileprivate var object: _UIPointerShape {
    switch self {
    case .path(let p): _UIPointerShape(path: p)
    case .roundedRect(let r, let radius): _UIPointerShape(roundedRect: r, cornerRadius: radius)
    case .verticalBeam(let n): _UIPointerShape.beam(withPreferredLength: n, axis: .vertical)
    case .horizontalBeam(let n): _UIPointerShape.beam(withPreferredLength: n, axis: .horizontal)
    }
  }
}
extension UIPointerStyle {
  @MainActor public convenience init(effect: UIPointerEffect, shape: UIPointerShape? = nil) { self.init(__effect: effect.object, shape: shape?.object) }
  @MainActor public convenience init(shape: UIPointerShape, constrainedAxes axes: UIAxis = []) { self.init(__shape: shape.object, constrainedAxes: axes) }
}
