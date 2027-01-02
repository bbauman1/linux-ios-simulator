// Formulas, extra content for an element, announcements, color names, and features that an app switches for a while.
import CoreGraphics
import Foundation
@_exported import FoundationAdditions

// MARK: Formulas
/// The parts of a formula, for a screen reader. Every kind is an AXMathExpression, so they go into each other.
open class AXMathExpression: NSObject, @unchecked Sendable { public override init() {} }
open class AXMathExpressionNumber: AXMathExpression, @unchecked Sendable {
  public let content: String
  public init(content: String) { self.content = content; super.init() }
}
open class AXMathExpressionIdentifier: AXMathExpression, @unchecked Sendable {
  public let content: String
  public init(content: String) { self.content = content; super.init() }
}
open class AXMathExpressionOperator: AXMathExpression, @unchecked Sendable {
  public let content: String
  public init(content: String) { self.content = content; super.init() }
}
open class AXMathExpressionText: AXMathExpression, @unchecked Sendable {
  public let content: String
  public init(content: String) { self.content = content; super.init() }
}
open class AXMathExpressionFenced: AXMathExpression, @unchecked Sendable {
  public let expressions: [AXMathExpression], openString: String, closeString: String
  public init(expressions: [AXMathExpression], openString: String, closeString: String) { self.expressions = expressions; self.openString = openString; self.closeString = closeString; super.init() }
  public convenience init(expressions: [AXMathExpression], open: String, close: String) { self.init(expressions: expressions, openString: open, closeString: close) }
}
open class AXMathExpressionRow: AXMathExpression, @unchecked Sendable {
  public let expressions: [AXMathExpression]
  public init(expressions: [AXMathExpression]) { self.expressions = expressions; super.init() }
}
open class AXMathExpressionTable: AXMathExpression, @unchecked Sendable {
  public let expressions: [AXMathExpression]
  public init(expressions: [AXMathExpression]) { self.expressions = expressions; super.init() }
}
open class AXMathExpressionTableRow: AXMathExpression, @unchecked Sendable {
  public let expressions: [AXMathExpression]
  public init(expressions: [AXMathExpression]) { self.expressions = expressions; super.init() }
}
open class AXMathExpressionTableCell: AXMathExpression, @unchecked Sendable {
  public let expressions: [AXMathExpression]
  public init(expressions: [AXMathExpression]) { self.expressions = expressions; super.init() }
}
open class AXMathExpressionUnderOver: AXMathExpression, @unchecked Sendable {
  public let baseExpression: AXMathExpression, underExpression: AXMathExpression, overExpression: AXMathExpression
  public init(baseExpression: AXMathExpression, underExpression: AXMathExpression, overExpression: AXMathExpression) { self.baseExpression = baseExpression; self.underExpression = underExpression; self.overExpression = overExpression; super.init() }
}
open class AXMathExpressionFraction: AXMathExpression, @unchecked Sendable {
  public let numeratorExpression: AXMathExpression, denimonatorExpression: AXMathExpression
  public init(numeratorExpression: AXMathExpression, denimonatorExpression: AXMathExpression) { self.numeratorExpression = numeratorExpression; self.denimonatorExpression = denimonatorExpression; super.init() }
}
open class AXMathExpressionMultiscript: AXMathExpression, @unchecked Sendable {
  public let baseExpression: AXMathExpression, prescriptExpressions: [AXMathExpressionSubSuperscript], postscriptExpressions: [AXMathExpressionSubSuperscript]
  public init(baseExpression: AXMathExpression, prescriptExpressions: [AXMathExpressionSubSuperscript], postscriptExpressions: [AXMathExpressionSubSuperscript]) { self.baseExpression = baseExpression; self.prescriptExpressions = prescriptExpressions; self.postscriptExpressions = postscriptExpressions; super.init() }
}
open class AXMathExpressionRoot: AXMathExpression, @unchecked Sendable {
  public let radicandExpressions: [AXMathExpression], rootIndexExpression: AXMathExpression
  public init(radicandExpressions: [AXMathExpression], rootIndexExpression: AXMathExpression) { self.radicandExpressions = radicandExpressions; self.rootIndexExpression = rootIndexExpression; super.init() }
}
open class AXMathExpressionSubSuperscript: AXMathExpression, @unchecked Sendable {
  public let baseExpression: AXMathExpression, subscriptExpressions: [AXMathExpression], superscriptExpressions: [AXMathExpression]
  public init(baseExpression: [AXMathExpression], subscriptExpressions: [AXMathExpression], superscriptExpressions: [AXMathExpression]) { self.baseExpression = baseExpression.count == 1 ? baseExpression[0] : AXMathExpressionRow(expressions: baseExpression); self.subscriptExpressions = subscriptExpressions; self.superscriptExpressions = superscriptExpressions; super.init() }
}

