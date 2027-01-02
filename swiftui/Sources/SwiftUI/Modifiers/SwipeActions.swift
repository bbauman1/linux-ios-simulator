import Foundation

extension View {
    nonisolated public func swipeActions<T: View>(edge: HorizontalEdge = .trailing, allowsFullSwipe: Bool = true, @ViewBuilder content: () -> T) -> some View {
        SwipeActionsRow(content: SwipeActionsView(content: self, actions: content(), edge: edge, allowsFullSwipe: allowsFullSwipe))
    }
    /// The closure hears when the buttons come into view and when they are gone.
    nonisolated public func swipeActions(edge: HorizontalEdge = .trailing, allowsFullSwipe: Bool = true, @ViewBuilder content: () -> some View, onPresentationChanged: @escaping (Bool) -> Void) -> some View {
        SwipeActionsRow(content: SwipeActionsView(content: self, actions: content(), edge: edge, allowsFullSwipe: allowsFullSwipe, presented: onPresentationChanged))
    }
    /// Lets `swipeActions` work on the rows inside, outside of a `List`. New in iOS 27.
    nonisolated public func swipeActionsContainer() -> some View { environment(\.movesRowsAside, true) }
}
/// The buttons that a list row has on one side.
struct RowActions {
    let edge: HorizontalEdge, allowsFullSwipe: Bool, buttons: AnyView
    /// What a full swipe does.
    let performFirst: @MainActor () -> Void
    var presented: ((Bool) -> Void)?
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
    var presented: ((Bool) -> Void)?
    func makeNode(_ context: NodeContext) -> Node { SwipeActionsNode<Content, Actions>(context) }
}
final class SwipeActionsNode<Content: View, Actions: View>: Node {
    private var content: Node?, actions: Node?
    override var children: [Node] { [content, actions].compactMap { $0 } }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        let views: (any View, any View) = apart { look(view, as: SwipeActionsView<Content, Actions>.self) { ($0.pointee.content, $0.pointee.actions) } }
        content = reconcile(content, views.0, env)
        actions = reconcile(actions, views.1, env)
    }
    override func makeItems() -> [LayoutItem] {
        let view = view as! SwipeActionsView<Content, Actions>
        let row = RowActions(edge: view.edge, allowsFullSwipe: view.allowsFullSwipe, buttons: AnyView(view.actions), performFirst: { [weak self] in self?.runFirstAction() }, presented: view.presented)
        return (content?.items ?? []).wrapped { [env] base in TraitItem(base, id: base.id, env: env) { $0.swipeActions.append(row) } }
    }
    private func runFirstAction() {
        func action(_ nodes: [RenderNode]) -> (() -> Void)? {
            nodes.lazy.compactMap { $0.interaction?.isEnabled == true ? $0.interaction?.onTap ?? action($0.children) : action($0.children) }.first
        }
        let context = RenderContext(host: host, container: .zero, safeArea: .zero)
        action((actions?.items ?? []).flatMap { $0.render(in: .zero, .zero, context) })?()
    }
}

