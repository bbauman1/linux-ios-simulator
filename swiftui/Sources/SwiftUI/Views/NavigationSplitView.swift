import Foundation

public struct NavigationSplitViewVisibility: Equatable, Hashable, Codable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), all = Self(name: "all"), doubleColumn = Self(name: "doubleColumn"), detailOnly = Self(name: "detailOnly")
}
public struct NavigationSplitViewColumn: Hashable, Sendable {
    let index: Int
    public static let sidebar = Self(index: 0), content = Self(index: 1), detail = Self(index: 2)
}
/// Two or three columns, beside each other where the window is wide: see SplitColumns.swift. Phones show them as screens on top of each other: the selection of a list in one column opens the next
/// one, and going back clears it.
public struct NavigationSplitView<Sidebar: View, Content: View, Detail: View>: View {
    let sidebar: Sidebar, content: Content, detail: Detail
    var top: Binding<NavigationSplitViewColumn>?, visibility: Binding<NavigationSplitViewVisibility>?
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var showsContent = false
    @State private var showsDetail = false
    @State private var clears = SplitClears()
    private var hasContent: Bool { Content.self != EmptyView.self }

    private init(_ sidebar: Sidebar, _ content: Content, _ detail: Detail, _ top: Binding<NavigationSplitViewColumn>?, _ visibility: Binding<NavigationSplitViewVisibility>? = nil) { (self.sidebar, self.content, self.detail, self.top, self.visibility) = (sidebar, content, detail, top, visibility) }
    public init(@ViewBuilder sidebar: () -> Sidebar, @ViewBuilder content: () -> Content, @ViewBuilder detail: () -> Detail) { self.init(sidebar(), content(), detail(), nil) }
    public init(columnVisibility: Binding<NavigationSplitViewVisibility>, @ViewBuilder sidebar: () -> Sidebar, @ViewBuilder content: () -> Content, @ViewBuilder detail: () -> Detail) { self.init(sidebar(), content(), detail(), nil, columnVisibility) }
    public init(preferredCompactColumn: Binding<NavigationSplitViewColumn>, @ViewBuilder sidebar: () -> Sidebar, @ViewBuilder content: () -> Content, @ViewBuilder detail: () -> Detail) { self.init(sidebar(), content(), detail(), preferredCompactColumn) }
    public init(columnVisibility: Binding<NavigationSplitViewVisibility>, preferredCompactColumn: Binding<NavigationSplitViewColumn>, @ViewBuilder sidebar: () -> Sidebar, @ViewBuilder content: () -> Content, @ViewBuilder detail: () -> Detail) { self.init(sidebar(), content(), detail(), preferredCompactColumn, columnVisibility) }

    /// Whether a column is open. A closed one clears the selection that opened it.
    private func opens(_ column: NavigationSplitViewColumn) -> Binding<Bool> {
        let state = column == .content ? $showsContent : $showsDetail
        return Binding(get: { state.wrappedValue }, set: { isOpen in
            state.wrappedValue = isOpen
            if isOpen { top?.wrappedValue = column } else {
                clears.run(column)
                top?.wrappedValue = column == .detail && hasContent ? .content : .sidebar
            }
        })
    }
    public var body: some View {
        if sizeClass == .regular { SplitColumns(sidebar: AnyView(sidebar), content: hasContent ? AnyView(content) : nil, detail: AnyView(detail), visibility: visibility) } else { pages }
    }
    @ViewBuilder private var pages: some View {
        let first = hasContent ? NavigationSplitViewColumn.content : .detail, openFirst = opens(first), openDetail = opens(.detail), clears = clears
        let last = detail.environment(\.splitColumn, SplitColumn(back: { openDetail.wrappedValue = false }, open: { _ in }))
        let next: AnyView = hasContent ? AnyView(content.environment(\.splitColumn, SplitColumn(back: { openFirst.wrappedValue = false }, open: { clears.add(.detail, $0); openDetail.wrappedValue = true }, isStacked: true))
            .navigationDestination(isPresented: openDetail) { last }) : AnyView(last)
        NavigationStack {
            sidebar.environment(\.splitColumn, SplitColumn(back: nil, open: {
                clears.add(first, $0)
                // The app may have asked for the last column at the same time.
                if first == .detail || top?.wrappedValue != .detail { openFirst.wrappedValue = true }
            }, isStacked: true))
                .navigationDestination(isPresented: openFirst) { next }
        }
        .onChange(of: top?.wrappedValue, initial: true) { _, column in
            guard let column else { return }
            if hasContent, showsContent != (column != .sidebar) { showsContent = column != .sidebar }
            if showsDetail != (column == .detail) { showsDetail = column == .detail }
        }
    }
}
extension NavigationSplitView where Content == EmptyView {
    public init(@ViewBuilder sidebar: () -> Sidebar, @ViewBuilder detail: () -> Detail) { self.init(sidebar(), EmptyView(), detail(), nil) }
    public init(columnVisibility: Binding<NavigationSplitViewVisibility>, @ViewBuilder sidebar: () -> Sidebar, @ViewBuilder detail: () -> Detail) { self.init(sidebar(), EmptyView(), detail(), nil, columnVisibility) }
    public init(preferredCompactColumn: Binding<NavigationSplitViewColumn>, @ViewBuilder sidebar: () -> Sidebar, @ViewBuilder detail: () -> Detail) { self.init(sidebar(), EmptyView(), detail(), preferredCompactColumn) }
    public init(columnVisibility: Binding<NavigationSplitViewVisibility>, preferredCompactColumn: Binding<NavigationSplitViewColumn>, @ViewBuilder sidebar: () -> Sidebar, @ViewBuilder detail: () -> Detail) { self.init(sidebar(), EmptyView(), detail(), preferredCompactColumn, columnVisibility) }
}

