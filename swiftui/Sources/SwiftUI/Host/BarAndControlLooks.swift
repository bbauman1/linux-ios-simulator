/// Colors that an app gives to UIKit's bars and controls, as with `UITabBar.appearance()`. SwiftUI's own are those of UIKit on iOS,
/// so they take them too. The host that knows UIKit fills this in.
@_spi(Host) public struct UIKitLooks: Sendable, Equatable {
    /// `fill` is there when the app replaced the blurred background, maybe with a clear one.
    public struct Bar: Sendable, Equatable {
        public var fill: Color?, hidesLine = false
        public init(fill: Color? = nil, hidesLine: Bool = false) { (self.fill, self.hidesLine) = (fill, hidesLine) }
    }
    public struct Item: Sendable, Equatable {
        public var icon: Color?, title: Color?
        public init(icon: Color? = nil, title: Color? = nil) { (self.icon, self.title) = (icon, title) }
    }
    /// Over content, and with none below it.
    public var tabBar = Bar(), tabBarAtEdge: Bar?
    public var tab = Item(), selectedTab = Item()
    public var navigationBar = Bar(), navigationBarAtEdge: Bar?
    public var segmentFill: Color?, segmentsFill: Color?, segmentTitle: Color?, selectedSegmentTitle: Color?
    public var pageDot: Color?, currentPageDot: Color?
    public init() {}
}
private struct UIKitLooksKey: EnvironmentKey { static var defaultValue: UIKitLooks { UIKitLooks() } }
extension EnvironmentValues { @_spi(Host) public var uikitLooks: UIKitLooks { get { self[UIKitLooksKey.self] } set { self[UIKitLooksKey.self] = newValue } } }
