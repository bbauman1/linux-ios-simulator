import CoreText
import Foundation
@_implementationOnly import SimRender
@_spi(Host) import SwiftUI
import UIKit
// SwiftUI values made from UIKit ones, and the other way round.

/// SwiftUI looks up the app's named colors when it draws, with the appearance at that moment.
enum NamedColors {
    static let install: Void = {
        SwiftUI.Color.lookUp = { name, isDark in MainActor.assumeIsolated { Shared.drawing(isDark: isDark).assets.color(name, isDark: isDark) } }
    }()
}
extension SwiftUI.Color {
    /// UIKit's dynamic colors keep their values for light and dark screens and for sheets on dark ones.
    public init(uiColor color: UIColor) {
        func value(_ style: UIUserInterfaceStyle, _ level: UIUserInterfaceLevel) -> Resolved {
            var (r, g, b, a) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0))
            let traits = UITraitCollection(traitsFrom: [UITraitCollection(userInterfaceStyle: style), UITraitCollection(userInterfaceLevel: level)])
            color.resolvedColor(with: traits).getRed(&r, green: &g, blue: &b, alpha: &a)
            return Resolved(red: Float(r), green: Float(g), blue: Float(b), opacity: Float(a))
        }
        let light = value(.light, .base), dark = value(.dark, .base), raised = value(.dark, .elevated)
        if light == dark, light == raised { self.init(red: Double(light.red), green: Double(light.green), blue: Double(light.blue), opacity: Double(light.opacity)) }
        else { self.init(light: light, dark: dark, elevated: raised) }
    }
    // As with Xcode, `Color(.label)` means the app's own color of that name if there is one.
    @_disfavoredOverload public init(_ color: UIColor) { self.init(uiColor: color) }
}
extension UIColor {
    public convenience init(_ color: SwiftUI.Color) {
        self.init { traits in
            var env = EnvironmentValues()
            env.colorScheme = traits.userInterfaceStyle == .dark ? .dark : .light
            let c = color.resolve(in: env)
            func shown(_ v: Float) -> CGFloat { CGFloat(min(max(v, 0), 1)) }
            return UIColor(red: shown(c.red), green: shown(c.green), blue: shown(c.blue), alpha: CGFloat(c.opacity))
        }
    }
}

extension Font {
    public init(_ font: CTFont) { self.init(font._uiFont) }
    public init(_ font: UIFont) {
        let d = font.fontDescriptor, size = font.pointSize
        let value = sr_font_weight(OpaquePointer(font._simRef))
        let weight = [Weight.ultraLight, .thin, .light, .regular, .medium, .semibold, .bold, .heavy, .black].min { abs($0.value - value) < abs($1.value - value) }!
        if d.withDesign(.default) == nil {
            self = Font.custom(font.familyName, fixedSize: size).weight(weight)
        } else {
            func has(_ design: UIFontDescriptor.SystemDesign) -> Bool { d.withDesign(design).map { UIFont(descriptor: $0, size: size).familyName == font.familyName } ?? false }
            let traits = d.symbolicTraits, width: Font.Width = traits.contains(.traitCondensed) ? (font.familyName == UIFont.systemFont(ofSize: size, weight: .regular, width: .compressed).familyName ? .compressed : .condensed) : traits.contains(.traitExpanded) ? .expanded : .standard
            if width != .standard { self = Font.system(size: size, weight: weight).width(width) } else { self = Font.system(size: size, weight: weight, design: has(.default) ? .default : has(.monospaced) ? .monospaced : has(.serif) ? .serif : .rounded) }
        }
        if d.symbolicTraits.contains(.traitItalic) { self = italic() }
        // A font made for a text style keeps that style's line distance here, also at another size.
        if let name = d.object(forKey: .textStyle) as? String, let style = Self.styles[UIFont.TextStyle(rawValue: name)] { self = linesLike(style) }
    }
    private static let styles: [UIFont.TextStyle: TextStyle] = [
        .largeTitle: .largeTitle, .title1: .title, .title2: .title2, .title3: .title3, .headline: .headline, .subheadline: .subheadline,
        .body: .body, .callout: .callout, .footnote: .footnote, .caption1: .caption, .caption2: .caption2]
}

extension Font.Resolved {
    public var ctFont: CTFont {
        let weights: [(Double, UIFont.Weight)] = [(100, .ultraLight), (200, .thin), (300, .light), (400, .regular), (500, .medium), (600, .semibold), (700, .bold), (800, .heavy), (900, .black)]
        let weight = weights.min { abs($0.0 - font.weight) < abs($1.0 - font.weight) }!.1
        var result: UIFont
        if let own = font.family.flatMap({ UIFont(name: $0, size: font.size) }) {
            result = own
            if isBold, let bold = own.fontDescriptor.withSymbolicTraits(own.fontDescriptor.symbolicTraits.union(.traitBold)) { result = UIFont(descriptor: bold, size: font.size) }
        } else {
            result = font.width != 0 && font.design == .default ? .systemFont(ofSize: font.size, weight: weight, width: UIFont.Width(font.width)) : font.monospacedDigits ? .monospacedDigitSystemFont(ofSize: font.size, weight: weight) : .systemFont(ofSize: font.size, weight: weight)
            let design: UIFontDescriptor.SystemDesign = switch font.design { case .default: .default; case .serif: .serif; case .rounded: .rounded; case .monospaced: .monospaced }
            if design != .default, let other = result.fontDescriptor.withDesign(design) { result = UIFont(descriptor: other, size: font.size) }
        }
        if font.isItalic, let italic = result.fontDescriptor.withSymbolicTraits(result.fontDescriptor.symbolicTraits.union(.traitItalic)) { result = UIFont(descriptor: italic, size: font.size) }
        return result._ctFont
    }
}

