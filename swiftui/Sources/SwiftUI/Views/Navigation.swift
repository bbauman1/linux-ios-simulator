import Foundation

public struct NavigationPath: Equatable {
    var values: [AnyHashable] = []
    public init() {}
    public init<S: Sequence>(_ elements: S) where S.Element: Hashable { values = elements.map { AnyHashable($0) } }
    public init(_ codable: CodableRepresentation) { values = codable.values.map { $0 as! AnyHashable } }
    /// The path as data, or `nil` if one of its values can't be encoded.
    public var codable: CodableRepresentation? {
        let encodable = values.compactMap { $0.base as? any Codable & Hashable }
        return encodable.count == values.count ? CodableRepresentation(values: encodable) : nil
    }
    /// Pairs of a type's name and its value as JSON text, the last one first.
    public struct CodableRepresentation: Codable, Equatable {
        let values: [any Codable & Hashable]
        init(values: [any Codable & Hashable]) { self.values = values }
        public static func == (a: Self, b: Self) -> Bool { a.values.map { $0 as! AnyHashable } == b.values.map { $0 as! AnyHashable } }
        public init(from decoder: any Decoder) throws {
            var list = try decoder.unkeyedContainer(), found: [any Codable & Hashable] = []
            while !list.isAtEnd {
                let name = try list.decode(String.self), text = try list.decode(String.self)
                guard let type = _typeByName(name) as? any (Codable & Hashable).Type else { throw DecodingError.dataCorruptedError(in: list, debugDescription: "\(name) is not a type of this app") }
                found.insert(try JSONDecoder().decode(type, from: Data(text.utf8)), at: 0)
            }
            values = found
        }
        public func encode(to encoder: any Encoder) throws {
            var list = encoder.unkeyedContainer()
            for value in values.reversed() {
                try list.encode(_mangledTypeName(type(of: value)) ?? String(reflecting: type(of: value)))
                try list.encode(String(decoding: try JSONEncoder().encode(value), as: UTF8.self))
            }
        }
    }
    public var count: Int { values.count }
    public var isEmpty: Bool { values.isEmpty }
    public mutating func append<V: Hashable>(_ value: V) { values.append(AnyHashable(value)) }
    public mutating func removeLast(_ count: Int = 1) { values.removeLast(count) }
}

/// One pushed screen: a value to look up in the registered destinations, or a view.
struct NavigationEntry: Identifiable {
    enum Target { case value(AnyHashable), view(AnyView) }
    let id: Int
    let target: Target
    /// Tells the link that opened this that it was closed.
    var onPop: (@MainActor () -> Void)?
}
/// The stack sets both anew with each update. As one object it stays the same in the environment, so that the screens needn't update.
@MainActor final class Navigator {
    nonisolated init() {}
    /// Shows a screen and gives the number that `remove` takes.
    var push: @MainActor (NavigationEntry.Target, _ onPop: (@MainActor () -> Void)?) -> Int = { _, _ in 0 }
    var remove: @MainActor (Int) -> Void = { _ in }
}
private struct NavigatorKey: EnvironmentKey { static var defaultValue: Navigator? { nil } }
extension EnvironmentValues { var navigator: Navigator? { get { self[NavigatorKey.self] } set { self[NavigatorKey.self] = newValue } } }

/// Builds the screen for a pushed value. The revision changes when the declaring view ran again.
struct NavigationDestination { let revision: Int, make: (AnyHashable) -> AnyView }
struct DestinationKey: PreferenceKey {
    static var defaultValue: [ObjectIdentifier: NavigationDestination] { [:] }
    static func reduce(value: inout [ObjectIdentifier: NavigationDestination], nextValue: () -> [ObjectIdentifier: NavigationDestination]) { value.merge(nextValue()) { a, _ in a } }
}
typealias NavigationBarItemTitleDisplayMode = NavigationBarItem.TitleDisplayMode
public struct ToolbarTitleDisplayMode: Sendable {
    let kind: NavigationBarItemTitleDisplayMode
    /// A large title in the row of the buttons, at the start.
    var isInlineLarge = false
    public static let automatic = Self(kind: .automatic), inline = Self(kind: .inline), large = Self(kind: .large), inlineLarge = Self(kind: .inline, isInlineLarge: true)
}
public struct NavigationBarItem { public enum TitleDisplayMode: Hashable, Sendable { case automatic, inline, large } }
struct BarContent {
    var title: Text?
    /// Under the title, from iOS 26 on.
    var subtitle: Text?
    var mode = NavigationBarItemTitleDisplayMode.automatic, hasInlineLargeTitle = false
    var items: [ToolbarEntry] = []
    var isHidden = false, hidesBack = false, hidesSplitToggle = false
    /// `toolbar(removing: .title)`: the page still has its title, for the next page's back button.
    var hidesTitle = false
    var titleAlignment = ToolbarTitleAlignment.automatic
    var asShown: Self { var it = self; if hidesTitle { it.title = nil }; return it }
    /// The bar at the bottom, for `ToolbarItem(placement: .bottomBar)`.
    var hidesBottomBar = false, bottomBackground: AnyShapeStyle?, bottomVisibility = Visibility.automatic
    var search: SearchContent?
    /// Opens from the small title.
    var titleMenu: AnyView?
    /// The app's own variable for the title. The small title's menu then has a button to rename it.
    var renames: Binding<String>?
    /// The document on the screen, to share from that menu.
    var document: AnyView?
    /// Shown over the content while someone searches.
    var suggestions: AnyView?
    /// The choice below the search field.
    var scopes: SearchScopes?
    /// The content's headers stay under the bar and continue its look.
    var hasPinnedHeaders = false
    /// The title is at the leading end, and the secondary actions are in the middle, where there is room.
    var isEditor = false
    /// `toolbarVerticalBehavior(.disabled)`.
    var staysHorizontal = false
    /// The buttons are in a bar at the side, and the title is at the start of this one.
    var isBesideSideBar = false
    /// The content is a grouped list, whose background continues under the bar.
    var isGrouped = false
    /// Whether the content fades out under the bar, instead of being veiled by it.
    var hasSoftEdge: Bool?
    var background: AnyShapeStyle?, backgroundVisibility = Visibility.automatic
    var scheme: ColorScheme?, bottomScheme: ColorScheme?
    /// On an iPad with iOS 18 the field is in the bar, beside the buttons.
    func hasInlineSearch(isPad: Bool, _ sizeClass: UserInterfaceSizeClass?) -> Bool { hasPrincipalSearch || isPad && sizeClass == .regular && search.map { !$0.placement.isDrawer } == true }
    var hasPrincipalSearch: Bool { search?.placement.isPrincipal == true }
    /// Nothing asks for a bar. The first screen then has none, and its content starts below the status bar.
    var hasNothing: Bool {
        title?.isBlank != false && subtitle == nil && search == nil && scopes == nil && titleMenu == nil && backgroundVisibility != .visible
            && items.allSatisfy { $0.placement.side == .bottom }
    }
    func hasItem(_ side: ToolbarItemPlacement.Side) -> Bool { items.contains { $0.placement.side == side } }
    var hasLargeSubtitle: Bool { subtitle != nil || hasItem(.largeSubtitle) }
    /// Without a mode of its own a page has the one of the page before it, and the first page is large.
    @MainActor func isLarge(after previous: TitleCollapse?) -> Bool { mode == .large || mode == .automatic && previous?.asksForLarge != false }
}
struct BarKey: PreferenceKey {
    static var defaultValue: BarContent { BarContent() }
    static func reduce(value: inout BarContent, nextValue: () -> BarContent) {
        let next = nextValue()
        value.title = value.title ?? next.title
        value.subtitle = value.subtitle ?? next.subtitle
        if value.mode == .automatic { value.mode = next.mode }
        if value.titleAlignment == .automatic { value.titleAlignment = next.titleAlignment }
        value.items += next.items
        value.isHidden = value.isHidden || next.isHidden
        value.hidesBack = value.hidesBack || next.hidesBack
        value.hidesTitle = value.hidesTitle || next.hidesTitle
        value.hidesSplitToggle = value.hidesSplitToggle || next.hidesSplitToggle
        value.hidesBottomBar = value.hidesBottomBar || next.hidesBottomBar
        value.bottomBackground = value.bottomBackground ?? next.bottomBackground
        if value.bottomVisibility == .automatic { value.bottomVisibility = next.bottomVisibility }
        value.search = value.search ?? next.search
        value.titleMenu = value.titleMenu ?? next.titleMenu
        value.renames = value.renames ?? next.renames
        value.document = value.document ?? next.document
        value.suggestions = value.suggestions ?? next.suggestions
        value.scopes = value.scopes ?? next.scopes
        value.hasPinnedHeaders = value.hasPinnedHeaders || next.hasPinnedHeaders
        value.isGrouped = value.isGrouped || next.isGrouped
        value.staysHorizontal = value.staysHorizontal || next.staysHorizontal
        value.isEditor = value.isEditor || next.isEditor
        value.hasSoftEdge = value.hasSoftEdge ?? next.hasSoftEdge
        value.background = value.background ?? next.background
        if value.backgroundVisibility == .automatic { value.backgroundVisibility = next.backgroundVisibility }
        value.scheme = value.scheme ?? next.scheme
        value.bottomScheme = value.bottomScheme ?? next.bottomScheme
    }
}
extension View {
    /// A title set further inside stays, measured on iOS 18.0 and 27.2.
    nonisolated public func navigationTitle(_ title: Text) -> some View { transformPreference(BarKey.self) { $0.title = $0.title ?? title } }
    nonisolated public func navigationTitle(_ title: Binding<String>) -> some View { navigationTitle(Text(verbatim: title.wrappedValue)).transformPreference(BarKey.self) { $0.renames = $0.renames ?? title } }
    nonisolated public func navigationTitle(_ title: LocalizedStringKey) -> some View { navigationTitle(Text(title)) }
    @_disfavoredOverload nonisolated public func navigationTitle<S: StringProtocol>(_ title: S) -> some View { navigationTitle(Text(title)) }
    nonisolated public func navigationBarTitleDisplayMode(_ mode: NavigationBarItem.TitleDisplayMode) -> some View { transformPreference(BarKey.self) { ($0.mode, $0.hasInlineLargeTitle) = (mode, false) } }
    nonisolated public func toolbarTitleDisplayMode(_ mode: ToolbarTitleDisplayMode) -> some View { transformPreference(BarKey.self) { ($0.mode, $0.hasInlineLargeTitle) = (mode.kind, mode.isInlineLarge) } }
    nonisolated public func navigationBarHidden(_ hidden: Bool) -> some View { transformPreference(BarKey.self) { $0.isHidden = hidden } }
    nonisolated public func navigationDestination<D: Hashable, C: View>(for data: D.Type, @ViewBuilder destination: @escaping (D) -> C) -> some View {
        PreferenceView<Self, DestinationKey>(content: self) { value, revision in
            var value = value ?? [:]
            value[ObjectIdentifier(D.self)] = NavigationDestination(revision: revision) { AnyView(destination($0.base as! D)) }
            return value
        }
    }
    /// Leaves out something that the system adds by itself. A search field stays where the page itself has one.
    nonisolated public func toolbar(removing defaultItemKind: ToolbarDefaultItemKind?) -> some View {
        transformPreference(BarKey.self) { if defaultItemKind == .title { $0.hidesTitle = true } else if defaultItemKind == .sidebarToggle { $0.hidesSplitToggle = true } }
    }
    nonisolated public func toolbar<C: ToolbarContent>(@ToolbarContentBuilder content: () -> C) -> some View {
        toolbarEntries(content()._entries.list)
    }
    /// Not for a toolbar without anything in it, which both could be.
    @_disfavoredOverload nonisolated public func toolbar<C: View>(@ViewBuilder content: () -> C) -> some View {
        modifier(HandingOn(part: AnyView(content())) { $0.items.append(ToolbarEntry(placement: .automatic, content: $1)) })
    }
}

// MARK: - Toolbar

public struct ToolbarItemPlacement: Equatable, Sendable {
    enum Side { case leading, trailing, center, bottom, keyboard, title, subtitle, largeTitle, largeSubtitle }
    let side: Side
    var isEmphasized = false
    /// Goes behind the button with three dots.
    var isSecondary = false
    /// Comes after the other buttons, wherever the app names it.
    var isLast = false
    /// Right below the button that leaves a page, where the bar is at the side, and always there.
    var isPinned = false
    /// Stays in the middle of the bar at the bottom.
    var isStatus = false
    /// Instead of the texts of the title, where it is small, and from iOS 26 on also of a large one and of the subtitle.
    public static let title = Self(side: .title), largeTitle = Self(side: .largeTitle), subtitle = Self(side: .subtitle), largeSubtitle = Self(side: .largeSubtitle)
    public static let automatic = Self(side: .trailing), primaryAction = Self(side: .trailing), confirmationAction = Self(side: .trailing, isEmphasized: true), topBarTrailing = Self(side: .trailing), navigationBarTrailing = Self(side: .trailing), topBarPinnedTrailing = Self(side: .trailing, isPinned: true)
    public static let destructiveAction = Self(side: .trailing, isLast: true)
    public static let cancellationAction = Self(side: .leading), topBarLeading = Self(side: .leading), navigationBarLeading = Self(side: .leading), navigation = Self(side: .leading)
    /// Behind the button with three dots.
    public static let secondaryAction = Self(side: .trailing, isSecondary: true)
    public static let principal = Self(side: .center), bottomBar = Self(side: .bottom), keyboard = Self(side: .keyboard), status = Self(side: .bottom, isStatus: true)
}
extension [ToolbarEntry] {
    /// With the secondary actions in one menu, after the other buttons on that side.
    @MainActor func withOverflowMenu(isWide: Bool, usesGlass: Bool) -> [ToolbarEntry] {
        let secondary = filter(\.placement.isSecondary)
        guard !secondary.isEmpty else { return self }
        let menu = Menu { ForEach(secondary.indices, id: \.self) { secondary[$0].content.environment(\.isInBar, false) } } label: { Label("More", systemImage: usesGlass ? "ellipsis" : "ellipsis.circle").labelStyle(.iconOnly) }
        let button = ToolbarEntry(placement: .automatic, content: AnyView(menu.environment(\.isInBar, true))), others = filter { !$0.placement.isSecondary }
        return isWide ? others + [button] : [button] + others
    }
}
struct ToolbarEntry { var placement: ToolbarItemPlacement, content: AnyView; var isSpacer = false, isFlexible = false, isCustom = false, sharesGlass = true, layer = 0, axis = ToolbarItemAxisBehavior.automatic, priority = ToolbarItemVisibilityPriority.automatic, /** Behind the button with three dots. */ overflow: AnyView?, place = "", tint: (AnyShapeStyle, Color.Resolved)? }
extension ToolbarEntry {
    /// The content, with a note if it goes without the bar's glass.
    @MainActor var barContent: some View {
        content.transformEnvironment(\.prominentTint) { [tint] in if let tint { $0 = tint.1 } }.transformEnvironment(\.tint) { [tint] in if let tint { $0 = tint.0 } }
            .trait { [sharesGlass] in if !sharesGlass { $0.drawsOwnGlass = true; $0.hasNoGlass = $0.barGlass == nil } }
    }
}
extension [ChildView] {
    /// Neighbors that share the bar's glass, and those that don't, in order.
    func split(isOwn: (ChildView) -> Bool) -> [(isOwn: Bool, children: [ChildView])] {
        reduce(into: []) { runs, child in
            let own = isOwn(child)
            if runs.last?.isOwn == own { runs[runs.count - 1].children.append(child) } else { runs.append((own, [child])) }
        }
    }
}
private struct ScrollEdgeStyle: PaintableStyle {
    let isGrouped: Bool
    func paint(in env: EnvironmentValues) -> Paint { Material.scrollEdge(in: env, isGrouped: isGrouped) }
}
public struct _ToolbarEntries { let list: [ToolbarEntry] }
public struct ToolbarItem<ID, Content: View>: ToolbarContent {
    public typealias Body = Never
    public let id: ID
    let placement: ToolbarItemPlacement, content: Content
    public init(placement: ToolbarItemPlacement = .automatic, @ViewBuilder content: () -> Content) where ID == () { (self.id, self.placement, self.content) = ((), placement, content()) }
    public var _entries: _ToolbarEntries { .init(list: [ToolbarEntry(placement: placement, content: AnyView(content.environment(\.isInBar, true)))]) }
}
public struct ToolbarItemGroup<Content: View>: ToolbarContent {
    public typealias Body = Never
    let placement: ToolbarItemPlacement, content: Content
    public init(placement: ToolbarItemPlacement = .automatic, @ViewBuilder content: () -> Content) { (self.placement, self.content) = (placement, content()) }
    public var _entries: _ToolbarEntries { .init(list: [ToolbarEntry(placement: placement, content: AnyView(content.environment(\.isInBar, true)))]) }
}
public struct SpacerSizing: Equatable, Sendable { let name: String; public static let fixed = Self(name: "fixed"), flexible = Self(name: "flexible") }
/// Splits the buttons on one side of a bar into separate pieces of glass. In the iOS 18 look it does nothing.
public struct ToolbarSpacer: ToolbarContent {
    public typealias Body = Never
    let placement: ToolbarItemPlacement, sizing: SpacerSizing
    public init(_ sizing: SpacerSizing = .flexible, placement: ToolbarItemPlacement = .automatic) { (self.placement, self.sizing) = (placement, sizing) }
    public var _entries: _ToolbarEntries { .init(list: [ToolbarEntry(placement: placement, content: AnyView(EmptyView()), isSpacer: true, isFlexible: sizing == .flexible)]) }
}
public struct _ToolbarList: ToolbarContent {
    public typealias Body = Never
    public let _entries: _ToolbarEntries
    init(_entries: _ToolbarEntries) { self._entries = _entries }
    /// Any content. The source rewriter writes this where a function returns another type for each version of iOS.
    public init(_ content: some ToolbarContent) { _entries = content._entries }
}
@MainActor @resultBuilder public struct ToolbarContentBuilder {
    public static func buildExpression<C: ToolbarContent>(_ content: C) -> _ToolbarList {
        var list = content._entries.list
        for i in list.indices where list[i].place.isEmpty { list[i].place = "\(i)" }
        return .init(_entries: .init(list: list))
    }
    // With nothing in it, `toolbar { }` is the one that takes a view, as on iOS.
    public static func buildBlock(_ first: _ToolbarList, _ rest: _ToolbarList...) -> _ToolbarList { join([first] + rest) }
    public static func buildOptional(_ part: _ToolbarList?) -> _ToolbarList { part ?? join([]) }
    public static func buildIf(_ part: _ToolbarList?) -> _ToolbarList { part ?? join([]) }
    public static func buildLimitedAvailability(_ part: _ToolbarList) -> _ToolbarList { part }
    public static func buildEither(first: _ToolbarList) -> _ToolbarList { join([first]) }
    public static func buildEither(second: _ToolbarList) -> _ToolbarList { join([.init(_entries: .init(list: [])), second]) }
    /// Every entry knows its place in the source, so that it keeps its state when another one before it comes or goes.
    private static func join(_ parts: [_ToolbarList]) -> _ToolbarList {
        .init(_entries: .init(list: parts.enumerated().flatMap { index, part in part._entries.list.map { var entry = $0; entry.place = "\(index).\(entry.place)"; return entry } }))
    }
}

// MARK: - Stack

