import Foundation
@_exported import CoreSpotlight
import FoundationAdditions

// MARK: Names and pictures
public struct TypeDisplayRepresentation: ExpressibleByStringInterpolation, Hashable, Sendable {
  public var name: LocalizedStringResource, numericFormat: LocalizedStringResource?, synonyms: [LocalizedStringResource]
  public init(name: LocalizedStringResource, numericFormat: LocalizedStringResource? = nil, synonyms: [LocalizedStringResource] = []) { self.name = name; self.numericFormat = numericFormat; self.synonyms = synonyms }
  public init(stringLiteral value: String) { self.init(name: LocalizedStringResource(stringLiteral: value)) }
  public static func == (a: Self, b: Self) -> Bool { a.name.key == b.name.key }
  public func hash(into hasher: inout Hasher) { hasher.combine(name.key) }
}
public struct DisplayRepresentation: ExpressibleByStringInterpolation, Hashable, Sendable {
  public struct Image: Hashable, Sendable {
    public enum DisplayStyle: Hashable, Sendable { case `default`, circular }
    enum Source: Hashable, Sendable { case system(String), named(String), url(URL), data(Data) }
    let source: Source
    public init(systemName: String, isTemplate: Bool? = nil, displayStyle: DisplayStyle = .default) { source = .system(systemName) }
    /// Apple's take a UIColor and a UIImage.SymbolConfiguration. This module doesn't know UIKit, and nothing draws the image.
    public init(systemName: String, tintColor: Any?, symbolConfiguration: Any? = nil) { source = .system(systemName) }
    public init(named name: String, isTemplate: Bool? = nil, displayStyle: DisplayStyle = .default) { source = .named(name) }
    public init(url: URL, isTemplate: Bool? = nil, displayStyle: DisplayStyle = .default) { source = .url(url) }
    public init(data: Data, isTemplate: Bool? = nil, displayStyle: DisplayStyle = .default) { source = .data(data) }
  }
  public var title: LocalizedStringResource, subtitle: LocalizedStringResource?, image: Image?, synonyms: [LocalizedStringResource]
  public init(title: LocalizedStringResource, subtitle: LocalizedStringResource? = nil, image: Image? = nil, synonyms: [LocalizedStringResource] = []) { self.title = title; self.subtitle = subtitle; self.image = image; self.synonyms = synonyms }
  public init(stringLiteral value: String) { self.init(title: LocalizedStringResource(stringLiteral: value)) }
  public init(stringInterpolation: LocalizedStringResource.StringInterpolation) { self.init(title: LocalizedStringResource(stringInterpolation: stringInterpolation)) }
  public static func == (a: Self, b: Self) -> Bool { String(localized: a.title) == String(localized: b.title) && a.image == b.image && a.subtitle.map { String(localized: $0) } == b.subtitle.map { String(localized: $0) } }
  public func hash(into hasher: inout Hasher) { hasher.combine(String(localized: title)) }
}
public protocol TypeDisplayRepresentable { static var typeDisplayRepresentation: TypeDisplayRepresentation { get } }
public protocol InstanceDisplayRepresentable { var displayRepresentation: DisplayRepresentation { get } }
public protocol DisplayRepresentable: TypeDisplayRepresentable, InstanceDisplayRepresentable {}

public protocol AppEnum: _IntentValue, RawRepresentable, CaseIterable, Hashable, Sendable, DisplayRepresentable where RawValue: LosslessStringConvertible { static var caseDisplayRepresentations: [Self: DisplayRepresentation] { get } }
extension AppEnum { public var displayRepresentation: DisplayRepresentation { Self.caseDisplayRepresentations[self] ?? DisplayRepresentation(stringLiteral: "\(rawValue)") } }

// MARK: Entities
public protocol EntityIdentifierConvertible { var entityIdentifierString: String { get }; static func entityIdentifier(for entityIdentifierString: String) -> Self? }
extension String: EntityIdentifierConvertible { public var entityIdentifierString: String { self }; public static func entityIdentifier(for text: String) -> String? { text } }
extension Int: EntityIdentifierConvertible { public var entityIdentifierString: String { String(self) }; public static func entityIdentifier(for text: String) -> Int? { Int(text) } }
extension UUID: EntityIdentifierConvertible { public var entityIdentifierString: String { uuidString }; public static func entityIdentifier(for text: String) -> UUID? { UUID(uuidString: text) } }

