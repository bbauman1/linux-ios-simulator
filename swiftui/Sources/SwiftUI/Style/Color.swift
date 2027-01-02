import Foundation

public struct Color: Hashable, Sendable {
    public enum RGBColorSpace: Hashable, Sendable { case sRGB, sRGBLinear, displayP3 }
    /// Gamma-encoded sRGB components, 0...1.
    public struct Resolved: Hashable, Codable, Sendable {
        public var red: Float, green: Float, blue: Float, opacity: Float
        /// Whether this is a color of the system as it is, such as `.red`. In the iOS 27 look those change with what is behind the
        /// glass they lie on. An app's own colors, tints, gradients, and colors with another opacity don't. Measured on iOS 27.2
        /// with page `solid` of test app 14. It doesn't count when colors are compared.
        @_spi(Host) public var followsGlass = false
        /// Whether this is the style `.secondary`, which on glass is as much darker or lighter than what is behind, whatever color that has.
        /// Measured on page `sheet-colors`.
        @_spi(Host) public var isGlassLabel = false
        /// What a shape in a gray of the system takes away from the light of the glass below, or adds to it in dark mode,
        /// whatever color that has. From 0 to 1, with the opacity in it. Zero for all other colors.
        @_spi(Host) public var vibrancy: Float = 0
        /// On a material, where it depends on the color below, `vibrancy` is only the opacity, and this is the gray: 1 for `.primary` and up
        /// to 5. Text and symbols go by it too.
        @_spi(Host) public var materialGray: Int8 = 0
        /// 0 on ultra-thin material, 1 on thin, and 2 on all thicker ones
        @_spi(Host) public var materialThickness: Int8 = 2
        public static func == (a: Self, b: Self) -> Bool { a.red == b.red && a.green == b.green && a.blue == b.blue && a.opacity == b.opacity }
        public func hash(into hasher: inout Hasher) { hasher.combine(red); hasher.combine(green); hasher.combine(blue); hasher.combine(opacity) }
        public init(red: Float, green: Float, blue: Float, opacity: Float = 1) { (self.red, self.green, self.blue, self.opacity) = (red, green, blue, opacity) }
        public init(colorSpace: RGBColorSpace = .sRGB, red: Float, green: Float, blue: Float, opacity: Float = 1) {
            guard case .fixed(let made) = Color(colorSpace, red: Double(red), green: Double(green), blue: Double(blue), opacity: Double(opacity)).provider else { self.init(red: red, green: green, blue: blue, opacity: opacity); return }
            self = made
        }
    }
    indirect enum Provider: Hashable, Sendable {
        case fixed(Resolved)
        case adaptive(light: Resolved, dark: Resolved)
        /// The color up to iOS 18, and since iOS 26.
        case versioned(Color, Color)
        /// One of the system's colors, which can change on glass.
        case system(Color)
        /// The same color, but it never changes on glass.
        case steady(Color)
        case accent
        case hierarchical(Int)
        case opacity(Color, Double)
        case named(String)
        /// A background, which is lighter in dark sheets.
        case surface(light: Resolved, dark: Resolved, elevated: Resolved)
        case mix(Color, Color, Double, Gradient.ColorSpace)
        /// A place in the color's own gradient, from 0 to 1.
        case gradientPart(Color, at: Double)
        /// Light multiplied by a power of two.
        case exposed(Color, stops: Double)
        /// How much brighter than white the color may get. Only `resolveHDR` tells it.
        case headroom(Color, Double?)
    }
    let provider: Provider
    init(_ provider: Provider) { self.provider = provider }

    public init(_ colorSpace: RGBColorSpace = .sRGB, red: Double, green: Double, blue: Double, opacity: Double = 1) {
        func encode(_ v: Double) -> Float { let a = abs(v), e = a <= 0.0031308 ? a * 12.92 : 1.055 * pow(a, 1 / 2.4) - 0.055; return Float(v < 0 ? -e : e) }
        func linear(_ v: Double) -> Double { let a = abs(v), l = a <= 0.04045 ? a / 12.92 : pow((a + 0.055) / 1.055, 2.4); return v < 0 ? -l : l }
        let alpha = Float(opacity)
        switch colorSpace {
        case .sRGB: provider = .fixed(Resolved(red: Float(red), green: Float(green), blue: Float(blue), opacity: alpha))
        case .sRGBLinear: provider = .fixed(Resolved(red: encode(red), green: encode(green), blue: encode(blue), opacity: alpha))
        case .displayP3:
            // Its strongest colors lie outside sRGB, so parts can be under 0 or over 1. The screen shows the nearest sRGB color.
            let (r, g, b) = (linear(red), linear(green), linear(blue))
            provider = .fixed(Resolved(red: encode(1.2249401 * r - 0.2249404 * g), green: encode(-0.0420569 * r + 1.0420571 * g), blue: encode(-0.0196376 * r - 0.0786361 * g + 1.0982735 * b), opacity: alpha))
        }
    }
    public init(_ colorSpace: RGBColorSpace = .sRGB, white: Double, opacity: Double = 1) {
        self.init(colorSpace, red: white, green: white, blue: white, opacity: opacity)
    }
    public init(hue: Double, saturation: Double, brightness: Double, opacity: Double = 1) {
        let h = (hue - floor(hue)) * 6, c = brightness * saturation
        let x = c * (1 - abs(h.truncatingRemainder(dividingBy: 2) - 1)), m = brightness - c
        let (r, g, b) = [(c, x, 0), (x, c, 0), (0, c, x), (0, x, c), (x, 0, c), (c, 0, x)][min(Int(h), 5)]
        self.init(red: r + m, green: g + m, blue: b + m, opacity: opacity)
    }
    /// A color from the asset catalog. The host looks the name up.
    public init(_ name: String, bundle: Bundle? = nil) { provider = .named(BundledName.join(name, bundle)) }
    /// Finds a color of the app's asset catalog, by name and whether the appearance is dark. The host sets this.
    @_spi(Host) nonisolated(unsafe) public static var lookUp: (String, Bool) -> Resolved? = { _, _ in nil }
    /// What to look up for the accent color of the app's asset catalog, whatever the app calls it.
    @_spi(Host) public static let accentName = "<accent>"
    public init(_ resolved: Resolved) { provider = .fixed(resolved) }

