import Foundation

extension View {
    nonisolated public func swipeActions<T: View>(edge: HorizontalEdge = .trailing, allowsFullSwipe: Bool = true, @ViewBuilder content: () -> T) -> some View {
        SwipeActionsView(content: self, actions: content(), edge: edge, allowsFullSwipe: allowsFullSwipe)
    }
}
/// The buttons that a list row has on one side.
struct RowActions {
    let edge: HorizontalEdge, allowsFullSwipe: Bool, buttons: AnyView
    /// What a full swipe does.
    let performFirst: @MainActor () -> Void
}
/// How far a row has moved aside, and for which buttons.
struct RowSwipe: Equatable {
    var edge = HorizontalEdge.trailing, shown: CGFloat = 0
    /// Where the row was when the finger came down.
    var start: CGFloat = 0
    /// The width of the buttons when they are fully visible.
    var natural: CGFloat = 0
}
private struct SwipeButtonStyle: PrimitiveButtonStyle {
    let close: () -> Void
    func makeBody(configuration: Configuration) -> some View { SwipeButton(configuration: configuration, close: close) }
}
private struct SwipeButton: View {
    let configuration: PrimitiveButtonStyleConfiguration, close: () -> Void
    @Environment(\.tint) private var tint
    var body: some View {
        configuration.label.labelStyle(.iconOnly).imageScale(.large).foregroundStyle(Color.white).lineLimit(2).multilineTextAlignment(.center)
            .padding(.horizontal, 12).frame(minWidth: 74, maxWidth: .infinity, maxHeight: .infinity)
            .background { Rectangle().fill(configuration.role == .destructive ? AnyShapeStyle(Color.red) : tint ?? AnyShapeStyle(Color(red: 0.557, green: 0.557, blue: 0.576))) }
            .modifyItems { [configuration, close] base, id, env in
                let interaction = Interaction()
                interaction.isEnabled = env.isEnabled
                interaction.isSwipeButton = true
                interaction.onTap = { withAnimation { configuration.trigger(); close() } }
                return EffectItem(base, id: id, env: env) {
                    $0.interaction = interaction
                    $0.accessibility = AccessibilityProperties(element: .combineChildren, role: "button", isDisabled: !env.isEnabled)
                }
            }
    }
}
/// The buttons beside a row that has moved aside. The first one is at the edge of the list.
struct RowActionStrip: View {
    let actions: [RowActions], width: CGFloat, measured: (CGFloat) -> Void, close: () -> Void
    private func buttons(_ children: [ChildView]) -> some View {
        HStack(spacing: 0) { ForEach(actions.first?.edge == .leading ? children : children.reversed()) { $0 } }
    }
    private var all: some View { ForEach(Array(actions.indices), id: \.self) { actions[$0].buttons } }
    var body: some View {
        ChildrenReader(all) { buttons($0) }.frame(width: max(width, 0)).clipped()
            .background { ChildrenReader(all) { buttons($0) }.fixedSize(horizontal: true, vertical: false).onGeometryChange(for: CGFloat.self, of: \.size.width, action: measured).hidden().allowsHitTesting(false) }
            .buttonStyle(SwipeButtonStyle(close: close))
            .environment(\.tint, nil)
    }
}
struct SwipeActionsView<Content: View, Actions: View>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, actions: Actions, edge: HorizontalEdge, allowsFullSwipe: Bool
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
        let view = view as! SwipeActionsView<Content, Actions>
        let row = RowActions(edge: view.edge, allowsFullSwipe: view.allowsFullSwipe, buttons: AnyView(view.actions)) { [weak self] in self?.runFirstAction() }
        return (content?.items ?? []).map { base in TraitItem(base, id: base.id, env: env) { $0.swipeActions.append(row) } }
    }
    private func runFirstAction() {
        func action(_ nodes: [RenderNode]) -> (() -> Void)? {
            nodes.lazy.compactMap { $0.interaction?.isEnabled == true ? $0.interaction?.onTap ?? action($0.children) : action($0.children) }.first
        }
        let context = RenderContext(host: host, container: .zero, safeArea: .zero)
        action((actions?.items ?? []).flatMap { $0.render(in: .zero, .zero, context) })?()
    }
}
