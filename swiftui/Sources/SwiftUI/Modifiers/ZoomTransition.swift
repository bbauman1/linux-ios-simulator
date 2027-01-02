import Foundation

public protocol NavigationTransition {
    @MainActor var _source: _TransitionSource? { get }
    /// Apple's requirement. An app's own wrapper hands it on to the transition inside, and so becomes that transition.
    func _outputs(for inputs: _NavigationTransitionInputs) -> _NavigationTransitionOutputs
}
public struct _NavigationTransitionInputs { init() {} }
public struct _NavigationTransitionOutputs { let source: @MainActor () -> _TransitionSource? }
extension NavigationTransition {
    @MainActor public var _source: _TransitionSource? { _outputs(for: .init()).source() }
    public func _outputs(for inputs: _NavigationTransitionInputs) -> _NavigationTransitionOutputs {
        nonisolated(unsafe) let transition = self
        return .init { transition._source }
    }
}
public struct _TransitionSource { let key: MatchKey }
public struct AutomaticNavigationTransition: NavigationTransition, Sendable { public init() {}; public var _source: _TransitionSource? { nil } }
/// Drawn as the usual push.
public struct CrossFadeNavigationTransition: NavigationTransition, Sendable { public init() {}; public var _source: _TransitionSource? { nil } }
public struct ZoomNavigationTransition: NavigationTransition, Sendable {
    let id: UncheckedID, namespace: Namespace.ID
    public var _source: _TransitionSource? { _TransitionSource(key: MatchKey(id: id.value, namespace: namespace)) }
}
/// Any transition, chosen while the app runs.
public struct AnyNavigationTransition: NavigationTransition {
    let source: @MainActor () -> _TransitionSource?
    public init(_ transition: some NavigationTransition) { nonisolated(unsafe) let transition = transition; source = { transition._source } }
    public var _source: _TransitionSource? { source() }
}
extension NavigationTransition where Self == AutomaticNavigationTransition { public static var automatic: Self { .init() } }
extension NavigationTransition where Self == CrossFadeNavigationTransition { public static var crossFade: Self { .init() } }
extension NavigationTransition where Self == ZoomNavigationTransition {
    /// The screen grows out of the view with this `matchedTransitionSource`, and goes back into it.
    public static func zoom<ID: Hashable>(sourceID: ID, in namespace: Namespace.ID) -> Self { Self(id: UncheckedID(value: AnyHashable(sourceID)), namespace: namespace) }
}
struct UncheckedID: @unchecked Sendable { let value: AnyHashable }
/// Where a screen says which view it grows out of. Filled while the screen is placed.
@MainActor final class ZoomBox { var key: MatchKey?; nonisolated init() {} }

