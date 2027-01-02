import Foundation

public struct Font: Hashable, Sendable {
    public enum TextStyle: CaseIterable, Hashable, Sendable {
        case largeTitle, title, title2, title3, headline, subheadline, body, callout, footnote, caption, caption2
        /// Sizes for each Dynamic Type setting, extra small to accessibility 5, from the Human
        /// Interface Guidelines.
        var sizes: [CGFloat] {
            switch self {
            case .largeTitle: return [31, 32, 33, 34, 36, 38, 40, 44, 48, 52, 56, 60]
            case .title: return [25, 26, 27, 28, 30, 32, 34, 38, 43, 48, 53, 58]
            case .title2: return [19, 20, 21, 22, 24, 26, 28, 34, 39, 44, 50, 56]
            case .title3: return [17, 18, 19, 20, 22, 24, 26, 31, 37, 43, 49, 55]
            case .headline, .body: return [14, 15, 16, 17, 19, 21, 23, 28, 33, 40, 47, 53]
            case .callout: return [13, 14, 15, 16, 18, 20, 22, 26, 32, 38, 44, 51]
            case .subheadline: return [12, 13, 14, 15, 17, 19, 21, 25, 30, 36, 42, 49]
            case .footnote: return [12, 12, 12, 13, 15, 17, 19, 23, 27, 33, 38, 44]
            case .caption: return [11, 11, 11, 12, 14, 16, 18, 22, 26, 32, 37, 43]
            case .caption2: return [11, 11, 11, 11, 13, 15, 17, 20, 24, 29, 34, 40]
            }
        }
    }
    /// Line heights at the default text size, from the Human Interface Guidelines.
    private static let lineHeights: [TextStyle: CGFloat] = [.largeTitle: 41, .title: 34, .title2: 28, .title3: 25, .headline: 22, .body: 22, .callout: 21, .subheadline: 20, .footnote: 18, .caption: 16, .caption2: 13]
    public struct Weight: Hashable, Sendable {
        @_spi(Host) public let value: Double  // 100...900, as in CSS and OpenType
        public static let ultraLight = Self(value: 100), thin = Self(value: 200), light = Self(value: 300), regular = Self(value: 400), medium = Self(value: 500)
        public static let semibold = Self(value: 600), bold = Self(value: 700), heavy = Self(value: 800), black = Self(value: 900)
    }
    public enum Design: Hashable, Sendable { case `default`, serif, rounded, monospaced }
    enum Base: Hashable, Sendable {
        case system(CGFloat), style(TextStyle), custom(String, CGFloat, relativeTo: TextStyle?), inherited
    }
    var base: Base
    var design = Design.default
    var weight: Weight?
    /// Only the system font's default design has other widths than the standard one.
    var width: Width?
    var isItalic = false
    var monospacedDigits = false
    var capitals: SmallCaps?
    enum SmallCaps: Hashable, Sendable { case all, lowercase, uppercase }
    /// How far apart lines are: two points closer or further than usual. Never closer than the font alone, which tight body text is on iOS too.
    public enum Leading: Hashable, Sendable { case standard, tight, loose }
    var spacing = Leading.standard
    var factor: CGFloat = 1
    /// For a fixed size that came from a text style, as UIKit's fonts do: lines are as far apart as in that style, in proportion.
    var linesLike: TextStyle?

    public static func system(size: CGFloat, weight: Weight? = nil, design: Design? = nil) -> Font { Font(base: .system(size), design: design ?? .default, weight: weight) }
    public static func system(_ style: TextStyle, design: Design? = nil, weight: Weight? = nil) -> Font { Font(base: .style(style), design: design ?? .default, weight: weight) }
    public static func custom(_ name: String, size: CGFloat) -> Font { Font(base: .custom(name, size, relativeTo: .body)) }
    public static func custom(_ name: String, size: CGFloat, relativeTo style: TextStyle) -> Font { Font(base: .custom(name, size, relativeTo: style)) }
    public static func custom(_ name: String, fixedSize: CGFloat) -> Font { Font(base: .custom(name, fixedSize, relativeTo: nil)) }
    public static let largeTitle = system(.largeTitle), title = system(.title), title2 = system(.title2), title3 = system(.title3)
    public static let headline = system(.headline), subheadline = system(.subheadline), body = system(.body), callout = system(.callout)
    public static let footnote = system(.footnote), caption = system(.caption), caption2 = system(.caption2)
    /// Sizes from the Human Interface Guidelines for visionOS, not measured on an iPhone.
    public static let extraLargeTitle = system(size: 36, weight: .bold), extraLargeTitle2 = system(size: 28, weight: .bold)

