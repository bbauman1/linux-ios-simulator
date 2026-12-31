import Foundation
import FoundationAdditions
import Synchronization

// Queries that filter by an entity's properties, the lists that options providers give, and collections of entities.

// MARK: Values
/// What parameters and properties can hold. `UnwrappedType` is what a comparison works with: the value itself, or what is in an optional.
public protocol _IntentValue { associatedtype UnwrappedType = Self; associatedtype ValueType = Self }
extension String: _IntentValue {}
extension Int: _IntentValue {}
extension Double: _IntentValue {}
extension Bool: _IntentValue {}
extension Decimal: _IntentValue {}
extension Date: _IntentValue {}
extension DateComponents: _IntentValue {}
extension Duration: _IntentValue {}
extension URL: _IntentValue {}
extension AttributedString: _IntentValue {}
extension Measurement: _IntentValue {}
extension PersonNameComponents: _IntentValue {}
extension IntentFile: _IntentValue {}
extension Optional: _IntentValue where Wrapped: _IntentValue { public typealias UnwrappedType = Wrapped.UnwrappedType; public typealias ValueType = Wrapped.ValueType }
extension Array: _IntentValue where Element: _IntentValue { public typealias UnwrappedType = [Element]; public typealias ValueType = [Element] }

// MARK: Comparators
/// One way to compare a property. The app's closure turns the value to compare with into whatever its own search understands.
open class EntityQueryComparator<Property, PropertyType, InputType, ComparatorMappingType>: @unchecked Sendable where Property: EntityProperty<PropertyType> {
  let kind: String, map: (InputType) throws -> ComparatorMappingType
  init(_ kind: String, _ map: @escaping (InputType) throws -> ComparatorMappingType) { self.kind = kind; self.map = map }
}
public final class EqualToComparator<Property, PropertyType: Equatable, ComparatorMappingType>: EntityQueryComparator<Property, PropertyType, PropertyType, ComparatorMappingType>, @unchecked Sendable where Property: EntityProperty<PropertyType> { public init(mappingTransform: @escaping (PropertyType) throws -> ComparatorMappingType) { super.init("==", mappingTransform) } }
public final class NotEqualToComparator<Property, PropertyType: Equatable, ComparatorMappingType>: EntityQueryComparator<Property, PropertyType, PropertyType, ComparatorMappingType>, @unchecked Sendable where Property: EntityProperty<PropertyType> { public init(mappingTransform: @escaping (PropertyType) throws -> ComparatorMappingType) { super.init("!=", mappingTransform) } }
public final class GreaterThanComparator<Property, PropertyType: _IntentValue, InputType: Comparable, ComparatorMappingType>: EntityQueryComparator<Property, PropertyType, InputType, ComparatorMappingType>, @unchecked Sendable where Property: EntityProperty<PropertyType>, InputType == PropertyType.UnwrappedType { public init(mappingTransform: @escaping (InputType) throws -> ComparatorMappingType) { super.init(">", mappingTransform) } }
public final class GreaterThanOrEqualToComparator<Property, PropertyType: _IntentValue, InputType: Comparable, ComparatorMappingType>: EntityQueryComparator<Property, PropertyType, InputType, ComparatorMappingType>, @unchecked Sendable where Property: EntityProperty<PropertyType>, InputType == PropertyType.UnwrappedType { public init(mappingTransform: @escaping (InputType) throws -> ComparatorMappingType) { super.init(">=", mappingTransform) } }
public final class LessThanComparator<Property, PropertyType: _IntentValue, InputType: Comparable, ComparatorMappingType>: EntityQueryComparator<Property, PropertyType, InputType, ComparatorMappingType>, @unchecked Sendable where Property: EntityProperty<PropertyType>, InputType == PropertyType.UnwrappedType { public init(mappingTransform: @escaping (InputType) throws -> ComparatorMappingType) { super.init("<", mappingTransform) } }
public final class LessThanOrEqualToComparator<Property, PropertyType: _IntentValue, InputType: Comparable, ComparatorMappingType>: EntityQueryComparator<Property, PropertyType, InputType, ComparatorMappingType>, @unchecked Sendable where Property: EntityProperty<PropertyType>, InputType == PropertyType.UnwrappedType { public init(mappingTransform: @escaping (InputType) throws -> ComparatorMappingType) { super.init("<=", mappingTransform) } }
public final class IsBetweenComparator<Property, PropertyType: _IntentValue, InputType: Comparable, ComparatorMappingType>: EntityQueryComparator<Property, PropertyType, (InputType, InputType), ComparatorMappingType>, @unchecked Sendable where Property: EntityProperty<PropertyType>, InputType == PropertyType.UnwrappedType { public init(mappingTransform: @escaping (InputType, InputType) throws -> ComparatorMappingType) { super.init("between") { try mappingTransform($0.0, $0.1) } } }
public final class HasPrefixComparator<Property, PropertyType: _IntentValue, ComparatorMappingType>: EntityQueryComparator<Property, PropertyType, String, ComparatorMappingType>, @unchecked Sendable where Property: EntityProperty<PropertyType>, PropertyType.UnwrappedType == String { public init(mappingTransform: @escaping (String) throws -> ComparatorMappingType) { super.init("prefix", mappingTransform) } }
public final class HasSuffixComparator<Property, PropertyType: _IntentValue, ComparatorMappingType>: EntityQueryComparator<Property, PropertyType, String, ComparatorMappingType>, @unchecked Sendable where Property: EntityProperty<PropertyType>, PropertyType.UnwrappedType == String { public init(mappingTransform: @escaping (String) throws -> ComparatorMappingType) { super.init("suffix", mappingTransform) } }
/// A text in a text, or an item in a list.
public final class ContainsComparator<Property, PropertyType: _IntentValue, InputType, ComparatorMappingType>: EntityQueryComparator<Property, PropertyType, InputType, ComparatorMappingType>, @unchecked Sendable where Property: EntityProperty<PropertyType> {
  public init(mappingTransform: @escaping (InputType) throws -> ComparatorMappingType) where PropertyType.UnwrappedType == String, InputType == String { super.init("contains", mappingTransform) }
  public init(mappingTransform: @escaping (InputType) throws -> ComparatorMappingType) where PropertyType.UnwrappedType == [InputType] { super.init("contains", mappingTransform) }
}
public struct AnyEntityQueryComparator<Property, PropertyType, ComparatorMappingType>: @unchecked Sendable {
  let kind: String, map: (Any) throws -> ComparatorMappingType?
}
@resultBuilder public enum EntityQueryComparatorsBuilder<Property, PropertyType, ComparatorMappingType> where Property: EntityProperty<PropertyType> {
  public typealias Element = AnyEntityQueryComparator<Property, PropertyType, ComparatorMappingType>
  public static func buildExpression<InputType>(_ comparator: EntityQueryComparator<Property, PropertyType, InputType, ComparatorMappingType>) -> Element { Element(kind: comparator.kind) { try ($0 as? InputType).map(comparator.map) } }
  public static func buildBlock(_ comparators: Element...) -> [Element] { comparators }
}

