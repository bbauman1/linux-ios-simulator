import Foundation

private struct BarHeightKey: EnvironmentKey { static var defaultValue: CGFloat { 44 } }
extension EnvironmentValues {
    /// How tall the glass around the buttons of a bar is.
    var barHeight: CGFloat { get { self[BarHeightKey.self] } set { self[BarHeightKey.self] = newValue } }
}

/// The bar for `ToolbarItem(placement: .bottomBar)`, measured on iOS 18.0 with test app 16 and on iOS 27.2 with 14.
struct BottomBar: View {
    let bar: StateLocation<BarContent>, title: TitleCollapse
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.tintColor) private var tintColor
    var body: some View {
        let content = bar.get(), entries = Array(content.items.filter { $0.placement.side == .bottom }.enumerated())
        if !entries.isEmpty, !content.hidesBottomBar { if usesGlass { glass(entries) } else { plain(entries, content) } }
    }
    private typealias Entries = [EnumeratedSequence<[ToolbarEntry]>.Element]

    private func plain(_ entries: Entries, _ content: BarContent) -> some View {
        ChildrenReader(ForEach(entries.filter { !$0.element.isSpacer }, id: \.offset) { $0.element.content }) { children in
            // Texts keep 24 points from the edges and icons 16. Without a spacer, everything is at the leading end.
            let first = children.first?.traits.textLeading != nil, last = children.last?.traits.textLeading != nil
            HStack(spacing: 0) { ForEach(children, id: \.id) { child in if child.traits.isSpacer { Spacer(minLength: 0) } else { child.padding(.horizontal, 8) } } }
                .frame(maxWidth: .infinity, alignment: .leading).frame(height: 44)
                .padding(EdgeInsets(top: 5, leading: first ? 16 : 8, bottom: 0, trailing: last ? 16 : 8))
        }
        .environment(\.labelStyle, AnyLabelStyle(kind: .iconOnly))
        .imageScale(.large)
        .modifier(TabBarBackground(edge: title.bottom, style: content.bottomBackground, visibility: content.bottomVisibility))
    }

    private enum Piece { case shared([ChildView]), own(ChildView) }
    /// Buttons between two spacers share a piece of glass, and flexible spacers push the pieces apart.
    private func pieces(_ children: [ChildView]) -> [[Piece]] {
        var parts: [[Piece]] = [[]], group: [ChildView] = []
        func endGroup() { if !group.isEmpty { parts[parts.count - 1].append(.shared(group)); group = [] } }
        for child in children {
            if child.traits.isSpacer { endGroup(); parts.append([]) } else if child.traits.isBarGap { endGroup() } else if child.traits.drawsOwnGlass { endGroup(); parts[parts.count - 1].append(.own(child)) } else { group.append(child) }
        }
        endGroup()
        return parts
    }
    private func view(_ pieces: [Piece]) -> some View {
        HStack(spacing: 12) {
            ForEach(Array(pieces.enumerated()), id: \.offset) { _, piece in
                switch piece {
                case .own(let child): child
                case .shared(let children):
                    HStack(spacing: 14) { ForEach(children, id: \.id) { child in child.padding(.horizontal, child.traits.isButton ? 10 : 0) } }
                        .padding(.horizontal, 5).frame(minWidth: 48, minHeight: 48).fixedSize().glassEffect(.regular)
                }
            }
        }
    }
    private func glass(_ entries: Entries) -> some View {
        let items = ForEach(entries, id: \.offset) { _, entry in
            if !entry.isSpacer { entry.content } else if entry.isFlexible { Spacer(minLength: 0) } else { Color.clear.frame(width: 0, height: 0).trait { $0.isBarGap = true } }
        }
        return ChildrenReader(items) { children in
            let parts = pieces(children)
            ZStack {
                if parts.count == 3 {
                    // The middle one is in the middle of the bar, whatever is beside it.
                    HStack { view(parts[0]); Spacer(minLength: 0); view(parts[2]) }
                    view(parts[1])
                } else {
                    HStack(spacing: 0) { ForEach(Array(parts.enumerated()), id: \.offset) { index, part in if index > 0 { Spacer(minLength: 12) }; view(part) } }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .environment(\.labelStyle, AnyLabelStyle(kind: .iconOnly))
        .imageScale(.large).fontWeight(.medium)
        .environment(\.barHeight, 48)
        .tint(Color.primary).environment(\.prominentTint, tintColor)
        .padding(.horizontal, 28)
        // It reaches into the safe area at the bottom.
        .frame(height: 42, alignment: .top)
    }
}
