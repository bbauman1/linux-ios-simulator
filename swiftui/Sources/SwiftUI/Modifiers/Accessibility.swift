import Foundation

// What only assistive apps use. The simulator has none, so these compile and change nothing,
// except that a label or value can be switched off.

public struct AccessibilityActionKind: Equatable, Sendable {
    let name: String
    public static let `default` = Self(name: "default"), escape = Self(name: "escape"), magicTap = Self(name: "magicTap"), delete = Self(name: "delete"), showMenu = Self(name: "showMenu")
    public init(named name: Text) { self.name = "custom" }
}
extension AccessibilityActionKind { private init(name: String) { self.name = name } }
public enum AccessibilityAdjustmentDirection: Hashable, Sendable { case increment, decrement }
/// Remembers its value. Nothing moves the focus of an assistive app.
@propertyWrapper public struct AccessibilityFocusState<Value: Hashable>: DynamicProperty {
    private var state: FocusState<Value>
    public init() where Value == Bool { state = FocusState() }
    public init<T: Hashable>() where Value == T? { state = FocusState<T?>() }
    public var wrappedValue: Value { get { state.wrappedValue } nonmutating set { state.wrappedValue = newValue } }
    public var projectedValue: Binding { Binding(base: state.projectedValue) }
    @propertyWrapper public struct Binding {
        let base: FocusState<Value>.Binding
        public var wrappedValue: Value { get { base.wrappedValue } nonmutating set { base.wrappedValue = newValue } }
        public var projectedValue: Binding { self }
    }
}
extension View {
    nonisolated public func accessibilityAction(_ kind: AccessibilityActionKind = .default, _ handler: @escaping () -> Void) -> some View { self }
    nonisolated public func accessibilityAction(named name: Text, _ handler: @escaping () -> Void) -> some View { self }
    nonisolated public func accessibilityAction(named name: LocalizedStringKey, _ handler: @escaping () -> Void) -> some View { self }
    @_disfavoredOverload nonisolated public func accessibilityAction<S: StringProtocol>(named name: S, _ handler: @escaping () -> Void) -> some View { self }
    nonisolated public func accessibilityAction<L: View>(action: @escaping () -> Void, @ViewBuilder label: () -> L) -> some View { self }
    nonisolated public func accessibilityActions<C: View>(@ViewBuilder _ content: () -> C) -> some View { self }
    nonisolated public func accessibilityAdjustableAction(_ handler: @escaping (AccessibilityAdjustmentDirection) -> Void) -> some View { self }
    nonisolated public func accessibilityFocused(_ condition: AccessibilityFocusState<Bool>.Binding) -> some View { self }
    nonisolated public func accessibilityFocused<V: Hashable>(_ binding: AccessibilityFocusState<V>.Binding, equals value: V) -> some View { self }
    /// Reads out other views in the place of this one. They aren't drawn.
    nonisolated public func accessibilityRepresentation<V: View>(@ViewBuilder representation: () -> V) -> some View {
        accessibilityHidden(true).overlay { representation().effect { $0.opacity = 0; $0.standsForAnother = true } }
    }
    nonisolated public func accessibilityChildren<V: View>(@ViewBuilder children: () -> V) -> some View { self }
    nonisolated public func accessibilityShowsLargeContentViewer() -> some View { self }
    nonisolated public func accessibilityShowsLargeContentViewer<V: View>(@ViewBuilder _ content: () -> V) -> some View { self }
    nonisolated public func accessibilityHint(_ hint: Text, isEnabled: Bool) -> some View { self }
    nonisolated public func accessibilityHint(_ hint: LocalizedStringKey, isEnabled: Bool) -> some View { self }
    @_disfavoredOverload nonisolated public func accessibilityHint<S: StringProtocol>(_ hint: S, isEnabled: Bool) -> some View { self }
    /// Where a tap on the element lands.
    nonisolated public func accessibilityActivationPoint(_ point: CGPoint) -> some View { accessible { $0.activation = { _ in point } } }
    nonisolated public func accessibilityActivationPoint(_ point: UnitPoint) -> some View { accessible { $0.activation = { CGPoint(x: $0.width * point.x, y: $0.height * point.y) } } }
    @ViewBuilder nonisolated public func accessibilityActivationPoint(_ point: CGPoint, isEnabled: Bool) -> some View { if isEnabled { accessibilityActivationPoint(point) } else { self } }
    @ViewBuilder nonisolated public func accessibilityActivationPoint(_ point: UnitPoint, isEnabled: Bool) -> some View { if isEnabled { accessibilityActivationPoint(point) } else { self } }
    nonisolated public func accessibilityIgnoresInvertColors(_ active: Bool = true) -> some View { self }
    nonisolated public func accessibilityLinkedGroup<ID: Hashable>(id: ID, in namespace: Namespace.ID) -> some View { self }