// MARK: Properties to search by
open class EntityQueryPropertyDeclaration<Entity: AppEntity, ComparatorMappingType>: @unchecked Sendable {
  let path: AnyKeyPath, maps: [(kind: String, map: (Any) throws -> ComparatorMappingType?)], title: (Entity) -> String?
  init(_ path: AnyKeyPath, _ maps: [(kind: String, map: (Any) throws -> ComparatorMappingType?)], _ title: @escaping (Entity) -> String?) { self.path = path; self.maps = maps; self.title = title }
}
public final class EntityQueryProperty<Entity: AppEntity, Subject: AppEntity, Property, PropertyType, ComparatorMappingType>: EntityQueryPropertyDeclaration<Entity, ComparatorMappingType>, @unchecked Sendable where Property: EntityProperty<PropertyType> {
  public let queryComparators: [AnyEntityQueryComparator<Property, PropertyType, ComparatorMappingType>]
  public init(_ keyPath: KeyPath<Entity, Property>, @EntityQueryComparatorsBuilder<Property, PropertyType, ComparatorMappingType> comparators: () -> [AnyEntityQueryComparator<Property, PropertyType, ComparatorMappingType>]) where Subject == Entity {
    queryComparators = comparators()
    super.init(keyPath, queryComparators.map { ($0.kind, $0.map) }) { $0[keyPath: keyPath].title.map { String(localized: $0) } }
  }
  /// A property of an entity that this one leads to.
  public init(_ keyPath: KeyPath<Subject, Property>, entityProvider: @escaping @Sendable (Entity) -> Subject?, @EntityQueryComparatorsBuilder<Property, PropertyType, ComparatorMappingType> comparators: () -> [AnyEntityQueryComparator<Property, PropertyType, ComparatorMappingType>]) {
    queryComparators = comparators()
    super.init(keyPath, queryComparators.map { ($0.kind, $0.map) }) { entityProvider($0)?[keyPath: keyPath].title.map { String(localized: $0) } }
  }
}
@resultBuilder public enum EntityQueryPropertiesBuilder<Entity: AppEntity, ComparatorMappingType> {
  public typealias Element = EntityQueryPropertyDeclaration<Entity, ComparatorMappingType>
  public static func buildExpression(_ property: Element) -> Element { property }
  public static func buildBlock(_ properties: Element...) -> [Element] { properties }
}
public struct EntityQueryProperties<Entity: AppEntity, ComparatorMappingType>: Sendable {
  let all: [EntityQueryPropertyDeclaration<Entity, ComparatorMappingType>]
  public init(@EntityQueryPropertiesBuilder<Entity, ComparatorMappingType> properties: () -> [EntityQueryPropertyDeclaration<Entity, ComparatorMappingType>]) { all = properties() }
  public subscript(_ keyPath: AnyKeyPath) -> EntityQueryPropertyDeclaration<Entity, ComparatorMappingType>? { all.first { $0.path == keyPath } }
  /// What the app's own search gets for a comparison, such as ("contains", "abc"). Nil if the app doesn't offer that comparison.
  public func _map(_ keyPath: AnyKeyPath, _ comparison: String, _ value: Any) throws -> ComparatorMappingType? { try self[keyPath]?.maps.first { $0.kind == comparison }?.map(value) }
}

