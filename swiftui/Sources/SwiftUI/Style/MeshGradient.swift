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
            func linear(_ x: Float) -> Float { x <= 0.04045 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4) }
            let r = linear(rgb.x), g = linear(rgb.y), b = linear(rgb.z)
            let l = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b), m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b), s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
            rgb = SIMD3(0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s, 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s, 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)
        }
        v = SIMD4(rgb * c.opacity, c.opacity)
    }
    func resolved(_ space: Gradient.ColorSpace) -> Color.Resolved {
        let alpha = min(max(v.w, 0), 1)
        guard alpha > 0 else { return Color.Resolved(red: 0, green: 0, blue: 0, opacity: 0) }
        var rgb = SIMD3(v.x, v.y, v.z) / v.w
        if space.isPerceptual {
            func cube(_ x: Float) -> Float { x * x * x }
            func encode(_ x: Float) -> Float { x <= 0.0031308 ? x * 12.92 : 1.055 * pow(x, 1 / 2.4) - 0.055 }
            let l = cube(rgb.x + 0.3963377774 * rgb.y + 0.2158037573 * rgb.z), m = cube(rgb.x - 0.1055613458 * rgb.y - 0.0638541728 * rgb.z), s = cube(rgb.x - 0.0894841775 * rgb.y - 1.2914855480 * rgb.z)
            rgb = SIMD3(encode(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s), encode(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s), encode(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s))
        }
        rgb.clamp(lowerBound: .zero, upperBound: .one)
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
        /// The mesh as an image of 8-bit RGBA, with the opacity multiplied in.
        public func pixels(width w: Int, height h: Int) -> [UInt8] {
            // Blended colors are kept until the end, since neighbouring triangles share them.
            let back = ColorVector(background, space).v, values = colors.map { ColorVector($0, space).v }
            var canvas = [SIMD4<Float>](repeating: back, count: w * h)
            let size = SIMD2(Float(w), Float(h)), steps = 12, n = steps + 1
            func hermite(_ t: Float) -> SIMD4<Float> { let a = t * t, b = a * t; return SIMD4(2 * b - 3 * a + 1, 3 * a - 2 * b, b - 2 * a + t, b - a) }
            let weights = (0...steps).map { hermite(Float($0) / Float(steps)) }
            /// How a color changes along one direction of the grid.
            func slope(_ i: Int, _ step: Int, _ place: Int, _ count: Int) -> SIMD4<Float> {
                let before = place > 0 ? i - step : i, after = place + 1 < count ? i + step : i
                return (values[after] - values[before]) / (before != i && after != i ? 2 : 1)
            }
            var spots = [SIMD2<Float>](repeating: .zero, count: n * n), shades = [SIMD4<Float>](repeating: .zero, count: n * n)
            for y in 0..<height - 1 {
                for x in 0..<width - 1 {
                    let ids = [y * width + x, y * width + x + 1, (y + 1) * width + x, (y + 1) * width + x + 1], c = ids.map { points[$0] }, k = ids.map { values[$0] }
                    let across = [(c[0].trailingControlPoint - c[0].position) * 3, (c[1].position - c[1].leadingControlPoint) * 3, (c[2].trailingControlPoint - c[2].position) * 3, (c[3].position - c[3].leadingControlPoint) * 3]
                    let down = [(c[0].bottomControlPoint - c[0].position) * 3, (c[1].bottomControlPoint - c[1].position) * 3, (c[2].position - c[2].topControlPoint) * 3, (c[3].position - c[3].topControlPoint) * 3]
                    let kx = (0..<4).map { slope(ids[$0], 1, x + $0 % 2, width) }, ky = (0..<4).map { slope(ids[$0], width, y + $0 / 2, height) }
                    for j in 0...steps {
                        for i in 0...steps {
                            let u = weights[i], v = weights[j], at = j * n + i
                            var spot = SIMD2<Float>.zero, shade = SIMD4<Float>.zero
                            for corner in 0..<4 {
                                let a = corner % 2, b = corner / 2, flat = u[a] * v[b]
                                spot += c[corner].position * flat + across[corner] * (u[a + 2] * v[b]) + down[corner] * (u[a] * v[b + 2])
                                if smoothsColors {
                                    shade += k[corner] * flat + kx[corner] * (u[a + 2] * v[b]) + ky[corner] * (u[a] * v[b + 2])
                                } else {
                                    let s = Float(i) / Float(steps), t = Float(j) / Float(steps)
                                    shade += k[corner] * ((a == 0 ? 1 - s : s) * (b == 0 ? 1 - t : t))
                                }
                            }
                            spots[at] = spot * size
                            shades[at] = shade
                        }
                    }
                    for j in 0..<steps {
                        for i in 0..<steps {
                            let a = j * n + i
                            triangle((a, a + 1, a + n), spots, shades, &canvas, w, h)
                            triangle((a + 1, a + n + 1, a + n), spots, shades, &canvas, w, h)
                        }
                    }
                }
            }
            var result = [UInt8](repeating: 0, count: w * h * 4)
            for (i, value) in canvas.enumerated() {
                let c = ColorVector(value).resolved(space)
                result[i * 4] = UInt8(c.red * c.opacity * 255 + 0.5)
                result[i * 4 + 1] = UInt8(c.green * c.opacity * 255 + 0.5)
                result[i * 4 + 2] = UInt8(c.blue * c.opacity * 255 + 0.5)
                result[i * 4 + 3] = UInt8(c.opacity * 255 + 0.5)
            }
            return result
        }
        private func triangle(_ ids: (Int, Int, Int), _ spots: [SIMD2<Float>], _ shades: [SIMD4<Float>], _ canvas: inout [SIMD4<Float>], _ w: Int, _ h: Int) {
            let a = spots[ids.0], b = spots[ids.1], c = spots[ids.2], ab = b - a, ac = c - a, area = ab.x * ac.y - ab.y * ac.x
            guard abs(area) > 1e-6, area.isFinite else { return }
            let low = pointwiseMin(a, pointwiseMin(b, c)), high = pointwiseMax(a, pointwiseMax(b, c)), edge = SIMD2(Float(w), Float(h))
            guard high.x > 0, high.y > 0, low.x < edge.x, low.y < edge.y else { return }
            let x0 = Int(max(low.x, 0)), x1 = Int(min(high.x, edge.x - 1)), y0 = Int(max(low.y, 0)), y1 = Int(min(high.y, edge.y - 1))
            // A hair wider than the triangle, so that no pixel falls between two.
            let slack: Float = -1e-4
            for y in y0...max(y0, y1) {
                for x in x0...max(x0, x1) {
                    let p = SIMD2(Float(x) + 0.5, Float(y) + 0.5) - a
                    let s = (p.x * ac.y - p.y * ac.x) / area, t = (ab.x * p.y - ab.y * p.x) / area
                    if s >= slack, t >= slack, s + t <= 1 - slack { canvas[y * w + x] = shades[ids.0] * (1 - s - t) + shades[ids.1] * s + shades[ids.2] * t }
                }
            }
        }
    }
}