    static func adaptive(_ light: UInt32, _ dark: UInt32, _ lightAlpha: Float = 1, _ darkAlpha: Float = 1) -> Color {
        func rgb(_ v: UInt32, _ a: Float) -> Resolved {
            Resolved(red: Float(v >> 16 & 255) / 255, green: Float(v >> 8 & 255) / 255, blue: Float(v & 255) / 255, opacity: a)
        }
        return Color(.adaptive(light: rgb(light, lightAlpha), dark: rgb(dark, darkAlpha)))
    }
    // System colors as published in the Human Interface Guidelines: iOS 18 light and dark, then iOS 26 light and dark.
    public static let red = system(0xFF3B30, 0xFF453A, 0xFF383C, 0xFF4245)
    public static let orange = system(0xFF9500, 0xFF9F0A, 0xFF8D28, 0xFF9230)
    public static let yellow = system(0xFFCC00, 0xFFD60A, 0xFFCC00, 0xFFD600)
    public static let green = system(0x34C759, 0x30D158, 0x34C759, 0x30D158)
    public static let mint = system(0x00C7BE, 0x63E6E2, 0x00C8B3, 0x00DAC3)
    public static let teal = system(0x30B0C7, 0x40CBE0, 0x00C3D0, 0x00D2E0)
    public static let cyan = system(0x32ADE6, 0x64D2FF, 0x00C0E8, 0x3CD3FE)
    public static let blue = system(0x007AFF, 0x0A84FF, 0x0088FF, 0x0091FF)
    public static let indigo = system(0x5856D6, 0x5E5CE6, 0x6155F5, 0x6D7CFF)
    public static let purple = system(0xAF52DE, 0xBF5AF2, 0xCB30E0, 0xDB34F2)
    public static let pink = system(0xFF2D55, 0xFF375F, 0xFF2D55, 0xFF375F)
    public static let brown = system(0xA2845E, 0xAC8E68, 0xAC7F5E, 0xB78A66)
    private static func system(_ light: UInt32, _ dark: UInt32, _ newLight: UInt32, _ newDark: UInt32) -> Color {
        Color(.system(Color(.versioned(adaptive(light, dark), adaptive(newLight, newDark)))))
    }
    public static let gray = Color(.system(adaptive(0x8E8E93, 0x8E8E93)))
    var steady: Color { Color(.steady(self)) }
    public static let white = Color(white: 1), black = Color(white: 0), clear = Color(white: 0, opacity: 0)
    public static let primary = adaptive(0x000000, 0xFFFFFF)
    static let selectedRow = adaptive(0xD1D1D6, 0x3A3A3C)
    public static let secondary = adaptive(0x3C3C43, 0xEBEBF5, 0.6, 0.6)
    public static let accentColor = Color(.accent)
    static let tertiary = adaptive(0x3C3C43, 0xEBEBF5, 0.3, 0.3), quaternary = adaptive(0x3C3C43, 0xEBEBF5, 0.18, 0.16)
    /// An estimate.
    static let quinary = adaptive(0x3C3C43, 0xEBEBF5, 0.087, 0.08)
    static let separator = Color(.versioned(adaptive(0x3C3C43, 0x545458, 0.29, 0.6), adaptive(0x3C3C43, 0x545458, 0.12, 0.5)))
    static let systemBackground = surface(0xFFFFFF, 0x000000, 0x1C1C1E)
    static let groupedBackground = surface(0xF2F2F7, 0x000000, 0x1C1C1E), groupedCell = surface(0xFFFFFF, 0x1C1C1E, 0x2C2C2E)
    fileprivate static func surface(_ light: UInt32, _ dark: UInt32, _ elevated: UInt32) -> Color {
        guard case .adaptive(let l, let d) = adaptive(light, dark).provider, case .adaptive(_, let e) = adaptive(light, elevated).provider else { fatalError() }
        return Color(.surface(light: l, dark: d, elevated: e))
    }
    static let quaternaryFill = adaptive(0x747480, 0x767680, 0.08, 0.18), fill = adaptive(0x787880, 0x787880, 0.2, 0.36), secondaryFill = adaptive(0x787880, 0x787880, 0.16, 0.32), tertiaryFill = adaptive(0x767680, 0x767680, 0.12, 0.24)
    /// The thin line between the halves of a control.
    static let controlDivider = adaptive(0x3C3C43, 0x545458, 0.135, 0.6)
    static let placeholder = adaptive(0x3C3C43, 0xEBEBF5, 0.3, 0.3)

    /// The UIKit colors that apps pass to `Color(_:)`. UIColor takes over once UIKit is linked.
    public struct SystemColor: Sendable {
        let color: Color
        public static let label = Self(color: .primary), secondaryLabel = Self(color: .secondary), tertiaryLabel = Self(color: .tertiary), quaternaryLabel = Self(color: .quaternary)
        public static let systemBackground = Self(color: .systemBackground), secondarySystemBackground = Self(color: surface(0xF2F2F7, 0x1C1C1E, 0x2C2C2E)), tertiarySystemBackground = Self(color: surface(0xFFFFFF, 0x2C2C2E, 0x3A3A3C))
        public static let systemGroupedBackground = Self(color: .groupedBackground), secondarySystemGroupedBackground = Self(color: .groupedCell), tertiarySystemGroupedBackground = Self(color: surface(0xF2F2F7, 0x2C2C2E, 0x3A3A3C))
        public static let separator = Self(color: .separator), systemFill = Self(color: .fill), secondarySystemFill = Self(color: .secondaryFill), tertiarySystemFill = Self(color: .tertiaryFill), quaternarySystemFill = Self(color: .quaternaryFill)
        public static let opaqueSeparator = Self(color: adaptive(0xC6C6C8, 0x38383A)), placeholderText = Self(color: .placeholder), link = Self(color: adaptive(0x007AFF, 0x0984FF)), tintColor = Self(color: .accentColor)
        public static let darkText = Self(color: .black), lightText = Self(color: Color(white: 1, opacity: 0.6)), darkGray = Self(color: Color(white: 1.0 / 3)), lightGray = Self(color: Color(white: 2.0 / 3))
        public static let systemGray = Self(color: .gray), systemGray2 = Self(color: adaptive(0xAEAEB2, 0x636366)), systemGray3 = Self(color: adaptive(0xC7C7CC, 0x48484A))
        public static let systemGray4 = Self(color: adaptive(0xD1D1D6, 0x3A3A3C)), systemGray5 = Self(color: adaptive(0xE5E5EA, 0x2C2C2E)), systemGray6 = Self(color: adaptive(0xF2F2F7, 0x1C1C1E))
        public static let systemBlue = Self(color: .blue), systemRed = Self(color: .red), systemGreen = Self(color: .green), systemOrange = Self(color: .orange), systemYellow = Self(color: .yellow)
        public static let systemPink = Self(color: .pink), systemPurple = Self(color: .purple), systemIndigo = Self(color: .indigo), systemTeal = Self(color: .teal), systemMint = Self(color: .mint), systemCyan = Self(color: .cyan), systemBrown = Self(color: .brown)
    }
    /// A color with a value for light screens, one for dark ones, and one for what lies above a dark screen, such as a sheet.
    @_spi(Host) public init(light: Resolved, dark: Resolved, elevated: Resolved) { self.init(.surface(light: light, dark: dark, elevated: elevated)) }
    // For files without UIKit. The extra parameter ranks it below UIKit's `Color(UIColor)`, which ranks below the app's own colors.
    @_disfavoredOverload public init(_ color: SystemColor, _rank: Void = ()) { self = color.color }
    // For a color that is one already. `Color(.red)` has the two above to choose from.
    @_disfavoredOverload public init<S: ShapeStyle>(_ color: S, _rank: Void = (), _least: Void = ()) where S == Color { self = color }

    public func opacity(_ opacity: Double) -> Color { Color(.opacity(self, opacity)) }
    /// Measured on iOS 18.0 and 27.2 (test app 14, page gradients): light colors get darker towards the bottom, the others
    /// start lighter at the top. The color itself fills the other three tenths.
    public var gradient: AnyGradient {
        var gradient = Gradient(stops: [0, 0.3, 0.7, 1].map { .init(color: Color(.gradientPart(self, at: $0)), location: $0) })
        gradient.space = .device
        return AnyGradient(gradient)
    }

