// Attributes that UIKit adds to Swift's AttributedString, and conversions to and from NSAttributedString.

extension AttributeScopes {
    public var uiKit: UIKitAttributes.Type { UIKitAttributes.self }
    public struct UIKitAttributes: AttributeScope {
        public let font: FontAttribute
        public let foregroundColor: ForegroundColorAttribute
        public let backgroundColor: BackgroundColorAttribute
        public let kern: KernAttribute
        public let underlineStyle: UnderlineStyleAttribute
        public let underlineColor: UnderlineColorAttribute
        public let strikethroughColor: StrikethroughColorAttribute
        public let strikethroughStyle: StrikethroughStyleAttribute
        public let baselineOffset: BaselineOffsetAttribute
        public let paragraphStyle: ParagraphStyleAttribute
        public let foundation: FoundationAttributes
        public enum FontAttribute: AttributedStringKey { public typealias Value = UIFont; public static let name = NSAttributedString.Key.font.rawValue }
        public enum ForegroundColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = NSAttributedString.Key.foregroundColor.rawValue }
        public enum BackgroundColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = NSAttributedString.Key.backgroundColor.rawValue }
        public enum KernAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = NSAttributedString.Key.kern.rawValue }
        public enum UnderlineStyleAttribute: AttributedStringKey { public typealias Value = NSUnderlineStyle; public static let name = NSAttributedString.Key.underlineStyle.rawValue }
        public enum UnderlineColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = NSAttributedString.Key.underlineColor.rawValue }
        public enum StrikethroughColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = NSAttributedString.Key.strikethroughColor.rawValue }
        public enum StrikethroughStyleAttribute: AttributedStringKey { public typealias Value = NSUnderlineStyle; public static let name = NSAttributedString.Key.strikethroughStyle.rawValue }
        public enum BaselineOffsetAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = NSAttributedString.Key.baselineOffset.rawValue }
        public enum ParagraphStyleAttribute: AttributedStringKey { public typealias Value = NSParagraphStyle; public static let name = NSAttributedString.Key.paragraphStyle.rawValue }
    }
}
extension AttributeDynamicLookup {
    @_disfavoredOverload public subscript<T: AttributedStringKey>(dynamicMember keyPath: KeyPath<AttributeScopes.UIKitAttributes, T>) -> T { self[T.self] }
}
private typealias _U = AttributeScopes.UIKitAttributes
private let _link = NSAttributedString.Key(rawValue: "NSLink")
func _dictionary(_ c: AttributeContainer) -> [NSAttributedString.Key: Any] {
    var d: [NSAttributedString.Key: Any] = [:]
    d[.font] = c[_U.FontAttribute.self]
    d[.foregroundColor] = c[_U.ForegroundColorAttribute.self]
    d[.backgroundColor] = c[_U.BackgroundColorAttribute.self]
    d[.kern] = c[_U.KernAttribute.self]
    d[.underlineStyle] = c[_U.UnderlineStyleAttribute.self]?.rawValue
    d[.underlineColor] = c[_U.UnderlineColorAttribute.self]
    d[.strikethroughColor] = c[_U.StrikethroughColorAttribute.self]
    d[.strikethroughStyle] = c[_U.StrikethroughStyleAttribute.self]?.rawValue
    d[.baselineOffset] = c[_U.BaselineOffsetAttribute.self]
    d[.paragraphStyle] = c[_U.ParagraphStyleAttribute.self]
    d[_link] = c[AttributeScopes.FoundationAttributes.LinkAttribute.self]
    d[.languageIdentifier] = c[AttributeScopes.FoundationAttributes.LanguageIdentifierAttribute.self]
    return d
}
func _container(_ d: [NSAttributedString.Key: Any]) -> AttributeContainer {
    var c = AttributeContainer()
    func number(_ k: NSAttributedString.Key) -> CGFloat? { (d[k] as? CGFloat) ?? (d[k] as? Double).map { CGFloat($0) } ?? (d[k] as? Int).map { CGFloat($0) } }
    func style(_ k: NSAttributedString.Key) -> NSUnderlineStyle? { (d[k] as? NSUnderlineStyle) ?? number(k).map { NSUnderlineStyle(rawValue: Int($0)) } }
    c[_U.FontAttribute.self] = d[.font] as? UIFont
    c[_U.ForegroundColorAttribute.self] = d[.foregroundColor] as? UIColor
    c[_U.BackgroundColorAttribute.self] = d[.backgroundColor] as? UIColor
    c[_U.KernAttribute.self] = number(.kern)
    c[_U.UnderlineStyleAttribute.self] = style(.underlineStyle)
    c[_U.UnderlineColorAttribute.self] = d[.underlineColor] as? UIColor
    c[_U.StrikethroughColorAttribute.self] = d[.strikethroughColor] as? UIColor
    c[_U.StrikethroughStyleAttribute.self] = style(.strikethroughStyle)
    c[_U.BaselineOffsetAttribute.self] = number(.baselineOffset)
    c[_U.ParagraphStyleAttribute.self] = d[.paragraphStyle] as? NSParagraphStyle
    c[AttributeScopes.FoundationAttributes.LinkAttribute.self] = d[_link] as? URL
    c[AttributeScopes.FoundationAttributes.LanguageIdentifierAttribute.self] = d[.languageIdentifier] as? String
    return c
}
extension AttributeContainer {
    public init(_ attributes: [NSAttributedString.Key: Any]) { self = _container(attributes) }
    /// Takes every attribute that UIKit knows, whichever scope is named.
    public init<S: AttributeScope>(_ attributes: [NSAttributedString.Key: Any], including scope: KeyPath<AttributeScopes, S.Type>) throws { self = _container(attributes) }
    public init<S: AttributeScope>(_ attributes: [NSAttributedString.Key: Any], including scope: S.Type) throws { self = _container(attributes) }
}
extension Dictionary where Key == NSAttributedString.Key, Value == Any {
    /// The attributes that UIKit knows, for its older properties.
    public init(_ container: AttributeContainer) { self = _dictionary(container) }
}
extension NSAttributedString.Key { public static let languageIdentifier = Self(rawValue: "NSLanguage") }
// Foundation's AttributedStrings.swift looks these up when an app has UIKit.
@_cdecl("tapsim_attributes_to_objc") public func _attributesToObjC(_ from: UnsafeRawPointer, _ to: UnsafeMutableRawPointer) {
    to.assumingMemoryBound(to: [NSAttributedString.Key: Any].self).pointee = _dictionary(from.assumingMemoryBound(to: AttributeContainer.self).pointee)
}
@_cdecl("tapsim_attributes_from_objc") public func _attributesFromObjC(_ from: UnsafeRawPointer, _ to: UnsafeMutableRawPointer) {
    to.assumingMemoryBound(to: AttributeContainer.self).pointee = _container(from.assumingMemoryBound(to: [NSAttributedString.Key: Any].self).pointee)
}

extension NSUnderlineStyle: @retroactive Hashable, @retroactive @unchecked Sendable {}
// Our compiler doesn't find classes of Foundation as the outer type of a name in UIKit's headers, so uikit-names.py leaves these three alone.
extension NSAttributedString {
    public typealias DocumentType = NSAttributedStringDocumentType
    public typealias DocumentAttributeKey = NSAttributedStringDocumentAttributeKey
    public typealias DocumentReadingOptionKey = NSAttributedStringDocumentReadingOptionKey
}
