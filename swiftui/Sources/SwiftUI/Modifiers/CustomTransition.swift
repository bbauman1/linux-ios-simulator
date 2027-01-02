import Foundation

public enum TransitionPhase: Hashable, Sendable {
    case willAppear, identity, didDisappear
    public var isIdentity: Bool { self == .identity }
    /// -1 before it appears, 0 in place, 1 after it is gone.
    public var value: Double { switch self { case .willAppear: -1; case .identity: 0; case .didDisappear: 1 } }
}
/// A transition written by an app.
@MainActor @preconcurrency
public protocol Transition {
    associatedtype Body: View
    typealias Content = PlaceholderContentView<Self>
    @ViewBuilder @MainActor @preconcurrency func body(content: Content, phase: TransitionPhase) -> Body
    static var properties: TransitionProperties { get }
}
extension Transition { public static var properties: TransitionProperties { .init() } }
/// What a transition says about itself. Nothing reads it here, because motion is never reduced.
public struct TransitionProperties: Sendable {
    public var hasMotion: Bool
    public init(hasMotion: Bool = true) { self.hasMotion = hasMotion }
}
public struct PlaceholderContentView<Value>: View {
    let view: AnyView
    public var body: some View { view }
}
@_spi(Host) public final class CustomTransition: Hashable, @unchecked Sendable {
    let body: @MainActor (AnyView, TransitionPhase) -> AnyView
    /// The body a part of the way, 0 in place and 1 gone, if it has animatable data of its own.
    let onTheWay: (@MainActor (AnyView, Double) -> AnyView)?
    /// What it makes of the animation of the change
    let change: ((Animation?) -> Animation?)?
    init(_ body: @escaping @MainActor (AnyView, TransitionPhase) -> AnyView, onTheWay: (@MainActor (AnyView, Double) -> AnyView)? = nil, change: ((Animation?) -> Animation?)? = nil) { (self.body, self.onTheWay, self.change) = (body, onTheWay, change) }
    public static func == (a: CustomTransition, b: CustomTransition) -> Bool { a === b }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
/// A view as it is, and as a transition shows it when it is gone. What differs is what moves.
@_spi(Host) public final class TransitionBlend: Hashable, @unchecked Sendable {
    let identity: RenderNode, active: RenderNode
    /// Runs the transition's body again for a part of the way, where that says more than the two ends.
    let onTheWay: TransitionOnTheWay?
    let change: ((Animation?) -> Animation?)?
    init(identity: RenderNode, active: RenderNode, onTheWay: TransitionOnTheWay? = nil, change: ((Animation?) -> Animation?)? = nil) { (self.identity, self.active, self.onTheWay, self.change) = (identity, active, onTheWay, change) }
    public static func == (a: TransitionBlend, b: TransitionBlend) -> Bool { a === b }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
/// Shows content as it was laid out, inside a transition's body at some point of the way. The view itself may be gone already.
@MainActor final class TransitionOnTheWay {
    typealias Draw = @MainActor (LayoutItem) -> RenderNode
    private weak var host: ViewHost?
    private let content: LayoutItem, env: EnvironmentValues, body: @MainActor (AnyView, Double) -> AnyView, draw: Draw
    private var root: Node?
    init(_ host: ViewHost, _ content: LayoutItem, _ env: EnvironmentValues, _ body: @escaping @MainActor (AnyView, Double) -> AnyView, _ draw: @escaping Draw) {
        (self.host, self.content, self.env, self.body, self.draw) = (host, content, env, body, draw)
    }
    func node(at part: Double) -> RenderNode? {
        guard let host else { return nil }
        let root = root ?? Node(NodeContext(host: host, parent: nil))
        self.root = root
        child = root.reconcile(child, body(AnyView(LaidOutView(item: content)), part), env)
        return child?.singleItem().map(draw)
    }
    private var child: Node?
    deinit {
        nonisolated(unsafe) let (child, root, host) = (child, root, host)
        onMain { if host != nil { child?.unmount() }; _ = root }
    }
}
private struct LaidOutView: View, PrimitiveView {
    typealias Body = Never
    let item: LayoutItem
    func makeNode(_ context: NodeContext) -> Node { LaidOutNode(context) }
}
private final class LaidOutNode: Node {
    override func makeItems() -> [LayoutItem] { (view as? LaidOutView).map { [$0.item] } ?? [] }
}
extension AnyTransition {
    public static func modifier<E: ViewModifier>(active: E, identity: E) -> AnyTransition {
        nonisolated(unsafe) let (active, identity) = (active, identity)
        nonisolated(unsafe) let way = moving(identity, to: active), change = (active as? any MovingInside)?.change
        return custom({ AnyView($0.modifier($1.isIdentity ? identity : active)) }, onTheWay: way.map { way in { AnyView($0.modifier(way($1))) } }, change: change)
    }
    public init<T: Transition>(_ transition: T) {
        if let known = transition as? any KnownTransition { self = known.erased; return }
        nonisolated(unsafe) let transition = transition
        self = .custom { AnyView(transition.body(content: PlaceholderContentView(view: $0), phase: $1)) }
    }
    private static func custom(_ body: @escaping @MainActor (AnyView, TransitionPhase) -> AnyView, onTheWay: (@MainActor (AnyView, Double) -> AnyView)? = nil, change: ((Animation?) -> Animation?)? = nil) -> AnyTransition {
        let part = TransitionPart.custom(CustomTransition(body, onTheWay: onTheWay, change: change))
        return parts(insertion: [part], removal: [part])
    }
}
extension View {
    nonisolated public func transition<T: Transition>(_ transition: T) -> some View { self.transition(AnyTransition(transition)) }
}
extension NodeTransition {
    func customs(_ parts: [TransitionPart]) -> [CustomTransition] { parts.compactMap { if case .custom(let c) = $0 { c } else { nil } } }
    var hasCustom: Bool { !customs(insertion + removal).isEmpty }
}

/// Views that can be several. Each of them gets the transition, and the stack around them still lays them out one by one.
protocol MaybeSeveralViews {}
extension Group: MaybeSeveralViews {}
extension ForEach: MaybeSeveralViews {}
struct CustomTransitionView<Content: View>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, transition: NodeTransition
    func makeNode(_ context: NodeContext) -> Node { CustomTransitionNode<Content>(context) }
}
/// Holds the content once, and around it the transition's body in each phase it needs.
private final class CustomTransitionNode<Content: View>: Node {
    private let slot = SharedSlot()
    private var phases: [TransitionPhase: Node] = [:]
    private var transition = NodeTransition.standard
    override var children: [Node] { [slot.source].compactMap { $0 } + phases.values }

    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        let view = view as! CustomTransitionView<Content>
        transition = view.transition
        slot.source = reconcile(slot.source, view.content, env)
        let insertion = transition.customs(transition.insertion), removal = transition.customs(transition.removal)
        func show(_ customs: [CustomTransition], _ phase: TransitionPhase) {
            guard !customs.isEmpty else { phases.removeValue(forKey: phase)?.unmount(); return }
            phases[phase] = reconcile(phases[phase], customs.reduce(AnyView(SharedView(slot: slot))) { $1.body($0, phase) }, env)
        }
        show(insertion + removal.filter { !insertion.contains($0) }, .identity)
        // The other effects have to be there too, or the two versions would not match.
        func phase(_ phase: TransitionPhase, _ active: [CustomTransition]) {
            guard !active.isEmpty else { show([], phase); return }
            let all = insertion + removal.filter { !insertion.contains($0) }
            phases[phase] = reconcile(phases[phase], all.reduce(AnyView(SharedView(slot: slot))) { $1.body($0, active.contains($1) ? phase : .identity) }, env)
        }
        phase(.willAppear, insertion)
        phase(.didDisappear, removal)
    }
    override func makeItems() -> [LayoutItem] {
        // The items built around the content do not notice by themselves that it changed.
        for user in slot.users { user.node?.invalidateLayout() }
        guard let identity = phases[.identity]?.singleItem() else { return [] }
        return [CustomTransitionItem(identity, id: host.itemID(id, 0), env: env, transition: transition, content: slot.source?.singleItem(), insertion: phases[.willAppear]?.singleItem(), removal: phases[.didDisappear]?.singleItem())]
    }
}
private final class CustomTransitionItem: UnaryItem {
    private let transition: NodeTransition, content: LayoutItem?, insertion: LayoutItem?, removal: LayoutItem?, isRTL: Bool, around: EnvironmentValues
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, transition: NodeTransition, content: LayoutItem?, insertion: LayoutItem?, removal: LayoutItem?) {
        (self.transition, self.content, self.insertion, self.removal) = (transition, content, insertion, removal)
        isRTL = env.layoutDirection == .rightToLeft
        around = env
        super.init(base, id: id, env: env)
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let inner = context.moved(by: rect.origin)
        func draw(_ item: LayoutItem) -> RenderNode {
            var node = RenderNode(id: id, frame: rect)
            node.children = item.render(in: CGRect(origin: .zero, size: rect.size), p, inner)
            return node
        }
        var node = draw(base)
        let all = transition.customs(transition.insertion), removals = transition.customs(transition.removal)
        let customs = all + removals.filter { !all.contains($0) }
        func onTheWay(_ active: [CustomTransition], _ phase: TransitionPhase) -> TransitionOnTheWay? {
            guard let content, active.contains(where: { $0.onTheWay != nil }) else { return nil }
            return TransitionOnTheWay(context.host, content, around, { view, part in
                customs.reduce(view) { view, custom in
                    guard active.contains(custom) else { return custom.body(view, .identity) }
                    return custom.onTheWay?(view, part) ?? custom.body(view, phase)
                }
            }, draw)
        }
        func change(_ customs: [CustomTransition]) -> ((Animation?) -> Animation?)? {
            let all = customs.compactMap(\.change)
            return all.isEmpty ? nil : { animation in all.reduce(animation) { $1($0) } }
        }
        func parts(_ parts: [TransitionPart], _ item: LayoutItem?, _ phase: TransitionPhase) -> [TransitionPart] {
            let plain = parts.filter { if case .custom = $0 { false } else { true } }.mirrored(isRTL)
            return plain + (item.map { [.blend(TransitionBlend(identity: node, active: draw($0), onTheWay: onTheWay(transition.customs(parts), phase), change: change(transition.customs(parts))))] } ?? [])
        }
        node.transition = NodeTransition(insertion: parts(transition.insertion, insertion, .willAppear), removal: parts(transition.removal, removal, .didDisappear), animation: transition.animation, removalAnimation: transition.removalAnimation)
        return [node]
    }
}
@MainActor private final class SharedSlot {
    struct User { weak var node: Node? }
    var source: Node?, users: [User] = []
}
/// Stands for content that another node owns.
private struct SharedView: View, PrimitiveView {
    typealias Body = Never
    let slot: SharedSlot
    func makeNode(_ context: NodeContext) -> Node { SharedNode(context) }
}
private final class SharedNode: Node {
    override func update(_ view: any View, _ env: EnvironmentValues) {
        if self.view == nil { (view as! SharedView).slot.users.append(.init(node: self)) }
        super.update(view, env)
    }
    override func willUnmount() { (view as? SharedView)?.slot.users.removeAll { $0.node == nil || $0.node === self } }
    override func makeItems() -> [LayoutItem] { ((view as? SharedView)?.slot.source?.singleItem()).map { [$0] } ?? [] }
}
