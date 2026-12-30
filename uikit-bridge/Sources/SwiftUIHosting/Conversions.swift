import Foundation
@_implementationOnly import SimRender
@_spi(Host) import SwiftUI
import UIKit
// SwiftUI values made from UIKit ones, and the other way round.

/// SwiftUI looks up named colors when it draws, with the appearance at that moment. UIKit's dynamic colors pass through there
/// under a name that spells out both of their values.
enum DynamicColor {
    static let prefix = "_UIColor:"
    static let install: Void = {
        SwiftUI.Color.lookUp = { name, isDark in
            name.hasPrefix(prefix) ? parse(name, isDark) : MainActor.assumeIsolated { Shared.drawing(isDark: isDark).assets.color(name, isDark: isDark) }
        }
    }()
    static func parse(_ name: String, _ isDark: Bool) -> SwiftUI.Color.Resolved? {
        let v = name.dropFirst(prefix.count).split(separator: ",").compactMap { Float($0) }, i = isDark ? 4 : 0
        return v.count == 8 ? .init(red: v[i], green: v[i + 1], blue: v[i + 2], opacity: v[i + 3]) : nil
    }
    static func parts(_ c: UIColor, _ style: UIUserInterfaceStyle) -> [Double] {
        var (r, g, b, a) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0))
        c.resolvedColor(with: UITraitCollection(userInterfaceStyle: style)).getRed(&r, green: &g, blue: &b, alpha: &a)
        return [r, g, b, a].map { Double($0) }
    }
}
extension SwiftUI.Color {
    public init(uiColor color: UIColor) {
        let light = DynamicColor.parts(color, .light), dark = DynamicColor.parts(color, .dark)
        if light == dark { self.init(red: light[0], green: light[1], blue: light[2], opacity: light[3]); return }
        _ = DynamicColor.install
        self.init(DynamicColor.prefix + (light + dark).map { String(Float($0)) }.joined(separator: ","))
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
            return UIColor(red: CGFloat(c.red), green: CGFloat(c.green), blue: CGFloat(c.blue), alpha: CGFloat(c.opacity))
        }
    }
}

extension Font {
    public init(_ font: UIFont) {
        let d = font.fontDescriptor, size = font.pointSize
        let value = sr_font_weight(OpaquePointer(font._simRef))
        let weight = [Weight.ultraLight, .thin, .light, .regular, .medium, .semibold, .bold, .heavy, .black].min { abs($0.value - value) < abs($1.value - value) }!
        if d.withDesign(.default) == nil {
            self = Font.custom(font.familyName, fixedSize: size).weight(weight)
        } else {
            func has(_ design: UIFontDescriptor.SystemDesign) -> Bool { d.withDesign(design).map { UIFont(descriptor: $0, size: size).familyName == font.familyName } ?? false }
            self = Font.system(size: size, weight: weight, design: has(.default) ? .default : has(.monospaced) ? .monospaced : has(.serif) ? .serif : .rounded)
        }
        if d.symbolicTraits.contains(.traitItalic) { self = italic() }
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
            func line(_ s: NSUnderlineStyle) -> Text.LineStyle? { s.rawValue == 0 ? nil : .single }
            fill(From.FontAttribute.self, To.FontAttribute.self) { Font($0) }
            fill(From.ForegroundColorAttribute.self, To.ForegroundColorAttribute.self) { Color(uiColor: $0) }
            fill(From.BackgroundColorAttribute.self, To.BackgroundColorAttribute.self) { Color(uiColor: $0) }
            fill(From.KernAttribute.self, To.KerningAttribute.self) { $0 }
            fill(From.UnderlineStyleAttribute.self, To.UnderlineStyleAttribute.self, line)
            fill(From.StrikethroughStyleAttribute.self, To.StrikethroughStyleAttribute.self, line)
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
        let kinds: [UIKeyboardType: KeyboardKind] = [.emailAddress: .email, .URL: .url, .webSearch: .url, .numberPad: .number, .asciiCapableNumberPad: .number, .decimalPad: .decimal, .phonePad: .phone]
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
