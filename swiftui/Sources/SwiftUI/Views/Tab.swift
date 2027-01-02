import Foundation

/// One tab of a `TabView`.
public struct Tab<Value: Hashable, Content: View, Label: View>: View {
    let value: Value?, content: Content, label: Label
    var role: TabRole?, badge: Text?, isHidden = false, places = TabPlaces(), customID: String?
    @Environment(\.isWideWindow) private var isWide
    nonisolated init(_ value: Value?, _ content: Content, _ label: Label, _ role: TabRole?) { (self.value, self.content, self.label, self.role) = (value, content, label, role) }
    nonisolated public init(value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { self.init(value, content(), label(), role) }
    nonisolated public init<T: Hashable>(value: T, role: TabRole? = nil, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) where Value == T? { self.init(.some(value), content(), label(), role) }
    public var body: some View {
        let item = content.environment(\.isInSearchTab, role == .search).tabItem { label }.transformPreference(TabItemKey.self) { items in for i in items.indices { items[i].customID = customID }; if role == .search { for i in items.indices { items[i].isSearch = true } }; if role == .prominent { for i in items.indices { items[i].isProminent = true } }; if let badge { for i in items.indices { items[i].badge = badge } }; places.apply(to: &items) }
        if isHidden { EmptyView() } else if let value { item.tag(value) } else { item }
    }
}
extension Tab where Value == Never {
    nonisolated public init(role: TabRole? = nil, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { self.init(nil, content(), label(), role) }
}
// Tabs without a label
extension Tab where Value == Never, Label == EmptyView {
    nonisolated public init(@ViewBuilder content: () -> Content) { self.init(nil, content(), EmptyView(), nil) }
}
extension Tab where Label == EmptyView {
    nonisolated public init(value: Value, @ViewBuilder content: () -> Content) { self.init(value, content(), EmptyView(), nil) }
}
extension Tab {
    // These keep the type of the tab, so that `TabView` can still give its value a type.
    nonisolated public func badge(_ count: Int) -> Self { badge(count == 0 ? nil : Text(verbatim: "\(count)")) }
    nonisolated public func badge(_ label: LocalizedStringKey?) -> Self { badge(label.map { Text($0) }) }
    @_disfavoredOverload nonisolated public func badge<S: StringProtocol>(_ label: S?) -> Self { badge(label.map { Text($0) }) }
    nonisolated public func badge(_ label: Text?) -> Self { var tab = self; tab.badge = label; return tab }
    /// Leaves the tab out.
    nonisolated public func hidden(_ hidden: Bool = true) -> Self { var tab = self; tab.isHidden = hidden; return tab }
}
/// Builds the tabs of a `TabView`. A tab's value has the type of the selection, so `value: .home` needs no type.
@resultBuilder
public struct TabContentBuilder<TabValue: Hashable> {
    public static func buildExpression<Content: View, Label: View>(_ tab: Tab<TabValue, Content, Label>) -> Tab<TabValue, Content, Label> { tab }
    @_disfavoredOverload public static func buildExpression<Content: View>(_ content: Content) -> Content { content }
    public static func buildBlock() -> EmptyView { EmptyView() }
    public static func buildBlock<Content: View>(_ content: Content) -> Content { content }
    @_disfavoredOverload
    public static func buildBlock<each Content: View>(_ content: repeat each Content) -> _TabList<TabValue, TupleView<(repeat each Content)>> { _TabList(ViewBuilder.buildBlock(repeat each content)) }
    public static func buildIf<Content: View>(_ content: Content?) -> Content? { content }
    public static func buildEither<T: View, F: View>(first: T) -> _ConditionalContent<T, F> { ViewBuilder.buildEither(first: first) }
    public static func buildEither<T: View, F: View>(second: F) -> _ConditionalContent<T, F> { ViewBuilder.buildEither(second: second) }
    public static func buildLimitedAvailability<Content: TabContent>(_ content: Content) -> AnyTabContent<TabValue> where Content.TabValue == TabValue { AnyTabContent(content) }
}
/// The label of a tab made from a title and an image.
public struct DefaultTabLabel: View {
    let title: Text, icon: Image
    nonisolated init(_ title: Text, _ icon: Image) { (self.title, self.icon) = (title, icon) }
    public var body: some View { Label { title } icon: { icon } }
}
public struct TabRole: Hashable, Sendable { let name: String; public static let search = Self(name: "search"), prominent = Self(name: "prominent") }
extension Tab where Value == Never, Label == DefaultTabLabel {
    nonisolated public init(role: TabRole?, @ViewBuilder content: () -> Content) { self.init(nil, content(), DefaultTabLabel(Text("Search"), Image(systemName: "magnifyingglass")), role) }
}
extension Tab where Label == DefaultTabLabel {
    nonisolated public init(value: Value, role: TabRole?, @ViewBuilder content: () -> Content) { self.init(value, content(), DefaultTabLabel(Text("Search"), Image(systemName: "magnifyingglass")), role) }
    nonisolated public init<T: Hashable>(value: T, role: TabRole?, @ViewBuilder content: () -> Content) where Value == T? { self.init(.some(value), content(), DefaultTabLabel(Text("Search"), Image(systemName: "magnifyingglass")), role) }
}
extension Tab where Value == Never, Label == DefaultTabLabel {
    nonisolated public init(_ title: LocalizedStringKey, systemImage: String, @ViewBuilder content: () -> Content) { self.init(nil, content(), DefaultTabLabel(Text(title), Image(systemName: systemImage)), nil) }
    nonisolated public init(_ title: LocalizedStringKey, systemImage: String, role: TabRole?, @ViewBuilder content: () -> Content) { self.init(nil, content(), DefaultTabLabel(Text(title), Image(systemName: systemImage)), role) }
    nonisolated public init(_ title: LocalizedStringKey, image: String, @ViewBuilder content: () -> Content) { self.init(nil, content(), DefaultTabLabel(Text(title), Image(image)), nil) }
    nonisolated public init(_ title: LocalizedStringKey, image: String, role: TabRole?, @ViewBuilder content: () -> Content) { self.init(nil, content(), DefaultTabLabel(Text(title), Image(image)), role) }
    nonisolated public init(_ title: LocalizedStringKey, image: ImageResource, @ViewBuilder content: () -> Content) { self.init(nil, content(), DefaultTabLabel(Text(title), Image(image)), nil) }
    nonisolated public init(_ title: LocalizedStringKey, image: ImageResource, role: TabRole?, @ViewBuilder content: () -> Content) { self.init(nil, content(), DefaultTabLabel(Text(title), Image(image)), role) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol>(_ title: S, systemImage: String, @ViewBuilder content: () -> Content) { self.init(nil, content(), DefaultTabLabel(Text(title), Image(systemName: systemImage)), nil) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol>(_ title: S, systemImage: String, role: TabRole?, @ViewBuilder content: () -> Content) { self.init(nil, content(), DefaultTabLabel(Text(title), Image(systemName: systemImage)), role) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol>(_ title: S, image: String, @ViewBuilder content: () -> Content) { self.init(nil, content(), DefaultTabLabel(Text(title), Image(image)), nil) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol>(_ title: S, image: String, role: TabRole?, @ViewBuilder content: () -> Content) { self.init(nil, content(), DefaultTabLabel(Text(title), Image(image)), role) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol>(_ title: S, image: ImageResource, @ViewBuilder content: () -> Content) { self.init(nil, content(), DefaultTabLabel(Text(title), Image(image)), nil) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol>(_ title: S, image: ImageResource, role: TabRole?, @ViewBuilder content: () -> Content) { self.init(nil, content(), DefaultTabLabel(Text(title), Image(image)), role) }
}
extension Tab where Label == DefaultTabLabel {
    nonisolated public init(_ title: LocalizedStringKey, systemImage: String, value: Value, @ViewBuilder content: () -> Content) { self.init(value, content(), DefaultTabLabel(Text(title), Image(systemName: systemImage)), nil) }
    nonisolated public init(_ title: LocalizedStringKey, systemImage: String, value: Value, role: TabRole?, @ViewBuilder content: () -> Content) { self.init(value, content(), DefaultTabLabel(Text(title), Image(systemName: systemImage)), role) }
    nonisolated public init(_ title: LocalizedStringKey, image: String, value: Value, @ViewBuilder content: () -> Content) { self.init(value, content(), DefaultTabLabel(Text(title), Image(image)), nil) }
    nonisolated public init(_ title: LocalizedStringKey, image: String, value: Value, role: TabRole?, @ViewBuilder content: () -> Content) { self.init(value, content(), DefaultTabLabel(Text(title), Image(image)), role) }
    nonisolated public init(_ title: LocalizedStringKey, image: ImageResource, value: Value, @ViewBuilder content: () -> Content) { self.init(value, content(), DefaultTabLabel(Text(title), Image(image)), nil) }
    nonisolated public init(_ title: LocalizedStringKey, image: ImageResource, value: Value, role: TabRole?, @ViewBuilder content: () -> Content) { self.init(value, content(), DefaultTabLabel(Text(title), Image(image)), role) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol>(_ title: S, systemImage: String, value: Value, @ViewBuilder content: () -> Content) { self.init(value, content(), DefaultTabLabel(Text(title), Image(systemName: systemImage)), nil) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol>(_ title: S, systemImage: String, value: Value, role: TabRole?, @ViewBuilder content: () -> Content) { self.init(value, content(), DefaultTabLabel(Text(title), Image(systemName: systemImage)), role) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol>(_ title: S, image: String, value: Value, @ViewBuilder content: () -> Content) { self.init(value, content(), DefaultTabLabel(Text(title), Image(image)), nil) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol>(_ title: S, image: String, value: Value, role: TabRole?, @ViewBuilder content: () -> Content) { self.init(value, content(), DefaultTabLabel(Text(title), Image(image)), role) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol>(_ title: S, image: ImageResource, value: Value, @ViewBuilder content: () -> Content) { self.init(value, content(), DefaultTabLabel(Text(title), Image(image)), nil) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol>(_ title: S, image: ImageResource, value: Value, role: TabRole?, @ViewBuilder content: () -> Content) { self.init(value, content(), DefaultTabLabel(Text(title), Image(image)), role) }
    nonisolated public init<T: Hashable>(_ title: LocalizedStringKey, systemImage: String, value: T, @ViewBuilder content: () -> Content) where Value == T? { self.init(.some(value), content(), DefaultTabLabel(Text(title), Image(systemName: systemImage)), nil) }
    nonisolated public init<T: Hashable>(_ title: LocalizedStringKey, systemImage: String, value: T, role: TabRole?, @ViewBuilder content: () -> Content) where Value == T? { self.init(.some(value), content(), DefaultTabLabel(Text(title), Image(systemName: systemImage)), role) }
    nonisolated public init<T: Hashable>(_ title: LocalizedStringKey, image: String, value: T, @ViewBuilder content: () -> Content) where Value == T? { self.init(.some(value), content(), DefaultTabLabel(Text(title), Image(image)), nil) }
    nonisolated public init<T: Hashable>(_ title: LocalizedStringKey, image: String, value: T, role: TabRole?, @ViewBuilder content: () -> Content) where Value == T? { self.init(.some(value), content(), DefaultTabLabel(Text(title), Image(image)), role) }
    nonisolated public init<T: Hashable>(_ title: LocalizedStringKey, image: ImageResource, value: T, @ViewBuilder content: () -> Content) where Value == T? { self.init(.some(value), content(), DefaultTabLabel(Text(title), Image(image)), nil) }
    nonisolated public init<T: Hashable>(_ title: LocalizedStringKey, image: ImageResource, value: T, role: TabRole?, @ViewBuilder content: () -> Content) where Value == T? { self.init(.some(value), content(), DefaultTabLabel(Text(title), Image(image)), role) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol, T: Hashable>(_ title: S, systemImage: String, value: T, @ViewBuilder content: () -> Content) where Value == T? { self.init(.some(value), content(), DefaultTabLabel(Text(title), Image(systemName: systemImage)), nil) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol, T: Hashable>(_ title: S, systemImage: String, value: T, role: TabRole?, @ViewBuilder content: () -> Content) where Value == T? { self.init(.some(value), content(), DefaultTabLabel(Text(title), Image(systemName: systemImage)), role) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol, T: Hashable>(_ title: S, image: String, value: T, @ViewBuilder content: () -> Content) where Value == T? { self.init(.some(value), content(), DefaultTabLabel(Text(title), Image(image)), nil) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol, T: Hashable>(_ title: S, image: String, value: T, role: TabRole?, @ViewBuilder content: () -> Content) where Value == T? { self.init(.some(value), content(), DefaultTabLabel(Text(title), Image(image)), role) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol, T: Hashable>(_ title: S, image: ImageResource, value: T, @ViewBuilder content: () -> Content) where Value == T? { self.init(.some(value), content(), DefaultTabLabel(Text(title), Image(image)), nil) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol, T: Hashable>(_ title: S, image: ImageResource, value: T, role: TabRole?, @ViewBuilder content: () -> Content) where Value == T? { self.init(.some(value), content(), DefaultTabLabel(Text(title), Image(image)), role) }
}
/// Where the tabs of a wide window are at first. Tabs can't be rearranged.
public struct AdaptableTabBarPlacement: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), tabBar = Self(name: "tabBar"), sidebar = Self(name: "sidebar")
}
extension View {
    /// Where a window is narrow, tabs are always in the bar at the bottom.
    nonisolated public func defaultTabBarPlacement(_ defaultPlacement: AdaptableTabBarPlacement) -> some View { defaultAdaptableTabBarPlacement(defaultPlacement) }
    nonisolated public func defaultAdaptableTabBarPlacement(_ defaultPlacement: AdaptableTabBarPlacement = .automatic) -> some View { transformEnvironment(\.tabPlacement) { $0.start = defaultPlacement } }
}
public struct TabPlacement: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), pinned = Self(name: "pinned"), sidebarOnly = Self(name: "sidebarOnly") }
/// Where a tab of a wide window was asked to be. Nil where nothing was said.
struct TabPlaces {
    var placement: TabPlacement?, isInBar: Bool?, isInSidebar: Bool?
    func apply(to items: inout [TabItemKey.Item]) {
        for i in items.indices {
            if let placement { items[i].isPinned = placement == .pinned; items[i].isInBar = placement != .sidebarOnly }
            if let isInBar { items[i].isHiddenInBar = !isInBar }
            if isInSidebar == false { items[i].isInBar = false }  // as on iOS 18.0 and 27.2
            if let isInSidebar { items[i].isInSidebar = isInSidebar }
        }
    }
    mutating func show(_ visibility: Visibility, in placements: [AdaptableTabBarPlacement]) {
        guard visibility != .automatic else { return }
        if placements.contains(.tabBar) || placements.contains(.automatic) { isInBar = visibility == .visible }
        if placements.contains(.sidebar) || placements.contains(.automatic) { isInSidebar = visibility == .visible }
    }
}
extension Tab {
    nonisolated public func tabPlacement(_ placement: TabPlacement) -> Self { var tab = self; tab.places.placement = placement; return tab }
    nonisolated public func customizationID(_ id: String) -> Self { var tab = self; tab.customID = id; return tab }
    /// A narrow window has only the bar, at the bottom.
    nonisolated public func defaultVisibility(_ visibility: Visibility, for placements: AdaptableTabBarPlacement...) -> Self { var tab = self; tab.places.show(visibility, in: placements); return tab }
}
extension View {
    nonisolated public func badge(_ count: Int) -> some View { badge(count == 0 ? nil : Text(count, format: .number)) }
    nonisolated public func badge(_ label: LocalizedStringKey?) -> some View { badge(label.map { Text($0) }) }
    @_disfavoredOverload nonisolated public func badge<S: StringProtocol>(_ label: S?) -> some View { badge(label.map { Text($0) }) }
    /// Shown on tabs, and at the end of list rows.
    nonisolated public func badge(_ label: Text?) -> some View { modifier(RowBadge(label: label)).transformPreference(TabItemKey.self) { items in for i in items.indices { items[i].badge = label } } }
    /// Changes nothing.
    nonisolated public func badgeProminence(_ prominence: BadgeProminence) -> some View { environment(\.badgeProminence, prominence) }
}
public struct BadgeProminence: Hashable, Sendable { let name: String; public static let decreased = Self(name: "decreased"), standard = Self(name: "standard"), increased = Self(name: "increased") }
private struct RowBadgeKey: EnvironmentKey { static var defaultValue: RowBadgeLabel? { nil } }
private struct BadgeProminenceKey: EnvironmentKey { static var defaultValue: BadgeProminence { .standard } }
extension EnvironmentValues {
    /// For navigation links, which show it before their arrow.
    var rowBadge: RowBadgeLabel? { get { self[RowBadgeKey.self] } set { self[RowBadgeKey.self] = newValue } }
    public var badgeProminence: BadgeProminence { get { self[BadgeProminenceKey.self] } set { self[BadgeProminenceKey.self] = newValue } }
}
private struct RowBadge: ViewModifier {
    let label: Text?
    @Environment(\.isInList) private var isInList
    @Environment(\.badgeProminence) private var prominence
    func body(content: Content) -> some View {
        let shown = label.map { RowBadgeLabel(label: $0, isRed: prominence == .increased) }
        content.transformEnvironment(\.rowBadge) { if isInList { $0 = shown } }.trait { $0.list.badge = shown }
    }
}
struct RowBadgeLabel: View, @MainActor Equatable {
    let label: Text
    /// For something that needs to be done, from `badgeProminence(.increased)`.
    var isRed = false
    @Environment(\.usesGlass) private var usesGlass
    /// On iOS 27 such a row has the tint, and everything on it is white.
    @Environment(\.isOnChosenRow) private var isOnChosenRow
    static func == (a: Self, b: Self) -> Bool { a.label == b.label && a.isRed == b.isRed }
    var body: some View {
        label.foregroundStyle(isRed || isOnChosenRow && usesGlass ? Color.white : Color.secondary).lineLimit(1)
            .padding(.horizontal, isRed ? 6 : 0).frame(minWidth: isRed ? 24 : nil, minHeight: isRed ? 24 : nil).background { if isRed { Capsule().fill(.red) } }
            // On iOS 18 it doesn't make a row higher.
            .padding(.vertical, isRed && !usesGlass ? -1 : 0).layoutPriority(1)
    }
}

// MARK: - Bar visibility

public struct ToolbarPlacement: Hashable, Sendable {
    enum Bar { case automatic, navigation, tab, bottom, status }
    let bar: Bar
    public static let automatic = Self(bar: .automatic), navigationBar = Self(bar: .navigation), tabBar = Self(bar: .tab), bottomBar = Self(bar: .bottom), statusBar = Self(bar: .status)
}
struct TabBarHiddenKey: PreferenceKey {
    static var defaultValue: Bool { false }
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = nextValue() || value }
}
extension View {
    nonisolated public func toolbarVisibility(_ visibility: Visibility, for bars: ToolbarPlacement...) -> some View { showBars(visibility, bars) }
    nonisolated private func showBars(_ visibility: Visibility, _ bars: [ToolbarPlacement]) -> some View {
        let hides = visibility == .hidden
        return transformPreference(BarKey.self) { if hides, bars.contains(where: { $0.bar == .navigation || $0.bar == .automatic }) { $0.isHidden = true }; if hides, bars.contains(.bottomBar) { $0.hidesBottomBar = true } }
            .transformPreference(TabBarHiddenKey.self) { if hides, bars.contains(.tabBar) { $0 = true } }
            .transformPreference(StatusBarKey.self) { if hides, bars.contains(.statusBar) { $0.isHidden = true } }
    }
    nonisolated public func toolbar(_ visibility: Visibility, for bars: ToolbarPlacement...) -> some View { showBars(visibility, bars.isEmpty ? [.automatic] : bars) }
}

// MARK: - The small tab bar and its accessory

public struct TabBarMinimizeBehavior: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), never = Self(name: "never"), onScrollDown = Self(name: "onScrollDown"), onScrollUp = Self(name: "onScrollUp")
    var isEnabled: Bool { self == .onScrollDown || self == .onScrollUp }
}
/// Navigation bars never shrink here, so the choices for them change nothing.
public struct ToolbarMinimizationBehavior: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), never = Self(name: "never"), onScrollDown = Self(name: "onScrollDown"), onScrollUp = Self(name: "onScrollUp")
}
extension View {
    nonisolated public func toolbarMinimizationBehavior(_ behavior: ToolbarMinimizationBehavior, for bars: ToolbarPlacement...) -> some View {
        if behavior == .onScrollDown || behavior == .onScrollUp { NotYet.note("Navigation bars that shrink while scrolling keep their size.") }
        return self
    }
    /// They only matter for a bar that shrinks.
    nonisolated public func toolbarMinimizationRestoration(_ restoration: ToolbarMinimizationRestoration, for bars: ToolbarPlacement...) -> some View { self }
    nonisolated public func toolbarMinimizationSafeAreaAdjustment(_ adjustment: ToolbarMinimizationSafeAreaAdjustment, for bars: ToolbarPlacement...) -> some View { self }
}
public struct ToolbarMinimizationRestoration: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), atScrollEdge = Self(name: "atScrollEdge")
}
public struct ToolbarMinimizationSafeAreaAdjustment: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), enabled = Self(name: "enabled"), disabled = Self(name: "disabled")
}
public enum TabViewBottomAccessoryPlacement: Hashable, Sendable { case inline, expanded }
private struct MinimizeKey: EnvironmentKey { static var defaultValue: TabBarMinimizeBehavior { .automatic } }
private struct AccessoryKey: EnvironmentKey { static var defaultValue: AnyView? { nil } }
private struct AccessoryPlacementKey: EnvironmentKey { static var defaultValue: TabViewBottomAccessoryPlacement? { nil } }
extension EnvironmentValues {
    var tabBarMinimizeBehavior: TabBarMinimizeBehavior { get { self[MinimizeKey.self] } set { self[MinimizeKey.self] = newValue } }
    var tabAccessory: AnyView? { get { self[AccessoryKey.self] } set { self[AccessoryKey.self] = newValue } }
    public internal(set) var tabViewBottomAccessoryPlacement: TabViewBottomAccessoryPlacement? { get { self[AccessoryPlacementKey.self] } set { self[AccessoryPlacementKey.self] = newValue } }
}
extension View {
    /// When the tab bar shrinks to one button. Only in the iOS 27 look.
    nonisolated public func tabBarMinimizeBehavior(_ behavior: TabBarMinimizeBehavior) -> some View { environment(\.tabBarMinimizeBehavior, behavior) }
    /// A view on glass above the tab bar, or between its parts while the bar is small. Only in the iOS 27 look.
    nonisolated public func tabViewBottomAccessory<C: View>(@ViewBuilder content: () -> C) -> some View { environment(\.tabAccessory, AnyView(content())) }
    nonisolated public func tabViewBottomAccessory<C: View>(isEnabled: Bool, @ViewBuilder content: () -> C) -> some View { environment(\.tabAccessory, isEnabled ? AnyView(content()) : nil) }
}

// MARK: - Bar backgrounds and the window's look

extension View {
    /// Sets the look of the whole window, or of the sheet that the view is in.
    nonisolated public func preferredColorScheme(_ scheme: ColorScheme?) -> some View { preference(key: PreferredColorSchemeKey.self, value: scheme) }
}
/// What the window as a whole follows.
public struct PreferredColorSchemeKey: PreferenceKey {
    public static var defaultValue: ColorScheme? { nil }
    public static func reduce(value: inout ColorScheme?, nextValue: () -> ColorScheme?) { value = value ?? nextValue() }
}

// MARK: - Groups of tabs

/// Groups tabs under a title in a sidebar. A phone has a tab bar, which shows the tabs without the title.
public struct TabSection<Header: View, Content: View>: View {
    let content: Content, header: Header
    var hasTitle = Header.self != EmptyView.self, places = TabPlaces()
    @State private var id = Int.random(in: 1...Int.max)
    @_disfavoredOverload nonisolated public init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Header) { (self.content, self.header) = (content(), header()) }
    @_disfavoredOverload nonisolated public init(@ViewBuilder content: () -> Content) where Header == EmptyView { (self.content, header) = (content(), EmptyView()) }
    @_disfavoredOverload nonisolated public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) where Header == Text { (self.content, header) = (content(), Text(title)) }
    @_disfavoredOverload nonisolated public init<S: StringProtocol>(_ title: S, @ViewBuilder content: () -> Content) where Header == Text { (self.content, header) = (content(), Text(title)) }
    // What the builder makes of several tabs is known to hold tabs, so that the section can be hidden like one of them. The builder of views is for tabs it can't take.
    nonisolated public init<V: Hashable>(@TabContentBuilder<V> content: () -> Content, @ViewBuilder header: () -> Header) where Content: TabContent, Content.TabValue == V { (self.content, self.header) = (content(), header()) }
    nonisolated public init<V: Hashable>(@TabContentBuilder<V> content: () -> Content) where Header == EmptyView, Content: TabContent, Content.TabValue == V { (self.content, header) = (content(), EmptyView()) }
    nonisolated public init<V: Hashable>(_ title: LocalizedStringKey, @TabContentBuilder<V> content: () -> Content) where Header == Text, Content: TabContent, Content.TabValue == V { (self.content, header) = (content(), Text(title)) }
    @_disfavoredOverload nonisolated public init<V: Hashable, S: StringProtocol>(_ title: S, @TabContentBuilder<V> content: () -> Content) where Header == Text, Content: TabContent, Content.TabValue == V { (self.content, header) = (content(), Text(title)) }
    public var body: some View {
        let section = TabItemKey.Section(id: id, title: hasTitle ? AnyView(header) : nil)
        content.transformPreference(TabItemKey.self) { for i in $0.indices { $0[i].section = section }; places.apply(to: &$0) }
    }
    nonisolated public func customizationID(_ id: String) -> Self { self }
    nonisolated public func tabPlacement(_ placement: TabPlacement) -> Self { var section = self; section.places.placement = placement; return section }
}
/// Which tabs an app hides in the sidebar. Nobody can rearrange them here, so what people would change stays as it is.
public struct TabViewCustomization: Equatable, Codable, Sendable {
    var tabs: [String: TabCustomization] = [:]
    public init() {}
    public mutating func resetSectionOrder() {}
    public mutating func resetVisibility() { tabs = [:] }
    public struct TabCustomization: Equatable, Codable, Sendable {
        var isShown: Bool?
        public var sidebarVisibility: Visibility { get { isShown.map { $0 ? .visible : .hidden } ?? .automatic } set { isShown = newValue == .automatic ? nil : newValue == .visible } }
        public var tabBarVisibility: Visibility { .automatic }
    }
    public struct SectionCustomization: Equatable, Codable, Sendable {
        public var tabOrder: [String]? { nil }
        public mutating func resetTabOrder() {}
    }
    public subscript(tab id: String) -> TabCustomization { get { tabs[id] ?? TabCustomization() } set { tabs[id] = newValue.isShown == nil ? nil : newValue } }
    public subscript(section id: String) -> SectionCustomization { get { SectionCustomization() } set {} }
    func apply(to items: inout [TabItemKey.Item]) {
        for i in items.indices { if let id = items[i].customID, let isShown = tabs[id]?.isShown { items[i].isInSidebar = isShown } }
    }
}
extension AppStorage where Value == TabViewCustomization {
    public init(wrappedValue: Value = TabViewCustomization(), _ key: String, store: UserDefaults? = nil) {
        self.init(key: key, store: store, read: { store, key in store.data(forKey: key).flatMap { try? JSONDecoder().decode(Value.self, from: $0) } ?? wrappedValue }, write: { $0.set(try? JSONEncoder().encode($2), forKey: $1) })
    }
}
extension SceneStorage where Value == TabViewCustomization {
    public init(wrappedValue: Value = TabViewCustomization(), _ key: String, store: UserDefaults? = nil) { self.init(AppStorage(wrappedValue: wrappedValue, key, store: store ?? Self.store)) }
}
private struct TabCustomizationKey: EnvironmentKey { static var defaultValue: TabViewCustomization? { nil } }
extension EnvironmentValues { var tabCustomization: TabViewCustomization? { get { self[TabCustomizationKey.self] } set { self[TabCustomizationKey.self] = newValue } } }
extension View {
    nonisolated public func tabViewCustomization(_ customization: Binding<TabViewCustomization>?) -> some View { environment(\.tabCustomization, customization?.wrappedValue) }
    nonisolated public func tabViewSidebarHeader<V: View>(@ViewBuilder content: () -> V) -> some View { let content = AnyView(content()); return transformEnvironment(\.tabSidebar) { $0.header = content } }
    nonisolated public func tabViewSidebarFooter<V: View>(@ViewBuilder content: () -> V) -> some View { let content = AnyView(content()); return transformEnvironment(\.tabSidebar) { $0.footer = content } }
    nonisolated public func tabViewSidebarBottomBar<V: View>(@ViewBuilder content: () -> V) -> some View { let content = AnyView(content()); return transformEnvironment(\.tabSidebar) { $0.bottomBar = content } }
}
