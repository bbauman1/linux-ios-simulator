@_spi(Host) import SwiftUI
import UIKit
// The order of SwiftUI content and UIKit views. Content that comes after a UIKit view is drawn in a layer of its own above it.

/// A UIKit view's place in the SwiftUI tree
struct EmbeddedPlace {
    let id: String, frame: CGRect, opacity: Double
    /// What the SwiftUI views around it leave visible, and the outline if that isn't a rectangle
    var visible: CGRect, outline: Path?
    /// How far bars and cutouts reach over it
    var covered: EdgeInsets?
    /// How far bars that veil what scrolls under them reach over it
    var veiled: VeiledEdges?
    /// The masks of the SwiftUI views around it, in the coordinates of the whole tree
    var masks: [RenderNode] = []
    /// The shadows of the SwiftUI views around it, the outermost first, and where each can be seen
    var shadows: [(effect: ShadowEffect, within: CGRect)] = []
    /// Whether the SwiftUI views around it let touches through to it
    var takesTouches = true
    /// Where scales and turns around it take all of the above, as `RenderNode.projection` gives it
    var moved: [Double]?
}
private extension CGRect {
    /// The box around where the matrix takes it
    func applying(box m: [Double]) -> CGRect {
        guard !isNull, !isInfinite else { return self }
        let p = [origin, CGPoint(x: maxX, y: minY), CGPoint(x: minX, y: maxY), CGPoint(x: maxX, y: maxY)].map { $0.applying(m) }
        let x = p.map(\.x), y = p.map(\.y)
        return CGRect(x: x.min()!, y: y.min()!, width: x.max()! - x.min()!, height: y.max()! - y.min()!)
    }
}
private extension UIView {
    /// Puts it at a place that is then moved, scaled or turned.
    func place(_ area: CGRect, _ moved: [Double]?) {
        guard let m = moved else {
            if !CATransform3DIsIdentity(layer.transform) { layer.transform = CATransform3DIdentity }
            if frame != area { _simPlace(self, area) }
            return
        }
        let c = CGPoint(x: area.midX, y: area.midY), to = c.applying(m), before = safeAreaInsets
        // Around its own middle
        var n = multiply(multiply([1, 0, 0, 0, 1, 0, Double(c.x), Double(c.y), 1], m), [1, 0, 0, 0, 1, 0, -Double(to.x), -Double(to.y), 1])
        if n[8] != 0 { n = n.map { $0 / n[8] } }
        var t = CATransform3DIdentity
        (t.m11, t.m12, t.m14) = (n[0], n[1], n[2]); (t.m21, t.m22, t.m24) = (n[3], n[4], n[5]); (t.m41, t.m42) = (n[6], n[7])
        if bounds.size != area.size { bounds.size = area.size }
        if center != to { center = to }
        if !CATransform3DEqualToTransform(layer.transform, t) { layer.transform = t }
        if safeAreaInsets != before { _simSafeAreaChanged(self) }
    }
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