    public func resolve(in env: EnvironmentValues) -> Resolved {
        var color = plain(in: env)
        if let surface = env.surface, let thickness = surface.materialThickness, self == .secondary { (color.materialGray, color.materialThickness) = (2, thickness) }
        return color
    }
    private func plain(in env: EnvironmentValues) -> Resolved {
        switch provider {
        case .fixed(let color): return color
        case .adaptive(let light, let dark): return env.colorScheme == .dark ? dark : light
        case .versioned(let old, let new): return (env.usesGlass ? new : old).resolve(in: env)
        case .system(let base), .steady(let base):
            var color = base.resolve(in: env)
            if case .system = provider { color.followsGlass = env.usesGlass } else { color.followsGlass = false }
            return color
        case .surface(let light, let dark, let elevated): return env.colorScheme == .dark ? (env.isInSheet ? elevated : dark) : light
        case .accent:
            // `tint` leaves it alone, measured with test app 18.
            if let accent = env.accent { return accent.steady.resolve(in: env.withoutTint) }
            return Color.lookUp(Color.accentName, env.colorScheme == .dark) ?? Color.blue.steady.resolve(in: env)
        case .hierarchical(let level): return [Color.primary, .secondary, .tertiary, .quaternary, .quinary][min(level, 4)].resolve(in: env)
        case .opacity(let base, let opacity):
            var color = base.resolve(in: env)
            if opacity != 1 { (color.followsGlass, color.isGlassLabel, color.materialGray) = (false, false, 0) }
            color.opacity *= Float(opacity)
            return color
        case .named(let name): return Color.lookUp(name, env.colorScheme == .dark) ?? Color.gray.resolve(in: env)
        case .mix(let a, let b, let t, let space): return ColorVector.mix(a.resolve(in: env), b.resolve(in: env), Float(t), space)
        case .exposed(let base, let stops):
            var color = base.resolve(in: env)
            let factor = Float(pow(2, stops))
            (color.linearRed, color.linearGreen, color.linearBlue) = (color.linearRed * factor, color.linearGreen * factor, color.linearBlue * factor)
            color.followsGlass = false
            return color
        case .headroom(let base, _): return base.resolve(in: env)
        case .gradientPart(let base, let place):
            var color = base.resolve(in: env)
            color.followsGlass = false
            let light = 0.2126 * color.red + 0.7152 * color.green + 0.0722 * color.blue
            let top = light <= 0.75, amount = Float(top ? max(1 - place / 0.7, 0) : max((place - 0.3) / 0.7, 0))
            // A part of white or black, and then 1.2 times as far from the gray that is as light.
            let part: Float = !top ? 0.1 : light > 0.5 ? 0.3 : light > 0.25 ? 0.25 : 0.2, goal: Float = top ? 1 : 0
            let gray = light + (goal - light) * part
            func moved(_ value: Float) -> Float { value + (gray + (value + (goal - value) * part - gray) * 1.2 - value) * amount }
            (color.red, color.green, color.blue) = (moved(color.red), moved(color.green), moved(color.blue))
            return color
        }
    }
}
extension EnvironmentValues {
    var withoutTint: EnvironmentValues { var copy = self; copy.tint = nil; copy.accent = nil; return copy }
    /// For the style around a view, which must not refer to itself, as in `.foregroundStyle(.primary.opacity(0.5))`.
    var withoutForeground: EnvironmentValues { var copy = self; copy.foregroundStyle = nil; return copy }
    var withoutBackground: EnvironmentValues { var copy = self; copy.backgroundStyle = nil; return copy }
}
extension Color: View, PrimitiveView {
    public typealias Body = Never
    /// As a view, one of the system's colors stays the same on glass. Measured on iOS 27.2, test-apps/14-glass, page sheet-colors.
    func makeNode(_ context: NodeContext) -> Node { makeFillNode(context) { ($1 as! Color).steady } }
}
/// A leaf that fills whatever it is offered, and extends under the bars when it touches them.
@MainActor
func makeFillNode(_ context: NodeContext, _ style: @escaping @MainActor (LeafNode, any View) -> any ShapeStyle) -> Node {
    LeafNode(context) { node, view in
        let paint = AnyShapeStyle(style(node, view)).paint(in: node.env)
        return ContentItem(id: node.host.itemID(node.id, 0), size: { $0.replacingUnspecifiedDimensions() },
                           content: { .shape(Path($0), paint, .init()) })
    }
}

// MARK: - Shape styles

/// What to fill with, after everything that depends on the environment is settled.
@_spi(Host) public enum Paint: Hashable, Sendable {
    public struct Stop: Hashable, Sendable { public var color: Color.Resolved, location: CGFloat }
    case color(Color.Resolved)
    case linear([Stop], UnitPoint, UnitPoint)
    case radial([Stop], center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat)
    /// The radii are parts of the width and the height.
    case elliptical([Stop], center: UnitPoint, start: CGSize, end: CGSize)
    case angular([Stop], center: UnitPoint, start: Double, end: Double)
    /// The blurred backdrop. The first value is the thickness, 0 ultra thin to 4 ultra thick, 5 for bars, or 6 for
    /// content under the bars of iOS 26 and later. The color is
    /// what it looks like without a backdrop, dark or light, and its opacity fades the material.
    case material(Int, Color.Resolved)
    case mesh(Mesh)
    case shader(ResolvedShader, opacity: Double)
    /// Copies of a part of an image, side by side from the leading top corner. The part is in unit points.
    indirect case image(ResolvedText.InlineImage, part: CGRect, scale: CGFloat, opacity: Double)