/// Only the shape is followed. The background and the shadow that the view gets on its way aren't drawn.
public protocol MatchedTransitionSourceConfiguration { var _radius: CGFloat { get } }
public struct EmptyMatchedTransitionSourceConfiguration: MatchedTransitionSourceConfiguration {
    /// The corners of the screen while it is small.
    public var _radius: CGFloat = 0
}
extension MatchedTransitionSourceConfiguration {
    public func clipShape(_ shape: RoundedRectangle) -> some MatchedTransitionSourceConfiguration { EmptyMatchedTransitionSourceConfiguration(_radius: shape.cornerSize.width) }
    public func background(_ style: Color) -> some MatchedTransitionSourceConfiguration { self }
    public func shadow(color: Color = Color(.sRGBLinear, white: 0, opacity: 0.33), radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) -> some MatchedTransitionSourceConfiguration { self }
}
extension View {
    nonisolated public func navigationTransition<T: NavigationTransition>(_ transition: T) -> some View {
        modifyItems { ZoomKeyItem($0, id: $1, env: $2, key: transition._source?.key) }
    }
    nonisolated public func matchedTransitionSource<ID: Hashable>(id: ID, in namespace: Namespace.ID) -> some View { zoomSource(id, namespace, 0) }
    nonisolated public func matchedTransitionSource<ID: Hashable>(id: ID, in namespace: Namespace.ID, configuration: (EmptyMatchedTransitionSourceConfiguration) -> some MatchedTransitionSourceConfiguration) -> some View {
        zoomSource(id, namespace, configuration(EmptyMatchedTransitionSourceConfiguration())._radius)
    }
    private func zoomSource<ID: Hashable>(_ id: ID, _ namespace: Namespace.ID, _ radius: CGFloat) -> some View {
        let key = MatchKey(id: id, namespace: namespace)
        return modifyItems { ZoomSourceItem($0, id: $1, env: $2, key: key, radius: radius) }
    }
    /// Lets a screen or a cover replace its transition by a zoom. Belongs outside the transition.
    func zoomsFromSource() -> some View { modifyItems { ZoomScreenItem($0, id: $1, env: $2) } }
    /// Keeps the screen under a zooming one in its place.
    func coversInPlace() -> some View { modifyItems { ZoomStackItem($0, id: $1, env: $2) } }
}
private final class ZoomKeyItem: UnaryItem {
    let key: MatchKey?
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, key: MatchKey?) { self.key = key; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        if let key { context.zoom?.key = key }
        return super.render(in: rect, p, context)
    }
}
private final class ZoomSourceItem: UnaryItem {
    let key: MatchKey, radius: CGFloat
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, key: MatchKey, radius: CGFloat) { (self.key, self.radius) = (key, radius); super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        context.host.zoomSources[key] = (rect.offsetBy(dx: context.origin.x, dy: context.origin.y), radius)
        return super.render(in: rect, p, context)
    }
}
private final class ZoomScreenItem: UnaryItem {
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var inner = context
        let box = ZoomBox()
        inner.zoom = box
        var nodes = super.render(in: rect, p, inner)
        if nodes.count == 1, let key = box.key, let source = context.host.zoomSources[key] {
            let shift = CGPoint(x: -context.origin.x - nodes[0].frame.minX, y: -context.origin.y - nodes[0].frame.minY)
            let parts = [TransitionPart.zoom(from: source.place.offsetBy(dx: shift.x, dy: shift.y), full: context.container.offsetBy(dx: shift.x, dy: shift.y), cornerRadius: source.radius)]
            nodes[0].transition = NodeTransition(insertion: parts, removal: parts)
            context.zoom?.key = key
        }
        return nodes
    }
}
private final class ZoomStackItem: UnaryItem {
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var inner = context
        let box = ZoomBox()
        inner.zoom = box
        var nodes = super.render(in: rect, p, inner)
        func hold(_ node: inout RenderNode, _ depth: Int) {
            if node.covered != nil { node.covered = [.dim(0.1)]; return }
            if depth > 0 { for i in node.children.indices { hold(&node.children[i], depth - 1) } }
        }
        if box.key != nil { for i in nodes.indices { hold(&nodes[i], 6) } }
        return nodes
    }
}
extension Animator {
    /// Shows the window that the node fills in a smaller place, down to `start`. It is scaled to the width of that.
    static func zoom(_ node: inout RenderNode, from start: CGRect, full: CGRect, cornerRadius: CGFloat, _ away: Double) {
        func mix(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * away }
        let place = CGRect(x: mix(full.minX, start.minX), y: mix(full.minY, start.minY), width: max(mix(full.width, start.width), 1), height: max(mix(full.height, start.height), 1))
        let scale = max(place.width / max(full.width, 1), 0.001), shown = CGRect(x: full.minX, y: full.minY, width: full.width, height: min(place.height / scale, full.height))
        // In between, the corners are those of the screen.
        let radius = min(mix(40, cornerRadius) / scale, shown.width / 2, shown.height / 2)
        node.clip = RoundedRectangle(cornerRadius: max(radius, 0)).path(in: shown)
        node.transforms.append(.scale(x: scale, y: scale, anchor: .topLeading))
        node.frame.origin.x += place.minX - full.minX * scale
        node.frame.origin.y += place.minY - full.minY * scale
        node.opacity *= min(max((1 - away) * 4, 0), 1)
    }
}
