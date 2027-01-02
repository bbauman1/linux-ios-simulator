// The names of Apple's AppIntentsTesting, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import UniformTypeIdentifiers

func _missing<T>(_ what: String = #function) -> T { fatalError("AppIntentsTesting: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct IntentDefinitions: @unchecked Sendable {
  public var bundleIdentifier: String = ""
  public init(bundleIdentifier: String) { self.bundleIdentifier = bundleIdentifier }
  init() {}
}
public struct AppIntentDefinition: @unchecked Sendable, Codable {
  public var identifier: String = ""
  public var bundleIdentifier: String = ""
  init() {}
  public func result(_ a: any IntentValueExpectation) -> AppIntentExpectation { AppIntentExpectation() }
}
public struct AppEntityDefinition: @unchecked Sendable, Codable {
  public var typeIdentifier: String = ""
  public var bundleIdentifier: String = ""
  init() {}
  public func makeReference(identifier: String) -> AnyAppEntity { AnyAppEntity() }
  public func allEntities() async throws -> [AnyAppEntity] { throw _unavailable() }
  public func allEntitiesQuery() -> AnyEntityQuery { AnyEntityQuery() }
  public func entities<Identifier>(identifiers: [Identifier]) async throws -> [AnyAppEntity] { throw _unavailable() }
  public func entityQuery<Identifier>(identifiers: [Identifier]) -> AnyEntityQuery { AnyEntityQuery() }
  public func entities(matching: String) async throws -> [AnyAppEntity] { throw _unavailable() }
  public func entityQuery(matching: String) -> AnyEntityQuery { AnyEntityQuery() }
  public func spotlightQuery(_ a: String?) async throws -> [AnyAppEntity] { throw _unavailable() }
  public func suggestedEntities() async throws -> [AnyAppEntity] { throw _unavailable() }
  public func suggestedEntitiesQuery() -> AnyEntityQuery { AnyEntityQuery() }
  public func viewAnnotations() async throws -> [ViewAnnotation] { throw _unavailable() }
  public func expectIdentifier(_ a: String) -> AppEntityIdentifierExpectation { AppEntityIdentifierExpectation() }
  public func resolved<T>(from: T) async throws -> AnyAppEntity { throw _unavailable() }
  public func isInstance(_ a: AnyAppEntity) throws { throw _unavailable() }
}
public struct IntentValueQueryDefinition: @unchecked Sendable {
  public var bundleIdentifier: String = ""
  public var queryIdentifier: String = ""
  init() {}
}
public struct TransientAppEntityDefinition: @unchecked Sendable {
  public var bundleIdentifier: String = ""
  public var typeIdentifier: String = ""
  private var _expect: TransientAppEntityExpectationCallable?; public var expect: TransientAppEntityExpectationCallable { get { _expect ?? TransientAppEntityExpectationCallable() } set { _expect = newValue } }
  init() {}
  public func resolved<T>(from: T) async throws -> AnyTransientAppEntity { throw _unavailable() }
  public func isInstance(_ a: AnyTransientAppEntity) throws { throw _unavailable() }
}
public struct AppEnumDefinition: @unchecked Sendable, Codable {
  public var typeIdentifier: String = ""
  init() {}
  public func makeCase(_ a: String) -> AnyAppEnum { AnyAppEnum() }
  public func isInstance(_ a: AnyAppEnum) throws { throw _unavailable() }
}
extension IntentDefinitions { public struct DefinitionCollection: @unchecked Sendable {
  init() {}
} }
public struct ResolvedIntentResult: @unchecked Sendable {
  init() {}
}
extension ResolvedIntentResult { public struct ValueKeyPath: @unchecked Sendable {
  private var _value: Never?; public var value: Never { get { _value ?? _missing() } set { _value = newValue } }
  init() {}
} }
public struct ResolvedValueQueryResult: @unchecked Sendable {
  private var _items: DynamicPropertyPathCollection?; public var items: DynamicPropertyPathCollection { get { _items ?? DynamicPropertyPathCollection() } set { _items = newValue } }
  init() {}
}
public struct ViewAnnotation: @unchecked Sendable {
  private var _entity: AnyAppEntity?; public var entity: AnyAppEntity { get { _entity ?? AnyAppEntity() } set { _entity = newValue } }
  public var isSelected: Bool = false
  init() {}
}
public struct AnyAppIntent: @unchecked Sendable {
  public var bundleIdentifier: String = ""
  public var identifier: String = ""
  init() {}
  public func run() async throws -> ResolvedIntentResult { throw _unavailable() }
}
public struct AnyAppEntity: @unchecked Sendable {
  init() {}
  public func exported<T>(as a: T.Type) async throws -> T { throw _unavailable() }
}
public struct AnyEntityQuery: @unchecked Sendable {
  init() {}
}
public struct AnyAppEnum: @unchecked Sendable, Codable {
  public var typeIdentifier: String = ""
  public var rawValue: String = ""
  public init(typeIdentifier: String, rawValue: String) { self.typeIdentifier = typeIdentifier; self.rawValue = rawValue }
  public init(typeIdentifier: String, value: any LosslessStringConvertible) { self.typeIdentifier = typeIdentifier }
  init() {}
  public func `as`<T>(_ a: T.Type) throws -> T { throw _unavailable() }
}
public struct AnyTransientAppEntity: @unchecked Sendable {
  init() {}
  public func exported<T>(as a: T.Type) async throws -> T { throw _unavailable() }
}
public protocol AppIntentTypeDefinition {
  associatedtype Instance
  func isInstance(_ a: Self.Instance) throws
}
extension AppIntentTypeDefinition {
  public func isInstance(_ a: Self.Instance) throws { throw _unavailable() }
}
public struct DynamicPropertyPath: @unchecked Sendable {
  init() {}
  public func `as`<T>(_ a: T.Type) throws -> T { throw _unavailable() }
  public func get<T>(as a: T.Type) async throws -> T { throw _unavailable() }
}
public struct DynamicPropertyPathCollection: @unchecked Sendable {
  public var count: Int = 0
  public var isEmpty: Bool = false
  init() {}
}
public struct IntentValuePropertiesCallable: @unchecked Sendable {
  init() {}
}
public protocol AppEntityExpectationProviding {
}
public protocol AppIntentExpectationProviding {
  func isSatisfied(by: AnyAppIntent, result: ResolvedIntentResult?) async throws -> Bool
}
extension AppIntentExpectationProviding {
  public func isSatisfied(by: AnyAppIntent, result: ResolvedIntentResult?) async throws -> Bool { throw _unavailable() }
}
public protocol IntentValueExpectation {
  static var isNil: PrimitiveExpectation { get }
  static var notNil: PrimitiveExpectation { get }
  static func contains(_ a: String) -> Self
  static func contains(regex: String) -> Self
  static func equals(_ a: String) -> Self
  static func matches<Input>(_ a: Predicate<Input>, requirement: String?) -> PredicateExpectation
}
extension IntentValueExpectation {
  public static func matches<Input>(_ a: Predicate<Input>, requirement: String?) -> PredicateExpectation { PredicateExpectation() }
}
public protocol ResolvableAppEntityExpectation {
}
public protocol ResolvableIntentValueExpectation {
}
public protocol TransientAppEntityExpectationProviding {
}
public struct AppEntityExpectation: @unchecked Sendable {
  init() {}
}
public struct AppEntityIdentifierExpectation: @unchecked Sendable {
  init() {}
}
public struct AppIntentExpectation: @unchecked Sendable {
  init() {}
  public func result(_ a: (any IntentValueExpectation)?) -> AppIntentExpectation { AppIntentExpectation() }
}
public struct IntentValueExpectationCallable: @unchecked Sendable {
  init() {}
}
public struct PredicateExpectation: @unchecked Sendable {
  init() {}
}
public struct PrimitiveExpectation: @unchecked Sendable {
  init() {}
}
public struct ResolvableTransientAppEntityExpectation: @unchecked Sendable {
  init() {}
}
public struct SkillDefinition: @unchecked Sendable, Codable {
  public var bundleIdentifier: String = ""
  public var skillName: String = ""
  init() {}
}
public struct TransientAppEntityExpectation: @unchecked Sendable {
  init() {}
}
public struct TransientAppEntityExpectationCallable: @unchecked Sendable {
  init() {}
  public func dynamicallyCall(withKeywordArguments: KeyValuePairs<String, (any ResolvableIntentValueExpectation)?>) -> ResolvableTransientAppEntityExpectation { ResolvableTransientAppEntityExpectation() }
  public func dynamicallyCall(withKeywordArguments: KeyValuePairs<String, (any IntentValueExpectation)?>) -> TransientAppEntityExpectation { TransientAppEntityExpectation() }
}