private struct MovesRowsAsideKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { fileprivate var movesRowsAside: Bool { get { self[MovesRowsAsideKey.self] } set { self[MovesRowsAsideKey.self] = newValue } } }
/// The outermost `swipeActions` of a row makes it movable, with the buttons of all of them. Rows of a list are moved by the list.
private struct SwipeActionsRow<Content: View>: View {
    let content: Content
    @Environment(\.movesRowsAside) private var movesRowsAside
    @Environment(\.isInList) private var isInList
    var body: some View {
        if movesRowsAside, !isInList {
            ChildrenReader(content.environment(\.movesRowsAside, false)) { children in ForEach(children) { LooseRow(row: $0) } }
        } else { content }
    }
}
private struct LooseRow: View {
    let row: ChildView
    @State private var swipe = RowSwipe()
    @Environment(\.layoutDirection) private var direction
    var body: some View {
        let aside = RowSwiping(swipe: $swipe, traits: row.traits, direction: direction)
        row.movedAside(aside).modifyItems { [aside] in LooseRowItem($0, id: $1, env: $2, aside: aside) }
    }
}
private final class LooseRowItem: UnaryItem {
    let aside: RowSwiping
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, aside: RowSwiping) { self.aside = aside; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        node.children = base.render(in: node.bounds, p, context.moved(by: rect.origin))
        node.contentShape = Path(node.bounds)
        if aside.shift != 0 { node.clip = Path(node.bounds) }
        let interaction = Interaction()
        interaction.swipe = (aside.moveAside(rect.width, id, context.host), { [aside] side in MainActor.assumeIsolated { aside.canMove(side) } })
        node.interaction = interaction
        return [node]
    }
}
/// Moves a row aside with the finger, to show the buttons beside it.
@MainActor struct RowSwiping {
    let swipe: Binding<RowSwipe>, traits: ItemTraits, direction: LayoutDirection
    var hasActions: Bool { !actions(.leading).isEmpty || !actions(.trailing).isEmpty }
    /// How far the content has moved, to the right.
    var shift: CGFloat { let swipe = swipe.wrappedValue; return swipe.shown == 0 ? 0 : edge(1) == swipe.edge ? swipe.shown : -swipe.shown }
    func canMove(_ side: CGFloat) -> Bool { !actions(edge(side)).isEmpty || swipe.wrappedValue.shown > 0 }
    func finish() { swipe.wrappedValue.start = 0; close() }
    /// The buttons on one side. A row that can be deleted has a button for it, unless it brings its own.
    func actions(_ edge: HorizontalEdge) -> [RowActions] {
        let own = traits.swipeActions.filter { $0.edge == edge }
        guard own.isEmpty, edge == .trailing, let delete = traits.delete else { return own }
        return [RowActions(edge: edge, allowsFullSwipe: true, buttons: AnyView(Button("Delete", role: .destructive, action: delete)), performFirst: delete)]
    }
    /// On iOS 18 a full swipe stops at the buttons in right-to-left layouts.
    private var takesFullSwipes: Bool { direction == .leftToRight }
    private func edge(_ side: CGFloat) -> HorizontalEdge { (side > 0) == (direction == .leftToRight) ? .leading : .trailing }
    private func close() { withAnimation(.smooth(duration: 0.3)) { swipe.wrappedValue.shown = 0 } }
    /// Shows the buttons for a tap, as the red sign of a row in edit mode does. Another tap closes them.
    func open(_ id: Int, _ host: ViewHost?) {
        let isOpen = swipe.wrappedValue.shown > 0
        host?.closeRow()
        guard !isOpen else { return finish() }
        host?.openRow = (id, finish)
        // One button is this wide. Wider ones are measured once they are there.
        let width = swipe.wrappedValue.natural > 0 ? swipe.wrappedValue.natural : 74
        withAnimation(.smooth(duration: 0.3)) { swipe.wrappedValue = RowSwipe(edge: .trailing, shown: width, start: width, natural: width) }
    }
    func moveAside(_ width: CGFloat, _ id: Int, _ host: ViewHost) -> DragHandler {
        func side() -> CGFloat { edge(1) == swipe.wrappedValue.edge ? 1 : -1 }
        return DragHandler(minimumDistance: 10, changed: { drag, _ in
            if host.openRow?.node != id { host.closeRow(); swipe.wrappedValue.start = 0; host.openRow = (id, close) }
            let place = (swipe.wrappedValue.start == 0 ? 0 : swipe.wrappedValue.start * side()) + drag.location.x - drag.start.x, edge = edge(place), own = actions(edge)
            if swipe.wrappedValue.start == 0 { swipe.wrappedValue.edge = own.isEmpty ? swipe.wrappedValue.edge : edge }
            guard swipe.wrappedValue.edge == edge, !own.isEmpty else { swipe.wrappedValue.shown = 0; return }
            // Past its buttons, a row that takes no full swipe follows more slowly.
            let limit = swipe.wrappedValue.natural > 0 ? swipe.wrappedValue.natural : width, isFree = own[0].allowsFullSwipe && takesFullSwipes
            swipe.wrappedValue.shown = min(isFree || abs(place) <= limit ? abs(place) : limit + (abs(place) - limit) * 0.25, width)
        }, ended: { drag, _ in
            let own = actions(swipe.wrappedValue.edge), speed = drag.velocity.width * side()
            if let first = own.first, first.allowsFullSwipe, takesFullSwipes, swipe.wrappedValue.shown > max(width * 0.5, swipe.wrappedValue.natural + 20) {
                host.openRow = nil
                withAnimation { first.performFirst(); swipe.wrappedValue.shown = 0 }
                swipe.wrappedValue.start = 0
            } else if swipe.wrappedValue.shown + speed * 0.1 > swipe.wrappedValue.natural / 2, swipe.wrappedValue.shown > 0 {
                withAnimation(.smooth(duration: 0.3)) { swipe.wrappedValue.shown = swipe.wrappedValue.natural }
                swipe.wrappedValue.start = swipe.wrappedValue.natural
            } else { host.closeRow(); swipe.wrappedValue.start = 0 }
        }, cancelled: { host.closeRow(); swipe.wrappedValue.start = 0 })
    }
}
extension View {
    fileprivate func strip(_ aside: RowSwiping, _ swipe: RowSwipe) -> some View {
        overlay(alignment: swipe.edge == .leading ? .leading : .trailing) {
            if swipe.shown > 0 {
                RowActionStrip(actions: aside.actions(swipe.edge), width: swipe.shown, measured: { width in
                    let isResting = swipe.start > 0 && swipe.shown == swipe.natural
                    aside.swipe.wrappedValue.natural = width
                    if isResting, width != swipe.natural { (aside.swipe.wrappedValue.shown, aside.swipe.wrappedValue.start) = (width, width) }
                }, close: aside.finish)
            }
        }
    }
    @ViewBuilder fileprivate func tellsActions(_ actions: [RowActions], _ shown: HorizontalEdge?) -> some View {
        if actions.contains(where: { $0.presented != nil }) {
            onChange(of: shown) { old, new in for one in actions where (one.edge == old) != (one.edge == new) { one.presented?(one.edge == new) } }
        } else { self }
    }
    func movedAside(_ aside: RowSwiping) -> some View {
        let swipe = aside.swipe.wrappedValue
        return offset(x: swipe.edge == .leading ? swipe.shown : -swipe.shown).strip(aside, swipe).tellsActions(aside.traits.swipeActions, swipe.shown > 0 ? swipe.edge : nil)
    }
}