    func with(_ change: (inout Font) -> Void) -> Font { var copy = self; change(&copy); return copy }
    public func weight(_ weight: Weight) -> Font { with { $0.weight = weight } }
    public func bold() -> Font { weight(.bold) }
    /// Without it, the font has its usual weight, and headlines lose their emphasis too.
    public func bold(_ isActive: Bool) -> Font { isActive ? bold() : base == .style(.headline) ? weight(.regular) : with { $0.weight = nil } }
    public func italic(_ isActive: Bool) -> Font { with { $0.isItalic = isActive } }
    public func monospaced(_ isActive: Bool) -> Font { isActive ? monospaced() : with { if $0.design == .monospaced { $0.design = .default } } }
    public func smallCaps(_ isActive: Bool) -> Font { with { $0.capitals = isActive ? .all : nil } }
    public func lowercaseSmallCaps(_ isActive: Bool) -> Font { isActive ? lowercaseSmallCaps() : with { $0.capitals = $0.capitals == .lowercase || $0.capitals == nil ? nil : .uppercase } }
    public func uppercaseSmallCaps(_ isActive: Bool) -> Font { isActive ? uppercaseSmallCaps() : with { $0.capitals = $0.capitals == .uppercase || $0.capitals == nil ? nil : .lowercase } }
    /// A fixed size, also for a text style, which then no longer follows the reader's text size.
    public func pointSize(_ size: CGFloat) -> Font {
        with {
            $0.factor = 1
            switch base {
            case .custom(let name, _, _): $0.base = .custom(name, size, relativeTo: nil)
            case .style(.headline): $0.base = .system(size); $0.weight = weight ?? .semibold
            case .style, .system, .inherited: $0.base = .system(size)
            }
        }
    }
    /// The font that the views around give to text.
    public static var `default`: Font { Font(base: .inherited) }
    /// With the changes made to `Font.default` applied to the font it stands for.
    func over(_ outer: Font?) -> Font {
        guard base == .inherited else { return self }
        var font = outer ?? .body
        if design != .default { font.design = design }
        if let weight { font.weight = weight }
        if let width { font.width = width }
        if let capitals { font.capitals = capitals }
        if spacing != .standard { font.spacing = spacing }
        font.isItalic = font.isItalic || isItalic
        font.monospacedDigits = font.monospacedDigits || monospacedDigits
        font.factor *= factor
        return font
    }
    public func italic() -> Font { with { $0.isItalic = true } }
    public func monospaced() -> Font { with { $0.design = .monospaced } }
    public func smallCaps() -> Font { with { $0.capitals = .all } }
    public func lowercaseSmallCaps() -> Font { with { $0.capitals = $0.capitals == .uppercase ? .all : .lowercase } }
    public func uppercaseSmallCaps() -> Font { with { $0.capitals = $0.capitals == .lowercase ? .all : .uppercase } }
    public func leading(_ leading: Leading) -> Font { with { $0.spacing = leading } }
    /// The same font at a multiple of its size, whatever that is where it is used.
    public func scaled(by factor: CGFloat) -> Font { with { $0.factor *= factor } }
    public func monospacedDigit() -> Font { with { $0.monospacedDigits = true } }

    @_spi(Host) public func linesLike(_ style: TextStyle) -> Font { with { $0.linesLike = style } }
    /// Text styles space their lines a little wider than the font alone. In parts of the font's size.
    private static func extraLeading(_ style: TextStyle, in env: EnvironmentValues) -> CGFloat {
        let extra = max(0, (lineHeights[style] ?? 0) / style.sizes[3] - 1.193359375)
        // The published line heights are much tighter at accessibility sizes, 40 points for 33-point text.
        return env.dynamicTypeSize.isAccessibilitySize ? min(extra, 0.019) : extra
    }