public protocol AppEntity: _IntentValue, Identifiable, Sendable, DisplayRepresentable where ID: Sendable {
  associatedtype DefaultQuery: EntityQuery
  static var defaultQuery: DefaultQuery { get }
}
extension AppEntity { public typealias Property = EntityProperty }
public protocol TransientAppEntity: _IntentValue, Sendable, DisplayRepresentable { init() }
extension TransientAppEntity { public typealias Property = EntityProperty }
/// An entity that Spotlight finds. Its properties fill in the attributes that their `indexingKey` names.
extension CSSearchableItem {
  /// Siri, which would look at it, isn't there.
  public func associateAppEntity(_ appEntity: some IndexedEntity, priority: Int = 0) {}
}
public protocol IndexedEntity: AppEntity { var attributeSet: CSSearchableItemAttributeSet { get }; var hideInSpotlight: Bool { get } }
extension IndexedEntity {
  public var hideInSpotlight: Bool { false }
  public var attributeSet: CSSearchableItemAttributeSet { defaultAttributeSet }
  public var defaultAttributeSet: CSSearchableItemAttributeSet {
    let set = CSSearchableItemAttributeSet(contentType: .item), shown = displayRepresentation
    set.displayName = String(localized: shown.title); set.title = set.displayName; set.contentDescription = shown.subtitle.map { String(localized: $0) }
    set.alternateNames = shown.synonyms.isEmpty ? nil : shown.synonyms.map { String(localized: $0) }
    for child in Mirror(reflecting: self).children { (child.value as? any _IndexedProperty)?._index(in: set) }
    return set
  }
}
protocol _IndexedProperty { func _index(in set: CSSearchableItemAttributeSet) }
extension CSSearchableIndex {
  private func domain(_ type: any AppEntity.Type) -> String { "\(type)" }
  public func indexAppEntities<Entity: IndexedEntity>(_ entities: [Entity], priority: Int = 0) async throws {
    try await indexSearchableItems(entities.filter { !$0.hideInSpotlight }.map { CSSearchableItem(uniqueIdentifier: EntityIdentifier(for: $0).identifier, domainIdentifier: "\(Entity.self)", attributeSet: $0.attributeSet) })
  }
  public func deleteAppEntities<Entity: IndexedEntity>(identifiedBy identifiers: [Entity.ID], ofType type: Entity.Type) async throws { try await deleteSearchableItems(withIdentifiers: identifiers.map { EntityIdentifier(for: type, identifier: $0).identifier }) }
  public func deleteAppEntities<Entity: IndexedEntity>(ofType type: Entity.Type) async throws { try await deleteSearchableItems(withDomainIdentifiers: ["\(type)"]) }
}
extension CSSearchableItem {
  public convenience init<Entity: IndexedEntity>(appEntity: Entity, priority: Int = 0) {
    let id = EntityIdentifier(for: appEntity)
    self.init(uniqueIdentifier: id.identifier, domainIdentifier: "\(Entity.self)", attributeSet: appEntity.attributeSet); _entity = id
  }
  /// Ties an item that an app describes itself to one of its entities. The item keeps its own words, and the priority changes nothing here.
  public func associateAppEntity<Entity: IndexedEntity>(_ entity: Entity, priority: Int = 0) { _entity = EntityIdentifier(for: entity) }
  public var relatedAppEntityIdentifier: EntityIdentifier? { _entity as? EntityIdentifier }
}
/// A property that Shortcuts can read. It holds a value, or asks for one when it's read.
@propertyWrapper public final class EntityProperty<Value>: @unchecked Sendable, _IndexedProperty {
  private var stored: Value?
  private let get: (() -> Value)?, set: ((Value) -> Void)?, later: (() async throws -> Value)?
  public let identifier: String?, title: LocalizedStringResource?, description: LocalizedStringResource?, authenticationPolicy: IntentAuthenticationPolicy?, customIndexingKey: CSCustomAttributeKey?, indexingKey: PartialKeyPath<CSSearchableItemAttributeSet>?
  private init(_ identifier: String?, _ title: LocalizedStringResource?, _ description: LocalizedStringResource?, _ policy: IntentAuthenticationPolicy?, _ key: PartialKeyPath<CSSearchableItemAttributeSet>?, _ custom: CSCustomAttributeKey?, get: (() -> Value)? = nil, set: ((Value) -> Void)? = nil, later: (() async throws -> Value)? = nil) {
    self.identifier = identifier; self.title = title; self.description = description; authenticationPolicy = policy; indexingKey = key; customIndexingKey = custom; self.get = get; self.set = set; self.later = later
  }
  public convenience init() { self.init(nil, nil, nil, nil, nil, nil) }
  public convenience init(title: LocalizedStringResource) { self.init(nil, title, nil, nil, nil, nil) }
  public convenience init(identifier: String, title: LocalizedStringResource? = nil) { self.init(identifier, title, nil, nil, nil, nil) }
  @_disfavoredOverload public convenience init(identifier: String? = nil, title: LocalizedStringResource? = nil, description: LocalizedStringResource? = nil, authenticationPolicy: IntentAuthenticationPolicy? = nil, visibility: IntentVisibility? = nil) { self.init(identifier, title, description, authenticationPolicy, nil, nil) }
  public convenience init(identifier: String? = nil, title: LocalizedStringResource? = nil, description: LocalizedStringResource? = nil, authenticationPolicy: IntentAuthenticationPolicy? = nil, visibility: IntentVisibility? = nil, indexingKey: PartialKeyPath<CSSearchableItemAttributeSet>) { self.init(identifier, title, description, authenticationPolicy, indexingKey, nil) }
  public convenience init(identifier: String? = nil, title: LocalizedStringResource? = nil, description: LocalizedStringResource? = nil, authenticationPolicy: IntentAuthenticationPolicy? = nil, visibility: IntentVisibility? = nil, customIndexingKey: CSCustomAttributeKey) { self.init(identifier, title, description, authenticationPolicy, nil, customIndexingKey) }
  public convenience init(identifier: String? = nil, title: LocalizedStringResource? = nil, description: LocalizedStringResource? = nil, authenticationPolicy: IntentAuthenticationPolicy? = nil, visibility: IntentVisibility? = nil, indexingKey: PartialKeyPath<CSSearchableItemAttributeSet>? = nil, customIndexingKey: CSCustomAttributeKey? = nil, getter: @escaping () -> Value) { self.init(identifier, title, description, authenticationPolicy, indexingKey, customIndexingKey, get: getter) }
  public convenience init(identifier: String? = nil, title: LocalizedStringResource? = nil, description: LocalizedStringResource? = nil, authenticationPolicy: IntentAuthenticationPolicy? = nil, visibility: IntentVisibility? = nil, indexingKey: PartialKeyPath<CSSearchableItemAttributeSet>? = nil, customIndexingKey: CSCustomAttributeKey? = nil, getSetter: (get: () -> Value, set: (Value) -> Void)) { self.init(identifier, title, description, authenticationPolicy, indexingKey, customIndexingKey, get: getSetter.get, set: getSetter.set) }
  public convenience init(identifier: String? = nil, title: LocalizedStringResource? = nil, description: LocalizedStringResource? = nil, authenticationPolicy: IntentAuthenticationPolicy? = nil, visibility: IntentVisibility? = nil, indexingKey: PartialKeyPath<CSSearchableItemAttributeSet>? = nil, customIndexingKey: CSCustomAttributeKey? = nil, asyncGetter: @escaping () async throws -> Value) { self.init(identifier, title, description, authenticationPolicy, indexingKey, customIndexingKey, later: asyncGetter) }
  public var wrappedValue: Value {
    get { if let get { return get() }; if let stored { return stored }; if let optional = Value.self as? any ExpressibleByNilLiteral.Type { return (optional.init(nilLiteral: ()) as Any) as! Value }; fatalError("A property of an entity was read before it was set.") }
    set { if let set { set(newValue) } else { stored = newValue } }
  }
  public var projectedValue: EntityProperty<Value> { self }
  /// The value, also of a property that takes time.
  public func _value() async throws -> Value { if let later { return try await later() }; return wrappedValue }
  func _index(in set: CSSearchableItemAttributeSet) {
    guard later == nil, get != nil || stored != nil else { return }
    let value = wrappedValue
    if let customIndexingKey { set.setValue(value as? any NSSecureCoding, forCustomKey: customIndexingKey) }
    if let path = indexingKey as? ReferenceWritableKeyPath<CSSearchableItemAttributeSet, Value> { set[keyPath: path] = value }
    else if let path = indexingKey as? ReferenceWritableKeyPath<CSSearchableItemAttributeSet, Value?> { set[keyPath: path] = value }
  }
}