/// `attributed.foregroundColor = .red` sets UIKit's attribute where both are imported, also in a string for `Text`. SwiftUI's own win.
enum TextAttributes {
    static let install: Void = {
        Text.translateAttributes = { given in
            typealias From = AttributeScopes.UIKitAttributes
            typealias To = AttributeScopes.SwiftUIAttributes
            var c = given
            func fill<A: AttributedStringKey, B: AttributedStringKey>(_ from: A.Type, _ to: B.Type, _ convert: (A.Value) -> B.Value?) {
                if given[to] == nil, let v = given[from] { c[to] = convert(v) }
            }
            fill(From.FontAttribute.self, To.FontAttribute.self) { Font($0) }
            fill(From.ForegroundColorAttribute.self, To.ForegroundColorAttribute.self) { Color(uiColor: $0) }
            fill(From.BackgroundColorAttribute.self, To.BackgroundColorAttribute.self) { Color(uiColor: $0) }
            fill(From.KernAttribute.self, To.KerningAttribute.self) { $0 }
            fill(From.UnderlineStyleAttribute.self, To.UnderlineStyleAttribute.self) { Text.LineStyle(nsUnderlineStyle: $0) }
            fill(From.StrikethroughStyleAttribute.self, To.StrikethroughStyleAttribute.self) { Text.LineStyle(nsUnderlineStyle: $0) }
            fill(From.BaselineOffsetAttribute.self, To.BaselineOffsetAttribute.self) { $0 }
            return c
        }
    }()
}

/// The pixels are copied once for each UIImage, not once for each time a view asks.
private final class ImageCache: @unchecked Sendable {
    static let shared = ImageCache()
    private struct Entry { weak var key: UIImage?; let image: SwiftUI.Image }
    private var entries: [ObjectIdentifier: Entry] = [:], limit = 64
    private let lock = NSLock()
    func image(_ i: UIImage) -> SwiftUI.Image? {
        lock.lock(); defer { lock.unlock() }
        if let e = entries[ObjectIdentifier(i)], e.key === i { return e.image }
        guard let cg = i.cgImage else { return nil }
        var made = SwiftUI.Image(decorative: cg, scale: i.scale)
        switch i.renderingMode {
        case .alwaysTemplate: made = made.renderingMode(.template)
        case .alwaysOriginal: made = made.renderingMode(.original)
        default: if i.isSymbolImage { made = made.renderingMode(.template) }
        }
        if entries.count >= limit { entries = entries.filter { $0.value.key != nil }; limit = max(64, entries.count * 2) }
        entries[ObjectIdentifier(i)] = Entry(key: i, image: made)
        return made
    }
}
extension SwiftUI.Image {
    nonisolated public init(uiImage: UIImage) { self = ImageCache.shared.image(uiImage) ?? SwiftUI.Image("") }
}

extension ColorScheme {
    public init?(_ style: UIUserInterfaceStyle) {
        switch style { case .light: self = .light; case .dark: self = .dark; default: return nil }
    }
}
extension UIUserInterfaceStyle {
    public init(_ scheme: ColorScheme?) { self = scheme.map { $0 == .dark ? .dark : .light } ?? .unspecified }
}
extension UIAccessibilityContrast {
    public init(_ contrast: ColorSchemeContrast?) { self = contrast.map { $0 == .increased ? .high : .normal } ?? .unspecified }
}
extension ColorSchemeContrast {
    public init?(_ contrast: UIAccessibilityContrast) {
        switch contrast { case .normal: self = .standard; case .high: self = .increased; default: return nil }
    }
}
extension UILegibilityWeight {
    public init(_ weight: LegibilityWeight?) { self = weight.map { $0 == .bold ? .bold : .regular } ?? .unspecified }
}
extension LegibilityWeight {
    public init?(_ weight: UILegibilityWeight) {
        switch weight { case .regular: self = .regular; case .bold: self = .bold; default: return nil }
    }
}
private let categories: [(UIContentSizeCategory, DynamicTypeSize)] = [
    (.extraSmall, .xSmall), (.small, .small), (.medium, .medium), (.large, .large), (.extraLarge, .xLarge), (.extraExtraLarge, .xxLarge), (.extraExtraExtraLarge, .xxxLarge),
    (.accessibilityMedium, .accessibility1), (.accessibilityLarge, .accessibility2), (.accessibilityExtraLarge, .accessibility3),
    (.accessibilityExtraExtraLarge, .accessibility4), (.accessibilityExtraExtraExtraLarge, .accessibility5),
]
extension DynamicTypeSize {
    public init?(_ category: UIContentSizeCategory) {
        guard let s = categories.first(where: { $0.0 == category })?.1 else { return nil }
        self = s
    }
}
extension UIContentSizeCategory {
    public init(_ size: DynamicTypeSize?) { self = categories.first { $0.1 == size }?.0 ?? .unspecified }
}

