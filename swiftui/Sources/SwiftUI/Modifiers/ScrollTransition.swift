import Foundation

/// Where a view is while it comes into a scroll view or leaves it.
public enum ScrollTransitionPhase: Hashable, Sendable {
    case topLeading, identity, bottomTrailing
    public var isIdentity: Bool { self == .identity }
    public var value: Double { self == .identity ? 0 : self == .topLeading ? -1 : 1 }
}
public struct ScrollTransitionConfiguration: Sendable {
    enum Kind { case animated(Animation), interactive(UnitCurve), identity }
    var kind: Kind, limit = Threshold.visible
    public struct Threshold: Sendable {
        enum Kind { case visible(Double), centered }
        let kind: Kind
        /// How much of the way from this one to `other`.
        var other: Kind?, part = 0.0
        /// How much closer to the middle, in points, the ends of the scroll view count.
        var closer = 0.0
        public func inset(by distance: Double) -> Self { var copy = self; copy.closer += distance; return copy }
        init(_ kind: Kind) { self.kind = kind }
        public static let visible = Self(.visible(1)), hidden = Self(.visible(0)), centered = Self(.centered)
        public static func visible(_ amount: Double) -> Self { Self(.visible(amount)) }
        public func interpolated(towards other: Self, amount: Double) -> Self { var copy = self; (copy.other, copy.part) = (other.kind, amount); return copy }
    }
    public static let animated = animated(), interactive = interactive(), identity = Self(kind: .identity)
    public static func animated(_ animation: Animation = .default) -> Self { Self(kind: .animated(animation)) }
    public static func interactive(timingCurve: UnitCurve = .easeInOut) -> Self { Self(kind: .interactive(timingCurve)) }
    public func animation(_ animation: Animation) -> Self { var copy = self; if case .animated = kind { copy.kind = .animated(animation) }; return copy }
    public func threshold(_ threshold: Threshold) -> Self { var copy = self; copy.limit = threshold; return copy }

    /// How far the view is on its way out: 0 past the threshold and 1 when it is just out of sight.
    func distance(from low: CGFloat, _ length: CGFloat, in start: CGFloat, _ room: CGFloat) -> (Double, ScrollTransitionPhase) {
        let start = start + limit.closer, room = max(room - 2 * limit.closer, 0)
        let middle = low + length / 2 - start - room / 2, phase: ScrollTransitionPhase = middle < 0 ? .topLeading : .bottomTrailing
        let shown = min(low + length, start + room) - max(low, start), fraction = Double(min(max(shown / max(min(length, room), 1), 0), 1))
        let away = Double(min(abs(middle) / max((room + length) / 2, 1), 1))
        func value(_ kind: Threshold.Kind) -> Double {
            switch kind {
            case .centered: return away
            case .visible(let amount): return amount <= 0 ? (fraction > 0 ? 0 : 1) : 1 - min(fraction / amount, 1)
            }
        }
        let own = value(limit.kind)
        return (limit.other.map { own + (value($0) - own) * limit.part } ?? own, phase)
    }
}
private final class ScrollTransitionItem: UnaryItem {
    let first: ScrollTransitionConfiguration, last: ScrollTransitionConfiguration, axis: Axis?, env: EnvironmentValues, changes: (ScrollTransitionPhase) -> _VisualChanges
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, _ first: ScrollTransitionConfiguration, _ last: ScrollTransitionConfiguration, axis: Axis?, changes: @escaping (ScrollTransitionPhase) -> _VisualChanges) {
        (self.first, self.last, self.axis, self.env, self.changes) = (first, last, axis, env, changes)
        super.init(base, id: id, env: env)
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        func changed(_ phase: ScrollTransitionPhase) -> RenderNode {
            var copy = node
            for change in changes(phase).list { change(&copy, env) }
            return copy
        }
        var (distance, phase) = (0.0, ScrollTransitionPhase.identity)
        if let viewport = context.viewport {
            let place = rect.offsetBy(dx: context.origin.x, dy: context.origin.y), visible = viewport.visible, isVertical = axis.map { $0 == .vertical } ?? viewport.axes.contains(.vertical)
            // Which side it is on decides whose settings count.
            let isFirst = isVertical ? place.midY < visible.midY : place.midX < visible.midX, settings = isFirst ? first : last
            (distance, phase) = isVertical ? settings.distance(from: place.minY, place.height, in: visible.minY, visible.height) : settings.distance(from: place.minX, place.width, in: visible.minX, visible.width)
            switch settings.kind {
            case .identity: distance = 0
            case .interactive(let curve): distance = 1 - curve.value(at: 1 - distance)  // The curve runs while the view comes in, on both sides.
            case .animated(let animation):
                distance = distance > 0 ? 1 : 0
                node.animation = .use(animation)
                node.resetsAnimation = true
            }
        }
        if distance <= 0 { node = changed(.identity) } else if distance >= 1 { node = changed(phase) } else {
            let identity = changed(.identity), active = changed(phase)
            node = identity
            Animator.blend(&node, from: identity, to: active, distance)
        }
        node.children = base.render(in: node.bounds, p, context.moved(by: rect.origin))
        return [node]
    }
}
extension View {
    /// Changes how the view looks while it scrolls into sight and out of it.
    nonisolated public func scrollTransition(_ configuration: ScrollTransitionConfiguration = .interactive, axis: Axis? = nil, transition: @escaping @Sendable (EmptyVisualEffect, ScrollTransitionPhase) -> some VisualEffect) -> some View {
        scrollTransition(topLeading: configuration, bottomTrailing: configuration, axis: axis, transition: transition)
    }
    nonisolated public func scrollTransition(topLeading: ScrollTransitionConfiguration, bottomTrailing: ScrollTransitionConfiguration, axis: Axis? = nil, transition: @escaping @Sendable (EmptyVisualEffect, ScrollTransitionPhase) -> some VisualEffect) -> some View {
        modifyItems { ScrollTransitionItem($0, id: $1, env: $2, topLeading, bottomTrailing, axis: axis) { transition(EmptyVisualEffect(), $0)._changes } }
    }
}
