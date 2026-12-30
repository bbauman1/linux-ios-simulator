import Foundation

// `NavigationSplitView` and `inspector` where the window is wide, as on an iPad: columns beside each other, or over the last one.

/// The sizes and colors that differ between the looks. Those of iOS 18 on an 11-inch iPad.
private enum ColumnLook {
    static let width: CGFloat = 320, inspectorWidth: CGFloat = 320
    static let motion = Animation.spring(response: 0.35, dampingFraction: 1)
    /// A last column narrower than this counts as compact.
    static let regularWidth: CGFloat = 600
}

struct SplitColumns: View {
    let sidebar: AnyView, content: AnyView?, detail: AnyView
    let visibility: Binding<NavigationSplitViewVisibility>?
    @State private var ownVisibility = NavigationSplitViewVisibility.automatic
    @State private var sidebarWidth: ColumnWidth?
    @State private var contentWidth: ColumnWidth?
    /// What links in the sidebar and the content opened in the column after theirs.
    @State private var openedContent: OpenedColumn?
    @State private var openedDetail: OpenedColumn?
    @State private var toggle = SplitToggle()
    @State private var contentStore = NavigationStore()
    @State private var sidebarStore = NavigationStore()
    @Environment(\.splitStyle) private var style
    @Environment(\.tabRow) private var tabRow

    private struct OpenedColumn { let id: Int, view: AnyView, onPop: (@MainActor () -> Void)? }
    private struct Shown: Equatable { var sidebar: Bool, content: Bool }

    private var wanted: NavigationSplitViewVisibility { visibility?.wrappedValue ?? ownVisibility }
    private func set(_ new: NavigationSplitViewVisibility) {
        withAnimation(ColumnLook.motion) { if let visibility { visibility.wrappedValue = new } else { ownVisibility = new } }
    }
    private func shown(isSideways: Bool) -> Shown {
        switch wanted {
        case .all: Shown(sidebar: true, content: true)
        case .doubleColumn: Shown(sidebar: content == nil, content: true)
        case .detailOnly: Shown(sidebar: false, content: false)
        default: isSideways ? Shown(sidebar: content == nil, content: true) : Shown(sidebar: false, content: false)
        }
    }
    /// Whether the columns take their room from the last one, instead of covering it.
    private func tiles(_ shown: Shown, isSideways: Bool) -> Bool {
        switch style {
        case .balanced: true
        case .prominentDetail: false
        case .automatic: isSideways && !(content != nil && shown.sidebar)
        }
    }

