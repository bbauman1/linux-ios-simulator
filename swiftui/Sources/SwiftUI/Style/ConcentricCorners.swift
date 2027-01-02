import Foundation
// Corners that follow those of the shape around them.

extension Edge {
    public enum Corner: Int8, CaseIterable, Sendable {
        case topLeading, topTrailing, bottomLeading, bottomTrailing
        public struct Set: OptionSet, Sendable {
            public let rawValue: Int8
            public init(rawValue: Int8) { self.rawValue = rawValue }
            public init(_ corner: Corner) { rawValue = 1 << corner.rawValue }
            public static let topLeading = Set(.topLeading), topTrailing = Set(.topTrailing), bottomLeading = Set(.bottomLeading), bottomTrailing = Set(.bottomTrailing)
            public static let all: Set = [.topLeading, .topTrailing, .bottomLeading, .bottomTrailing]
        }
        public struct Style: Hashable, Sendable, ExpressibleByFloatLiteral, ExpressibleByIntegerLiteral {
            /// The radius, or the least one for corners that follow the container's.
            var radius: CGFloat, isConcentric = false
            public static func fixed(_ radius: CGFloat) -> Style { Style(radius: radius) }
            public static var concentric: Style { Style(radius: 0, isConcentric: true) }
            public static func concentric(minimum: Style? = nil) -> Style { Style(radius: minimum?.radius ?? 0, isConcentric: true) }
            init(radius: CGFloat, isConcentric: Bool = false) { (self.radius, self.isConcentric) = (radius, isConcentric) }
            public init(floatLiteral value: Double) { radius = value }
            public init(integerLiteral value: Int) { radius = CGFloat(value) }
        }
    }
}
public struct RoundedRectangularShapeCorners: Equatable, Sendable {
    public var topLeading: Edge.Corner.Style, topTrailing: Edge.Corner.Style, bottomLeading: Edge.Corner.Style, bottomTrailing: Edge.Corner.Style
    public init(topLeading: Edge.Corner.Style, topTrailing: Edge.Corner.Style, bottomLeading: Edge.Corner.Style, bottomTrailing: Edge.Corner.Style) {
        (self.topLeading, self.topTrailing, self.bottomLeading, self.bottomTrailing) = (topLeading, topTrailing, bottomLeading, bottomTrailing)
    }
    public init(all: Edge.Corner.Style) { self.init(topLeading: all, topTrailing: all, bottomLeading: all, bottomTrailing: all) }
    public static var concentric: Self { Self(all: .concentric) }
    public static func concentric(minimum: Edge.Corner.Style? = nil) -> Self { Self(all: .concentric(minimum: minimum)) }
    public static func fixed(_ radius: CGFloat) -> Self { Self(all: .fixed(radius)) }
    public subscript(_ corner: Edge.Corner) -> Edge.Corner.Style {
        get { switch corner { case .topLeading: topLeading; case .topTrailing: topTrailing; case .bottomLeading: bottomLeading; case .bottomTrailing: bottomTrailing } }
        set { switch corner { case .topLeading: topLeading = newValue; case .topTrailing: topTrailing = newValue; case .bottomLeading: bottomLeading = newValue; case .bottomTrailing: bottomTrailing = newValue } }
    }
}
/// A shape that says how round its corners are, so that shapes inside can follow them.
public protocol RoundedRectangularShape: Shape {
    typealias Corners = RoundedRectangularShapeCorners
    nonisolated func corners(in size: CGSize?) -> Corners?
}
extension Rectangle: RoundedRectangularShape { nonisolated public func corners(in size: CGSize?) -> Corners? { .fixed(0) } }
extension RoundedRectangle: RoundedRectangularShape { nonisolated public func corners(in size: CGSize?) -> Corners? { .fixed(size.map { min(cornerSize.width, min($0.width, $0.height) / 2) } ?? cornerSize.width) } }
extension Capsule: RoundedRectangularShape { nonisolated public func corners(in size: CGSize?) -> Corners? { .fixed(size.map { min($0.width, $0.height) / 2 } ?? .infinity) } }
extension Circle: RoundedRectangularShape { nonisolated public func corners(in size: CGSize?) -> Corners? { .fixed(size.map { min($0.width, $0.height) / 2 } ?? .infinity) } }
extension UnevenRoundedRectangle: RoundedRectangularShape {
    nonisolated public func corners(in size: CGSize?) -> Corners? {
        Corners(topLeading: .fixed(cornerRadii.topLeading), topTrailing: .fixed(cornerRadii.topTrailing), bottomLeading: .fixed(cornerRadii.bottomLeading), bottomTrailing: .fixed(cornerRadii.bottomTrailing))
    }
}
extension ContainerArea {
    /// How round a corner of something at `rect` is when it has the same center as the container's.
    func radius(_ corner: Edge.Corner, for rect: CGRect) -> CGFloat {
        guard let style = (shape as? any RoundedRectangularShape)?.corners(in: frame.size)?[corner] else { return 0 }
        let place = rect.offsetBy(dx: origin.x, dy: origin.y)
        let x = corner == .topLeading || corner == .bottomLeading ? place.minX - frame.minX : frame.maxX - place.maxX
        let y = corner == .topLeading || corner == .topTrailing ? place.minY - frame.minY : frame.maxY - place.maxY
        return max(style.radius - max(x, y, 0), 0)
    }
}
/// A rectangle whose corners follow those of the container's shape. Far from them they are square, or as round as their minimum.
public struct ConcentricRectangle: InsettableShape, RoundedRectangularShape {
    /// Its corners follow those that are really around it, so they are on their right sides already.
    nonisolated public var layoutDirectionBehavior: LayoutDirectionBehavior { .fixed }
    var corners: Corners, isUniform: Bool
    nonisolated public init() { (corners, isUniform) = (.concentric, false) }
    nonisolated public init(corners: Edge.Corner.Style, isUniform: Bool = false) { (self.corners, self.isUniform) = (.init(all: corners), isUniform) }
    nonisolated public init(topLeadingCorner: Edge.Corner.Style = .concentric, topTrailingCorner: Edge.Corner.Style = .concentric, bottomLeadingCorner: Edge.Corner.Style = .concentric, bottomTrailingCorner: Edge.Corner.Style = .concentric) {
        (corners, isUniform) = (.init(topLeading: topLeadingCorner, topTrailing: topTrailingCorner, bottomLeading: bottomLeadingCorner, bottomTrailing: bottomTrailingCorner), false)
    }
    /// Corners that belong together are as round as the rounder one.
    private var pairs: [(Edge.Corner, Edge.Corner)] = []
    nonisolated public init(uniformTopCorners: Edge.Corner.Style, bottomLeadingCorner: Edge.Corner.Style = .concentric, bottomTrailingCorner: Edge.Corner.Style = .concentric) {
        self.init(topLeadingCorner: uniformTopCorners, topTrailingCorner: uniformTopCorners, bottomLeadingCorner: bottomLeadingCorner, bottomTrailingCorner: bottomTrailingCorner); pairs = [(.topLeading, .topTrailing)]
    }
    nonisolated public init(uniformBottomCorners: Edge.Corner.Style, topLeadingCorner: Edge.Corner.Style = .concentric, topTrailingCorner: Edge.Corner.Style = .concentric) {
        self.init(topLeadingCorner: topLeadingCorner, topTrailingCorner: topTrailingCorner, bottomLeadingCorner: uniformBottomCorners, bottomTrailingCorner: uniformBottomCorners); pairs = [(.bottomLeading, .bottomTrailing)]
    }
    nonisolated public init(uniformTopCorners: Edge.Corner.Style, uniformBottomCorners: Edge.Corner.Style) {
        self.init(topLeadingCorner: uniformTopCorners, topTrailingCorner: uniformTopCorners, bottomLeadingCorner: uniformBottomCorners, bottomTrailingCorner: uniformBottomCorners)
        pairs = [(.topLeading, .topTrailing), (.bottomLeading, .bottomTrailing)]
    }
    nonisolated public init(uniformLeadingCorners: Edge.Corner.Style, topTrailingCorner: Edge.Corner.Style = .concentric, bottomTrailingCorner: Edge.Corner.Style = .concentric) {
        self.init(topLeadingCorner: uniformLeadingCorners, topTrailingCorner: topTrailingCorner, bottomLeadingCorner: uniformLeadingCorners, bottomTrailingCorner: bottomTrailingCorner); pairs = [(.topLeading, .bottomLeading)]
    }
    nonisolated public init(uniformTrailingCorners: Edge.Corner.Style, topLeadingCorner: Edge.Corner.Style = .concentric, bottomLeadingCorner: Edge.Corner.Style = .concentric) {
        self.init(topLeadingCorner: topLeadingCorner, topTrailingCorner: uniformTrailingCorners, bottomLeadingCorner: bottomLeadingCorner, bottomTrailingCorner: uniformTrailingCorners); pairs = [(.topTrailing, .bottomTrailing)]
    }
    nonisolated public init(uniformLeadingCorners: Edge.Corner.Style, uniformTrailingCorners: Edge.Corner.Style) {
        self.init(topLeadingCorner: uniformLeadingCorners, topTrailingCorner: uniformTrailingCorners, bottomLeadingCorner: uniformLeadingCorners, bottomTrailingCorner: uniformTrailingCorners)
        pairs = [(.topLeading, .bottomLeading), (.topTrailing, .bottomTrailing)]
    }
    nonisolated public func corners(in size: CGSize?) -> Corners? { corners }
    nonisolated public func path(in rect: CGRect) -> Path {
        var radii: [Edge.Corner: CGFloat] = [:]
        for corner in Edge.Corner.allCases {
            let style = corners[corner]
            radii[corner] = style.isConcentric ? max(ContainerArea.current?.radius(corner, for: rect) ?? 0, style.radius) : style.radius
        }
        if isUniform, let largest = radii.values.max() { for corner in Edge.Corner.allCases { radii[corner] = largest } }
        for (a, b) in pairs { let larger = max(radii[a]!, radii[b]!); (radii[a], radii[b]) = (larger, larger) }
        let limit = min(rect.width, rect.height) / 2
        func radius(_ corner: Edge.Corner) -> CGFloat { max(min(radii[corner]!, limit), 0) }
        return UnevenRoundedRectangle(topLeadingRadius: radius(.topLeading), bottomLeadingRadius: radius(.bottomLeading), bottomTrailingRadius: radius(.bottomTrailing), topTrailingRadius: radius(.topTrailing)).path(in: rect)
    }
    nonisolated public func inset(by amount: CGFloat) -> _InsetShape<ConcentricRectangle> { .init(base: self, amount: amount) }
}
extension Shape where Self == ConcentricRectangle {
    public static func rect(corners: Edge.Corner.Style, isUniform: Bool = false) -> Self { .init(corners: corners, isUniform: isUniform) }
    public static func rect(topLeadingCorner: Edge.Corner.Style, topTrailingCorner: Edge.Corner.Style = .concentric, bottomLeadingCorner: Edge.Corner.Style = .concentric, bottomTrailingCorner: Edge.Corner.Style = .concentric) -> Self {
        .init(topLeadingCorner: topLeadingCorner, topTrailingCorner: topTrailingCorner, bottomLeadingCorner: bottomLeadingCorner, bottomTrailingCorner: bottomTrailingCorner)
    }
    public static func rect(uniformTopCorners: Edge.Corner.Style, bottomLeadingCorner: Edge.Corner.Style = .concentric, bottomTrailingCorner: Edge.Corner.Style = .concentric) -> Self { .init(uniformTopCorners: uniformTopCorners, bottomLeadingCorner: bottomLeadingCorner, bottomTrailingCorner: bottomTrailingCorner) }
    public static func rect(uniformBottomCorners: Edge.Corner.Style, topLeadingCorner: Edge.Corner.Style = .concentric, topTrailingCorner: Edge.Corner.Style = .concentric) -> Self { .init(uniformBottomCorners: uniformBottomCorners, topLeadingCorner: topLeadingCorner, topTrailingCorner: topTrailingCorner) }
    public static func rect(uniformTopCorners: Edge.Corner.Style, uniformBottomCorners: Edge.Corner.Style) -> Self { .init(uniformTopCorners: uniformTopCorners, uniformBottomCorners: uniformBottomCorners) }
    public static func rect(uniformLeadingCorners: Edge.Corner.Style, topTrailingCorner: Edge.Corner.Style = .concentric, bottomTrailingCorner: Edge.Corner.Style = .concentric) -> Self { .init(uniformLeadingCorners: uniformLeadingCorners, topTrailingCorner: topTrailingCorner, bottomTrailingCorner: bottomTrailingCorner) }
    public static func rect(uniformTrailingCorners: Edge.Corner.Style, topLeadingCorner: Edge.Corner.Style = .concentric, bottomLeadingCorner: Edge.Corner.Style = .concentric) -> Self { .init(uniformTrailingCorners: uniformTrailingCorners, topLeadingCorner: topLeadingCorner, bottomLeadingCorner: bottomLeadingCorner) }
    public static func rect(uniformLeadingCorners: Edge.Corner.Style, uniformTrailingCorners: Edge.Corner.Style) -> Self { .init(uniformLeadingCorners: uniformLeadingCorners, uniformTrailingCorners: uniformTrailingCorners) }
}
