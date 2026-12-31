import Foundation

extension Gradient {
    /// Where colors are blended: in the gamma-encoded components, or in Oklab, whose steps look even.
    public struct ColorSpace: Hashable, Sendable {
        let isPerceptual: Bool
        public static let device = ColorSpace(isPerceptual: false), perceptual = ColorSpace(isPerceptual: true)
    }
    public func colorSpace(_ space: ColorSpace) -> AnyGradient { var copy = self; copy.space = space; return AnyGradient(copy) }
}
extension Color {
    public func mix(with other: Color, by fraction: Double, in space: Gradient.ColorSpace = .perceptual) -> Color { Color(.mix(self, other, min(max(fraction, 0), 1), space)) }
}

/// A color as four numbers that can be blended, with the opacity multiplied in.
struct ColorVector {
    var v: SIMD4<Float>
    init(_ v: SIMD4<Float>) { self.v = v }
    init(_ c: Color.Resolved, _ space: Gradient.ColorSpace) {
        var rgb = SIMD3(c.red, c.green, c.blue)
        if space.isPerceptual {
            func linear(_ x: Float) -> Float { let a = abs(x), y = a <= 0.04045 ? a / 12.92 : pow((a + 0.055) / 1.055, 2.4); return x < 0 ? -y : y }
            let r = linear(rgb.x), g = linear(rgb.y), b = linear(rgb.z)
            let l = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b), m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b), s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
            rgb = SIMD3(0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s, 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s, 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)
        }
        v = SIMD4(rgb * c.opacity, c.opacity)
    }
    /// Colors outside sRGB, such as those of Display P3, stay so if `isClamped` is false.
    func resolved(_ space: Gradient.ColorSpace, isClamped: Bool = true) -> Color.Resolved {
        let alpha = min(max(v.w, 0), 1)
        guard alpha > 0 else { return Color.Resolved(red: 0, green: 0, blue: 0, opacity: 0) }
        var rgb = SIMD3(v.x, v.y, v.z) / v.w
        if space.isPerceptual {
            func cube(_ x: Float) -> Float { x * x * x }
            func encode(_ x: Float) -> Float { let a = abs(x), y = a <= 0.0031308 ? a * 12.92 : 1.055 * pow(a, 1 / 2.4) - 0.055; return x < 0 ? -y : y }
            let l = cube(rgb.x + 0.3963377774 * rgb.y + 0.2158037573 * rgb.z), m = cube(rgb.x - 0.1055613458 * rgb.y - 0.0638541728 * rgb.z), s = cube(rgb.x - 0.0894841775 * rgb.y - 1.2914855480 * rgb.z)
            rgb = SIMD3(encode(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s), encode(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s), encode(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s))
        }
        if isClamped { rgb.clamp(lowerBound: .zero, upperBound: .one) }
        return Color.Resolved(red: rgb.x, green: rgb.y, blue: rgb.z, opacity: alpha)
    }
    static func mix(_ a: Color.Resolved, _ b: Color.Resolved, _ t: Float, _ space: Gradient.ColorSpace) -> Color.Resolved {
        let a = ColorVector(a, space).v, b = ColorVector(b, space).v
        return ColorVector(a + (b - a) * t).resolved(space)
    }
}

/// Colors at the crossings of a grid whose lines can bend.
public struct MeshGradient: PaintableStyle, View, PrimitiveView {
    public typealias Body = Never
    /// A crossing, with the points that its four lines leave it towards.
    public struct BezierPoint: Hashable, Sendable {
        public var position: SIMD2<Float>, leadingControlPoint: SIMD2<Float>, topControlPoint: SIMD2<Float>, trailingControlPoint: SIMD2<Float>, bottomControlPoint: SIMD2<Float>
        public init(position: SIMD2<Float>, leadingControlPoint: SIMD2<Float>, topControlPoint: SIMD2<Float>, trailingControlPoint: SIMD2<Float>, bottomControlPoint: SIMD2<Float>) {
            (self.position, self.leadingControlPoint, self.topControlPoint, self.trailingControlPoint, self.bottomControlPoint) = (position, leadingControlPoint, topControlPoint, trailingControlPoint, bottomControlPoint)
        }
    }
    public enum Locations: Hashable, Sendable { case points([SIMD2<Float>]), bezierPoints([BezierPoint]) }
    public enum Colors: Hashable, Sendable { case colors([Color]), resolvedColors([Color.Resolved]) }
    public var width: Int, height: Int, locations: Locations, colors: Colors, background: Color, smoothsColors: Bool, colorSpace: Gradient.ColorSpace

