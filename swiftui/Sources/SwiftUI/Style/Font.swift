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
        case system(CGFloat), style(TextStyle), custom(String, CGFloat, relativeTo: TextStyle?)
    }
    var base: Base
    var design = Design.default
    var weight: Weight?
    var isItalic = false
    var monospacedDigits = false
    var capitals: SmallCaps?
    enum SmallCaps: Hashable, Sendable { case all, lowercase, uppercase }
    /// How far apart lines are: two points closer or further than usual. Never closer than the font alone, which tight body text is on iOS too.
    public enum Leading: Hashable, Sendable { case standard, tight, loose }
    var spacing = Leading.standard
    var factor: CGFloat = 1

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

    private func with(_ change: (inout Font) -> Void) -> Font { var copy = self; change(&copy); return copy }
    public func weight(_ weight: Weight) -> Font { with { $0.weight = weight } }
    public func bold() -> Font { weight(.bold) }
    public func italic() -> Font { with { $0.isItalic = true } }
    public func monospaced() -> Font { with { $0.design = .monospaced } }
    public func bold(_ isActive: Bool) -> Font { with { $0.weight = isActive ? .bold : nil } }
    public func italic(_ isActive: Bool) -> Font { with { $0.isItalic = isActive } }
    public func monospaced(_ isActive: Bool) -> Font { with { $0.design = isActive ? .monospaced : .default } }
    public func smallCaps() -> Font { with { $0.capitals = .all } }
    public func lowercaseSmallCaps() -> Font { with { $0.capitals = $0.capitals == .uppercase ? .all : .lowercase } }
    public func uppercaseSmallCaps() -> Font { with { $0.capitals = $0.capitals == .lowercase ? .all : .uppercase } }
    public func leading(_ leading: Leading) -> Font { with { $0.spacing = leading } }
    /// The same font at a multiple of its size, whatever that is where it is used.
    public func scaled(by factor: CGFloat) -> Font { with { $0.factor *= factor } }
    public func monospacedDigit() -> Font { with { $0.monospacedDigits = true } }

    func resolve(in env: EnvironmentValues) -> ResolvedFont {
        let setting = env.dynamicTypeSize.rawValue
        var font: ResolvedFont
        switch base {
        case .system(let size): font = ResolvedFont(size: size)
        case .style(let style): font = ResolvedFont(size: style.sizes[setting], weight: style == .headline ? 600 : 400)
            // Text styles space their lines a little wider than the font alone.
            let extra = max(0, Self.lineHeights[style]! / style.sizes[3] - 1.193359375)
            // The published line heights are much tighter at accessibility sizes, 40 points for 33-point text.
            font.leading = (env.dynamicTypeSize.isAccessibilitySize ? min(extra, 0.019) : extra) * font.size
        case .custom(let name, let size, let style): font = ResolvedFont(family: name, size: style.map { size * $0.sizes[setting] / $0.sizes[3] } ?? size)
        }
        if let weight { font.weight = weight.value }
        if spacing != .standard { font.leading = max(0, font.leading + (spacing == .loose ? 2 : -2)) }
        if factor != 1 { font.size *= factor; font.leading *= factor }
        font.isItalic = isItalic
        font.design = design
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
    public var design = Font.Design.default
    public var monospacedDigits = false
    /// Extra space between lines.
    public var leading: CGFloat = 0
}