// MARK: Sorting
public struct EntityQuerySortableByProperty<Entity: AppEntity>: @unchecked Sendable {
  let path: PartialKeyPath<Entity>
  public init<Value>(_ keyPath: KeyPath<Entity, EntityProperty<Value>>) { path = keyPath }
}
@resultBuilder public enum EntityQuerySortingOptionsBuilder<Entity: AppEntity> {
  public static func buildExpression(_ option: EntityQuerySortableByProperty<Entity>) -> EntityQuerySortableByProperty<Entity> { option }
  public static func buildBlock(_ options: EntityQuerySortableByProperty<Entity>...) -> [EntityQuerySortableByProperty<Entity>] { options }
}
public struct EntityQuerySortingOptions<Entity: AppEntity>: Sendable {
  let all: [EntityQuerySortableByProperty<Entity>]
  public init() { all = [] }
  public init(@EntityQuerySortingOptionsBuilder<Entity> content: () -> [EntityQuerySortableByProperty<Entity>]) { all = content() }
  public subscript(_ keyPath: PartialKeyPath<Entity>) -> EntityQuerySortableByProperty<Entity>? { all.first { $0.path == keyPath } }
}
public struct EntityQuerySort<Entity: AppEntity>: @unchecked Sendable {
  public enum Ordering: Sendable { case ascending, descending }
  public let by: PartialKeyPath<Entity>, order: Ordering
  public init(_by by: PartialKeyPath<Entity>, order: Ordering) { self.by = by; self.order = order }
}
public enum EntityQueryComparatorMode: Sendable { case and, or }