    @ViewBuilder nonisolated public func accessibilityLabel(_ label: Text, isEnabled: Bool) -> some View { if isEnabled { accessibilityLabel(label) } else { self } }
    nonisolated public func accessibilityLabel(_ key: LocalizedStringKey, isEnabled: Bool) -> some View { accessibilityLabel(Text(key), isEnabled: isEnabled) }
    @_disfavoredOverload nonisolated public func accessibilityLabel<S: StringProtocol>(_ label: S, isEnabled: Bool) -> some View { accessibilityLabel(Text(label), isEnabled: isEnabled) }
    @ViewBuilder nonisolated public func accessibilityValue(_ value: Text, isEnabled: Bool) -> some View { if isEnabled { accessibilityValue(value) } else { self } }
    nonisolated public func accessibilityValue(_ key: LocalizedStringKey, isEnabled: Bool) -> some View { accessibilityValue(Text(key), isEnabled: isEnabled) }
    @_disfavoredOverload nonisolated public func accessibilityValue<S: StringProtocol>(_ value: S, isEnabled: Bool) -> some View { accessibilityValue(Text(value), isEnabled: isEnabled) }
}

#if canImport(Accessibility)
/// Describes a chart, for screen readers that play it as sound. Nothing here plays it.
public protocol AXChartDescriptorRepresentable {
    func makeChartDescriptor() -> AXChartDescriptor
    func updateChartDescriptor(_ descriptor: AXChartDescriptor)
}
extension AXChartDescriptorRepresentable { public func updateChartDescriptor(_ descriptor: AXChartDescriptor) {} }
extension View {
    nonisolated public func accessibilityChartDescriptor<R: AXChartDescriptorRepresentable>(_ representable: R) -> some View { self }
}
#endif

// MARK: Labels made of views

extension View {
    /// The label is what the texts in `content` say, one after the other. `content` gets the view itself, for labels that add to its own.
    nonisolated public func accessibilityLabel<V: View>(@ViewBuilder content: (_ label: PlaceholderContentView<Self>) -> V) -> some View {
        SpokenLabelView(content: self, label: content(PlaceholderContentView(view: AnyView(self))))
    }
}
struct SpokenLabelView<Content: View, Label: View>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, label: Label
    nonisolated init(content: Content, label: Label) { (self.content, self.label) = (content, label) }
    func makeNode(_ context: NodeContext) -> Node { SpokenLabelNode<Content, Label>(context) }
}
final class SpokenLabelNode<Content: View, Label: View>: Node {
    private var content: Node?, label: Node?
    override var children: [Node] { [content, label].compactMap { $0 } }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        let views: (any View, any View) = apart { let view = view as! SpokenLabelView<Content, Label>; return (view.content, view.label) }
        content = reconcile(content, views.0, env)
        label = reconcile(label, views.1, env)
    }
    override var readsAllItems: Bool { true }
    override func makeItems() -> [LayoutItem] {
        _ = label?.items  // also makes the parts, and this again when they change
        let string = label.map(Self.texts)?.joined(separator: ", ") ?? ""
        return (content?.items ?? []).wrapped { [host, id, env] in
            EffectItem($0, id: host.itemID(id, $0.id), env: env) { if !string.isEmpty { $0.accessibility = AccessibilityProperties(label: string) } }
        }
    }
    private static func texts(_ node: Node) -> [String] {
        if let text = node.view as? Text { let string = text.resolve(in: node.env).string; return string.isEmpty ? [] : [string] }
        return node.children.flatMap(texts)
    }
}
