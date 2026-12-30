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
    @Environment(\.tabSidebar) private var parts
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.colorScheme) private var scheme
    private var look: TopTabsLook { .of(usesGlass) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            // The page reaches under the sidebar, and keeps the room of the row with the tabs.
            pages.environment(\.tabSidebar, .init()).safeAreaPadding(EdgeInsets(top: isHidden ? 0 : look.rowHeight, leading: showsSidebar && !covers ? look.sidebarWidth : 0, bottom: 0, trailing: 0))
            if !isHidden, !showsSidebar {
                // Names that don't fit scroll. The room for bar buttons at both sides is a guess.
                ViewThatFits(in: .horizontal) { bar; scrollingBar }.padding(.horizontal, 84).frame(maxWidth: .infinity).padding(.top, usesGlass ? 0 : 5).frame(height: look.rowHeight, alignment: .top).transition(.opacity)
            }
            if showsSidebar, covers { ColumnShade { setSidebar?(false) } }
            if showsSidebar {
                sidebar.frame(width: look.sidebarWidth).frame(maxHeight: .infinity)
                    .background { if usesGlass { Rectangle().fill(covers ? AnyShapeStyle(ColumnLook.coveringPanel) : AnyShapeStyle(ColumnLook.panel)).ignoresSafeArea() } else { Rectangle().fill(Material.thick).ignoresSafeArea() } }
                    .modifyItems { ColumnItem($0, id: $1, env: $2, hasEdge: !usesGlass) }.transition(.move(edge: .leading))
            }
        }
    }
    private var openButton: some View {
        Button { setSidebar?(true) } label: { Image(systemName: "sidebar.leading").imageScale(usesGlass ? .medium : .large).accessibilityLabel("Toggle sidebar") }.accessibilityIdentifier("ToggleSidebar")
    }
    /// Those in the capsule. A section with a title has one tab there, which opens its first page. Pinned tabs and search come last,
    /// and the current page is there in any case.
    private var shownTabs: [Int] {
        var sections: Set<Int> = []
        var shown = labels.indices.filter { labels[$0].isInBar && (titled(labels[$0]).map { sections.insert($0.id).inserted } ?? true) }
        if labels.indices.contains(current), !shown.contains(current), titled(labels[current]).map({ sections.contains($0.id) }) != true { shown.append(current) }
        func rank(_ i: Int) -> Int { labels[i].isSearch ? 2 : labels[i].isPinned ? 1 : 0 }
        return (0...2).flatMap { part in shown.filter { rank($0) == part } }
    }
    private func titled(_ item: TabItemKey.Item) -> TabItemKey.Section? { item.section.flatMap { $0.title == nil ? nil : $0 } }
    private var bar: some View { plate { tabs(shownTabs) } }
    private var scrollingBar: some View {
        let icons = shownTabs.filter { labels[$0].isSearch || labels[$0].isPinned }
        return plate {
            ScrollViewReader { scroll in
                ScrollView(.horizontal, showsIndicators: false) { HStack(spacing: 0) { tabs(shownTabs.filter { !icons.contains($0) }) } }
                    .frame(height: look.height - 8).clipShape(Capsule())
                    .onAppear { scroll.scrollTo(current) }.onChange(of: current) { scroll.scrollTo(current) }
            }
            tabs(icons)
        }
    }
    private func plate(@ViewBuilder _ content: () -> some View) -> some View {
        HStack(spacing: 0) {
            if setSidebar != nil { openButton.buttonStyle(.plain).frame(width: 56, height: look.height - 8) }
            content()
        }
        .font(.system(size: 17)).padding(4)
        .background { if usesGlass { Color.clear.glassEffect(.regular, in: Capsule()) } else { Capsule().fill(Color.tertiaryFill) } }
    }
    private func tabs(_ shown: [Int]) -> some View {
            ForEach(shown, id: \.self) { offset in
                let item = labels[offset], section = item.isInBar ? titled(item) : nil, isIcon = section == nil && (item.isSearch || item.isPinned)
                let isChosen = offset == current || section.map { $0.id == labels[current].section?.id } == true
                    Button { select(offset) } label: {
                        Group { if let section { section.title } else { TopTabLabel(content: item.label, part: isIcon ? .icon : .title) } }
                            .fontWeight(isChosen ? .semibold : .medium)
                            .padding(.horizontal, 16).frame(width: usesGlass && isIcon ? 48.5 : nil, height: look.height - 8)
                            .foregroundStyle(isChosen ? AnyShapeStyle(TintShapeStyle()) : AnyShapeStyle(Color.primary)).glassBlend(isEnabled: usesGlass && isChosen)
                            .background { if isChosen { if usesGlass { Capsule().fill(.black).glassBlend(isFill: true) } else { Capsule().fill(Color.adaptive(0xFFFFFF, 0x636366)).shadow(color: .black.opacity(0.06), radius: 6, y: 1) } } }
                            .overlay(alignment: .topTrailing) { if let badge = item.badge { TabBadge(label: badge).offset(y: -2) } }
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain).accessibilityValue(item.badge ?? Text(verbatim: ""))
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
                    parts.header
                    ForEach(sections, id: \.id) { part in
                        let isClosed = part.section?.title != nil && (part.section?.startsClosed == true) != turned.contains(part.id)
                        if let title = part.section?.title { header(title, part.id, isClosed: isClosed) }
                        if !isClosed {
                            ForEach(part.rows, id: \.self) { row($0) }
                            if let actions = part.section?.actions { actions.buttonStyle(SidebarActionStyle(leading: usesGlass ? 16 : 10)) }
                        }
                    }
                    parts.footer
                }
                .padding(usesGlass ? EdgeInsets(top: 9, leading: 20, bottom: 0, trailing: 16) : EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
            }
            if let bottomBar = parts.bottomBar { bottomBar.padding(.horizontal, 16).padding(.vertical, 8).frame(maxWidth: .infinity) }
        }
    }
    private var glassCloseButton: some View {
        Button { setSidebar?(false) } label: { TabsIcon().stroke(style: StrokeStyle(lineWidth: 1.5, lineCap: .round)).frame(width: 25, height: 19.5).frame(width: 44, height: 44).contentShape(Circle()) }
            .accessibilityLabel("Hide Sidebar").buttonStyle(.plain).foregroundStyle(Color.primary).glassEffect(.bar, in: Circle())
            .padding(.trailing, 16).frame(maxWidth: .infinity, alignment: .trailing).frame(height: look.rowHeight, alignment: .top)
    }
    /// Fainter than elsewhere in the dark look of iOS 27.
    private var quiet: Color { usesGlass && scheme == .dark ? Color.white.opacity(0.35) : Color.secondary }
    private func header(_ title: AnyView, _ id: Int, isClosed: Bool) -> some View {
        Button { withAnimation(.easeInOut(duration: 0.3)) { if turned.remove(id) == nil { turned.insert(id) } } } label: {
            HStack {
                title.fontWeight(.medium).foregroundStyle(quiet)
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).rotationEffect(.degrees(isClosed ? 0 : 90)).foregroundStyle(usesGlass ? AnyShapeStyle(quiet) : AnyShapeStyle(TintShapeStyle())).frame(width: 14).accessibilityHidden(true)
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
        .buttonStyle(.plain).accessibilityValue(labels[offset].badge ?? Text(verbatim: ""))
    }
}
/// Buttons that an app adds to a section of the sidebar.
private struct SidebarActionStyle: ButtonStyle {
    let leading: CGFloat
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.foregroundStyle(TintShapeStyle()).opacity(configuration.isPressed ? 0.4 : 1).padding(.horizontal, leading).frame(maxWidth: .infinity, alignment: .leading).frame(height: 44).contentShape(Rectangle())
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
private struct TopTabLabel: View {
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
private struct TabsInSidebarKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    var tabSidebar: TabSidebarParts { get { self[TabSidebarKey.self] } set { self[TabSidebarKey.self] = newValue } }
    var tabPlacement: TabsPlacement { get { self[TabsPlacementKey.self] } set { self[TabsPlacementKey.self] = newValue } }
    /// How much of the safe area the row with the tabs takes. A view with a bar of its own takes it back.
    var tabRow: CGFloat { get { self[TabRowKey.self] } set { self[TabRowKey.self] = newValue } }
    /// How high the row with the tabs is. The bar of a screen under it shares that row.
    var topTabsHeight: CGFloat { get { self[TopTabsHeightKey.self] } set { self[TopTabsHeightKey.self] = newValue } }
    /// Whether a sidebar shows the tabs, so that a title fits in their row.
    var hasTabsInSidebar: Bool { get { self[TabsInSidebarKey.self] } set { self[TabsInSidebarKey.self] = newValue } }
}
