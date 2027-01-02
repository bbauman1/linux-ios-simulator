import Foundation

// `NavigationSplitView` and `inspector` where the window is wide, as on an iPad: columns beside each other, or over the last one.

/// The sizes and colors that differ between the looks. Those of iOS 18 on an 11-inch iPad.
enum ColumnLook {
    static let width: CGFloat = 320, contentWidth: CGFloat = 375, inspectorWidth: CGFloat = 320
    static let motion = Animation.spring(response: 0.35, dampingFraction: 1)
    /// On iOS 27.2 the second column and the inspector are narrower, and so is the first beside a second.
    static let glassContentWidth: CGFloat = 340, glassInspectorWidth: CGFloat = 280, glassFirstOfThree: CGFloat = 280
    /// The last column keeps at least this on iOS 27.2, or the first one stays away.
    static let leastDetail: CGFloat = 400
    static let panel = Color.adaptive(0xE6EAEE, 0x181D20), coveringPanel = Material.sidebar
    /// A last column narrower than this counts as compact. One of 514 points is regular.
    static let regularWidth: CGFloat = 500
}

struct SplitColumns: View {
    let sidebar: AnyView, content: AnyView?, detail: AnyView
    let visibility: Binding<NavigationSplitViewVisibility>?
    /// For `NavigationView`, and whether it has one view only.
    var isOlder = false, isAlone = false
    /// What the button asked for. With a binding it only counts where that doesn't follow, such as `.constant(.all)`, which doesn't lock the columns.
    @State private var ownVisibility: NavigationSplitViewVisibility?
    @State private var sidebarWidth: ColumnWidth?
    @State private var contentWidth: ColumnWidth?
    /// What links in the sidebar and the content opened in the column after theirs.
    @State private var openedContent: OpenedColumn?
    @State private var openedDetail: OpenedColumn?
    @State private var toggle = SplitToggle()
    /// The one in the second column while it covers the last, which goes back to the first.
    @State private var backToggle = SplitToggle()
    @State private var contentStore = NavigationStore()
    @State private var sidebarStore = NavigationStore()
    @State private var isSidewaysNow = StateLocation(false)
    @State private var sidebarBar = StateLocation(BarContent())
    @Environment(\.splitStyle) private var style
    @Environment(\.usesGlass) private var usesGlass
    /// Whether the button opened the first of three columns where it has no room beside the others, so that it covers them.
    @State private var covers = false
    @Environment(\.tabRow) private var tabRow
    @Environment(\.deviceFold) private var fold

    @Environment(\.hasTabsInSidebar) private var hasTabsInSidebar
    /// On iOS 27.2 the bars of the columns are a row of their own below the tabs. On iOS 18 they are level with them.
    private var staysBelowTabs: Bool { usesGlass && !hasTabsInSidebar }

    private struct OpenedColumn { let id: Int, view: AnyView, onPop: (@MainActor () -> Void)? }
    private struct Shown: Equatable { var sidebar: Bool, content: Bool }

