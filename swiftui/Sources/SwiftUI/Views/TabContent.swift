import Foundation

/// Tabs, for functions and types that put some of them together. They are views here, which `TabView` takes apart.
@MainActor @preconcurrency public protocol TabContent<TabValue>: View {
    associatedtype TabValue: Hashable
    /// Gives an app's own type the value of the tabs in its body.
    static var _tabValue: TabValue.Type { get }
}
/// For the app's own types, whose tabs are in their body.
extension TabContent where Body: TabContent { public static var _tabValue: Body.TabValue.Type { Body.TabValue.self } }
extension TabContent { public static var _tabValue: TabValue.Type { TabValue.self } }
extension Tab: TabContent { public typealias TabValue = Value }
extension TabSection: TabContent where Content: TabContent { public typealias TabValue = Content.TabValue }
extension Optional: TabContent where Wrapped: TabContent { public typealias TabValue = Wrapped.TabValue }
extension ForEach: TabContent where Content: TabContent { public typealias TabValue = Content.TabValue }
extension _ConditionalContent: TabContent where TrueContent: TabContent, FalseContent: TabContent, TrueContent.TabValue == FalseContent.TabValue { public typealias TabValue = TrueContent.TabValue }
/// Several tabs in a row.
public struct _TabList<TabValue: Hashable, Content: View>: TabContent {
    let content: Content
    nonisolated init(_ content: Content) { self.content = content }
    public var body: some View { content }
}
/// Several tabs in the body of an app's own type. `body` belongs to `View`, so the builder for views puts them together.
extension ViewBuilder {
    public static func buildBlock<C0: TabContent, C1: TabContent>(_ c0: C0, _ c1: C1) -> _TabList<C0.TabValue, TupleView<(C0, C1)>> where C0.TabValue == C1.TabValue { _TabList(TupleView((c0, c1))) }
    public static func buildBlock<C0: TabContent, C1: TabContent, C2: TabContent>(_ c0: C0, _ c1: C1, _ c2: C2) -> _TabList<C0.TabValue, TupleView<(C0, C1, C2)>> where C0.TabValue == C1.TabValue, C0.TabValue == C2.TabValue { _TabList(TupleView((c0, c1, c2))) }
    public static func buildBlock<C0: TabContent, C1: TabContent, C2: TabContent, C3: TabContent>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3) -> _TabList<C0.TabValue, TupleView<(C0, C1, C2, C3)>> where C0.TabValue == C1.TabValue, C0.TabValue == C2.TabValue, C0.TabValue == C3.TabValue { _TabList(TupleView((c0, c1, c2, c3))) }
    public static func buildBlock<C0: TabContent, C1: TabContent, C2: TabContent, C3: TabContent, C4: TabContent>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4) -> _TabList<C0.TabValue, TupleView<(C0, C1, C2, C3, C4)>> where C0.TabValue == C1.TabValue, C0.TabValue == C2.TabValue, C0.TabValue == C3.TabValue, C0.TabValue == C4.TabValue { _TabList(TupleView((c0, c1, c2, c3, c4))) }
    public static func buildBlock<C0: TabContent, C1: TabContent, C2: TabContent, C3: TabContent, C4: TabContent, C5: TabContent>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5) -> _TabList<C0.TabValue, TupleView<(C0, C1, C2, C3, C4, C5)>> where C0.TabValue == C1.TabValue, C0.TabValue == C2.TabValue, C0.TabValue == C3.TabValue, C0.TabValue == C4.TabValue, C0.TabValue == C5.TabValue { _TabList(TupleView((c0, c1, c2, c3, c4, c5))) }
    public static func buildBlock<C0: TabContent, C1: TabContent, C2: TabContent, C3: TabContent, C4: TabContent, C5: TabContent, C6: TabContent>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6) -> _TabList<C0.TabValue, TupleView<(C0, C1, C2, C3, C4, C5, C6)>> where C0.TabValue == C1.TabValue, C0.TabValue == C2.TabValue, C0.TabValue == C3.TabValue, C0.TabValue == C4.TabValue, C0.TabValue == C5.TabValue, C0.TabValue == C6.TabValue { _TabList(TupleView((c0, c1, c2, c3, c4, c5, c6))) }
}
public struct AnyTabContent<TabValue: Hashable>: TabContent {
    let content: AnyView
    nonisolated public init<C: TabContent>(_ content: C) where C.TabValue == TabValue { self.content = AnyView(content) }
    public var body: some View { content }
}
public struct TabSectionExpansion: Hashable, Sendable { let isExpanded: Bool?; public static let automatic = Self(isExpanded: nil), expanded = Self(isExpanded: true), collapsed = Self(isExpanded: false) }
public struct TabCustomizationBehavior: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), reorderable = Self(name: "reorderable"), disabled = Self(name: "disabled") }
extension TabContent {
    @_disfavoredOverload nonisolated public func badge(_ count: Int) -> some TabContent<TabValue> { _TabList<TabValue, _>((self as Self).badgeAsView(count == 0 ? nil : Text(verbatim: "\(count)"))) }
    @_disfavoredOverload nonisolated public func badge(_ label: Text?) -> some TabContent<TabValue> { _TabList<TabValue, _>(badgeAsView(label)) }
    @_disfavoredOverload nonisolated public func badge(_ key: LocalizedStringKey?) -> some TabContent<TabValue> { _TabList<TabValue, _>(badgeAsView(key.map { Text($0) })) }
    nonisolated private func badgeAsView(_ label: Text?) -> some View { transformPreference(TabItemKey.self) { items in for i in items.indices { items[i].badge = label } } }
    @_disfavoredOverload nonisolated public func customizationID(_ id: String) -> some TabContent<TabValue> { changing { $0.customID = id } }
    // For bars that people can rearrange, which they can't here.
    nonisolated public func customizationBehavior(_ behavior: TabCustomizationBehavior, for placements: AdaptableTabBarPlacement...) -> some TabContent<TabValue> { self }
    nonisolated public func defaultVisibility(_ visibility: Visibility, for placements: AdaptableTabBarPlacement...) -> some TabContent<TabValue> { var places = TabPlaces(); places.show(visibility, in: placements); return _TabList<TabValue, _>(transformPreference(TabItemKey.self) { places.apply(to: &$0) }) }
    nonisolated public func defaultSectionExpansion(_ expansion: TabSectionExpansion) -> some TabContent<TabValue> { _TabList<TabValue, _>(transformPreference(TabItemKey.self) { for i in $0.indices { $0[i].section?.startsClosed = expansion.isExpanded == false } }) }
    @_disfavoredOverload nonisolated public func tabPlacement(_ placement: TabPlacement) -> some TabContent<TabValue> { let places = TabPlaces(placement: placement); return _TabList<TabValue, _>(transformPreference(TabItemKey.self) { places.apply(to: &$0) }) }
    nonisolated public func sectionActions<Content: View>(@ViewBuilder content: () -> Content) -> some TabContent<TabValue> { let actions = AnyView(content()); return _TabList<TabValue, _>(transformPreference(TabItemKey.self) { for i in $0.indices { $0[i].section?.actions = actions } }) }
    nonisolated public func swipeActions<Content: View>(edge: HorizontalEdge = .trailing, allowsFullSwipe: Bool = true, @ViewBuilder content: () -> Content) -> some TabContent<TabValue> { self }
    /// Hidden tabs leave the bar.
    nonisolated public func hidden() -> some TabContent<TabValue> { hidden(true) }  // or View's would be taken, which keeps the space
    @TabContentBuilder<TabValue> nonisolated public func hidden(_ hidden: Bool = true) -> some TabContent<TabValue> { if !hidden { self } }
}