    /// The same with colors that blend evenly to the eye, as Apple does for every gradient but those drawn in a `Canvas`.
    public var perceptual: Paint {
        func more(_ stops: [Stop]) -> [Stop] {
            guard var last = stops.first else { return stops }
            var result = [last]
            for stop in stops.dropFirst() {
                if stop.location > last.location, stop.color != last.color {
                    let a = Oklab(last.color), b = Oklab(stop.color)
                    for step in 1..<16 {
                        let t = Double(step) / 16
                        result.append(Stop(color: Oklab(a, b, t).color, location: last.location + (stop.location - last.location) * CGFloat(t)))
                    }
                }
                result.append(stop)
                last = stop
            }
            return result
        }
        switch self {
        case .linear(let s, let a, let b): return .linear(more(s), a, b)
        case .radial(let s, let c, let a, let b): return .radial(more(s), center: c, startRadius: a, endRadius: b)
        case .elliptical(let s, let c, let a, let b): return .elliptical(more(s), center: c, start: a, end: b)
        case .angular(let s, let c, let a, let b): return .angular(more(s), center: c, start: a, end: b)
        default: return self
        }
    }
    /// Björn Ottosson's color space, https://bottosson.github.io/posts/oklab/.
    private struct Oklab {
        var l: Double, a: Double, b: Double, opacity: Double
        init(_ c: Color.Resolved) {
            func linear(_ v: Float) -> Double { let a = Double(abs(v)), l = a <= 0.04045 ? a / 12.92 : pow((a + 0.055) / 1.055, 2.4); return v < 0 ? -l : l }
            let (r, g, b) = (linear(c.red), linear(c.green), linear(c.blue))
            let x = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b), y = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b), z = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
            l = 0.2104542553 * x + 0.7936177850 * y - 0.0040720468 * z
            a = 1.9779984951 * x - 2.4285922050 * y + 0.4505937099 * z
            self.b = 0.0259040371 * x + 0.7827717662 * y - 0.8086757660 * z
            opacity = Double(c.opacity)
        }
        /// Between two colors. A clearer one counts less.
        init(_ p: Oklab, _ q: Oklab, _ t: Double) {
            opacity = p.opacity + (q.opacity - p.opacity) * t
            let u = opacity > 0 ? q.opacity * t / opacity : t
            (l, a, b) = (p.l + (q.l - p.l) * u, p.a + (q.a - p.a) * u, p.b + (q.b - p.b) * u)
        }
        var color: Color.Resolved {
            func encoded(_ v: Double) -> Float { let v = min(max(v, 0), 1); return Float(v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1 / 2.4) - 0.055) }
            let x = pow(l + 0.3963377774 * a + 0.2158037573 * b, 3), y = pow(l - 0.1055613458 * a - 0.0638541728 * b, 3), z = pow(l - 0.0894841775 * a - 1.2914855480 * b, 3)
            return Color.Resolved(red: encoded(4.0767416621 * x - 3.3077115913 * y + 0.2309699292 * z), green: encoded(-1.2684380046 * x + 2.6097574011 * y - 0.3413193965 * z),
                                  blue: encoded(-0.0041960863 * x - 0.7034186147 * y + 1.7076147010 * z), opacity: Float(opacity))
        }
    }
    /// Unit points that count in one box, for another box.
    func moved(from old: CGRect, to new: CGRect) -> Paint {
        func move(_ p: UnitPoint) -> UnitPoint {
            UnitPoint(x: (old.minX + p.x * old.width - new.minX) / max(new.width, 0.001), y: (old.minY + p.y * old.height - new.minY) / max(new.height, 0.001))
        }
        switch self {
        case .linear(let s, let a, let b): return .linear(s, move(a), move(b))
        case .radial(let s, let c, let a, let b): return .radial(s, center: move(c), startRadius: a, endRadius: b)
        case .elliptical(let s, let c, let a, let b):
            let (w, h) = (old.width / max(new.width, 0.001), old.height / max(new.height, 0.001))
            return .elliptical(s, center: move(c), start: CGSize(width: a.width * w, height: a.height * h), end: CGSize(width: b.width * w, height: b.height * h))
        case .angular(let s, let c, let a, let b): return .angular(s, center: move(c), start: a, end: b)
        default: return self
        }
    }
    /// Without the changes on glass.
    public var vibrancy: Float { if case .color(let color) = self { color.vibrancy } else { 0 } }
    var steady: Paint { if case .color(var color) = self { (color.followsGlass, color.isGlassLabel) = (false, false); return .color(color) }; return self }
    public var followsGlass: Bool { if case .color(let color) = self { color.followsGlass || color.isGlassLabel } else { false } }
    /// Whether text and symbols in this let the color of the material below through.
    public var isMaterialLabel: Bool { if case .color(let color) = self { color.materialGray > 1 } else { false } }
    public var isGlassLabel: Bool { if case .color(let color) = self { color.isGlassLabel } else { false } }
    public func opacity(_ value: Double) -> Paint {
        func fade(_ c: Color.Resolved) -> Color.Resolved { var c = c; c.opacity *= Float(value); c.vibrancy *= Float(value); return c }
        func fade(_ s: [Stop]) -> [Stop] { s.map { Stop(color: fade($0.color), location: $0.location) } }
        switch self {
        case .color(let c): return .color(fade(c))
        case .linear(let s, let a, let b): return .linear(fade(s), a, b)
        case .radial(let s, let c, let a, let b): return .radial(fade(s), center: c, startRadius: a, endRadius: b)
        case .elliptical(let s, let c, let a, let b): return .elliptical(fade(s), center: c, start: a, end: b)
        case .angular(let s, let c, let a, let b): return .angular(fade(s), center: c, start: a, end: b)
        case .material(let level, let c): return .material(level, fade(c))
        case .mesh(var mesh):
            mesh.colors = mesh.colors.map(fade)
            mesh.background = fade(mesh.background)
            return .mesh(mesh)
        case .shader(let s, let o): return .shader(s, opacity: o * value)
        case .image(let i, let part, let scale, let o): return .image(i, part: part, scale: scale, opacity: o * value)
        }
    }
}

public protocol ShapeStyle: Sendable {
    associatedtype Resolved: ShapeStyle = Never
    func resolve(in environment: EnvironmentValues) -> Resolved
}
/// For a style that only names itself one, such as an enumeration of colors. Nothing can be drawn with it.
extension ShapeStyle where Resolved == Never {
    @_disfavoredOverload public func resolve(in environment: EnvironmentValues) -> Never { fatalError("\(Self.self) has no resolve(in:)") }
}
extension Never: ShapeStyle {
    public func resolve(in environment: EnvironmentValues) -> Never { fatalError() }
}
/// Styles the core knows how to paint directly.
protocol PaintableStyle: ShapeStyle where Resolved == Never {
    func paint(in env: EnvironmentValues) -> Paint
    /// The shadows and the blend mode that the style brings along.
    func effects(in env: EnvironmentValues) -> StyleEffects
}
extension PaintableStyle {
    func effects(in env: EnvironmentValues) -> StyleEffects { .init() }
    public func resolve(in environment: EnvironmentValues) -> Never { fatalError("\(Self.self) is painted directly") }
}
extension Color: ShapeStyle {}
extension Color.Resolved: PaintableStyle { func paint(in env: EnvironmentValues) -> Paint { .color(self) } }

public struct AnyShapeStyle: PaintableStyle {
    let style: any ShapeStyle
    /// Set by a container for its texts, such as a list header. Buttons inside keep their tint.
    var isContainers = false
    /// Whether a button gave it to its label.
    var isButtons = false
    /// A tint that comes from `accentColor`, which leaves bordered buttons gray.
    var isAccent = false
    public init<S: ShapeStyle>(_ style: S) { self.style = (style as? AnyShapeStyle)?.style ?? style }
    /// The color, if the style is nothing else.
    @_spi(Host) public var _color: Color? { style as? Color }
    func paint(in env: EnvironmentValues) -> Paint {
        func open<S: ShapeStyle>(_ style: S) -> Paint {
            if let style = style as? any PaintableStyle { return style.paint(in: env) }
            return AnyShapeStyle(style.resolve(in: env)).paint(in: env)
        }
        return open(style)
    }
    func effects(in env: EnvironmentValues) -> StyleEffects {
        func open<S: ShapeStyle>(_ style: S) -> StyleEffects {
            if let style = style as? any PaintableStyle { return style.effects(in: env) }
            return AnyShapeStyle(style.resolve(in: env)).effects(in: env)
        }
        return open(style)
    }
}
extension AnyShapeStyle: ViewValueComparable {
    func isSameViewValue(as other: Any) -> Bool {
        guard let known = other as? AnyShapeStyle, known.isContainers == isContainers, known.isButtons == isButtons, known.isAccent == isAccent else { return false }
        func open<S: ShapeStyle>(_ mine: S) -> Bool { ((other as? AnyShapeStyle)?.style as? S).map { valuesMatch(mine, $0) } ?? false }
        return open(style)
    }
}

