import Foundation

/// One tab of a `TabView`.
public struct Tab<Value: Hashable, Content: View, Label: View>: View {
    let value: Value?, content: Content, label: Label
    public init(value: Value, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (self.value, self.content, self.label) = (value, content(), label()) }
    public var body: some View {
        let item = content.tabItem { label }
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