    private var wanted: NavigationSplitViewVisibility { ownVisibility ?? visibility?.wrappedValue ?? .automatic }
    private func set(_ new: NavigationSplitViewVisibility) {
        withAnimation(ColumnLook.motion) { covers = false; visibility?.wrappedValue = new; ownVisibility = new }
    }
    private func shown(isSideways: Bool) -> Shown {
        switch wanted {
        case .all: Shown(sidebar: true, content: true)
        case .doubleColumn: Shown(sidebar: content == nil, content: true)
        case .detailOnly: Shown(sidebar: false, content: false)
        // Measured on iOS 27.2: unless the app has a binding for it, the list is open, and the first of three where there is room.
        default: usesGlass && (isOlder || visibility == nil) ? Shown(sidebar: content == nil || isSideways, content: true) : isSideways ? Shown(sidebar: content == nil, content: true) : Shown(sidebar: false, content: false)
        }
    }
    /// Whether the columns take their room from the last one, instead of covering it.
    private func tiles(_ shown: Shown, isSideways: Bool) -> Bool {
        switch style {
        case .balanced: true
        case .prominentDetail: false
        case .automatic: isSideways || usesGlass
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let _ = isSidewaysNow.set(proxy.size.width > proxy.size.height, transaction: .current)
            columns(proxy.size.width, isSideways: proxy.size.width > proxy.size.height) }
            // The safe area is up to each column.
            .ignoresSafeArea(.keyboard)
            .onChange(of: visibility?.wrappedValue) { ownVisibility = nil }
            .safeAreaPadding(.top, staysBelowTabs ? 0 : -tabRow).environment(\.tabRow, 0)
            .transformEnvironment(\.topTabsHeight) { $0 = staysBelowTabs ? 0 : min($0, 50) }
    }
    @ViewBuilder private func columns(_ width: CGFloat, isSideways: Bool) -> some View {
        if usesGlass, style != .prominentDetail || content == nil { glassColumns(width, isSideways: isSideways) } else { plainColumns(width, isSideways: isSideways) }
    }
    private func plainColumns(_ width: CGFloat, isSideways: Bool) -> some View {
        let shown = shown(isSideways: isSideways), tiles = tiles(shown, isSideways: isSideways)
        let first = sidebarWidth?.ideal ?? ColumnLook.width, second = content == nil ? 0 : contentWidth?.ideal ?? ColumnLook.contentWidth
        let taken = (shown.sidebar ? first : 0) + (content != nil && shown.content ? second : 0)
        // Two columns over a third push it aside, and one column covers it.
        let moves = tiles ? taken : content != nil && shown.sidebar && isSideways ? first : 0
        let resting = tiles ? taken : content != nil && shown.sidebar && isSideways ? second : 0
        let detailWidth = max(width - resting, 0), isCovered = !tiles && taken > 0
        let _ = toggle.isOpen = shown.sidebar
        let _ = toggle.action = { [self] in
            if shown.sidebar || content != nil && shown.content && !tiles { set(content != nil && isSideways ? .doubleColumn : .detailOnly) }
            else if content != nil { set(shown.content ? .all : .doubleColumn) } else { set(.all) }
        }
        let _ = (backToggle.action = { [self] in set(.all) }, backToggle.backBar = sidebarBar)
        return ZStack(alignment: .topLeading) {
            column(openedDetail.map { AnyView($0.view.id($0.id)) } ?? detail, width: detailWidth, sizeClass: detailWidth < ColumnLook.regularWidth ? .compact : .regular, toggle: !shown.sidebar && (content == nil || !shown.content) || isCovered ? toggle : nil)
                .padding(.leading, tiles ? taken : moves + (content != nil && shown.sidebar && isSideways ? second : 0))
            if isCovered {
                ColumnShade { set(content != nil && isSideways ? .doubleColumn : .detailOnly) }
            }
            if let content {
                let place = shown.content ? (shown.sidebar ? first : 0) : -second - 1
                column(openedContent.map { AnyView($0.view.id($0.id)) } ?? content.navigator(contentNavigator).observeDestinations(contentStore), width: second, toggle: shown.content && !shown.sidebar ? (isCovered ? backToggle : toggle) : nil, kind: .content, floats: isCovered) { contentWidth = $0 }
                    .modifier(HiddenColumn(isHidden: !shown.content)).padding(.leading, place)
            }
            column(AnyView(sidebar.navigator(sidebarNavigator).observeDestinations(sidebarStore).observePreference(BarKey.self) { [sidebarBar] in sidebarBar.set($0, transaction: .current) }), width: first, toggle: shown.sidebar && !isCovered ? toggle : nil, kind: isAlone ? .none : .sidebar, floats: isCovered, isLone: isAlone) { sidebarWidth = $0 }
                .modifier(HiddenColumn(isHidden: !shown.sidebar)).padding(.leading, shown.sidebar ? 0 : -first - 1)
        }
        .frame(width: width, alignment: .topLeading)
        .animation(ColumnLook.motion, value: shown)
    }
    /// On iOS 27.2 the columns take their room from the last one also in an upright window. If there is too little for three, the first stays away.
    private func glassColumns(_ width: CGFloat, isSideways: Bool) -> some View {
        let wanted = shown(isSideways: isSideways), second = content == nil ? 0 : contentWidth?.ideal ?? ColumnLook.glassContentWidth
        // Half open, a folding iPhone has the two columns on the sides of its fold.
        let crease = content == nil && fold?.isPartlyOpen == true && isSideways ? fold?.division : nil
        let first = crease?.minX ?? sidebarWidth?.ideal ?? (content != nil && wanted.content ? ColumnLook.glassFirstOfThree : ColumnLook.width)
        let hasRoom = width - first - second >= ColumnLook.leastDetail || fold != nil
        let isCovered = wanted.sidebar && (hasRoom ? !tiles(wanted, isSideways: isSideways) : covers)
        let shown = Shown(sidebar: wanted.sidebar && (hasRoom || covers), content: wanted.content)
        // A line of one point is between the second and the last column.
        let taken = (shown.sidebar && !isCovered ? crease?.maxX ?? first : 0) + (content != nil && shown.content ? second + 1 : 0), detailWidth = max(width - taken, 0)
        let close = { [self] in set(content != nil ? .doubleColumn : .detailOnly) }
        let _ = toggle.isOpen = shown.sidebar
        let _ = toggle.action = { [self] in
            if shown.sidebar { close() } else if content != nil, !shown.content { set(.doubleColumn) } else { set(.all); if !hasRoom { withAnimation(ColumnLook.motion) { covers = true } } }
        }
        return ZStack(alignment: .topLeading) {
            column(openedDetail.map { AnyView($0.view.id($0.id)) } ?? detail, width: detailWidth, sizeClass: detailWidth < ColumnLook.regularWidth && !(content != nil && shown.content) ? .compact : .regular, toggle: !shown.sidebar && (content == nil || !shown.content) ? toggle : nil)
                .padding(.leading, taken)
            if let content {
                let place = shown.content ? taken - second - 1 : -second - 2
                column(openedContent.map { AnyView($0.view.id($0.id)) } ?? content.navigator(contentNavigator).observeDestinations(contentStore), width: second, toggle: shown.content && !shown.sidebar ? toggle : nil, kind: .content, report: { contentWidth = $0 })
                    .modifier(HiddenColumn(isHidden: !shown.content)).padding(.leading, place)
                Color.adaptive(0x000000, 0x545458, 0.09, 0.5).frame(width: 1).ignoresSafeArea().padding(.leading, max(place + second, 0)).opacity(shown.content ? 1 : 0).allowsHitTesting(false)
            }
            if isCovered { ColumnShade(close: close) }
            column(AnyView(sidebar.navigator(sidebarNavigator).observeDestinations(sidebarStore)), width: first, toggle: shown.sidebar ? toggle : nil, kind: isAlone ? .none : .sidebar, panel: isOlder || fold != nil ? AnyShapeStyle(Color.systemBackground) : isCovered ? AnyShapeStyle(ColumnLook.coveringPanel) : AnyShapeStyle(ColumnLook.panel), isFirstOfThree: content != nil, isLone: isAlone, report: { sidebarWidth = $0 })
                .modifier(HiddenColumn(isHidden: !shown.sidebar)).padding(.leading, shown.sidebar ? 0 : -first - 1)
        }
        .frame(width: width, alignment: .topLeading)
        .animation(ColumnLook.motion, value: shown)
    }
    private func column(_ view: AnyView, width: CGFloat, sizeClass: UserInterfaceSizeClass = .compact, toggle: SplitToggle?, kind: ColumnKind = .none, floats: Bool = false, panel: AnyShapeStyle? = nil, isFirstOfThree: Bool = false, isLone: Bool = false, report: (@MainActor (ColumnWidth?) -> Void)? = nil) -> some View {
        NavigationStack { view.environment(\.splitColumn, SplitColumn(back: nil, open: { _ in })) }
            .environment(\.openedInColumn, !isOlder ? nil : kind == .sidebar && content != nil ? openedContent?.id : kind == .none && !isLone ? nil : openedDetail?.id)
            .environment(\.isLoneColumn, isLone).transformEnvironment(\.navigationLinkIndicatorVisibility) { if usesGlass, kind != .none || isLone { $0 = .hidden } }
            .environment(\.splitToggle, toggle).environment(\.isSidebarOpen, toggle?.isOpen == true).transformEnvironment(\.hasWindowButtons) { if toggle == nil { $0 = false } }.environment(\.isWideWindow, true).environment(\.columnKind, kind).environment(\.columnFloats, floats || panel != nil).environment(\.isFirstOfThree, isFirstOfThree)
            .environment(\.horizontalSizeClass, sizeClass)
            .observePreference(ColumnWidthKey.self) { report?($0) }
            .transformPreference(ColumnWidthKey.self) { $0 = nil }
            .frame(width: width)
            .frame(maxHeight: .infinity)
            .background { if floats { Rectangle().fill(Material.thick).ignoresSafeArea() } else if let panel { Rectangle().fill(panel).ignoresSafeArea() } }
            .modifyItems { ColumnItem($0, id: $1, env: $2, hasEdge: !usesGlass && kind != .none) }
    }