/// A query that Shortcuts can filter and sort by properties.
public protocol EntityPropertyQuery: EntityQuery {
  associatedtype ComparatorMappingType
  static var properties: QueryProperties { get }
  static var sortingOptions: SortingOptions { get }
  static var findIntentDescription: IntentDescription? { get }
  func entities(matching comparators: [ComparatorMappingType], mode: ComparatorMode, sortedBy: [Sort<Entity>], limit: Int?) async throws -> [Entity]
}
extension EntityPropertyQuery {
  public typealias QueryProperties = EntityQueryProperties<Entity, ComparatorMappingType>
  public typealias SortingOptions = EntityQuerySortingOptions<Entity>
  public typealias ComparatorMode = EntityQueryComparatorMode
  public typealias Sort<E: AppEntity> = EntityQuerySort<E>
  public typealias SortableBy = EntityQuerySortableByProperty<Entity>
  public typealias Property<P: EntityProperty<V>, V> = EntityQueryProperty<Entity, Entity, P, V, ComparatorMappingType>
  public static var findIntentDescription: IntentDescription? { nil }
}

// MARK: Lists of options
/// One option, with a name and a picture of its own if the app gives them.
public struct IntentItem<Value>: @unchecked Sendable {
  public let value: Value, title: LocalizedStringResource?, subtitle: LocalizedStringResource?, image: DisplayRepresentation.Image?
  public init(_ value: Value) { self.value = value; title = nil; subtitle = nil; image = nil }
  public init(_ value: Value, title: LocalizedStringResource, subtitle: LocalizedStringResource? = nil, image: DisplayRepresentation.Image? = nil) { self.value = value; self.title = title; self.subtitle = subtitle; self.image = image }
  public var description: DisplayRepresentation? { title.map { DisplayRepresentation(title: $0, subtitle: subtitle, image: image) } ?? (value as? any InstanceDisplayRepresentable)?.displayRepresentation }
  @resultBuilder public enum Builder {
    public static func buildExpression(_ value: Value) -> [IntentItem] { [IntentItem(value)] }
    public static func buildExpression(_ item: IntentItem) -> [IntentItem] { [item] }
    public static func buildExpression(_ values: [Value]) -> [IntentItem] { values.map { IntentItem($0) } }
    public static func buildBlock(_ parts: [IntentItem]...) -> [IntentItem] { parts.flatMap { $0 } }
    public static func buildArray(_ parts: [[IntentItem]]) -> [IntentItem] { parts.flatMap { $0 } }
    public static func buildOptional(_ part: [IntentItem]?) -> [IntentItem] { part ?? [] }
    public static func buildEither(first: [IntentItem]) -> [IntentItem] { first }
    public static func buildEither(second: [IntentItem]) -> [IntentItem] { second }
  }
}
public struct IntentItemSection<Result>: @unchecked Sendable {
  public let title: LocalizedStringResource?, subtitle: LocalizedStringResource?, image: DisplayRepresentation.Image?, items: [IntentItem<Result>]
  public var description: DisplayRepresentation? { title.map { DisplayRepresentation(title: $0, subtitle: subtitle, image: image) } }
  private init(_ title: LocalizedStringResource?, _ subtitle: LocalizedStringResource?, _ image: DisplayRepresentation.Image?, _ items: [IntentItem<Result>]) { self.title = title; self.subtitle = subtitle; self.image = image; self.items = items }
  public init(_ title: LocalizedStringResource? = nil, items: [IntentItem<Result>]) { self.init(title, nil, nil, items) }
  @_disfavoredOverload public init(_ title: LocalizedStringResource? = nil, items: [Result]) { self.init(title, nil, nil, items.map { IntentItem($0) }) }
  @_disfavoredOverload public init(title: LocalizedStringResource, items: [Result]) { self.init(title, nil, nil, items.map { IntentItem($0) }) }
  public init(_ title: LocalizedStringResource, subtitle: LocalizedStringResource? = nil, image: DisplayRepresentation.Image? = nil, @IntentItem<Result>.Builder itemsBuilder: () -> [IntentItem<Result>]) { self.init(title, subtitle, image, itemsBuilder()) }
  public init(@IntentItem<Result>.Builder itemsBuilder: () -> [IntentItem<Result>]) { self.init(nil, nil, nil, itemsBuilder()) }
  @resultBuilder public enum Builder {
    public static func buildExpression(_ section: IntentItemSection) -> [IntentItemSection] { [section] }
    public static func buildBlock(_ parts: [IntentItemSection]...) -> [IntentItemSection] { parts.flatMap { $0 } }
    public static func buildArray(_ parts: [[IntentItemSection]]) -> [IntentItemSection] { parts.flatMap { $0 } }
    public static func buildOptional(_ part: [IntentItemSection]?) -> [IntentItemSection] { part ?? [] }
    public static func buildEither(first: [IntentItemSection]) -> [IntentItemSection] { first }
    public static func buildEither(second: [IntentItemSection]) -> [IntentItemSection] { second }
  }
}
public struct IntentItemCollection<Result>: @unchecked Sendable {
  public let promptLabel: LocalizedStringResource?, usesIndexedCollation: Bool, sections: [IntentItemSection<Result>]
  public var items: [Result] { sections.flatMap { $0.items.map(\.value) } }
  public static var empty: Self { Self(sections: []) }
  public init(promptLabel: LocalizedStringResource? = nil, usesIndexedCollation: Bool = false, sections: [IntentItemSection<Result>]) { self.promptLabel = promptLabel; self.usesIndexedCollation = usesIndexedCollation; self.sections = sections }
  public init(promptLabel: LocalizedStringResource? = nil, usesIndexedCollation: Bool = false, items: [Result]) { self.init(promptLabel: promptLabel, usesIndexedCollation: usesIndexedCollation, sections: [IntentItemSection(items: items)]) }
  public init(promptLabel: LocalizedStringResource? = nil, usesIndexedCollation: Bool = false, @IntentItemSection<Result>.Builder sectionsBuilder: () -> [IntentItemSection<Result>]) { self.init(promptLabel: promptLabel, usesIndexedCollation: usesIndexedCollation, sections: sectionsBuilder()) }
}
extension DynamicOptionsProvider {
  public typealias Item = IntentItem
  public typealias ItemSection = IntentItemSection
  public typealias ItemCollection = IntentItemCollection
}

