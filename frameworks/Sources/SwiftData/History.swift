import Foundation
import FoundationAdditions

// What every save changed, kept in the store. Apps read it to follow what a widget, an extension or a background task saved.

public protocol HistoryInsert<Model>: Sendable {
  associatedtype Model: PersistentModel
  associatedtype ChangeIdentifier: Comparable, Hashable, Sendable
  associatedtype TransactionIdentifier: Comparable, Hashable, Sendable
  var changeIdentifier: ChangeIdentifier { get }
  var changedPersistentIdentifier: PersistentIdentifier { get }
  var transactionIdentifier: TransactionIdentifier { get }
}
public protocol HistoryUpdate<Model>: Sendable {
  associatedtype Model: PersistentModel
  associatedtype ChangeIdentifier: Comparable, Hashable, Sendable
  associatedtype TransactionIdentifier: Comparable, Hashable, Sendable
  typealias PropertyUpdate = any PartialKeyPath<Model> & Sendable
  var changeIdentifier: ChangeIdentifier { get }
  var changedPersistentIdentifier: PersistentIdentifier { get }
  var transactionIdentifier: TransactionIdentifier { get }
  var updatedAttributes: [any PartialKeyPath<Model> & Sendable] { get }
}
public protocol HistoryDelete<Model>: Sendable {
  associatedtype Model: PersistentModel
  associatedtype ChangeIdentifier: Comparable, Hashable, Sendable
  associatedtype TransactionIdentifier: Comparable, Hashable, Sendable
  var changeIdentifier: ChangeIdentifier { get }
  var changedPersistentIdentifier: PersistentIdentifier { get }
  var transactionIdentifier: TransactionIdentifier { get }
  var tombstone: HistoryTombstone<Model> { get }
}
public enum HistoryChange: Sendable {
  case insert(any HistoryInsert), update(any HistoryUpdate), delete(any HistoryDelete)
  public var changedPersistentIdentifier: PersistentIdentifier { switch self { case .insert(let c): c.changedPersistentIdentifier; case .update(let c): c.changedPersistentIdentifier; case .delete(let c): c.changedPersistentIdentifier } }
}
/// The values that `@Attribute(.preserveValueOnDeletion)` keeps of a deleted model
public struct HistoryTombstone<Model: PersistentModel>: Sequence, @unchecked Sendable {
  let values: [(path: PartialKeyPath<Model>, value: any Sendable)]
  public subscript(keyPath: PartialKeyPath<Model>) -> (any Sendable)? { values.first { $0.path == keyPath }?.value }
  public func makeIterator() -> AnyIterator<(PartialKeyPath<Model>, any Sendable)> { AnyIterator(values.lazy.map { ($0.path, $0.value) }.makeIterator()) }
}

public struct DefaultHistoryInsert<Model: PersistentModel>: HistoryInsert, Hashable {
  public let changeIdentifier: Int64, changedPersistentIdentifier: PersistentIdentifier, transactionIdentifier: Int64
}
public struct DefaultHistoryUpdate<Model: PersistentModel>: HistoryUpdate, Hashable, @unchecked Sendable {
  public let changeIdentifier: Int64, changedPersistentIdentifier: PersistentIdentifier, transactionIdentifier: Int64
  let paths: [PartialKeyPath<Model>]
  public var updatedAttributes: [any PartialKeyPath<Model> & Sendable] { paths.map { unsafeBitCast($0, to: (any PartialKeyPath<Model> & Sendable).self) } }
}
public struct DefaultHistoryDelete<Model: PersistentModel>: HistoryDelete, Hashable {
  public let changeIdentifier: Int64, changedPersistentIdentifier: PersistentIdentifier, transactionIdentifier: Int64, tombstone: HistoryTombstone<Model>
  public static func == (a: Self, b: Self) -> Bool { a.changeIdentifier == b.changeIdentifier && a.changedPersistentIdentifier == b.changedPersistentIdentifier }
  public func hash(into hasher: inout Hasher) { hasher.combine(changeIdentifier) }
}