public protocol DynamicOptionsProvider: Sendable {
  associatedtype Result
  associatedtype DefaultValue = Never
  func results() async throws -> Result
  func defaultResult() async -> DefaultValue?
}
extension DynamicOptionsProvider where DefaultValue == Never { public func defaultResult() async -> Never? { nil } }
extension EntityQuery { public typealias Dependency = AppDependency }
public protocol EntityQuery: DynamicOptionsProvider {
  associatedtype Entity: AppEntity
  associatedtype Suggestions = [Entity]
  init()
  func entities(for identifiers: [Entity.ID]) async throws -> [Entity]
  func suggestedEntities() async throws -> Suggestions
}
extension EntityQuery {
  public func results() async throws -> Suggestions { try await suggestedEntities() }
  public func defaultResult() async -> Entity? { nil }
}
extension EntityQuery where Suggestions == [Entity] { public func suggestedEntities() async throws -> [Entity] { [] } }
public protocol EntityStringQuery: EntityQuery {
  /// Like the suggestions, these can come as a list or in sections.
  associatedtype Matches = [Entity]
  func entities(matching string: String) async throws -> Matches
}
public protocol EnumerableEntityQuery: EntityQuery { func allEntities() async throws -> [Entity] }
extension EnumerableEntityQuery {
  public func entities(for identifiers: [Entity.ID]) async throws -> [Entity] { try await allEntities().filter { identifiers.contains($0.id) } }
  public func suggestedEntities() async throws -> [Entity] { try await allEntities() }
}
public struct UniqueIDEntityQuery {}

