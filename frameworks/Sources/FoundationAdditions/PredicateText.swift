import Foundation

// What `#Predicate` makes of the three functions on text that Linux Foundation leaves out.
extension PredicateExpressions {
  public struct StringLocalizedStandardContains<Root: PredicateExpression, Other: PredicateExpression>: PredicateExpression, CustomStringConvertible where Root.Output: StringProtocol, Other.Output: StringProtocol {
    public typealias Output = Bool
    public let root: Root, other: Other
    public init(root: Root, other: Other) { self.root = root; self.other = other }
    public func evaluate(_ bindings: PredicateBindings) throws -> Bool { String(try root.evaluate(bindings)).localizedStandardContains(String(try other.evaluate(bindings))) }
    public var description: String { "StringLocalizedStandardContains(root: \(root), other: \(other))" }
  }
  public static func build_localizedStandardContains<Root, Other>(_ root: Root, _ other: Other) -> StringLocalizedStandardContains<Root, Other> { .init(root: root, other: other) }
}
extension PredicateExpressions.StringLocalizedStandardContains: StandardPredicateExpression where Root: StandardPredicateExpression, Other: StandardPredicateExpression {}
extension PredicateExpressions.StringLocalizedStandardContains: Sendable where Root: Sendable, Other: Sendable {}
extension PredicateExpressions.StringLocalizedStandardContains: Codable where Root: Codable, Other: Codable {}
extension PredicateExpressions {
  public struct StringLocalizedCompare<Root: PredicateExpression, Other: PredicateExpression>: PredicateExpression, CustomStringConvertible where Root.Output: StringProtocol, Other.Output: StringProtocol {
    public typealias Output = ComparisonResult
    public let root: Root, other: Other
    public init(root: Root, other: Other) { self.root = root; self.other = other }
    public func evaluate(_ bindings: PredicateBindings) throws -> ComparisonResult { String(try root.evaluate(bindings)).localizedCompare(String(try other.evaluate(bindings))) }
    public var description: String { "StringLocalizedCompare(root: \(root), other: \(other))" }
  }
  public static func build_localizedCompare<Root, Other>(_ root: Root, _ other: Other) -> StringLocalizedCompare<Root, Other> { .init(root: root, other: other) }
}
extension PredicateExpressions.StringLocalizedCompare: StandardPredicateExpression where Root: StandardPredicateExpression, Other: StandardPredicateExpression {}
extension PredicateExpressions.StringLocalizedCompare: Sendable where Root: Sendable, Other: Sendable {}
extension PredicateExpressions.StringLocalizedCompare: Codable where Root: Codable, Other: Codable {}
extension PredicateExpressions {
  public struct StringCaseInsensitiveCompare<Root: PredicateExpression, Other: PredicateExpression>: PredicateExpression, CustomStringConvertible where Root.Output: StringProtocol, Other.Output: StringProtocol {
    public typealias Output = ComparisonResult
    public let root: Root, other: Other
    public init(root: Root, other: Other) { self.root = root; self.other = other }
    public func evaluate(_ bindings: PredicateBindings) throws -> ComparisonResult { String(try root.evaluate(bindings)).caseInsensitiveCompare(String(try other.evaluate(bindings))) }
    public var description: String { "StringCaseInsensitiveCompare(root: \(root), other: \(other))" }
  }
  public static func build_caseInsensitiveCompare<Root, Other>(_ root: Root, _ other: Other) -> StringCaseInsensitiveCompare<Root, Other> { .init(root: root, other: other) }
}
extension PredicateExpressions.StringCaseInsensitiveCompare: StandardPredicateExpression where Root: StandardPredicateExpression, Other: StandardPredicateExpression {}
extension PredicateExpressions.StringCaseInsensitiveCompare: Sendable where Root: Sendable, Other: Sendable {}
extension PredicateExpressions.StringCaseInsensitiveCompare: Codable where Root: Codable, Other: Codable {}
