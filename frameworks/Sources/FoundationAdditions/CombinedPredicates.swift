import Foundation

/// A predicate made of others: `#Predicate { a.evaluate($0) && b.evaluate($0) }`. The macro of Swift for Linux doesn't take `evaluate`, so the
/// source rewriter turns it into these parts.
public struct _PredicatePart<Input> {
  public let predicate: Predicate<Input>
  public init(_ predicate: Predicate<Input>) { self.predicate = predicate }
  private init(_ parts: [Predicate<Input>], _ kind: CombinedPredicates<Input>.Kind) {
    predicate = Predicate { CombinedPredicates(variable: $0, parts: parts, kind: kind) }
  }
  public static func && (a: Self, b: Self) -> Self { Self([a.predicate, b.predicate], .all) }
  public static func || (a: Self, b: Self) -> Self { Self([a.predicate, b.predicate], .any) }
  public static prefix func ! (a: Self) -> Self { Self([a.predicate], .none) }
}
struct CombinedPredicates<Input>: StandardPredicateExpression {
  enum Kind { case all, any, none }
  let variable: PredicateExpressions.Variable<Input>, parts: [Predicate<Input>], kind: Kind
  init(variable: PredicateExpressions.Variable<Input>, parts: [Predicate<Input>], kind: Kind) { (self.variable, self.parts, self.kind) = (variable, parts, kind) }
  // Every expression says that it can be archived. Foundation refuses to archive those it doesn't know, so these are never asked.
  init(from decoder: any Decoder) throws { throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Combined predicates can't be read")) }
  func encode(to encoder: any Encoder) throws { throw EncodingError.invalidValue(self, .init(codingPath: encoder.codingPath, debugDescription: "Combined predicates can't be archived")) }
  func evaluate(_ bindings: PredicateBindings) throws -> Bool {
    let input = try variable.evaluate(bindings)
    return switch kind {
    case .all: try parts.allSatisfy { try $0.evaluate(input) }
    case .any: try parts.contains { try $0.evaluate(input) }
    case .none: try !parts.contains { try $0.evaluate(input) }
    }
  }
}
