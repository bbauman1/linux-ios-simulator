import Foundation

/// The bar for `ToolbarItem(placement: .bottomBar)`, measured on iOS 18.0 with test app 16 and on iOS 27.2 with 14 and 16.
/// Like Apple's, it stays behind the keyboard.
struct BottomBar: View {
    let bar: StateLocation<BarContent>, title: TitleCollapse
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.tintColor) private var tintColor
    @Environment(\.tabBarEdge) private var tabBarEdge
    @Environment(\.editing) private var editing
    @Environment(\.isWideWindow) private var isWide
    var body: some View {
        let content = bar.get(), entries = Array(content.items.filter { $0.placement.side == .bottom }.enumerated())
        if entries.contains(where: { !$0.element.isSpacer }), !content.hidesBottomBar, (editing?.coveredHeight ?? 0) == 0 {
            ChildrenReader(ForEach(entries, id: \.offset) { index, entry in
                if !entry.isSpacer { entry.barContent.environment(\.font, usesGlass ? .body.weight(.medium) : nil).trait { $0.barEntry = index; if entry.placement.isStatus { $0.isBarStatus = true } } }
                else if usesGlass, entry.isFlexible { Spacer(minLength: 0) }
                else { Color.clear.frame(width: 0, height: 0).trait { $0.splitsBarGlass = true } }
            }.environment(\.stackAxis, .horizontal)) { children in
                if usesGlass { glass(children) } else { plain(children, content) }
            }
            .environment(\.labelStyle, AnyLabelStyle(kind: .iconOnly))
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .environment(\.barButtonSize, isWide ? 44 : 48)
            .environment(\.leavesGlassToBar, usesGlass)
            .environment(\.barRow, usesGlass ? .item : nil)
            .imageScale(.large)
            .environment(\.prominentTint, tintColor)
            .transformEnvironment(\.tint) { if usesGlass { $0 = AnyShapeStyle(Color.primary) } }
        }
    }
    /// The items at the start, the status in the middle and the items at the end. Without a spacer only the first item is at the
    /// start, wherever the status stands in the source.
    private func around(_ children: [ChildView]) -> (start: [ChildView], status: [ChildView], end: [ChildView]) {
        let status = children.filter(\.traits.isBarStatus), items = children.filter { !$0.traits.isBarStatus }
        let first = items.firstIndex(where: \.traits.isSpacer), last = items.lastIndex(where: \.traits.isSpacer)
        guard let first, let last else { return (Array(items.prefix(1)), status, Array(items.dropFirst())) }
        return (Array(items[..<first]), status, Array(items[(last + 1)...]))
    }
    private func glass(_ children: [ChildView]) -> some View {
        var pieces: [BarPiece] = [], run: [ChildView] = [], part = 0
        func close() { if !run.isEmpty { pieces.append(BarPiece(part: part, children: run)); run = [] } }
        let sides = around(children), hasSides = !sides.status.isEmpty && !(sides.start + sides.end).isEmpty
        let groups = hasSides ? [sides.start, sides.status, sides.end] : [children]
        for (index, group) in groups.enumerated() { if index > 0 { close(); part += 1 }; for child in group {
            if child.traits.isSpacer { close(); part += 1 }
            else if child.traits.splitsBarGlass { close() }
            else if child.traits.hasNoGlass { close(); pieces.append(BarPiece(part: part, children: [child], isBare: true)) }
            else if child.traits.drawsOwnGlass { close(); pieces.append(BarPiece(part: part, children: [child], ownGlass: child.traits.barGlass ?? .bar)) }
            else { run.append(child) }
        } }
        close()
        // A piece keeps its place in the row when the items change, so in an animation the old glass flows into the new one.
        return GlassEffectContainer(spacing: 12) {
            BarPiecesLayout(parts: part + 1) {
                ForEach(Array(pieces.enumerated()), id: \.offset) { _, piece in BarPieceView(piece: piece).layoutValue(key: BarPart.self, value: piece.part) }
            }
        }
        // The glass has its own pace, whatever the app's animation is.
        .transaction { if $0.animation != nil { $0.animation = .spring(duration: 0.35, bounce: 0.1) } }
        .frame(maxWidth: .infinity)
        .frame(height: isWide ? 44 : 48)
        .padding(.horizontal, tabBarEdge == nil ? 28 : 16)
        // It reaches into the safe area at the bottom, but stays clear of a tab bar. A list ends 10 points above it.
        .padding(.top, tabBarEdge == nil ? 10 : 0)
        .frame(height: isWide ? 54 : tabBarEdge == nil ? 52 : 56, alignment: .top)
    }
    @ViewBuilder private func plain(_ children: [ChildView], _ content: BarContent) -> some View {
        // Titles of buttons keep 24 points from the edges, icons and texts 16. Without a spacer, the first toolbar item is at the
        // leading end and the others at the trailing one. What is in a group stays together, and one text alone is in the middle.
        let shown = children.filter { !$0.traits.splitsBarGlass }, sides = around(shown), status = sides.status
        let items = shown.filter { !$0.traits.isBarStatus }, isSplit = !status.isEmpty && !items.isEmpty
        let isTitle = { (child: ChildView?) -> Bool in child?.traits.textLeading != nil && child?.traits.isButton == true }
        let first = isTitle(items.first), last = isTitle(items.last)
        // On an iPad everything is in the middle, unless spacers push it apart.
        let hasSpacer = items.contains(where: \.traits.isSpacer)
        // The status is in the middle of what the margins leave, and a text at an end has a margin.
        let shift: CGFloat = isSplit ? (first && !sides.start.isEmpty ? 8 : 0) - (last && !sides.end.isEmpty ? 8 : 0) : 0
        HStack(spacing: 0) {
            if isSplit {
                ForEach(sides.start, id: \.id) { $0.padding(.horizontal, 8) }
                Spacer(minLength: 0)
                ForEach(sides.end, id: \.id) { $0.padding(.horizontal, 8) }
            } else if !hasSpacer, !isWide, let entry = items.first?.traits.barEntry, items.last?.traits.barEntry != entry {
                ForEach(items.filter { $0.traits.barEntry == entry }, id: \.id) { $0.padding(.horizontal, 8) }
                Spacer(minLength: 0)
                ForEach(items.filter { $0.traits.barEntry != entry }, id: \.id) { $0.padding(.horizontal, 8) }
            } else { ForEach(items, id: \.id) { child in if child.traits.isSpacer { Spacer(minLength: 0) } else { child.padding(.horizontal, 8) } } }
        }
            .frame(maxWidth: .infinity, alignment: isWide && !hasSpacer || items.count == 1 && items[0].traits.textLeading != nil && status.isEmpty ? .center : .leading).frame(height: isWide ? 45 : 44)
            .padding(EdgeInsets(top: 5, leading: first ? 16 : 8, bottom: 0, trailing: last ? 16 : 8))
            .overlay { HStack(spacing: 0) { ForEach(status, id: \.id) { $0.padding(.horizontal, $0.traits.textLeading == nil ? 8 : 0) } }.padding(.top, 5).offset(x: shift) }
            .modifier(TabBarBackground(edge: title.bottom, style: content.bottomBackground, visibility: content.bottomVisibility, scheme: content.bottomScheme))
    }
}

