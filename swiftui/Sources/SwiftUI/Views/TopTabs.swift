import Foundation

// The tabs of a wide window, as on an iPad: names in a capsule at the top, or a list in a sidebar.

struct TopTabsLook {
    /// The row under the status bar that the tabs share with the buttons of a navigation bar.
    let rowHeight: CGFloat, height: CGFloat, sidebarWidth: CGFloat
    /// Measured on iOS 18.0 and 27.2.
    static func of(_ usesGlass: Bool) -> Self { usesGlass ? .init(rowHeight: 54, height: 44, sidebarWidth: 280) : .init(rowHeight: 64, height: 40.5, sidebarWidth: 320) }
}
struct TopTabs<Pages: View>: View {
    let labels: [TabItemKey.Item], current: Int, isHidden: Bool, showsSidebar: Bool
    /// Whether the sidebar lies over the page, as in a window that is higher than wide. There it closes once a tab is chosen.
    let covers: Bool
    /// Nil without a sidebar.
    let setSidebar: (@MainActor (Bool) -> Void)?, select: @MainActor (Int) -> Void, pages: Pages
    /// The sections that were opened or closed since the start.
    @State private var turned: Set<Int> = []
    /// The tabs that were chosen since the start.
    @State private var visited: Set<Int> = []
    @State private var anchor = TabPages.Anchor.start(0)
    @State private var visible = TabPages.Visible()
    @Environment(\.tabSidebar) private var parts
    @Environment(\.roomBesideTabs) private var roomBesideTabs
    @Environment(\.tabsAreAway) private var tabsAreAway
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tabAccessory) private var tabAccessory
    private var look: TopTabsLook { .of(usesGlass) }
    /// The app's own view at the bottom of the window, this high.
    private var accessory: AnyView? { usesGlass && !isHidden ? tabAccessory : nil }
    private static var accessoryHeight: CGFloat { 64 }

    var body: some View {
        ZStack(alignment: .topLeading) {
            // The page reaches under the sidebar, and keeps the room of the row with the tabs.
            pages.environment(\.tabSidebar, .init()).safeAreaPadding(EdgeInsets(top: isHidden ? 0 : look.rowHeight, leading: showsSidebar && !covers ? look.sidebarWidth : 0, bottom: accessory == nil ? 0 : Self.accessoryHeight, trailing: 0))
            if !isHidden, !showsSidebar {
                // On an 11-inch iPad held upright, 513 points still fit and 565 don't.
                bar.onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minX } action: { roomBesideTabs?.set($0, transaction: .current) }
                    .padding(.horizontal, 146).frame(maxWidth: .infinity).padding(.top, usesGlass ? 0 : 5).frame(height: look.rowHeight, alignment: .top).opacity(tabsAreAway?.get() == true ? 0 : 1).transition(.opacity)
            }
            if showsSidebar, covers { ColumnShade { setSidebar?(false) } }
            // Beside the sidebar, also where that one covers the page. The shade doesn't dim it.
            if let accessory {
                accessory.environment(\.tabViewBottomAccessoryPlacement, .expanded).frame(maxWidth: .infinity).frame(height: Self.accessoryHeight).clipShape(Capsule()).glassEffect(.bar)
                    .padding(.horizontal, 20).padding(.leading, showsSidebar ? look.sidebarWidth : 0).frame(maxHeight: .infinity, alignment: .bottom)
            }
            if showsSidebar {
                sidebar.frame(width: look.sidebarWidth).frame(maxHeight: .infinity)
                    .background { if usesGlass { Rectangle().fill(covers ? AnyShapeStyle(ColumnLook.coveringPanel) : AnyShapeStyle(ColumnLook.panel)).ignoresSafeArea() } else { Rectangle().fill(Material.thick).ignoresSafeArea() } }
                    .modifyItems { ColumnItem($0, id: $1, env: $2, hasEdge: !usesGlass) }.transition(.move(edge: .leading))
            }
        }
        .onChange(of: current, initial: true) { tabsAreAway?.set(false, transaction: .current); showCurrent() }
    }
    /// Turns to the page with the current tab. The bar may be away at that time, with the sidebar in its place.
    private func showCurrent() {
        guard labels.indices.contains(current) else { return }
        visited.insert(current)
        let names = shownTabs.filter { !labels[$0].isSearch && !labels[$0].isPinned }
        guard let at = names.firstIndex(where: { $0 == current || titled(labels[$0]).map { $0.id == labels[current].section?.id } == true }), !visible.range.contains(at) else { return }
        anchor = .start(at)
    }
    private var openButton: some View {
        Button { setSidebar?(true) } label: { Image(systemName: "sidebar.leading").imageScale(.medium).accessibilityLabel("Toggle sidebar") }.accessibilityIdentifier("ToggleSidebar")
    }
    /// Those in the capsule. A section with a title has one tab there, which opens its first page. Pinned tabs and search come last,
    /// and the current page is there in any case.
    private var shownTabs: [Int] {
        var sections: Set<Int> = []
        var shown = labels.indices.filter { labels[$0].isInBar && (usesGlass || !labels[$0].isHiddenInBar) && (titled(labels[$0]).map { sections.insert($0.id).inserted } ?? true) }
        // Once chosen, iOS 27.2 keeps a tab of the sidebar in the bar.
        for i in labels.indices where i == current || usesGlass && visited.contains(i) {
            if !shown.contains(i), titled(labels[i]).map({ sections.contains($0.id) }) != true { shown.append(i) }
        }
        func rank(_ i: Int) -> Int { labels[i].isSearch ? 2 : labels[i].isPinned ? 1 : 0 }
        return (0...2).flatMap { part in shown.filter { rank($0) == part } }
    }
    private func titled(_ item: TabItemKey.Item) -> TabItemKey.Section? { item.section.flatMap { $0.title == nil ? nil : $0 } }
    /// Tabs that don't fit are on pages, with an arrow at each end that has more. Pinned tabs and search are always there.
    private var bar: some View {
        let shown = shownTabs, icons = shown.filter { labels[$0].isSearch || labels[$0].isPinned }, names = shown.filter { !icons.contains($0) }
        return TabPages(anchor: anchor, visible: visible, names: names.count, before: setSidebar == nil ? 0 : 1) {
            pageButton("chevron.backward", "Previous Page") { anchor = .end(visible.range.lowerBound) }
            if setSidebar != nil { openButton.buttonStyle(.plain).frame(width: 56, height: look.height - 8) }
            tabs(names)
            tabs(icons)
            pageButton("chevron.forward", "Next Page") { anchor = .start(visible.range.upperBound) }
        }
        .font(.system(size: 17)).padding(4)
        .background { if usesGlass { Color.clear.glassEffect(.regular, in: Capsule()) } else { Capsule().fill(Color.tertiaryFill) } }
        .simultaneousGesture(DragGesture(minimumDistance: 20).onEnded { drag in
            let isForwards = drag.translation.width < 0
            if isForwards, visible.range.upperBound < names.count { anchor = .start(visible.range.upperBound) } else if !isForwards, visible.range.lowerBound > 0 { anchor = .end(visible.range.lowerBound) }
        })
    }
    private func pageButton(_ symbol: String, _ name: LocalizedStringKey, _ action: @escaping @MainActor () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol).fontWeight(.semibold).frame(width: 26.5, height: look.height - 8).contentShape(Rectangle()).accessibilityLabel(name) }.buttonStyle(.plain)
    }
    private func tabs(_ shown: [Int]) -> some View {
            ForEach(shown, id: \.self) { offset in
                let item = labels[offset], section = item.isInBar ? titled(item) : nil, isIcon = section == nil && (item.isSearch || item.isPinned)
                let isChosen = offset == current || section.map { $0.id == labels[current].section?.id } == true
                    Button { select(offset) } label: {
                        Group { if let section { section.title } else { TopTabLabel(content: item.label, part: isIcon ? .icon : .title) } }
                            .fontWeight(isChosen || isIcon ? .semibold : .medium)
                            .padding(.horizontal, isIcon ? 14 : 16).frame(minWidth: isIcon ? nil : 48).frame(height: look.height - 8)
                            .foregroundStyle(isChosen ? AnyShapeStyle(TintShapeStyle()) : AnyShapeStyle(Color.primary)).glassBlend(isEnabled: usesGlass && isChosen)
                            .background { if isChosen { if usesGlass { Capsule().fill(.black).glassBlend(isFill: true) } else { Capsule().fill(Color.adaptive(0xFFFFFF, 0x636366)).shadow(color: .black.opacity(0.06), radius: 6, y: 1) } } }
                            .overlay(alignment: .topTrailing) { if let badge = item.badge { TabBadge(label: badge).offset(y: -2) } }
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain).accessibilityValue(item.badge ?? Text(verbatim: "")).tabChanges(item)
            }
    }
    private var sidebar: some View {
        let sections = labels.enumerated().reduce(into: [(id: Int, section: TabItemKey.Section?, rows: [Int])]()) { all, tab in
            guard tab.element.isInSidebar else { return }
            if let last = all.last, last.id == tab.element.section?.id ?? 0 { all[all.count - 1].rows.append(tab.offset) } else { all.append((tab.element.section?.id ?? 0, tab.element.section, [tab.offset])) }
        }
        return VStack(spacing: 0) {
            if usesGlass { glassCloseButton } else {
                Button { setSidebar?(false) } label: {
                    TabsIcon().stroke(style: StrokeStyle(lineWidth: 1.5, lineCap: .round)).frame(width: 25, height: 19.5).frame(width: 49.5, height: 44).contentShape(Rectangle())
                }
                .accessibilityLabel("Hide Sidebar").foregroundStyle(TintShapeStyle())
                .padding(.leading, 10.25).padding(.top, 3).frame(maxWidth: .infinity, alignment: .leading).frame(height: covers ? 50 : look.rowHeight, alignment: .top)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // iOS 18 has them in the middle.
                    if let header = parts.header { header.padding(.horizontal, usesGlass ? 16 : 0).frame(maxWidth: .infinity, alignment: usesGlass ? .leading : .center).padding(.top, usesGlass ? 8 : 22).padding(.bottom, 8) }
                    ForEach(sections, id: \.id) { part in
                        let isClosed = part.section?.title != nil && (part.section?.startsClosed == true) != turned.contains(part.id)
                        if let title = part.section?.title { header(title, part.id, isClosed: isClosed) }
                        if !isClosed {
                            ForEach(part.rows, id: \.self) { row($0) }
                            if let actions = part.section?.actions { actions.buttonStyle(SidebarActionStyle()).labelStyle(SidebarActionLabelStyle(usesGlass: usesGlass)) }
                        }
                    }
                    if let footer = parts.footer { footer.padding(.horizontal, usesGlass ? 16 : 0).frame(maxWidth: .infinity, alignment: usesGlass ? .leading : .center).padding(.vertical, 8) }
                }
                .padding(usesGlass ? EdgeInsets(top: 9, leading: 20, bottom: 0, trailing: 16) : EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
            }
            if let bottomBar = parts.bottomBar { bottomBar.fontWeight(usesGlass ? .medium : nil).imageScale(usesGlass ? .large : .medium).padding(.horizontal, 16).padding(.top, 8).padding(.bottom, usesGlass ? 2 : 0).frame(maxWidth: .infinity) }
        }
    }
    private var glassCloseButton: some View {
        Button { setSidebar?(false) } label: { TabsIcon().stroke(style: StrokeStyle(lineWidth: 1.5, lineCap: .round)).frame(width: 25, height: 19.5).frame(width: 44, height: 44).contentShape(Circle()) }
            .accessibilityLabel("Hide Sidebar").buttonStyle(.plain).foregroundStyle(Color.primary).glassEffect(.bar, in: Circle())
            .padding(.trailing, covers ? 16 : 10).frame(maxWidth: .infinity, alignment: .trailing).frame(height: look.rowHeight, alignment: .top)
    }
    /// Fainter than elsewhere in the dark look of iOS 27.
    private var quiet: Color { usesGlass && scheme == .dark ? Color.white.opacity(0.35) : Color.secondary }
    private func header(_ title: AnyView, _ id: Int, isClosed: Bool) -> some View {
        Button { withAnimation(.easeInOut(duration: 0.3)) { if turned.remove(id) == nil { turned.insert(id) } } } label: {
            HStack {
                title.fontWeight(.medium).foregroundStyle(quiet)
                Spacer()
                Image(systemName: "chevron.forward").font(.system(size: 13, weight: .semibold)).rotationEffect(.degrees(isClosed ? 0 : 90)).foregroundStyle(usesGlass ? AnyShapeStyle(quiet) : AnyShapeStyle(TintShapeStyle())).frame(width: 14).accessibilityHidden(true)
            }
            .padding(.horizontal, usesGlass ? 16 : 8).frame(height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain).padding(.top, 10)
    }
    private func row(_ offset: Int) -> some View {
        Button { select(offset); if covers { setSidebar?(false) } } label: {
            HStack(spacing: 0) {
                TopTabLabel(content: labels[offset].label, part: .icon).imageScale(.large).accessibilityHidden(true).frame(width: usesGlass ? 60 : 44).foregroundStyle(TintShapeStyle())
                TopTabLabel(content: labels[offset].label, part: .title).fontWeight(offset == current && usesGlass ? .medium : nil).padding(.leading, usesGlass ? -6 : 2).foregroundStyle(offset == current && !usesGlass ? AnyShapeStyle(TintShapeStyle()) : AnyShapeStyle(Color.primary))
                Spacer(minLength: 0)
                labels[offset].badge?.foregroundStyle(quiet).accessibilityHidden(true)
            }
            .padding(.trailing, usesGlass ? 16 : 8).frame(height: 44).contentShape(Rectangle())
            .background { if offset == current, usesGlass { Capsule().fill(Color.primary.opacity(0.087)) } else if offset == current { ChosenRowBox(fill: .adaptive(0xFFFFFF, 0xFFFFFF, 1, 0.1)) } }
        }
        .buttonStyle(.plain).accessibilityValue(labels[offset].badge ?? Text(verbatim: "")).tabChanges(labels[offset], isInSidebar: true)
    }
}
/// Buttons that an app adds to a section of the sidebar.
private struct SidebarActionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.foregroundStyle(TintShapeStyle()).opacity(configuration.isPressed ? 0.4 : 1).frame(maxWidth: .infinity, alignment: .leading).frame(height: 44).contentShape(Rectangle())
    }
}
/// Its picture and name are below those of the tabs.
private struct SidebarActionLabelStyle: LabelStyle {
    let usesGlass: Bool
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 0) {
            configuration.icon.imageScale(.large).frame(width: usesGlass ? 60 : 44)
            configuration.title.padding(.leading, usesGlass ? -6 : 2)
        }
    }
}
/// As many tabs beside each other as fit, and the arrows that turn to the others.
private struct TabPages: Layout {
    /// The first tab that shows, or the one after the last.
    enum Anchor: Equatable { case start(Int), end(Int) }
    final class Visible { nonisolated(unsafe) var range = 0..<0; nonisolated init() {} }
    let anchor: Anchor, visible: Visible, names: Int, before: Int