// MARK: Summaries
public protocol ParameterSummary: Sendable {}
public struct EmptyParameterSummary: ParameterSummary {}
public struct ParameterSummaryString<Intent: AppIntent>: ExpressibleByStringInterpolation, Sendable {
  public struct StringInterpolation: StringInterpolationProtocol {
    var text = ""
    public init(literalCapacity: Int, interpolationCount: Int) {}
    public mutating func appendLiteral(_ literal: String) { text += literal }
    public mutating func appendInterpolation<V>(_ parameter: KeyPath<Intent, IntentParameter<V>>) { text += "${parameter}" }
  }
  let text: String
  public init(stringLiteral value: String) { text = value }
  public init(stringInterpolation: StringInterpolation) { text = stringInterpolation.text }
}
@resultBuilder public enum ParameterKeyPathsBuilder<Intent: AppIntent> {
  public static func buildExpression<V>(_ path: KeyPath<Intent, IntentParameter<V>>) -> [Int] { [1] }
  public static func buildBlock(_ parts: [Int]...) -> [Int] { parts.flatMap { $0 } }
}
public struct IntentParameterSummary<Intent: AppIntent>: ParameterSummary {
  public init() {}
  public init(_ text: ParameterSummaryString<Intent>, table: String? = nil) {}
  public init(_ text: ParameterSummaryString<Intent>, table: String? = nil, @ParameterKeyPathsBuilder<Intent> _ others: () -> [Int]) {}
  public init(@ParameterKeyPathsBuilder<Intent> _ others: () -> [Int]) {}
}
public enum ComparableComparisonOperator: Sendable { case equalTo, notEqualTo, lessThan, lessThanOrEqualTo, greaterThan, greaterThanOrEqualTo }
public enum HasAnyValueOperator: Sendable { case hasAnyValue, hasNoValue }
public enum ContainsOperator: Sendable { case oneOf }
@resultBuilder public enum ParameterSummaryBuilder { public static func buildBlock<S: ParameterSummary>(_ summary: S) -> S { summary } }
public struct ParameterSummaryWhenCondition<Intent: AppIntent>: ParameterSummary {
  public init<V, A: ParameterSummary, B: ParameterSummary>(_ path: KeyPath<Intent, IntentParameter<V>>, _ comparison: ComparableComparisonOperator, _ value: V, @ParameterSummaryBuilder _ then: () -> A, @ParameterSummaryBuilder otherwise: () -> B) {}
  public init<V, A: ParameterSummary, B: ParameterSummary>(_ path: KeyPath<Intent, IntentParameter<V>>, _ comparison: HasAnyValueOperator, @ParameterSummaryBuilder _ then: () -> A, @ParameterSummaryBuilder otherwise: () -> B) {}
  public init<V, A: ParameterSummary, B: ParameterSummary>(_ path: KeyPath<Intent, IntentParameter<V>>, _ comparison: ContainsOperator, _ values: [V], @ParameterSummaryBuilder _ then: () -> A, @ParameterSummaryBuilder otherwise: () -> B) {}
  public init<A: ParameterSummary, B: ParameterSummary>(widgetFamily comparison: EquatableComparisonOperator, _ family: IntentWidgetFamily, @ParameterSummaryBuilder _ then: () -> A, @ParameterSummaryBuilder otherwise: () -> B) {}
  public init<A: ParameterSummary, B: ParameterSummary>(widgetFamily comparison: OneOfComparisonOperator, _ families: [IntentWidgetFamily], @ParameterSummaryBuilder _ then: () -> A, @ParameterSummaryBuilder otherwise: () -> B) {}
}