extension View {
    nonisolated public func keyboardType(_ type: UIKeyboardType) -> some View {
        let kinds: [UIKeyboardType: KeyboardKind] = [.emailAddress: .email, .URL: .url, .webSearch: .web, .twitter: .twitter, .numbersAndPunctuation: .punctuation, .numberPad: .number, .asciiCapableNumberPad: .number, .decimalPad: .decimal, .phonePad: .phone]
        return keyboardKind(kinds[type] ?? .text)
    }
    /// Taken for compatibility: nothing is filled in by itself.
    nonisolated public func textContentType(_ type: UITextContentType?) -> some View { self }
    public func autocapitalization(_ style: UITextAutocapitalizationType) -> some View {
        textInputAutocapitalization(style == .none ? .never : style == .words ? .words : style == .allCharacters ? .characters : .sentences)
    }
}
extension TextInputAutocapitalization {
    public init?(_ type: UITextAutocapitalizationType) {
        switch type {
        case .none: self = .never
        case .words: self = .words
        case .sentences: self = .sentences
        case .allCharacters: self = .characters
        default: return nil
        }
    }
}
extension ProjectionTransform {
    /// Leaves out the third row and column, since views are flat.
    public init(_ m: CATransform3D) {
        self.init()
        (m11, m12, m13) = (m.m11, m.m12, m.m14)
        (m21, m22, m23) = (m.m21, m.m22, m.m24)
        (m31, m32, m33) = (m.m41, m.m42, m.m44)
    }
}
extension EdgeInsets {
    public init(_ insets: NSDirectionalEdgeInsets) { self.init(top: insets.top, leading: insets.leading, bottom: insets.bottom, trailing: insets.trailing) }
}
extension NSDirectionalEdgeInsets {
    public init(_ insets: EdgeInsets) { self.init(top: insets.top, leading: insets.leading, bottom: insets.bottom, trailing: insets.trailing) }
}
extension Text.LineStyle {
    /// Nil for no line at all.
    public init?(nsUnderlineStyle style: NSUnderlineStyle) {
        let patterns: [Int: Pattern] = [0x100: .dot, 0x200: .dash, 0x300: .dashDot, 0x400: .dashDotDot]
        guard style.rawValue != 0 else { return nil }
        self.init(pattern: patterns[style.rawValue & 0x700] ?? .solid)
    }
}
extension NSUnderlineStyle {
    /// A single line with the pattern
    public init(_ style: Text.LineStyle) {
        let patterns: [Text.LineStyle.Pattern: Int] = [.dot: 0x100, .dash: 0x200, .dashDot: 0x300, .dashDotDot: 0x400]
        self.init(rawValue: 1 | (patterns[style._pattern] ?? 0))
    }
}
extension UserInterfaceSizeClass {
    /// Nil if UIKit doesn't say.
    public init?(_ uiUserInterfaceSizeClass: UIUserInterfaceSizeClass) {
        switch uiUserInterfaceSizeClass { case .compact: self = .compact; case .regular: self = .regular; default: return nil }
    }
}
extension UIUserInterfaceSizeClass {
    public init(_ sizeClass: UserInterfaceSizeClass?) { self = sizeClass.map { $0 == .compact ? .compact : .regular } ?? .unspecified }
}
extension LayoutDirection {
    public init?(_ uiLayoutDirection: UITraitEnvironmentLayoutDirection) {
        switch uiLayoutDirection { case .leftToRight: self = .leftToRight; case .rightToLeft: self = .rightToLeft; default: return nil }
    }
}
extension UITraitEnvironmentLayoutDirection {
    public init(_ layoutDirection: LayoutDirection) { self = layoutDirection == .rightToLeft ? .rightToLeft : .leftToRight }
}
extension ContentSizeCategory {
    public init?(_ uiSizeCategory: UIContentSizeCategory) {
        guard let size = DynamicTypeSize(uiSizeCategory), let place = DynamicTypeSize.allCases.firstIndex(of: size) else { return nil }
        self = Self.allCases[place]
    }
}
extension UIContentSizeCategory {
    public init(_ sizeCategory: ContentSizeCategory?) {
        self = sizeCategory.flatMap { size in ContentSizeCategory.allCases.firstIndex(of: size) }.map { UIContentSizeCategory(DynamicTypeSize.allCases[$0]) } ?? .unspecified
    }
}