    // MARK: Links

    /// A link in one column shows its view in the next one.
    private var sidebarNavigator: Navigator {
        let navigator = sidebarStore.navigator
        navigator.push = { [self] target, onPop in
            let new = opened(target, sidebarStore, onPop)
            if content == nil { openedDetail?.onPop?(); openedDetail = new; if isOlder { closeCovering() } } else { openedContent?.onPop?(); openedContent = new }
            return new.id
        }
        navigator.remove = close
        return navigator
    }
    private var contentNavigator: Navigator {
        let navigator = contentStore.navigator
        navigator.push = { [self] target, onPop in
            let new = opened(target, contentStore, onPop)
            openedDetail?.onPop?()
            openedDetail = new
            if isOlder { closeCovering() }
            return new.id
        }
        navigator.remove = close
        return navigator
    }
    /// On iOS 18 the list goes away once its page is open, if it lies over it.
    private func closeCovering() { if !usesGlass, !isSidewaysNow.get() { set(.detailOnly) } }
    private func opened(_ target: NavigationEntry.Target, _ store: NavigationStore, _ onPop: (@MainActor () -> Void)?) -> OpenedColumn {
        toggle.count += 1
        let view = switch target {
        case .view(let view): view
        case .value(let value): AnyView(DestinationView(value: value, destination: store.destination(for: type(of: value.base)), any: store.destination(for: AnyHashable.self)))
        }
        return OpenedColumn(id: toggle.count, view: view, onPop: onPop)
    }
    private func close(_ id: Int) {
        if openedDetail?.id == id { let last = openedDetail; openedDetail = nil; last?.onPop?() }
        if openedContent?.id == id { let last = openedContent; openedContent = nil; last?.onPop?() }
    }
}
/// Over the page behind a column that lies on it. A tap there closes the column.
struct ColumnShade: View {
    let close: @MainActor () -> Void
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        Color.black.opacity(scheme == .dark ? 0.48 : 0.2).contentShape(Rectangle()).ignoresSafeArea().onTapGesture { close() }
            .accessibilityElement().accessibilityLabel("dismiss popup").transition(.opacity)
    }
}
/// Which rows of a sidebar are chosen. Their text has the tint, and is a little bolder.
private struct SidebarChosenKey: EnvironmentKey { static var defaultValue: Set<AnyHashable>? { nil } }
private struct OnChosenRowKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    var isOnChosenRow: Bool { get { self[OnChosenRowKey.self] } set { self[OnChosenRowKey.self] = newValue } }
    var sidebarChosen: Set<AnyHashable>? { get { self[SidebarChosenKey.self] } set { self[SidebarChosenKey.self] = newValue } }
    func choosing(_ tag: @autoclosure () -> AnyHashable) -> EnvironmentValues {
        guard let chosen = sidebarChosen, chosen.contains(tag()) else { return self }
        return chosenInSidebar
    }
    /// For what is on the box of a chosen row.
    var chosenInSidebar: EnvironmentValues {
        var env = self
        (env.sidebarChosen, env.foregroundStyle, env.fontWeight) = (nil, AnyShapeStyle(TintShapeStyle()), .medium)
        // On iOS 27.2 the box has the tint, and everything on it is white.
        env.isOnChosenRow = true
        if usesGlass { (env.foregroundStyle, env.fontWeight, env.tint) = (AnyShapeStyle(Color.white), fontWeight, AnyShapeStyle(Color.white)) }
        return env
    }
}
/// Behind the chosen row of a sidebar.
struct ChosenRowBox: View {
    let fill: Color
    var body: some View {
        RoundedRectangle(cornerRadius: 10).fill(fill)
            .background { RoundedRectangle(cornerRadius: 9.5).fill(Color.black).padding(0.5).shadow(color: .black.opacity(0.1), radius: 12, y: 3).mask { Rectangle().padding(-30).overlay { RoundedRectangle(cornerRadius: 10).blendMode(.destinationOut) }.compositingGroup() } }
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
/// For what is in a column, the window is as wide as the column, and nothing reaches out of it.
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
        // At an edge of the window, the column goes on beyond the safe area, as far as the window does.
        let all = context.container, safe = context.safeArea, start = inner.origin.x, end = start + rect.width
        let left = start <= safe.minX + 0.5 ? min(all.minX, start) : start, right = end >= safe.maxX - 0.5 ? max(all.maxX, end) : end
        inner.container = CGRect(x: left, y: all.minY, width: right - left, height: all.height)
        inner.withoutKeyboard = context.withoutKeyboard.map(narrowed)
        var node = RenderNode(id: id, frame: rect)
        let window = inner.container.offsetBy(dx: -inner.origin.x, dy: -inner.origin.y)
        node.clip = Path(window)
        node.barElement = .column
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
    /// Whether the first column is open. On iOS 27.2 it has the button then. The button itself reads it from the environment, to follow it.
    fileprivate(set) var isOpen = false
    /// How many views links have opened, for their identity.
    fileprivate var count = 0
    /// Set if the button looks like one that goes back, to the screen with this bar.
    fileprivate(set) var backBar: StateLocation<BarContent>?
    nonisolated init() {}
}
struct SplitToggleButton: View {
    let toggle: SplitToggle
    @Environment(\.isSidebarOpen) private var isOpen
    var body: some View {
        if let bar = toggle.backBar {
            Button { [toggle] in toggle.action() } label: { HStack(spacing: 7.5) {
                Image(systemName: "chevron.backward").fontWeight(.semibold).accessibilityHidden(true)
                // The title gives way to the buttons on the other side, as on other screens.
                ViewThatFits(in: .horizontal) { (bar.get().title ?? Text("Back")).lineLimit(1); Text("Back").lineLimit(1); Color.clear.frame(width: 0, height: 20) }
            } }
            .accessibilityLabel(bar.get().title ?? Text("Back"))
        } else { button }
    }
    private var button: some View { Button { [toggle] in toggle.action() } label: { Image(systemName: "sidebar.leading").accessibilityLabel(isOpen ? "Hide Sidebar" : "Show Sidebar") }.accessibilityIdentifier("ToggleSidebar") }
}

// MARK: - What the views in a column can ask for

struct ColumnWidth: Equatable { let min: CGFloat?, ideal: CGFloat, max: CGFloat? }
struct ColumnWidthKey: PreferenceKey {
    static var defaultValue: ColumnWidth? { nil }
    static func reduce(value: inout ColumnWidth?, nextValue: () -> ColumnWidth?) { value = value ?? nextValue() }
}
enum SplitStyle: Hashable, Sendable { case automatic, balanced, prominentDetail }
private struct SplitStyleKey: EnvironmentKey { static var defaultValue: SplitStyle { .automatic } }
private struct SidebarOpenKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct SplitToggleKey: EnvironmentKey { static var defaultValue: SplitToggle? { nil } }
private struct WindowButtonsKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct WideWindowKey: EnvironmentKey { static var defaultValue: Bool? { nil } }
/// Which column of a wide split view a view is in. Lists look different in the first two.
enum ColumnKind { case none, sidebar, content }
private struct ColumnKindKey: EnvironmentKey { static var defaultValue: ColumnKind { .none } }
private struct ColumnFloatsKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct FirstOfThreeKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct OnPanelKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct OpenedInColumnKey: EnvironmentKey { static var defaultValue: Int? { nil } }
private struct LoneColumnKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    /// The view that a link of this column opened in the next, for the link's row.
    var openedInColumn: Int? { get { self[OpenedInColumnKey.self] } set { self[OpenedInColumnKey.self] = newValue } }
    /// Whether a `NavigationView` has only this column. Its list looks like one on a sheet.
    var isLoneColumn: Bool { get { self[LoneColumnKey.self] } set { self[LoneColumnKey.self] = newValue } }
    /// The chosen row is gray in a sidebar with a second column.
    var isFirstOfThree: Bool { get { self[FirstOfThreeKey.self] } set { self[FirstOfThreeKey.self] = newValue } }
    /// Whether a list is on an inspector or a glass sheet, where cards are darker than what is around them.
    var isOnPanel: Bool { get { self[OnPanelKey.self] } set { self[OnPanelKey.self] = newValue } }
    var splitStyle: SplitStyle { get { self[SplitStyleKey.self] } set { self[SplitStyleKey.self] = newValue } }
    /// For the bar that has the button. Only the first column that shows has one.
    var isSidebarOpen: Bool { get { self[SidebarOpenKey.self] } set { self[SidebarOpenKey.self] = newValue } }
    var splitToggle: SplitToggle? { get { self[SplitToggleKey.self] } set { self[SplitToggleKey.self] = newValue } }
    var columnKind: ColumnKind { get { self[ColumnKindKey.self] } set { self[ColumnKindKey.self] = newValue } }
    /// Whether the column lies over the last one, on a material that its content leaves in sight.
    var columnFloats: Bool { get { self[ColumnFloatsKey.self] } set { self[ColumnFloatsKey.self] = newValue } }
    /// iOS 27.2: whether three buttons for the window are at the leading end of its first bar, as in one that is narrower than the iPad's screen.
    @_spi(Host) public var hasWindowButtons: Bool { get { self[WindowButtonsKey.self] } set { self[WindowButtonsKey.self] = newValue } }
    /// Whether the window is as large as an iPad's, where sheets are cards and popovers are bubbles.
    @_spi(Host) public var isWideWindow: Bool { get { self[WideWindowKey.self] ?? (horizontalSizeClass == .regular && verticalSizeClass == .regular) } set { self[WideWindowKey.self] = newValue } }
}