// MARK: - The button of a tab

extension View {
    /// What modifiers on a tab add to its button.
    func tabChanges(_ item: TabItemKey.Item, isInSidebar: Bool = false) -> some View {
        let button = item.changes.isEmpty ? nil : item.changes.reduce(AnyView(self)) { $1($0, isInSidebar) }
        return Group { if let button { button } else { self } }.disabled(item.isDisabled).opacity(item.isDisabled ? 0.33 : 1)
    }
}
extension TabContent {
    nonisolated fileprivate func changing(_ change: @escaping (inout TabItemKey.Item) -> Void) -> _TabList<TabValue, some View> {
        _TabList(transformPreference(TabItemKey.self) { for i in $0.indices { change(&$0[i]) } })
    }
    nonisolated fileprivate func changingButton(_ change: @escaping @MainActor (AnyView, _ isInSidebar: Bool) -> AnyView) -> _TabList<TabValue, some View> { changing { $0.changes.append(change) } }
    /// Nobody can choose the tab. The app still can.
    nonisolated public func disabled(_ disabled: Bool) -> some TabContent<TabValue> { changing { $0.isDisabled = $0.isDisabled || disabled } }
    nonisolated public func help(_ text: Text) -> some TabContent<TabValue> { changingButton { button, _ in AnyView(button.help(text)) } }
    nonisolated public func help(_ key: LocalizedStringKey) -> some TabContent<TabValue> { help(Text(key)) }
    @_disfavoredOverload nonisolated public func help<S: StringProtocol>(_ text: S) -> some TabContent<TabValue> { help(Text(text)) }
    /// Only in the sidebar, as on Apple's.
    nonisolated public func contextMenu<M: View>(@ViewBuilder menuItems: () -> M) -> some TabContent<TabValue> {
        let items = menuItems()
        return changingButton { button, isInSidebar in isInSidebar ? AnyView(button.contextMenu { items }) : button }
    }
    nonisolated public func popover<Content: View>(isPresented: Binding<Bool>, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge? = nil, @ViewBuilder content: @escaping () -> Content) -> some TabContent<TabValue> {
        changingButton { button, _ in AnyView(button.popover(isPresented: isPresented, attachmentAnchor: attachmentAnchor, arrowEdge: arrowEdge, content: content)) }
    }
    nonisolated public func popover<Item: Identifiable, Content: View>(item: Binding<Item?>, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge? = nil, @ViewBuilder content: @escaping (Item) -> Content) -> some TabContent<TabValue> {
        changingButton { button, _ in AnyView(button.popover(item: item, attachmentAnchor: attachmentAnchor, arrowEdge: arrowEdge, content: content)) }
    }
    /// Nothing springs open while something is dragged over it here.
    nonisolated public func springLoadingBehavior(_ behavior: SpringLoadingBehavior) -> some TabContent<TabValue> { self }

