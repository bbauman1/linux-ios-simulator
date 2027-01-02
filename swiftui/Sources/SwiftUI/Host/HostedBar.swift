/// What the views in a UIKit page ask of the navigation bar around it. Their own `NavigationStack` keeps its titles to itself.
@_spi(Host) public struct HostedBar {
    public struct Item {
        public enum Side { case leading, trailing, center, bottom }
        public let side: Side, content: AnyView
        public let isFlexibleSpace: Bool
    }
    public internal(set) var title: String?
    /// Whether the title is large. Without a wish the page before decides.
    public internal(set) var isLarge: Bool?
    public internal(set) var isHidden = false, hidesBack = false
    public internal(set) var items: [Item] = []
    public init() {}

    @MainActor init(_ bar: BarContent, in environment: EnvironmentValues) {
        title = bar.asShown.title?.resolve(in: environment).string
        isLarge = switch bar.mode { case .automatic: nil; case .inline: false; case .large: true }
        (isHidden, hidesBack) = (bar.isHidden, bar.hidesBack)
        let list = bar.items.withOverflowMenu(isWide: false, usesGlass: environment.usesGlass)
        items = (list.filter { !$0.placement.isLast } + list.filter(\.placement.isLast)).compactMap { entry in
            let side: Item.Side
            switch entry.placement.side {
            case .leading: side = .leading
            case .trailing: side = .trailing
            case .center, .title: side = .center
            case .bottom: side = .bottom
            default: return nil
            }
            let content = HStack(spacing: 16) { entry.barContent }.environment(\.isInBar, true)
                .font(.system(size: 17, weight: entry.placement.isEmphasized || side == .center ? .semibold : .regular)).lineLimit(1)
            return Item(side: side, content: AnyView(content), isFlexibleSpace: entry.isSpacer && entry.isFlexible)
        }
    }
}