// MARK: Extra content
open class AXCustomContent: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
  public let attributedLabel: NSAttributedString, attributedValue: NSAttributedString
  open var label: String { attributedLabel.string }
  open var value: String { attributedValue.string }
  open var importance = Importance.default
  public init(attributedLabel: NSAttributedString, attributedValue: NSAttributedString) { self.attributedLabel = attributedLabel; self.attributedValue = attributedValue }
  public convenience init(label: String, value: String) { self.init(attributedLabel: NSAttributedString(string: label), attributedValue: NSAttributedString(string: value)) }
  open func copy(with zone: NSZone? = nil) -> Any { let copy = AXCustomContent(attributedLabel: attributedLabel, attributedValue: attributedValue); copy.importance = importance; return copy }
  public static var supportsSecureCoding: Bool { true }
  public required convenience init?(coder: NSCoder) {
    guard let label = coder.decodeObject(of: NSString.self, forKey: "label"), let value = coder.decodeObject(of: NSString.self, forKey: "value") else { return nil }
    self.init(label: label as String, value: value as String); importance = Importance(rawValue: UInt(coder.decodeInteger(forKey: "importance"))) ?? .default
  }
  open func encode(with coder: NSCoder) { coder.encode(label as NSString, forKey: "label"); coder.encode(value as NSString, forKey: "value"); coder.encode(Int(importance.rawValue), forKey: "importance") }
}

// MARK: Announcements
/// Nobody listens, as on an iPhone without VoiceOver. `_lastPosted` lets a test look at what an app says.
extension AccessibilityNotification {
  nonisolated(unsafe) public static var _lastPosted: Any?
  public struct Announcement: @unchecked Sendable {
    let text: AttributedString
    public init(_ announcement: String) { text = AttributedString(announcement) }
    public init(_ announcement: NSAttributedString) { text = AttributedString(announcement.string) }
    public init(_ announcement: AttributedString) { text = announcement }
    @_disfavoredOverload public init(_ announcement: LocalizedStringResource) { text = AttributedString(String(localized: announcement)) }
    public func post() { AccessibilityNotification._lastPosted = String(text.characters) }
  }
  public struct PageScrolled: @unchecked Sendable {
    let text: AttributedString
    public init(_ status: String) { text = AttributedString(status) }
    public init(_ status: NSAttributedString) { text = AttributedString(status.string) }
    public init(_ status: AttributedString) { text = status }
    @_disfavoredOverload public init(_ status: LocalizedStringResource) { text = AttributedString(String(localized: status)) }
    public func post() { AccessibilityNotification._lastPosted = String(text.characters) }
  }
  public struct LayoutChanged: @unchecked Sendable {
    let element: Any?
    public init(_ element: Any? = nil) { self.element = element }
    public func post() { AccessibilityNotification._lastPosted = element }
  }
  public struct ScreenChanged: @unchecked Sendable {
    let element: Any?
    public init(_ element: Any? = nil) { self.element = element }
    public func post() { AccessibilityNotification._lastPosted = element }
  }
}

