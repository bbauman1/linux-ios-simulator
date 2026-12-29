import Foundation

public struct Font: Hashable, Sendable {
    public enum TextStyle: CaseIterable, Hashable, Sendable {
        case largeTitle, title, title2, title3, headline, subheadline, body, callout, footnote, caption, caption2
        /// Size at the default Dynamic Type setting, from the Human Interface Guidelines.
        var size: CGFloat {
            switch self {
            case .largeTitle: return 34
            case .title: return 28
            case .title2: return 22
            case .title3: return 20
            case .headline, .body: return 17
            case .callout: return 16
            case .subheadline: return 15
            case .footnote: return 13
            case .caption: return 12
            case .caption2: return 11
            }
        }
    }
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

    public static func system(size: CGFloat, weight: Weight? = nil, design: Design? = nil) -> Font { Font(base: .system(size), design: design ?? .default, weight: weight) }
    public static func system(_ style: TextStyle, design: Design? = nil, weight: Weight? = nil) -> Font { Font(base: .style(style), design: design ?? .default, weight: weight) }
    public static func custom(_ name: String, size: CGFloat) -> Font { Font(base: .custom(name, size, relativeTo: .body)) }
    public static func custom(_ name: String, size: CGFloat, relativeTo style: TextStyle) -> Font { Font(base: .custom(name, size, relativeTo: style)) }
    public static func custom(_ name: String, fixedSize: CGFloat) -> Font { Font(base: .custom(name, fixedSize, relativeTo: nil)) }
    public static let largeTitle = system(.largeTitle), title = system(.title), title2 = system(.title2), title3 = system(.title3)
    public static let headline = system(.headline), subheadline = system(.subheadline), body = system(.body), callout = system(.callout)
    public static let footnote = system(.footnote), caption = system(.caption), caption2 = system(.caption2)

    private func with(_ change: (inout Font) -> Void) -> Font { var copy = self; change(&copy); return copy }
    public func weight(_ weight: Weight) -> Font { with { $0.weight = weight } }
    public func bold() -> Font { weight(.bold) }
    public func italic() -> Font { with { $0.isItalic = true } }
    public func monospaced() -> Font { with { $0.design = .monospaced } }
    public func monospacedDigit() -> Font { with { $0.monospacedDigits = true } }

    func resolve(in env: EnvironmentValues) -> ResolvedFont {
        // Body sizes from the Human Interface Guidelines. Other styles scale by the same ratio,
        // which is only approximate.
        let bodySizes: [CGFloat] = [14, 15, 16, 17, 19, 21, 23, 28, 33, 40, 47, 53]
        let scale = bodySizes[env.dynamicTypeSize.rawValue] / 17
        var font: ResolvedFont
        switch base {
        case .system(let size): font = ResolvedFont(size: size)
        case .style(let style): font = ResolvedFont(size: (style.size * scale).rounded(), weight: style == .headline ? 600 : 400)
        case .custom(let name, let size, let style): font = ResolvedFont(family: name, size: style == nil ? size : size * scale)
        }
        if let weight { font.weight = weight.value }
        font.isItalic = isItalic
        font.design = design
        font.monospacedDigits = monospacedDigits
        return font
    }
}

@_spi(Host) public struct ResolvedFont: Hashable, Sendable {
    /// Nil for the system font.
    public var family: String?
    public var size: CGFloat
    public var weight: Double = 400
    public var isItalic = false
    public var design = Font.Design.default
    public var monospacedDigits = false
}
