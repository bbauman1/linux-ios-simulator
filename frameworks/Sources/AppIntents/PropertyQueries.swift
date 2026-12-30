import Foundation

// What Shortcuts' "Find" actions ask of an app: which properties can be filtered, how, and what can be sorted.
public enum EntityQueryComparatorMode: Sendable { case and, or }
public struct EntityQuerySort<Entity: AppEntity>: @unchecked Sendable {
  public enum Ordering: Sendable { case ascending, descending }
  public let by: PartialKeyPath<Entity>, order: Ordering
  public init(by: PartialKeyPath<Entity>, order: Ordering) { self.by = by; self.order = order }
}

public protocol EntityPropertyQuery: EntityQuery {
  associatedtype ComparatorMappingType: Sendable
  static var properties: EntityQueryProperties<Entity, ComparatorMappingType> { get }
  static var sortingOptions: EntityQuerySortingOptions<Entity> { get }
  static var findIntentDescription: IntentDescription? { get }
  func entities(matching comparators: [ComparatorMappingType], mode: EntityQueryComparatorMode, sortedBy: [EntityQuerySort<Entity>], limit: Int?) async throws -> [Entity]
}
extension EntityPropertyQuery {
  public typealias ComparatorMode = EntityQueryComparatorMode
  public typealias QueryProperties = EntityQueryProperties<Entity, ComparatorMappingType>
  public typealias SortingOptions = EntityQuerySortingOptions<Entity>
  public typealias Sort = EntityQuerySort<Entity>
  public typealias Property<Value> = EntityQueryProperty<Entity, Value, ComparatorMappingType>
  public typealias SortableBy = EntityQuerySortableByProperty<Entity>
  public static var findIntentDescription: IntentDescription? { nil }
}

/// One way to filter by a property. `map` makes the app's own value from what the person typed: one value, or two for a range.
public struct EntityQueryComparator<Mapped>: Sendable {
  public enum Kind: Sendable { case equalTo, notEqualTo, contains, hasPrefix, hasSuffix, lessThan, lessThanOrEqualTo, greaterThan, greaterThanOrEqualTo, isBetween }
  public let kind: Kind, _map: @Sendable ([Any]) -> Mapped?
}
public struct EqualToComparator<Value, Mapped>: Sendable { let map: @Sendable (Value) -> Mapped; public init(_ map: @escaping @Sendable (Value) -> Mapped) { self.map = map } }
public struct NotEqualToComparator<Value, Mapped>: Sendable { let map: @Sendable (Value) -> Mapped; public init(_ map: @escaping @Sendable (Value) -> Mapped) { self.map = map } }
public struct ContainsComparator<Value, Mapped>: Sendable { let map: @Sendable (Value) -> Mapped; public init(_ map: @escaping @Sendable (Value) -> Mapped) { self.map = map } }
public struct HasPrefixComparator<Value, Mapped>: Sendable { let map: @Sendable (Value) -> Mapped; public init(_ map: @escaping @Sendable (Value) -> Mapped) { self.map = map } }
public struct HasSuffixComparator<Value, Mapped>: Sendable { let map: @Sendable (Value) -> Mapped; public init(_ map: @escaping @Sendable (Value) -> Mapped) { self.map = map } }
public struct LessThanComparator<Value, Mapped>: Sendable { let map: @Sendable (Value) -> Mapped; public init(_ map: @escaping @Sendable (Value) -> Mapped) { self.map = map } }
public struct LessThanOrEqualToComparator<Value, Mapped>: Sendable { let map: @Sendable (Value) -> Mapped; public init(_ map: @escaping @Sendable (Value) -> Mapped) { self.map = map } }
public struct GreaterThanComparator<Value, Mapped>: Sendable { let map: @Sendable (Value) -> Mapped; public init(_ map: @escaping @Sendable (Value) -> Mapped) { self.map = map } }
public struct GreaterThanOrEqualToComparator<Value, Mapped>: Sendable { let map: @Sendable (Value) -> Mapped; public init(_ map: @escaping @Sendable (Value) -> Mapped) { self.map = map } }
public struct IsBetweenComparator<Value, Mapped>: Sendable { let map: @Sendable (Value, Value) -> Mapped; public init(_ map: @escaping @Sendable (Value, Value) -> Mapped) { self.map = map } }

