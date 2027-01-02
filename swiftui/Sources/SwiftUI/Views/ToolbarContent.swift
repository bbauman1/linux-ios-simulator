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
@MainActor @preconcurrency public protocol CustomizableToolbarContent: ToolbarContent {}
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
    @_disfavoredOverload public init(@ToolbarContentBuilder content: () -> Content) { self.init(_content: content()) }
    public var _entries: _ToolbarEntries { _content._entries }
}
extension Group: CustomizableToolbarContent where Content: CustomizableToolbarContent {}
extension _ToolbarList: CustomizableToolbarContent {}

extension ForEach: ToolbarContent where Content: ToolbarContent {
    public var _entries: _ToolbarEntries { .init(list: data.flatMap { content($0)._entries.list }) }
    @_disfavoredOverload public init(_ data: Data, id: KeyPath<Data.Element, ID>, @ToolbarContentBuilder content: @escaping (Data.Element) -> Content) { self.init(data: data, content: content, id: { $0[keyPath: id] }) }
    @_disfavoredOverload public init(_ data: Data, @ToolbarContentBuilder content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID { self.init(data: data, content: content, id: { $0.id }) }
    @_disfavoredOverload public init(_ data: Range<Int>, @ToolbarContentBuilder content: @escaping (Int) -> Content) where Data == Range<Int>, ID == Int { self.init(data: data, content: content, id: { $0 }) }
}
extension ForEach: CustomizableToolbarContent where Content: CustomizableToolbarContent {}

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
    /// Whether items may go to a bar at the side, which only a folding iPhone has.
    nonisolated public func axisBehavior(_ behavior: ToolbarItemAxisBehavior) -> some ToolbarContent { MainActor.assumeIsolated { changing { $0.axis = behavior } } }
    /// Which items stay when a bar at the side has too little room. Other bars show all of them.
    nonisolated public func visibilityPriority(_ priority: ToolbarItemVisibilityPriority) -> some ToolbarContent { MainActor.assumeIsolated { changing { $0.priority = priority } } }
}
extension CustomizableToolbarContent {
    nonisolated public func axisBehavior(_ behavior: ToolbarItemAxisBehavior) -> some CustomizableToolbarContent { MainActor.assumeIsolated { changing { $0.axis = behavior } } }
    nonisolated public func visibilityPriority(_ priority: ToolbarItemVisibilityPriority) -> some CustomizableToolbarContent { MainActor.assumeIsolated { changing { $0.priority = priority } } }
}
extension ToolbarContent {
    /// Leaves the items out while `hidden` is true.
    nonisolated public func hidden(_ hidden: Bool = true) -> some ToolbarContent { MainActor.assumeIsolated { _ToolbarList(_entries: hidden ? .init(list: []) : _entries) } }
}
extension CustomizableToolbarContent {
    nonisolated public func hidden(_ hidden: Bool = true) -> some CustomizableToolbarContent { MainActor.assumeIsolated { _ToolbarList(_entries: hidden ? .init(list: []) : _entries) } }
    /// What people may do with an item when they rearrange a bar. Nobody can do that here.
    nonisolated public func customizationBehavior(_ behavior: ToolbarCustomizationBehavior) -> some CustomizableToolbarContent { self }
    /// Items that start hidden don't show, because nobody can add them here. With `alwaysAvailable` they are behind the button with three dots.
    public func defaultCustomization(_ defaultVisibility: Visibility = .automatic, options: ToolbarCustomizationOptions = []) -> some CustomizableToolbarContent {
        guard defaultVisibility == .hidden else { return _ToolbarList(_entries: _entries) }
        guard options.contains(.alwaysAvailable) else { return _ToolbarList(_entries: .init(list: [])) }
        return changing { $0.placement = .secondaryAction }
    }
}
public struct ToolbarCustomizationBehavior: Hashable, Sendable {
    let name: String
    public static var `default`: Self { Self(name: "default") }
    public static var reorderable: Self { Self(name: "reorderable") }
    public static var disabled: Self { Self(name: "disabled") }
}
public struct ToolbarCustomizationOptions: OptionSet, Sendable {
    public var rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static var alwaysAvailable: Self { Self(rawValue: 1) }
}
/// Items with a name for all of them. In a menu, such as the one behind the three dots, they are in a menu of their own.
public struct LabeledToolbarItemGroupContent<Content: View, Label: View>: View {
    let content: Content, label: Label
    @Environment(\.isInMenu) private var isInMenu
    public var body: some View { if isInMenu { Menu { content } label: { label } } else { content } }
}
extension ToolbarItemGroup {
    public init<C: View, L: View>(placement: ToolbarItemPlacement = .automatic, @ViewBuilder content: () -> C, @ViewBuilder label: () -> L) where Content == LabeledToolbarItemGroupContent<C, L> {
        self.init(placement: placement) { LabeledToolbarItemGroupContent(content: content(), label: label()) }
    }
}
public struct ToolbarTitleAlignment: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), leading = Self(name: "leading"), center = Self(name: "center")
}
extension View {
    /// Where the small title of a bar is.
    nonisolated public func toolbarTitleAlignment(_ alignment: ToolbarTitleAlignment) -> some View { transformPreference(BarKey.self) { $0.titleAlignment = alignment }.environment(\.toolbarTitleAlignment, alignment) }
}
public struct ToolbarContainerBehavior: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), local = Self(name: "local")
}
extension View {
    /// Every navigation stack here draws its own bars, as with `local`.
    nonisolated public func toolbarContainerBehavior(_ behavior: ToolbarContainerBehavior) -> some View { self }
}
public struct ToolbarItemVisibilityPriority: Hashable, Sendable {
    /// Three steps for each of the system's own: just below it, itself, and just above it.
    let step: Int
    init(step: Int) { self.step = step }
    public static let low = Self(step: 0), automatic = Self(step: 3), high = Self(step: 6)
    public init(higherThan other: Self) { step = other.step % 3 == 0 ? other.step + 1 : other.step }
    public init(lowerThan other: Self) { step = other.step % 3 == 0 ? other.step - 1 : other.step }
}
/// Actions behind the button with three dots, at the end of the bar.
public struct ToolbarOverflowMenu<Content: View>: ToolbarContent, CustomizableToolbarContent {
    public typealias Body = Never
    let content: Content
    public init(@ViewBuilder content: () -> Content) { self.content = content() }
    public var _entries: _ToolbarEntries {
        var entries = ToolbarItem(placement: .topBarTrailing) { Menu { content } label: { Label("More", systemImage: "ellipsis").labelStyle(.iconOnly) } }._entries.list
        entries[0].overflow = AnyView(content)
        return .init(list: entries)
    }
}
extension View {
    /// Actions behind the button with three dots, at the end of the bar.
    public func toolbarOverflowMenu<C: View>(@ViewBuilder content: () -> C) -> some View { let content = content(); return toolbar { ToolbarItemGroup(placement: .secondaryAction) { content } } }
}
/// Whether a folding iPhone has its bar at the side.
public struct ToolbarVerticalBehavior: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), disabled = Self(name: "disabled")
}
extension View {
    /// Holds for the views inside, and for the bars around them.
    nonisolated public func toolbarVerticalBehavior(_ behavior: ToolbarVerticalBehavior) -> some View {
        transformEnvironment(\.barsStayHorizontal) { $0 = $0 || behavior == .disabled }
            .transformPreference(BarKey.self) { $0.staysHorizontal = $0.staysHorizontal || behavior == .disabled }.transformPreference(StaysHorizontalKey.self) { $0 = $0 || behavior == .disabled }
    }
}
/// What a bar on the side leaves out first when there is too little room. Here that is always the toolbar's items, as by default.
public struct ToolbarVerticalCompressionBehavior: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), prefersToolbarItems = Self(name: "prefersToolbarItems"), prefersTabBar = Self(name: "prefersTabBar")
}
extension View { nonisolated public func toolbarVerticalCompressionBehavior(_ behavior: ToolbarVerticalCompressionBehavior) -> some View { self } }
extension EnvironmentValues {
    /// The side of a vertical bar. It is at the right in every language. Only a folding iPhone has one.
    public var toolbarVerticalEdge: HorizontalEdge? { hasSideBar ? layoutDirection == .rightToLeft ? .leading : .trailing : nil }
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
    @Environment(\.handedOn) private var handed
    func body(content: Content) -> some View {
        // On glass, buttons have the tint of the page that they come with, and none without one. Measured on iOS 27.2.
        let own = usesGlass && tint?.isAccent == false ? tint.map { ($0, tintColor) } : nil
        // With an app's own content among them, all go through the background, which keeps their order.
        let hasCustom = entries.contains(where: \.isCustom), direct: [ToolbarEntry] = hasCustom ? [] : entries.map { (entry: ToolbarEntry) -> ToolbarEntry in var entry = entry; (entry.tint, entry.content) = (own, AnyView(entry.content.taking(handed))); return entry }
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