public struct NavigationStack<Data, Root: View>: View {
    let root: Root
    let path: Binding<[AnyHashable]>?
    @State private var entries: [NavigationEntry] = []
    @State private var nextID = 1
    @State private var closings = 0
    @Environment(\.sheetFloat) private var sheetFloat
    @Environment(\.columnFloats) private var columnFloats
    @Environment(\.isWideWindow) private var isWide
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.splitColumn) private var column
    @Environment(\.splitToggle) private var splitToggle
    @Environment(\.previousBar) private var previousBar
    @Environment(\.moreTab) private var moreTab
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.tabBarEdge) private var tabBarEdge
    @Environment(\.outerSearch) private var outerSearch
    @Environment(\.hasSmallTitles) private var hasSmallTitles
    @Environment(\.isInSearchTab) private var isInSearchTab
    @Environment(\.tabRow) private var tabRow
    @State private var store = NavigationStore()
    @State private var swipe = SwipeBack()

    public init(@ViewBuilder root: () -> Root) where Data == NavigationPath { (self.root, path) = (root(), nil) }
    public init(path: Binding<NavigationPath>, @ViewBuilder root: () -> Root) where Data == NavigationPath {
        (self.root, self.path) = (root(), path.derived("values", get: { $0.values }, set: { $0.values = $1 }))
    }
    public init(path: Binding<Data>, @ViewBuilder root: () -> Root) where Data: MutableCollection & RandomAccessCollection & RangeReplaceableCollection, Data.Element: Hashable {
        (self.root, self.path) = (root(), path.derived("values", get: { $0.map { AnyHashable($0) } }, set: { $0 = Data($1.compactMap { $0.base as? Data.Element }) }))
    }

    /// Screens above the root. With a path binding, its values come first, then pushed views.
    private var screens: [NavigationEntry] {
        guard let path else { return entries }
        return path.wrappedValue.enumerated().map { NavigationEntry(id: -$0 - 1, target: .value($1)) } + entries
    }
    private func push(_ target: NavigationEntry.Target, onPop: (@MainActor () -> Void)?) -> Int {
        if case .value(let value) = target, let path { path.wrappedValue.append(value); return 0 }
        let id = nextID
        entries.append(NavigationEntry(id: id, target: target, onPop: onPop))
        nextID += 1
        return id
    }
    private func remove(_ id: Int) {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return }
        let closed = entries[index...]
        entries.removeSubrange(index...)
        for entry in closed { entry.onPop?() }
    }
    private func pop() {
        if let last = entries.popLast() { if let done = last.onPop { store.closed.append(done) } } else if let path, !path.wrappedValue.isEmpty { path.wrappedValue.removeLast() }
    }
    private func content(_ entry: NavigationEntry) -> AnyView {
        switch entry.target {
        case .view(let view): return view
        case .value(let value): return AnyView(DestinationView(value: value, destination: store.destination(for: type(of: value.base)), any: store.destination(for: AnyHashable.self)))
        }
    }
    public var body: some View {
        let screens = screens, back = column?.holdsStack == true ? column?.back : nil
        let _ = (store.navigator.push, store.navigator.remove) = (push, remove)
        let dismissal = store.back.dismissal(pop)
        ZStack {
            screen(root, id: 0, previous: nil, dismissal, leave: back).appears(screens.isEmpty).transformPreference(KeyboardBarKey.self) { if !screens.isEmpty { $0 = [] } }.screen(isCovered: !screens.isEmpty, by: Self.behind, swipe: screens.count == 1 ? (swipe, .below) : nil)
            ForEach(Array(screens.enumerated()), id: \.element.id) { index, entry in
                screen(content(entry), id: entry.id, previous: index == 0 ? 0 : screens[index - 1].id, dismissal).appears(index == screens.count - 1).transformPreference(KeyboardBarKey.self) { if index != screens.count - 1 { $0 = [] } }.screen(isCovered: index != screens.count - 1, by: Self.behind, swipe: index == screens.count - 1 ? (swipe, .top) : index == screens.count - 2 ? (swipe, .below) : nil)
                    .transition(.parts(insertion: [.window(.trailing, 1)], removal: [.window(.trailing, 1)])).zoomsFromSource()
            }
        }
        .coversInPlace()
        // The app hears that a page was closed one update later, once the page below has appeared.
        .onChange(of: entries.map(\.id)) { if !store.closed.isEmpty { closings += 1 } }
        .onChange(of: closings) { [store] in
            let closed = store.closed
            store.closed = []
            for tell in closed { tell() }
        }
        .animation(.push(onGlass: usesGlass), value: screens.map(\.id))
        .modifyItems { TouchAreaItem($0, id: $1, env: $2) }
        .safeAreaPadding(.top, -tabRow).environment(\.tabRow, 0)
        .modifyItems { StackTopItem($0, id: $1, env: $2) }
        .modifier(TabFieldReport(edge: fillsTabBar ? tabBarEdge : nil, screen: screens.last?.id ?? 0, store: store))
        .environment(\.navigator, store.navigator)
        .transformEnvironment(\.splitColumn) { $0 = $0?.inside }
        // In a column of a split view, this bar takes the place of the column's own.
        .transformPreference(BarKey.self) {
            guard column?.holdsStack == true else { return }
            ($0.isHidden, $0.hidesBottomBar) = (true, true)
            ($0.search, $0.suggestions, $0.scopes, $0.items) = (nil, nil, nil, [])
        }
        .observePreference(DestinationKey.self) { [store] in store.update($0) }
        // A stack around this one has a bar of its own, which stays empty.
        .transformPreference(BarKey.self) { [isAlone = column == nil] in if isAlone { $0 = BarContent() } }
    }
    /// A screen moves aside a little and gets darker under the next one.
    private static var behind: [TransitionPart] { [.window(.leading, 0.3), .dim(0.1)] }
    private func screen(_ content: some View, id: Int, previous: Int?, _ dismissal: DismissAction, leave: (@MainActor () -> Void)? = nil) -> some View {
        let bar = store.bar(for: id), title = store.title(for: id)
        return VStack(spacing: 0) {
            NavigationBarHost(bar: bar, title: title, previous: previous.map(store.bar(for:)) ?? leave.map { _ in previousBar ?? bar }, floats: floats, back: leave ?? pop, isBelowBar: moreTab != nil).zIndex(1)
            // Content that is too large sticks out on both sides, and the bars stay.
            Page(content: content).frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                .modifyItems { ContentTopItem($0, id: $1, env: $2, title: title) }
                .environment(\.titleCollapse, title).environment(\.moreTab, nil)
                .environment(\.outerSearch, nil)
                .observePreference(BarKey.self) { [outerSearch, column, hasToggle = splitToggle != nil, hasSmallTitles, before = previous.map(store.title(for:))] in
                    var content = $0
                    if id == 0, column == nil, content.search == nil { content.search = outerSearch?.content }
                    bar.set(content, transaction: .current)
                    title.hasFixedSearch.set(content.search?.placement.isAlwaysShown == true, transaction: .current)
                    title.foldsSearch.set(usesGlass && content.search.map { !$0.placement.isAlwaysShown && !$0.placement.isPrincipal && !floats($0) && (!isWide || sizeClass != .regular || $0.placement.isDrawer) } == true, transaction: .current)
                    title.hasNoBar.set(previous == nil && leave == nil && (!isWide || column == nil && !hasToggle) && $0.hasNothing && content.search == nil, transaction: .current)
                    title.hasSubtitle.set(usesGlass && $0.hasLargeSubtitle, transaction: .current)
                    title.asksForLarge = $0.isLarge(after: before) || $0.hasInlineLargeTitle && !usesGlass
                    title.isInline = $0.hasInlineLargeTitle && !usesGlass && before == nil
                    title.hasNoListMargin.set($0.hasInlineLargeTitle && usesGlass && before != nil, transaction: .current)
                    title.isLarge.set(title.asksForLarge && $0.asShown.title?.isBlank == false && !hasSmallTitles, transaction: .current)
                }
                // Outside of what is observed, since the list has settings for the bar of its own.
                .overlay { SuggestionList(bar: bar, title: title).modifyItems { ContentTopItem($0, id: $1, env: $2, title: title) } }
                .modifyItems { ContentBottomItem($0, id: $1, env: $2, edge: title.bottom) }
            if !fillsTabBar { FloatingSearch(bar: bar, title: title, floats: floats).zIndex(1) }
            BottomBar(bar: bar, title: title).zIndex(1)
        }
        .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .top)  // also without any content
        .modifyItems { PageBottomItem($0, id: $1, env: $2, edge: title.bottom) }
        .background(Color.systemBackground.opacity(columnFloats ? 0 : 1 - sheetFloat).animation(.sheetTurnsSolid, value: sheetFloat).ignoresSafeArea())  // nothing behind a stack is seen, measured on iOS 27.2
        .interactive { if previous != nil { $0.goBack = swipe.handler(pop) } }
        .transformEnvironment(\.dismiss) { if previous != nil { $0 = dismissal } }
        .transformEnvironment(\.isPresented) { if previous != nil { $0 = true } }  // a stack in a sheet stays presented
        .environment(\.previousBar, previous.map(store.bar(for:)))
        .barElement(.page)
    }
    /// On iOS 27.2 the search field is at the bottom of the screen, unless there is a tab bar or the app asks for the top.
    private func floats(_ search: SearchContent) -> Bool { !search.placement.isPrincipal && (fillsTabBar || usesGlass && tabBarEdge == nil && !search.placement.isDrawer && !(isWide && sizeClass == .regular)) }
    private var fillsTabBar: Bool { usesGlass && isInSearchTab && tabBarEdge?.activatesSearch == true }
}
/// Tells the tab bar whose search field it is.
private struct TabFieldReport: ViewModifier {
    let edge: TabBarEdge?, screen: Int, store: NavigationStore
    func body(content: Content) -> some View {
        // Also before its tab is chosen, because that starts the search.
        content.onMount { [self] in report(edge == nil ? nil : screen) }.onChange(of: edge == nil ? nil : screen) { report($1) }
    }
    private func report(_ screen: Int?) {
        if let edge, let screen { edge.field.set(TabField(bar: store.bar(for: screen), title: store.title(for: screen)), transaction: .current) }
    }
}
/// The glass search field at the bottom of a screen without tabs. Measured on iOS 27.2 with test app 14.
private struct FloatingSearch: View {
    let bar: StateLocation<BarContent>, title: TitleCollapse, floats: (SearchContent) -> Bool
    @Environment(\.editing) private var editing
    var body: some View {
        if let search = bar.get().search, floats(search) {
            let isSearching = title.isSearching.get(), hasKeyboard = (editing?.coveredHeight ?? 0) > 0
            ZStack(alignment: .trailing) {
                // Its place at the trailing end is an estimate.
                if search.isMinimized, !isSearching, search.text.wrappedValue.isEmpty, search.tokens?.isEmpty() != false {
                    Button { search.wasUsed?.set(true, transaction: .current); withAnimation(.spring(response: 0.35, dampingFraction: 1)) { title.isSearching.set(true, transaction: .current) }; search.isPresented?.wrappedValue = true } label: {
                        Image(systemName: "magnifyingglass").font(.system(size: 20, weight: .medium)).accessibilityLabel(Text(verbatim: "Search"))
                    }
                    .tint(Color.primary).frame(width: 48, height: 48).barButtonGlass().frame(maxWidth: .infinity, alignment: .trailing)
                } else { SearchRow(search: search, title: title, isSearching: isSearching, floats: true) }
            }
                .padding(.horizontal, hasKeyboard ? 8 : 28)
                // It reaches into the safe area at the bottom, but stays clear of a keyboard.
                .frame(height: hasKeyboard ? 56 : 42, alignment: .top)
                .animation(.spring(response: 0.35, dampingFraction: 1), value: isSearching)
        }
    }
}
/// The search field, and while searching the button that ends it.
struct SearchRow: View {
    let search: SearchContent, title: TitleCollapse, isSearching: Bool
    var floats = false, fold: CGFloat = 0
    /// In place of an iPad's tabs on iOS 27, without a button to end it. It ends with the keyboard, unless it has text.
    var isAlone = false
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.layoutDirection) private var direction
    var body: some View {
        let title = title, search = search, _ = title.search = search, pace = Animation.search(onGlass: usesGlass)
        HStack(spacing: floats ? 12 : 11) {
            SearchField(search: search, look: floats ? .floating : title.foldsSearch.get() && !isSearching ? .folding(fold) : .bar)
                .environment(\.focusBinding, Binding(identity: .init(object: title, path: ["focus"]), get: { title.isSearching.get() }, set: { [weak title, isAlone] value, _ in if isAlone, !value { if search.text.wrappedValue.isEmpty { title?.isSearching.set(false, transaction: .current); search.isPresented?.wrappedValue = false } } else if value, let title { search.wasUsed?.set(true, transaction: .current); withAnimation(pace) { title.isSearching.set(true, transaction: .current) }; title.search?.isPresented?.wrappedValue = true } }))
            if isSearching, !isAlone {
                let cancel: @MainActor () -> Void = { search.text.wrappedValue = ""; withAnimation(pace) { title.isSearching.set(false, transaction: .current) }; search.isPresented?.wrappedValue = false }
                if usesGlass {
                    Button(action: cancel) { Image(systemName: "xmark").font(.system(size: 20, weight: .semibold)).accessibilityLabel(floats ? "close" : "Close") }.tint(Color.primary)
                        .frame(width: floats ? 48 : 44, height: floats ? 48 : 44).barButtonGlass()
                } else { Button(action: cancel) { Text(verbatim: "Cancel") }.transition(.offset(x: direction == .rightToLeft ? -64 : 64).combined(with: .opacity)) }
            }
        }
        // An app can start and end the search too.
        .onChange(of: search.isPresented?.wrappedValue, initial: true) { _, wanted in
            guard let wanted, wanted != title.isSearching.current else { return }
            if wanted { search.wasUsed?.set(true, transaction: .current) }
            withAnimation(pace) { title.isSearching.set(wanted, transaction: .current) }
        }
    }
}
/// What the screens of a stack report. Each part is stored separately and read by its own small
/// view, so that a report never re-runs the screen it came from.
@MainActor final class NavigationStore: HoldsItsView {
    private var bars: [Int: StateLocation<BarContent>] = [:]
    private var titles: [Int: TitleCollapse] = [:]
    let navigator = Navigator(), back = LatestAction()
    private var destinations: [ObjectIdentifier: StateLocation<NavigationDestination?>] = [:]
    nonisolated init() {}
    func bar(for screen: Int) -> StateLocation<BarContent> {
        if let known = bars[screen] { return known }
        let new = StateLocation(BarContent())
        bars[screen] = new
        return new
    }
    func title(for screen: Int) -> TitleCollapse {
        if let known = titles[screen] { return known }
        let new = TitleCollapse()
        titles[screen] = new
        return new
    }
    func letGo() {
        (navigator.push, navigator.remove, back.action, closed) = ({ _, _ in 0 }, { _ in }, {}, [])
        destinations = [:]
    }
    /// What to tell about pages that were closed, once the page below has appeared.
    var closed: [@MainActor () -> Void] = []
    func destination(for type: Any.Type) -> StateLocation<NavigationDestination?> {
        if let known = destinations[ObjectIdentifier(type)] { return known }
        let new = StateLocation<NavigationDestination?>(nil)
        destinations[ObjectIdentifier(type)] = new
        return new
    }
    func update(_ reported: [ObjectIdentifier: NavigationDestination]) {
        for (type, destination) in reported {
            let location = destinations[type] ?? StateLocation(nil)
            destinations[type] = location
            if location.current?.revision != destination.revision { location.set(destination, transaction: .current) }
        }
    }
}
/// Connects a screen's bar with the scroll view under it, whose movement hides a large title.
@MainActor final class TitleCollapse {
    static let titleHeight: CGFloat = 52
    /// Whether the title may be large, also where the page has none or the window is too low.
    var asksForLarge = true
    /// On iOS 27.2 the field that folds away is a little lower until someone has searched, also from another tab.
    var searchHeight: CGFloat { search?.wasUsed?.get() == true ? 54 : 52 }
    /// How far the page is scrolled up, and how far it is pulled down.
    let offset = StateLocation(CGFloat(0)), pull = StateLocation(CGFloat(0)), isLarge = StateLocation(false), isSearching = StateLocation(false), hasNoBar = StateLocation(false)
    /// The search in the field of this screen, for `dismissSearch`.
    var search: SearchContent?
    /// Where the content starts in the window. Set while placing the screen.
    var contentTop: CGFloat = 0
    /// On iOS 27.2, a list under a search field that always shows starts with its first header right below, until someone searches.
    var startsAtHeader: Bool { hasFixedSearch.get() && !isSearching.get() }
    let hasFixedSearch = StateLocation(false)
    /// Whether there is a smaller text under the large title, which folds away with it.
    let hasSubtitle = StateLocation(false)
    /// The height of that text, or of the app's own view there. A line of the usual text before it is laid out.
    let subtitleHeight = StateLocation(CGFloat(13 + 1 / 3.0))
    /// iOS 18: a large title beside the buttons makes the bar only a little higher.
    var isInline = false
    /// iOS 27: lists on later pages that ask for such a title start right below the bar.
    let hasNoListMargin = StateLocation(false)
    /// Items that stay here although the bar is at the side.
    let heldItems = StateLocation(HeldItems())
    var height: CGFloat { isInline ? 18 : hasSubtitle.current ? 58 + subtitleHeight.current : Self.titleHeight }
    /// Whether there is more content under a bar at the bottom.
    let bottom = TabBarEdge()
    /// The suggestion that is in the search field. The list of them stays away until the text changes.
    let takenSuggestion = StateLocation<String?>(nil)
    /// Whether a scroll view that ignores the safe area lies under the bar, also before anyone scrolls.
    let isCovered = StateLocation(false)
    /// Whether scrolling first folds the search field away, and then the large title.
    let foldsSearch = StateLocation(false)
    var collapsed: CGFloat { isSearching.current && search?.keepsBar != true ? 0 : min(max(offset.current, 0), stops.last!) }
    /// The scroll positions where the field and the title are fully open or closed.
    var stops: [CGFloat] {
        let fold = foldsSearch.current ? searchHeight : 0
        return [0] + (fold > 0 ? [fold] : []) + (isLarge.current ? [fold + height] : [])
    }
}
private struct TitleCollapseKey: EnvironmentKey { static var defaultValue: TitleCollapse? { nil } }
private struct SheetKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct FloatingKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    /// In a menu or a calendar next to its button.
    var isFloating: Bool { get { self[FloatingKey.self] } set { self[FloatingKey.self] = newValue } }
    var titleCollapse: TitleCollapse? { get { self[TitleCollapseKey.self] } set { self[TitleCollapseKey.self] = newValue } }
    @_spi(Host) public var isInSheet: Bool { get { self[SheetKey.self] } set { self[SheetKey.self] = newValue } }
}
/// A stack below other views keeps the backgrounds of its screens to itself. One at the top of the window lets them go under the status bar.
private final class StackTopItem: UnaryItem {
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var context = context
        let top = context.origin.y + rect.minY
        if top > context.safeArea.minY + 0.5, top > context.container.minY {
            context.container = CGRect(x: context.container.minX, y: top, width: context.container.width, height: max(context.container.maxY - top, 0))
        }
        return super.render(in: rect, p, context)
    }
}
private final class ContentTopItem: UnaryItem {
    let title: TitleCollapse
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, title: TitleCollapse) { self.title = title; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        title.contentTop = context.origin.y + rect.minY
        // The bar counts as unsafe area, so that scroll views and backgrounds continue under it.
        var context = context
        let top = max(context.safeArea.minY, title.contentTop)
        context.safeArea = CGRect(x: context.safeArea.minX, y: top, width: context.safeArea.width, height: max(context.safeArea.maxY - top, 0))
        return super.render(in: rect, p, context)
    }
}
struct DestinationView: View {
    /// `any` is for apps that declare a destination for AnyHashable itself.
    let value: AnyHashable, destination: StateLocation<NavigationDestination?>
    var any: StateLocation<NavigationDestination?>?
    var body: some View { (destination.get() ?? any?.get())?.make(value) ?? AnyView(Image(systemName: "exclamationmark.triangle.fill")) }
}
private struct NavigationBarHost: View {
    @Environment(\.tabBarEdge) private var tabBarEdge
    @Environment(\.softEdgeEffects) private var softEdges
    @Environment(\.topTabsHeight) private var topTabsHeight
    @Environment(\.hasTabsInSidebar) private var hasTabsInSidebar
    let bar: StateLocation<BarContent>, title: TitleCollapse, previous: StateLocation<BarContent>?, floats: (SearchContent) -> Bool, back: @MainActor () -> Void
    @Environment(\.splitColumn) private var splitColumn
    @Environment(\.splitToggle) private var splitToggle
    /// Whether the bar of the More tab is above this one.
    var isBelowBar = false
    @Environment(\.isInSheet) private var isInSheet
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.hasSmallTitles) private var hasSmallTitles
    @Environment(\.isWideWindow) private var isWide
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.hasSideBar) private var hasSideBar
    var body: some View {
        let content = bar.get()
        if hasSideBar, !content.staysHorizontal { sideBar(content) } else { AnyView(row(content)) }
    }
    private func sideBar(_ content: BarContent) -> SideBarItems {
        var leave: (@MainActor () -> Void)?
        if previous != nil, !content.hidesBack { leave = back }
        return SideBarItems(bar: content, title: title, back: leave, backTitle: backTitle, row: { (rest: BarContent) -> AnyView in AnyView(self.row(rest)) })
    }
    private var backTitle: Text? { previous?.get().title.flatMap { $0.isBlank ? nil : $0 } }
    @ViewBuilder private func row(_ content: BarContent) -> some View {
        let offset = title.offset.get(), isSearching = title.isSearching.get() && content.search != nil && content.search?.keepsBar != true && !content.hasInlineSearch(isPad: isWide, sizeClass), isLarge = title.isLarge.get() && !hasSmallTitles && !isSearching && !(usesGlass && content.search?.placement.isAlwaysShown == true)
        let fold = title.foldsSearch.get() && !title.isSearching.get() ? min(max(offset, 0), title.searchHeight) : 0, floats = content.search.map(floats) ?? false
        if previous == nil, !isWide || splitColumn == nil && splitToggle == nil, content.hasNothing, !content.isBesideSideBar {
            // Nothing to show.
        } else if !content.isHidden, !(floats && isSearching) {
            let isSoft = usesGlass && (content.hasSoftEdge ?? softEdges.contains(.top))
            // On an iPad a page shows sharp beside the row of tabs, and its scroll view fades only behind the status bar.
            let isUnderTabs = usesGlass && topTabsHeight > 0 && !hasTabsInSidebar && content.background == nil
            let isOverContent = content.backgroundVisibility == .visible || content.backgroundVisibility == .automatic && (offset > (isSearching ? 0 : max((title.stops.last ?? 0) - 1, 0)) || usesGlass && !isLarge && title.isCovered.get())
            NavigationBar(bar: content.asShown, search: title, isSearching: isSearching, isFieldOpen: title.isSearching.get(), isRoot: previous == nil, isLarge: isLarge, collapsed: isLarge ? min(max(offset - fold, 0), title.isInline || title.hasSubtitle.get() && title.subtitleHeight.get() > 0 ? title.height : TitleCollapse.titleHeight) : 0, titleHeight: title.height, fold: fold, floats: floats, backTitle: backTitle, back: back)
                .testContainer("navigationBar", identifier: content.title)
                .background(isOverContent ? content.background ?? (usesGlass ? content.hasPinnedHeaders || isSoft || isUnderTabs ? AnyShapeStyle(Color.clear) : AnyShapeStyle(ScrollEdgeStyle(isGrouped: content.isGrouped)) : AnyShapeStyle(Material.bar)) : AnyShapeStyle(Color.clear))
                .overlay(alignment: .bottom) { if isOverContent { if usesGlass { if !content.hasPinnedHeaders, !isSoft, !isUnderTabs { Color.primary.opacity(0.1).frame(height: 1 / 3).ignoresSafeArea(edges: .horizontal) } } else { Divider().ignoresSafeArea(edges: .horizontal) } } }
                // On glass it counts without a background too.
                .barScheme(isOverContent || usesGlass ? content.scheme : nil)
                .transformEnvironment(\.self) { if !usesGlass, isOverContent, content.scheme == .dark, $0.tintColor == Color.blue.resolve(in: $0) { $0.tint = AnyShapeStyle(Color.white) } }
                .transformPreference(StatusBarKey.self) { // Inside of tabs the status bar stays as it is (page `bar-colors` of test-apps/29-used-swiftui).
                    if isOverContent || usesGlass, tabBarEdge == nil, let scheme = content.scheme { $0.scheme = scheme } }
                // On iPhones with a Dynamic Island the bar starts a little above the safe area.
                .padding(.top, isInSheet || usesGlass || hasSmallTitles || isWide || isBelowBar ? 0 : -5 - 1 / 3)
                // With the field at the bottom, a search takes the whole bar away.
                .transition(floats ? .besideSearch(onGlass: usesGlass) : .opacity)
        } else if !content.isHidden, let search = content.search, let scopes = content.scopes {
            // The field is at the bottom, and the choice stays at the top.
            ScopeBar(scopes: scopes, search: search).padding(.top, 8)
        }
    }
}
/// The older form. Its views are columns: beside each other in a wide window, unless the app asks for `.stack`. Then the last one is empty until a
/// link opens something there, also if the app has only one view. A phone shows only the first until a link opens another.
public struct NavigationView<Content: View>: View {
    private let content: Content
    public init(@ViewBuilder content: () -> Content) { self.content = content() }
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.navigationViewIsStack) private var isStack
    public var body: some View {
        let views = (content as? any ColumnsOfViews)?.views.map { AnyView($0) } ?? [AnyView(content)]
        if sizeClass == .regular, !isStack {
            SplitColumns(sidebar: views[0], content: views.count > 2 ? views[1] : nil, detail: views.count > 1 ? views[min(views.count, 3) - 1] : AnyView(EmptyView()), visibility: nil, isOlder: true, isAlone: views.count == 1)
        } else { NavigationStack { views.first } }
    }
}
private struct NavigationViewIsStackKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { var navigationViewIsStack: Bool { get { self[NavigationViewIsStackKey.self] } set { self[NavigationViewIsStackKey.self] = newValue } } }
private protocol ColumnsOfViews { var views: [any View] { get } }
extension TupleView: ColumnsOfViews {}