public protocol HistoryToken: Codable, Comparable, Hashable, Identifiable, Sendable {
  associatedtype TokenType
  var storeIdentifier: String { get }
  var tokenValue: TokenType? { get }
}
public protocol HistoryTransaction: Hashable, Identifiable, Sendable {
  associatedtype TokenType: HistoryToken
  associatedtype TransactionIdentifier: Comparable, Hashable, Sendable
  var author: String? { get }
  var changes: [HistoryChange] { get }
  var storeIdentifier: String { get }
  var timestamp: Date { get }
  var token: TokenType { get }
  var transactionIdentifier: TransactionIdentifier { get }
}
/// How far somebody has read, in each store
public struct DefaultHistoryToken: HistoryToken {
  public let tokenValue: [String: Int64]?
  public var storeIdentifier: String { tokenValue?.keys.min() ?? "" }
  public var id: Self { self }
  /// Tokens of different stores have no order.
  public static func < (a: Self, b: Self) -> Bool {
    let mine = a.tokenValue ?? [:], common = (b.tokenValue ?? [:]).filter { mine[$0.key] != nil }
    return common.contains { mine[$0.key]! < $0.value } && common.allSatisfy { mine[$0.key]! <= $0.value }
  }
}
public struct DefaultHistoryTransaction: HistoryTransaction, @unchecked Sendable {
  public let transactionIdentifier: Int64, timestamp: Date, author: String?, bundleIdentifier: String, processIdentifier: String, storeIdentifier: String
  public internal(set) var changes: [HistoryChange]
  public var token: DefaultHistoryToken { DefaultHistoryToken(tokenValue: [storeIdentifier: transactionIdentifier]) }
  public var id: Int64 { transactionIdentifier }
  public static func == (a: Self, b: Self) -> Bool { a.transactionIdentifier == b.transactionIdentifier && a.storeIdentifier == b.storeIdentifier }
  public func hash(into hasher: inout Hasher) { hasher.combine(transactionIdentifier) }
}
public struct HistoryDescriptor<TransactionType: HistoryTransaction> {
  public var predicate: Predicate<TransactionType>?, sortBy: [SortDescriptor<TransactionType>] = []
  /// 0 for all
  public var fetchLimit: UInt64 = 0
  public init(predicate: Predicate<TransactionType>? = nil) { self.predicate = predicate }
  public init(predicate: Predicate<TransactionType>? = nil, sortBy: [SortDescriptor<TransactionType>]) { self.predicate = predicate; self.sortBy = sortBy }
}
extension HistoryDescriptor: Sendable where TransactionType: Sendable {}
public protocol HistoryProviding: DataStore {
  associatedtype HistoryType: HistoryTransaction
  static var historyType: HistoryType.Type { get }
  func fetchHistory(_ descriptor: HistoryDescriptor<HistoryType>) throws -> [HistoryType]
  func deleteHistory(_ descriptor: HistoryDescriptor<HistoryType>) throws
}

extension ModelContext {
  public func fetchHistory<T: HistoryTransaction>(_ descriptor: HistoryDescriptor<T>) throws -> [T] {
    guard T.self == DefaultHistoryTransaction.self else { throw SwiftDataError.invalidTransactionFetchRequest }
    var found = try container.allStores.flatMap { try $0.history(container.schema) } as! [T]
    if let predicate = descriptor.predicate { found = try found.filter { try predicate.evaluate($0) } }
    if !descriptor.sortBy.isEmpty { found.sort(using: descriptor.sortBy) }
    return descriptor.fetchLimit > 0 ? Array(found.prefix(Int(clamping: descriptor.fetchLimit))) : found
  }
  public func deleteHistory<T: HistoryTransaction>(_ descriptor: HistoryDescriptor<T>) throws {
    let found = try fetchHistory(descriptor) as! [DefaultHistoryTransaction]
    for store in container.allStores { let mine = found.filter { $0.storeIdentifier == store.identifier }; if !mine.isEmpty { try store.forget(mine.map(\.transactionIdentifier)) } }
  }
}

