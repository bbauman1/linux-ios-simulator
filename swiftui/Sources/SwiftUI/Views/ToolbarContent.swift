import Foundation

// Toolbar content written by an app, with a `body` and properties such as `@Environment` and `@State`.
//
// Its items are only known once it stands somewhere in the view tree, so it is placed behind the view
// that has the toolbar, as an empty view that reports the items.

@MainActor @preconcurrency public protocol ToolbarContent {
    associatedtype Body: ToolbarContent
    @ToolbarContentBuilder var body: Body { get }
    var _entries: _ToolbarEntries { get }
}
extension Never: ToolbarContent { public var _entries: _ToolbarEntries { .init(list: []) } }
extension ToolbarContent {
    public var _entries: _ToolbarEntries {
        .init(list: [ToolbarEntry(placement: .automatic, content: AnyView(ToolbarContentHost(content: .init(value: self))), isCustom: true)])
    }
}
extension ToolbarContent where Body == Never {
    public var body: Never { fatalError("This toolbar content has no body.") }
}
/// Content that people can rearrange on a Mac or iPad. A phone shows it as it is.
public protocol CustomizableToolbarContent: ToolbarContent {}
extension ToolbarItem: CustomizableToolbarContent {}
extension View {
    nonisolated public func toolbar<C: CustomizableToolbarContent>(id: String, @ToolbarContentBuilder content: () -> C) -> some View { toolbar(content: content) }
}
extension ToolbarItem {
    /// An item that people could move in a bar they can customize. Bars here can't be customized, so the name isn't used.
    public init(id: String, placement: ToolbarItemPlacement = .automatic, showsByDefault: Bool = true, @ViewBuilder content: () -> Content) where ID == String {
        (self.id, self.placement, self.content) = (id, placement, content())
    }
}
extension ToolbarItem: Identifiable where ID: Hashable {}
extension ToolbarItemGroup: CustomizableToolbarContent {}
extension ToolbarSpacer: CustomizableToolbarContent {}
extension Group: ToolbarContent where Content: ToolbarContent {
    public init(@ToolbarContentBuilder content: () -> Content) { self.init(_content: content()) }
    public var _entries: _ToolbarEntries { _content._entries }
}
extension Group: CustomizableToolbarContent where Content: CustomizableToolbarContent {}
extension _ToolbarList: CustomizableToolbarContent {}

