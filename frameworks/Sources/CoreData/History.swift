import Foundation
import FoundationAdditions

// Persistent history: what every save changed, kept in the store itself when its description asks for that. Apps read it to follow what a
// widget, an extension or a background task saved.

/// How far somebody has read, in each store
open class NSPersistentHistoryToken: NSObject, NSSecureCoding, NSCopying, @unchecked Sendable {
  let last: [String: Int64]
  init(_ last: [String: Int64]) { self.last = last }
  public static var supportsSecureCoding: Bool { true }
  public required init?(coder: NSCoder) {
    guard let text = coder.decodeObject(of: NSString.self, forKey: "stores"), let last = try? JSONDecoder().decode([String: Int64].self, from: Data(String(describing: text).utf8)) else { return nil }
    self.last = last
  }
  public func encode(with coder: NSCoder) { let encoder = JSONEncoder(); encoder.outputFormatting = .sortedKeys; coder.encode(String(decoding: (try? encoder.encode(last)) ?? Data("{}".utf8), as: UTF8.self) as NSString, forKey: "stores") }
  public func copy(with zone: NSZone? = nil) -> Any { self }
  open override func isEqual(_ other: Any?) -> Bool { (other as? NSPersistentHistoryToken)?.last == last }
  open override var hash: Int { last.hashValue }
  open override var description: String { "<NSPersistentHistoryToken - \(last)>" }
}
public enum NSPersistentHistoryResultType: Int, Sendable { case statusOnly = 0, objectIDs, count, transactionsOnly, changesOnly, transactionsAndChanges }
public enum NSPersistentHistoryChangeType: Int, Sendable { case insert = 0, update, delete }

open class NSPersistentHistoryChangeRequest: NSPersistentStoreRequest, @unchecked Sendable {
  open var resultType = NSPersistentHistoryResultType.transactionsAndChanges
  open var fetchRequest: _NSFetchRequestBase?
  open private(set) var token: NSPersistentHistoryToken?
  var since: Date?, number: (store: String, number: Int64)?, deletes = false
  private static func make(_ deletes: Bool, _ token: NSPersistentHistoryToken? = nil, _ date: Date? = nil, _ transaction: NSPersistentHistoryTransaction? = nil) -> NSPersistentHistoryChangeRequest {
    let new = NSPersistentHistoryChangeRequest(); new.deletes = deletes; new.token = token; new.since = date; new.number = transaction.map { ($0.storeID, $0.transactionNumber) }
    if deletes { new.resultType = .statusOnly }; return new
  }
  open class func fetchHistory(after date: Date) -> NSPersistentHistoryChangeRequest { make(false, nil, date) }
  open class func fetchHistory(after token: NSPersistentHistoryToken?) -> NSPersistentHistoryChangeRequest { make(false, token) }
  open class func fetchHistory(after transaction: NSPersistentHistoryTransaction?) -> NSPersistentHistoryChangeRequest { make(false, transaction?.token) }
  open class func fetchHistory(withFetch request: _NSFetchRequestBase) -> NSPersistentHistoryChangeRequest { let new = make(false); new.fetchRequest = request; return new }
  open class func deleteHistory(before date: Date) -> NSPersistentHistoryChangeRequest { make(true, nil, date) }
  open class func deleteHistory(before token: NSPersistentHistoryToken?) -> NSPersistentHistoryChangeRequest { make(true, token) }
  open class func deleteHistory(before transaction: NSPersistentHistoryTransaction?) -> NSPersistentHistoryChangeRequest { make(true, nil, nil, transaction) }
}
open class NSPersistentHistoryResult: NSPersistentStoreResult, @unchecked Sendable {
  public let result: Any?, resultType: NSPersistentHistoryResultType
  init(_ result: Any?, _ type: NSPersistentHistoryResultType) { self.result = result; resultType = type }
}