public struct ForegroundStyle: PaintableStyle {
    public init() {}
    func paint(in env: EnvironmentValues) -> Paint { env.foregroundStyle?.paint(in: env.withoutForeground) ?? .color(Color.primary.resolve(in: env)) }
    func effects(in env: EnvironmentValues) -> StyleEffects { env.foregroundStyle?.effects(in: env.withoutForeground) ?? .init() }
}
private struct TintDimmedKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { var isTintDimmed: Bool { get { self[TintDimmedKey.self] } set { self[TintDimmedKey.self] = newValue } } }
private struct ControlsDimmedKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { var areControlsDimmed: Bool { get { self[ControlsDimmedKey.self] } set { self[ControlsDimmedKey.self] = newValue } } }
/// The tint of sliders and progress bars. In the iOS 27 look only these turn gray behind sheets and alerts, and text keeps its colour.
struct ControlTintShapeStyle: PaintableStyle {
    func paint(in env: EnvironmentValues) -> Paint { env.usesGlass && env.areControlsDimmed ? .color(Color.adaptive(0x999999, 0x7B7B7B).resolve(in: env)) : TintShapeStyle().paint(in: env) }
}
/// What fills a prominent button: the tint, or behind sheets, alerts and popovers on iOS 27 a clearer gray that is as light. Measured with
/// blue in light and dark on test-apps/14-glass, page sheet-colors.
struct ProminentTintShapeStyle: PaintableStyle {
    func paint(in env: EnvironmentValues) -> Paint {
        let paint = TintShapeStyle().paint(in: env)
        guard env.usesGlass, env.areControlsDimmed, case .color(let c) = paint else { return paint }
        let gray = min((0.299 * c.red + 0.587 * c.green + 0.114 * c.blue) / 0.79, 1)
        return .color(.init(red: gray, green: gray, blue: gray, opacity: 0.79 * c.opacity))
    }
}
/// The label of a button without a shape of its own: on glass a color of the system that the app set as tint changes as in other texts,
/// and the accent color doesn't. Measured on iOS 27.2 with test-apps/14-glass-swiftui, page controls-on-glass.
struct LabelTintShapeStyle: PaintableStyle {
    func effects(in env: EnvironmentValues) -> StyleEffects { TintShapeStyle().effects(in: env) }
    func paint(in env: EnvironmentValues) -> Paint {
        if env.usesGlass, env.surface == .glass, !env.isTintDimmed, let tint = env.tint { return tint.paint(in: env.withoutTint) }
        return TintShapeStyle().paint(in: env)
    }
}
/// The tint, which turns gray behind sheets and alerts.
public struct TintShapeStyle: PaintableStyle {
    public init() {}
    func effects(in env: EnvironmentValues) -> StyleEffects { env.isTintDimmed ? .init() : env.tint?.effects(in: env.withoutTint) ?? .init() }
    func paint(in env: EnvironmentValues) -> Paint { env.isTintDimmed ? .color((env.usesGlass ? Color.gray : .adaptive(0x949494, 0x737373)).resolve(in: env)) : env.tint?.paint(in: env.withoutTint).steady ?? .color(Color.accentColor.resolve(in: env)) }
}
public struct BackgroundStyle: PaintableStyle {
    public init() {}
    /// What `backgroundStyle` has set, otherwise the system's background.
    func paint(in env: EnvironmentValues) -> Paint { env.backgroundStyle?.paint(in: env.withoutBackground) ?? .color(Color.systemBackground.resolve(in: env)) }
    func effects(in env: EnvironmentValues) -> StyleEffects { env.backgroundStyle?.effects(in: env.withoutBackground) ?? .init() }
}
private struct BackgroundStyleKey: EnvironmentKey { static var defaultValue: AnyShapeStyle? { nil } }
extension EnvironmentValues { public var backgroundStyle: AnyShapeStyle? { get { self[BackgroundStyleKey.self] } set { self[BackgroundStyleKey.self] = newValue } } }
extension View { nonisolated public func backgroundStyle<S: ShapeStyle>(_ style: S) -> some View { environment(\.backgroundStyle, style is BackgroundStyle ? nil : AnyShapeStyle(style)) } }
public struct SeparatorShapeStyle: PaintableStyle {
    public init() {}
    func paint(in env: EnvironmentValues) -> Paint { .color(Color.separator.resolve(in: env)) }
}
/// What the nearest `glassEffect` or material around a view is made of. Grays of the system look different there.
enum Surface {
    case glass, material, thinMaterial, ultraThinMaterial
    var materialThickness: Int8? { switch self { case .glass: nil; case .material: 2; case .thinMaterial: 1; case .ultraThinMaterial: 0 } }
}
private struct SurfaceKey: EnvironmentKey { static var defaultValue: Surface? { nil } }
extension EnvironmentValues { var surface: Surface? { get { self[SurfaceKey.self] } set { self[SurfaceKey.self] = newValue } } }

