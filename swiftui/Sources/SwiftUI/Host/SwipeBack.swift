import Foundation

/// A swipe from the leading edge that takes the top screen of a navigation stack along. Only the drawing knows about it,
/// so the screens' views are not looked at while the finger moves.
@MainActor final class SwipeBack {
    /// How far the screen has gone, from 0 to 1. Nil without a swipe.
    private(set) var progress: CGFloat?
    fileprivate weak var host: ViewHost?
    private var width: CGFloat = 0, isRightToLeft = false, count = 0
    nonisolated init() {}

    private func set(_ new: CGFloat?) { progress = new; host?.layoutAgain() }
    private func part(_ distance: CGFloat) -> CGFloat { width > 0 ? distance * (isRightToLeft ? -1 : 1) / width : 0 }
    /// Lets go: the screen leaves if it is past the middle, or will be with its speed.
    func handler(_ pop: @escaping @MainActor () -> Void) -> DragHandler {
        DragHandler(minimumDistance: .infinity, changed: { [self] drag, _ in
            count += 1
            set(min(max(part(drag.location.x - drag.start.x), 0), 1))
        }, ended: { [self] drag, _ in
            if (progress ?? 0) + part(drag.velocity.width) * 0.15 > 0.5 { progress = nil; pop() } else { stay() }
        }, cancelled: { [self] in stay() })
    }
    private func stay() {
        let current = count
        withAnimation(.push(onGlass: host?.environment.usesGlass == true)) { set(0) } completion: { [self] in if count == current { set(nil) } }
    }

    /// Moves the screen that leaves, and the one that comes out from under it.
    enum Role { case top, below }
    fileprivate func apply(_ role: Role, to node: inout RenderNode, _ context: RenderContext) -> RenderNode? {
        (host, isRightToLeft) = (context.host, context.host.environment.layoutDirection == .rightToLeft)
        if role == .top { width = node.frame.width }
        guard let progress else { return nil }
        let way = node.frame.width * (isRightToLeft ? -1 : 1)
        if role == .top { node.frame.origin.x += way * progress; return nil }
        node.frame.origin.x -= way * 0.3 * (1 - progress)
        let area = context.container.offsetBy(dx: -context.origin.x, dy: -context.origin.y)
        return RenderNode(id: -node.id - (1 << 41), frame: area, content: .shape(Path(CGRect(origin: .zero, size: area.size)), .color(Color.black.opacity(0.1 * (1 - progress)).resolve(in: context.host.environment)), ShapeDrawing()))
    }
}

/// A screen that another one can cover. It then keeps its state and leaves a mark in the drawing,
/// from which the animator knows that it is behind something rather than gone.
final class ScreenItem: UnaryItem {
    let covered: [TransitionPart]?, resetsAnimation: Bool, swipe: (SwipeBack, SwipeBack.Role)?
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, covered: [TransitionPart]?, resetsAnimation: Bool, swipe: (SwipeBack, SwipeBack.Role)?) {
        (self.resetsAnimation, self.swipe) = (resetsAnimation, swipe)
        self.covered = covered?.mirrored(env.layoutDirection == .rightToLeft)
        super.init(base, id: id, env: env)
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        let shade = swipe.flatMap { $0.0.apply($0.1, to: &node, context) }
        node.covered = swipe.map { $0.0.progress != nil && $0.1 == .below } == true ? nil : covered
        node.resetsAnimation = resetsAnimation
        if node.covered == nil { node.children = base.render(in: node.bounds, p, context.moved(by: rect.origin)) }
        return [node] + (shade.map { [$0] } ?? [])
    }
}