    /// Tells whether a mask has to be drawn again
    fileprivate var look: String {
        "(\(frame)\(opacity)\(content)\(transforms)\(blurRadius)\(colors.map { "\($0)" } ?? "")\(clip.map { "\($0)" } ?? "")" + children.map(\.look).joined() + "|" + (mask ?? []).map(\.look).joined() + ")"
    }
    func places(of ids: Set<String>) -> [EmbeddedPlace] {
        var found: [EmbeddedPlace] = []
        func visit(_ node: RenderNode, _ origin: CGPoint, _ opacity: Double, _ visible: CGRect, _ outline: Path?, _ shadows: [(effect: ShadowEffect, within: CGRect)], _ masks: [RenderNode], _ covered: EdgeInsets?, _ veiled: VeiledEdges?, _ takesTouches: Bool, _ moved: [Double]?) {
            let frame = node.frame.offsetBy(dx: origin.x, dy: origin.y), opacity = opacity * node.opacity
            let covered = node.coveredEdges ?? covered, veiled = node.veiledEdges ?? veiled, takesTouches = takesTouches && node.allowsHitTesting
            var visible = visible, outline = outline, shadows = shadows, masks = masks, moved = moved
            // What is around it is kept in the coordinates inside.
            if let m = node.projection(at: frame), let back = inverse(of: m) {
                moved = moved.map { multiply(m, $0) } ?? m
                visible = visible.applying(box: back)
                outline = back[2] == 0 && back[5] == 0 ? outline?.applying(CGAffineTransform(a: back[0] / back[8], b: back[1] / back[8], c: back[3] / back[8], d: back[4] / back[8], tx: back[6] / back[8], ty: back[7] / back[8])) : nil
                shadows = shadows.map { ($0.effect, $0.within.applying(box: back)) }
                if !masks.isEmpty { masks = masks.map { var around = RenderNode.group(id: $0.id, frame: CGRect(x: 0, y: 0, width: $0.frame.maxX, height: $0.frame.maxY), [$0]); around.transforms = [.matrix(back)]; return around } }
            }
            if let mask = node.mask { masks.append(.group(id: node.id, frame: frame, mask)) }
            if let shadow = node.shadow { shadows.append((shadow, visible)) }
            if let clip = node.clip {
                let box = clip.boundingRect.offsetBy(dx: frame.minX, dy: frame.minY)
                visible = visible.intersection(box)
                if clip != Path(clip.boundingRect) { outline = clip.offsetBy(dx: frame.minX, dy: frame.minY) }
            }
            if let id = node.accessibility?.identifier, ids.contains(id) { found.append(EmbeddedPlace(id: id, frame: frame, opacity: opacity, visible: visible, outline: outline, covered: covered, veiled: veiled, masks: masks, shadows: shadows, takesTouches: takesTouches, moved: moved)) }
            for child in node.children { visit(child, frame.origin, opacity, visible, outline, shadows, masks, covered, veiled, takesTouches, moved) }
        }
        visit(self, .zero, 1, .infinite, nil, [], [], nil, nil, true, nil)
        // An outline around all of a view cuts nothing off, such as the one of a whole screen.
        for i in found.indices { if let outline = found[i].outline, outline.holds(found[i].frame) { found[i].outline = nil } }
        return found
    }
}
private extension Path {
    func holds(_ r: CGRect) -> Bool {
        let corners = [r.origin, CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.minX, y: r.maxY), CGPoint(x: r.maxX, y: r.maxY)]
        return boundingRect.contains(r) && corners.allSatisfy { contains($0) } && Path(r).subtracting(self).isEmpty
    }
}
/// Holds a UIKit view, and cuts off what the SwiftUI views around it don't show.
@MainActor final class PlaceView: UIView, _SIMActing {
    let inner: UIView
    weak var host: HostView?
    /// Scrolls the SwiftUI views around when a drag begins on the view inside.
    private let pan = UIPanGestureRecognizer()
    init(_ v: UIView) {
        inner = v; super.init(frame: .zero); addSubview(v)
        _simUseAction(self)
        pan.maximumNumberOfTouches = 1
        pan.addTarget(self, action: Selector("simActed"))
        addGestureRecognizer(pan)
    }
    func _acted() { host?.dragged(pan) }
    override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { g !== pan || host?.takesDrag(pan) == true }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
    var isRaised = false { didSet { if isRaised { traitOverrides.userInterfaceLevel = .elevated } else { traitOverrides.remove(UITraitUserInterfaceLevel.self) } } }
    /// SwiftUI's bars count for the view inside, which UIKit doesn't know of.
    private var covered: UIEdgeInsets?
    private var veiled = UIEdgeInsets.zero
    /// Without bars, a view that is still sliding in from outside of the screen has at most the screen's own edges.
    override var safeAreaInsets: UIEdgeInsets {
        if let covered { return covered }
        let own = super.safeAreaInsets, most = window?.safeAreaInsets ?? .zero
        return UIEdgeInsets(top: min(own.top, most.top), left: min(own.left, most.left), bottom: min(own.bottom, most.bottom), right: min(own.right, most.right))
    }
    /// What the view inside was last told. It changes with the place, which UIKit doesn't look at when only a superview moves.
    private var told: UIEdgeInsets?
    func move(to p: EmbeddedPlace) {
        // Without the part that is cut off, which `safeAreaInsets` of the view inside puts back.
        let shown = p.visible.intersection(p.frame), cuts = shown != p.frame && !p.visible.contains(p.frame)
        let area = !cuts ? p.frame : shown.isNull ? CGRect(origin: p.frame.origin, size: .zero) : shown
        let reach = p.covered.map { e in
            let end = traitCollection.layoutDirection == .rightToLeft
            return UIEdgeInsets(top: max(0, e.top - (area.minY - p.frame.minY)), left: max(0, (end ? e.trailing : e.leading) - (area.minX - p.frame.minX)),
                                bottom: max(0, e.bottom - (p.frame.maxY - area.maxY)), right: max(0, (end ? e.leading : e.trailing) - (p.frame.maxX - area.maxX)))
        }
        place(area, p.moved); (shownArea, moved) = (area, p.moved)
        if isUserInteractionEnabled != p.takesTouches { isUserInteractionEnabled = p.takesTouches }
        covered = reach
        let insets = safeAreaInsets
        if insets != told { told = insets; _simSafeAreaChanged(self) }
        let inside = p.frame.offsetBy(dx: -area.minX, dy: -area.minY)
        if inner.superview !== self { addSubview(inner) }
        if inner.frame != inside { _simPlace(inner, inside) }
        // Cut off at the top or the bottom, the edges of this view aren't those of the page.
        let veils = p.veiled.map { UIEdgeInsets(top: max(0, $0.top - (area.minY - p.frame.minY)), left: $0.ownTop, bottom: max(0, $0.bottom - (p.frame.maxY - area.maxY)), right: 0) } ?? .zero
        if veils != veiled { veiled = veils; _simVeilBars(self, top: veils.top, bottom: veils.bottom, own: veils.left) }
        // The view may have an alpha of its own.
        if inner.alpha != fadedAlpha { ownAlpha = inner.alpha }
        fadedAlpha = ownAlpha * p.opacity
        if inner.alpha != fadedAlpha { inner.alpha = fadedAlpha }
        fadedAlpha = inner.alpha
        clipsToBounds = cuts
        if !p.masks.isEmpty, !area.isEmpty { fade(p, area) } else if let o = p.outline, !area.isEmpty {
            shownMask = nil
            let mask = layer.mask as? CAShapeLayer ?? CAShapeLayer()
            mask.path = o.offsetBy(dx: -area.minX, dy: -area.minY).cgPath
            if layer.mask !== mask { layer.mask = mask }
        } else if layer.mask != nil { layer.mask = nil; shownMask = nil }
        cast(p.shadows, cuts || p.outline != nil ? p : nil)
    }
    /// Its place without what moves it
    private var shownArea = CGRect.zero, moved: [Double]?
    private var ownAlpha: CGFloat = 1, fadedAlpha: CGFloat = 1
    private var shownMask: String?
    /// Draws the masks, one inside the other, as a picture that says how much of the view shows.
    private func fade(_ p: EmbeddedPlace, _ area: CGRect) {
        var tree = p.masks[0]
        for var mask in p.masks.dropFirst() {
            var both = RenderNode.group(id: mask.id, frame: tree.frame, [tree])
            both.children[0].frame.origin = .zero
            mask.frame.origin.x -= tree.frame.minX; mask.frame.origin.y -= tree.frame.minY
            both.mask = [mask]
            tree = both
        }
        if let o = p.outline {
            var cut = RenderNode.group(id: tree.id, frame: CGRect(x: 0, y: 0, width: area.maxX, height: area.maxY), [tree])
            cut.clip = o
            tree = cut
        }
        let look = "\(area)" + tree.look
        guard shownMask != look else { return }
        shownMask = look
        let format = UIGraphicsImageRendererFormat()
        format.scale = window?.screen.scale ?? UIScreen.main.scale; format.opaque = false
        let picture = UIGraphicsImageRenderer(size: area.size, format: format).image { context in
            context.cgContext.translateBy(x: -area.minX, y: -area.minY)
            Shared.drawing(isDark: false).draw(tree, in: OpaquePointer(context.cgContext._simLive))
        }
        let mask = CALayer()
        mask.frame = CGRect(origin: .zero, size: area.size); mask.contents = picture.cgImage; mask.contentsScale = format.scale
        layer.mask = mask
    }
    /// The shadows of a view that something cuts off, below it. HostView adds them.
    private(set) var shadowViews: [UIView] = []
    /// Whether the view hides everything behind it
    private var covers: Bool {
        let l = inner.layer
        if l.isOpaque && String(describing: type(of: l)) == "CAMetalLayer" || (inner.backgroundColor?.cgColor.alpha ?? 0) >= 1 { return true }
        // A picture without gaps, such as a video's frame, that fills the view
        #if SIM_OBJC_RUNTIME
        // A cast to a Core Graphics type takes any object when these are Objective-C's, as with Apple's own.
        guard let c = l.contents, CFGetTypeID(c as AnyObject) == CGImage.typeID else { return false }
        let i = c as! CGImage
        #else
        guard let i = l.contents as? CGImage else { return false }
        #endif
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
        let wanted = cut != nil && covers && !shownArea.isEmpty ? shadows : []
        if cut != nil, !shadows.isEmpty, !covers { if waits == nil { waits = 0; wait() } } else { waits = nil }
        while shadowViews.count > wanted.count { shadowViews.removeLast().removeFromSuperview() }
        while shadowViews.count < wanted.count { let v = UIView(frame: .zero); v.isUserInteractionEnabled = false; v.isOpaque = false; v.clipsToBounds = true; v.addSubview(UIView(frame: .zero)); shadowViews.append(v) }
        for (v, s) in zip(shadowViews, wanted) {
            let frame = shownArea, reach = s.effect.radius * 3, area = frame.insetBy(dx: -reach, dy: -reach).offsetBy(dx: s.effect.offset.width, dy: s.effect.offset.height).union(frame).intersection(s.within)
            v.isHidden = area.isNull || area.isEmpty; guard !v.isHidden else { continue }
            v.place(area, moved)
            let l = v.subviews[0].layer
            l.shadowPath = ((cut?.outline).map { $0.intersection(Path(frame)) } ?? Path(frame)).offsetBy(dx: -area.minX, dy: -area.minY).cgPath
            show(s.effect, cut?.opacity ?? 1, on: l)
        }
    }
    /// A video's first frame comes a moment after the view. Its shadow comes with it.
    var shows: (() -> Void)?
    private var waits: Int?
    private func wait() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            guard let self, let n = waits else { return }
            if covers { waits = nil; shows?() } else if n < 50 { waits = n + 1; wait() }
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
    let glass = KeptGlass()
    override init(frame: CGRect) { super.init(frame: frame); isUserInteractionEnabled = false; isOpaque = false; contentMode = .redraw }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
    override func draw(_ rect: CGRect) {
        guard let tree, let context = UIGraphicsGetCurrentContext() else { return }
        context.translateBy(x: -frame.minX, y: -frame.minY)
        Shared.drawing(isDark: isDark).draw(tree, in: OpaquePointer(context._simLive), keeping: glass)
    }
}