/// How a screen reader should say a stretch of text.
extension AttributeScopes {
  public var accessibility: AccessibilityAttributes.Type { AccessibilityAttributes.self }
  public struct AccessibilityAttributes: AttributeScope {
    public let accessibilitySpeechAnnouncementPriority: AnnouncementPriorityAttribute
    public let accessibilitySpeechPhoneticNotation: IPANotationAttribute
    public let accessibilitySpeechAdjustedPitch: AdjustedPitchAttribute
    public let accessibilitySpeechIncludesPunctuation: IncludesPunctuationAttribute
    public let accessibilitySpeechSpellsOutCharacters: SpellOutAttribute
    public let accessibilitySpeechAnnouncementsQueued: QueueAnnouncementAttribute
    public let accessibilitySpeechSSML: SpeechSSMLAttribute
    public let accessibilityHeadingLevel: HeadingLevelAttribute
    public let accessibilityTextCustom: TextCustomAttribute
    public let accessibilityTextualContext: TextualContextAttribute
    public let foundation: FoundationAttributes
    public enum SpeechSSMLAttribute: AttributedStringKey { public typealias Value = String; public static let name = "Accessibility.SpeechSSML" }
    public enum TextCustomAttribute: AttributedStringKey { public typealias Value = [String]; public static let name = "Accessibility.TextCustom" }
    public enum HeadingLevelAttribute: CodableAttributedStringKey {
      public enum HeadingLevel: Int, Codable, Hashable, Sendable { case unspecified, h1, h2, h3, h4, h5, h6 }
      public typealias Value = HeadingLevel; public static let name = "Accessibility.HeadingLevel"
    }
    public enum TextualContextAttribute: CodableAttributedStringKey {
      public enum TextualContext: String, Codable, Hashable, Sendable { case console, fileSystem, messaging, narrative, plain, sourceCode, spreadsheet, wordProcessing }
      public typealias Value = TextualContext; public static let name = "Accessibility.TextualContext"
    }
    public enum AnnouncementPriorityAttribute: AttributedStringKey {
      public enum AnnouncementPriority: Int, Hashable, Sendable { case low, `default`, high }
      public typealias Value = AnnouncementPriority; public static let name = "Accessibility.AnnouncementPriority"
    }
    public enum IPANotationAttribute: AttributedStringKey { public typealias Value = String; public static let name = "Accessibility.PhoneticNotation" }
    public enum AdjustedPitchAttribute: AttributedStringKey { public typealias Value = Double; public static let name = "Accessibility.AdjustedPitch" }
    public enum IncludesPunctuationAttribute: AttributedStringKey { public typealias Value = Bool; public static let name = "Accessibility.IncludesPunctuation" }
    public enum SpellOutAttribute: AttributedStringKey { public typealias Value = Bool; public static let name = "Accessibility.SpellsOutCharacters" }
    public enum QueueAnnouncementAttribute: AttributedStringKey { public typealias Value = Bool; public static let name = "Accessibility.AnnouncementsQueued" }
  }
}
extension AttributeDynamicLookup {
  public subscript<T: AttributedStringKey>(dynamicMember keyPath: KeyPath<AttributeScopes.AccessibilityAttributes, T>) -> T { self[T.self] }
}

// MARK: The name of a color
/// A name in words, such as "dark blue" or "light gray". The words are ours: Apple doesn't publish its own.
public func AXNameFromColor(_ color: CGColor) -> String {
  guard let rgb = color.converted(to: CGColorSpace(name: CGColorSpace.sRGB)!, intent: .defaultIntent, options: nil)?.components, rgb.count >= 3 else { return "" }
  if rgb.count > 3, rgb[3] == 0 { return "transparent" }
  let (r, g, b) = (Double(rgb[0]), Double(rgb[1]), Double(rgb[2])), high = max(r, g, b), low = min(r, g, b), range = high - low
  // The limits fit the names that Apple's simulator gives to 27 colors.
  let light = 0.2126 * r + 0.7152 * g + 0.0722 * b, strength = high == 0 ? 0 : range / high
  let shade = light < 0.09 ? "very dark " : light < 0.32 ? "dark " : light > 0.91 ? "very light " : light > 0.8 ? "light " : ""
  if strength < 0.1 || range < 0.04 { return light < 0.06 ? "black" : light > 0.97 ? "white" : shade + "gray" }
  if high < 0.1 { return "black" }
  let hue = ((high == r ? (g - b) / range : high == g ? 2 + (b - r) / range : 4 + (r - g) / range) * 60 + 360).truncatingRemainder(dividingBy: 360)
  if hue >= 12, hue < 48, light < 0.4 { return light < 0.2 ? "dark brown" : "brown" }
  if hue >= 325 || hue < 12, light > 0.7 { return "pink" }
  let name = switch hue {
  case ..<15: "red"; case ..<45: "orange"; case ..<75: "yellow"; case ..<135: "green"; case ..<165: "spring green"; case ..<195: "cyan"; case ..<225: "azure"; case ..<255: "blue"; case ..<285: "purple"
  case ..<315: "magenta"; case ..<345: "magenta pink"; default: "red"
  }
  return shade + (strength > 0.85 && light > 0.65 ? "vibrant " : "") + name
}

// MARK: Features for a while
/// An app with Apple's permission can switch assistive features on. There is no such permission here, so it is told so.
open class AXFeatureOverrideSession: NSObject, @unchecked Sendable {}
open class AXFeatureOverrideSessionManager: NSObject, @unchecked Sendable {
  public static let sharedInstance = AXFeatureOverrideSessionManager()
  open func beginOverrideSession(enabling enabled: AXFeatureOverrideSession.Options = [], disabling disabled: AXFeatureOverrideSession.Options = []) throws -> AXFeatureOverrideSession { throw AXFeatureOverrideSessionError(.appNotEntitled) }
  open func end(_ session: AXFeatureOverrideSession) throws { throw AXFeatureOverrideSessionError(.overrideNotFoundForUUID) }
}
