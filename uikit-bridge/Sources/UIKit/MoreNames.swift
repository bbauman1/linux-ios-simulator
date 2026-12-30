// Small names that Swift spells differently. Both routes, stock Swift and our own compiler, build this file.
import CoreGraphics
import Foundation

private func text(_ v: [CGFloat], _ open: String = "{", _ close: String = "}") -> String { open + v.map { v in v == v.rounded() && abs(v) < 1e15 ? String(Int(v)) : "\(v)" }.joined(separator: ", ") + close }
/// The numbers in the text, whatever is around them. All zeros if there are too few.
private func numbers(_ s: String, _ n: Int) -> [CGFloat] {
    let found = s.split { "{}[], \t\n".contains($0) }.prefix(n).map { Double($0) }
    return found.count == n && !found.contains(nil) ? found.map { CGFloat($0!) } : [CGFloat](repeating: 0, count: n)
}
extension NSCoder {
    public class func string(for point: CGPoint) -> String { text([point.x, point.y]) }
    public class func string(for vector: CGVector) -> String { text([vector.dx, vector.dy]) }
    public class func string(for size: CGSize) -> String { text([size.width, size.height]) }
    public class func string(for rect: CGRect) -> String { "{" + text([rect.origin.x, rect.origin.y]) + ", " + text([rect.size.width, rect.size.height]) + "}" }
    public class func string(for t: CGAffineTransform) -> String { text([t.a, t.b, t.c, t.d, t.tx, t.ty], "[", "]") }
    public class func string(for insets: UIEdgeInsets) -> String { text([insets.top, insets.left, insets.bottom, insets.right]) }
    public class func string(for insets: NSDirectionalEdgeInsets) -> String { text([insets.top, insets.leading, insets.bottom, insets.trailing]) }
    public class func string(for offset: UIOffset) -> String { text([offset.horizontal, offset.vertical]) }
    public class func cgPoint(for string: String) -> CGPoint { let v = numbers(string, 2); return CGPoint(x: v[0], y: v[1]) }
    public class func cgVector(for string: String) -> CGVector { let v = numbers(string, 2); return CGVector(dx: v[0], dy: v[1]) }
    public class func cgSize(for string: String) -> CGSize { let v = numbers(string, 2); return CGSize(width: v[0], height: v[1]) }
    public class func cgRect(for string: String) -> CGRect { let v = numbers(string, 4); return CGRect(x: v[0], y: v[1], width: v[2], height: v[3]) }
    public class func cgAffineTransform(for string: String) -> CGAffineTransform { let v = numbers(string, 6); return CGAffineTransform(a: v[0], b: v[1], c: v[2], d: v[3], tx: v[4], ty: v[5]) }
    public class func uiEdgeInsets(for string: String) -> UIEdgeInsets { let v = numbers(string, 4); return UIEdgeInsets(top: v[0], left: v[1], bottom: v[2], right: v[3]) }
    public class func nsDirectionalEdgeInsets(for string: String) -> NSDirectionalEdgeInsets { let v = numbers(string, 4); return NSDirectionalEdgeInsets(top: v[0], leading: v[1], bottom: v[2], trailing: v[3]) }
    public class func uiOffset(for string: String) -> UIOffset { let v = numbers(string, 2); return UIOffset(horizontal: v[0], vertical: v[1]) }
}
extension NSAttributedString.Key {
    public static let accessibilitySpeechPunctuation = NSAttributedString.Key("UIAccessibilitySpeechAttributePunctuation")
    public static let accessibilitySpeechLanguage = NSAttributedString.Key("UIAccessibilitySpeechAttributeLanguage")
    public static let accessibilitySpeechPitch = NSAttributedString.Key("UIAccessibilitySpeechAttributePitch")
    public static let accessibilitySpeechQueueAnnouncement = NSAttributedString.Key("UIAccessibilitySpeechAttributeQueueAnnouncement")
    public static let accessibilitySpeechIPANotation = NSAttributedString.Key("UIAccessibilitySpeechAttributeIPANotation")
    public static let accessibilitySpeechSpellOut = NSAttributedString.Key("UIAccessibilitySpeechAttributeSpellOut")
    public static let accessibilitySpeechAnnouncementPriority = NSAttributedString.Key("UIAccessibilitySpeechAttributeAnnouncementPriority")
    public static let accessibilityTextHeadingLevel = NSAttributedString.Key("UIAccessibilityTextAttributeHeadingLevel")
    public static let accessibilityTextCustom = NSAttributedString.Key("UIAccessibilityTextAttributeCustom")
    public static let accessibilityTextualContext = NSAttributedString.Key("UIAccessibilityTextAttributeContext")
}
extension NSAttributedString {
    public struct TextEffectStyle: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
        public static let letterpressStyle = TextEffectStyle("_UIKitNewLetterpressStyle")
    }
    /// Text on a coloured ground. The values are for `.textHighlightStyle` and `.textHighlightColorScheme`.
    public struct TextHighlightStyle: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
        public static let `default` = TextHighlightStyle("NSTextHighlightStyleDefault")
    }
    public struct TextHighlightColorScheme: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
        public static let `default` = TextHighlightColorScheme("NSTextHighlightColorSchemeDefault")
        public static let purple = TextHighlightColorScheme("NSTextHighlightColorSchemePurple")
        public static let pink = TextHighlightColorScheme("NSTextHighlightColorSchemePink")
        public static let orange = TextHighlightColorScheme("NSTextHighlightColorSchemeOrange")
        public static let mint = TextHighlightColorScheme("NSTextHighlightColorSchemeMint")
        public static let blue = TextHighlightColorScheme("NSTextHighlightColorSchemeBlue")
    }
}
extension UIConfigurationColorTransformer {
    public static let grayscale = UIConfigurationColorTransformer { color in
        UIColor { traits in
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            color.resolvedColor(with: traits).getRed(&r, green: &g, blue: &b, alpha: &a)
            return UIColor(white: 0.2126 * r + 0.7152 * g + 0.0722 * b, alpha: a)
        }
    }
    public static let preferredTint = UIConfigurationColorTransformer { _ in .tintColor }
    public static let monochromeTint = UIConfigurationColorTransformer { _ in .tintColor }
}
extension UIWindow.Level {
    public static func + (a: Self, b: CGFloat) -> Self { Self(rawValue: a.rawValue + b) }
    public static func - (a: Self, b: CGFloat) -> Self { Self(rawValue: a.rawValue - b) }
    public static func += (a: inout Self, b: CGFloat) { a = a + b }
    public static func -= (a: inout Self, b: CGFloat) { a = a - b }
}
extension NSTextAttachment {
    /// The character that stands for an attachment in text
    public static var character: Int { 0xFFFC }
}

// Numbers of font features, which apps get from Core Text through UIKit
public let kNumberSpacingType = 6, kMonospacedNumbersSelector = 0, kProportionalNumbersSelector = 1
public let kNumberCaseType = 21, kLowerCaseNumbersSelector = 0, kUpperCaseNumbersSelector = 1
public let kStylisticAlternativesType = 35, kStylisticAltOneOnSelector = 2, kStylisticAltTwoOnSelector = 4, kStylisticAltThreeOnSelector = 6
public let kStylisticAltFourOnSelector = 8, kStylisticAltFiveOnSelector = 10, kStylisticAltSixOnSelector = 12, kStylisticAltSevenOnSelector = 14