public struct HierarchicalShapeStyle: PaintableStyle {
    let level: Int
    public static let primary = Self(level: 0), secondary = Self(level: 1), tertiary = Self(level: 2), quaternary = Self(level: 3), quinary = Self(level: 4)
    /// A level of the style around the view, such as half of its red. Without one, the system's label colors.
    func paint(in env: EnvironmentValues) -> Paint {
        if let paint = env.foregroundStyle?.level(level)?.paint(in: env.withoutForeground) { return paint }
        var color = Color(.hierarchical(level)).resolve(in: env)
        color.isGlassLabel = level == 1 && env.usesGlass
        if level > 0 { setVibrancy(of: &color, in: env) }
        return .color(color)
    }
    /// For shapes, in levels of 255. Measured on iOS 27.2 with test-apps/14-glass-swiftui, page controls-on-glass. Materials are the same on iOS 18.
    func setVibrancy(of color: inout Color.Resolved, in env: EnvironmentValues) {
        switch env.surface {
        case .glass where env.usesGlass: color.vibrancy = (env.colorScheme == .dark ? [43, 40, 28, 20] : [50, 40, 31, 20])[min(level, 3)] / 255
        case .glass, nil: break
        case let surface?: (color.vibrancy, color.materialGray, color.materialThickness) = (1, Int8(level + 1), surface.materialThickness ?? 2)
        }
    }
    func effects(in env: EnvironmentValues) -> StyleEffects { env.foregroundStyle?.level(level)?.effects(in: env.withoutForeground) ?? .init() }
}
/// What `foregroundStyle` with two or three styles sets: a style for everything, and those for `.secondary` and `.tertiary`.
struct LeveledStyles: PaintableStyle, ViewValueComparable {
    let styles: [AnyShapeStyle]
    func paint(in env: EnvironmentValues) -> Paint { styles[0].paint(in: env) }
    func effects(in env: EnvironmentValues) -> StyleEffects { styles[0].effects(in: env) }
    func isSameViewValue(as other: Any) -> Bool {
        guard let other = other as? LeveledStyles, other.styles.count == styles.count else { return false }
        return zip(styles, other.styles).allSatisfy { $0.isSameViewValue(as: $1) }
    }
}
/// The label of a disabled button. What the label itself draws in `.secondary` stays the usual gray.
struct DisabledLabelStyle: PaintableStyle {
    func paint(in env: EnvironmentValues) -> Paint { .color(Color.tertiary.resolve(in: env)) }
}
extension AnyShapeStyle {
    /// Nil where the system's label colors apply.
    func level(_ level: Int) -> AnyShapeStyle? {
        if style is HierarchicalShapeStyle || (style as? Color) == .primary || style is DisabledLabelStyle && level > 0 { return nil }
        if let leveled = style as? LeveledStyles, level < leveled.styles.count { return leveled.styles[level] }
        return level == 0 ? self : AnyShapeStyle(HierarchicalShapeStyleModifier(base: self, level: level))
    }
}
extension EnvironmentValues {
    /// The colors for the layers of a symbol, front first. Empty for a single color. Measured on iOS 27.2 with test app 18.
    /// The icon library tells which of them a layer takes: a solid shape behind a mark takes the third, or else the last.
    func symbolLayers(_ mode: SymbolRenderingMode?, _ name: String) -> [Paint] {
        let style = foregroundStyle?.style, paint = ForegroundStyle().paint(in: self), mode = mode ?? symbolRenderingMode
        if let leveled = style as? LeveledStyles, mode ?? .palette == .palette { return leveled.styles.map { $0.paint(in: withoutForeground) } }
        switch mode {
        case .hierarchical?: return [paint, paint.opacity(0.5), paint.opacity(0.25)]
        case .palette?: return [paint, paint]
        case .multicolor?:
            // These have a mark on a solid shape. A badge is in front of the rest.
            let isFilled = [".circle.fill", ".square.fill", ".rectangle.fill", ".triangle.fill", ".octagon.fill"].contains(where: name.hasSuffix), hasBadge = !isFilled && name.contains(".badge")
            if name.hasSuffix(".badge") || name.hasSuffix(".badge.fill") { return [.color(Color.red.resolve(in: self)), paint] }
            if name.contains(".badge.minus") { return [.color(Color.red.resolve(in: self)), paint] }
            if name.contains(".badge.plus") { return [.color(Color.green.resolve(in: self)), paint] }
            if name == "checkmark.square.fill", !usesGlass { return [.color(Color.white.resolve(in: self)), .color(Color.blue.resolve(in: self))] }
            if let weather = Self.weather(name) { return weather.map { .color($0.resolve(in: self)) } }
            guard let own = Self.symbolColors.first(where: { name == $0.key || name.hasPrefix($0.key + ".") })?.value, !hasBadge, !name.contains(".slash") else {
                return isFilled ? [.color(Color.white.resolve(in: self)), paint] : []
            }
            let color = Paint.color(own.resolve(in: self))
            return isFilled ? [.color(Color.white.resolve(in: self)), color] : [color, color]
        default: return []
        }
    }
    func isMulticolor(_ mode: SymbolRenderingMode?) -> Bool { (mode ?? symbolRenderingMode) == .multicolor && !(foregroundStyle?.style is LeveledStyles && mode == nil) }
    /// White clouds and moons, yellow suns and bolts, blue water, with the front first. From memory.
    private static func weather(_ name: String) -> [Color]? {
        let parts = name.split(separator: ".")
        guard parts.last == "fill", parts.count > 1, !parts.contains("circle"), !parts.contains("slash") else { return nil }
        let colors: [Substring: Color] = ["cloud": .white, "sun": .yellow, "moon": .white, "stars": .white, "bolt": .yellow, "rain": .cyan, "drizzle": .cyan, "heavyrain": .cyan, "snow": .white, "hail": .white, "sleet": .white, "fog": .gray, "smoke": .gray]
        if parts[0] == "sun", parts.contains(where: { $0 == "max" || $0 == "min" }) { return [.yellow, .yellow] }
        guard parts[0] == "cloud" || name == "moon.stars.fill" || name == "bolt.fill" else { return nil }
        let all = parts.dropLast().compactMap { colors[$0] }
        return all.count != parts.count - 1 ? nil : all.count == 1 ? [all[0], all[0]] : all
    }
    /// The symbols with colors of their own. `star.circle.fill`, `xmark.circle.fill` and `plus.circle` are measured, the others from memory.
    private static let symbolColors: [String: Color] = [
        "star.fill": .yellow, "star.circle": .yellow, "xmark.circle": .red, "minus.circle": .red, "plus.circle": .green, "checkmark.circle": .green,
        "heart.fill": .red, "heart.circle": .red, "exclamationmark.triangle.fill": .yellow, "trash": .red, "xmark.octagon.fill": .red,
    ]
}
/// The gray of controls, which lets a little of the background through.
public struct FillShapeStyle: PaintableStyle {
    public init() {}
    func paint(in env: EnvironmentValues) -> Paint { .color(Color.fill.resolve(in: env)) }
}
extension ShapeStyle where Self == FillShapeStyle { public static var fill: FillShapeStyle { .init() } }
/// A weaker form of another style, such as `.fill.tertiary`.
public struct HierarchicalShapeStyleModifier<Base: ShapeStyle>: PaintableStyle {
    let base: Base, level: Int
    func paint(in env: EnvironmentValues) -> Paint {
        func color(_ list: [Color]) -> Paint { .color(list[min(level, list.count) - 1].resolve(in: env)) }
        if base is FillShapeStyle { return color([.secondaryFill, .tertiaryFill, .adaptive(0x747480, 0x767680, 0.08, 0.18)]) }
        if base is BackgroundStyle { return color([Color.SystemColor.secondarySystemBackground.color, Color.SystemColor.tertiarySystemBackground.color]) }
        return AnyShapeStyle(base).paint(in: env).steady.opacity([0.5, 0.25, 0.18][min(level, 3) - 1])
    }
    func effects(in env: EnvironmentValues) -> StyleEffects { AnyShapeStyle(base).effects(in: env) }
}
extension ShapeStyle {
    public var secondary: some ShapeStyle { HierarchicalShapeStyleModifier(base: self, level: 1) }
    public var tertiary: some ShapeStyle { HierarchicalShapeStyleModifier(base: self, level: 2) }
    public var quaternary: some ShapeStyle { HierarchicalShapeStyleModifier(base: self, level: 3) }
    public var quinary: some ShapeStyle { HierarchicalShapeStyleModifier(base: self, level: 4) }
}
public struct _OpacityShapeStyle<S: ShapeStyle>: PaintableStyle {
    let base: S, value: Double
    func paint(in env: EnvironmentValues) -> Paint {
        let paint = AnyShapeStyle(base).paint(in: env).steady
        // `.primary` itself stays black or white, also on glass.
        if let gray = base as? HierarchicalShapeStyle, gray.level == 0, env.foregroundStyle?.level(0) == nil, value < 1, case .color(var color) = paint {
            gray.setVibrancy(of: &color, in: env)
            return Paint.color(color).opacity(value)
        }
        return paint.opacity(value)
    }
    func effects(in env: EnvironmentValues) -> StyleEffects { AnyShapeStyle(base).effects(in: env) }
}
public struct Material: PaintableStyle {
    let level: Int
    public static let ultraThin = Self(level: 0), thin = Self(level: 1), regular = Self(level: 2), thick = Self(level: 3), ultraThick = Self(level: 4)
    public static let bar = Self(level: 5)
    /// Sidebars over a page on an iPad, iOS 26 and later.
    static let sidebar = Self(level: 7)
    /// On an iPhone the window is always active, so a material looks the same either way.
    public func materialActiveAppearance(_ appearance: MaterialActiveAppearance) -> Material { self }
    /// The veil over what scrolls under a bar on iOS 27. It is made of the screen's own background, which its color carries.
    static func scrollEdge(in env: EnvironmentValues, isGrouped: Bool = false) -> Paint {
        .material(6, (isGrouped ? Color.groupedBackground : Color.systemBackground).resolve(in: env))
    }
    func paint(in env: EnvironmentValues) -> Paint {
        .material(level, Color(white: env.colorScheme == .dark ? 0.15 : 0.97).resolve(in: env))
    }
}