extension View {
    /// Reports a preference on each update of this view, for values that cannot be compared.
    func stopsPreference<K: PreferenceKey>(_ key: K.Type, _ stops: Bool) -> some View { PreferenceStop<Self, K>(content: self, stops: stops) }
    func observePreference<K: PreferenceKey>(_ key: K.Type, _ action: @escaping @MainActor (K.Value) -> Void) -> some View { PreferenceReporter<Self, K>(content: self, action: action) }
}
/// Hides a preference of the content from everything around it, and its changes too.
struct PreferenceStop<Content: View, K: PreferenceKey>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, stops: Bool
    func makeNode(_ context: NodeContext) -> Node { PreferenceStopNode<Content, K>(context) }
}
final class PreferenceStopNode<Content: View, K: PreferenceKey>: Node {
    private var child: Node?, stops = false
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        stops = look(view, as: PreferenceStop<Content, K>.self) { $0.pointee.stops }
        child = reconcile(child, apart { look(view, as: PreferenceStop<Content, K>.self) { $0.pointee.content as any View } }, env)
    }
    override func preference<Other: PreferenceKey>(_ key: Other.Type) -> Other.Value? { stops && key == K.self ? nil : super.preference(key) }
    override func preferenceRevisions<Other: PreferenceKey>(_ key: Other.Type) -> [Int] { stops && key == K.self ? [] : super.preferenceRevisions(key) }
}
struct PreferenceReporter<Content: View, K: PreferenceKey>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, action: @MainActor (K.Value) -> Void
    func makeNode(_ context: NodeContext) -> Node { PreferenceReporterNode<Content, K>(context) }
}
/// Reports when a view that sets the preference ran again, came or went. Merely laying the
/// content out again, or updating it with the same values, is not a change.
final class PreferenceReporterNode<Content: View, K: PreferenceKey>: Node {
    private var child: Node?
    private var checked: [LayoutItem]?
    private var reported: [Int]?, checkedVersion: Int?
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        child = reconcile(child, apart { look(view, as: PreferenceReporter<Content, K>.self) { $0.pointee.content as any View } }, env)
        host.observePreferences(self, isEarly: true) { [unowned self] in
            let version = host.preferenceVersion(K.self)
            if let version, version == checkedVersion { return }
            checkedVersion = version
            // Items are rebuilt whenever something below changed, so equal ones settle it cheaply.
            if version == nil {
                let new = child?.items ?? []
                if let checked, checked.elementsEqual(new, by: ===) { return }
                checked = new
            } else {
                // Some views make what is in them only now.
                _ = child?.items
            }
            let revisions = child?.preferenceRevisions(K.self) ?? []
            guard revisions != reported else { return }
            reported = revisions
            look(self.view, as: PreferenceReporter<Content, K>.self) { $0.pointee.action }(child?.preference(K.self) ?? K.defaultValue)
        }
    }
    override func willUnmount() { host.stopObservingPreferences(self) }
}

