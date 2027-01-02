import Foundation

// What the app tells assistive apps about an element beyond its name. The accessibility tree has it, so an agent
// can find out what a view does and use actions that have no button on the screen.

extension AccessibilityElement.Action {
    init(_ name: String, _ perform: @escaping () -> Void) {
        nonisolated(unsafe) let perform = perform
        self.init(name: name, perform: { perform() })
    }
}
extension View {
    nonisolated private func spoken(_ change: @escaping (inout AccessibilityProperties, EnvironmentValues) -> Void) -> some View {
        modifyItems { base, id, env in EffectItem(base, id: id, env: env) { node in var new = AccessibilityProperties(); change(&new, env); node.accessibility = new } }
    }

    // MARK: Actions

    /// `default` is what activating does instead of a tap.
    nonisolated public func accessibilityAction(_ kind: AccessibilityActionKind = .default, _ handler: @escaping () -> Void) -> some View {
        spoken { new, env in let name = kind.label?.resolve(in: env).string ?? kind.name; new.actions = { [.init(name, handler)] } }
    }
    nonisolated public func accessibilityAction(named name: Text, _ handler: @escaping () -> Void) -> some View { accessibilityAction(.init(named: name), handler) }
    nonisolated public func accessibilityAction(named name: LocalizedStringKey, _ handler: @escaping () -> Void) -> some View { accessibilityAction(named: Text(name), handler) }
    @_disfavoredOverload nonisolated public func accessibilityAction<S: StringProtocol>(named name: S, _ handler: @escaping () -> Void) -> some View { accessibilityAction(named: Text(name), handler) }
    nonisolated public func accessibilityAction<L: View>(action: @escaping () -> Void, @ViewBuilder label: () -> L) -> some View { ActionButtonsView(content: self, actions: label(), action: action) }
    /// Every button in `content` is an action.
    nonisolated public func accessibilityActions<C: View>(@ViewBuilder _ content: () -> C) -> some View { ActionButtonsView(content: self, actions: content(), action: nil) }
    /// The categories only sort the menu of an assistive app.
    nonisolated public func accessibilityActions<C: View>(category: AccessibilityActionCategory, @ViewBuilder _ content: () -> C) -> some View { accessibilityActions(content) }
    nonisolated public func accessibilityAdjustableAction(_ handler: @escaping (AccessibilityAdjustmentDirection) -> Void) -> some View {
        spoken { new, _ in new.actions = { [.init("increment") { handler(.increment) }, .init("decrement") { handler(.decrement) }] } }
    }
    nonisolated public func accessibilityScrollAction(_ handler: @escaping (Edge) -> Void) -> some View {
        spoken { new, _ in new.actions = { [("scrollUp", Edge.top), ("scrollDown", .bottom), ("scrollLeading", .leading), ("scrollTrailing", .trailing)].map { name, edge in .init(name) { handler(edge) } } } }
    }
    /// The middle of the view is what gets larger.
    nonisolated public func accessibilityZoomAction(_ handler: @escaping (AccessibilityZoomGestureAction) -> Void) -> some View {
        modifyItems { base, id, env in EffectItem(base, id: id, env: env) { node in
            let middle = CGPoint(x: node.frame.width / 2, y: node.frame.height / 2)
            var new = AccessibilityProperties()
            new.actions = { [("zoomIn", AccessibilityZoomGestureAction.Direction.zoomIn), ("zoomOut", .zoomOut)].map { name, direction in .init(name) { handler(.init(direction: direction, location: .center, point: middle)) } } }
            node.accessibility = new
        } }
    }

    // MARK: Hints, other names and order

    nonisolated public func accessibilityHint(_ hint: Text) -> some View { spoken { $0.hint = hint.resolve(in: $1).string } }
    nonisolated public func accessibilityHint(_ key: LocalizedStringKey) -> some View { accessibilityHint(Text(key)) }
    @_disfavoredOverload nonisolated public func accessibilityHint<S: StringProtocol>(_ hint: S) -> some View { accessibilityHint(Text(hint)) }
    nonisolated public func accessibilityHint(_ hint: Text, isEnabled: Bool) -> some View { spoken { if isEnabled { $0.hint = hint.resolve(in: $1).string } } }
    nonisolated public func accessibilityHint(_ hint: LocalizedStringKey, isEnabled: Bool) -> some View { accessibilityHint(Text(hint), isEnabled: isEnabled) }
    @_disfavoredOverload nonisolated public func accessibilityHint<S: StringProtocol>(_ hint: S, isEnabled: Bool) -> some View { accessibilityHint(Text(hint), isEnabled: isEnabled) }

