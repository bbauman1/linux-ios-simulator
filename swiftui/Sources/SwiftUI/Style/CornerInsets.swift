import Foundation

// What the corners of a container take away, and styles that are laid over a place of their own.

/// How much of each corner of a container is covered, by its rounding or by parts of the system.
public struct RectangleCornerInsets: Equatable, Sendable {
    public var topLeading = CGSize.zero, topTrailing = CGSize.zero, bottomLeading = CGSize.zero, bottomTrailing = CGSize.zero
    public init() {}
    public init(topLeading: CGSize, topTrailing: CGSize, bottomLeading: CGSize, bottomTrailing: CGSize) {
        (self.topLeading, self.topTrailing, self.bottomLeading, self.bottomTrailing) = (topLeading, topTrailing, bottomLeading, bottomTrailing)
    }
}
extension EdgeInsets {
    /// Adds the larger of the two corners at each of the edges.
    public func inset(by corners: RectangleCornerInsets, edges: Edge.Set = .all) -> EdgeInsets {
        var all = self
        if edges.contains(.top) { all.top += max(corners.topLeading.height, corners.topTrailing.height) }
        if edges.contains(.bottom) { all.bottom += max(corners.bottomLeading.height, corners.bottomTrailing.height) }
        if edges.contains(.leading) { all.leading += max(corners.topLeading.width, corners.bottomLeading.width) }
        if edges.contains(.trailing) { all.trailing += max(corners.topTrailing.width, corners.bottomTrailing.width) }
        return all
    }
}

extension GeometryProxy {
    /// How far the view's content has to move in from each corner to stay clear of the container's round ones. The part of the radius
    /// that counts is an estimate: the square inside the corner touches its arc in the middle.
    public var containerCornerInsets: RectangleCornerInsets {
        guard let radii = concentricCornerRadii else { return RectangleCornerInsets() }
        func inset(_ radius: CGFloat) -> CGSize { let side = radius * (1 - CGFloat(0.5).squareRoot()); return CGSize(width: side, height: side) }
        return RectangleCornerInsets(topLeading: inset(radii.topLeading), topTrailing: inset(radii.topTrailing), bottomLeading: inset(radii.bottomLeading), bottomTrailing: inset(radii.bottomTrailing))
    }
    /// The margins that the system uses in a container. Edges that aren't asked for are zero.
    public func contentMargins(for guide: ContentMarginGuide, edges: Edge.Set = .all) -> EdgeInsets { guide.insets(edges) }
}
/// Margins of the system, to line up an app's own content with its lists and titles.
public struct ContentMarginGuide: Hashable, Sendable {
    let margin: CGFloat
    /// The margin of a page on a phone. It is an estimate for the upper and lower edge.
    public static var container: ContentMarginGuide { .init(margin: 16) }
    func insets(_ edges: Edge.Set) -> EdgeInsets {
        EdgeInsets(top: edges.contains(.top) ? margin : 0, leading: edges.contains(.leading) ? margin : 0, bottom: edges.contains(.bottom) ? margin : 0, trailing: edges.contains(.trailing) ? margin : 0)
    }
}
private struct CornerOffset: ViewModifier {
    let edges: Edge.Set, sizeToFit: Bool
    @State private var insets = EdgeInsets()
    func body(content: Content) -> some View {
        ZStack { if sizeToFit { content.padding(insets) } else { content.offset(x: insets.leading - insets.trailing, y: insets.top - insets.bottom) } }
            .onGeometryChange(for: EdgeInsets.self) { [edges] in EdgeInsets().inset(by: $0.containerCornerInsets, edges: edges) } action: { insets = $0 }
    }
}
extension View {
    /// Moves the view away from the container's round corners at these edges, or makes it smaller by as much.
    nonisolated public func containerCornerOffset(_ edges: Edge.Set, sizeToFit: Bool = false) -> some View { modifier(CornerOffset(edges: edges, sizeToFit: sizeToFit)) }
    /// Room at the edges as wide as the system's margins.
    nonisolated public func contentMargins(for guide: ContentMarginGuide, edges: Edge.Set = .all, alignment: Alignment? = nil) -> some View {
        frame(maxWidth: alignment == nil ? nil : .infinity, maxHeight: alignment == nil ? nil : .infinity, alignment: alignment ?? .center).padding(guide.insets(edges))
    }
}

