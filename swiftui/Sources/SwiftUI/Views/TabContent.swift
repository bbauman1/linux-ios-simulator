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
    // For a sidebar, and for bars that people can rearrange. A phone has neither.
    @_disfavoredOverload nonisolated public func customizationID(_ id: String) -> some TabContent<TabValue> { self }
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