    var body: some View {
        GeometryReader { proxy in columns(proxy.size.width, isSideways: proxy.size.width > proxy.size.height) }
            // The safe area is up to each column.
            .ignoresSafeArea(.keyboard)
            .safeAreaPadding(.top, -tabRow).environment(\.tabRow, 0)
    }
    private func columns(_ width: CGFloat, isSideways: Bool) -> some View {
        let shown = shown(isSideways: isSideways), tiles = tiles(shown, isSideways: isSideways)
        let first = sidebarWidth?.ideal ?? ColumnLook.width, second = content == nil ? 0 : contentWidth?.ideal ?? ColumnLook.width
        let taken = (shown.sidebar ? first : 0) + (content != nil && shown.content ? second : 0)
        // Two columns over a third push it aside, and one column covers it.
        let moves = tiles ? taken : content != nil && shown.sidebar && isSideways ? first : 0
        let resting = tiles ? taken : content != nil && shown.sidebar && isSideways ? second : 0
        let detailWidth = max(width - resting, 0), isCovered = !tiles && taken > 0
        let _ = toggle.action = { [self] in
            if shown.sidebar || content != nil && shown.content && !tiles { set(content != nil && isSideways ? .doubleColumn : .detailOnly) }
            else if content != nil { set(shown.content ? .all : .doubleColumn) } else { set(.all) }
        }
        return ZStack(alignment: .topLeading) {
            column(openedDetail.map { AnyView($0.view.id($0.id)) } ?? detail, width: detailWidth, sizeClass: detailWidth < ColumnLook.regularWidth ? .compact : .regular, holdsToggle: !shown.sidebar && (content == nil || !shown.content))
                .padding(.leading, tiles ? taken : moves + (content != nil && shown.sidebar && isSideways ? second : 0))
            if isCovered {
                Color.black.opacity(0.1).ignoresSafeArea().contentShape(Rectangle())
                    .onTapGesture { set(content != nil && isSideways ? .doubleColumn : .detailOnly) }
                    .accessibilityElement().accessibilityLabel("dismiss popup").transition(.opacity)
            }
            if let content {
                let place = shown.content ? (shown.sidebar ? first : 0) : -second - 1
                column(openedContent.map { AnyView($0.view.id($0.id)) } ?? content.navigator(contentNavigator).observeDestinations(contentStore), width: second, holdsToggle: shown.content && !shown.sidebar, hasEdge: true) { contentWidth = $0 }
                    .modifier(HiddenColumn(isHidden: !shown.content)).padding(.leading, place)
            }
            column(sidebar.navigator(sidebarNavigator).observeDestinations(sidebarStore), width: first, holdsToggle: shown.sidebar, hasEdge: true) { sidebarWidth = $0 }
                .environment(\.isSidebar, true)
                .modifier(HiddenColumn(isHidden: !shown.sidebar)).padding(.leading, shown.sidebar ? 0 : -first - 1)
        }
        .frame(width: width, alignment: .topLeading)
        .animation(ColumnLook.motion, value: shown)
    }
    private func column(_ view: AnyView, width: CGFloat, sizeClass: UserInterfaceSizeClass = .compact, holdsToggle: Bool, hasEdge: Bool = false, report: (@MainActor (ColumnWidth?) -> Void)? = nil) -> some View {
        NavigationStack { view.environment(\.splitColumn, SplitColumn(back: nil, open: { _ in })) }
            .environment(\.splitToggle, holdsToggle ? toggle : nil)
            .environment(\.horizontalSizeClass, sizeClass)
            .observePreference(ColumnWidthKey.self) { report?($0) }
            .transformPreference(ColumnWidthKey.self) { $0 = nil }
            .frame(width: width)
            .frame(maxHeight: .infinity)
            .modifyItems { ColumnItem($0, id: $1, env: $2, hasEdge: hasEdge) }
    }

    // MARK: Links

    /// A link in one column shows its view in the next one.
    private var sidebarNavigator: Navigator {
        Navigator(push: { [self] target, onPop in
            let new = opened(target, sidebarStore, onPop)
            if content == nil { openedDetail?.onPop?(); openedDetail = new } else { openedContent?.onPop?(); openedContent = new }
            return new.id
        }, remove: close)
    }
    private var contentNavigator: Navigator {
        Navigator(push: { [self] target, onPop in
            let new = opened(target, contentStore, onPop)
            openedDetail?.onPop?()
            openedDetail = new
            return new.id
        }, remove: close)
    }
    private func opened(_ target: NavigationEntry.Target, _ store: NavigationStore, _ onPop: (@MainActor () -> Void)?) -> OpenedColumn {
        toggle.count += 1
        let view = switch target {
        case .view(let view): view
        case .value(let value): AnyView(DestinationView(value: value, destination: store.destination(for: type(of: value.base))))
        }
        return OpenedColumn(id: toggle.count, view: view, onPop: onPop)
    }
    private func close(_ id: Int) {
        if openedDetail?.id == id { let last = openedDetail; openedDetail = nil; last?.onPop?() }
        if openedContent?.id == id { let last = openedContent; openedContent = nil; last?.onPop?() }
    }
}
extension AnyView {
    fileprivate func navigator(_ navigator: Navigator) -> some View { environment(\.navigator, navigator) }
}
extension View {
    fileprivate func observeDestinations(_ store: NavigationStore) -> AnyView { AnyView(observePreference(DestinationKey.self) { [store] in store.update($0) }) }
}
/// Beside the window. It keeps its state there, such as how far it is scrolled.
private struct HiddenColumn: ViewModifier {
    let isHidden: Bool
    func body(content: Content) -> some View { content.accessibilityHidden(isHidden).allowsHitTesting(!isHidden) }
}
/// For what is in a column, the column is as wide as the window, and nothing reaches out of it.
final class ColumnItem: UnaryItem {
    let edge: Paint?, pixel: CGFloat
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, hasEdge: Bool) {
        edge = hasEdge ? .color(Color.separator.resolve(in: env)) : nil
        pixel = 1 / env.displayScale
        super.init(base, id: id, env: env)
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var inner = context.moved(by: rect.origin)
        func narrowed(_ area: CGRect) -> CGRect { CGRect(x: inner.origin.x, y: area.minY, width: rect.width, height: area.height) }
        inner.safeArea = narrowed(context.safeArea)
        inner.container = narrowed(context.container)
        inner.withoutKeyboard = context.withoutKeyboard.map(narrowed)
        var node = RenderNode(id: id, frame: rect)
        let window = inner.container.offsetBy(dx: -inner.origin.x, dy: -inner.origin.y)
        node.clip = Path(window)
        node.children = base.render(in: node.bounds, p, inner)
        if let edge {
            let line = CGRect(x: isRightToLeft ? 0 : rect.width - pixel, y: window.minY, width: pixel, height: window.height)
            node.children.append(RenderNode(id: -id, frame: line, content: .shape(Path(CGRect(origin: .zero, size: line.size)), edge, ShapeDrawing())))
        }
        return [node]
    }
}