    func resolve(in env: EnvironmentValues) -> ResolvedFont {
        if base == .inherited { return over(env.font.flatMap { $0.base == .inherited ? nil : $0 }).resolve(in: env) }
        let setting = env.dynamicTypeSize.rawValue
        var font: ResolvedFont
        switch base {
        case .system(let size):
            font = ResolvedFont(size: size)
            if let linesLike { font.leading = Self.extraLeading(linesLike, in: env) * size }
        case .inherited: font = ResolvedFont(size: TextStyle.body.sizes[setting])
        case .style(let style): font = ResolvedFont(size: style.sizes[setting], weight: style == .headline ? 600 : 400)
            font.leading = Self.extraLeading(style, in: env) * font.size
        case .custom(let name, let size, let style): font = ResolvedFont(family: name, size: style.map { setting == 3 ? size : (size * $0.scale(at: DynamicTypeSize.allCases[setting])).rounded() } ?? size)
        }
        if let weight { font.weight = weight.value }
        if spacing != .standard { font.leading = max(0, font.leading + (spacing == .loose ? 2 : -2)) }
        if factor != 1 { font.size *= factor; font.leading *= factor }
        font.isItalic = isItalic
        font.design = design
        if let width { font.width = width.value }
        font.monospacedDigits = monospacedDigits
        return font
    }
}

extension Font {
    /// What decides which font a text style is: the reader's text size.
    public struct Context: Hashable, Sendable { let size: DynamicTypeSize }

    /// A font with its final size and weight. With UIKit it also has `ctFont`.
    public struct Resolved: Hashable, Sendable {
        @_spi(Host) public let font: ResolvedFont
        public let leading: Leading
        let capitals: SmallCaps?
        public var pointSize: CGFloat { font.size }
        public var weight: Weight { Weight(value: font.weight) }
        public var isBold: Bool { font.weight >= Weight.semibold.value }
        public var isItalic: Bool { font.isItalic }
        public var isMonospaced: Bool { font.design == .monospaced }
        public var isLowercaseSmallCaps: Bool { capitals == .all || capitals == .lowercase }
        public var isUppercaseSmallCaps: Bool { capitals == .all || capitals == .uppercase }
        public var isSmallCaps: Bool { capitals == .all }
        public var width: Width { Width(font.width) }
    }

    public func resolve(in context: Context) -> Resolved {
        var env = EnvironmentValues()
        env.dynamicTypeSize = context.size
        return Resolved(font: resolve(in: env), leading: spacing, capitals: capitals)
    }
}
extension EnvironmentValues {
    public var fontResolutionContext: Font.Context { Font.Context(size: dynamicTypeSize) }
}

@_spi(Host) public struct ResolvedFont: Hashable, Sendable {
    /// Nil for the system font.
    public var family: String?
    public var size: CGFloat
    public var weight: Double = 400
    public var isItalic = false
    /// As in `Font.Width`: 0 is the standard width.
    public var width: CGFloat = 0
    public var design = Font.Design.default
    public var monospacedDigits = false
    /// Extra space between lines.
    public var leading: CGFloat = 0
    /// For `textScale(.secondary)`: sizes from the height of an H on iOS 18.0 and 27.2, and heavier, so that the strokes are as thick as in the full size.
    var secondary: ResolvedFont {
        let measured: [(CGFloat, CGFloat)] = [(12, 9.5), (17, 13.7), (28, 20.4), (34, 23.6), (40, 26)]
        var font = self
        if size <= 12 { font.size = size * 9.5 / 12 } else if size >= 40 { font.size = size * 0.65 } else {
            let i = measured.firstIndex { $0.0 >= size }!, (x0, y0) = measured[i - 1], (x1, y1) = measured[i]
            font.size = y0 + (y1 - y0) * (size - x0) / (x1 - x0)
        }
        font.weight = min(900, weight + 100)
        return font
    }
}