    nonisolated public func accessibilityInputLabels(_ labels: [Text]) -> some View { accessibilityInputLabels(labels, isEnabled: true) }
    nonisolated public func accessibilityInputLabels(_ labels: [LocalizedStringKey]) -> some View { accessibilityInputLabels(labels.map { Text($0) }) }
    @_disfavoredOverload nonisolated public func accessibilityInputLabels<S: StringProtocol>(_ labels: [S]) -> some View { accessibilityInputLabels(labels.map { Text($0) }) }
    nonisolated public func accessibilityInputLabels(_ labels: [Text], isEnabled: Bool) -> some View { spoken { new, env in if isEnabled { new.inputLabels = labels.map { $0.resolve(in: env).string } } } }
    nonisolated public func accessibilityInputLabels(_ labels: [LocalizedStringKey], isEnabled: Bool) -> some View { accessibilityInputLabels(labels.map { Text($0) }, isEnabled: isEnabled) }
    @_disfavoredOverload nonisolated public func accessibilityInputLabels<S: StringProtocol>(_ labels: [S], isEnabled: Bool) -> some View { accessibilityInputLabels(labels.map { Text($0) }, isEnabled: isEnabled) }

    /// Among the elements of one container.
    nonisolated public func accessibilitySortPriority(_ priority: Double) -> some View { accessible { $0.sortPriority = priority } }
    nonisolated public func accessibilityHidden(_ hidden: Bool, isEnabled: Bool) -> some View { accessible { if isEnabled { $0.isHidden = hidden } } }
    nonisolated public func accessibilityIdentifier(_ identifier: String, isEnabled: Bool) -> some View { accessible { if isEnabled { $0.identifier = identifier } } }
    /// Only decides whether assistive apps stop at the element. All elements are in the tree anyway.
    nonisolated public func accessibilityRespondsToUserInteraction(_ responds: Bool = true) -> some View { self }
    nonisolated public func accessibilityRespondsToUserInteraction(_ responds: Bool, isEnabled: Bool) -> some View { self }

    // The older forms.
    nonisolated public func accessibility(hint: Text) -> some View { accessibilityHint(hint) }
    nonisolated public func accessibility(sortPriority: Double) -> some View { accessibilitySortPriority(sortPriority) }
    nonisolated public func accessibility(inputLabels: [Text]) -> some View { accessibilityInputLabels(inputLabels) }

    // Nothing speaks here. The forms for all texts of a view, as those of `Text`.
    nonisolated public func speechAlwaysIncludesPunctuation(_ value: Bool = true) -> some View { self }
    nonisolated public func speechSpellsOutCharacters(_ value: Bool = true) -> some View { self }
    nonisolated public func speechAdjustedPitch(_ value: Double) -> some View { self }
    nonisolated public func speechAnnouncementsQueued(_ value: Bool = true) -> some View { self }
}

/// Keeps the buttons of the actions beside the content, without drawing them.
private struct ActionButtonsView<Content: View, Actions: View>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, actions: Actions
    /// For a single action, whose view is only its label.
    let action: (() -> Void)?
    nonisolated init(content: Content, actions: Actions, action: (() -> Void)?) { (self.content, self.actions, self.action) = (content, actions, action) }
    func makeNode(_ context: NodeContext) -> Node { ActionButtonsNode<Content, Actions>(context) }
}
private final class ActionButtonsNode<Content: View, Actions: View>: Node {
    private var content: Node?, actions: Node?
    override var children: [Node] { [content, actions].compactMap { $0 } }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        let views: (any View, any View) = apart { look(view, as: ActionButtonsView<Content, Actions>.self) { ($0.pointee.content, $0.pointee.actions) } }
        content = reconcile(content, views.0, env)
        actions = reconcile(actions, views.1, env)
    }
    override var readsAllItems: Bool { true }
    override func makeItems() -> [LayoutItem] {
        let this = link
        return (content?.items ?? []).wrapped { [host, id, env] in
            EffectItem($0, id: host.itemID(id, $0.id), env: env) { node in
                var new = AccessibilityProperties()
                new.actions = { (this.node as? ActionButtonsNode)?.found() ?? [] }
                node.accessibility = new
            }
        }
    }
    private func found() -> [AccessibilityElement.Action] {
        let context = RenderContext(host: host, container: .zero, safeArea: .zero)
        let drawn = (actions?.items ?? []).flatMap { item in item.render(in: CGRect(origin: .zero, size: item.size(.unspecified)), .unspecified, context) }
        func name(_ node: RenderNode) -> String { node.accessibilityElements().compactMap(\.label).joined(separator: ", ") }
        if let action = (view as! ActionButtonsView<Content, Actions>).action { return [.init(drawn.map(name).joined(separator: ", "), action)] }
        func buttons(_ node: RenderNode) -> [AccessibilityElement.Action] {
            guard let interaction = node.interaction, let tap = interaction.onTap else { return node.children.flatMap(buttons) }
            return interaction.isEnabled ? [.init(name(node), tap)] : []
        }
        return drawn.flatMap(buttons)
    }
}
