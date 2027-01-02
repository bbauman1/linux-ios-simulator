// The tabs that aren't chosen and the screens under the top one keep their views and state, but for `onAppear`,
// `onDisappear` and `task` they are gone until they are shown again.

/// A part of the screen that can be hidden while its views stay.
@MainActor final class VisibilityScope {
    /// Says of its contents that each belongs to the tab it is on.
    let holdsTabs: Bool
    private let parent: VisibilityScope?, host: ViewHost
    private weak var node: Node?
    private var isOn: Bool, wasOn: Bool
    /// What appears when this is shown next, and what is around the tab rather than in it.
    private var waiting: [any DrawnNode] = [], around: [any DrawnNode] = []

    init(node: Node, parent: VisibilityScope?, holdsTabs: Bool, isOn: Bool) {
        (self.node, host, self.parent, self.holdsTabs, self.isOn, wasOn) = (node, node.host, parent, holdsTabs, isOn, isOn)
    }
    var isShown: Bool { isOn && parent?.isShown != false }

    func show(_ new: Bool) {
        guard new != isOn else { return }
        isOn = new
        host.scheduleAfterLayout { [weak self] in
            guard let self else { return }
            // What comes appears before what goes disappears.
            if isOn { settle() } else { host.scheduleAfterLayout { [weak self] in self?.settle() } }
        }
    }
    private func settle() {
        guard isOn != wasOn, let node, node.isMounted else { return }
        wasOn = isOn
        if isOn {
            let nodes = waiting
            waiting = []
            for node in nodes { node.appear() }
        } else {
            func visit(_ node: Node) {
                if let node = node.asDrawn, !node.ignoresHiding, node.leave() { wait(node) }
                node.children.forEach(visit)
            }
            visit(node)
            for node in around where node.leave() { wait(node) }
        }
    }
    /// Waits for the part that is hidden, which can be one around this: the page of a navigation stack on another tab is itself shown.
    func wait(_ node: any DrawnNode) {
        if isOn, let parent, !parent.isShown { return parent.wait(node) }
        if !waiting.contains(where: { $0 === node }) { waiting.append(node) }
    }
    func surround(_ node: any DrawnNode) { if !around.contains(where: { $0 === node }) { around.append(node) } }
    func forget(_ node: any DrawnNode) { parent?.forget(node); waiting.removeAll { $0 === node }; around.removeAll { $0 === node } }
}
private struct ScopeKey: EnvironmentKey { static var defaultValue: VisibilityScope? { nil } }
extension EnvironmentValues { var visibility: VisibilityScope? { get { self[ScopeKey.self] } set { self[ScopeKey.self] = newValue } } }

private struct VisibilityView<Content: View>: View, PrimitiveView {
    enum Kind { case tabs, tab, screen(isShown: Bool) }
    typealias Body = Never
    let content: Content, kind: Kind
    func makeNode(_ context: NodeContext) -> Node { VisibilityNode<Content>(context) }
}
private final class VisibilityNode<Content: View>: Node {
    override var isExchangeable: Bool { true }
    private var child: Node?, scope: VisibilityScope?, outer: EnvironmentValues?, inner = EnvironmentValues()
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        let (content, kind): (any View, VisibilityView<Content>.Kind) = apart { look(view, as: VisibilityView<Content>.self) { ($0.pointee.content, $0.pointee.kind) } }
        if scope == nil {
            var isOn = true, holdsTabs = false
            switch kind {
            case .tabs: holdsTabs = true
            case .tab: isOn = env.visibility?.holdsTabs != true  // the tab view says which one is chosen
            case .screen(let isShown): isOn = isShown
            }
            scope = VisibilityScope(node: self, parent: env.visibility, holdsTabs: holdsTabs, isOn: isOn)
        }
        if case .screen(let isShown) = kind { scope?.show(isShown) }
        if outer?.id != env.id {
            outer = env
            inner = env
            inner.visibility = scope
        }
        child = reconcile(child, content, inner)
    }
    override var readsAllItems: Bool { true }
    override func makeItems() -> [LayoutItem] {
        guard case .tab = look(view, as: VisibilityView<Content>.self, { $0.pointee.kind }) else { return super.makeItems() }
        return super.makeItems().map { [scope, id, host, env] in TraitItem($0, id: host.itemID(id, $0.id), env: env) { $0.visibility = scope } }
    }
}
extension View {
    /// Around the pages of a tab view, each of which is a `tabVisibility()`.
    func holdsTabs() -> some View { VisibilityView(content: self, kind: .tabs) }
    nonisolated func tabVisibility() -> some View { VisibilityView(content: self, kind: .tab) }
    func appears(_ isShown: Bool) -> some View { VisibilityView(content: self, kind: .screen(isShown: isShown)) }
}