open class NSPersistentHistoryTransaction: NSObject, NSCopying, _KeyValueReadable, @unchecked Sendable {
  public let timestamp: Date, storeID: String, bundleID: String, processID: String, contextName: String?, author: String?, transactionNumber: Int64
  public internal(set) var changes: [NSPersistentHistoryChange]?
  open var token: NSPersistentHistoryToken { NSPersistentHistoryToken([storeID: transactionNumber]) }
  init(_ row: [Column], _ store: String) {
    func text(_ i: Int) -> String? { if case .text(let t) = row[i] { t } else { nil } }
    if case .int(let n) = row[0] { transactionNumber = n } else { transactionNumber = 0 }
    if case .real(let t) = row[1] { timestamp = Date(timeIntervalSinceReferenceDate: t) } else { timestamp = .distantPast }
    author = text(2); contextName = text(3); bundleID = text(4) ?? ""; processID = text(5) ?? ""; storeID = store
  }
  /// For `mergeChanges(fromContextDidSave:)`
  open func objectIDNotification() -> Notification {
    func ids(_ type: NSPersistentHistoryChangeType) -> Set<NSManagedObjectID> { Set((changes ?? []).filter { $0.changeType == type }.map(\.changedObjectID)) }
    return Notification(name: .NSManagedObjectContextDidSaveObjectIDs, object: nil, userInfo: [NSInsertedObjectIDsKey: ids(.insert), NSUpdatedObjectIDsKey: ids(.update), NSDeletedObjectIDsKey: ids(.delete)])
  }
  public func copy(with zone: NSZone? = nil) -> Any { self }
  open /*override*/ func value(forKey key: String) -> Any? {
    switch key {
    case "timestamp": timestamp; case "storeID": storeID; case "bundleID": bundleID; case "processID": processID; case "contextName": contextName; case "author": author
    case "transactionNumber": NSNumber(value: transactionNumber); case "token": token; case "changes": changes; default: fatalError("A history transaction has no \(key)")
    }
  }
  /// The fields that a fetch request can ask for
  open class var entityDescription: NSEntityDescription? { described("Transaction", [("author", .stringAttributeType), ("bundleID", .stringAttributeType), ("contextName", .stringAttributeType), ("processID", .stringAttributeType), ("storeID", .stringAttributeType), ("timestamp", .dateAttributeType), ("transactionNumber", .integer64AttributeType), ("token", .integer64AttributeType)]) }
  open class func entityDescription(with context: NSManagedObjectContext) -> NSEntityDescription? { entityDescription }
  open class var fetchRequest: NSFetchRequest<any NSFetchRequestResult>? { let new = NSFetchRequest<any NSFetchRequestResult>(); new.entity = entityDescription; return new }
}
open class NSPersistentHistoryChange: NSObject, NSCopying, _KeyValueReadable, @unchecked Sendable {
  public let changeID: Int64, changedObjectID: NSManagedObjectID, changeType: NSPersistentHistoryChangeType, tombstone: [AnyHashable: Any]?, updatedProperties: Set<NSPropertyDescription>?
  public internal(set) weak var transaction: NSPersistentHistoryTransaction?
  var held: NSPersistentHistoryTransaction?   // when only the changes were asked for, somebody has to keep it
  init(_ change: Int64, _ id: NSManagedObjectID, _ type: NSPersistentHistoryChangeType, _ updated: Set<NSPropertyDescription>?, _ tombstone: [AnyHashable: Any]?) { changeID = change; changedObjectID = id; changeType = type; updatedProperties = updated; self.tombstone = tombstone }
  public func copy(with zone: NSZone? = nil) -> Any { self }
  open /*override*/ func value(forKey key: String) -> Any? {
    switch key {
    case "changeID": NSNumber(value: changeID); case "changedObjectID": changedObjectID; case "changeType": NSNumber(value: changeType.rawValue); case "changedEntity": changedObjectID.entity
    case "tombstone": tombstone; case "transaction": transaction; case "updatedProperties": updatedProperties; default: fatalError("A history change has no \(key)")
    }
  }
  open class var entityDescription: NSEntityDescription? { described("Change", [("changeID", .integer64AttributeType), ("changedObjectID", .integer64AttributeType), ("changedEntity", .integer64AttributeType), ("changeType", .integer16AttributeType)]) }
  open class func entityDescription(with context: NSManagedObjectContext) -> NSEntityDescription? { entityDescription }
  open class var fetchRequest: NSFetchRequest<any NSFetchRequestResult>? { let new = NSFetchRequest<any NSFetchRequestResult>(); new.entity = entityDescription; return new }
}
private func described(_ name: String, _ fields: [(String, NSAttributeType)]) -> NSEntityDescription {
  let entity = NSEntityDescription(); entity.name = name
  entity.properties = fields.map { let a = NSAttributeDescription(); a.name = $0.0; a.attributeType = $0.1; return a }; return entity
}