/// How the app wants its navigation titles, for hosts where that can be set outside SwiftUI, as with `UINavigationBar.appearance()`.
@_spi(Host) public struct NavigationTitleLook: Sendable {
    public struct Style: Sendable { public var font: Font?, color: Color?; public init(font: Font? = nil, color: Color? = nil) { (self.font, self.color) = (font, color) } }
    public var title = Style(), largeTitle = Style()
    public init() {}
}
private struct TitleLookKey: EnvironmentKey { static var defaultValue: NavigationTitleLook { NavigationTitleLook() } }
extension EnvironmentValues { @_spi(Host) public var navigationTitleLook: NavigationTitleLook { get { self[TitleLookKey.self] } set { self[TitleLookKey.self] = newValue } } }
extension Text {
    fileprivate func titleLook(_ style: NavigationTitleLook.Style, _ font: Font) -> Text {
        let text = self.font(style.font ?? font)
        return style.color.map { text.foregroundColor($0) } ?? text
    }
}
private struct TitleMenuStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label.foregroundStyle(Color.primary).opacity(configuration.isPressed ? 0.6 : 1) }
}
/// Takes the small title's place while someone renames it.
private struct RenameField: View {
    @Binding var text: String
    let finish: () -> Void
    @FocusState private var isFocused: Bool
    var body: some View {
        TextField("", text: $text).font(.headline).foregroundStyle(Color.primary).multilineTextAlignment(.center).submitLabel(.done).focused($isFocused).onSubmit(finish)
            .padding(.horizontal, 8).frame(width: 220, height: 30).background(Color.secondaryFill, in: RoundedRectangle(cornerRadius: 8))
            .onAppear { isFocused = true }.onChange(of: isFocused) { if !isFocused { finish() } }
    }
}
struct NavigationBar: View {
    @Environment(\.isInSheet) private var isInSheet
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.tintColor) private var tintColor
    @Environment(\.navigationTitleLook) private var look
    @Environment(\.splitToggle) private var splitToggle
    @Environment(\.topTabsHeight) private var topTabsHeight
    @Environment(\.hasTabsInSidebar) private var hasTabsInSidebar
    @Environment(\.isWideWindow) private var isWide
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.roomBesideTabs) private var roomBesideTabs
    @Environment(\.tabsAreAway) private var tabsAreAway
    @Environment(\.deviceFold) private var folding
    @State private var newTitle: String?
    @Environment(\.columnKind) private var columnKind
    @Environment(\.isLoneColumn) private var isLoneColumn
    private var column: ColumnKind { isLoneColumn ? .sidebar : columnKind }
    private var toggle: SplitToggle? { bar.hidesSplitToggle ? nil : splitToggle }
    /// The measures of an iPad's bar on iOS 18.
    @Environment(\.hasWindowButtons) private var hasWindowButtons
    private var isPad: Bool { isWide && !usesGlass }
    private var margin: CGFloat { bar.isBesideSideBar ? 20 : (isWide || hasWindowButtons) && usesGlass ? (column == .none ? 20 : 16) : !isPad ? 16 : column == .none ? 20 : 24 }
    private var isEditor: Bool { isWide && sizeClass == .regular && bar.isEditor }
    private var shownItems: [ToolbarEntry] { isEditor && !sharesRow ? entries.filter { !$0.placement.isSecondary } : entries.withOverflowMenu(isWide: (isWide || hasWindowButtons) && !isInSheet, usesGlass: usesGlass) }
    /// In a wide window the buttons that a view gets from the outside come before its own.
    private var entries: [ToolbarEntry] { isWide || hasWindowButtons ? bar.items.enumerated().sorted { ($1.element.layer, $0.offset) < ($0.element.layer, $1.offset) }.map(\.element) : bar.items }
    var hasInlineSearch: Bool { bar.hasInlineSearch(isPad: isWide, sizeClass) }
    let bar: BarContent, search: TitleCollapse, isSearching: Bool, /** Also while the title and the buttons stay during a search. */ isFieldOpen: Bool, isRoot: Bool, isLarge: Bool, collapsed: CGFloat, titleHeight: CGFloat, fold: CGFloat, floats: Bool, backTitle: Text?, back: @MainActor () -> Void
    private func ordered(_ side: ToolbarItemPlacement.Side) -> [ToolbarEntry] {
        let all = shownItems.filter { $0.placement.side == side }
        return all.filter { !$0.placement.isLast } + all.filter(\.placement.isLast)
    }
    private func items(_ side: ToolbarItemPlacement.Side) -> [(offset: Int, element: ToolbarEntry)] { Array(ordered(side).filter { !$0.isSpacer }.enumerated()) }
    /// Buttons on glass: one capsule for each side, and a tinted one for the main action.
    private var glassButtons: some View {
        GlassBarLayout {
            HStack(spacing: 12) { if !hidesAll {
                if hasWindowButtons, !isInSheet { Color.clear.frame(width: 56, height: 0) }
                if let toggle, !hasToggleAtEnd { SplitToggleButton(toggle: toggle).barButtonGlass() }
                if hasLeadingTitle { titleView.padding(.leading, 6).fixedSize() }
                if !isRoot, !bar.hidesBack {
                    Button(action: back) { Image(systemName: "chevron.backward").fontWeight(.semibold).accessibilityLabel(backTitle ?? Text("Back")) }.barButtonGlass().barElement(.chevron)
                }
                // On iOS 27.2 all of them go if one has no room.
                if let sideRoom { OfferWidth(width: sideRoom - (isRoot ? 0 : 56)) { ViewThatFits(in: .horizontal) { HStack(spacing: 12) { glassGroups(.leading) }; Color.clear.frame(width: 0, height: 0) } } } else { glassGroups(.leading).barElement(.item) }
                if isEditor, !hasLeadingTitle { titleView(isTitle: true).padding(.leading, isRoot && toggle == nil && items(.leading).isEmpty ? 10 : 4) }
            } }
            HStack(spacing: 12) {
                if hidesAll {} else if let buttonRoom {
                    OfferWidth(width: buttonRoom) {
                        FewerButtons(content: ForEach(items(.trailing).filter { !$0.element.placement.isEmphasized }, id: \.offset) { $0.element.content }, symbol: "ellipsis", all: HStack(spacing: 12) { glassGroups(.trailing) }) { SharedBarGlass(children: $0) }
                    }
                } else { glassGroups(.trailing).barElement(.item) }
                if !hidesAll { ForEach(items(.trailing).filter { $0.element.placement.isEmphasized }, id: \.offset) { MainAction(content: $0.element.barContent).barElement(.item) } }
                inlineSearch
                if let toggle, hasToggleAtEnd { SplitToggleButton(toggle: toggle).barButtonGlass() }
            }
            if hasLeadingTitle || hasTitleRow || hidesAll { ZStack {} } else { placedTitle }
        }
        .environment(\.prominentTint, tintColor)
        .tint(Color.primary)
    }
    /// In a sidebar on iOS 27.2 the title is small, at the start, and the button that closes the column is at the end.
    private var hasToggleAtEnd: Bool { hasLeadingTitle || usesGlass && columnKind == .sidebar && folding != nil && isRoot || usesGlass && isLoneColumn && isWide && isRoot }
    /// On a folding iPhone it is in the middle.
    private var hasLeadingTitle: Bool { folding == nil && usesGlass && columnKind == .sidebar && isWide && isRoot }
    private var titleView: some View { titleView(isTitle: false) }
    /// Whether the tabs of an iPad are in the middle of this bar. What would be there goes in a row below them, but the title of a
    /// first page doesn't show at all. Measured on iOS 18.0 and 27.2.
    private var isUnderTabs: Bool { sharesRow && !isNarrowSearch }
    private var sharesRow: Bool { topTabsHeight > 0 && !hasTabsInSidebar }
    private var hasTitleRow: Bool { sharesRow && columnKind == .none && !isEditor && (!items(.center).isEmpty || !isRoot && !isLarge && bar.title != nil) }
    /// The room for buttons on each side of the tabs, nil without tabs there.
    private var sideRoom: CGFloat? { sharesRow && columnKind == .none ? roomBesideTabs.map { $0.get() }.flatMap { $0.isFinite ? $0 - (usesGlass ? 10 : margin) : nil } : nil }
    /// Without room for a field, there is only its symbol.
    private var hasFieldAtEnd: Bool { hasInlineSearch && !bar.hasPrincipalSearch }
    private var hidesField: Bool { hasFieldAtEnd && sideRoom.map { $0 < 240 + 52 * CGFloat(items(.trailing).count) } == true }
    @ViewBuilder private var inlineSearch: some View {
        if hasFieldAtEnd, let content = bar.search {
            let isSearching = search.isSearching.get()
            if hidesField, !isSearching {
                Button { withAnimation(.spring(response: 0.35, dampingFraction: 1)) { search.isSearching.set(true, transaction: .current) } } label: { Image(systemName: "magnifyingglass").accessibilityLabel(Text("Search")) }
                    .modifier(SearchSymbolLook()).fontWeight(usesGlass ? .medium : nil).padding(EdgeInsets(top: 0, leading: usesGlass ? 0 : 13.5, bottom: 0, trailing: usesGlass ? 0 : 10))
            } else {
                SearchRow(search: content, title: search, isSearching: isSearching, isAlone: hidesAll).frame(width: hidesField ? usesGlass ? 280 : 344 : isSearching ? 310 : usesGlass ? 240 : 238).environment(\.isInBar, false).tint(Color(tintColor)).imageScale(.medium)
            }
        }
    }
    /// While such a field is used, the tabs are gone. iOS 18 shows the title and the buttons in the middle then, iOS 27 only the field.
    private var isNarrowSearch: Bool { hidesField && search.isSearching.get() }
    private var hidesAll: Bool { usesGlass && isNarrowSearch }
    private var buttonRoom: CGFloat? { isNarrowSearch ? nil : sideRoom.map { $0 - (!hasFieldAtEnd ? 0 : hidesField ? usesGlass ? 56 : 60 : 256) } }
    @ViewBuilder private func titleView(isTitle: Bool) -> some View {
        if bar.hasPrincipalSearch, let content = bar.search {
            // A little less than a phone's width without buttons beside it, and what there is with some.
            SearchRow(search: content, title: search, isSearching: search.isSearching.get()).frame(minWidth: 120, idealWidth: 280, maxWidth: .infinity).environment(\.isInBar, false).imageScale(.medium)
        } else if isTitle || !isEditor, let entry = items(.center).first { entry.element.content } else if isEditor, !isTitle { if !sharesRow {
            let buttons = ForEach(Array(bar.items.filter(\.placement.isSecondary).enumerated()), id: \.offset) { $0.element.content.environment(\.labelStyle, AnyLabelStyle(kind: .iconOnly)) }
            if usesGlass { ChildrenReader(buttons.environment(\.fontWeight, .medium)) { if !$0.isEmpty { SharedBarGlass(children: Array($0)) } } } else { HStack(spacing: 29) { buttons }.imageScale(.large) } }
        } else if let own = items(.title).first, usesGlass || !isLarge || collapsed >= titleHeight - 1 { withMenu(own.element.content, label: nil)
        } else if !isUnderTabs || !isRoot || isEditor, let title = bar.title, !isLarge || isInlineLarge || collapsed >= titleHeight - 1 {
            let small = items(.subtitle).first?.element.content, hasSubtitle = usesGlass && (bar.subtitle != nil || small != nil)
            let text = VStack(alignment: hasInlineLarge ? .leading : .center, spacing: 0) {
                title.titleLook(hasInlineLarge ? look.largeTitle : look.title, hasInlineLarge ? .largeTitle.bold() : hasSubtitle ? .system(size: 15, weight: .semibold) : .headline).lineLimit(1).accessibilityAddTraits(.isHeader)
                if let small, usesGlass { small.imageScale(.large) } else if hasSubtitle { bar.subtitle.font(.caption).foregroundStyle(Color.secondary).lineLimit(1) }
            }
            withMenu(text, label: title)
        }
    }
    /// The title, which opens a menu if the app has one or shows a document.
    @ViewBuilder private func withMenu(_ text: some View, label: Text?) -> some View {
        if let newTitle, let renames = bar.renames {
            RenameField(text: Binding { newTitle } set: { self.newTitle = $0 }) { if !newTitle.isEmpty { renames.wrappedValue = newTitle }; self.newTitle = nil }
        } else if bar.titleMenu != nil || bar.document != nil || bar.renames != nil {
            Menu {
                if let document = bar.document { document }
                if let renames = bar.renames { (bar.titleMenu ?? AnyView(RenameButton())).renameAction { newTitle = renames.wrappedValue } } else { bar.titleMenu }
            } label: {
                if usesGlass {
                    HStack(spacing: 8) { text; Image(systemName: "chevron.down").font(.system(size: 9.5, weight: .bold)).foregroundStyle(Color.secondary).frame(width: 17, height: 17).background(Color.secondaryFill, in: Circle()).accessibilityHidden(true) }
                } else { HStack(spacing: 5) { text; Image(systemName: "chevron.down.circle.fill").font(.system(size: 17)).symbolRenderingMode(.hierarchical).foregroundStyle(Color.secondary).accessibilityHidden(true) } }
            }
            .buttonStyle(TitleMenuStyle()).environment(\.isInBar, !usesGlass).accessibilityLabel((label ?? bar.title ?? Text(verbatim: "")) + Text(verbatim: ", Actions Menu"))
        } else { text }
    }
    /// Measured with page `inline-large` of test app 14: as soon as the page scrolls, and on later pages, the title is small and in the
    /// middle. iOS 18 then has the usual large title on later pages.
    private var hasInlineLarge: Bool { bar.hasInlineLargeTitle && (isRoot || bar.isBesideSideBar) && search.offset.get() < 8 }
    private var isInlineLarge: Bool { bar.hasInlineLargeTitle && isRoot && !usesGlass }
    /// At the start instead of in the middle, if the app asks for that. A search field in place of the title takes the room there is.
    private var placedTitle: some View { ZStack { if hasItemAtStart { titleView.environment(\.fontWeight, .medium) } else { titleView } }.layoutValue(key: TitleAtStart.self, value: titleIsAtStart) }
    /// A phone's bar of the editor kind has its middle item there too, on iOS 27.2 but not on 18.0.
    private var titleIsAtStart: Bool { bar.isBesideSideBar || bar.titleAlignment == .leading && bar.mode != .large || hasItemAtStart || hasInlineLarge }
    private var hasItemAtStart: Bool { usesGlass && bar.isEditor && !isEditor && !items(.center).isEmpty }
    /// The buttons between two spacers share one piece of glass. A button with a glass style of its own does not take part.
    private func glassGroups(_ side: ToolbarItemPlacement.Side) -> some View {
        let groups = ordered(side).filter { !$0.placement.isEmphasized }.split(whereSeparator: \.isSpacer).map { Array($0.enumerated()) }
        return ForEach(Array(groups.enumerated()), id: \.offset) { _, group in
            ChildrenReader(ForEach(group, id: \.offset) { $0.element.barContent.environment(\.fontWeight, .medium).environment(\.barRow, .item) }) { children in
                ForEach(Array(children.split { $0.traits.drawsOwnGlass }.enumerated()), id: \.offset) { _, run in
                    if run.isOwn { ForEach(run.children, id: \.id) { $0 } } else { SharedBarGlass(children: run.children) }
                }
            }
        }
    }
    /// With a subtitle as measured on iOS 27.2, for text and for a view of the app's own.
    private func largeTitleInsets(hasSubtitle: Bool, isOwn: Bool) -> EdgeInsets {
        var insets = EdgeInsets(top: 3 + 2 / 3, leading: margin, bottom: 7 + 2 / 3, trailing: margin)
        if hasSubtitle { (insets.top, insets.bottom) = isOwn ? (11 + 2 / 3, 8) : (6 + 2 / 3, 13) } else if typeSize.isAccessibilitySize { (insets.top, insets.bottom) = (0, 4 + 1 / 3) }
        return insets
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !isSearching { Group { if usesGlass { glassButtons.modifier(BarButtonLook()) } else { BarLayout {
                HStack(spacing: 16) {
                    if let toggle { SplitToggleButton(toggle: toggle).padding(.leading, toggle.backBar == nil ? 0 : -1.5) }
                    if !isRoot, !bar.hidesBack {
                        Button(action: back) {
                            HStack(spacing: 5) {
                                Image(systemName: "chevron.backward").fontWeight(.semibold).accessibilityHidden(true).barElement(.chevron)
                                ViewThatFits(in: .horizontal) { (backTitle ?? Text("Back")).lineLimit(1); Text("Back").lineLimit(1); Color.clear.frame(width: 0, height: 20) }.barElement(.backTitle)
                            }
                            .contentShape(Rectangle().inset(by: -10))  // also between the two and around them
                        }
                        .accessibilityLabel(backTitle ?? Text("Back"))
                        .padding(.leading, -8)
                    }
                    if !items(.leading).isEmpty {
                        let buttons = ForEach(items(.leading), id: \.offset) { $0.element.content }
                        if let sideRoom, !isNarrowSearch { OfferWidth(width: sideRoom - (isRoot ? 0 : 60)) { CloserButtons(content: buttons) } } else { BarButtons(isTrailing: false, content: buttons).barElement(.item) }
                    }
                    if isEditor { titleView(isTitle: true).environment(\.labelStyle, AnyLabelStyle()) }
                }
                .modifier(BarButtonLook())
                HStack(spacing: 16) {
                    let buttons = ForEach(items(.trailing), id: \.offset) { $0.element.content.environment(\.fontWeight, $0.element.placement.isEmphasized ? .semibold : nil) }
                    if let buttonRoom {
                        OfferWidth(width: buttonRoom) { FewerButtons(content: buttons, symbol: "ellipsis.circle", all: BarButtons(isTrailing: true, content: buttons)) { BarButtonRow(isTrailing: true, children: $0) } }
                    } else { BarButtons(isTrailing: true, content: buttons).barElement(.item) }
                    inlineSearch.padding(.trailing, 1)
                }
                .modifier(BarButtonLook())
                ZStack { if !hasTitleRow { titleView.offset(y: hasInlineLarge ? 12 : 0) } }.barElement(.title).layoutValue(key: TitleAtStart.self, value: titleIsAtStart)
            }
            } }
            // Titles and buttons stop growing here, measured on iOS 18.0 and 27.2.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .padding(.horizontal, usesGlass && (isWide || hasWindowButtons) && !bar.isBesideSideBar ? 10 : margin)
            .frame(height: isInSheet && !usesGlass ? 56 : isPad ? 50 : 44)
            .frame(height: topTabsHeight > 0 && !usesGlass ? topTabsHeight : nil, alignment: .top)
            .padding(EdgeInsets(top: usesGlass && isInSheet ? (isWide || hasWindowButtons ? 10 : 16) : 0, leading: 0, bottom: usesGlass ? 10 : 0, trailing: 0))
            .transition(.besideSearch(onGlass: usesGlass))
            }
            if !isSearching, hasTitleRow {
                titleView.modifier(BarButtonLook()).tint(usesGlass ? Color.primary : nil).fontWeight(usesGlass ? .medium : nil).dynamicTypeSize(...DynamicTypeSize.xxLarge)
                    .frame(maxWidth: .infinity).padding(.horizontal, margin)
                    .frame(height: usesGlass ? 44 : 27).padding(.bottom, usesGlass ? 10 : 13.5)
                    .transition(.besideSearch(onGlass: usesGlass))
            }
            if isLarge, isInlineLarge { Color.clear.frame(height: max(titleHeight - collapsed, 0)) } else if isLarge, collapsed < titleHeight - 1, let title = bar.title {
                // Measured on iOS 27.2. The subtitle reaches into the title's line.
                let hasSubtitle = usesGlass && bar.hasLargeSubtitle, own = items(.largeSubtitle).first
                VStack(alignment: .leading, spacing: -2 - 1 / 3) {
                    if usesGlass, let own = items(.largeTitle).first { own.element.content } else {
                        title.titleLook(look.largeTitle, .largeTitle.bold()).lineLimit(1).accessibilityAddTraits(.isHeader).barElement(.largeTitle)
                    }
                    if hasSubtitle {
                        Group { if let own { own.element.content.imageScale(.large).frame(maxWidth: .infinity) } else { bar.subtitle.font(.caption2.weight(.medium)).foregroundStyle(Color.secondary).lineLimit(1) } }
                            .fixedSize(horizontal: false, vertical: true)
                            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { search.subtitleHeight.set($0, transaction: .current) }
                    }
                }
                    .padding(largeTitleInsets(hasSubtitle: hasSubtitle, isOwn: own != nil)).frame(minHeight: titleHeight, alignment: .bottom)
                    .frame(height: collapsed > 0 ? titleHeight - collapsed : (isWide || hasWindowButtons) && !typeSize.isAccessibilitySize ? titleHeight : nil, alignment: .bottom).clipped()
                    // It comes down with a page that is pulled down.
                    .offset(y: search.pull.get())
                    .transition(.aboveSearch(onGlass: usesGlass))
            }
            if let content = bar.search, !floats, !hasInlineSearch, fold < search.searchHeight {
                // Searching replaces the title and buttons until Cancel, unless the app keeps them.
                SearchRow(search: content, title: search, isSearching: isFieldOpen, fold: fold)
                .geometryGroup()  // The button that comes in stays level with the field.
                .padding(usesGlass ? EdgeInsets(top: isSearching && isInSheet && !isWide ? 16 : 0, leading: 16, bottom: min(10, search.searchHeight - fold), trailing: 16) : EdgeInsets(top: isSearching ? isWide ? 7 : 8 + 2 / 3 : 1, leading: isWide ? margin : 16, bottom: isSearching ? 7 + 1 / 3 : 15, trailing: isWide ? margin : 16))
                .offset(y: isSearching ? 0 : search.pull.get())
                .barElement(isFieldOpen ? nil : .search)
                if isFieldOpen, let scopes = bar.scopes { ScopeBar(scopes: scopes, search: content) }
            }
        }
        .onChange(of: isNarrowSearch, initial: true) { if sharesRow { tabsAreAway?.set(isNarrowSearch, transaction: .current) } }
        .barElement(usesGlass ? .glassBar : .bar)
    }
}

/// The button that confirms: a symbol lies on glass in the tint, as on iOS 27.2, and a text looks like other buttons.
private struct MainAction<Content: View>: View {
    let content: Content
    var body: some View {
        ChildrenReader(content.environment(\.fontWeight, .medium)) { plain in
            ChildrenReader(content.buttonStyle(.glassProminent)) { filled in
                ForEach(Array(plain.enumerated()), id: \.element.id) { index, child in
                    if child.traits.textLeading != nil || child.traits.drawsOwnGlass || !filled.indices.contains(index) { if child.traits.drawsOwnGlass { child } else { SharedBarGlass(children: [child]) } } else { filled[index] }
                }
            }
        }
    }
}
/// Bar buttons next to each other on one piece of glass.
struct SharedBarGlass: View {
    let children: [ChildView]
    @Environment(\.barButtonSize) private var size
    @Environment(\.isWideWindow) private var isOnPad
    static func padding(_ children: [ChildView], size: CGFloat, isOnPad: Bool = false) -> CGFloat {
        if children.count > 1 { return size > 44 ? 13 : 11 }
        // The buttons in a stack bring their own room.
        if size <= 44, children.allSatisfy(\.traits.holdsBarButtons) { return 4 }
        if size > 44, children.allSatisfy({ !$0.traits.isButton }) { return 5 }
        if children.contains(where: { $0.traits.textLeading != nil && $0.traits.isButton }) { return 16 }
        if children.contains(where: { $0.traits.textLeading != nil }) { return 5 }
        return isOnPad ? 7 : 6  // measured on iOS 27.2 with wide symbols (page wide-symbols of test app 14)
    }
    var body: some View {
        HStack(spacing: 30) { ForEach(children, id: \.id) { $0.frame(minWidth: isOnPad && size <= 44 && $0.traits.textLeading == nil ? 22 : nil) } }
            .padding(.horizontal, Self.padding(children, size: size, isOnPad: isOnPad)).frame(minWidth: size, minHeight: size)
            .barButtonGlass()
            .hiddenUnderMenu(children.allSatisfy(\.traits.isUnderMenu))
    }
}
private struct SearchSymbolLook: ViewModifier {
    @Environment(\.usesGlass) private var usesGlass
    func body(content: Content) -> some View { if usesGlass { content.barButtonGlass() } else { content } }
}
struct BarButtonLook: ViewModifier {
    @Environment(\.editMode) private var mode
    @Environment(\.usesGlass) private var usesGlass
    func body(content: Content) -> some View {
        content.environment(\.labelStyle, AnyLabelStyle(kind: .iconOnly)).environment(\.isInBar, true).imageScale(.large)
            // On iOS 18.0 "Edit" turns into "Done" at once, while the list still moves.
            .transaction(value: !usesGlass && mode?.wrappedValue.isEditing == true) { $0.animation = nil }
    }
}
/// Bar buttons next to each other without glass. Each has room on both sides, measured on iOS 18.0, except at the ends of the bar.
/// Buttons without glass take touches in the bar's whole height and a little beside them, however small their symbol is.
private final class BarTouchItem: UnaryItem {
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let nodes = super.render(in: rect, p, context)
        guard let chain = RenderNode.interactions(in: nodes), !chain.isEmpty else { return nodes }
        var room = RenderNode(id: id, frame: rect)
        room.contentShape = Path(room.bounds.insetBy(dx: -8, dy: min(0, (rect.height - 44) / 2)))
        room.interaction = chain.last
        for interaction in chain.dropLast().reversed() {
            var outer = RenderNode(id: id, frame: rect)
            room.frame.origin = .zero
            (outer.interaction, outer.children) = (interaction, [room])
            room = outer
        }
        return [room] + nodes  // below them, for what misses them
    }
}
private extension RenderNode {
    /// The handlers of the one control in these nodes, outermost first. Nil if there are several: where the app puts them into one item, each keeps its own size.
    static func interactions(in nodes: [RenderNode]) -> [Interaction]? {
        var found: [Interaction] = []
        for node in nodes {
            guard var inner = interactions(in: node.children) else { return nil }
            if let own = node.interaction { inner.insert(own, at: 0) }
            if !inner.isEmpty { guard found.isEmpty else { return nil }; found = inner }
        }
        return found
    }
}
private struct BarButtons<Content: View>: View {
    let isTrailing: Bool
    let content: Content
    var body: some View {
        ChildrenReader(content) { BarButtonRow(isTrailing: isTrailing, children: Array($0)) }
    }
}
private struct BarButtonRow: View {
    let isTrailing: Bool, children: [ChildView]
    var spacing: CGFloat = 8
    var body: some View {
            HStack(spacing: spacing) {
                ForEach(Array(children.enumerated()), id: \.element.id) { index, child in
                    let isSymbol = child.traits.textLeading == nil && child.traits.isButton, room: CGFloat = isSymbol ? 10.8 : 8
                    child.modifyItems { BarTouchItem($0, id: $1, env: $2) }.padding(EdgeInsets(top: 0, leading: index == 0 && !(isTrailing && child.traits.isButton) ? 0 : room, bottom: 0, trailing: child.traits.isButton && !(isTrailing && index == children.count - 1) ? room : 0))
                }
            }
    }
}
/// Offers its content this much room, whatever there is around it.
private struct OfferWidth: Layout {
    let width: CGFloat
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { subviews.first?.sizeThatFits(.init(width: width, height: proposal.height)) ?? .zero }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) { subviews.first?.place(at: bounds.origin, proposal: .init(width: width, height: bounds.height)) }
}
/// Buttons beside an iPad's tabs on iOS 18. Without room for all they move together, and then the last ones don't show.
private struct CloserButtons<Content: View>: View {
    let content: Content
    var body: some View {
        ChildrenReader(content) { children in
            let children = Array(children)
            ViewThatFits(in: .horizontal) {
                BarButtonRow(isTrailing: false, children: children)
                ForEach((0..<max(children.count, 1)).reversed(), id: \.self) { BarButtonRow(isTrailing: false, children: Array(children.prefix($0 + 1)), spacing: 0) }
                Color.clear.frame(width: 0, height: 0)
            }
        }
    }
}
/// Buttons beside an iPad's tabs. Those without room are in a menu at the end.
private struct FewerButtons<Content: View, All: View, Row: View>: View {
    let content: Content, symbol: String, all: All
    let row: @MainActor ([ChildView]) -> Row
    var body: some View {
        // These are only counted, so they don't open anything.
        ChildrenReader(content.stopsPreference(PresentationKey.self, true)) { children in
            let count = children.count
            ViewThatFits(in: .horizontal) {
                all
                ForEach((0..<max(count, 1)).reversed(), id: \.self) { kept in
                    ChildrenReader(Group {
                        content.environment(\.fontWeight, .medium)
                        Menu { ChildrenReader(content) { ForEach(Array($0.dropFirst(kept)), id: \.id) { $0 } }.environment(\.isInBar, false).environment(\.labelStyle, AnyLabelStyle()) } label: { Label("More", systemImage: symbol).labelStyle(.iconOnly) }
                    }) { parts in row(Array(parts.prefix(kept)) + Array(parts.suffix(1))) }
                }
            }
        }
    }
}
/// Whether the title of a bar goes beside the leading buttons.
private struct TitleAtStart: LayoutValueKey { static let defaultValue = false }
/// The same without glass. To keep the title in the middle, a long back button becomes "Back" and then only the arrow.
/// A title that doesn't fit there even so moves aside.
/// The distance between them is an estimate.
struct BarLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { proposal.replacingUnspecifiedDimensions(by: CGSize(width: 370, height: 44)) }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 3 else { return }
        let any = ProposedViewSize(width: nil, height: bounds.height), gap: CGFloat = 6
        let title = subviews[2].sizeThatFits(any).width, trailing = subviews[1].sizeThatFits(any).width
        var leading = subviews[0].sizeThatFits(any).width, offer = any
        let end = trailing > 0 ? bounds.maxX - trailing - gap : bounds.maxX
        if title > 0, leading > 0 {
            let middle = bounds.midX - title / 2 - gap - bounds.minX, aside = end - title - gap - bounds.minX
            for room in [middle, aside] where leading > room && (room == aside || bounds.midX + title / 2 <= end) {
                let smaller = ProposedViewSize(width: max(room, 0), height: bounds.height), width = subviews[0].sizeThatFits(smaller).width
                if width <= room || room == aside { (offer, leading) = (smaller, width); break }
            }
        } else if leading > end - bounds.minX {
            // No title between them, but many buttons at the end.
            offer = ProposedViewSize(width: max(end - bounds.minX, 0), height: bounds.height)
            leading = subviews[0].sizeThatFits(offer).width
        }
        let start = leading > 0 ? bounds.minX + leading + gap : bounds.minX
        subviews[0].place(at: CGPoint(x: bounds.minX, y: bounds.midY), anchor: .leading, proposal: offer)
        subviews[1].place(at: CGPoint(x: bounds.maxX, y: bounds.midY), anchor: .trailing, proposal: any)
        if subviews[2][TitleAtStart.self] {
            subviews[2].place(at: CGPoint(x: start, y: bounds.midY), anchor: .leading, proposal: ProposedViewSize(width: max(end - start, 0), height: bounds.height))
        } else if bounds.midX - title / 2 >= start, bounds.midX + title / 2 <= end {
            subviews[2].place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center, proposal: ProposedViewSize(width: 2 * min(bounds.midX - start, end - bounds.midX), height: bounds.height))
        } else {
            let room = max(end - start, 0), isLeft = bounds.midX - title / 2 < start
            subviews[2].place(at: CGPoint(x: isLeft ? start : end, y: bounds.midY), anchor: isLeft ? .leading : .trailing, proposal: ProposedViewSize(width: room, height: bounds.height))
        }
    }
}
/// The leading buttons, the trailing buttons and the title. The title is centred when there is room for that,
/// and otherwise follows the leading buttons.
struct GlassBarLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { proposal.replacingUnspecifiedDimensions(by: CGSize(width: 370, height: 44)) }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 3 else { return }
        let any = ProposedViewSize(width: nil, height: bounds.height), widths = subviews.map { $0.sizeThatFits(any).width }
        subviews[0].place(at: CGPoint(x: bounds.minX, y: bounds.midY), anchor: .leading, proposal: any)
        subviews[1].place(at: CGPoint(x: bounds.maxX, y: bounds.midY), anchor: .trailing, proposal: any)
        let start = widths[0] > 0 ? bounds.minX + widths[0] + 12 : bounds.minX, end = widths[1] > 0 ? bounds.maxX - widths[1] - 12 : bounds.maxX
        // Less than a point too wide for the middle, it moves over by that.
        let over = (max(start - bounds.midX + widths[2] / 2, 0), max(bounds.midX + widths[2] / 2 - end, 0))
        if !subviews[2][TitleAtStart.self], over.0 + over.1 < 1 {
            subviews[2].place(at: CGPoint(x: bounds.midX + over.0 - over.1, y: bounds.midY), anchor: .center, proposal: any)
        } else {
            subviews[2].place(at: CGPoint(x: start, y: bounds.midY), anchor: .leading, proposal: ProposedViewSize(width: max(end - start, 0), height: bounds.height))
        }
    }
}