public struct Gradient: Hashable, Sendable {
    public struct Stop: Hashable, Sendable {
        public var color: Color, location: CGFloat
        public init(color: Color, location: CGFloat) { (self.color, self.location) = (color, location) }
    }
    public var stops: [Stop]
    /// Nil blends as its place asks for, see `Paint.perceptual`.
    var space: ColorSpace?
    public init(stops: [Stop]) { self.stops = stops }
    public init(colors: [Color]) {
        stops = colors.enumerated().map { Stop(color: $1, location: colors.count < 2 ? 0 : CGFloat($0) / CGFloat(colors.count - 1)) }
    }
    func resolve(_ env: EnvironmentValues) -> [Paint.Stop] {
        let all = stops.map { Paint.Stop(color: $0.color.resolve(in: env), location: $0.location) }
        guard let space, let first = all.first else { return all }
        // Steps in between hold the colors to the asked space, whichever way the gradient is drawn.
        var result = [first]
        for (a, b) in zip(all, all.dropFirst()) {
            for step in 1...12 {
                let t = CGFloat(step) / 12
                result.append(Paint.Stop(color: ColorVector.mix(a.color, b.color, Float(t), space), location: a.location + (b.location - a.location) * t))
            }
        }
        return result
    }
}
public struct AnyGradient: PaintableStyle, Hashable {
    let gradient: Gradient
    public init(_ gradient: Gradient) { self.gradient = gradient }
    func paint(in env: EnvironmentValues) -> Paint { .linear(gradient.resolve(env), .top, .bottom) }
}
extension Gradient: PaintableStyle { func paint(in env: EnvironmentValues) -> Paint { AnyGradient(self).paint(in: env) } }
public struct LinearGradient: PaintableStyle, View, PrimitiveView {
    public typealias Body = Never
    let gradient: Gradient, startPoint: UnitPoint, endPoint: UnitPoint
    nonisolated public init(gradient: Gradient, startPoint: UnitPoint, endPoint: UnitPoint) { (self.gradient, self.startPoint, self.endPoint) = (gradient, startPoint, endPoint) }
    nonisolated public init(gradient: AnyGradient, startPoint: UnitPoint, endPoint: UnitPoint) { self.init(gradient: gradient.gradient, startPoint: startPoint, endPoint: endPoint) }
    nonisolated public init(colors: [Color], startPoint: UnitPoint, endPoint: UnitPoint) { self.init(gradient: Gradient(colors: colors), startPoint: startPoint, endPoint: endPoint) }
    nonisolated public init(stops: [Gradient.Stop], startPoint: UnitPoint, endPoint: UnitPoint) { self.init(gradient: Gradient(stops: stops), startPoint: startPoint, endPoint: endPoint) }
    nonisolated func paint(in env: EnvironmentValues) -> Paint {
        // Leading and trailing change sides on iOS 27.2, and don't on iOS 18.0.
        func side(_ p: UnitPoint) -> UnitPoint { env.usesGlass && env.layoutDirection == .rightToLeft ? UnitPoint(x: 1 - p.x, y: p.y) : p }
        return .linear(gradient.resolve(env), side(startPoint), side(endPoint))
    }
    func makeNode(_ context: NodeContext) -> Node { makeFillNode(context) { $1 as! LinearGradient } }
}
public struct RadialGradient: PaintableStyle, View, PrimitiveView {
    public typealias Body = Never
    let gradient: Gradient, center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat
    nonisolated public init(gradient: Gradient, center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat) { (self.gradient, self.center, self.startRadius, self.endRadius) = (gradient, center, startRadius, endRadius) }
    nonisolated public init(colors: [Color], center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat) { self.init(gradient: Gradient(colors: colors), center: center, startRadius: startRadius, endRadius: endRadius) }
    nonisolated public init(stops: [Gradient.Stop], center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat) { self.init(gradient: Gradient(stops: stops), center: center, startRadius: startRadius, endRadius: endRadius) }
    nonisolated func paint(in env: EnvironmentValues) -> Paint { .radial(gradient.resolve(env), center: center, startRadius: startRadius, endRadius: endRadius) }
    func makeNode(_ context: NodeContext) -> Node { makeFillNode(context) { $1 as! RadialGradient } }
}
/// A radial gradient that is stretched to the shape of its view.
public struct EllipticalGradient: PaintableStyle, View, PrimitiveView {
    public typealias Body = Never
    let gradient: Gradient, center: UnitPoint, start: CGFloat, end: CGFloat
    nonisolated public init(gradient: Gradient, center: UnitPoint = .center, startRadiusFraction: CGFloat = 0, endRadiusFraction: CGFloat = 0.5) { (self.gradient, self.center, start, end) = (gradient, center, startRadiusFraction, endRadiusFraction) }
    nonisolated public init(colors: [Color], center: UnitPoint = .center, startRadiusFraction: CGFloat = 0, endRadiusFraction: CGFloat = 0.5) { self.init(gradient: Gradient(colors: colors), center: center, startRadiusFraction: startRadiusFraction, endRadiusFraction: endRadiusFraction) }
    nonisolated public init(stops: [Gradient.Stop], center: UnitPoint = .center, startRadiusFraction: CGFloat = 0, endRadiusFraction: CGFloat = 0.5) { self.init(gradient: Gradient(stops: stops), center: center, startRadiusFraction: startRadiusFraction, endRadiusFraction: endRadiusFraction) }
    nonisolated func paint(in env: EnvironmentValues) -> Paint { .elliptical(gradient.resolve(env), center: center, start: CGSize(width: start, height: start), end: CGSize(width: end, height: end)) }
    func makeNode(_ context: NodeContext) -> Node { makeFillNode(context) { $1 as! EllipticalGradient } }
}
extension ShapeStyle where Self == EllipticalGradient {
    public static func ellipticalGradient(_ gradient: Gradient, center: UnitPoint = .center, startRadiusFraction: CGFloat = 0, endRadiusFraction: CGFloat = 0.5) -> Self { Self(gradient: gradient, center: center, startRadiusFraction: startRadiusFraction, endRadiusFraction: endRadiusFraction) }
    public static func ellipticalGradient(colors: [Color], center: UnitPoint = .center, startRadiusFraction: CGFloat = 0, endRadiusFraction: CGFloat = 0.5) -> Self { Self(colors: colors, center: center, startRadiusFraction: startRadiusFraction, endRadiusFraction: endRadiusFraction) }
    public static func ellipticalGradient(stops: [Gradient.Stop], center: UnitPoint = .center, startRadiusFraction: CGFloat = 0, endRadiusFraction: CGFloat = 0.5) -> Self { Self(stops: stops, center: center, startRadiusFraction: startRadiusFraction, endRadiusFraction: endRadiusFraction) }
}
public struct AngularGradient: PaintableStyle, View, PrimitiveView {
    public typealias Body = Never
    let gradient: Gradient, center: UnitPoint, startAngle: Angle, endAngle: Angle
    nonisolated public init(gradient: Gradient, center: UnitPoint, startAngle: Angle = .zero, endAngle: Angle = .zero) { (self.gradient, self.center, self.startAngle, self.endAngle) = (gradient, center, startAngle, endAngle) }
    nonisolated public init(colors: [Color], center: UnitPoint, angle: Angle = .zero) { self.init(gradient: Gradient(colors: colors), center: center, startAngle: angle, endAngle: Angle(degrees: angle.degrees + 360)) }
    nonisolated public init(gradient: Gradient, center: UnitPoint, angle: Angle = .zero) { self.init(gradient: gradient, center: center, startAngle: angle, endAngle: Angle(degrees: angle.degrees + 360)) }
    nonisolated public init(stops: [Gradient.Stop], center: UnitPoint, angle: Angle = .zero) { self.init(gradient: Gradient(stops: stops), center: center, angle: angle) }
    nonisolated public init(stops: [Gradient.Stop], center: UnitPoint, startAngle: Angle, endAngle: Angle) { self.init(gradient: Gradient(stops: stops), center: center, startAngle: startAngle, endAngle: endAngle) }
    nonisolated public init(colors: [Color], center: UnitPoint, startAngle: Angle, endAngle: Angle) { self.init(gradient: Gradient(colors: colors), center: center, startAngle: startAngle, endAngle: endAngle) }
    nonisolated func paint(in env: EnvironmentValues) -> Paint { .angular(gradient.resolve(env), center: center, start: startAngle.radians, end: endAngle.radians) }
    func makeNode(_ context: NodeContext) -> Node { makeFillNode(context) { $1 as! AngularGradient } }
}