// MARK: In the store
/// What a save did to one row
struct HistoryEntry { var id: PersistentIdentifier, kind: Int64, names: Set<String> = [], left: [String: Column] = [:]
  static func inserted(_ id: PersistentIdentifier) -> Self { Self(id: id, kind: 0) }
  static func updated(_ backing: ModelBacking) -> Self { Self(id: backing.id, kind: 1, names: backing.changedNames) }
  static func deleted(_ backing: ModelBacking) -> Self {
    let kept = backing.entity.properties.filter { $0.target == nil && $0.attribute.options.contains(.preserveValueOnDeletion) }
    return Self(id: backing.id, kind: 2, left: Dictionary(uniqueKeysWithValues: kept.map { ($0.name, backing.column($0)) }))
  }
}
/// A column as something a property list can hold
private func packed(_ column: Column) -> [Any]? { switch column { case .null: nil; case .int(let v): ["i", v]; case .real(let v): ["r", v]; case .text(let v): ["t", v]; case .blob(let v): ["b", v] } }
private func unpacked(_ item: Any?) -> Column? {
  guard let item = item as? [Any], item.count == 2, let kind = item[0] as? String else { return nil }
  switch kind { case "i": return (item[1] as? NSNumber).map { .int($0.int64Value) }; case "r": return (item[1] as? NSNumber).map { .real($0.doubleValue) }; case "t": return (item[1] as? String).map { .text($0) }; default: return (item[1] as? Data).map { .blob($0) } }
}

extension Store {
  func prepareHistory() throws {
    try run("CREATE TABLE IF NOT EXISTS _saves (id INTEGER PRIMARY KEY AUTOINCREMENT, time REAL, author TEXT, bundle TEXT, process TEXT)")
    try run("CREATE TABLE IF NOT EXISTS _save_changes (id INTEGER PRIMARY KEY AUTOINCREMENT, save INTEGER NOT NULL, entity TEXT, key INTEGER, kind INTEGER, properties TEXT, tombstone BLOB)")
    try run("CREATE INDEX IF NOT EXISTS _save_changes_save ON _save_changes (save)")
  }
  func record(_ entries: [HistoryEntry], author: String?) throws {
    guard !entries.isEmpty else { return }
    try run("INSERT INTO _saves (time, author, bundle, process) VALUES (?, ?, ?, ?)", [.real(Date().timeIntervalSinceReferenceDate), author.map { .text($0) } ?? .null, .text(Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName), .text(ProcessInfo.processInfo.processName)])
    guard case .int(let save)? = try run("SELECT last_insert_rowid()").first?.first else { return }
    for entry in entries {
      let left = entry.left.compactMapValues(packed), data = left.isEmpty ? nil : try PropertyListSerialization.data(fromPropertyList: left, format: .binary, options: 0)
      try run("INSERT INTO _save_changes (save, entity, key, kind, properties, tombstone) VALUES (?, ?, ?, ?, ?, ?)", [.int(save), .text(entry.id.entityName), .int(entry.id.key), .int(entry.kind), entry.names.isEmpty ? .null : .text(entry.names.sorted().joined(separator: "\n")), data.map { .blob($0) } ?? .null])
    }
  }
  func forget(_ saves: [Int64]) throws { try transaction { for save in saves { try run("DELETE FROM _save_changes WHERE save = ?", [.int(save)]); try run("DELETE FROM _saves WHERE id = ?", [.int(save)]) } } }
  func history(_ schema: Schema) throws -> [DefaultHistoryTransaction] {
    func text(_ column: Column) -> String? { if case .text(let value) = column { value } else { nil } }
    func number(_ column: Column) -> Int64 { if case .int(let value) = column { value } else { 0 } }
    let entities = Dictionary(uniqueKeysWithValues: schema.models.map { ($0.name, $0) }); var changes: [Int64: [HistoryChange]] = [:]
    // A model that left the schema has no type to speak of.
    for row in try run("SELECT id, save, entity, key, kind, properties, tombstone FROM _save_changes ORDER BY id") {
      guard let entity = entities[text(row[2]) ?? ""] else { continue }
      let left: [String: Any]; if case .blob(let data) = row[6] { left = (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any] ?? [:] } else { left = [:] }
      let id = PersistentIdentifier(storeIdentifier: identifier, entityName: entity.name, key: number(row[3])), names = text(row[5])?.split(separator: "\n").map(String.init) ?? []
      func change<M: PersistentModel>(_ type: M.Type) -> HistoryChange {
        func paths(_ names: some Sequence<String>) -> [(PropertyInfo, PartialKeyPath<M>)] { names.compactMap { name in entity.byName[name].flatMap { p in (p.path as? PartialKeyPath<M>).map { (p, $0) } } } }
        switch number(row[4]) {
        case 0: return .insert(DefaultHistoryInsert<M>(changeIdentifier: number(row[0]), changedPersistentIdentifier: id, transactionIdentifier: number(row[1])))
        case 1: return .update(DefaultHistoryUpdate<M>(changeIdentifier: number(row[0]), changedPersistentIdentifier: id, transactionIdentifier: number(row[1]), paths: paths(names).map(\.1)))
        default:
          let values = paths(left.keys.sorted()).compactMap { p, path -> (path: PartialKeyPath<M>, value: any Sendable)? in
            guard var value = unpacked(left[p.name]).flatMap(p.decode) else { return nil }
            if let optional = value as? any AnyOptional { guard let inner = optional.unwrapped else { return nil }; value = inner }
            return (path, _sendable(value))
          }
          return .delete(DefaultHistoryDelete<M>(changeIdentifier: number(row[0]), changedPersistentIdentifier: id, transactionIdentifier: number(row[1]), tombstone: HistoryTombstone(values: values)))
        }
      }
      changes[number(row[1]), default: []].append(change(entity.type))
    }
    return try run("SELECT id, time, author, bundle, process FROM _saves ORDER BY id").map { row in
      let time: Date = if case .real(let value) = row[1] { Date(timeIntervalSinceReferenceDate: value) } else { .distantPast }
      return DefaultHistoryTransaction(transactionIdentifier: number(row[0]), timestamp: time, author: text(row[2]), bundleIdentifier: text(row[3]) ?? "", processIdentifier: text(row[4]) ?? "", storeIdentifier: identifier, changes: changes[number(row[0])] ?? [])
    }
  }
}
/// Everything that a model can keep is a value, though its type may not say so.
private func _sendable(_ value: Any) -> any Sendable { func open<T>(_ value: T) -> any Sendable { unsafeBitCast(value as Any, to: (any Sendable).self) }; return open(value) }

