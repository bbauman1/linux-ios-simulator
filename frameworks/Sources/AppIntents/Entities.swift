import CoreSpotlight
import Foundation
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

public protocol AppEnum: RawRepresentable, CaseIterable, Hashable, Sendable, DisplayRepresentable where RawValue: LosslessStringConvertible { static var caseDisplayRepresentations: [Self: DisplayRepresentation] { get } }
extension AppEnum { public var displayRepresentation: DisplayRepresentation { Self.caseDisplayRepresentations[self] ?? DisplayRepresentation(stringLiteral: "\(rawValue)") } }

// MARK: Entities
public protocol EntityIdentifierConvertible { var entityIdentifierString: String { get }; static func entityIdentifier(for entityIdentifierString: String) -> Self? }
extension String: EntityIdentifierConvertible { public var entityIdentifierString: String { self }; public static func entityIdentifier(for text: String) -> String? { text } }
extension Int: EntityIdentifierConvertible { public var entityIdentifierString: String { String(self) }; public static func entityIdentifier(for text: String) -> Int? { Int(text) } }
extension UUID: EntityIdentifierConvertible { public var entityIdentifierString: String { uuidString }; public static func entityIdentifier(for text: String) -> UUID? { UUID(uuidString: text) } }

public protocol AppEntity: Identifiable, Sendable, DisplayRepresentable where ID: Sendable {
  associatedtype DefaultQuery: EntityQuery
  static var defaultQuery: DefaultQuery { get }
}
extension AppEntity { public typealias Property = EntityProperty }
public protocol TransientAppEntity: Sendable, DisplayRepresentable { init() }
public protocol IndexedEntity: AppEntity { var attributeSet: CSSearchableItemAttributeSet { get } }
extension IndexedEntity {
  /// What Spotlight shows of an entity that says nothing else about itself.
  public var defaultAttributeSet: CSSearchableItemAttributeSet {
    let set = CSSearchableItemAttributeSet(contentType: .item), shown = displayRepresentation
    set.title = String(localized: shown.title); set.displayName = set.title
    set.contentDescription = shown.subtitle.map { String(localized: $0) }
    return set
  }
  public var attributeSet: CSSearchableItemAttributeSet { defaultAttributeSet }
}
/// Spotlight asks these for entities again when it has lost its index.
public protocol IndexedEntityQuery: EntityQuery where Entity: IndexedEntity {
  func reindexEntities(for identifiers: [Entity.ID], indexDescription: CSSearchableIndexDescription) async throws
  func reindexAllEntities(indexDescription: CSSearchableIndexDescription) async throws
}
extension CSSearchableIndex {
  private static func name<E: AppEntity>(_ id: E.ID, _ type: E.Type) -> String { "\(type)/" + ((id as? any EntityIdentifierConvertible)?.entityIdentifierString ?? "\(id)") }
  public func indexAppEntities<E: IndexedEntity>(_ entities: [E], priority: Int = 0) async throws {
    try await indexSearchableItems(entities.map { CSSearchableItem(uniqueIdentifier: Self.name($0.id, E.self), domainIdentifier: "\(E.self)", attributeSet: $0.attributeSet) })
  }
  public func deleteAppEntities<E: IndexedEntity>(identifiedBy identifiers: [E.ID], ofType type: E.Type) async throws { try await deleteSearchableItems(withIdentifiers: identifiers.map { Self.name($0, type) }) }
  public func deleteAppEntities<E: IndexedEntity>(ofType type: E.Type) async throws { try await deleteSearchableItems(withDomainIdentifiers: ["\(type)"]) }
}
/// Finds what fits a value that the system has, such as what the camera sees.
public protocol IntentValueQuery: Sendable {
  associatedtype Input
  associatedtype Output
  init()
  func values(for input: Input) async throws -> Output
}
@propertyWrapper public final class EntityProperty<Value>: @unchecked Sendable {
  private var stored: Value?
  public let title: LocalizedStringResource?
  public init() { title = nil }
  public init(title: LocalizedStringResource) { self.title = title }
  public init(identifier: String, title: LocalizedStringResource? = nil) { self.title = title }
  public var wrappedValue: Value {
    get { if let stored { return stored }; if let optional = Value.self as? any ExpressibleByNilLiteral.Type { return (optional.init(nilLiteral: ()) as Any) as! Value }; fatalError("A property of an entity was read before it was set.") }
    set { stored = newValue }
  }
  public var projectedValue: EntityProperty<Value> { self }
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
public protocol EntityStringQuery: EntityQuery { func entities(matching string: String) async throws -> [Entity] }
public protocol EnumerableEntityQuery: EntityQuery { func allEntities() async throws -> [Entity] }
extension EnumerableEntityQuery {
  public func entities(for identifiers: [Entity.ID]) async throws -> [Entity] { try await allEntities().filter { identifiers.contains($0.id) } }
  public func suggestedEntities() async throws -> [Entity] { try await allEntities() }
}
public struct UniqueIDEntityQuery {}
public typealias IntentItemCollection<Item> = ItemCollection<Item>
public struct ItemCollection<Item> {
  public struct Section { public let title: LocalizedStringResource?, items: [Item]; public init(_ title: LocalizedStringResource? = nil, items: [Item]) { self.title = title; self.items = items } }
  public let sections: [Section]
  public init(sections: [Section]) { self.sections = sections }
  public init(items: [Item]) { sections = [Section(items: items)] }
}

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
    var text = ""
    public init(literalCapacity: Int, interpolationCount: Int) {}
    public mutating func appendLiteral(_ literal: String) { text += literal }
    public mutating func appendInterpolation(_ token: AppShortcutPhraseToken) { text += (Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName")) as? String ?? "" }
    public mutating func appendInterpolation<V>(_ parameter: KeyPath<Intent, IntentParameter<V>>) { text += "${parameter}" }
  }
  let text: String
  public init(stringLiteral value: String) { text = value }
  public init(stringInterpolation: StringInterpolation) { text = stringInterpolation.text }
}
public struct AppShortcut: Sendable {
  public let _intent: any AppIntent, _phrases: [String], _shortTitle: LocalizedStringResource?, _systemImageName: String?
  public init<Intent: AppIntent>(intent: Intent, phrases: [AppShortcutPhrase<Intent>]) { _intent = intent; _phrases = phrases.map(\.text); _shortTitle = nil; _systemImageName = nil }
  public init<Intent: AppIntent>(intent: Intent, phrases: [AppShortcutPhrase<Intent>], shortTitle: LocalizedStringResource, systemImageName: String) { _intent = intent; _phrases = phrases.map(\.text); _shortTitle = shortTitle; _systemImageName = systemImageName }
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
