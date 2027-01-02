// SwiftUI views on a page of UIKit's navigation controller: their links push pages there. HostedBar has their title and buttons.

/// Opens the links of a page's views, and keeps how to make the pages for the links' values.
@_spi(Host) @MainActor public final class OuterNavigation {
    /// Shows a page with this content and gives its number. The closure is for when the page has gone.
    public var push: (AnyView, _ onPop: (@MainActor () -> Void)?) -> Int = { _, _ in 0 }
    public var remove: (Int) -> Void = { _ in }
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
}
extension View {
    /// Lets the views report to `outer`.
    @_spi(Host) public func _reportsNavigation(to outer: OuterNavigation) -> some View {
        observePreference(DestinationKey.self) { [store = outer.store] in store.update($0) }
    }
}
extension EnvironmentValues {
    /// Lets links open pages there. Nil: only if a navigation stack is around them.
    @_spi(Host) public mutating func _openLinks(in outer: OuterNavigation?) { (navigator, titleCollapse) = (outer?.store.navigator, outer?.title) }
}