@resultBuilder public enum EntityQueryComparatorsBuilder<Value, Mapped> {
  public typealias One = EntityQueryComparator<Mapped>
  static func one<V>(_ kind: One.Kind, _ map: @escaping @Sendable (V) -> Mapped) -> [One] { [One(kind: kind) { ($0.first as? V).map(map) }] }
  public static func buildExpression(_ c: EqualToComparator<Value, Mapped>) -> [One] { one(.equalTo, c.map) }
  public static func buildExpression(_ c: NotEqualToComparator<Value, Mapped>) -> [One] { one(.notEqualTo, c.map) }
  public static func buildExpression(_ c: LessThanComparator<Value, Mapped>) -> [One] { one(.lessThan, c.map) }
  public static func buildExpression(_ c: LessThanOrEqualToComparator<Value, Mapped>) -> [One] { one(.lessThanOrEqualTo, c.map) }
  public static func buildExpression(_ c: GreaterThanComparator<Value, Mapped>) -> [One] { one(.greaterThan, c.map) }
  public static func buildExpression(_ c: GreaterThanOrEqualToComparator<Value, Mapped>) -> [One] { one(.greaterThanOrEqualTo, c.map) }
  public static func buildExpression(_ c: IsBetweenComparator<Value, Mapped>) -> [One] {
    [One(kind: .isBetween) { given in given.count == 2 ? (given[0] as? Value).flatMap { a in (given[1] as? Value).map { c.map(a, $0) } } : nil }]
  }
  // Parts of a text, also where the property itself is optional
  public static func buildExpression(_ c: ContainsComparator<String, Mapped>) -> [One] { one(.contains, c.map) }
  public static func buildExpression(_ c: HasPrefixComparator<String, Mapped>) -> [One] { one(.hasPrefix, c.map) }
  public static func buildExpression(_ c: HasSuffixComparator<String, Mapped>) -> [One] { one(.hasSuffix, c.map) }
  public static func buildBlock(_ parts: [One]...) -> [One] { parts.flatMap { $0 } }
}

public struct EntityQueryProperty<Entity: AppEntity, Value, Mapped>: @unchecked Sendable {
  let path: PartialKeyPath<Entity>, comparators: [EntityQueryComparator<Mapped>]
  public init(_ path: KeyPath<Entity, EntityProperty<Value>>, @EntityQueryComparatorsBuilder<Value, Mapped> comparators: () -> [EntityQueryComparator<Mapped>]) {
    self.path = path; self.comparators = comparators()
  }
}
public struct EntityQueryProperties<Entity: AppEntity, Mapped>: @unchecked Sendable {
  public let _all: [(path: PartialKeyPath<Entity>, comparators: [EntityQueryComparator<Mapped>])]
  @resultBuilder public enum Builder {
    public typealias Part = [(path: PartialKeyPath<Entity>, comparators: [EntityQueryComparator<Mapped>])]
    public static func buildExpression<V>(_ p: EntityQueryProperty<Entity, V, Mapped>) -> Part { [(p.path, p.comparators)] }
    public static func buildBlock(_ parts: Part...) -> Part { parts.flatMap { $0 } }
  }
  public init(@Builder properties: () -> Builder.Part) { _all = properties() }
}

public struct EntityQuerySortableByProperty<Entity: AppEntity>: @unchecked Sendable {
  let path: PartialKeyPath<Entity>
  public init<V>(_ path: KeyPath<Entity, EntityProperty<V>>) { self.path = path }
}
public struct EntityQuerySortingOptions<Entity: AppEntity>: @unchecked Sendable {
  public let _paths: [PartialKeyPath<Entity>]
  @resultBuilder public enum Builder {
    public static func buildExpression(_ s: EntityQuerySortableByProperty<Entity>) -> [EntityQuerySortableByProperty<Entity>] { [s] }
    public static func buildBlock(_ parts: [EntityQuerySortableByProperty<Entity>]...) -> [EntityQuerySortableByProperty<Entity>] { parts.flatMap { $0 } }
  }
  public init(@Builder options: () -> [EntityQuerySortableByProperty<Entity>]) { _paths = options().map(\.path) }
}

// MARK: What is on the screen

/// Names one of the app's things, so that Siri can be asked about it.
public struct EntityIdentifier: Hashable, @unchecked Sendable {
  let type: String
  public let identifier: String
  public init<E: AppEntity>(for entity: E) where E.ID: EntityIdentifierConvertible { self.init(for: E.self, identifier: entity.id) }
  public init<E: AppEntity>(for type: E.Type, identifier: E.ID) where E.ID: EntityIdentifierConvertible { self.type = String(reflecting: type); self.identifier = identifier.entityIdentifierString }
}
nonisolated(unsafe) private var activityKey = 0
extension NSUserActivity {
  public var appEntityIdentifier: EntityIdentifier? {
    get { objc_getAssociatedObject(self, &activityKey) as? EntityIdentifier }
    set { objc_setAssociatedObject(self, &activityKey, newValue, .OBJC_ASSOCIATION_RETAIN) }
  }
}