public struct NavigationLink<Label: View, Destination: View>: View {
    let label: Label, target: NavigationEntry.Target?
    /// Opens and closes the screen from the app's state, for the older initializers.
    var isActive: Binding<Bool>?
    @State private var opened: Int?
    /// The one that a tap opened last.
    @State private var tapped: Int?
    @Environment(\.openedInColumn) private var openedInColumn
    @Environment(\.isFirstOfThree) private var isFirstOfThree
    @State private var latest = LatestScreen()
    @Environment(\.navigator) private var navigator
    @Environment(\.isInList) private var isInList
    @Environment(\.pickInList) private var pickInList
    @Environment(\.sidebarChosen) private var sidebarChosen
    @Environment(\.isOnChosenRow) private var isOnChosenRow
    @Environment(\.rowBadge) private var rowBadge
    @Environment(\.columnKind) private var column
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.navigationLinkIndicatorVisibility) private var arrow
    @Environment(\.isInButton) private var isInButton
    public init(@ViewBuilder destination: () -> Destination, @ViewBuilder label: () -> Label) { (self.label, target) = (label(), .view(AnyView(destination()))) }
    public init(destination: Destination, @ViewBuilder label: () -> Label) { (self.label, target) = (label(), .view(AnyView(destination))) }
    public init(destination: Destination, isActive: Binding<Bool>, @ViewBuilder label: () -> Label) { self.init(destination: destination, label: label); self.isActive = isActive }
    public init(isActive: Binding<Bool>, @ViewBuilder destination: () -> Destination, @ViewBuilder label: () -> Label) { self.init(destination: destination(), isActive: isActive, label: label) }
    public init<V: Hashable>(destination: Destination, tag: V, selection: Binding<V?>, @ViewBuilder label: () -> Label) {
        self.init(destination: destination, isActive: Binding(get: { selection.wrappedValue == tag }, set: {
            if $0 { selection.wrappedValue = tag } else if selection.wrappedValue == tag { selection.wrappedValue = nil }
        }), label: label)
    }
    public init<V: Hashable>(tag: V, selection: Binding<V?>, @ViewBuilder destination: () -> Destination, @ViewBuilder label: () -> Label) { self.init(destination: destination(), tag: tag, selection: selection, label: label) }
    public var body: some View {
        let _ = { if case .view(let view)? = target { latest.update(view) } }()
        if let isActive {
            button.onChange(of: isActive.wrappedValue, initial: true) { _, isOpen in
                if isOpen, opened == nil, let target {
                    opened = navigator?.push(current(target)) { opened = nil; isActive.wrappedValue = false }
                } else if !isOpen, let id = opened { opened = nil; navigator?.remove(id) }
            }
        } else { button }
    }
    private func current(_ target: NavigationEntry.Target) -> NavigationEntry.Target { if case .view(let view) = target { latest.open(view) } else { target } }
    private func open() { if let isActive { isActive.wrappedValue = true } else if case .value(let value)? = target, pickInList?(value) == true {} else if let target { tapped = navigator?.push(current(target), nil) } }
    private var isDisabled: Bool { target == nil || navigator == nil && pickInList == nil }
    @ViewBuilder private var button: some View {
        // In another button, as in a style that borrows the look of a row with an arrow, only that button takes the tap.
        if isInButton { row } else {
            let button = Button(action: open) { row.transformEnvironment(\.self) { if isShown || isChosen, !(usesGlass && isFirstOfThree) { $0 = $0.chosenInSidebar } } }
                .disabled(isDisabled)
            if isInList { button.buttonStyle(.plainRow).trait { $0.list.showsBadge = true; $0.list.isOpen = isShown; if case .value(let value)? = target { $0.list.link = value } } } else { button }
        }
    }
    /// Whether it is, or is in, the chosen row of a sidebar. A button's style would take the colors of that away.
    private var isChosen: Bool { if isOnChosenRow { true } else if case .value(let value)? = target { sidebarChosen?.contains(value) == true } else { false } }
    /// Whether its view is in the next column of an older split view.
    private var isShown: Bool { openedInColumn != nil && openedInColumn == (tapped ?? opened) }
    @ViewBuilder private var row: some View {
        if isInList {
            // The badge can be on the link or on what is in it.
            ChildrenReader(label) { children in
                HStack {
                    ForEach(children) { $0 }
                    Spacer()
                    if rowBadge == nil, let badge = children.lazy.compactMap(\.traits.list.badge).first { badge }
                    if arrow != .hidden, column != .sidebar { Image(systemName: "chevron.forward").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.tertiary).accessibilityHidden(true) }
                    // A badge of the link itself is after the arrow.
                    if let rowBadge { rowBadge.padding(.leading, 2 + 2 / 3) }
                }
            }
            .contentShape(Rectangle())
        } else { label }
    }
}
extension NavigationLink where Label == Text {
    public init(_ title: LocalizedStringKey, @ViewBuilder destination: () -> Destination) { self.init(destination: destination) { Text(title) } }
    public init(_ title: LocalizedStringKey, destination: Destination) { self.init(destination: destination) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, destination: Destination) { self.init(destination: destination) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, @ViewBuilder destination: () -> Destination) { self.init(destination: destination) { Text(title) } }
    public init(_ title: LocalizedStringKey, destination: Destination, isActive: Binding<Bool>) { self.init(destination: destination, isActive: isActive) { Text(title) } }
    public init(_ title: LocalizedStringKey, isActive: Binding<Bool>, @ViewBuilder destination: () -> Destination) { self.init(destination: destination(), isActive: isActive) { Text(title) } }
    public init<V: Hashable>(_ title: LocalizedStringKey, destination: Destination, tag: V, selection: Binding<V?>) { self.init(destination: destination, tag: tag, selection: selection) { Text(title) } }
    public init<V: Hashable>(_ title: LocalizedStringKey, tag: V, selection: Binding<V?>, @ViewBuilder destination: () -> Destination) { self.init(destination: destination(), tag: tag, selection: selection) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, destination: Destination, isActive: Binding<Bool>) { self.init(destination: destination, isActive: isActive) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, isActive: Binding<Bool>, @ViewBuilder destination: () -> Destination) { self.init(destination: destination(), isActive: isActive) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol, V: Hashable>(_ title: S, destination: Destination, tag: V, selection: Binding<V?>) { self.init(destination: destination, tag: tag, selection: selection) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol, V: Hashable>(_ title: S, tag: V, selection: Binding<V?>, @ViewBuilder destination: () -> Destination) { self.init(destination: destination(), tag: tag, selection: selection) { Text(title) } }
}
extension NavigationLink where Destination == Never {
    public init<P: Hashable>(value: P?, @ViewBuilder label: () -> Label) { (self.label, target) = (label(), value.map { .value(AnyHashable($0)) }) }
}
extension NavigationLink where Label == Text, Destination == Never {
    public init<P: Hashable>(_ title: LocalizedStringKey, value: P?) { self.init(value: value) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol, P: Hashable>(_ title: S, value: P?) { self.init(value: value) { Text(title) } }
}

// MARK: - Presentations

/// Keeps the view of the window apart from what is shown over it. Otherwise a sheet that opens would run it again, and a
/// root view with closures would never settle.
struct RootContent<Content: View>: View {
    private final class Box { let content: Content; init(_ content: Content) { self.content = content } }
    private let box: Box
    init(_ content: Content) { box = Box(content) }
    var body: Content { box.content }
}
struct Presentation: Identifiable {
    enum Kind { case sheet, popover, cover, alert, dialog, floating }
    let id: Int, kind: Kind, anchor: FloatingAnchor?, content: AnyView
    let dismiss: @MainActor () -> Void
    /// Menus and bubbles stay beside what opened them.
    var goesToWindow: Bool { kind != .floating && (kind != .dialog || anchor == nil) }
    var motion: Animation { kind == .alert || kind == .dialog ? .question : .present }
}
/// Sheets, covers and alerts that a part of a page opens, for a host as large as the window.
@_spi(Host) public struct OutsidePresentations {
    let list: [Presentation]
    public var isEmpty: Bool { list.isEmpty }
    @MainActor public func dismiss() { list.forEach { $0.dismiss() } }
    /// Nothing but what is presented, over whatever is behind the host
    @MainActor public static func view(of shown: OutsidePresentations?) -> AnyView {
        AnyView(Color.clear.ignoresSafeArea().allowsHitTesting(false).preference(key: PresentationKey.self, value: shown?.list ?? []))
    }
}
private struct OverOtherPageKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { @_spi(Host) public var isOverOtherPage: Bool { get { self[OverOtherPageKey.self] } set { self[OverOtherPageKey.self] = newValue } } }
struct PresentationKey: PreferenceKey {
    static var defaultValue: [Presentation] { [] }
    static func reduce(value: inout [Presentation], nextValue: () -> [Presentation]) { value += nextValue() }
}
/// Shows what the content presents, above it and with the presenter's environment.
struct PresentationRoot<Content: View>: View {
    let content: Content
    /// The window shows the one keyboard, above everything presented. In a menu it would also widen the panel.
    var isWindow = false
    /// Set while this is only a part of a page, such as a table's header. What opens then goes over the whole window, in a host of its own.
    var isPart: StateLocation<Bool>?
    /// Changes only when something opens or closes. What is in it then comes from `latest`, so that the page below isn't updated along:
    /// its glass tab bar would make its buttons anew, and with them what they present.
    @State private var presented: [Presentation] = []
    @State private var latest = StateLocation<[Presentation]>([])
    @State private var motion = Animation.present
    @State private var editMode = EditMode.inactive
    @State private var container = ContainerSize()
    @State private var preferredScheme: ColorScheme?
    @Environment(\.colorScheme) private var scheme
    /// Sheets that leave part of the screen behind them uncovered.
    @State private var partial: Set<Int> = []
    @State private var depths = SheetDepths()
    /// Sheets that leave what is behind them usable.
    @State private var open: Set<Int> = []
    /// Covers that may show what is behind them.
    @State private var seenThrough: Set<Int> = []
    @Environment(\.editing) private var editing
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.cardRadius) private var cardRadius
    @Environment(\.cardFoot) private var cardFoot
    @Environment(\.isWideWindow) private var isWide
    /// What a sheet below its full height, or any sheet on iOS 27, presents goes over the whole window, so the root around the sheet shows it.
    @Environment(\.isInPartialSheet) private var isInPartialSheet
    /// Which of these are for whoever shows the page around this
    private func handsOn(_ item: Presentation) -> Bool { item.goesToWindow && (isInPartialSheet || isPart?.get() == true && !(isWide && item.anchor != nil)) }
    var body: some View {
        let _ = isPart?.get()
        let holdsPreview = presented.contains { $0.anchor?.style == .preview }, isPlain = usesGlass || isWide
        let isSharing = isWindow && editing?.shared.get() != nil, blocker = presented.lastIndex { !open.contains($0.id) }
        // On iOS 27 a full sheet over another one leaves the top of that visible.
        let full = usesGlass && !isWide ? presented.filter { $0.kind == .sheet && !partial.contains($0.id) }.map(\.id) : []
        ZStack {
            // A cover takes the whole window, so what is under it stays alive without drawing.
            Single(content: Page(content: content)).modifyItems { [container] in AnchorItem($0, id: $0.id, env: $2) { container.report($1.frame.size, $2) } }.environment(\.containerSize, container).avoidsKeyboard()
                .environment(\.isTintDimmed, !usesGlass && (isSharing || presented.contains { $0.kind != .floating }))
                .environment(\.areControlsDimmed, isSharing || presented.contains { $0.kind != .floating || $0.anchor?.style == .popover })
                .effect { [isBehindMenu = presented.contains { $0.kind == .floating }, isBlocked = (blocker != nil || isSharing) && !AccessibilityElement.isTested] in
                    // Changes of the content have their own animations.
                    $0.resetsAnimation = true
                    if isBehindMenu || isBlocked { $0.accessibility = AccessibilityProperties(isHidden: isBehindMenu, isCovered: true) }
                }
                .testCovered(!presented.isEmpty)
                .effect {
                    // The screen behind a held view sinks back. On iOS 27 and in a wide window it only gets darker.
                    let scale: CGFloat = holdsPreview && !isPlain ? 0.955 : 1
                    $0.transforms = [.scale(x: scale, y: scale, anchor: .center)]
                    $0.blurRadius = holdsPreview && !isPlain ? 10 : 0
                }
                .modifyItems { [ids = usesGlass ? [] : presented.map(\.id), isCard = !usesGlass && presented.contains { ($0.kind == .sheet || $0.kind == .popover) && !partial.contains($0.id) }] in SheetBackdropItem($0, id: $1, env: $2, isCard: isCard, depth: { [depths] in ids.compactMap { depths.values[$0] }.max() }) }
                .transformPreference(KeyboardBarKey.self) { [isBehind = presented.contains { $0.kind == .cover || $0.kind == .sheet }] in if isBehind { $0 = [] } }
                .screen(isCovered: presented.contains { $0.kind == .cover && !seenThrough.contains($0.id) }, by: [], resetsAnimation: false)
                .modifyItems { [cardRadius, cardFoot] in cardRadius == nil ? $0 : CardClipItem($0, id: $1, env: $2, radius: cardRadius ?? 0, foot: cardFoot) }
                .environment(\.cardRadius, nil)
            // Behind a held view.
            if holdsPreview { (isPlain ? Color.black.opacity(preferredScheme ?? scheme == .dark ? 0.48 : 0.2) : Color(red: 24 / 255, green: 19 / 255, blue: 42 / 255).opacity(0.212)).ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true).transition(.opacity) }
            // A sheet or cover brings its own buttons for the keyboard.
            ForEach(presented) { item in PresentationView(opened: item, latest: latest, depths: depths, isBehind: full.contains(item.id) && full.last != item.id, isOver: full.contains(item.id) && full.first != item.id, setFull: { isFull in if isFull == partial.contains(item.id) { withAnimation(.present) { if isFull { partial.remove(item.id) } else { partial.insert(item.id) } } } })
                .modifier(OwnColorScheme(isCover: item.kind == .cover))
                // Only half-height sheets hand on what they present. The preview of a held row has that row's menu in it, which would open itself again.
                .stopsPreference(PresentationKey.self, item.kind != .sheet && item.kind != .popover)
                // The status bar goes by what is behind a sheet.
                .transformPreference(StatusBarKey.self) { if item.kind != .cover { $0 = StatusBarWish() } }
                .modifyItems { [cardRadius] in cardRadius == nil ? $0 : WindowItem($0, id: $1, env: $2) }
                .environment(\.cardRadius, nil).environment(\.isInFreeCard, false)
                .testCovered(item.id != presented.last?.id)
                .observePreference(SeeThroughKey.self) { if $0 != seenThrough.contains(item.id) { if $0 { seenThrough.insert(item.id) } else { seenThrough.remove(item.id) } } }
                .observePreference(OpenBehindKey.self) { if $0 != open.contains(item.id) { if $0 { open.insert(item.id) } else { open.remove(item.id) } } }
                .modifyItems { [isBlocked = (isSharing || presented.firstIndex { $0.id == item.id }.map { $0 < blocker ?? 0 } == true) && !AccessibilityElement.isTested] in isBlocked ? EffectItem($0, id: $1, env: $2) { $0.accessibility = AccessibilityProperties(isCovered: true) } : $0 }
            }
            if isWindow, let editing { ShareHost(shared: editing.shared) }
            if isWindow { KeyboardHost() }
        }
        .observePreference(PresentationKey.self) { all in
            let new = all.filter { !handsOn($0) }
            let old = Set(presented.map(\.id)), ids = Set(new.map(\.id))
            if let opened = new.first(where: { !old.contains($0.id) }) { motion = opened.kind == .floating ? (usesGlass ? .glassMenuOpen : .menuOpen) : opened.motion }
            else if let closed = presented.first(where: { !ids.contains($0.id) }) { motion = closed.kind == .floating ? (usesGlass ? .glassMenuClose : .menuClose) : closed.motion }
            latest.set(new, transaction: .current)
            if !presented.elementsEqual(new, by: { $0.id == $1.id && $0.kind == $1.kind && $0.anchor === $1.anchor }) { presented = new }
        }
        .transformPreference(PresentationKey.self) { $0 = $0.filter(handsOn) }
        .animation(motion, value: presented.map(\.id))
        .observePreference(KeyboardBarKey.self) { editing?.bar.set($0, transaction: .current) }
        .environment(\.editMode, $editMode)
        .observePreference(PreferredColorSchemeKey.self) { preferredScheme = $0 }
        .modifyItems { [fills = isWindow && preferredScheme != nil] in WindowColorItem($0, id: $1, env: $2, fills: fills) }
        .environment(\.colorScheme, preferredScheme ?? scheme)
    }
}
/// `preferredColorScheme` counts for the sheet, popover or cover that it is in, and for nothing around it.
private struct OwnColorScheme: ViewModifier {
    let isCover: Bool
    @State private var preferred: ColorScheme?
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        content.environment(\.colorScheme, preferred ?? scheme).environment(\.presenterScheme, scheme)
            .transformPreference(StatusBarKey.self) { [preferred] in if isCover, $0.scheme == nil { $0.scheme = preferred } }
            .observePreference(PreferredColorSchemeKey.self) { preferred = $0 }
            .stopsPreference(PreferredColorSchemeKey.self, true)
    }
}
private struct PresenterSchemeKey: EnvironmentKey { static var defaultValue: ColorScheme? { nil } }
extension EnvironmentValues { var presenterScheme: ColorScheme? { get { self[PresenterSchemeKey.self] } set { self[PresenterSchemeKey.self] = newValue } } }
/// A cover with a background of its own doesn't have to be opaque: with a clear one, the screen behind it stays in view.
private struct CoverView: View {
    let content: AnyView
    @State private var background: LatestBackground?
    var body: some View {
        Page(content: content).frame(maxWidth: .infinity, maxHeight: .infinity).avoidsKeyboard()
            .background { if let background { LatestBackgroundView(latest: background).ignoresSafeArea() } else { Color.systemBackground } }
            // It takes all touches, whatever it shows.
            .background { Color.clear.contentShape(Rectangle()).ignoresSafeArea() }
            .observePreference(PresentationSettingsKey.self) { background = $0.background }
            .preference(key: SeeThroughKey.self, value: background != nil)
    }
}
private struct SeeThroughKey: PreferenceKey { static var defaultValue: Bool { false }; static func reduce(value: inout Bool, nextValue: () -> Bool) {} }
struct PresentationView: View {
    let opened: Presentation
    var latest: StateLocation<[Presentation]>?
    var depths: SheetDepths?, isBehind = false, isOver = false
    let setFull: @MainActor (Bool) -> Void
    @Environment(\.isWideWindow) private var isWide
    @Environment(\.colorScheme) private var scheme
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.deviceFold) private var fold
    /// On a folding iPhone the middle is that of the whole window, also with a bar at the side. A guess.
    private var beside: Edge.Set { fold?.hasVerticalBar == true ? .horizontal : [] }
    var body: some View {
        let item = latest?.get().first { $0.id == opened.id } ?? opened
        switch item.kind {
        case .cover: CoverView(content: item.content).transition(.parts(insertion: [.window(.bottom, 1)], removal: [.window(.bottom, 1)])).zoomsFromSource()
        case .sheet where isWide:
            CardSheet(item: item, setFull: setFull).ignoresSafeArea(.container, edges: beside)
        case .sheet:
            SheetView(item: item, depths: depths, isBehind: isBehind, isOver: isOver, setFull: setFull)
        case .popover:
            PopoverView(item: item, setFull: setFull)
        case .dialog where (usesGlass || isWide) && item.anchor != nil:
            // The choices appear next to what they are about. A tap elsewhere cancels.
            if let anchor = item.anchor {
                ZStack {
                    Color.clear.contentShape(Rectangle()).ignoresSafeArea().onTapGesture { item.dismiss(); anchor.cancel?() }.accessibilityElement().accessibilityLabel("dismiss popup")
                    item.content.modifyItems { BubbleItem($0, id: $1, env: $2, anchor: anchor, isMenu: true) }.avoidsKeyboard()
                }
            }
        case .alert, .dialog:
            ZStack(alignment: item.kind == .alert ? .center : .bottom) {
                Color.black.opacity(scheme == .dark ? 0.48 : 0.2).ignoresSafeArea()
                item.content.padding(.horizontal, item.kind == .alert ? 0 : 8)
                    // Choices come from just below the screen: their own height and what is under them.
                    .transition(item.kind == .alert ? .parts(insertion: [.opacity, .scale(x: 1.2, y: 1.2, anchor: .center)], removal: [.opacity]) : .parts(insertion: [.move(.bottom), .window(.bottom, 0.04)], removal: [.move(.bottom), .window(.bottom, 0.04)]))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: item.kind == .alert ? .center : .bottom).avoidsKeyboard()
                    .ignoresSafeArea(.container, edges: beside)
            }
        case .floating:
            ZStack {
                Color.clear.contentShape(Rectangle()).ignoresSafeArea().onTapGesture(perform: item.dismiss).accessibilityHidden(true)
                if let anchor = item.anchor { item.content.modifyItems { FloatingItem($0, id: $1, env: $2, anchor: anchor) }.avoidsKeyboard() }
            }
        }
    }
}
/// Fills the window behind the view, however small that is.
private final class WindowColorItem: UnaryItem {
    let color: Paint?
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, fills: Bool) { color = fills ? AnyShapeStyle(Color.systemBackground).paint(in: env) : nil; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        guard let color else { return super.render(in: rect, p, context) }
        var back = RenderNode(id: -id, frame: context.container.offsetBy(dx: -context.origin.x, dy: -context.origin.y))
        back.content = .shape(Path(back.bounds), color, ShapeDrawing())
        return [back] + super.render(in: rect, p, context)
    }
}
/// Shrinks the screen behind a sheet into a card on black.
private final class SheetBackdropItem: UnaryItem {
    let isCard: Bool, isDark: Bool, isRoot: Bool, back: Paint, isOver: Bool, depth: @MainActor () -> CGFloat?
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, isCard: Bool, depth: @escaping @MainActor () -> CGFloat?) { self.depth = depth; isDark = env.colorScheme == .dark; back = AnyShapeStyle(Color.systemBackground).paint(in: env); isRoot = !env.isInSheet && !env.isFloating; self.isCard = isCard && isRoot; isOver = env.isOverOtherPage; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        guard isRoot else { return super.render(in: rect, p, context) }
        let window = context.container.offsetBy(dx: -context.origin.x, dy: -context.origin.y)
        if isOver {  // The page behind belongs to UIKit and keeps its size. It only gets darker.
            var dim = RenderNode(id: -id - (1 << 40), frame: window)
            dim.content = .shape(Path(dim.bounds), .color(.init(red: 0, green: 0, blue: 0, opacity: isDark ? 0.48 : 0.2)), ShapeDrawing())
            dim.opacity = isCard ? self.depth() ?? 1 : 0
            return [dim] + super.render(in: rect, p, context)
        }
        // The way down is even, and the sides come in a little sooner, by up to 16 points.
        let depth = self.depth() ?? (isCard ? 1 : 0), scale = 1 - 32 * depth * (1 + 0.38 * (1 - depth)) / max(window.width, 33)
        var black = RenderNode(id: -id, frame: window)
        black.opacity = depth > 0 ? 1 : 0
        // There from the first moment to the last.
        black.animation = depth > 0 ? .use(nil) : .transform { $0.map { _ in .linear(duration: 0.05).delay(0.35) } }
        black.content = .shape(Path(black.bounds), .color(.init(red: 0, green: 0, blue: 0)), ShapeDrawing())
        var card = RenderNode(id: id, frame: window.offsetBy(dx: 0, dy: depth * (context.safeArea.minY - context.container.minY)))
        // Never quite square, so that both forms have the same corners to blend.
        card.clip = RoundedRectangle(cornerRadius: depth == 1 ? 10 / scale : max(min(20 * depth, 1) * (context.safeArea.minY > 30 ? 55 - 45 * depth : 10), 0.001)).path(in: card.bounds)
        card.transforms = [.scale(x: scale, y: scale, anchor: .top)]
        // The content keeps its place in the window as far as its own layout can tell.
        card.children = super.render(in: rect.offsetBy(dx: -window.minX, dy: -window.minY), p, context.moved(by: window.origin))
        // The window's own color, which the black would hide otherwise.
        if depth > 0 {
            var page = RenderNode(id: -id - (2 << 41), frame: card.bounds)
            page.content = .shape(Path(page.bounds), back, ShapeDrawing())
            // There from the first moment to the last, like the black.
            page.transition = NodeTransition(insertion: [], removal: [.opacity], removalAnimation: .linear(duration: 0.05).delay(0.35))
            card.children.insert(page, at: 0)
        }
        var dim = RenderNode(id: -id - (1 << 40), frame: card.bounds)
        dim.content = .shape(Path(dim.bounds), .color(isDark ? .init(red: 1, green: 1, blue: 1, opacity: 0.08) : .init(red: 0, green: 0, blue: 0, opacity: 0.12)), ShapeDrawing())
        // Below the full height, the sheet's own shade covers the window.
        dim.opacity = isCard ? depth : 0
        card.children.append(dim)
        return [black, card]
    }
}
/// Adds a presentation while `isPresented`.
/// Builds its content in a body of its own, so that it follows the state that the closure reads.
/// A pushed screen, which changes along with the view that opened it.
@MainActor private final class LatestScreen {
    private let content = StateLocation<AnyView?>(nil)
    private var isOpen = false
    nonisolated init() {}
    func open(_ view: AnyView) -> NavigationEntry.Target {
        isOpen = true
        content.set(view, transaction: .current)
        return .view(AnyView(LatestScreenView(content: content)))
    }
    func update(_ view: AnyView) { if isOpen { content.set(view, transaction: .current) } }
}
private struct LatestScreenView: View {
    let content: StateLocation<AnyView?>
    var body: some View { content.get() }
}
private struct Deferred<Content: View>: View {
    let make: () -> Content
    var body: some View { make() }
}
struct PresentationSource<Content: View, Presented: View>: View {
    let content: Content, isPresented: Bool, kind: Presentation.Kind
    var anchor: FloatingAnchor?
    let dismiss: @MainActor () -> Void
    let presented: () -> Presented
    @Environment(\.self) private var environment
    @State private var id = PresentationSource.makeID()
    @State private var latest = LatestAction()
    private static func makeID() -> Int { Int.random(in: 1...Int.max) }
    var body: some View {
        let environment = environment, dismiss = dismiss, kind = kind, anchor = anchor, dismissal = latest.dismissal(dismiss)
        content.transformPreference(PresentationKey.self) { list in
            guard isPresented else { return }
            let view = PresentationRoot(content: Deferred(make: presented))
                .transformEnvironment(\.self) {
                    let float = $0.sheetFloat, isPartial = $0.isInPartialSheet, radius = $0.cardRadius, foot = $0.cardFoot, isFree = $0.isInFreeCard, isWide = $0.isWideWindow, width = $0.horizontalSizeClass
                    $0 = environment
                    ($0.sheetFloat, $0.isInPartialSheet) = (float, isPartial)
                    // A card or bubble is narrow, whatever it was opened from.
                    if isWide { ($0.isWideWindow, $0.horizontalSizeClass) = (true, width) }
                    ($0.cardRadius, $0.cardFoot, $0.isInFreeCard) = (radius, foot, isFree)
                    ($0.isFirstOfThree, $0.isOnPanel) = (false, false)
                    $0.dismiss = dismissal
                    $0.isPresented = true
                    $0.navigator = nil
                    $0.titleCollapse = nil
                    $0.tabBarEdge = nil
                    $0.outerSearch = nil
                    ($0.splitToggle, $0.columnKind, $0.columnFloats, $0.topTabsHeight, $0.tabRow, $0.tabPlacement, $0.hasTabsInSidebar) = (nil, .none, false, 0, 0, .init(), false)
                    $0.isFloating = kind == .floating
                    if kind == .floating { ($0.foregroundStyle, $0.font, $0.fontWeight, $0.buttonStyle, $0.pickerStyle, $0.labelStyle, $0.labelsAreHidden) = (nil, nil, nil, nil, .automatic, AnyLabelStyle(), false); if $0.usesGlass { $0.imageScale = .medium } } else { $0.isInSheet = kind == .sheet || kind == .popover }
                    // The color of a button's label is not for what is presented from inside it. An app's own color stays.
                    if $0.foregroundStyle?.isButtons == true { $0.foregroundStyle = nil }
                    // What a bar sets for its buttons is not for the sheets that open from them.
                    if $0.isInBar { ($0.labelStyle, $0.imageScale, $0.fontWeight) = (AnyLabelStyle(), .medium, nil) }
                    $0.isInMenu = false
                    $0.isInBar = false
                    $0.isTintDimmed = false
                    $0.areControlsDimmed = false
                    $0.isInList = false
                    $0.surface = nil
                }
            list.append(Presentation(id: id, kind: kind, anchor: anchor, content: AnyView(view), dismiss: dismiss))
        }
    }
}
/// Two buttons of an alert beside each other, or one above the other, the second one first, if a title needs more than its half.
private struct AlertPair: Layout {
    private func isStacked(_ width: CGFloat, _ views: Subviews) -> Bool { views.contains { $0.sizeThatFits(.unspecified).width > (width - 8) / 2 } }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width, isStacked = isStacked(width, subviews)
        let heights = subviews.map { $0.sizeThatFits(ProposedViewSize(width: isStacked ? width : (width - 8) / 2, height: nil)).height }
        return CGSize(width: width, height: isStacked ? heights.reduce(0, +) + 8 * CGFloat(max(heights.count - 1, 0)) : heights.max() ?? 0)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let isStacked = isStacked(bounds.width, subviews)
        var at = bounds.origin
        for view in isStacked ? Array(subviews.reversed()) : Array(subviews) {
            let size = ProposedViewSize(width: isStacked ? bounds.width : (bounds.width - 8) / 2, height: isStacked ? nil : bounds.height)
            view.place(at: at, proposal: size)
            if isStacked { at.y += view.sizeThatFits(size).height + 8 } else { at.x += size.width! + 8 }
        }
    }
}
struct AlertBody<Message: View, Actions: View>: View {
    let title: Text?, message: Message, actions: Actions, isDialog: Bool
    var anchor: FloatingAnchor?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.tintColor) private var tintColor
    var body: some View { card.testContainer(isDialog ? "sheet" : "alert", label: title) }
    @ViewBuilder private var card: some View { if usesGlass { glass } else if isDialog, isWide, anchor != nil { choices } else if isDialog { dialog } else { opaque } }
    @Environment(\.isWideWindow) private var isWide
    /// In a bubble. A tap elsewhere is Cancel.
    private var choices: some View {
        ChildrenReader(actions.environment(\.isInAlert, true).font(.system(size: 20))) { children in
            let cancel = children.filter { $0.traits.buttonRole == .cancel }, others = children.filter { $0.traits.buttonRole != .cancel }
            VStack(spacing: 0) {
                if hasHeader {
                    VStack(spacing: 6) { title?.fontWeight(.semibold); message }.font(.system(size: 13)).foregroundStyle(Color.secondary).multilineTextAlignment(.center)
                        .padding(EdgeInsets(top: 14.5, leading: 16, bottom: 24.5, trailing: 16)).frame(maxWidth: .infinity)
                }
                ForEach(Array(others.enumerated()), id: \.element.id) { index, child in
                    if index > 0 || hasHeader { Divider() }
                    child.frame(maxWidth: .infinity, minHeight: 57).contentShape(Rectangle()).modifyItems { AlertActionItem($0, id: $1, env: $2, dismiss: dismiss) }
                }
            }
            .frame(width: 304)
            .background { ForEach(cancel) { $0.modifyItems { [anchor] in CancelItem($0, id: $1, env: $2, anchor: anchor) } } }
        }
    }
    /// The choices at the bottom of the screen, with Cancel on a card of its own.
    private var dialog: some View {
        ChildrenReader(actions.environment(\.isInAlert, true).font(.system(size: 20))) { children in
            let cancel = children.filter { $0.traits.buttonRole == .cancel }, others = children.filter { $0.traits.buttonRole != .cancel }
            let choice = { (child: ChildView) in child.frame(maxWidth: .infinity, minHeight: 57).contentShape(Rectangle()).modifyItems { AlertActionItem($0, id: $1, env: $2, dismiss: dismiss) } }
            VStack(spacing: 8) {
                VStack(spacing: 0) {
                    if hasHeader {
                        VStack(spacing: 6 + 1 / 3) { title?.fontWeight(.semibold); message }.font(.system(size: 13)).foregroundStyle(Color.secondary).multilineTextAlignment(.center)
                            .padding(EdgeInsets(top: 14 + 2 / 3, leading: 16, bottom: 24 + 2 / 3, trailing: 16)).frame(maxWidth: .infinity)
                    }
                    ForEach(Array(others.enumerated()), id: \.element.id) { index, child in
                        if index > 0 || hasHeader { Divider() }
                        choice(child)
                    }
                }
                .background(scheme == .dark ? Color(white: 0.128) : Color(white: 0.941), in: RoundedRectangle(cornerRadius: 13))
                Group { if cancel.isEmpty { Button("Cancel", role: .cancel) { dismiss() }.environment(\.isInAlert, true).font(.system(size: 20)).frame(maxWidth: .infinity, minHeight: 57) } else { ForEach(cancel) { choice($0) } } }
                    .background(scheme == .dark ? Color(red: 44 / 255, green: 44 / 255, blue: 46 / 255) : Color.white, in: RoundedRectangle(cornerRadius: 13))
            }
        }
    }
    private var hasHeader: Bool { title != nil || !(message is EmptyView) }
    private var glass: some View {
        VStack(alignment: .leading, spacing: isDialog ? 20 : 21) {
            if !isDialog || hasHeader { VStack(alignment: .leading, spacing: 8) { title?.font(.system(size: 17, weight: .semibold)); message.font(.system(size: 15)).lineSpacing(1.6).foregroundStyle(Color.adaptive(0x3C3C43, 0xFFFFFF, 0.6, 0.36)) }.environment(\.avoidsOrphans, true).padding(EdgeInsets(top: 22, leading: 30, bottom: 0, trailing: 30)) }
            ChildrenReader(actions.environment(\.isInAlert, true).environment(\.prominentTint, tintColor).fontWeight(.medium).tint(Color.primary)) { children in
                let fields = children.filter(\.traits.isTextInput), children = children.filter { !$0.traits.isTextInput }
                let cancel = children.filter { $0.traits.buttonRole == .cancel }, others = children.filter { $0.traits.buttonRole != .cancel }
                let choice = { (child: AnyView, role: ButtonRole?) in child.glassBlend(isEnabled: role == .destructive).frame(maxWidth: .infinity, minHeight: 48).background(Color.primary.opacity(0.12), in: Capsule()) }
                if !fields.isEmpty { VStack(spacing: 8) { ForEach(fields) { $0 } }.fontWeight(.regular).padding(EdgeInsets(top: -5, leading: 15, bottom: -1, trailing: 15)) }
                Group {
                    if isDialog {
                        VStack(spacing: 8) { ForEach(others) { choice(AnyView($0.modifyItems { AlertActionItem($0, id: $1, env: $2, dismiss: dismiss) }), $0.traits.buttonRole) } }
                            .background { ForEach(cancel) { $0.modifyItems { [anchor] in CancelItem($0, id: $1, env: $2, anchor: anchor) } } }
                    } else if children.isEmpty { choice(AnyView(Button("OK") { dismiss() }), nil) } else if children.count == 2 {
                        AlertPair { ForEach(cancel + others) { choice(AnyView($0.modifyItems { AlertActionItem($0, id: $1, env: $2, dismiss: dismiss) }), $0.traits.buttonRole) } }
                    } else {
                        VStack(spacing: 8) { ForEach(others + cancel) { choice(AnyView($0.modifyItems { AlertActionItem($0, id: $1, env: $2, dismiss: dismiss) }), $0.traits.buttonRole) } }
                    }
                }
                .padding(EdgeInsets(top: isDialog && !hasHeader ? 16 : 0, leading: 16, bottom: 16, trailing: 16))
            }
        }
        .frame(width: isDialog ? (isWide ? 288 : 240) : 320)
        .fixedSize(horizontal: false, vertical: true)
        .glassEffect(isDialog ? .identity : .frosted, in: RoundedRectangle(cornerRadius: 34))
    }
    private var opaque: some View {
        VStack(spacing: 0) {
            VStack(spacing: 3 + 2 / 3) { title?.font(.system(size: 17, weight: .semibold)); message.font(.system(size: 13)) }.environment(\.avoidsOrphans, true).multilineTextAlignment(.center).padding(EdgeInsets(top: 19 + 2 / 3, leading: 16, bottom: 20, trailing: 16))
            ChildrenReader(actions.environment(\.isInAlert, true)) { children in
                // Two choices sit side by side with Cancel first. In a longer list Cancel is last.
                let fields = children.filter(\.traits.isTextInput), children = children.filter { !$0.traits.isTextInput }
                let cancel = children.filter { $0.traits.buttonRole == .cancel }, others = children.filter { $0.traits.buttonRole != .cancel }
                if !fields.isEmpty { VStack(spacing: 6) { ForEach(fields) { $0 } }.padding(EdgeInsets(top: 2 / 3, leading: 16, bottom: 12, trailing: 16)) }
                if children.count == 2 {
                    Divider()
                    HStack(spacing: 0) {
                        ForEach(Array((cancel + others).enumerated()), id: \.element.id) { index, child in
                            child.frame(maxWidth: .infinity, minHeight: 44).modifyItems { AlertActionItem($0, id: $1, env: $2, dismiss: dismiss) }
                                .overlay(alignment: .leading) { if index > 0 { Rectangle().fill(Color.separator).frame(width: 1 / 3) } }
                        }
                    }
                } else { VStack(spacing: 0) {
                    if children.isEmpty { Divider(); Button("OK") { dismiss() }.frame(maxWidth: .infinity, minHeight: 44) }
                    ForEach(others + cancel) { child in
                        Divider()
                        // Every choice also closes the alert.
                        child.frame(maxWidth: .infinity, minHeight: 44).modifyItems { AlertActionItem($0, id: $1, env: $2, dismiss: dismiss) }
                    }
                } }
            }
        }
        .frame(width: 270)
        .fixedSize(horizontal: false, vertical: true)
        .background(scheme == .dark ? Color(white: 0.123) : Color(red: 0.937, green: 0.937, blue: 0.945), in: RoundedRectangle(cornerRadius: 14))
    }
}
/// Draws nothing, and keeps what the Cancel button would do.
private final class CancelItem: UnaryItem {
    let anchor: FloatingAnchor?
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, anchor: FloatingAnchor?) { self.anchor = anchor; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        func find(_ nodes: [RenderNode]) -> (() -> Void)? {
            for node in nodes { if let found = node.interaction?.onTap ?? find(node.children) { return found } }
            return nil
        }
        anchor?.cancel = find(base.render(in: rect, p, context))
        return []
    }
}
final class AlertActionItem: UnaryItem {
    let dismiss: DismissAction
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, dismiss: DismissAction) { self.dismiss = dismiss; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        node.children = base.render(in: node.bounds, p, context.moved(by: rect.origin))
        node.contentShape = Path(node.bounds)
        node.accessibility = AccessibilityProperties(givesFrameToContent: true)
        func wrap(_ nodes: [RenderNode]) -> Interaction? {
            for node in nodes { if let found = node.interaction ?? wrap(node.children) { return found } }
            return nil
        }
        if let action = wrap(node.children), let tap = action.onTap, action.isEnabled {
            action.onTap = { [dismiss] in dismiss(); tap() }
            node.interaction = action
        }
        return [node]
    }
}
extension View {
    fileprivate func present<V: View>(_ isPresented: Bool, _ kind: Presentation.Kind, anchor: FloatingAnchor? = nil, dismiss: @escaping @MainActor () -> Void, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> V) -> AnyView {
        AnyView(PresentationSource(content: self, isPresented: isPresented, kind: kind, anchor: anchor, dismiss: dismiss, presented: content)
            .onChange(of: isPresented) { _, new in if !new { onDismiss?() } })
    }
    nonisolated public func sheet<V: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> V) -> some View {
        modifier(BoolPresentation(isPresented: isPresented) { $0.present($1, .sheet, dismiss: { isPresented.wrappedValue = false }, onDismiss: onDismiss, content: content) })
    }
    nonisolated public func popover<V: View>(isPresented: Binding<Bool>, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge? = nil, @ViewBuilder content: @escaping () -> V) -> some View {
        modifier(PopoverSource(isPresented: isPresented, edge: arrowEdge, presented: content))
    }
    nonisolated public func popover<Item: Identifiable, V: View>(item: Binding<Item?>, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge? = nil, @ViewBuilder content: @escaping (Item) -> V) -> some View {
        modifier(PopoverSource(isPresented: Binding(get: { item.wrappedValue != nil }, set: { if !$0 { item.wrappedValue = nil } }), edge: arrowEdge) { if let value = item.wrappedValue { content(value).id(value.id) } })
    }
    nonisolated public func fullScreenCover<V: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> V) -> some View {
        modifier(BoolPresentation(isPresented: isPresented) { $0.present($1, .cover, dismiss: { isPresented.wrappedValue = false }, onDismiss: onDismiss, content: content) })
    }
    nonisolated public func sheet<Item: Identifiable, V: View>(item: Binding<Item?>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping (Item) -> V) -> some View {
        modifier(ItemPresentation(item: item) { view, value in
            view.present(value != nil, .sheet, dismiss: { item.wrappedValue = nil }, onDismiss: onDismiss) { if let value { content(value).id(value.id) } }
        })
    }
    func presentation<V: View>(_ isPresented: Binding<Bool>, _ kind: Presentation.Kind, @ViewBuilder _ content: @escaping () -> V) -> some View {
        modifier(BoolPresentation(isPresented: isPresented) { $0.present($1, kind, dismiss: { isPresented.wrappedValue = false }, content: content) })
    }
    func presentation<Item: Identifiable, V: View>(_ item: Binding<Item?>, _ kind: Presentation.Kind, @ViewBuilder _ content: @escaping (Item) -> V) -> some View {
        modifier(ItemPresentation(item: item) { view, value in
            view.present(value != nil, kind, dismiss: { item.wrappedValue = nil }) { if let value { content(value).id(value.id) } }
        })
    }
    nonisolated public func alert<A: View, M: View>(_ title: Text, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View {
        let buttons = actions(), text = message()
        return presentation(isPresented, .alert) { AlertBody(title: title, message: text, actions: buttons, isDialog: false) }
    }
    nonisolated public func alert<A: View>(_ title: Text, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A) -> some View { alert(title, isPresented: isPresented, actions: actions) { EmptyView() } }
    nonisolated public func alert<A: View, M: View, T>(_ title: Text, isPresented: Binding<Bool>, presenting data: T?, @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M) -> some View {
        alert(title, isPresented: isPresented) { if let data { actions(data) } } message: { if let data { message(data) } }
    }
    nonisolated public func alert<A: View, T>(_ title: Text, isPresented: Binding<Bool>, presenting data: T?, @ViewBuilder actions: (T) -> A) -> some View { alert(title, isPresented: isPresented) { if let data { actions(data) } } }
    nonisolated public func alert<A: View, M: View>(_ title: LocalizedStringKey, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { alert(Text(title), isPresented: isPresented, actions: actions, message: message) }
    nonisolated public func alert<A: View>(_ title: LocalizedStringKey, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A) -> some View { alert(Text(title), isPresented: isPresented, actions: actions) }
    nonisolated public func alert<A: View, M: View, T>(_ title: LocalizedStringKey, isPresented: Binding<Bool>, presenting data: T?, @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M) -> some View { alert(Text(title), isPresented: isPresented, presenting: data, actions: actions, message: message) }
    nonisolated public func alert<A: View, T>(_ title: LocalizedStringKey, isPresented: Binding<Bool>, presenting data: T?, @ViewBuilder actions: (T) -> A) -> some View { alert(Text(title), isPresented: isPresented, presenting: data, actions: actions) }
    @_disfavoredOverload nonisolated public func alert<A: View, M: View, S: StringProtocol>(_ title: S, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { alert(Text(title), isPresented: isPresented, actions: actions, message: message) }
    @_disfavoredOverload nonisolated public func alert<A: View, S: StringProtocol>(_ title: S, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A) -> some View { alert(Text(title), isPresented: isPresented, actions: actions) }
    @_disfavoredOverload nonisolated public func alert<A: View, M: View, T, S: StringProtocol>(_ title: S, isPresented: Binding<Bool>, presenting data: T?, @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M) -> some View { alert(Text(title), isPresented: isPresented, presenting: data, actions: actions, message: message) }
    @_disfavoredOverload nonisolated public func alert<A: View, T, S: StringProtocol>(_ title: S, isPresented: Binding<Bool>, presenting data: T?, @ViewBuilder actions: (T) -> A) -> some View { alert(Text(title), isPresented: isPresented, presenting: data, actions: actions) }
    nonisolated public func confirmationDialog<A: View, M: View>(_ title: Text, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View {
        let buttons = actions(), text = message()
        return modifier(DialogSource(isPresented: isPresented) { AlertBody(title: titleVisibility == .visible ? title : nil, message: text, actions: buttons, isDialog: true, anchor: $0) })
    }
    nonisolated public func confirmationDialog<A: View>(_ title: Text, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A) -> some View { confirmationDialog(title, isPresented: isPresented, titleVisibility: titleVisibility, actions: actions) { EmptyView() } }
    nonisolated public func confirmationDialog<A: View, M: View, T>(_ title: Text, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, presenting data: T?, @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M) -> some View {
        confirmationDialog(title, isPresented: isPresented, titleVisibility: titleVisibility) { if let data { actions(data) } } message: { if let data { message(data) } }
    }
    nonisolated public func confirmationDialog<A: View, T>(_ title: Text, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, presenting data: T?, @ViewBuilder actions: (T) -> A) -> some View { confirmationDialog(title, isPresented: isPresented, titleVisibility: titleVisibility) { if let data { actions(data) } } }
    nonisolated public func confirmationDialog<A: View, M: View>(_ title: LocalizedStringKey, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { confirmationDialog(Text(title), isPresented: isPresented, titleVisibility: titleVisibility, actions: actions, message: message) }
    nonisolated public func confirmationDialog<A: View>(_ title: LocalizedStringKey, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A) -> some View { confirmationDialog(Text(title), isPresented: isPresented, titleVisibility: titleVisibility, actions: actions) }
    nonisolated public func confirmationDialog<A: View, M: View, T>(_ title: LocalizedStringKey, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, presenting data: T?, @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M) -> some View { confirmationDialog(Text(title), isPresented: isPresented, titleVisibility: titleVisibility, presenting: data, actions: actions, message: message) }
    nonisolated public func confirmationDialog<A: View, T>(_ title: LocalizedStringKey, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, presenting data: T?, @ViewBuilder actions: (T) -> A) -> some View { confirmationDialog(Text(title), isPresented: isPresented, titleVisibility: titleVisibility, presenting: data, actions: actions) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View, M: View, S: StringProtocol>(_ title: S, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { confirmationDialog(Text(title), isPresented: isPresented, titleVisibility: titleVisibility, actions: actions, message: message) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View, S: StringProtocol>(_ title: S, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A) -> some View { confirmationDialog(Text(title), isPresented: isPresented, titleVisibility: titleVisibility, actions: actions) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View, M: View, T, S: StringProtocol>(_ title: S, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, presenting data: T?, @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M) -> some View { confirmationDialog(Text(title), isPresented: isPresented, titleVisibility: titleVisibility, presenting: data, actions: actions, message: message) }
    @_disfavoredOverload nonisolated public func confirmationDialog<A: View, T, S: StringProtocol>(_ title: S, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, presenting data: T?, @ViewBuilder actions: (T) -> A) -> some View { confirmationDialog(Text(title), isPresented: isPresented, titleVisibility: titleVisibility, presenting: data, actions: actions) }
    nonisolated public func alert<E: LocalizedError, A: View>(isPresented: Binding<Bool>, error: E?, @ViewBuilder actions: () -> A) -> some View {
        alert(Text(verbatim: error?.errorDescription ?? ""), isPresented: isPresented, actions: actions)
    }
    nonisolated public func alert<E: LocalizedError, A: View, M: View>(isPresented: Binding<Bool>, error: E?, @ViewBuilder actions: (E) -> A, @ViewBuilder message: (E) -> M) -> some View {
        alert(Text(verbatim: error?.errorDescription ?? ""), isPresented: isPresented, presenting: error, actions: actions, message: message)
    }
}
/// The part of a view that a popover points at. Only its whole bounds are used so far.
public enum PopoverAttachmentAnchor: Sendable {
    public struct Source: Sendable { public static let bounds = Self(); public static func rect(_ rect: CGRect) -> Self { Self() } }
    case rect(Source), point(UnitPoint)
}
private struct PopoverSource<Presented: View>: ViewModifier {
    @Binding var isPresented: Bool
    let edge: Edge?, presented: () -> Presented
    @State private var anchor = FloatingAnchor()
    init(isPresented: Binding<Bool>, edge: Edge?, @ViewBuilder presented: @escaping () -> Presented) { (_isPresented, self.edge, self.presented) = (isPresented, edge, presented) }
    func body(content: Content) -> some View {
        let _ = anchor.edge = edge
        content.modifyItems { [anchor] in FloatingAnchorItem($0, id: $1, env: $2, anchor: anchor) }
            .present(isPresented, .popover, anchor: anchor, dismiss: { isPresented = false }, content: presented)
    }
}
struct DialogSource<Presented: View>: ViewModifier {
    @Binding var isPresented: Bool
    let presented: (FloatingAnchor) -> Presented
    @State private var anchor = FloatingAnchor()
    init(isPresented: Binding<Bool>, @ViewBuilder presented: @escaping (FloatingAnchor) -> Presented) { (_isPresented, self.presented) = (isPresented, presented) }
    func body(content: Content) -> some View {
        content.modifyItems { [anchor] in FloatingAnchorItem($0, id: $1, env: $2, anchor: anchor) }
            .present(isPresented, .dialog, anchor: anchor, dismiss: { isPresented = false }) { [anchor] in presented(anchor) }
    }
}
/// These read the binding in a body, so that the presenter updates when it changes.
private struct BoolPresentation: ViewModifier {
    @Binding var isPresented: Bool
    let build: (Content, Bool) -> AnyView
    init(isPresented: Binding<Bool>, build: @escaping (Content, Bool) -> AnyView) { (_isPresented, self.build) = (isPresented, build) }
    func body(content: Content) -> some View { build(content, isPresented) }
}
private struct ItemPresentation<Item>: ViewModifier {
    @Binding var item: Item?
    let build: (Content, Item?) -> AnyView
    init(item: Binding<Item?>, build: @escaping (Content, Item?) -> AnyView) { (_item, self.build) = (item, build) }
    func body(content: Content) -> some View { build(content, item) }
}

// MARK: - Tabs

struct TabItemKey: PreferenceKey {
    /// Without a title its tabs stand in the row at the top by themselves.
    struct Section { let id: Int, title: AnyView?; var startsClosed = false, actions: AnyView? }
    /// The last three are for wide windows. A phone shows all its tabs in one bar.
    struct Item { let label: AnyView; var badge: Text?, isSearch = false, /** Has a round button of its own beside the bar. */ isProminent = false, section: Section?, isPinned = false, isInBar = true, isInSidebar = true
        /// Asked for by the app. iOS 27.2 shows the tab in the bar of a wide window all the same.
        var isHiddenInBar = false, isMore = false
        /// Set by modifiers on the tab, see TabContent.swift. The changes are for its button in a bar, or in the sidebar.
        var isDisabled = false, customID: String?, changes: [@MainActor (AnyView, _ isInSidebar: Bool) -> AnyView] = []
    }
    static var defaultValue: [Item] { [] }
    static func reduce(value: inout [Item], nextValue: () -> [Item]) { value += nextValue() }
}
extension View {
    nonisolated public func tabItem<V: View>(@ViewBuilder _ label: () -> V) -> some View {
        let label = label(), content = (label as? any StackedContent)?.stacked ?? AnyView(label)
        return Single(content: Page(content: self)).tabVisibility().preference(key: TabItemKey.self, value: [.init(label: content)])
    }
}
/// Which of more than five tabs have a place in the bar. On iOS 27.2 pinned tabs and search do, and the first of the
/// others. Before iOS 26 it is just the first four.
struct TabOverflow {
    let bar: [Int], more: [Int]
    init?(_ labels: [TabItemKey.Item], keepsPinned: Bool) {
        guard labels.count > 5 else { return nil }
        guard keepsPinned else { (bar, more) = (Array(0..<4), Array(4..<labels.count)); return }
        let all = labels.indices, search = all.filter { labels[$0].isSearch }.prefix(1), pinned = all.filter { labels[$0].isPinned && !search.contains($0) }.prefix(4 - search.count)
        bar = Array(all.filter { !search.contains($0) && !pinned.contains($0) }.prefix(4 - search.count - pinned.count)) + pinned + search
        more = all.filter { [bar] in !bar.contains($0) }
    }
}
/// The last tab, if there are more than fit. A page from its list has a bar above its own, with a button that leads
/// back. It is one object, so that
/// the pages aren't built again whenever their bar is.
final class MoreTab {
    let showsList = StateLocation(false), bar: StateLocation<BarContent>, pageBar = StateLocation(BarContent()), title: TitleCollapse
    /// The page from the list that was open last. The tab returns to it, and a second tap leads to the list.
    var page: Int?
    @MainActor init() { (bar, title) = (StateLocation(BarContent(title: Text("More"))), TitleCollapse()) }
    @MainActor func setList(_ new: Bool) { if showsList.current != new { showsList.set(new, transaction: .current) } }
}
private struct MoreTabKey: EnvironmentKey { static var defaultValue: MoreTab? { nil } }
extension EnvironmentValues { var moreTab: MoreTab? { get { self[MoreTabKey.self] } set { self[MoreTabKey.self] = newValue } } }
/// A page from the list, under a bar with the way back. A stack in the page keeps its own bar below that.
private struct MorePage<Page: View>: View {
    let more: MoreTab, page: Page
    var body: some View {
        VStack(spacing: 0) {
            NavigationBarHost(bar: more.pageBar, title: more.title, previous: more.bar, floats: { _ in false }, back: { [more] in more.page = nil; more.setList(true) }).zIndex(1)
            page.modifyItems { [more] in ContentTopItem($0, id: $1, env: $2, title: more.title) }
                .observePreference(BarKey.self) { [more] in more.pageBar.set($0, transaction: .current) }
        }
    }
}
/// The list behind the last tab.
private struct MoreTabs: View {
    let labels: [TabItemKey.Item], shown: [Int], select: @MainActor (Int) -> Void
    private func icon(_ offset: Int) -> some View {
        TopTabLabel(content: labels[offset].label, part: .icon).environment(\.fillsSymbols, true).imageScale(.medium).foregroundStyle(TintShapeStyle())
    }
    var body: some View {
        NavigationStack {
            List {
                ForEach(shown, id: \.self) { offset in
                    Button { select(offset) } label: {
                        HStack(spacing: 15) {
                            // The column is as wide as the widest icon.
                            ZStack { ForEach(shown, id: \.self) { icon($0).opacity($0 == offset ? 0.8 : 0).accessibilityHidden($0 != offset) } }.frame(height: 20)
                            TopTabLabel(content: labels[offset].label, part: .title).foregroundStyle(Color.primary)
                            Spacer()
                            labels[offset].badge?.foregroundStyle(Color.secondary)
                            Image(systemName: "chevron.forward").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.tertiary).accessibilityHidden(true)
                        }
                    }
                    .listRowInsets(.leading, 15)
                }
            }
            .listStyle(.plain).navigationTitle("More").navigationBarTitleDisplayMode(.inline)
        }
    }
}
public struct TabView<SelectionValue: Hashable, Content: View>: View {
    let selection: Binding<SelectionValue>?, content: Content
    @State private var index = 0
    @State private var labels: [TabItemKey.Item] = []
    @State private var more = MoreTab()
    /// Whether a page from that list shows. The body reads this and never the labels: it builds the pages, and they give the labels.
    @State private var isPushed = StateLocation(false)
    private var showsMore: Bool { more.showsList.get() }
    @State private var isBarHidden = false
    @State private var edge = TabBarEdge()
    @State private var roomBesideTabs = StateLocation(CGFloat.infinity)
    @State private var tabsAreAway = StateLocation(false)
    @State private var look = TabBarLook()
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.tabPages) private var pages
    @Environment(\.hasLowBars) private var isLow
    @Environment(\.tabBarMinimizeBehavior) private var minimizeBehavior
    @Environment(\.tabSearchActivation) private var searchActivation
    @Environment(\.isWideWindow) private var isWideWindow
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.tabPlacement) private var placement
    @Environment(\.tabCustomization) private var customization
    /// The sidebar is beside the page in a window that is wider than high, and at first open there. Otherwise it lies over the page.
    @State private var opensSidebar: Bool?
    @State private var isSideways: Bool?
    private var isWide: Bool { isWideWindow && sizeClass == .regular && fold == nil }
    @Environment(\.deviceFold) private var fold
    @Environment(\.hasSideBar) private var hasSideBar
    @State private var staysHorizontal = false
    private var hasSideTabs: Bool { hasSideBar && !staysHorizontal }
    private var showsSidebar: Bool { isWide && placement.isAdaptable && !isBarHidden && (opensSidebar ?? (placement.start == .sidebar || placement.start == .automatic && isSideways == true)) }
    public init(selection: Binding<SelectionValue>?, @TabContentBuilder<SelectionValue> content: () -> Content) { (self.selection, self.content) = (selection, content()) }
    public init(selection: Binding<SelectionValue>, @TabContentBuilder<SelectionValue> content: () -> Content) { (self.selection, self.content) = (selection, content()) }
    public var body: some View {
        if let pages { paged(pages) } else if isWide, placement.isAdaptable {
            GeometryReader { proxy in
                let new = proxy.size.width > proxy.size.height, _ = isSideways != new ? turn(new) : ()
                tabs
            }
        } else { tabs }
    }
    private func paged(_ dots: PageTabViewStyle.IndexDisplayMode) -> some View {
        let selected = selection?.wrappedValue
        return ChildrenReader(content.environment(\.appearsWhenDrawn, true)) { children in
            let current = selected.flatMap { value in children.firstIndex { $0.traits.isTagged(value) } } ?? index
            PagedTabs(children: Array(children), index: Binding(get: { current }, set: {
                index = $0
                if $0 < children.count, let tag = children[$0].traits.choice(as: SelectionValue.self) { selection?.wrappedValue = tag }
            }), dots: dots)
        }
    }
    /// A narrow bar has five places. If there are more tabs, a list behind the last one has the others.
    private var overflow: TabOverflow? { sizeClass == .regular && fold == nil ? nil : TabOverflow(labels, keepsPinned: usesGlass) }
    private func turn(_ new: Bool) { (isSideways, opensSidebar) = (new, nil) }
    private var setSidebar: (@MainActor (Bool) -> Void)? {
        guard placement.isAdaptable else { return nil }
        return { new in withAnimation(.spring(response: 0.35, dampingFraction: 1)) { opensSidebar = new } }
    }
    /// What the pages know about the bar around them.
    private var tabPages: some View {
        let row: CGFloat = isWide && !isBarHidden ? TopTabsLook.of(usesGlass).rowHeight : 0
        let sideTabs = hasSideTabs && !isBarHidden ? SideTabs.height(min(labels.count, 5)) : 0
        return content.environment(\.sideTabsHeight, sideTabs).transformPreference(TabItemKey.self) { [customization] in customization?.apply(to: &$0) }.holdsTabs().environment(\.topTabsHeight, row).environment(\.roomBesideTabs, row > 0 ? roomBesideTabs : nil).environment(\.tabsAreAway, row > 0 ? tabsAreAway : nil).environment(\.tabRow, row).environment(\.hasTabsInSidebar, showsSidebar).environment(\.tabPlacement, TabsPlacement())
            .environment(\.tabBarEdge, isWide ? nil : edge).environment(\.tabAccessory, nil).environment(\.tabBarMinimizeBehavior, .automatic).environment(\.tabSearchActivation, .automatic)
    }
    /// The tabs of a narrow bar, which one is current there, and what a tap does.
    private func inBar(_ current: Int, _ select: @escaping @MainActor (Int) -> Void) -> ([TabItemKey.Item], Int, @MainActor (Int) -> Void) {
        guard let overflow else { return (labels, current, select) }
        let last = TabItemKey.Item(label: AnyView(Label("More", systemImage: "ellipsis")), isMore: true), bar = overflow.bar
        return (bar.map { labels[$0] } + [last], bar.firstIndex(of: current) ?? bar.count, { [more] in
            if $0 < bar.count { select(bar[$0]) } else if let page = more.page, page != current, overflow.more.contains(page) { select(page) } else { more.page = nil; more.setList(true) }
        })
    }
    @ViewBuilder private var tabs: some View {
        let selected = selection?.wrappedValue, isPushed = isPushed.get(), _ = edge.behavior = minimizeBehavior, _ = edge.activatesSearch = searchActivation == .searchTabSelection
        VStack(spacing: 0) {
            ChildrenReader(ShownScreens(content: tabPages.transformEnvironment(\.self) { [more] in if isPushed { ($0.moreTab, $0.titleCollapse) = (more, more.title) } }) { [edge] in edge.current }) { children in
                let chosen = selected.flatMap { value in children.firstIndex { $0.traits.isTagged(value) } } ?? index
                // No page shows while the list of the others does.
                let current = overflow != nil && showsMore ? -1 : chosen, _ = edge.current = current
                let _ = self.isPushed.set(!showsMore && overflow?.more.contains(chosen) == true, transaction: .current)
                let _ = overflow?.more.contains(current) == true ? (more.page = current) : ()
                let _ = children.enumerated().forEach { $1.traits.visibility?.show($0 == current) }
                let select: @MainActor (Int) -> Void = { offset in
                    more.setList(false)
                    if edge.activatesSearch, offset != current, labels.indices.contains(offset), let field = edge.field.current { if labels[offset].isSearch { field.start() } else if labels.indices.contains(current), labels[current].isSearch { field.end() } }
                    index = offset
                    edge.minimize(false)
                    if offset < children.count, let tag = children[offset].traits.choice(as: SelectionValue.self) { selection?.wrappedValue = tag }
                }
                // A page larger than the screen must not push the bar out of it.
                let pages = ZStack { ForEach(Array(children.enumerated()), id: \.element.id) { offset, child in
                        let page = child.frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                        if overflow?.more.contains(offset) == true { MorePage(more: more, page: page).culled(offset != current) } else { page.culled(offset != current) }
                    }
                    if let overflow, showsMore { MoreTabs(labels: labels, shown: overflow.more, select: select) }
                }
                .avoidsKeyboard()
                // What lies behind the tabs is not seen, as each page is a screen of its own.
                .background(Color.systemBackground)
                if !isWide { pages.modifyItems { [edge] in ContentBottomItem($0, id: $1, env: $2, edge: edge) } }
                if isWide { TopTabs(labels: labels, current: current, isHidden: isBarHidden, showsSidebar: showsSidebar, covers: isSideways != true, setSidebar: setSidebar, select: select, pages: pages).environment(\.roomBesideTabs, roomBesideTabs).environment(\.tabsAreAway, tabsAreAway) } else if isBarHidden {} else { let (labels, current, select) = inBar(current, select); if hasSideTabs { SideTabs(labels: labels, current: current, select: select).testContainer("tabBar", label: Text(verbatim: "Tab Bar")).barScheme(look.scheme).zIndex(1) } else if usesGlass { GlassTabBar(labels: labels, current: current, edge: edge, select: select, hasScheme: look.scheme != nil).testContainer("tabBar", label: Text(verbatim: "Tab Bar")).barScheme(look.scheme).zIndex(1) } else { HStack(spacing: 0) {
                    ForEach(Array(labels.enumerated()), id: \.offset) { offset, item in
                        Button { select(offset) } label: {
                            TabLabel(content: item.label).foregroundStyle(offset == current ? AnyShapeStyle(TintShapeStyle()) : AnyShapeStyle(Color.gray))
                                .frame(maxWidth: isLow ? 302 : .infinity, maxHeight: .infinity, alignment: isLow ? .center : .top).contentShape(Rectangle())
                                .overlay(alignment: .top) { if let badge = item.badge { TabBadge(label: badge).offset(x: 20, y: isLow ? 2 : 3) } }
                        }
                        .buttonStyle(.plain)
                        .accessibilityValue(item.badge ?? Text(verbatim: ""))
                        .testDetails(.init(selected: offset == current)).tabChanges(item)
                    }
                }
                .padding(.bottom, isLow ? 2 : 0).frame(maxWidth: .infinity).frame(height: isLow ? 32 : 49)
                .testContainer("tabBar", label: Text(verbatim: "Tab Bar"))
                .modifier(TabBarBackground(edge: edge, style: look.background, visibility: look.visibility, scheme: look.scheme)).zIndex(1) } }
            }
        }
        // The keyboard covers the tab bar, and only the pages make room for it.
        .ignoresSafeArea(.keyboard)
        .modifyItems { BarRoomItem($0, id: $1, env: $2) }
        .onPreferenceChange(TabBarHiddenKey.self) { isBarHidden = $0 }
        .onPreferenceChange(StaysHorizontalKey.self) { staysHorizontal = $0 }
        .observePreference(TabBarLookKey.self) { look = $0 }
        .observePreference(TabItemKey.self) { labels = $0 }
        .onChange(of: selected) { more.setList(false) }
    }
}
extension TabView where SelectionValue == Int { public init(@ViewBuilder content: () -> Content) { (selection, self.content) = (nil, content()) } }
/// Whether the scroll view above the tab bar has more content under it. Without any, the bar is clear.
final class TabBarEdge { let isOverContent = StateLocation(false); nonisolated(unsafe) var contentBottom: CGFloat = 0
    /// Where a page ends that stops above the edge of the safe area, as above an app's own tab bar.
    nonisolated(unsafe) var innerPageBottom: CGFloat?
    /// What the scroll views say while the content is being placed.
    nonisolated(unsafe) var found = false
    let isMinimized = StateLocation(false)
    /// Which page shows.
    nonisolated(unsafe) var current = 0
    /// Whether the search tab turns the bar into a search field, and whose.
    nonisolated(unsafe) var activatesSearch = false
    let field = StateLocation<TabField?>(nil)
    nonisolated(unsafe) var behavior = TabBarMinimizeBehavior.automatic
    nonisolated init() {}
    @MainActor func minimize(_ new: Bool) { if isMinimized.current != new { isMinimized.set(new, transaction: .current) } }
    /// The content under the bar moved this far down. Moving back does not bring the bar back: on iOS 27.2 only a tap on it does.
    @MainActor func scrolled(by distance: CGFloat) {
        if (behavior == .onScrollDown && distance > 1) || (behavior == .onScrollUp && distance < -1) { minimize(true) }
    }
}
struct TabBarBackground: ViewModifier {
    let edge: TabBarEdge
    var style: AnyShapeStyle?, visibility = Visibility.automatic, scheme: ColorScheme?
    func body(content: Content) -> some View {
        let isOver = visibility == .visible || visibility == .automatic && edge.isOverContent.get()
        content.background(isOver ? style ?? AnyShapeStyle(Material.bar) : AnyShapeStyle(Color.clear)).overlay(alignment: .top) { if isOver { Divider().ignoresSafeArea(edges: .horizontal) } }
            .barScheme(isOver ? scheme : nil)
    }
}
/// The bottom of the safe area for the content above a bar, which goes on under the bar.
private final class ContentBottomItem: UnaryItem {
    let edge: TabBarEdge
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, edge: TabBarEdge) { self.edge = edge; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        edge.contentBottom = context.origin.y + rect.maxY
        var context = context
        // Without a bar below, such a page has nothing to go on under.
        if edge.innerPageBottom.map({ edge.contentBottom < $0 - 0.5 }) ?? true { context.safeArea.size.height = max(min(context.safeArea.maxY, edge.contentBottom) - context.safeArea.minY, 0) }
        edge.found = false
        let nodes = super.render(in: rect, p, context), isOver = edge.found
        if edge.isOverContent.current != isOver { context.host.scheduleAfterLayout { [edge] in edge.isOverContent.set(isOver, transaction: .current) } }
        return nodes
    }
}
private final class PageBottomItem: UnaryItem {
    let edge: TabBarEdge
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, edge: TabBarEdge) { self.edge = edge; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let bottom = context.origin.y + rect.maxY
        edge.innerPageBottom = bottom < context.safeArea.maxY - 0.5 ? bottom : nil
        return super.render(in: rect, p, context)
    }
}
private struct TabBarEdgeKey: EnvironmentKey { static var defaultValue: TabBarEdge? { nil } }
extension EnvironmentValues { var tabBarEdge: TabBarEdge? { get { self[TabBarEdgeKey.self] } set { self[TabBarEdgeKey.self] = newValue } } }
struct TabLabel: View {
    let content: AnyView
    var iconOnly = false
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.hasLowBars) private var isLow
    var body: some View {
        // A picture and a text on their own go where those of a `Label` go, whatever their order.
        ChildrenReader(content) { children in
            if children.count > 1, let icon = children.first(where: \.traits.isImage) {
                if iconOnly { icon } else if isLow {
                    HStack(spacing: 5) { icon.accessibilityHidden(true); if let title = children.first(where: { !$0.traits.isImage }) { title } }
                } else {
                    ZStack(alignment: .top) {
                        icon.frame(height: usesGlass ? 48 : 38).accessibilityHidden(true)
                        if let title = children.first(where: { !$0.traits.isImage }) { title.padding(.top, usesGlass ? 39 + 1 / 3 : 36) }
                    }
                }
            } else if !iconOnly, !isLow, children.count == 1, let title = children.first, title.traits.textLeading != nil {
                // A title keeps its place below the picture that isn't there.
                title.padding(.top, usesGlass ? 39 + 1 / 3 : 36)
            } else { ZStack(alignment: iconOnly ? .center : .top) { ForEach(children) { $0 } } }
        }
        .environment(\.isTabLabel, true).font(iconOnly ? .system(size: 18, weight: .medium) : isLow ? .system(size: 13) : .system(size: 10, weight: .medium))
    }
}
/// The items of a tab are read one by one, also from inside a stack.
private protocol StackedContent { var stacked: AnyView { get } }
extension VStack: StackedContent { nonisolated fileprivate var stacked: AnyView { AnyView(content) } }
extension HStack: StackedContent { nonisolated fileprivate var stacked: AnyView { AnyView(content) } }
private struct TabLabelKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct FillsSymbolsKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { var fillsSymbols: Bool { get { self[FillsSymbolsKey.self] } set { self[FillsSymbolsKey.self] = newValue } } }
extension EnvironmentValues {
    /// On a phone held sideways, titles are always small. Before iOS 26, tab bars are lower too, with labels beside the icons.
    var hasSmallTitles: Bool { verticalSizeClass == .compact || hasSideBar || usesGlass && (columnKind == .sidebar || isLoneColumn) }
    var hasLowBars: Bool { hasSmallTitles && !usesGlass }
}
extension EnvironmentValues { var isTabLabel: Bool { get { self[TabLabelKey.self] } set { self[TabLabelKey.self] = newValue } } }

// MARK: - Screens and covers from state

/// Pushes a screen while the binding is true, and clears it when the user goes back.
private struct PushedScreen<Destination: View>: ViewModifier {
    @Binding var isPresented: Bool
    @ViewBuilder let destination: () -> Destination
    @State private var opened: Int?
    @State private var latest = LatestScreen()
    @Environment(\.navigator) private var navigator
    func body(content: Content) -> some View {
        let _ = latest.update(AnyView(Deferred(make: destination)))
        content.onChange(of: isPresented, initial: true) { _, isOpen in
            if isOpen, opened == nil {
                opened = navigator?.push(latest.open(AnyView(Deferred(make: destination)))) { opened = nil; isPresented = false }
            } else if !isOpen, let id = opened { opened = nil; navigator?.remove(id) }
        }
    }
}
extension View {
    nonisolated public func navigationDestination<V: View>(isPresented: Binding<Bool>, @ViewBuilder destination: () -> V) -> some View {
        let screen = destination(); return modifier(PushedScreen(isPresented: isPresented) { screen })
    }
    nonisolated public func navigationDestination<D: Hashable, C: View>(item: Binding<D?>, @ViewBuilder destination: @escaping (D) -> C) -> some View {
        modifier(PushedScreen(isPresented: Binding(get: { item.wrappedValue != nil }, set: { if !$0 { item.wrappedValue = nil } })) { if let value = item.wrappedValue { destination(value) } })
    }
    nonisolated public func fullScreenCover<Item: Identifiable, V: View>(item: Binding<Item?>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping (Item) -> V) -> some View {
        modifier(ItemPresentation(item: item) { view, value in
            view.present(value != nil, .cover, dismiss: { item.wrappedValue = nil }, onDismiss: onDismiss) { if let value { content(value).id(value.id) } }
        })
    }
    nonisolated public func navigationBarBackButtonHidden(_ hidesBackButton: Bool = true) -> some View { transformPreference(BarKey.self) { $0.hidesBack = hidesBackButton } }
}
extension CustomizableToolbarContent {
    public func sharedBackgroundVisibility(_ visibility: Visibility) -> some CustomizableToolbarContent { changing { if visibility == .hidden { $0.sharesGlass = false } } }
    public func matchedTransitionSource(id: some Hashable, in namespace: Namespace.ID) -> some CustomizableToolbarContent { _ToolbarList(_entries: self.zoomSources(id, namespace)) }
}
extension CustomizableToolbarContent {
    public func contentMarginsRemoved(_ removed: Bool = true) -> some CustomizableToolbarContent { if removed { NotYet.note("toolbar items without margins") }; return changing { _ in } }
}
extension ToolbarContent {
    public func contentMarginsRemoved(_ removed: Bool = true) -> some ToolbarContent { if removed { NotYet.note("toolbar items without margins") }; return changing { _ in } }
    func changing(_ change: (inout ToolbarEntry) -> Void) -> _ToolbarList { _ToolbarList(_entries: .init(list: _entries.list.map { var entry = $0; change(&entry); return entry })) }
    /// Hidden, the items stand on their own in the iOS 27 look, without the bar's glass. Items of an app's own `ToolbarContent` type need the modifier inside.
    public func sharedBackgroundVisibility(_ visibility: Visibility) -> some ToolbarContent {
        changing { if visibility == .hidden { $0.sharesGlass = false } }
    }
    /// A screen can grow out of these items. Items of an app's own `ToolbarContent` type need the modifier inside.
    public func matchedTransitionSource<ID: Hashable>(id: ID, in namespace: Namespace.ID) -> some ToolbarContent {
        _ToolbarList(_entries: zoomSources(id, namespace))
    }
    fileprivate func zoomSources(_ id: some Hashable, _ namespace: Namespace.ID) -> _ToolbarEntries {
        changing { if !$0.isSpacer, !$0.isCustom { $0.content = AnyView($0.content.matchedTransitionSource(id: id, in: namespace)) } }._entries
    }
}

private extension Text {
    /// A screen with an empty title has a plain "Back" button after it.
    var isBlank: Bool { resolve(in: EnvironmentValues()).string.allSatisfy(\.isWhitespace) }
}
