// The bar at the side of a folding iPhone: buttons below the clock, and the tabs at the bottom.
//
// The sizes come from the pictures of a catalog app by others (iPhone-Duo-by-Examples), and the order from Apple's guidelines for
// designing for iPhone Duo. Neither is measured on Apple's simulator yet.

/// Where things are, in points.
private enum SideBar {
    static let size: CGFloat = 48, step: CGFloat = 52, gap: CGFloat = 12, bottom: CGFloat = 24
    /// From the edge of the safe area to the end of the bar, which lies outside of it.
    static let shift: CGFloat = 84 - 48.3 + size / 2
    /// Between the buttons that belong to the top of a page and those that belong to its bottom. A guess.
    static let middleGap: CGFloat = 24
    /// Where the first button starts, below the clock.
    static func top(_ fold: DeviceFold) -> CGFloat { fold.isOpen ? 120 : 170 }
    static let safeTop: CGFloat = 28, safeBottom: CGFloat = 34
}
/// The items that stay in the horizontal bars because they have text, by their place in the toolbar.
struct HeldItems: Equatable { var count = 0, places: Set<Int> = [] }

private struct StayHorizontalKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct SideTabsHeightKey: EnvironmentKey { static var defaultValue: CGFloat { 0 } }
struct StaysHorizontalKey: PreferenceKey {
    static var defaultValue: Bool { false }
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}
extension EnvironmentValues {
    var barsStayHorizontal: Bool { get { self[StayHorizontalKey.self] } set { self[StayHorizontalKey.self] = newValue } }
    /// What the tabs take at the bottom of the bar.
    var sideTabsHeight: CGFloat { get { self[SideTabsHeightKey.self] } set { self[SideTabsHeightKey.self] = newValue } }
    /// Only the last column of a split view has it. Sheets have horizontal bars, by the guidelines for those in the middle of the inner display.
    var hasSideBar: Bool { usesGlass && deviceFold?.hasVerticalBar == true && !barsStayHorizontal && !isInSheet && columnKind == .none }
}
/// At the right in every language.
private struct AtTheSide: ViewModifier {
    let isTop: Bool, y: CGFloat
    @Environment(\.layoutDirection) private var direction
    func body(content: Content) -> some View {
        Color.clear.frame(height: 0).overlay(alignment: Alignment(horizontal: direction == .rightToLeft ? .leading : .trailing, vertical: isTop ? .top : .bottom)) {
            content.fixedSize().offset(x: SideBar.shift, y: y)
        }
    }
}

/// Takes the buttons with symbols out of a page's bars and shows them at the side. `row` is the horizontal bar with the rest.
struct SideBarItems: View {
    let bar: BarContent, title: TitleCollapse, back: (@MainActor () -> Void)?, backTitle: Text?
    let row: @MainActor (BarContent) -> AnyView
    @Environment(\.deviceFold) private var fold
    @Environment(\.sideTabsHeight) private var tabs
    @Environment(\.tintColor) private var tintColor
    @Environment(\.isWideWindow) private var isWide