// MARK: Many entities
/// Entities by their identifiers. They are looked up only when an intent asks for them.
public struct EntityCollection<Entity: AppEntity>: Sendable {
  public private(set) var identifiers: [Entity.ID]
  private var known: [Entity] = []
  public init(identifiers: [Entity.ID]) { self.identifiers = identifiers }
  public init(entities: [Entity]) { identifiers = entities.map(\.id); known = entities }
  public var count: Int { identifiers.count }
  public var isEmpty: Bool { identifiers.isEmpty }
  public func contains(_ entity: Entity) -> Bool { identifiers.contains(entity.id) }
  @_disfavoredOverload public func contains(_ identifier: Entity.ID) -> Bool { identifiers.contains(identifier) }
  public mutating func append(_ entity: Entity) { identifiers.append(entity.id); known.append(entity) }
  public mutating func append(contentsOf entities: [Entity]) { for entity in entities { append(entity) } }
  public mutating func remove(_ entity: Entity) { remove(entity.id) }
  @_disfavoredOverload public mutating func remove(_ identifier: Entity.ID) { identifiers.removeAll { $0 == identifier }; known.removeAll { $0.id == identifier } }
  public func resolvedEntities() async throws -> [Entity] {
    let missing = identifiers.filter { id in !known.contains { $0.id == id } }
    var found: [Entity] = []
    if !missing.isEmpty { func ask<Q: EntityQuery>(_ query: Q) async throws -> [Entity] { try await query.entities(for: missing as! [Q.Entity.ID]) as! [Entity] }; found = try await ask(Entity.defaultQuery) }
    return identifiers.compactMap { id in known.first { $0.id == id } ?? found.first { $0.id == id } }
  }
}
extension EntityCollection: _IntentValue {}

