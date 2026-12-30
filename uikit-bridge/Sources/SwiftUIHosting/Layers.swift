@_spi(Host) import SwiftUI
import UIKit
// The order of SwiftUI content and UIKit views. Content that comes after a UIKit view is drawn in a layer of its own above it.

/// A UIKit view's place in the SwiftUI tree
struct EmbeddedPlace {
    let id: String, frame: CGRect, opacity: Double
    /// What the SwiftUI views around it leave visible, and the outline if that isn't a rectangle
    var visible: CGRect, outline: Path?
    /// The shadows of the SwiftUI views around it, the outermost first, and where each can be seen
    var shadows: [(effect: ShadowEffect, within: CGRect)] = []
}
extension RenderNode {
    /// Cuts the tree where UIKit views stand in it: the first part goes below the first one, the next above it, and so on.
    /// Every part keeps the groups around its content, so that clips, opacity and transforms still apply.
    func cut(at places: Set<String>) -> [RenderNode] {
        if let id = accessibility?.identifier, places.contains(id) { return [self, emptied] }
        var parts = [self]
        parts[0].children = []
        for child in children {
            let pieces = child.cut(at: places)
            parts[parts.count - 1].children.append(pieces[0])
            for p in pieces.dropFirst() { var next = emptied; next.children = [p]; parts.append(next) }
        }
        return parts
    }
    /// The same group without anything of its own to draw or to touch
    private var emptied: RenderNode { var n = self; n.children = []; n.content = .group; n.contentShape = nil; if !spreadsEffects { n.shadow = nil }; return n }
    /// Where it draws something, in the parent's coordinates. Generous, because text and shadows can reach outside.
    var drawnArea: CGRect {
        guard opacity > 0 else { return .null }
        if !transforms.isEmpty || blurRadius > 0 || glassSpacing != nil { return hasContent ? .infinite : .null }
        var area = CGRect.null
        if case .group = content {} else { area = CGRect(origin: .zero, size: frame.size).insetBy(dx: -24, dy: -24) }
        for c in children { area = area.union(c.drawnArea) }
        if let shadow, !area.isNull { let reach = shadow.radius * 3; area = area.union(area.insetBy(dx: -reach, dy: -reach).offsetBy(dx: shadow.offset.width, dy: shadow.offset.height)) }
        if let clip { area = area.intersection(clip.boundingRect) }
        return area.isNull || area.isInfinite ? area : area.offsetBy(dx: frame.minX, dy: frame.minY)
    }
    private var hasContent: Bool { if case .group = content { return children.contains { $0.opacity > 0 && $0.hasContent } }; return true }

