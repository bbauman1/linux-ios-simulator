// SwiftUI views on a page of UIKit's navigation controller: their title and buttons go into its bar, and their links push pages there.

/// What the views of a page want in the bar around them.
@_spi(Host) public struct OuterBar {
    public var title: String?, hidesBar = false, hidesBack = false
    public init() {}
    /// Nil: as the bar has it.
    public var isLarge: Bool?
    /// The buttons at each end, a view in the middle, and the bar at the bottom.
    public var leading: AnyView?, trailing: AnyView?, center: AnyView?, bottom: AnyView?
}
/// Keeps what a page's views report: their bar, and how to make the pages for the values of their links.
@_spi(Host) @MainActor public final class OuterNavigation {
    /// Shows a page with this content and gives its number. The closure is for when the page has gone.
    public var push: (AnyView, _ onPop: (@MainActor () -> Void)?) -> Int = { _, _ in 0 }
    public var remove: (Int) -> Void = { _ in }
    public var onBar: (OuterBar) -> Void = { _ in }
    /// That of the page before, which can have declared the destinations of this page's links.
    public weak var previous: OuterNavigation?
    /// Whether the title is in large letters below the bar. A list then starts without its margin.
    public var hasLargeTitle = false { didSet { if hasLargeTitle != oldValue { title.isLarge.set(hasLargeTitle, transaction: .current) } } }
    let store = NavigationStore(), title = TitleCollapse()
    public init() {
        title.hasNoBar.set(true, transaction: .current)
        title.contentTop = -.infinity  // UIKit's bar doesn't shrink with these views' scrolling
        store.navigator.push = { [unowned self] target, onPop in
            switch target {
            case .view(let view): push(view, onPop)
            case .value(let value): push(AnyView(DestinationView(value: value, destination: destination(type(of: value.base)), any: destination(AnyHashable.self))), onPop)
            }
        }
        store.navigator.remove = { [unowned self] in remove($0) }
    }
    private func destination(_ type: Any.Type) -> StateLocation<NavigationDestination?> {
        let own = store.destination(for: type)
        return own.current == nil ? previous?.destination(type) ?? own : own
    }
    func report(_ bar: BarContent) {
        let env = EnvironmentValues()
        var it = OuterBar()
        it.title = bar.title.map { $0.resolve(in: env).string }
        it.hidesBar = bar.isHidden
        it.hidesBack = bar.hidesBack
        it.isLarge = switch bar.mode { case .automatic: nil; case .inline: false; case .large: true }
        func buttons(_ side: ToolbarItemPlacement.Side) -> AnyView? {
            let all = bar.items.withOverflowMenu(isWide: false, usesGlass: false).filter { $0.placement.side == side && !$0.isSpacer }
            let list = Array((all.filter { !$0.placement.isLast } + all.filter(\.placement.isLast)).enumerated())
            guard !list.isEmpty else { return nil }
            let content = ForEach(list, id: \.offset) { $0.element.content.environment(\.fontWeight, $0.element.placement.isEmphasized ? .semibold : nil) }
            return side == .center || side == .bottom ? AnyView(HStack { content }) : AnyView(HStack(spacing: 16) { BarButtons(isTrailing: side == .trailing, content: content) }.modifier(BarButtonLook()))
        }
        (it.leading, it.trailing, it.center, it.bottom) = (buttons(.leading), buttons(.trailing), buttons(.center), buttons(.bottom))
        onBar(it)
    }
}
extension View {
    /// Lets the views report to `outer`.
    @_spi(Host) public func _reportsNavigation(to outer: OuterNavigation) -> some View {
        observePreference(DestinationKey.self) { [store = outer.store] in store.update($0) }
            .observePreference(BarKey.self) { [weak outer] in outer?.report($0) }
    }
}
extension EnvironmentValues {
    /// Lets links open pages there. Nil: only if a navigation stack is around them.
    @_spi(Host) public mutating func _openLinks(in outer: OuterNavigation?) { (navigator, titleCollapse) = (outer?.store.navigator, outer?.title) }
}