    private func pick(_ widths: [CGFloat], _ room: CGFloat) -> Range<Int> {
        let tabs = Array(widths[(1 + before)..<(1 + before + names)]), arrow = widths[0]
        let left = room - (widths.reduce(0, +) - tabs.reduce(0, +) - 2 * arrow)
        func fits(_ r: Range<Int>) -> Bool { tabs[r].reduce(0, +) + (r.lowerBound > 0 ? arrow : 0) + (r.upperBound < names ? arrow : 0) <= left }
        if names == 0 || fits(0..<names) { return 0..<names }
        var range: Range<Int>
        switch anchor {
        case .start(let i): let i = min(max(i, 0), names - 1); range = i..<(i + 1)
        case .end(let i): let i = min(max(i, 1), names); range = (i - 1)..<i
        }
        func grow(_ forwards: Bool) {
            while forwards ? range.upperBound < names : range.lowerBound > 0 {
                let more = forwards ? range.lowerBound..<(range.upperBound + 1) : (range.lowerBound - 1)..<range.upperBound
                if !fits(more) { return }
                range = more
            }
        }
        if case .start = anchor { grow(true); grow(false) } else { grow(false); grow(true) }
        return range
    }
    private func shows(_ i: Int, _ range: Range<Int>, _ count: Int) -> Bool {
        if i == 0 { return range.lowerBound > 0 }
        if i == count - 1 { return range.upperBound < names }
        let tab = i - 1 - before
        return tab < 0 || tab >= names || range.contains(tab)
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }, range = pick(sizes.map(\.width), proposal.width ?? .infinity)
        return CGSize(width: sizes.indices.reduce(0) { $0 + (shows($1, range, sizes.count) ? sizes[$1].width : 0) }, height: sizes.map(\.height).max() ?? 0)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let widths = subviews.map { $0.sizeThatFits(.unspecified).width }, range = pick(widths, proposal.width ?? .infinity)
        visible.range = range
        var x = bounds.minX
        for (i, view) in subviews.enumerated() {
            let isShown = shows(i, range, widths.count)
            view.place(at: isShown ? CGPoint(x: x, y: bounds.midY) : CGPoint(x: -2e6, y: -2e6), anchor: .leading, proposal: .unspecified)
            if isShown { x += widths[i] }
        }
    }
}
/// What an app puts around the tabs in the sidebar.
struct TabSidebarParts { var header: AnyView?, footer: AnyView?, bottomBar: AnyView? }
private struct TabSidebarKey: EnvironmentKey { static var defaultValue: TabSidebarParts { .init() } }
/// A window with tabs at its top, on the button that brings them back.
private struct TabsIcon: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path(roundedRect: rect.insetBy(dx: 0.75, dy: 0.75), cornerRadius: 2.5)
        path.move(to: CGPoint(x: rect.midX - 4.75, y: 3.75)); path.addLine(to: CGPoint(x: rect.midX + 4.75, y: 3.75))
        return path
    }
}
/// One half of a tab's label.
struct TopTabLabel: View {
    enum Part { case icon, title }
    let content: AnyView, part: Part
    var body: some View {
        ChildrenReader(content) { children in
            if let child = children.first(where: { $0.traits.isImage == (part == .icon) }) ?? children.first { child }
        }
        .environment(\.labelStyle, AnyLabelStyle(kind: part == .icon ? .iconOnly : .titleOnly))
    }
}