    func places(of ids: Set<String>) -> [EmbeddedPlace] {
        var found: [EmbeddedPlace] = []
        func visit(_ node: RenderNode, _ origin: CGPoint, _ opacity: Double, _ visible: CGRect, _ outline: Path?, _ shadows: [(effect: ShadowEffect, within: CGRect)]) {
            let frame = node.frame.offsetBy(dx: origin.x, dy: origin.y), opacity = opacity * node.opacity
            var visible = visible, outline = outline, shadows = shadows
            if let shadow = node.shadow { shadows.append((shadow, visible)) }
            if let clip = node.clip {
                let box = clip.boundingRect.offsetBy(dx: frame.minX, dy: frame.minY)
                visible = visible.intersection(box)
                if clip != Path(clip.boundingRect) { outline = clip.offsetBy(dx: frame.minX, dy: frame.minY) }
            }
            if let id = node.accessibility?.identifier, ids.contains(id) { found.append(EmbeddedPlace(id: id, frame: frame, opacity: opacity, visible: visible, outline: outline, shadows: shadows)) }
            for child in node.children { visit(child, frame.origin, opacity, visible, outline, shadows) }
        }
        visit(self, .zero, 1, .infinite, nil, [])
        return found
    }
}
/// Holds a UIKit view, and cuts off what the SwiftUI views around it don't show.
@MainActor final class PlaceView: UIView {
    let inner: UIView
    init(_ v: UIView) { inner = v; super.init(frame: .zero); addSubview(v) }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
    func move(to p: EmbeddedPlace) {
        let shown = p.visible.intersection(p.frame), cuts = shown != p.frame && !p.visible.contains(p.frame)
        let area = !cuts ? p.frame : shown.isNull ? CGRect(origin: p.frame.origin, size: .zero) : shown
        if frame != area { _simPlace(self, area) }
        let inside = p.frame.offsetBy(dx: -area.minX, dy: -area.minY)
        if inner.superview !== self { addSubview(inner) }
        if inner.frame != inside { _simPlace(inner, inside) }
        if inner.alpha != p.opacity { inner.alpha = p.opacity }
        clipsToBounds = cuts
        if let o = p.outline, !area.isEmpty {
            let mask = layer.mask as? CAShapeLayer ?? CAShapeLayer()
            mask.path = o.offsetBy(dx: -area.minX, dy: -area.minY).cgPath
            if layer.mask !== mask { layer.mask = mask }
        } else if layer.mask != nil { layer.mask = nil }
        cast(p.shadows, cuts || p.outline != nil ? p : nil)
    }
    /// The shadows of a view that something cuts off, below it. HostView adds them.
    private(set) var shadowViews: [UIView] = []
    /// Whether the view hides everything behind it
    private var covers: Bool {
        let l = inner.layer
        if l.isOpaque && String(describing: type(of: l)) == "CAMetalLayer" || (inner.backgroundColor?.cgColor.alpha ?? 0) >= 1 { return true }
        // A picture without gaps, such as a video's frame, that fills the view
        guard let i = l.contents as? CGImage else { return false }
        let size = l.bounds.size
        guard String(describing: type(of: l)) == "AVPlayerLayer" || [.none, .noneSkipLast, .noneSkipFirst].contains(i.alphaInfo), size.width > 0, size.height > 0 else { return false }
        if l.contentsGravity == .resize || l.contentsGravity == .resizeAspectFill { return true }
        let k = min(size.width / CGFloat(i.width), size.height / CGFloat(i.height))
        return l.contentsGravity == .resizeAspect && size.width - CGFloat(i.width) * k < 1 && size.height - CGFloat(i.height) * k < 1
    }
    private func cast(_ shadows: [(effect: ShadowEffect, within: CGRect)], _ cut: EmbeddedPlace?) {
        // A whole view's layer knows the outline of what it shows. That one can have a single shadow.
        let own = cut == nil ? shadows.last?.effect : nil
        if own != nil || layer.shadowOpacity > 0 { show(own, 1, on: layer) }
        let wanted = cut != nil && covers && !frame.isEmpty ? shadows : []
        if cut != nil, !shadows.isEmpty, !covers { if waits == nil { waits = 0; wait() } } else { waits = nil }
        while shadowViews.count > wanted.count { shadowViews.removeLast().removeFromSuperview() }
        while shadowViews.count < wanted.count { let v = UIView(frame: .zero); v.isUserInteractionEnabled = false; v.isOpaque = false; v.clipsToBounds = true; v.addSubview(UIView(frame: .zero)); shadowViews.append(v) }
        for (v, s) in zip(shadowViews, wanted) {
            let reach = s.effect.radius * 3, area = frame.insetBy(dx: -reach, dy: -reach).offsetBy(dx: s.effect.offset.width, dy: s.effect.offset.height).union(frame).intersection(s.within)
            v.isHidden = area.isNull || area.isEmpty; guard !v.isHidden else { continue }
            if v.frame != area { _simPlace(v, area) }
            let l = v.subviews[0].layer
            l.shadowPath = ((cut?.outline).map { $0.intersection(Path(frame)) } ?? Path(frame)).offsetBy(dx: -area.minX, dy: -area.minY).cgPath
            show(s.effect, cut?.opacity ?? 1, on: l)
        }
    }
    /// A video's first frame comes a moment after the view. Its shadow comes with it.
    private var waits: Int?
    private func wait() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            guard let self, let n = waits else { return }
            if covers { waits = nil; superview?.setNeedsLayout(); superview?.setNeedsDisplay() } else if n < 50 { waits = n + 1; wait() }
        }
    }
    private func show(_ s: ShadowEffect?, _ opacity: Double, on l: CALayer) {
        guard let s else { l.shadowOpacity = 0; return }
        l.shadowColor = s.color.cgColor; l.shadowOpacity = Float(opacity); l.shadowRadius = s.radius; l.shadowOffset = s.offset
    }
    // The space around the view belongs to SwiftUI
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? { let v = super.hitTest(point, with: event); return v === self ? nil : v }
}
/// SwiftUI content above a UIKit view. HostView decides about its touches.
@MainActor final class LayerView: UIView {
    var tree: RenderNode?, isDark = false
    override init(frame: CGRect) { super.init(frame: frame); isUserInteractionEnabled = false; isOpaque = false; contentMode = .redraw }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
    override func draw(_ rect: CGRect) {
        guard let tree, let context = UIGraphicsGetCurrentContext() else { return }
        context.translateBy(x: -frame.minX, y: -frame.minY)
        Shared.drawing(isDark: isDark).draw(tree, OpaquePointer(context._simLive))
    }
}