extension NSUserActivity {
  private final class Entities: @unchecked Sendable { let lock = NSLock(); let table = NSMapTable<NSUserActivity, NSString>.weakToStrongObjects(); var known: [String: EntityIdentifier] = [:] }
  private static let entities = Entities()
  /// The entity that the page is about, for Siri. Nothing here asks for it.
  public var appEntityIdentifier: EntityIdentifier? {
    get { Self.entities.lock.withLock { (Self.entities.table.object(forKey: self) as String?).flatMap { Self.entities.known[$0] } } }
    set {
      Self.entities.lock.withLock {
        guard let newValue else { return Self.entities.table.removeObject(forKey: self) }
        let key = "\(newValue.entityType)/\(newValue.identifier)"
        Self.entities.known[key] = newValue; Self.entities.table.setObject(key as NSString, forKey: self)
      }
    }
  }
}
/// Which entity something shown or stored stands for.
public struct EntityIdentifier: Hashable, Sendable {
  public let entityType: any AppEntity.Type, identifier: String
  public static var valueMaximumLength: Int { 1024 }
  public init<Entity: AppEntity>(for entity: Entity) { self.init(for: Entity.self, identifier: entity.id) }
  public init<Entity: AppEntity>(for type: Entity.Type, identifier: Entity.ID) { entityType = type; self.identifier = (identifier as? any EntityIdentifierConvertible)?.entityIdentifierString ?? "\(identifier)" }
  public init?(activityIdentifier: String) {
    guard let slash = activityIdentifier.firstIndex(of: "/"), let type = _entityTypes().first(where: { "\($0)" == activityIdentifier[..<slash] }) else { return nil }
    entityType = type; identifier = String(activityIdentifier[activityIdentifier.index(after: slash)...])
  }
  public static func == (a: Self, b: Self) -> Bool { a.entityType == b.entityType && a.identifier == b.identifier }
  public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(entityType)); hasher.combine(identifier) }
}
/// An identifier that is one on this device and another that is the same on all of a person's devices.
public struct SyncableEntityIdentifier<LocalID: EntityIdentifierConvertible & Hashable & Sendable, StableID: EntityIdentifierConvertible & Hashable & Sendable>: Hashable, Sendable, EntityIdentifierConvertible {
  public let local: LocalID, stable: StableID
  public init(local: LocalID, stable: StableID) { self.local = local; self.stable = stable }
  public init(id: LocalID) where LocalID == StableID { local = id; stable = id }
  public static func == (a: Self, b: Self) -> Bool { a.stable == b.stable }
  public func hash(into hasher: inout Hasher) { hasher.combine(stable) }
  public var entityIdentifierString: String { let local = local.entityIdentifierString; return "\(local.utf8.count):\(local)\(stable.entityIdentifierString)" }
  public static func entityIdentifier(for text: String) -> Self? {
    guard let colon = text.firstIndex(of: ":"), let count = Int(text[..<colon]) else { return nil }
    let rest = text[text.index(after: colon)...].utf8; guard count <= rest.count else { return nil }
    guard let local = LocalID.entityIdentifier(for: String(decoding: rest.prefix(count), as: UTF8.self)), let stable = StableID.entityIdentifier(for: String(decoding: rest.dropFirst(count), as: UTF8.self)) else { return nil }
    return Self(local: local, stable: stable)
  }
}