extension ShapeStyle where Self == Color {
    public static var red: Color { Color.red }
    public static var orange: Color { Color.orange }
    public static var yellow: Color { Color.yellow }
    public static var green: Color { Color.green }
    public static var mint: Color { Color.mint }
    public static var teal: Color { Color.teal }
    public static var cyan: Color { Color.cyan }
    public static var blue: Color { Color.blue }
    public static var indigo: Color { Color.indigo }
    public static var purple: Color { Color.purple }
    public static var pink: Color { Color.pink }
    public static var brown: Color { Color.brown }
    public static var white: Color { Color.white }
    public static var gray: Color { Color.gray }
    public static var black: Color { Color.black }
    public static var clear: Color { Color.clear }
}
extension ShapeStyle where Self == HierarchicalShapeStyle {
    public static var primary: HierarchicalShapeStyle { .init(level: 0) }
    public static var secondary: HierarchicalShapeStyle { .init(level: 1) }
    public static var tertiary: HierarchicalShapeStyle { .init(level: 2) }
    public static var quaternary: HierarchicalShapeStyle { .init(level: 3) }
    public static var quinary: HierarchicalShapeStyle { .init(level: 4) }
}
extension ShapeStyle where Self == Material {
    public static var ultraThinMaterial: Material { .ultraThin }
    public static var thinMaterial: Material { .thin }
    public static var regularMaterial: Material { .regular }
    public static var thickMaterial: Material { .thick }
    public static var ultraThickMaterial: Material { .ultraThick }
    public static var bar: Material { .bar }
}
extension ShapeStyle where Self == ForegroundStyle { public static var foreground: ForegroundStyle { .init() } }
extension ShapeStyle where Self == TintShapeStyle { public static var tint: TintShapeStyle { .init() } }
extension ShapeStyle where Self == BackgroundStyle { public static var background: BackgroundStyle { .init() } }
/// What is behind everything in a window. On iOS that is the system's background.
public struct WindowBackgroundShapeStyle: PaintableStyle {
    public init() {}
    func paint(in env: EnvironmentValues) -> Paint { .color(Color.systemBackground.resolve(in: env)) }
}
extension ShapeStyle where Self == WindowBackgroundShapeStyle { public static var windowBackground: WindowBackgroundShapeStyle { .init() } }
extension ShapeStyle where Self == SeparatorShapeStyle { public static var separator: SeparatorShapeStyle { .init() } }
extension ShapeStyle where Self == LinearGradient {
    public static func linearGradient(colors: [Color], startPoint: UnitPoint, endPoint: UnitPoint) -> LinearGradient { .init(colors: colors, startPoint: startPoint, endPoint: endPoint) }
    public static func linearGradient(stops: [Gradient.Stop], startPoint: UnitPoint, endPoint: UnitPoint) -> LinearGradient { .init(stops: stops, startPoint: startPoint, endPoint: endPoint) }
    public static func linearGradient(_ gradient: Gradient, startPoint: UnitPoint, endPoint: UnitPoint) -> LinearGradient { .init(gradient: gradient, startPoint: startPoint, endPoint: endPoint) }
    public static func linearGradient(_ gradient: AnyGradient, startPoint: UnitPoint, endPoint: UnitPoint) -> LinearGradient { .init(gradient: gradient, startPoint: startPoint, endPoint: endPoint) }
}
extension ShapeStyle where Self == RadialGradient {
    public static func radialGradient(colors: [Color], center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat) -> RadialGradient { .init(colors: colors, center: center, startRadius: startRadius, endRadius: endRadius) }
    public static func radialGradient(stops: [Gradient.Stop], center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat) -> RadialGradient { .init(stops: stops, center: center, startRadius: startRadius, endRadius: endRadius) }
    public static func radialGradient(_ gradient: Gradient, center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat) -> RadialGradient { .init(gradient: gradient, center: center, startRadius: startRadius, endRadius: endRadius) }
}
extension ShapeStyle where Self == AngularGradient {
    public static func angularGradient(colors: [Color], center: UnitPoint, startAngle: Angle, endAngle: Angle) -> AngularGradient { .init(gradient: Gradient(colors: colors), center: center, startAngle: startAngle, endAngle: endAngle) }
    public static func angularGradient(stops: [Gradient.Stop], center: UnitPoint, startAngle: Angle, endAngle: Angle) -> AngularGradient { .init(gradient: Gradient(stops: stops), center: center, startAngle: startAngle, endAngle: endAngle) }
    public static func angularGradient(_ gradient: Gradient, center: UnitPoint, startAngle: Angle, endAngle: Angle) -> AngularGradient { .init(gradient: gradient, center: center, startAngle: startAngle, endAngle: endAngle) }
    public static func conicGradient(colors: [Color], center: UnitPoint, angle: Angle = .zero) -> AngularGradient { .init(colors: colors, center: center, angle: angle) }
}
extension ShapeStyle {
    public func opacity(_ opacity: Double) -> some ShapeStyle { _OpacityShapeStyle(base: self, value: opacity) }
}
extension ShapeStyle {
    public func materialActiveAppearance(_ appearance: MaterialActiveAppearance) -> some ShapeStyle { self }
}
/// An app's own style that is also a view fills the room it gets.
extension ShapeStyle where Self: View, Body == _ShapeView<Rectangle, Self> { public var body: _ShapeView<Rectangle, Self> { Rectangle().fill(self) } }