    nonisolated public init(width: Int, height: Int, locations: Locations, colors: Colors, background: Color = .clear, smoothsColors: Bool = true, colorSpace: Gradient.ColorSpace = .device) {
        (self.width, self.height, self.locations, self.colors, self.background, self.smoothsColors, self.colorSpace) = (width, height, locations, colors, background, smoothsColors, colorSpace)
    }
    nonisolated public init(width: Int, height: Int, points: [SIMD2<Float>], colors: [Color], background: Color = .clear, smoothsColors: Bool = true, colorSpace: Gradient.ColorSpace = .device) {
        self.init(width: width, height: height, locations: .points(points), colors: .colors(colors), background: background, smoothsColors: smoothsColors, colorSpace: colorSpace)
    }
    nonisolated public init(width: Int, height: Int, points: [SIMD2<Float>], resolvedColors: [Color.Resolved], background: Color = .clear, smoothsColors: Bool = true, colorSpace: Gradient.ColorSpace = .device) {
        self.init(width: width, height: height, locations: .points(points), colors: .resolvedColors(resolvedColors), background: background, smoothsColors: smoothsColors, colorSpace: colorSpace)
    }
    nonisolated public init(width: Int, height: Int, bezierPoints: [BezierPoint], colors: [Color], background: Color = .clear, smoothsColors: Bool = true, colorSpace: Gradient.ColorSpace = .device) {
        self.init(width: width, height: height, locations: .bezierPoints(bezierPoints), colors: .colors(colors), background: background, smoothsColors: smoothsColors, colorSpace: colorSpace)
    }
    nonisolated public init(width: Int, height: Int, bezierPoints: [BezierPoint], resolvedColors: [Color.Resolved], background: Color = .clear, smoothsColors: Bool = true, colorSpace: Gradient.ColorSpace = .device) {
        self.init(width: width, height: height, locations: .bezierPoints(bezierPoints), colors: .resolvedColors(resolvedColors), background: background, smoothsColors: smoothsColors, colorSpace: colorSpace)
    }
    func makeNode(_ context: NodeContext) -> Node { makeFillNode(context) { $1 as! MeshGradient } }

    nonisolated func paint(in env: EnvironmentValues) -> Paint {
        let all: [Color.Resolved]
        switch colors { case .colors(let c): all = c.map { $0.resolve(in: env) }; case .resolvedColors(let c): all = c }
        let background = background.resolve(in: env), count = width * height
        let corners: [BezierPoint]
        switch locations {
        case .bezierPoints(let points): corners = points
        case .points(let points):
            guard points.count == count else { return .color(background) }
            // Lines run smoothly through the points: each leaves in the direction from the one before to the one after.
            corners = points.indices.map { i in
                let x = i % width, y = i / width, p = points[i]
                let along = (points[x + 1 < width ? i + 1 : i] - points[x > 0 ? i - 1 : i]) / (x > 0 && x + 1 < width ? 6 : 3)
                let down = (points[y + 1 < height ? i + width : i] - points[y > 0 ? i - width : i]) / (y > 0 && y + 1 < height ? 6 : 3)
                return BezierPoint(position: p, leadingControlPoint: p - along, topControlPoint: p - down, trailingControlPoint: p + along, bottomControlPoint: p + down)
            }
        }
        guard width > 1, height > 1, corners.count == count, all.count == count else { return .color(background) }
        return .mesh(Paint.Mesh(width: width, height: height, points: corners, colors: all, background: background, smoothsColors: smoothsColors, space: colorSpace))
    }
}

extension Paint {
    @_spi(Host) public struct Mesh: Hashable, Sendable {
        var width: Int, height: Int, points: [MeshGradient.BezierPoint], colors: [Color.Resolved], background: Color.Resolved, smoothsColors: Bool, space: Gradient.ColorSpace

        public var firstColor: Color.Resolved { colors[0] }
        /// Whether the outer points lie on or beyond the edges, so that no background shows.
        public var fillsItsView: Bool {
            points.indices.allSatisfy { i in
                let x = i % width, y = i / width, p = points[i].position
                return (x > 0 || p.x <= 0) && (x < width - 1 || p.x >= 1) && (y > 0 || p.y <= 0) && (y < height - 1 || p.y >= 1)
            }
        }
        /// Gives the crossings (ten numbers each), the blended colors and the background (four each), as the engine takes them.
        public func numbers<R>(_ body: (_ columns: Int32, _ rows: Int32, _ points: [Float], _ colors: [Float], _ background: [Float], _ smooth: Bool, _ perceptual: Bool) -> R) -> R {
            func four(_ c: Color.Resolved) -> [Float] { let v = ColorVector(c, space).v; return [v.x, v.y, v.z, v.w] }
            let places = points.flatMap { p in [p.position, p.leadingControlPoint, p.topControlPoint, p.trailingControlPoint, p.bottomControlPoint].flatMap { [$0.x, $0.y] } }
            return body(Int32(width), Int32(height), places, colors.flatMap(four), four(background), smoothsColors, space.isPerceptual)
        }
    }
}
