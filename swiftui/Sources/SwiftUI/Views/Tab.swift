import Foundation

/// One tab of a `TabView`.
public struct Tab<Value: Hashable, Content: View, Label: View>: View {
    let value: Value?, content: Content, label: Label
    var role: TabRole?
    public init(value: Value, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (self.value, self.content, self.label) = (value, content(), label()) }
    public var body: some View {
        let item = content.tabItem { label }.transformPreference(TabItemKey.self) { items in if role == .search { for i in items.indices { items[i].isSearch = true } } }
        if let value { item.tag(value) } else { item }
    }
}
extension Tab where Value == Never {
    public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (value, self.content, self.label) = (nil, content(), label()) }
}
extension Tab where Value == Never, Label == SwiftUI.Label<Text, Image> {
    public init(_ title: LocalizedStringKey, systemImage: String, @ViewBuilder content: () -> Content) { self.init(content: content) { SwiftUI.Label(title, systemImage: systemImage) } }
}
extension Tab where Label == SwiftUI.Label<Text, Image> {
    public init(_ title: LocalizedStringKey, systemImage: String, value: Value, @ViewBuilder content: () -> Content) { self.init(value: value, content: content) { SwiftUI.Label(title, systemImage: systemImage) } }
}
public struct TabRole: Hashable, Sendable { let name: String; public static let search = Self(name: "search") }
extension Tab where Value == Never, Label == SwiftUI.Label<Text, Image> {
    public init(role: TabRole?, @ViewBuilder content: () -> Content) { self.init("Search", systemImage: "magnifyingglass", content: content); self.role = role }
    public init(_ title: LocalizedStringKey, systemImage: String, role: TabRole?, @ViewBuilder content: () -> Content) { self.init(title, systemImage: systemImage, content: content); self.role = role }
}
extension Tab where Label == SwiftUI.Label<Text, Image> {
    public init(value: Value, role: TabRole?, @ViewBuilder content: () -> Content) { self.init("Search", systemImage: "magnifyingglass", value: value, content: content); self.role = role }
    public init(_ title: LocalizedStringKey, systemImage: String, value: Value, role: TabRole?, @ViewBuilder content: () -> Content) { self.init(title, systemImage: systemImage, value: value, content: content); self.role = role }
}
extension View {
    public func badge(_ count: Int) -> some View { badge(count == 0 ? nil : Text(verbatim: "\(count)")) }
    public func badge(_ label: LocalizedStringKey?) -> some View { badge(label.map { Text($0) }) }
    /// Shown on tabs. List rows do not show theirs yet.
    public func badge(_ label: Text?) -> some View { transformPreference(TabItemKey.self) { items in for i in items.indices { items[i].badge = label } } }
}

// MARK: - Bar visibility

public struct ToolbarPlacement: Hashable, Sendable {
    enum Bar { case automatic, navigation, tab, bottom }
    let bar: Bar
    public static let automatic = Self(bar: .automatic), navigationBar = Self(bar: .navigation), tabBar = Self(bar: .tab), bottomBar = Self(bar: .bottom)
}
struct TabBarHiddenKey: PreferenceKey {
    static var defaultValue: Bool { false }
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = nextValue() || value }
}
extension View {
    public func toolbarVisibility(_ visibility: Visibility, for bars: ToolbarPlacement...) -> some View {
        let hides = visibility == .hidden
        return transformPreference(BarKey.self) { if hides, bars.contains(where: { $0.bar != .tab && $0.bar != .bottom }) { $0.isHidden = true } }
            .transformPreference(TabBarHiddenKey.self) { if hides, bars.contains(.tabBar) { $0 = true } }
    }
    public func toolbar(_ visibility: Visibility, for bars: ToolbarPlacement...) -> some View { toolbarVisibility(visibility, for: bars.first ?? .automatic) }
}

// MARK: - The small tab bar and its accessory

public struct TabBarMinimizeBehavior: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), never = Self(name: "never"), onScrollDown = Self(name: "onScrollDown"), onScrollUp = Self(name: "onScrollUp")
    var isEnabled: Bool { self == .onScrollDown || self == .onScrollUp }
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
    public func tabBarMinimizeBehavior(_ behavior: TabBarMinimizeBehavior) -> some View { environment(\.tabBarMinimizeBehavior, behavior) }
    /// A view on glass above the tab bar, or between its parts while the bar is small. Only in the iOS 27 look.
    public func tabViewBottomAccessory<C: View>(@ViewBuilder content: () -> C) -> some View { environment(\.tabAccessory, AnyView(content())) }
    public func tabViewBottomAccessory<C: View>(isEnabled: Bool, @ViewBuilder content: () -> C) -> some View { environment(\.tabAccessory, isEnabled ? AnyView(content()) : nil) }
}