// MARK: In the store
/// What a save did to one row
struct HistoryEntry { var id: NSManagedObjectID, type: NSPersistentHistoryChangeType, names: [String] = [], left: [String: Any] = [:] }
extension NSPersistentStore {
  var keepsHistory: Bool { !isReadOnly && ((options?[NSPersistentHistoryTrackingKey] as? NSNumber)?.boolValue ?? (options?[NSPersistentHistoryTrackingKey] as? Bool) ?? false) }
  func prepareHistory() throws {
    try file.run("CREATE TABLE IF NOT EXISTS _transactions (id INTEGER PRIMARY KEY AUTOINCREMENT, time REAL, author TEXT, context TEXT, bundle TEXT, process TEXT)")
    try file.run("CREATE TABLE IF NOT EXISTS _changes (id INTEGER PRIMARY KEY AUTOINCREMENT, transaction_id INTEGER NOT NULL, entity TEXT, key INTEGER, type INTEGER, properties TEXT, tombstone BLOB)")
    try file.run("CREATE INDEX IF NOT EXISTS _changes_transaction ON _changes (transaction_id)")
  }
  private var hasHistory: Bool { (try? file.run("SELECT 1 FROM sqlite_master WHERE name = '_transactions'").isEmpty) == false }
  private func number(_ sql: String) -> Int64 { if case .int(let n)? = try? file.run(sql).first?.first { n } else { 0 } }
  /// The last transaction there was, also when it's deleted since
  var lastTransaction: Int64 { hasHistory ? number("SELECT seq FROM sqlite_sequence WHERE name = '_transactions'") : 0 }