/// Items that share one piece of glass, or a button with a glass style of its own.
private struct BarPiece {
    let part: Int, children: [ChildView]
    var ownGlass: Glass?, isBare = false
}
private struct BarPart: LayoutValueKey { static var defaultValue: Int { 0 } }
/// Whether a view is an item of a glass bar at the bottom, or in a stack that is one.
enum BarRow { case item, stack }
private struct BarRowKey: EnvironmentKey { static var defaultValue: BarRow? { nil } }
private struct LeavesGlassKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    var barRow: BarRow? { get { self[BarRowKey.self] } set { self[BarRowKey.self] = newValue } }
    /// Buttons with a glass style leave it to the bar to draw the glass, and only tell which.
    var leavesGlassToBar: Bool { get { self[LeavesGlassKey.self] } set { self[LeavesGlassKey.self] = newValue } }
}
private struct BarPieceView: View {
    let piece: BarPiece
    @Environment(\.barButtonSize) private var size
    var body: some View {
        // As on iOS 27.2, old items are gone at once and new ones come out of a blur.
        let change = AnyTransition.parts(insertion: [.opacity, .blur(8)], removal: []).animation(.easeOut(duration: 0.2))
        if piece.isBare { ForEach(piece.children, id: \.id) { $0.transition(change) } } else {
        // A text that is no button has 8 points less around it than an icon or a button.
        let texts = piece.children.count > 1 ? Set(piece.children.filter { $0.traits.textLeading != nil && !$0.traits.isButton }.map(\.id)) : []
        HStack(spacing: 30) { ForEach(piece.children, id: \.id) { $0.padding(.horizontal, texts.contains($0.id) ? -8 : 0).transition(change) } }
            .padding(.horizontal, piece.ownGlass == nil ? SharedBarGlass.padding(piece.children, size: size) : 0)
            .frame(minWidth: size, minHeight: size).fixedSize()
            .glassEffect(piece.ownGlass ?? .bar, in: piece.ownGlass == nil ? AnyShape(Capsule()) : AnyShape(ButtonBorderShape.capsule))
            .hiddenUnderMenu(piece.children.allSatisfy(\.traits.isUnderMenu))
        }
    }
}
/// The parts between flexible spaces: one is centered, the first and the last are at the ends, and one between them is in the
/// middle of the bar when there is room for that.
private struct BarPiecesLayout: Layout {
    let parts: Int
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { proposal.replacingUnspecifiedDimensions(by: CGSize(width: 346, height: 48)) }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let widths = subviews.map { $0.sizeThatFits(.unspecified).width }
        let rows = (0..<parts).map { part in subviews.indices.filter { subviews[$0][BarPart.self] == part } }
        let totals = rows.map { row in row.reduce(0) { $0 + widths[$1] } + 12 * CGFloat(max(row.count - 1, 0)) }
        let free = (bounds.width - totals.reduce(0, +)) / CGFloat(max(parts - 1, 1))
        var next = parts == 1 ? bounds.midX - totals[0] / 2 : bounds.minX
        for (part, row) in rows.enumerated() {
            var x = next
            if parts == 3, part == 1 {
                let start = bounds.minX + (totals[0] > 0 ? totals[0] + 12 : 0), end = bounds.maxX - (totals[2] > 0 ? totals[2] + 12 : 0), middle = bounds.midX - totals[1] / 2
                x = middle >= start && middle + totals[1] <= end ? middle : start
            } else if parts > 1, part == parts - 1 { x = bounds.maxX - totals[part] }
            for i in row {
                subviews[i].place(at: CGPoint(x: x, y: bounds.midY), anchor: .leading, proposal: .unspecified)
                x += widths[i] + 12
            }
            next += totals[part] + free
        }
    }
}
