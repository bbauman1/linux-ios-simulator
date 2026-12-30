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
}
public struct PlaceholderContentView<Value>: View {
    let view: AnyView
    public var body: some View { view }
}
@_spi(Host) public final class CustomTransition: Hashable, @unchecked Sendable {
    let body: @MainActor (AnyView, TransitionPhase) -> AnyView
    init(_ body: @escaping @MainActor (AnyView, TransitionPhase) -> AnyView) { self.body = body }
    public static func == (a: CustomTransition, b: CustomTransition) -> Bool { a === b }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
/// A view as it is, and as a transition shows it when it is gone. What differs is what moves.
@_spi(Host) public final class TransitionBlend: Hashable, @unchecked Sendable {
    let identity: RenderNode, active: RenderNode
    init(identity: RenderNode, active: RenderNode) { (self.identity, self.active) = (identity, active) }
    public static func == (a: TransitionBlend, b: TransitionBlend) -> Bool { a === b }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
extension AnyTransition {
    public static func modifier<E: ViewModifier>(active: E, identity: E) -> AnyTransition {
        nonisolated(unsafe) let (active, identity) = (active, identity)
        return custom { AnyView($0.modifier($1.isIdentity ? identity : active)) }
    }
    public init<T: Transition>(_ transition: T) {
        if let known = transition as? any KnownTransition { self = known.erased; return }
        nonisolated(unsafe) let transition = transition
        self = .custom { AnyView(transition.body(content: PlaceholderContentView(view: $0), phase: $1)) }
    }
    private static func custom(_ body: @escaping @MainActor (AnyView, TransitionPhase) -> AnyView) -> AnyTransition {
        let part = TransitionPart.custom(CustomTransition(body))
        return parts(insertion: [part], removal: [part])
    }
}
public struct BlurReplaceTransition: Transition {
    public struct Configuration: Equatable, Sendable {
        let isUp: Bool
        public static let downUp = Self(isUp: false), upUp = Self(isUp: true)
    }
    public var configuration: Configuration
    nonisolated public init(configuration: Configuration) { self.configuration = configuration }
    public func body(content: Content, phase: TransitionPhase) -> some View {
        content.opacity(phase.isIdentity ? 1 : 0).blur(radius: phase.isIdentity ? 0 : 8).scaleEffect(phase.isIdentity ? 1 : 0.95)
    }
}
extension Transition where Self == BlurReplaceTransition {
    nonisolated public static func blurReplace(_ configuration: BlurReplaceTransition.Configuration = .downUp) -> Self { .init(configuration: configuration) }
    nonisolated public static var blurReplace: Self { .init(configuration: .downUp) }
}
extension View {
    nonisolated public func transition<T: Transition>(_ transition: T) -> some View { self.transition(AnyTransition(transition)) }
}
extension NodeTransition {
    func customs(_ parts: [TransitionPart]) -> [CustomTransition] { parts.compactMap { if case .custom(let c) = $0 { c } else { nil } } }
    var hasCustom: Bool { !customs(insertion + removal).isEmpty }
}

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
        return [CustomTransitionItem(identity, id: host.itemID(id, 0), env: env, transition: transition, insertion: phases[.willAppear]?.singleItem(), removal: phases[.didDisappear]?.singleItem())]
    }
}
private final class CustomTransitionItem: UnaryItem {
    private let transition: NodeTransition, insertion: LayoutItem?, removal: LayoutItem?, isRTL: Bool
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, transition: NodeTransition, insertion: LayoutItem?, removal: LayoutItem?) {
        (self.transition, self.insertion, self.removal) = (transition, insertion, removal)
        isRTL = env.layoutDirection == .rightToLeft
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
        func parts(_ parts: [TransitionPart], _ item: LayoutItem?) -> [TransitionPart] {
            let plain = parts.filter { if case .custom = $0 { false } else { true } }.mirrored(isRTL)
            return plain + (item.map { [.blend(TransitionBlend(identity: node, active: draw($0)))] } ?? [])
        }
        node.transition = NodeTransition(insertion: parts(transition.insertion, insertion), removal: parts(transition.removal, removal), animation: transition.animation)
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