public struct ParameterSummarySwitchCondition<Intent: AppIntent>: ParameterSummary {
  public init<V>(_ path: KeyPath<Intent, IntentParameter<V>>, @ParameterSummaryCaseBuilder<Intent, V> _ cases: () -> ParameterSummaryCases<Intent, V>) {}
}
public struct ParameterSummaryCaseCondition<Intent: AppIntent, Value> {
  public init<S: ParameterSummary>(_ value: Value, @ParameterSummaryBuilder _ summary: () -> S) {}
  public init<S: ParameterSummary>(_ values: [Value], @ParameterSummaryBuilder _ summary: () -> S) {}
}
public struct ParameterSummaryDefaultCaseCondition<Intent: AppIntent> { public init<S: ParameterSummary>(@ParameterSummaryBuilder _ summary: () -> S) {} }
public struct ParameterSummaryCases<Intent: AppIntent, Value> { init() {} }
@resultBuilder public enum ParameterSummaryCaseBuilder<Intent: AppIntent, Value> {
  public static func buildExpression(_ part: ParameterSummaryCaseCondition<Intent, Value>) -> ParameterSummaryCases<Intent, Value> { .init() }
  public static func buildExpression(_ part: ParameterSummaryDefaultCaseCondition<Intent>) -> ParameterSummaryCases<Intent, Value> { .init() }
  public static func buildBlock(_ parts: ParameterSummaryCases<Intent, Value>...) -> ParameterSummaryCases<Intent, Value> { .init() }
}
/// Whether an intent brings its app to the front.
public struct IntentModes: OptionSet, Hashable, Sendable {
  public struct ForegroundMode: Hashable, Sendable { let bit: Int; public static let immediate = Self(bit: 2), dynamic = Self(bit: 4), deferred = Self(bit: 8) }
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let background = Self(rawValue: 1), foreground = Self(rawValue: 2)
  public static func foreground(_ mode: ForegroundMode) -> Self { Self(rawValue: mode.bit) }
}

