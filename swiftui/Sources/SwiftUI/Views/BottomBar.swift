import Foundation

/// The bar for `ToolbarItem(placement: .bottomBar)`, measured on iOS 18.0 with test app 16 and on iOS 27.2 with 14 and 16.
/// Like Apple's, it stays behind the keyboard.
struct BottomBar: View {
    let bar: StateLocation<BarContent>, title: TitleCollapse
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.tintColor) private var tintColor
    @Environment(\.tabBarEdge) private var tabBarEdge
    @Environment(\.editing) private var editing
    private enum Piece { case shared([ChildView]), own(ChildView), space }
    var body: some View {
        let content = bar.get(), entries = Array(content.items.filter { $0.placement.side == .bottom }.enumerated())
        if entries.contains(where: { !$0.element.isSpacer }), !content.hidesBottomBar, (editing?.coveredHeight ?? 0) == 0 {
            ChildrenReader(ForEach(entries, id: \.offset) { _, entry in
                if !entry.isSpacer { entry.content.environment(\.font, usesGlass ? .body.weight(.medium) : nil) }
                else if usesGlass, entry.isFlexible { Spacer(minLength: 0) }
                else { Color.clear.frame(width: 0, height: 0).trait { $0.splitsBarGlass = true } }
            }.environment(\.stackAxis, .horizontal)) { children in
                if usesGlass { glass(children) } else { plain(children, content) }
            }
            .environment(\.labelStyle, AnyLabelStyle(kind: .iconOnly))
            .environment(\.barButtonSize, 48)
            .imageScale(.large)
            .transformEnvironment(\.tint) { if usesGlass { $0 = AnyShapeStyle(Color.primary) } }
            .environment(\.prominentTint, tintColor)
        }
    }
    private func glass(_ children: [ChildView]) -> some View {
        var pieces: [Piece] = [], run: [ChildView] = []
        func close() { if !run.isEmpty { pieces.append(.shared(run)); run = [] } }
        for child in children {
            if child.traits.isSpacer { close(); pieces.append(.space) }
            else if child.traits.splitsBarGlass { close() }
            else if child.traits.drawsOwnGlass { close(); pieces.append(.own(child)) }
            else { run.append(child) }
        }
        close()
        // What is between two flexible spaces is in the middle of the bar when there is room for that.
        let parts = pieces.split(omittingEmptySubsequences: false) { if case .space = $0 { true } else { false } }.map(Array.init)
        return Group {
            if parts.count == 3 { GlassBarLayout { row(parts[0]); row(parts[2]); row(parts[1]) } } else { row(pieces) }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 48)
        .padding(.horizontal, tabBarEdge == nil ? 28 : 16)
        // It reaches into the safe area at the bottom, but stays clear of a tab bar. A list ends 10 points above it.
        .padding(.top, tabBarEdge == nil ? 10 : 0)
        .frame(height: tabBarEdge == nil ? 52 : 56, alignment: .top)
    }
    private func row(_ pieces: [Piece]) -> some View {
        HStack(spacing: 12) {
            ForEach(Array(pieces.enumerated()), id: \.offset) { _, piece in
                switch piece {
                case .shared(let children): SharedBarGlass(children: children)
                case .own(let child): child
                case .space: Spacer(minLength: 0)
                }
            }
        }
    }
    private func plain(_ children: [ChildView], _ content: BarContent) -> some View {
        // Texts keep 24 points from the edges and icons 16. Without a spacer, everything is at the leading end.
        let items = children.filter { !$0.traits.splitsBarGlass }
        let first = items.first?.traits.textLeading != nil, last = items.last?.traits.textLeading != nil
        return HStack(spacing: 0) { ForEach(items, id: \.id) { child in if child.traits.isSpacer { Spacer(minLength: 0) } else { child.padding(.horizontal, 8) } } }
            .frame(maxWidth: .infinity, alignment: .leading).frame(height: 44)
            .padding(EdgeInsets(top: 5, leading: first ? 16 : 8, bottom: 0, trailing: last ? 16 : 8))
            .modifier(TabBarBackground(edge: title.bottom, style: content.bottomBackground, visibility: content.bottomVisibility, scheme: content.bottomScheme))
    }
}