    nonisolated public func accessibilityIdentifier(_ identifier: String, isEnabled: Bool = true) -> some TabContent<TabValue> { changingButton { button, _ in isEnabled ? AnyView(button.accessibilityIdentifier(identifier)) : button } }
    nonisolated public func accessibilityLabel(_ label: Text, isEnabled: Bool = true) -> some TabContent<TabValue> { changingButton { button, _ in isEnabled ? AnyView(button.accessibilityLabel(label)) : button } }
    nonisolated public func accessibilityLabel(_ key: LocalizedStringKey, isEnabled: Bool = true) -> some TabContent<TabValue> { accessibilityLabel(Text(key), isEnabled: isEnabled) }
    @_disfavoredOverload nonisolated public func accessibilityLabel<S: StringProtocol>(_ label: S, isEnabled: Bool = true) -> some TabContent<TabValue> { accessibilityLabel(Text(label), isEnabled: isEnabled) }
    nonisolated public func accessibilityValue(_ value: Text, isEnabled: Bool = true) -> some TabContent<TabValue> { changingButton { button, _ in isEnabled ? AnyView(button.accessibilityValue(value)) : button } }
    nonisolated public func accessibilityValue(_ key: LocalizedStringKey, isEnabled: Bool = true) -> some TabContent<TabValue> { accessibilityValue(Text(key), isEnabled: isEnabled) }
    @_disfavoredOverload nonisolated public func accessibilityValue<S: StringProtocol>(_ value: S, isEnabled: Bool = true) -> some TabContent<TabValue> { accessibilityValue(Text(value), isEnabled: isEnabled) }
    nonisolated public func accessibilityHint(_ hint: Text, isEnabled: Bool = true) -> some TabContent<TabValue> { changingButton { button, _ in isEnabled ? AnyView(button.accessibilityHint(hint)) : button } }
    nonisolated public func accessibilityHint(_ key: LocalizedStringKey, isEnabled: Bool = true) -> some TabContent<TabValue> { accessibilityHint(Text(key), isEnabled: isEnabled) }
    @_disfavoredOverload nonisolated public func accessibilityHint<S: StringProtocol>(_ hint: S, isEnabled: Bool = true) -> some TabContent<TabValue> { accessibilityHint(Text(hint), isEnabled: isEnabled) }
    nonisolated public func accessibilityInputLabels(_ labels: [Text], isEnabled: Bool = true) -> some TabContent<TabValue> { changingButton { button, _ in isEnabled ? AnyView(button.accessibilityInputLabels(labels)) : button } }
    nonisolated public func accessibilityInputLabels(_ keys: [LocalizedStringKey], isEnabled: Bool = true) -> some TabContent<TabValue> { accessibilityInputLabels(keys.map { Text($0) }, isEnabled: isEnabled) }
    @_disfavoredOverload nonisolated public func accessibilityInputLabels<S: StringProtocol>(_ labels: [S], isEnabled: Bool = true) -> some TabContent<TabValue> { accessibilityInputLabels(labels.map { Text($0) }, isEnabled: isEnabled) }
}
#if canImport(FoundationAdditions)
import FoundationAdditions
extension TabContent {
    @_disfavoredOverload nonisolated public func accessibilityLabel(_ label: LocalizedStringResource, isEnabled: Bool = true) -> some TabContent<TabValue> { accessibilityLabel(Text(label), isEnabled: isEnabled) }
    @_disfavoredOverload nonisolated public func accessibilityValue(_ value: LocalizedStringResource, isEnabled: Bool = true) -> some TabContent<TabValue> { accessibilityValue(Text(value), isEnabled: isEnabled) }
    @_disfavoredOverload nonisolated public func accessibilityHint(_ hint: LocalizedStringResource, isEnabled: Bool = true) -> some TabContent<TabValue> { accessibilityHint(Text(hint), isEnabled: isEnabled) }
    @_disfavoredOverload nonisolated public func accessibilityInputLabels(_ labels: [LocalizedStringResource], isEnabled: Bool = true) -> some TabContent<TabValue> { accessibilityInputLabels(labels.map { Text($0) }, isEnabled: isEnabled) }
}
#endif
#if canImport(CoreTransferable)
import CoreTransferable
extension TabContent {
    /// Only in the sidebar, as on Apple's.
    public func draggable<T: Transferable>(_ payload: @autoclosure @escaping () -> T) -> some TabContent<TabValue> { changingButton { button, isInSidebar in isInSidebar ? AnyView(button.draggable(payload())) : button } }
    public func dropDestination<T: Transferable>(for type: T.Type = T.self, action: @escaping ([T]) -> Void) -> some TabContent<TabValue> {
        changingButton { button, _ in AnyView(button.dropDestination(for: type) { items, _ in action(items); return true }) }
    }
}
#endif
