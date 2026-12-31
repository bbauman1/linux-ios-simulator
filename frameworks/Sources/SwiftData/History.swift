import Foundation

// What was saved in a store, transaction by transaction. It is kept for as long as the app runs; a new start begins with an empty history.

public protocol HistoryToken: Comparable, Codable, Sendable {
  associatedtype TokenType
  var tokenValue: TokenType? { get }
}
public protocol HistoryTransaction: Sendable {
  associatedtype TokenType: HistoryToken
  associatedtype TransactionIdentifier: Comparable
  var author: String? { get }
  var changes: [HistoryChange] { get }
  var storeIdentifier: String { get }
  var timestamp: Date { get }
  var token: TokenType { get }
  var transactionIdentifier: TransactionIdentifier { get }
}
public protocol HistoryInsert<Model>: Sendable {
  associatedtype ChangeIdentifier
  associatedtype Model: PersistentModel
  associatedtype TransactionIdentifier
  var changeIdentifier: ChangeIdentifier { get }
  var changedPersistentIdentifier: PersistentIdentifier { get }
  var transactionIdentifier: TransactionIdentifier { get }
}
public protocol HistoryUpdate<Model>: Sendable {
  associatedtype ChangeIdentifier
  associatedtype Model: PersistentModel
  associatedtype TransactionIdentifier
  var changeIdentifier: ChangeIdentifier { get }
  var changedPersistentIdentifier: PersistentIdentifier { get }
  var transactionIdentifier: TransactionIdentifier { get }
  var updatedAttributes: [any PartialKeyPath<Model> & Sendable] { get }
}
public protocol HistoryDelete<Model>: Sendable {
  associatedtype ChangeIdentifier
  associatedtype Model: PersistentModel
  associatedtype TransactionIdentifier
  var changeIdentifier: ChangeIdentifier { get }
  var changedPersistentIdentifier: PersistentIdentifier { get }
  var transactionIdentifier: TransactionIdentifier { get }
  var tombstone: HistoryTombstone<Model> { get }
}
/// What is left of a deleted model. Values that a model asks to keep aren't kept yet.
public struct HistoryTombstone<Model: PersistentModel>: Sendable {
  init() {}
  public subscript<T>(_ keyPath: KeyPath<Model, T>) -> T? { nil }
}
public enum HistoryChange: Sendable {
  case insert(any HistoryInsert)
  case update(any HistoryUpdate)
  case delete(any HistoryDelete)
  public var changedPersistentIdentifier: PersistentIdentifier {
    switch self {
    case .insert(let change): change.changedPersistentIdentifier
    case .update(let change): change.changedPersistentIdentifier
    case .delete(let change): change.changedPersistentIdentifier
    }
  }
}
public struct DefaultHistoryInsert<Model: PersistentModel>: HistoryInsert, Hashable {
  public let changeIdentifier: Int64, changedPersistentIdentifier: PersistentIdentifier, transactionIdentifier: Int64
}
public struct DefaultHistoryUpdate<Model: PersistentModel>: HistoryUpdate, Hashable {
  public let changeIdentifier: Int64, changedPersistentIdentifier: PersistentIdentifier, transactionIdentifier: Int64
  /// Which properties changed isn't recorded yet.
  public var updatedAttributes: [any PartialKeyPath<Model> & Sendable] { [] }
}
public struct DefaultHistoryDelete<Model: PersistentModel>: HistoryDelete, Hashable {
  public let changeIdentifier: Int64, changedPersistentIdentifier: PersistentIdentifier, transactionIdentifier: Int64
  public var tombstone: HistoryTombstone<Model> { .init() }
}
/// Its number is the time of the save, so that a token which an app has kept from an earlier start still comes before everything new.
public struct DefaultHistoryToken: HistoryToken, Hashable, Identifiable {
  let store: String, number: Int64
  public var tokenValue: [String: Int64]? { [store: number] }
  public var id: Self { self }
  public static func < (a: Self, b: Self) -> Bool { a.number < b.number }
}
public struct DefaultHistoryTransaction: HistoryTransaction {
  public let author: String?, bundleIdentifier: String, processIdentifier: String, changes: [HistoryChange], storeIdentifier: String, timestamp: Date
  public let transactionIdentifier: Int64, token: DefaultHistoryToken
}
public struct HistoryDescriptor<Transaction: HistoryTransaction>: Sendable {
  public var predicate: Predicate<Transaction>?, sortBy: [SortDescriptor<Transaction>], fetchLimit: UInt64 = 0
  public init(predicate: Predicate<Transaction>? = nil, sortBy: [SortDescriptor<Transaction>] = []) { self.predicate = predicate; self.sortBy = sortBy }
}