// MARK: - The button that shows and hides the columns

@MainActor final class SplitToggle {
    fileprivate(set) var action: @MainActor () -> Void = {}
    /// How many views links have opened, for their identity.
    fileprivate var count = 0
    nonisolated init() {}
}
struct SplitToggleButton: View {
    let toggle: SplitToggle
    var body: some View { Button { [toggle] in toggle.action() } label: { Image(systemName: "sidebar.leading").accessibilityLabel("Toggle Sidebar") }.accessibilityIdentifier("ToggleSidebar") }
}

// MARK: - What the views in a column can ask for

struct ColumnWidth: Equatable { let min: CGFloat?, ideal: CGFloat, max: CGFloat? }
struct ColumnWidthKey: PreferenceKey {
    static var defaultValue: ColumnWidth? { nil }
    static func reduce(value: inout ColumnWidth?, nextValue: () -> ColumnWidth?) { value = value ?? nextValue() }
}
enum SplitStyle: Hashable, Sendable { case automatic, balanced, prominentDetail }
private struct SplitStyleKey: EnvironmentKey { static var defaultValue: SplitStyle { .automatic } }
private struct SplitToggleKey: EnvironmentKey { static var defaultValue: SplitToggle? { nil } }
private struct WideWindowKey: EnvironmentKey { static var defaultValue: Bool? { nil } }
private struct SidebarKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    var splitStyle: SplitStyle { get { self[SplitStyleKey.self] } set { self[SplitStyleKey.self] = newValue } }
    /// For the bar that has the button. Only the first column that shows has one.
    var splitToggle: SplitToggle? { get { self[SplitToggleKey.self] } set { self[SplitToggleKey.self] = newValue } }
    /// Whether this is the first column of a wide split view, where lists look different.
    var isSidebar: Bool { get { self[SidebarKey.self] } set { self[SidebarKey.self] = newValue } }
    /// Whether the window is as large as an iPad's, where sheets are cards and popovers are bubbles.
    var isWideWindow: Bool { get { self[WideWindowKey.self] ?? (horizontalSizeClass == .regular && verticalSizeClass == .regular) } set { self[WideWindowKey.self] = newValue } }
}

// MARK: - Inspector

/// A panel beside the content. In a narrow window it is a sheet.
struct InspectorView<Content: View, Panel: View>: View {
    let content: Content, isPresented: Binding<Bool>, panel: () -> Panel
    @State private var width: ColumnWidth?
    @Environment(\.horizontalSizeClass) private var sizeClass
    var body: some View {
        if sizeClass == .regular {
            let wide = width?.ideal ?? ColumnLook.inspectorWidth, shows = isPresented.wrappedValue
            GeometryReader { proxy in
                ZStack(alignment: .topLeading) {
                    content.frame(width: max(proxy.size.width - (shows ? wide : 0), 0)).frame(maxHeight: .infinity).modifyItems { ColumnItem($0, id: $1, env: $2, hasEdge: shows) }
                    if shows {
                        panel().environment(\.horizontalSizeClass, .compact)
                            .observePreference(ColumnWidthKey.self) { width = $0 }
                            .transformPreference(ColumnWidthKey.self) { $0 = nil }
                            .frame(width: wide).frame(maxHeight: .infinity).background(Color.systemBackground)
                            .modifyItems { ColumnItem($0, id: $1, env: $2, hasEdge: false) }
                            .padding(.leading, proxy.size.width - wide)
                            .transition(.move(edge: .trailing))
                    }
                }
                .animation(ColumnLook.motion, value: shows)
            }
        } else { content.sheet(isPresented: isPresented, content: panel) }
    }
}
