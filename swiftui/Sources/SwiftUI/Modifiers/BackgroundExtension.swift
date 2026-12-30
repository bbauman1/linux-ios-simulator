import Foundation

/// Fills the safe area around a view that reaches it with mirrored and blurred copies of the view. Nothing of it takes part in layout or touches.
private final class BackgroundExtensionItem: UnaryItem {
    static let blur: CGFloat = 20
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let nodes = super.render(in: rect, p, context)
        let area = rect.offsetBy(dx: context.origin.x, dy: context.origin.y), all = context.container, safe = context.areaBetweenBars ?? context.safeArea
        guard rect.width > 1, rect.height > 1 else { return nodes }
        // Only edges that reach the safe area's edge are extended, and no further than the view is large.
        func room(_ isAtEdge: Bool, _ room: CGFloat, _ size: CGFloat) -> CGFloat { isAtEdge && room > 0.5 ? min(room, size) : 0 }
        let top = room(area.minY <= safe.minY + 0.5, area.minY - all.minY, rect.height), bottom = room(area.maxY >= safe.maxY - 0.5, all.maxY - area.maxY, rect.height)
        let left = room(area.minX <= safe.minX + 0.5, area.minX - all.minX, rect.width), right = room(area.maxX >= safe.maxX - 0.5, all.maxX - area.maxX, rect.width)
        guard max(top, bottom, left, right) > 0 else { return nodes }
        let outer = CGRect(x: rect.minX - left, y: rect.minY - top, width: rect.width + left + right, height: rect.height + top + bottom)
        var strips: [(Int, CGRect)] = []
        if top > 0 { strips.append((0, CGRect(x: outer.minX, y: outer.minY, width: outer.width, height: top))) }
        if bottom > 0 { strips.append((1, CGRect(x: outer.minX, y: rect.maxY, width: outer.width, height: bottom))) }
        if left > 0 { strips.append((2, CGRect(x: outer.minX, y: rect.minY, width: left, height: rect.height))) }
        if right > 0 { strips.append((3, CGRect(x: rect.maxX, y: rect.minY, width: right, height: rect.height))) }
        let around = strips.map { index, strip in
            var step = index * 9
            var blurred = RenderNode(id: -id - ((20 + index) << 48), frame: CGRect(origin: .zero, size: strip.size))
            blurred.blurRadius = Self.blur
            let near = strip.insetBy(dx: -3 * Self.blur, dy: -3 * Self.blur)
            // The view itself and its reflections, as far as the blur reads them.
            for (x, isBeside) in [(rect.minX, false), (rect.minX - rect.width, left > 0), (rect.maxX, right > 0)] where x == rect.minX || isBeside {
                for (y, isAbove) in [(rect.minY, false), (rect.minY - rect.height, top > 0), (rect.maxY, bottom > 0)] where y == rect.minY || isAbove {
                    let place = CGRect(x: x, y: y, width: rect.width, height: rect.height)
                    guard place.intersects(near) else { continue }
                    step += 1
                    var copy = RenderNode(id: -id - ((30 + step) << 48), frame: place.offsetBy(dx: -strip.minX, dy: -strip.minY))
                    copy.clip = Path(copy.bounds)
                    copy.transforms = [.scale(x: isBeside ? -1 : 1, y: isAbove ? -1 : 1, anchor: .center)]
                    copy.children = nodes.map { var inner = $0.echo(step); inner.frame = inner.frame.offsetBy(dx: -rect.minX, dy: -rect.minY); return inner }
                    blurred.children.append(copy)
                }
            }
            var node = RenderNode(id: -id - ((10 + index) << 48), frame: strip)
            node.clip = Path(node.bounds)
            node.allowsHitTesting = false
            node.children = [blurred]
            return node
        }
        return around + nodes
    }
}
extension View {
    /// Mirrors the view into the safe area around it, for a picture that goes on under bars and sidebars.
    nonisolated public func backgroundExtensionEffect() -> some View { modifyItems { BackgroundExtensionItem($0, id: $1, env: $2) } }
    nonisolated public func backgroundExtensionEffect(isEnabled: Bool) -> some View { modifyItems { isEnabled ? BackgroundExtensionItem($0, id: $1, env: $2) : $0 } }
}