extension Store {
  /// Called after a save, with the models' final identifiers.
  func record(inserted: [any PersistentModel], updated: [any PersistentModel], deleted: [any PersistentModel], author: String?) {
    guard !(inserted.isEmpty && updated.isEmpty && deleted.isEmpty) else { return }
    historyLock.withLock {
      let now = Date(), number = max(Int64(now.timeIntervalSince1970 * 1_000_000), (history.last?.transactionIdentifier ?? 0) + 1)
      var count: Int64 = 0
      func next() -> Int64 { count += 1; return count }
      func insert<M: PersistentModel>(_ model: M) -> HistoryChange { .insert(DefaultHistoryInsert<M>(changeIdentifier: next(), changedPersistentIdentifier: model.persistentModelID, transactionIdentifier: number)) }
      func update<M: PersistentModel>(_ model: M) -> HistoryChange { .update(DefaultHistoryUpdate<M>(changeIdentifier: next(), changedPersistentIdentifier: model.persistentModelID, transactionIdentifier: number)) }
      func delete<M: PersistentModel>(_ model: M) -> HistoryChange { .delete(DefaultHistoryDelete<M>(changeIdentifier: next(), changedPersistentIdentifier: model.persistentModelID, transactionIdentifier: number)) }
      let changes = inserted.map { insert($0) } + updated.map { update($0) } + deleted.map { delete($0) }
      history.append(.init(author: author, bundleIdentifier: Bundle.main.bundleIdentifier ?? "", processIdentifier: ProcessInfo.processInfo.processName, changes: changes, storeIdentifier: identifier, timestamp: now,
                           transactionIdentifier: number, token: .init(store: identifier, number: number)))
      // A long run would fill the memory
      if history.count > 10_000 { history.removeFirst(1_000) }
    }
  }
}
extension ModelContext {
  private func transactions<T: HistoryTransaction>(_ descriptor: HistoryDescriptor<T>, _ store: Store) throws -> [T] {
    try store.historyLock.withLock { store.history }.compactMap { $0 as? T }.filter { try descriptor.predicate?.evaluate($0) ?? true }
  }
  /// The oldest first, unless the descriptor says otherwise.
  public func fetchHistory<T: HistoryTransaction>(_ descriptor: HistoryDescriptor<T>) throws -> [T] {
    var all = try container.allStores.flatMap { try transactions(descriptor, $0) }
    if descriptor.sortBy.isEmpty { all.sort { $0.timestamp < $1.timestamp } } else { all.sort(using: descriptor.sortBy) }
    return descriptor.fetchLimit > 0 ? Array(all.prefix(Int(descriptor.fetchLimit))) : all
  }
  public func deleteHistory<T: HistoryTransaction>(_ descriptor: HistoryDescriptor<T>) throws {
    for store in container.allStores {
      let gone = Set(try transactions(descriptor, store).compactMap { ($0 as? DefaultHistoryTransaction)?.transactionIdentifier })
      store.historyLock.withLock { store.history.removeAll { gone.contains($0.transactionIdentifier) } }
    }
  }
}
