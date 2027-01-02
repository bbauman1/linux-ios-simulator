import Foundation

/// What an app wants of the status bar. The host draws the bar.
@_spi(Host) public struct StatusBarWish: Equatable {
    public internal(set) var isHidden = false
    /// The look of the bar's surroundings. Dark ones have light contents. Without one, the system goes by the page.
    public internal(set) var scheme: ColorScheme?
    /// Whether the bar for swiping home goes away.
    public internal(set) var hidesHomeIndicator = false
    public init() {}
}
struct StatusBarKey: PreferenceKey {
    static var defaultValue: StatusBarWish { StatusBarWish() }
    static func reduce(value: inout StatusBarWish, nextValue: () -> StatusBarWish) {
        let next = nextValue()
        value.isHidden = value.isHidden || next.isHidden
        value.scheme = next.scheme ?? value.scheme
        value.hidesHomeIndicator = value.hidesHomeIndicator || next.hidesHomeIndicator
    }
}
/// How a page wants the tab bar that it is shown over.
struct TabBarLook { var background: AnyShapeStyle?, visibility = Visibility.automatic, scheme: ColorScheme? }
struct TabBarLookKey: PreferenceKey {
    static var defaultValue: TabBarLook { TabBarLook() }
    static func reduce(value: inout TabBarLook, nextValue: () -> TabBarLook) {
        let next = nextValue()
        value.background = value.background ?? next.background
        if value.visibility == .automatic { value.visibility = next.visibility }
        value.scheme = value.scheme ?? next.scheme
    }
}
extension View {
    nonisolated public func statusBarHidden(_ hidden: Bool = true) -> some View { transformPreference(StatusBarKey.self) { $0.isHidden = hidden } }
    nonisolated public func persistentSystemOverlays(_ visibility: Visibility) -> some View { transformPreference(StatusBarKey.self) { $0.hidesHomeIndicator = visibility == .hidden } }
    nonisolated public func statusBar(hidden: Bool) -> some View { statusBarHidden(hidden) }

    /// The look of the bars' contents, and with the navigation bar's also the status bar's. As on iOS, it only counts while
    /// the bar has a background.
    nonisolated public func toolbarColorScheme(_ scheme: ColorScheme?, for bars: ToolbarPlacement...) -> some View {
        changeBars(bars, { $0.scheme = scheme }, { $0.bottomScheme = scheme }, { $0.scheme = scheme })
            // Asked for by name, the status bar gets its look without a background too.
            .transformPreference(StatusBarKey.self) { if bars.contains(.statusBar) { $0.scheme = scheme } }
    }
    nonisolated public func toolbarBackground<S: ShapeStyle>(_ style: S, for bars: ToolbarPlacement...) -> some View {
        let style = AnyShapeStyle(style)
        return changeBars(bars, { $0.background = style }, { $0.bottomBackground = style }, { $0.background = style })
    }
    nonisolated public func toolbarBackgroundVisibility(_ visibility: Visibility, for bars: ToolbarPlacement...) -> some View {
        changeBars(bars, { $0.backgroundVisibility = visibility }, { $0.bottomVisibility = visibility }, { $0.visibility = visibility })
    }
    nonisolated public func toolbarBackground(_ visibility: Visibility, for bars: ToolbarPlacement...) -> some View {
        changeBars(bars, { $0.backgroundVisibility = visibility }, { $0.bottomVisibility = visibility }, { $0.visibility = visibility })
    }
    nonisolated private func changeBars(_ bars: [ToolbarPlacement], _ navigation: @escaping (inout BarContent) -> Void, _ bottom: @escaping (inout BarContent) -> Void, _ tab: @escaping (inout TabBarLook) -> Void) -> some View {
        let changesNavigation = bars.isEmpty || bars.contains { $0.bar == .navigation || $0.bar == .automatic }
        return transformPreference(BarKey.self) { if changesNavigation { navigation(&$0) }; if bars.contains(.bottomBar) { bottom(&$0) } }
            .transformPreference(TabBarLookKey.self) { if bars.contains(.tabBar) { tab(&$0) } }
    }
    /// The scheme, if there is one.
    func barScheme(_ scheme: ColorScheme?) -> some View { transformEnvironment(\.colorScheme) { if let scheme { $0 = scheme } } }
}

// MARK: - Which screen decides

/// A preference that only counts while the screen that sets it shows, and not from under another screen or another tab.
protocol ShownScreenKey: PreferenceKey {}
extension StatusBarKey: ShownScreenKey {}
extension TabBarLookKey: ShownScreenKey {}
extension TabBarHiddenKey: ShownScreenKey {}

/// Leaves out the preferences of screens that don't show.
struct ShownScreens<Content: View>: View, PrimitiveView {
    typealias Body = Never
    let content: Content
    /// Opened sheets and the like count by this too, instead of the keys for bars.
    var isForPresentations = false
    /// Which of the content's views shows. Nil for none. The views are made from these items.
    let shown: @MainActor ([LayoutItem]) -> Int?
    init(content: Content, shown: @escaping @MainActor () -> Int?) { (self.content, self.shown) = (content, { _ in shown() }) }
    /// The choices of `ViewThatFits`, only one of which is on the screen.
    init(choices: Content, shown: @escaping @MainActor ([LayoutItem]) -> Int?) { (content, self.shown, isForPresentations) = (choices, shown, true) }
    func makeNode(_ context: NodeContext) -> Node { ShownScreensNode<Content>(context) }
}
final class ShownScreensNode<Content: View>: Node {
    private var child: Node?, isForPresentations = false
    private func chooses<K: PreferenceKey>(_ key: K.Type) -> Bool { isForPresentations ? key == PresentationKey.self : key is any ShownScreenKey.Type }
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        isForPresentations = look(view, as: ShownScreens<Content>.self) { $0.pointee.isForPresentations }
        if isForPresentations { host.preferenceChanged(PresentationKey.self) }
        child = reconcile(child, apart { look(view, as: ShownScreens<Content>.self) { $0.pointee.content as any View } }, env)
    }
    /// Asks the content with only the view that shows in it. What is set on several views together, as on a `Group` of tabs, counts too.
    private func asking<R>(_ ask: (Node) -> R) -> R? {
        guard let child, var index = (view as! ShownScreens<Content>).shown(child.items) else { return nil }
        let before = Node.onlyChild
        defer { Node.onlyChild = before }
        var node = child
        while node.items.count > 1 {
            guard let next = node.children.first(where: { if index < $0.items.count { return true }; index -= $0.items.count; return false }) else { return nil }
            Node.onlyChild[ObjectIdentifier(node)] = next
            node = next
        }
        return index == 0 ? ask(child) : nil
    }
    override func preference<K: PreferenceKey>(_ key: K.Type) -> K.Value? {
        chooses(key) ? asking { $0.preference(key) } ?? nil : super.preference(key)
    }
    override func preferenceRevisions<K: PreferenceKey>(_ key: K.Type) -> [Int] {
        chooses(key) ? asking { $0.preferenceRevisions(key) } ?? [] : super.preferenceRevisions(key)
    }
}
