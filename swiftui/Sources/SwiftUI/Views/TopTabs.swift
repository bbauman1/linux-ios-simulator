import Foundation

// The tabs of a wide window, as on an iPad: names in a capsule at the top, or a list in a sidebar.

enum TopTabsLook {
    /// The row under the status bar that the tabs share with the buttons of a navigation bar.
    static let rowHeight: CGFloat = 64, height: CGFloat = 40.5, sidebarWidth: CGFloat = 320
}
struct TopTabs<Pages: View>: View {
    let labels: [TabItemKey.Item], current: Int, isHidden: Bool, showsSidebar: Bool
    /// Nil without a sidebar.
    let setSidebar: (@MainActor (Bool) -> Void)?, select: @MainActor (Int) -> Void, pages: Pages
    @Environment(\.usesGlass) private var usesGlass

    var body: some View {
        ZStack(alignment: .topLeading) {
            pages.safeAreaPadding(.top, isHidden || showsSidebar ? 0 : TopTabsLook.rowHeight)
                .modifyItems { ColumnItem($0, id: $1, env: $2, hasEdge: false) }
                .padding(.leading, showsSidebar ? TopTabsLook.sidebarWidth : 0)
            if !isHidden, !showsSidebar {
                bar.frame(maxWidth: .infinity).padding(.top, 5).frame(height: TopTabsLook.rowHeight, alignment: .top).transition(.opacity)
            }
            if showsSidebar {
                sidebar.frame(width: TopTabsLook.sidebarWidth).frame(maxHeight: .infinity)
                    .modifyItems { ColumnItem($0, id: $1, env: $2, hasEdge: true) }.transition(.move(edge: .leading))
            }
        }
    }
    private func toggleButton(_ new: Bool) -> some View {
        Button { setSidebar?(new) } label: { Image(systemName: "sidebar.leading").imageScale(.large).accessibilityLabel("Toggle sidebar") }.accessibilityIdentifier("ToggleSidebar")
    }
    /// Those in the capsule. A section has one tab there, which opens its first page, and search comes last.
    private var shownTabs: [Int] {
        var sections: Set<Int> = []
        let shown = labels.indices.filter { labels[$0].section.map { sections.insert($0.id).inserted } ?? true }
        return shown.filter { !labels[$0].isSearch } + shown.filter { labels[$0].isSearch }
    }
    private var bar: some View {
        HStack(spacing: 0) {
            if setSidebar != nil { toggleButton(true).buttonStyle(.plain).frame(width: 56, height: TopTabsLook.height - 8) }
            ForEach(shownTabs, id: \.self) { offset in
                let item = labels[offset], isChosen = offset == current || item.section.map { $0.id == labels[current].section?.id } == true
                    Button { select(offset) } label: {
                        Group { if let section = item.section { section.title } else { TopTabLabel(content: item.label, part: item.isSearch ? .icon : .title) } }
                            .fontWeight(isChosen ? .semibold : .medium)
                            .padding(.horizontal, 16).frame(height: TopTabsLook.height - 8)
                            .foregroundStyle(isChosen ? AnyShapeStyle(TintShapeStyle()) : AnyShapeStyle(Color.primary))
                            .background { if isChosen { Capsule().fill(usesGlass ? Color.secondaryFill : Color.adaptive(0xFFFFFF, 0x636366)).shadow(color: .black.opacity(usesGlass ? 0 : 0.06), radius: 6, y: 1) } }
                            .overlay(alignment: .topTrailing) { if let badge = item.badge { TabBadge(label: badge).offset(y: -2) } }
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain).accessibilityValue(item.badge ?? Text(verbatim: ""))
            }
        }
        .font(.system(size: 17)).padding(4)
        .background { if usesGlass { Color.clear.glassEffect(.regular, in: Capsule()) } else { Capsule().fill(Color.tertiaryFill) } }
    }
    private var sidebar: some View {
        let sections = labels.enumerated().reduce(into: [(id: Int, title: AnyView?, rows: [Int])]()) { all, tab in
            if let last = all.last, last.id == tab.element.section?.id ?? 0 { all[all.count - 1].rows.append(tab.offset) } else { all.append((tab.element.section?.id ?? 0, tab.element.section?.title, [tab.offset])) }
        }
        return VStack(spacing: 0) {
            HStack { toggleButton(false); Spacer() }.foregroundStyle(TintShapeStyle()).padding(.horizontal, 16).frame(height: 44)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(sections, id: \.id) { section in
                        if let title = section.title { title.font(.title3.weight(.semibold)).padding(EdgeInsets(top: 20, leading: 16, bottom: 6, trailing: 16)) }
                        ForEach(section.rows, id: \.self) { row($0) }
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .background(Color.groupedBackground)
    }
    private func row(_ offset: Int) -> some View {
        Button { select(offset) } label: {
            HStack(spacing: 12) {
                TopTabLabel(content: labels[offset].label, part: .icon).accessibilityHidden(true).frame(width: 28).foregroundStyle(offset == current ? AnyShapeStyle(Color.primary) : AnyShapeStyle(TintShapeStyle()))
                TopTabLabel(content: labels[offset].label, part: .title)
                Spacer(minLength: 0)
                labels[offset].badge?.foregroundStyle(Color.secondary).accessibilityHidden(true)
            }
            .padding(.horizontal, 12).frame(height: 44).contentShape(Rectangle())
            .background { if offset == current { RoundedRectangle(cornerRadius: 10).fill(Color.secondaryFill) } }
        }
        .buttonStyle(.plain).accessibilityValue(labels[offset].badge ?? Text(verbatim: ""))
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
extension EnvironmentValues {
    var tabPlacement: TabsPlacement { get { self[TabsPlacementKey.self] } set { self[TabsPlacementKey.self] = newValue } }
    /// How much of the safe area the row with the tabs takes. A view with a bar of its own takes it back.
    var tabRow: CGFloat { get { self[TabRowKey.self] } set { self[TabRowKey.self] = newValue } }
    /// How high the row with the tabs is. The bar of a screen under it shares that row.
    var topTabsHeight: CGFloat { get { self[TopTabsHeightKey.self] } set { self[TopTabsHeightKey.self] = newValue } }
}