  func record(_ entries: [HistoryEntry], _ context: NSManagedObjectContext) throws {
    guard keepsHistory, !entries.isEmpty else { return }
    func text(_ s: String?) -> Column { s.map { .text($0) } ?? .null }
    try file.run("INSERT INTO _transactions (time, author, context, bundle, process) VALUES (?, ?, ?, ?, ?)", [.real(Date().timeIntervalSinceReferenceDate), text(context.transactionAuthor), text(context.name), .text(Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName), .text(ProcessInfo.processInfo.processName)])
    let transaction = number("SELECT last_insert_rowid()")
    for entry in entries {
      guard let key = entry.id.key else { continue }
      let left: [String: Any] = entry.left.compactMapValues { if let id = $0 as? UUID { id.uuidString } else if let url = $0 as? URL { url.absoluteString } else { $0 } }.filter { PropertyListSerialization.propertyList($0.value, isValidFor: .binary) }
      try file.run("INSERT INTO _changes (transaction_id, entity, key, type, properties, tombstone) VALUES (?, ?, ?, ?, ?, ?)",
                   [.int(transaction), .text(entry.id.entity.name ?? ""), .int(key), .int(Int64(entry.type.rawValue)), entry.type == .update ? .text(entry.names.sorted().joined(separator: "\n")) : .null,
                    left.isEmpty ? .null : (try? PropertyListSerialization.data(fromPropertyList: left, format: .binary, options: 0)).map { .blob($0) } ?? .null])
    }
  }
  private func edge(_ request: NSPersistentHistoryChangeRequest, _ sign: String) -> (String, [Column])? {
    if let date = request.since { return (" WHERE time \(sign) ?", [.real(date.timeIntervalSinceReferenceDate)]) }
    if let (store, number) = request.number { return store == identifier ? (" WHERE id \(sign) ?", [.int(number)]) : nil }
    if let token = request.token { return token.last[identifier].map { (" WHERE id \(sign) ?", [.int($0)]) } ?? (request.deletes ? nil : ("", [])) }
    return ("", [])
  }
  func deleteHistory(_ request: NSPersistentHistoryChangeRequest) throws {
    guard hasHistory, let (condition, values) = edge(request, "<") else { return }
    try file.transaction {
      try file.run("DELETE FROM _changes WHERE transaction_id IN (SELECT id FROM _transactions\(condition))", values); try file.run("DELETE FROM _transactions\(condition)", values)
    }
  }
  func history(_ request: NSPersistentHistoryChangeRequest, _ model: NSManagedObjectModel) throws -> [NSPersistentHistoryTransaction] {
    guard hasHistory, let (condition, values) = edge(request, ">") else { return [] }
    // Somebody who hasn't read what is deleted by now would miss it.
    if let from = request.token?.last[identifier] {
      let first = number("SELECT IFNULL((SELECT MIN(id) FROM _transactions), \(lastTransaction + 1))")
      if first > from + 1 { throw failure(NSPersistentHistoryTokenExpiredError, "The history after this token is no longer complete.") }
    }
    let all = try file.run("SELECT id, time, author, context, bundle, process FROM _transactions\(condition) ORDER BY id", values).map { NSPersistentHistoryTransaction($0, identifier) }
    guard ![.transactionsOnly, .statusOnly].contains(request.resultType) || request.fetchRequest?.entityName == "Change" else { return all }
    var changes: [Int64: [NSPersistentHistoryChange]] = [:]
    for row in try file.run("SELECT transaction_id, id, entity, key, type, properties, tombstone FROM _changes WHERE transaction_id IN (SELECT id FROM _transactions\(condition)) ORDER BY id", values) {
      guard case .int(let transaction) = row[0], case .int(let id) = row[1], case .text(let name) = row[2], case .int(let key) = row[3], case .int(let kind) = row[4], let type = NSPersistentHistoryChangeType(rawValue: Int(kind)), let entity = model.find(name) else { continue }
      var updated: Set<NSPropertyDescription>?, left: [AnyHashable: Any]?
      if case .text(let names) = row[5] { updated = Set(names.split(separator: "\n").compactMap { entity.propertiesByName[String($0)] }) }
      if case .blob(let data) = row[6], let values = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] {
        left = Dictionary(uniqueKeysWithValues: values.map { name, value in
          let type = (entity.propertiesByName[name] as? NSAttributeDescription)?.attributeType
          return (AnyHashable(name), type == .UUIDAttributeType ? (value as? String).flatMap(UUID.init(uuidString:)) ?? value : type == .URIAttributeType ? (value as? String).flatMap { URL(string: $0) } ?? value : value)
        })
      }
      changes[transaction, default: []].append(NSPersistentHistoryChange(id, self.id(entity, key), type, updated, left))
    }
    for one in all { one.changes = changes[one.transactionNumber] ?? []; for change in one.changes! { change.transaction = one } }
    return all
  }
}
extension NSPersistentStoreCoordinator {
  open func currentPersistentHistoryToken(fromStores stores: [Any]?) -> NSPersistentHistoryToken? {
    let all = ((stores as? [NSPersistentStore]) ?? persistentStores).filter(\.keepsHistory)
    return all.isEmpty ? nil : NSPersistentHistoryToken(Dictionary(all.map { ($0.identifier, $0.lastTransaction) }) { $1 })
  }
  func history(_ request: NSPersistentHistoryChangeRequest) throws -> NSPersistentHistoryResult {
    let stores = request.affectedStores ?? persistentStores
    if request.deletes { for store in stores { try store.deleteHistory(request) }; return NSPersistentHistoryResult(true, .statusOnly) }
    var all = try stores.flatMap { try $0.history(request, managedObjectModel) }
    if stores.count > 1 { all.sort { $0.timestamp < $1.timestamp } }
    if let asked = request.fetchRequest {
      let ofChanges = asked.entityName == "Change"
      if let predicate = asked.predicate { if ofChanges { for one in all { one.changes = one.changes?.filter { predicate.evaluate(with: $0) } }; all.removeAll { $0.changes?.isEmpty != false } } else { all = all.filter { predicate.evaluate(with: $0) } } }
      if asked.sortDescriptors?.first?.ascending == false { all.reverse() }
      if asked.fetchLimit > 0 { all = Array(all.prefix(asked.fetchLimit)) }
    }
    let changes = all.flatMap { one in (one.changes ?? []).map { $0.held = request.resultType == .changesOnly ? one : nil; return $0 } }
    let result: Any = switch request.resultType {
    case .statusOnly: true
    case .count: all.count
    case .objectIDs: changes.map(\.changedObjectID)
    case .changesOnly: changes
    case .transactionsOnly, .transactionsAndChanges: all
    }
    return NSPersistentHistoryResult(result, request.resultType)
  }
}
