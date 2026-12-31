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