    /// Neighbors on one piece of glass.
    private struct Piece { var children: [ChildView] = [], ownGlass = false, isFixed = false, isLow = false; var id: Int { children.first?.id ?? 0 } }
    private typealias Entry = (offset: Int, element: ToolbarEntry)
    /// A hidden bar leaves the buttons at the bottom.
    private func mayMove(_ entry: ToolbarEntry) -> Bool {
        switch entry.placement.side {
        case .leading, .trailing: !bar.isHidden && entry.axis != .horizontalOnly
        case .bottom: !bar.hidesBottomBar && entry.axis != .horizontalOnly && !entry.placement.isStatus
        default: false
        }
    }
    /// The button that leaves the page, the ones that always show, the others, and those for the bottom.
    private func rank(_ entry: ToolbarEntry) -> Int {
        let place = entry.placement
        return place.side == .leading ? 0 : place.side == .bottom ? 3 : place.isPinned || place.isEmphasized ? 1 : 2
    }
    var body: some View {
        let all = Array(bar.items.enumerated()), held = title.heldItems.get(), texts = held.count == all.count ? held.places : []
        let inOrder = isWide ? all.sorted { ($1.element.layer, $0.offset) < ($0.element.layer, $1.offset) } : all  // as in other wide bars
        let moving = inOrder.filter { mayMove($0.element) && !texts.contains($0.offset) }
        let buttons = moving.filter { !$0.element.isSpacer && !$0.element.placement.isSecondary && $0.element.overflow == nil }
        ChildrenReader(ForEach(buttons, id: \.offset) { offset, entry in
            Group { if entry.placement.isEmphasized { entry.barContent.buttonStyle(.glassProminent) } else { entry.barContent } }.trait { $0.barEntry = offset }
        }.environment(\.prominentTint, tintColor).tint(Color.primary).modifier(BarButtonLook()).environment(\.fontWeight, .medium).environment(\.barRow, .item).environment(\.barButtonSize, SideBar.size)) { children in
            let found = Set(children.filter { child in
                let isSymbol = child.traits.isButton && child.traits.textLeading == nil
                return !isSymbol && child.traits.barEntry.map { bar.items[$0].axis != .verticalPreferred } == true
            }.compactMap(\.traits.barEntry))
            let new = HeldItems(count: all.count, places: texts.union(found)), _ = new != held ? title.heldItems.set(new, transaction: .current) : ()
            let shown = moving.filter { !found.contains($0.offset) }, moved = Set(shown.map(\.offset))
            row(horizontal(without: moved))
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(alignment: .top) { column(shown, children.filter { $0.traits.barEntry.map(moved.contains) == true }).modifier(AtTheSide(isTop: true, y: 0)) }
        }
        .environment(\.prominentTint, tintColor)
    }
    private func horizontal(without moved: Set<Int>) -> BarContent {
        var content = bar
        content.items = bar.items.enumerated().filter { !moved.contains($0.offset) }.map(\.element)
        content.hidesBack = true
        content.isBesideSideBar = !bar.hasNothing || back != nil
        // A large title is in the row of the buttons, and gets small when the page scrolls.
        if title.asksForLarge { content.hasInlineLargeTitle = true }
        return content
    }
    private func pieces(_ shown: [Entry], _ children: [ChildView]) -> [Piece] {
        var result: [Piece] = []
        for rank in 0...3 {
            var isNew = true
            for (offset, entry) in shown where self.rank(entry) == rank {
                if entry.isSpacer { isNew = true; continue }
                for child in children where child.traits.barEntry == offset {
                    let isOwn = child.traits.drawsOwnGlass, isFixed = rank < 2
                    if isNew || isOwn || isFixed || result.last?.ownGlass == true { result.append(Piece(children: [child], ownGlass: isOwn, isFixed: isFixed, isLow: rank == 3)) } else { result[result.count - 1].children.append(child) }
                    isNew = false
                }
            }
        }
        return result
    }
    private func height(_ pieces: [Piece], hasMenu: Bool) -> CGFloat {
        var pieces = pieces, count = CGFloat(0), low = false
        if hasMenu, !pieces.contains(where: { !$0.isFixed && !$0.isLow && !$0.ownGlass }) { pieces.insert(Piece(), at: pieces.firstIndex(where: \.isLow) ?? pieces.count); count += 1 }
        else if hasMenu { count += 1 }
        for piece in pieces { count += CGFloat(piece.children.count); low = low || piece.isLow }
        return count * SideBar.step + CGFloat(pieces.count) * (SideBar.size - SideBar.step) + CGFloat(max(pieces.count - 1, 0)) * SideBar.gap + (low && pieces.contains { !$0.isLow } ? SideBar.middleGap - SideBar.gap : 0) + (back == nil ? 0 : SideBar.size + SideBar.gap)
    }
    /// With too little room, the buttons that matter least go behind the one with three dots, from the bottom up.
    private func fitting(_ all: [Piece], hasMenu: Bool, room: CGFloat) -> (pieces: [Piece], dropped: [Int: [Int]]) {
        var pieces = all, dropped: [Int: [Int]] = [:], hasMenu = hasMenu
        while height(pieces, hasMenu: hasMenu) > room {
            let free = pieces.indices.filter { !pieces[$0].isFixed }.flatMap { piece in pieces[piece].children.indices.map { (piece, $0) } }
            func priority(_ place: (Int, Int)) -> Int { pieces[place.0].children[place.1].traits.barEntry.map { bar.items[$0].priority.step } ?? 0 }
            guard let least = free.map(priority).min(), let last = free.last(where: { priority($0) == least }) else { break }
            let child = pieces[last.0].children.remove(at: last.1), entry = child.traits.barEntry ?? 0
            let place = all.flatMap(\.children).filter { $0.traits.barEntry == entry }.firstIndex { $0.id == child.id } ?? 0
            dropped[entry, default: []].append(place)
            if pieces[last.0].children.isEmpty { pieces.remove(at: last.0) }
            hasMenu = true
        }
        return (pieces, dropped)
    }
    private func column(_ shown: [Entry], _ children: [ChildView]) -> some View {
        let fold = fold ?? DeviceFold(angle: 0, screen: .zero), secondary = shown.filter { $0.element.placement.isSecondary || $0.element.overflow != nil }
        let room = fold.screen.height - SideBar.top(fold) - (tabs > 0 ? tabs + SideBar.gap : 0) - SideBar.bottom
        let (pieces, dropped) = fitting(pieces(shown, children), hasMenu: !secondary.isEmpty, room: room), hasMenu = !secondary.isEmpty || !dropped.isEmpty
        let home = hasMenu ? pieces.lastIndex { !$0.isFixed && !$0.isLow && !$0.ownGlass } : nil, low = pieces.firstIndex(where: \.isLow) ?? pieces.count
        let menu = Menu {
            ForEach(shown.filter { dropped[$0.offset] != nil }, id: \.offset) { offset, entry in
                ChildrenReader(entry.content) { all in ForEach(all.indices.filter { dropped[offset]?.contains($0) == true }, id: \.self) { all[$0] } }.environment(\.isInBar, false)
            }
            ForEach(secondary, id: \.offset) { _, entry in (entry.overflow ?? entry.content).environment(\.isInBar, false) }
        } label: { Label("More", systemImage: "ellipsis") }
        return VStack(spacing: SideBar.gap) {
            if let back { glass { Button(action: back) { Image(systemName: "chevron.backward").fontWeight(.semibold).accessibilityLabel(backTitle ?? Text("Back")) }.frame(width: SideBar.size, height: SideBar.step) } }
            ForEach(Array(pieces[..<low].enumerated()), id: \.element.id) { index, piece in
                if piece.ownGlass { piece.children[0].frame(minWidth: SideBar.size, minHeight: SideBar.size) }
                else { glass { buttons(piece); if index == home { menu.frame(width: SideBar.size, height: SideBar.step) } } }
            }
            if hasMenu, home == nil { glass { menu.frame(width: SideBar.size, height: SideBar.step) } }
            ForEach(Array(pieces[low...].enumerated()), id: \.element.id) { index, piece in
                Group { if piece.ownGlass { piece.children[0].frame(minWidth: SideBar.size, minHeight: SideBar.size) } else { glass { buttons(piece) } } }
                    .padding(.top, index == 0 && low > 0 ? SideBar.middleGap - SideBar.gap : 0)
            }
        }
        .padding(.top, SideBar.top(fold) - SideBar.safeTop)
        .modifier(BarButtonLook()).environment(\.fontWeight, .medium).tint(Color.primary).dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
    private func buttons(_ piece: Piece) -> some View { ForEach(piece.children, id: \.id) { $0.frame(width: SideBar.size, height: SideBar.step) } }
    private func glass(@ViewBuilder _ buttons: () -> some View) -> some View {
        VStack(spacing: 0) { buttons() }.padding(.vertical, (SideBar.size - SideBar.step) / 2).glassEffect(.bar)
    }
}

/// The tabs, without their names, at the bottom of the bar.
struct SideTabs: View {
    let labels: [TabItemKey.Item], current: Int, select: @MainActor (Int) -> Void
    @Environment(\.tint) private var tint
    private static let step: CGFloat = 50, pill = CGSize(width: 44, height: 58), inset: CGFloat = 2
    static func height(_ count: Int) -> CGFloat { count > 0 ? step * CGFloat(count - 1) + pill.height + 2 * inset : 0 }
    var body: some View {
        ZStack(alignment: .top) {
            Capsule().fill(Color.black).glassBlend(isFill: true).frame(width: Self.pill.width, height: Self.pill.height)
                .opacity(labels.indices.contains(current) ? 1 : 0).offset(y: Self.inset + Self.step * CGFloat(current))
            VStack(spacing: 0) {
                ForEach(Array(labels.enumerated()), id: \.offset) { offset, item in
                    let isSelected = offset == current
                    TabLabel(content: item.label, iconOnly: true).environment(\.labelStyle, AnyLabelStyle(kind: .iconOnly)).glassBlend(isEnabled: isSelected)
                        .foregroundStyle(isSelected ? AnyShapeStyle(TintShapeStyle()) : AnyShapeStyle(Color.primary))
                        .frame(width: SideBar.size, height: Self.step).contentShape(Rectangle())
                        .overlay(alignment: .top) { if let badge = item.badge { TabBadge(label: badge).offset(x: 12, y: 2) } }
                        .buttonBehavior { select(offset) }
                        .accessibilityValue(item.badge ?? Text(verbatim: "")).testDetails(.init(selected: isSelected)).tabChanges(item)
                }
            }
            .padding(.top, Self.inset + (Self.pill.height - Self.step) / 2)
        }
        .frame(width: SideBar.size, height: Self.height(labels.count), alignment: .top)
        .glassEffect(.bar)
        .animation(.spring(response: 0.3, dampingFraction: 1), value: current)
        .modifier(AtTheSide(isTop: false, y: SideBar.safeBottom - SideBar.bottom))
    }
}