/// Where the tabs of a wide window may be, and where they are at first.
struct TabsPlacement: Equatable { var isAdaptable = false, start = AdaptableTabBarPlacement.automatic }
private struct TabsPlacementKey: EnvironmentKey { static var defaultValue: TabsPlacement { .init() } }
private struct TabRowKey: EnvironmentKey { static var defaultValue: CGFloat { 0 } }
private struct TopTabsHeightKey: EnvironmentKey { static var defaultValue: CGFloat { 0 } }
private struct RoomBesideTabsKey: EnvironmentKey { static var defaultValue: StateLocation<CGFloat>? { nil } }
private struct TabsAreAwayKey: EnvironmentKey { static var defaultValue: StateLocation<Bool>? { nil } }
private struct TabsInSidebarKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    var tabSidebar: TabSidebarParts { get { self[TabSidebarKey.self] } set { self[TabSidebarKey.self] = newValue } }
    var tabPlacement: TabsPlacement { get { self[TabsPlacementKey.self] } set { self[TabsPlacementKey.self] = newValue } }
    /// How much of the safe area the row with the tabs takes. A view with a bar of its own takes it back.
    var tabRow: CGFloat { get { self[TabRowKey.self] } set { self[TabRowKey.self] = newValue } }
    /// How high the row with the tabs is. The bar of a screen under it shares that row.
    var topTabsHeight: CGFloat { get { self[TopTabsHeightKey.self] } set { self[TopTabsHeightKey.self] = newValue } }
    /// How wide the row is on each side of the tabs, from the edge of the window.
    var roomBesideTabs: StateLocation<CGFloat>? { get { self[RoomBesideTabsKey.self] } set { self[RoomBesideTabsKey.self] = newValue } }
    /// Set by a page whose search field takes the place of the tabs.
    var tabsAreAway: StateLocation<Bool>? { get { self[TabsAreAwayKey.self] } set { self[TabsAreAwayKey.self] = newValue } }
    /// Whether a sidebar shows the tabs, so that a title fits in their row.
    var hasTabsInSidebar: Bool { get { self[TabsInSidebarKey.self] } set { self[TabsInSidebarKey.self] = newValue } }
}