/// Counts the saves that change certain models. iOS 27.
public final class HistoryObserver: Observable, @unchecked Sendable {
  public let modelContainer: ModelContainer, observedModels: [any PersistentModel.Type], authors: Set<String>
  public private(set) var historyTokens: [String: any HistoryToken]
  private let changes = _ChangeCounter(), lock = NSLock()
  private var seen: [String: Int64], watcher: (any NSObjectProtocol)?
  public var eventCounter: Int { changes.value }
  public init(historyTokens: [String: any HistoryToken]? = nil, observedModels: [any PersistentModel.Type] = [], authors: Set<String> = [], modelContainer: ModelContainer, isolation: isolated (any Actor)? = #isolation) throws {
    self.modelContainer = modelContainer; self.observedModels = observedModels; self.authors = authors; self.historyTokens = historyTokens ?? [:]
    var seen: [String: Int64] = [:]
    for store in modelContainer.allStores { seen[store.identifier] = try (historyTokens?[store.identifier] as? DefaultHistoryToken)?.tokenValue?[store.identifier] ?? store.history(modelContainer.schema).last?.transactionIdentifier ?? 0 }
    self.seen = seen
    watcher = NotificationCenter.default.addObserver(forName: ModelContext.didSave, object: nil, queue: nil) { [weak self] note in if (note.object as? ModelContext)?.container === self?.modelContainer { self?.look() } }
    look()
  }
  deinit { if let watcher { NotificationCenter.default.removeObserver(watcher) } }
  private func look() {
    let names = Set(observedModels.flatMap(modelContainer.family).map(\.name))
    let news = lock.withLock { () -> Bool in
      var found = false
      for store in modelContainer.allStores {
        let new = ((try? store.history(modelContainer.schema)) ?? []).filter { $0.transactionIdentifier > seen[store.identifier] ?? 0 }; guard let last = new.last else { continue }
        seen[store.identifier] = last.transactionIdentifier; historyTokens[store.identifier] = last.token
        if new.contains(where: { save in (authors.isEmpty || authors.contains(save.author ?? "")) && (names.isEmpty || save.changes.contains { names.contains($0.changedPersistentIdentifier.entityName) }) }) { found = true }
      }
      return found
    }
    if news { changes.increase() }
  }
}