// MARK: Shortcuts
public enum AppShortcutPhraseToken: Sendable { case applicationName }
public struct AppShortcutPhrase<Intent: AppIntent>: ExpressibleByStringInterpolation, Hashable, Sendable {
  public struct StringInterpolation: StringInterpolationProtocol {
    var text = "", pieces: [_PhrasePiece] = []
    public init(literalCapacity: Int, interpolationCount: Int) {}
    public mutating func appendLiteral(_ literal: String) { text += literal; pieces.append(.text(literal)) }
    public mutating func appendInterpolation(_ token: AppShortcutPhraseToken) { appendLiteral((Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName")) as? String ?? "") }
    public mutating func appendInterpolation<V>(_ parameter: KeyPath<Intent, IntentParameter<V>>) { text += "${parameter}"; nonisolated(unsafe) let path = parameter; pieces.append(.parameter { ($0 as? Intent)?[keyPath: path] }) }
  }
  let text: String, pieces: [_PhrasePiece]
  public init(stringLiteral value: String) { text = value; pieces = [.text(value)] }
  public init(stringInterpolation: StringInterpolation) { text = stringInterpolation.text; pieces = stringInterpolation.pieces }
  public static func == (a: Self, b: Self) -> Bool { a.text == b.text }
  public func hash(into hasher: inout Hasher) { hasher.combine(text) }
}
/// A part of a phrase: words, or the place of a parameter with a way to reach it in an intent.
enum _PhrasePiece: Sendable { case text(String), parameter(@Sendable (any AppIntent) -> (any _FillableParameter)?) }
public struct AppShortcut: Sendable {
  let _pieces: [[_PhrasePiece]]
  public let _intent: any AppIntent, _phrases: [String], _shortTitle: LocalizedStringResource?, _systemImageName: String?
  public init<Intent: AppIntent>(intent: Intent, phrases: [AppShortcutPhrase<Intent>]) { _intent = intent; _phrases = phrases.map(\.text); _pieces = phrases.map(\.pieces); _shortTitle = nil; _systemImageName = nil }
  public init<Intent: AppIntent>(intent: Intent, phrases: [AppShortcutPhrase<Intent>], systemImageName: String) { _intent = intent; _phrases = phrases.map(\.text); _pieces = phrases.map(\.pieces); _shortTitle = nil; _systemImageName = systemImageName }
  public init<Intent: AppIntent>(intent: Intent, phrases: [AppShortcutPhrase<Intent>], shortTitle: LocalizedStringResource, systemImageName: String) { _intent = intent; _phrases = phrases.map(\.text); _pieces = phrases.map(\.pieces); _shortTitle = shortTitle; _systemImageName = systemImageName }
}
@resultBuilder public enum AppShortcutsBuilder {
  public static func buildExpression(_ shortcut: AppShortcut) -> [AppShortcut] { [shortcut] }
  public static func buildBlock(_ parts: [AppShortcut]...) -> [AppShortcut] { parts.flatMap { $0 } }
  public static func buildOptional(_ part: [AppShortcut]?) -> [AppShortcut] { part ?? [] }
  public static func buildEither(first: [AppShortcut]) -> [AppShortcut] { first }
  public static func buildEither(second: [AppShortcut]) -> [AppShortcut] { second }
  public static func buildLimitedAvailability(_ part: [AppShortcut]) -> [AppShortcut] { part }
}
public enum ShortcutTileColor: Sendable { case red, orange, tangerine, yellow, lime, teal, lightBlue, blue, navy, grape, purple, pink, grayBlue, grayGreen, grayBrown }
public protocol AppShortcutsProvider {
  @AppShortcutsBuilder static var appShortcuts: [AppShortcut] { get }
  static var shortcutTileColor: ShortcutTileColor { get }
}
extension AppShortcutsProvider { public static var shortcutTileColor: ShortcutTileColor { .blue }; public static func updateAppShortcutParameters() {} }

// MARK: - For Siri's own model, from iOS 27

extension AppSchemaIntent where Self == _AppSchemaIntent { public static var tool: _AppSchemaIntent { .init(_name: "tool") } }
extension AppSchemaEntity where Self == _AppSchemaEntity { public static var generable: _AppSchemaEntity { .init(_name: "generable") } }
/// The query of an entity that is never looked up
public struct _NoQuery<Entity: AppEntity>: EntityQuery {
  public init() {}
  public func entities(for identifiers: [Entity.ID]) async throws -> [Entity] { [] }
}
/// An enum with `@UnionValue` needs no name of its own.