// MARK: - Inspector

/// A panel beside the content. In a narrow window it is a sheet.
struct InspectorView<Content: View, Panel: View>: View {
    let content: Content, isPresented: Binding<Bool>, panel: () -> Panel
    @State private var width: ColumnWidth?
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.usesGlass) private var usesGlass
    var body: some View {
        // As on iOS 27.2, a panel closes when its window gets narrow. It would cover the page there, as a sheet.
        views.onChange(of: sizeClass) { old, new in if old == .regular, new != .regular, isPresented.wrappedValue { isPresented.wrappedValue = false } }
    }
    @ViewBuilder private var views: some View {
        if sizeClass == .regular {
            let wide = width?.ideal ?? (usesGlass ? ColumnLook.glassInspectorWidth : ColumnLook.inspectorWidth), shows = isPresented.wrappedValue
            GeometryReader { proxy in
                // Upright the panel covers the content.
                let covers = proxy.size.width < proxy.size.height && !usesGlass, taken = shows && !covers ? wide : 0
                ZStack(alignment: .topLeading) {
                    content.frame(width: max(proxy.size.width - taken, 0)).frame(maxHeight: .infinity).modifyItems { ColumnItem($0, id: $1, env: $2, hasEdge: taken > 0 && !usesGlass) }
                    if shows, covers {
                        ColumnShade { withAnimation(ColumnLook.motion) { isPresented.wrappedValue = false } }
                    }
                    if shows {
                        panel()
                            .observePreference(ColumnWidthKey.self) { width = $0 }
                            .transformPreference(ColumnWidthKey.self) { $0 = nil }
                            .frame(width: wide).frame(maxHeight: .infinity).background(usesGlass ? ColumnLook.panel : Color.systemBackground).environment(\.isOnPanel, usesGlass)
                            .modifyItems { ColumnItem($0, id: $1, env: $2, hasEdge: false) }
                            .background { if covers { Color.systemBackground.ignoresSafeArea().shadow(color: .black.opacity(0.25), radius: 8) } }
                            .padding(.leading, proxy.size.width - wide)
                            .transition(.move(edge: .trailing))
                    }
                }
                .animation(ColumnLook.motion, value: shows)
            }
        } else { content.sheet(isPresented: isPresented, content: panel) }
    }
}