/// A menu that opens from the small title of a screen.
public struct ToolbarTitleMenu<Content: View>: ToolbarContent, CustomizableToolbarContent {
    public typealias Body = Never
    let content: Content
    public init(@ViewBuilder content: () -> Content) { self.content = content() }
    public init() where Content == EmptyView { content = EmptyView() }
    public var _entries: _ToolbarEntries {
        if Content.self == EmptyView.self { return .init(list: []) }
        return .init(list: [ToolbarEntry(placement: .automatic, content: AnyView(Color.clear.allowsHitTesting(false).toolbarTitleMenu { content }), isCustom: true)])
    }
}
/// Items that the system adds by itself. They keep their usual places here.
public struct ToolbarDefaultItemKind: Hashable, Sendable {
    let name: String
    public static let search = Self(name: "search"), sidebarToggle = Self(name: "sidebarToggle"), title = Self(name: "title")
}
public struct DefaultToolbarItem: ToolbarContent, CustomizableToolbarContent {
    public typealias Body = Never
    public init(kind: ToolbarDefaultItemKind, placement: ToolbarItemPlacement = .automatic) {}
    public var _entries: _ToolbarEntries { .init(list: []) }
}
public struct ToolbarItemAxisBehavior: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), horizontalOnly = Self(name: "horizontalOnly"), verticalPreferred = Self(name: "verticalPreferred")
}
extension ToolbarContent {
    /// The bars of a phone are all horizontal, so every item can appear in them.
    nonisolated public func axisBehavior(_ behavior: ToolbarItemAxisBehavior) -> some ToolbarContent { self }
    /// Which items stay when a bar gets too narrow. All of them stay here.
    nonisolated public func visibilityPriority(_ priority: ToolbarItemVisibilityPriority) -> some ToolbarContent { self }
}
extension CustomizableToolbarContent {
    nonisolated public func axisBehavior(_ behavior: ToolbarItemAxisBehavior) -> some CustomizableToolbarContent { self }
    nonisolated public func visibilityPriority(_ priority: ToolbarItemVisibilityPriority) -> some CustomizableToolbarContent { self }
}
public struct ToolbarItemVisibilityPriority: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), low = Self(name: "low"), high = Self(name: "high")
}
/// Actions behind the button with three dots, at the end of the bar.
public struct ToolbarOverflowMenu<Content: View>: ToolbarContent, CustomizableToolbarContent {
    public typealias Body = Never
    let content: Content
    public init(@ViewBuilder content: () -> Content) { self.content = content() }
    public var _entries: _ToolbarEntries {
        ToolbarItem(placement: .topBarTrailing) { Menu { content } label: { Label("More", systemImage: "ellipsis").labelStyle(.iconOnly) } }._entries
    }
}
/// Whether a device with a bar on its side uses it. No device here has one.
public struct ToolbarVerticalBehavior: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), disabled = Self(name: "disabled")
}
extension View { nonisolated public func toolbarVerticalBehavior(_ behavior: ToolbarVerticalBehavior) -> some View { self } }
/// What a bar on the side leaves out first when there is too little room.
public struct ToolbarVerticalCompressionBehavior: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), prefersToolbarItems = Self(name: "prefersToolbarItems"), prefersTabBar = Self(name: "prefersTabBar")
}
extension View { nonisolated public func toolbarVerticalCompressionBehavior(_ behavior: ToolbarVerticalCompressionBehavior) -> some View { self } }
extension EnvironmentValues {
    /// The side of a vertical bar: always `nil`, as on every device without one.
    public var toolbarVerticalEdge: HorizontalEdge? { nil }
}

/// Lets the properties inside `value` find their storage.
private struct ToolbarContentBox<C: ToolbarContent>: DynamicPropertyBox { var value: C }
private struct ToolbarContentHost<C: ToolbarContent>: View {
    let content: ToolbarContentBox<C>
    var body: some View { Color.clear.allowsHitTesting(false).toolbarEntries(content.value.body._entries.list) }
}

extension View {
    nonisolated func toolbarEntries(_ entries: [ToolbarEntry]) -> some View { modifier(ToolbarEntries(entries: entries)) }
}
private struct ToolbarEntries: ViewModifier {
    let entries: [ToolbarEntry]
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.tint) private var tint
    @Environment(\.tintColor) private var tintColor
    func body(content: Content) -> some View {
        // On glass, buttons have the tint of the page that they come with, and none without one. Measured on iOS 27.2.
        let own = usesGlass && tint?.isAccent == false ? tint.map { ($0, tintColor) } : nil
        // With an app's own content among them, all go through the background, which keeps their order.
        let hasCustom = entries.contains(where: \.isCustom), direct: [ToolbarEntry] = hasCustom ? [] : entries.map { (entry: ToolbarEntry) -> ToolbarEntry in var entry = entry; entry.tint = own; return entry }
        let bar = direct.filter { $0.placement.side != .keyboard }, keyboard = direct.filter { $0.placement.side == .keyboard }
        return content.transformPreference(BarKey.self) { value in
                // Which views they came with, from the innermost out.
                let layer = (value.items.last?.layer ?? 0) + 1
                value.items += bar.map { var entry = $0; entry.layer = layer; return entry }
            }
            .transformPreference(KeyboardBarKey.self) { $0 += keyboard }
            .background {
                ForEach(Array((hasCustom ? entries : []).enumerated()), id: \.element.place) { _, entry in
                    if entry.isCustom { entry.content } else { AnyView(Color.clear.allowsHitTesting(false).toolbarEntries([entry])) }
                }
            }
    }
}