/// What a column of a split view offers to the views in it.
struct SplitColumn {
    let back: (@MainActor () -> Void)?
    /// Opens the next column. Takes a way to clear the selection, for when it is closed again.
    let open: @MainActor (_ clear: @escaping @MainActor () -> Void) -> Void
    /// On a phone, where a tap also opens the next column for a list whose selection is a set.
    var isStacked = false
    /// Whether a stack in this column shows the bar for it, with the button that goes back.
    var holdsStack = true
    var inside: Self { var copy = self; copy.holdsStack = false; return copy }
}
@MainActor private final class SplitClears {
    private var actions: [NavigationSplitViewColumn: @MainActor () -> Void] = [:]
    nonisolated init() {}
    func add(_ column: NavigationSplitViewColumn, _ clear: @escaping @MainActor () -> Void) { actions[column] = clear }
    func run(_ column: NavigationSplitViewColumn) { actions.removeValue(forKey: column)?() }
}
private struct SplitColumnKey: EnvironmentKey { static var defaultValue: SplitColumn? { nil } }
private struct PreviousBarKey: EnvironmentKey { static var defaultValue: StateLocation<BarContent>? { nil } }
private struct PickInListKey: EnvironmentKey { static var defaultValue: (@MainActor (AnyHashable) -> Bool)? { nil } }
extension EnvironmentValues {
    var splitColumn: SplitColumn? { get { self[SplitColumnKey.self] } set { self[SplitColumnKey.self] = newValue } }
    /// The bar of the screen below this one, whose title is on the button that goes back.
    var previousBar: StateLocation<BarContent>? { get { self[PreviousBarKey.self] } set { self[PreviousBarKey.self] = newValue } }
    /// Lets a link in a list with a selection select its value.
    var pickInList: (@MainActor (AnyHashable) -> Bool)? { get { self[PickInListKey.self] } set { self[PickInListKey.self] = newValue } }
}
/// Opens the next column of a split view when a list gets a selection.
struct SplitSelection: ViewModifier {
    let selection: ListSelection?, column: SplitColumn?
    func body(content: Content) -> some View {
        if let selection, let column {
            content.environment(\.pickInList, selection.pick)
                .onChange(of: selection.chosen, initial: true) { _, chosen in if !chosen.isEmpty { column.open(selection.clear) } }
        } else { content }
    }
}

@MainActor @preconcurrency public protocol NavigationSplitViewStyle {
    associatedtype Body: View
    typealias Configuration = NavigationSplitViewStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
/// The split view that a style changes. As on iOS, only the styles of the system can show it.
public struct NavigationSplitViewStyleConfiguration { let view: AnyView }
private struct SplitStyleBody<S: NavigationSplitViewStyle>: View {
    var box: StyleBox<S>
    let view: AnyView
    var body: some View { box.style.makeBody(configuration: .init(view: view)) }
}
private protocol BuiltInSplitStyle { var kind: SplitStyle { get } }
public struct AutomaticNavigationSplitViewStyle: NavigationSplitViewStyle, BuiltInSplitStyle { public nonisolated init() {}; var kind: SplitStyle { .automatic }; public func makeBody(configuration: Configuration) -> some View { configuration.view.environment(\.splitStyle, kind) } }
public struct BalancedNavigationSplitViewStyle: NavigationSplitViewStyle, BuiltInSplitStyle { public nonisolated init() {}; var kind: SplitStyle { .balanced }; public func makeBody(configuration: Configuration) -> some View { configuration.view.environment(\.splitStyle, kind) } }
public struct ProminentDetailNavigationSplitViewStyle: NavigationSplitViewStyle, BuiltInSplitStyle { public nonisolated init() {}; var kind: SplitStyle { .prominentDetail }; public func makeBody(configuration: Configuration) -> some View { configuration.view.environment(\.splitStyle, kind) } }
extension NavigationSplitViewStyle where Self == AutomaticNavigationSplitViewStyle { public static var automatic: Self { .init() } }
extension NavigationSplitViewStyle where Self == BalancedNavigationSplitViewStyle { public static var balanced: Self { .init() } }
extension NavigationSplitViewStyle where Self == ProminentDetailNavigationSplitViewStyle { public static var prominentDetail: Self { .init() } }
extension View {
    // Where the window is narrow, one column at a time takes the whole width.
    nonisolated public func navigationSplitViewStyle<S: NavigationSplitViewStyle>(_ style: S) -> some View { SplitStyleBody(box: StyleBox(style: style), view: AnyView(self)) }
    nonisolated public func navigationSplitViewColumnWidth(_ width: CGFloat) -> some View { preference(key: ColumnWidthKey.self, value: ColumnWidth(min: width, ideal: width, max: width)) }
    nonisolated public func navigationSplitViewColumnWidth(min: CGFloat? = nil, ideal: CGFloat, max: CGFloat? = nil) -> some View { preference(key: ColumnWidthKey.self, value: ColumnWidth(min: min, ideal: ideal, max: max)) }
    /// A panel beside the content. In a narrow window it is a sheet.
    nonisolated public func inspector<V: View>(isPresented: Binding<Bool>, @ViewBuilder content: () -> V) -> some View { let panel = content(); return InspectorView(content: self, isPresented: isPresented, panel: { panel }) }
    nonisolated public func inspectorColumnWidth(_ width: CGFloat) -> some View { navigationSplitViewColumnWidth(width) }
    nonisolated public func inspectorColumnWidth(min: CGFloat? = nil, ideal: CGFloat, max: CGFloat? = nil) -> some View { navigationSplitViewColumnWidth(min: min, ideal: ideal, max: max) }
}