@MainActor protocol PlacedStyle { nonisolated func place(_ paint: Paint, in bounds: CGRect) -> Paint }
/// A style whose unit points lie in a rectangle of the shape's own coordinates, instead of in the shape's frame.
public struct _RectShapeStyle<Base: ShapeStyle>: PaintableStyle, PlacedStyle {
    let base: Base, rect: CGRect
    func paint(in env: EnvironmentValues) -> Paint { AnyShapeStyle(base).paint(in: env) }
    func effects(in env: EnvironmentValues) -> StyleEffects { AnyShapeStyle(base).effects(in: env) }
    nonisolated func place(_ paint: Paint, in bounds: CGRect) -> Paint {
        guard bounds.width > 0, bounds.height > 0 else { return paint }
        func moved(_ p: UnitPoint) -> UnitPoint { UnitPoint(x: (rect.minX + p.x * rect.width) / bounds.width, y: (rect.minY + p.y * rect.height) / bounds.height) }
        func scaled(_ s: CGSize) -> CGSize { CGSize(width: s.width * rect.width / bounds.width, height: s.height * rect.height / bounds.height) }
        switch paint {
        case .linear(let stops, let a, let b): return .linear(stops, moved(a), moved(b))
        case .radial(let stops, let center, let start, let end): return .radial(stops, center: moved(center), startRadius: start, endRadius: end)
        case .elliptical(let stops, let center, let start, let end): return .elliptical(stops, center: moved(center), start: scaled(start), end: scaled(end))
        case .angular(let stops, let center, let start, let end): return .angular(stops, center: moved(center), start: start, end: end)
        default: return paint
        }
    }
}
extension ShapeStyle {
    public func `in`(_ rect: CGRect) -> some ShapeStyle { _RectShapeStyle(base: self, rect: rect) }
}
extension AnyGradient {
    /// The space that the colors in between are mixed in.
    public func colorSpace(_ space: Gradient.ColorSpace) -> AnyGradient { var new = gradient; new.space = space; return AnyGradient(new) }
}
extension ShapeStyle where Self == AngularGradient {
    public static func conicGradient(_ gradient: AnyGradient, center: UnitPoint = .center, angle: Angle = .zero) -> AngularGradient { AngularGradient(gradient: gradient.gradient, center: center, angle: angle) }
}

extension Color {
    /// What a person would call the color, for descriptions that are read aloud.
    func spokenName(in env: EnvironmentValues) -> String {
        let c = resolve(in: env), r = Double(c.red), g = Double(c.green), b = Double(c.blue), most = max(r, g, b), least = min(r, g, b), range = most - least
        if c.opacity == 0 { return "clear" }
        let light = (most + least) / 2, saturation = range == 0 ? 0 : range / (1 - abs(2 * light - 1))
        if light < 0.06 { return "black" }
        if light > 0.96 { return "white" }
        if saturation < 0.1 { return light < 0.35 ? "dark gray" : light > 0.7 ? "light gray" : "gray" }
        let turn = most == r ? (g - b) / range : most == g ? 2 + (b - r) / range : 4 + (r - g) / range, hue = (turn < 0 ? turn + 6 : turn) * 60
        let names: [(Double, String)] = [(14, "red"), (42, "orange"), (68, "yellow"), (160, "green"), (195, "cyan"), (250, "blue"), (290, "purple"), (345, "pink"), (361, "red")]
        let name = names.first { hue < $0.0 }!.1
        if name == "orange", light < 0.45 || saturation < 0.5 { return "brown" }
        return light < 0.3 ? "dark \(name)" : light > 0.8 ? "light \(name)" : name
    }
}
