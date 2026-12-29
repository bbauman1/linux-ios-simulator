import Foundation

extension View {
    /// A full swipe runs the first action. The buttons that a partial swipe reveals are not drawn.
    public func swipeActions<T: View>(edge: HorizontalEdge = .trailing, allowsFullSwipe: Bool = true, @ViewBuilder content: () -> T) -> some View {
        SwipeActionsView(content: self, actions: content(), isActive: edge == .trailing && allowsFullSwipe)
    }
}
struct SwipeActionsView<Content: View, Actions: View>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, actions: Actions, isActive: Bool
    func makeNode(_ context: NodeContext) -> Node { SwipeActionsNode<Content, Actions>(context) }
}
final class SwipeActionsNode<Content: View, Actions: View>: Node {
    private var content: Node?, actions: Node?
    override var children: [Node] { [content, actions].compactMap { $0 } }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        let view = view as! SwipeActionsView<Content, Actions>
        content = reconcile(content, view.content, env)
        actions = reconcile(actions, view.actions, env)
    }
    override func makeItems() -> [LayoutItem] {
        guard (view as! SwipeActionsView<Content, Actions>).isActive else { return content?.items ?? [] }
        return (content?.items ?? []).map { base in
            TraitItem(base, id: base.id, env: env) { $0.delete = { [weak self] in self?.runFirstAction() } }
        }
    }
    private func runFirstAction() {
        func action(_ nodes: [RenderNode]) -> (() -> Void)? {
            nodes.lazy.compactMap { $0.interaction?.isEnabled == true ? $0.interaction?.onTap ?? action($0.children) : action($0.children) }.first
        }
        let context = RenderContext(host: host, container: .zero, safeArea: .zero)
        action((actions?.items ?? []).flatMap { $0.render(in: .zero, .zero, context) })?()
    }
}
