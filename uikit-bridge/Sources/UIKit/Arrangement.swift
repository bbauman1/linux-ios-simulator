// Swift's side of UIArrangementViewController, new in iOS 27.1. Objective-C has classes where Swift has structs.
extension UIArrangementViewController {
    public struct ViewPlacement: Hashable, Sendable {
        let raw: Int
        public static let primary = ViewPlacement(raw: 1), secondary = ViewPlacement(raw: 2)
        var object: _UIArrangementPlacement { raw == 1 ? .primary : .secondary }
    }
    public struct ViewState {
        public let isHidden: Bool, splitAxis: UIAxis, zIndex: Int
    }
    @MainActor public protocol Arrangement {
        associatedtype ViewProperties
        var defaultViewProperties: ViewProperties { get }
        mutating func setViewProperties(_ viewProperties: ViewProperties, for placement: UIArrangementViewController.ViewPlacement)
        /// Ours.
        var _object: _UIArrangement { get }
    }
    public func updateArrangement<A: Arrangement>(_ arrangement: A, animated: Bool = false) { __update(arrangement._object, animated: animated) }
    public func setViewController(_ viewController: UIViewController?, for placement: ViewPlacement, animated: Bool = false) { __setViewController(viewController, for: placement.object, animated: animated) }
    public func viewController(for placement: ViewPlacement) -> UIViewController? { __viewController(for: placement.object) }
    public func placement(for viewController: UIViewController) -> ViewPlacement? {
        switch __placement(for: viewController) { case .primary: .primary; case .secondary: .secondary; default: nil }
    }
    public func state(for placement: ViewPlacement) -> ViewState? {
        __state(for: placement.object).map { ViewState(isHidden: $0.isHidden, splitAxis: $0.splitAxis, zIndex: $0.zIndex) }
    }
}
extension UIArrangementViewController.Arrangement where Self == UISplitArrangement { public static var split: UISplitArrangement { .init() } }
extension UIArrangementViewController.Arrangement where Self == UIOverlayArrangement { public static var overlay: UIOverlayArrangement { .init() } }

@MainActor public struct UISplitArrangement: UIArrangementViewController.Arrangement {
    public enum Dimension: Hashable, Sendable { case automatic, intrinsic, absolute(CGFloat), fractional(CGFloat) }
    public struct DimensionRange: Hashable, Sendable {
        public var minimum, preferred, maximum: Dimension
        public init(minimum: Dimension = .automatic, preferred: Dimension = .automatic, maximum: Dimension = .automatic) { (self.minimum, self.preferred, self.maximum) = (minimum, preferred, maximum) }
    }
    public struct ViewProperties {
        public var width = DimensionRange(), height = DimensionRange(), layoutPriority: CGFloat = 0
        public init() {}
    }
    private var supported = UIAxis.both, properties: [UIArrangementViewController.ViewPlacement: ViewProperties] = [:]
    public init() {}
    public func axes(_ axes: UIAxis) -> UISplitArrangement { var copy = self; copy.supported = axes; return copy }
    public var defaultViewProperties: ViewProperties { ViewProperties() }
    public mutating func setViewProperties(_ viewProperties: ViewProperties, for placement: UIArrangementViewController.ViewPlacement) { properties[placement] = viewProperties }
    public var _object: _UIArrangement {
        func dimension(_ d: Dimension) -> _UISplitDimension {
            switch d { case .automatic: .automatic(); case .intrinsic: .intrinsic(); case .absolute(let v): .absolute(v); case .fractional(let v): .fractional(v) }
        }
        func range(_ r: DimensionRange) -> _UISplitDimensionRange {
            let result = _UISplitDimensionRange()
            (result.minimum, result.preferred, result.maximum) = (dimension(r.minimum), dimension(r.preferred), dimension(r.maximum))
            return result
        }
        let result = _UISplitArrangement()
        result.axes = supported
        for (placement, p) in properties {
            let own = _UISplitViewProperties()
            (own.width, own.height, own.layoutPriority) = (range(p.width), range(p.height), p.layoutPriority)
            result.setViewProperties(own, for: placement.object)
        }
        return result
    }
}
@MainActor public struct UIOverlayArrangement: UIArrangementViewController.Arrangement {
    public struct ViewProperties {
        /// For a folded screen. Kept.
        public var edge: NSDirectionalRectEdge = []
        public init() {}
    }
    private var supported = UIAxis.both, properties: [UIArrangementViewController.ViewPlacement: ViewProperties] = [:]
    public init() {}
    public func axes(_ axes: UIAxis) -> UIOverlayArrangement { var copy = self; copy.supported = axes; return copy }
    public var defaultViewProperties: ViewProperties { ViewProperties() }
    public mutating func setViewProperties(_ viewProperties: ViewProperties, for placement: UIArrangementViewController.ViewPlacement) { properties[placement] = viewProperties }
    public var _object: _UIArrangement {
        let result = _UIOverlayArrangement()
        result.axes = supported
        for (placement, p) in properties { let own = _UIOverlayViewProperties(); own.edge = p.edge; result.setViewProperties(own, for: placement.object) }
        return result
    }
}
