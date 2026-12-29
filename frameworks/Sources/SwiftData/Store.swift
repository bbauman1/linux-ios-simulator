import Foundation
@_implementationOnly import SQLite3

/// One SQLite file: a table for each model, a column for each property.
final class Store: @unchecked Sendable {
  let identifier: String, isInMemory: Bool, path: String
  private let lock = NSRecursiveLock()
  private var db: OpaquePointer?, statements: [String: OpaquePointer] = [:], depth = 0
  private struct Listener { weak var context: ModelContext? }
  private var listeners: [Listener] = []

  private struct Shared { weak var store: Store? }
  nonisolated(unsafe) private static var open: [String: Shared] = [:]
  private static let openLock = NSLock()
  /// Containers of one process that name the same file share it, and hear of each other's changes.
  static func at(_ url: URL?) throws -> Store {
    guard let url, url.path != "/dev/null" else { return try Store(":memory:") }
    try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    return try openLock.withLock {
      let path = url.standardizedFileURL.path
      if let store = open[path]?.store, FileManager.default.fileExists(atPath: path) { return store }
      let store = try Store(path); open[path] = Shared(store: store); return store
    }
  }
  private init(_ path: String) throws {
    self.path = path; isInMemory = path == ":memory:"
    guard sqlite3_open_v2(path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else { sqlite3_close(db); throw SwiftDataError.loadIssueModelContainer }
    sqlite3_busy_timeout(db, 5000)
    identifier = UUID().uuidString
    do { try run("PRAGMA journal_mode=WAL"); try run("CREATE TABLE IF NOT EXISTS \"_metadata\" (key TEXT PRIMARY KEY, value TEXT)") } catch { throw SwiftDataError.loadIssueModelContainer }
  }
  deinit { for statement in statements.values { sqlite3_finalize(statement) }; sqlite3_close(db) }

  static func quoted(_ name: String) -> String { "\"" + name.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }

  @discardableResult
  func run(_ sql: String, _ values: [Column] = []) throws -> [[Column]] {
    try lock.withLock {
      var statement = statements[sql]
      if statement == nil {
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { throw problem(sql) }
        statements[sql] = statement
      }
      defer { sqlite3_reset(statement); sqlite3_clear_bindings(statement) }
      let copy = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
      for (index, value) in values.enumerated() {
        let at = Int32(index + 1)
        switch value {
        case .null: sqlite3_bind_null(statement, at)
        case .int(let value): sqlite3_bind_int64(statement, at, value)
        case .real(let value): sqlite3_bind_double(statement, at, value)
        case .text(let value): var value = value; value.withUTF8 { bytes in _ = bytes.withMemoryRebound(to: CChar.self) { sqlite3_bind_text(statement, at, $0.baseAddress ?? UnsafePointer(bitPattern: 1), Int32($0.count), copy) } }
        case .blob(let value): _ = value.withUnsafeBytes { value.isEmpty ? sqlite3_bind_zeroblob(statement, at, 0) : sqlite3_bind_blob(statement, at, $0.baseAddress, Int32($0.count), copy) }
        }
      }
      var rows: [[Column]] = []; let count = sqlite3_column_count(statement)
      while true {
        switch sqlite3_step(statement) {
        case SQLITE_ROW:
          rows.append((0..<count).map { at in
            switch sqlite3_column_type(statement, at) {
            case SQLITE_INTEGER: .int(sqlite3_column_int64(statement, at))
            case SQLITE_FLOAT: .real(sqlite3_column_double(statement, at))
            case SQLITE_TEXT: .text(String(decoding: UnsafeRawBufferPointer(start: sqlite3_column_text(statement, at), count: Int(sqlite3_column_bytes(statement, at))), as: UTF8.self))
            case SQLITE_BLOB: .blob(sqlite3_column_blob(statement, at).map { Data(bytes: $0, count: Int(sqlite3_column_bytes(statement, at))) } ?? Data())
            default: .null
            }
          })
        case SQLITE_DONE: return rows
        default: throw problem(sql)
        }
      }
    }
  }
  private func problem(_ sql: String) -> NSError { NSError(domain: "NSSQLiteErrorDomain", code: Int(sqlite3_errcode(db)), userInfo: [NSLocalizedDescriptionKey: String(cString: sqlite3_errmsg(db)) + " in " + sql]) }

  func transaction<T>(_ work: () throws -> T) throws -> T {
    try lock.withLock {
      if depth == 0 { try run("BEGIN IMMEDIATE") }
      depth += 1; defer { depth -= 1 }
      do { let result = try work(); if depth == 1 { try run("COMMIT") }; return result } catch { if depth == 1 { _ = try? run("ROLLBACK") }; throw error }
    }
  }

  // MARK: Tables
  private var schemaColumns: [String: Set<String>] = [:]
  /// Makes the table fit the model: new properties become columns that hold the default value, and `originalName` renames.
  /// Columns that no property uses any more stay as they are.
  func prepare(_ entity: EntityInfo) throws {
    let table = Self.quoted(entity.name)
    try run("CREATE TABLE IF NOT EXISTS \(table) (\"_key\" INTEGER PRIMARY KEY)")
    var columns = Set(try run("SELECT name FROM pragma_table_info(?)", [.text(entity.name)]).compactMap { row -> String? in if case .text(let name) = row[0] { name } else { nil } })
    for property in entity.properties where property.isColumn && !columns.contains(property.name) {
      let name = Self.quoted(property.name)
      if let old = property.originalName, columns.contains(old), entity.byName[old] == nil { try run("ALTER TABLE \(table) RENAME COLUMN \(Self.quoted(old)) TO \(name)"); columns.remove(old) } else {
        try run("ALTER TABLE \(table) ADD COLUMN \(name)")
        if let value = property.defaultColumn, value != .null { try run("UPDATE \(table) SET \(name) = ?", [value]) }
      }
      columns.insert(property.name)
    }
    for property in entity.properties where property.target != nil && !property.isMany { try run("CREATE INDEX IF NOT EXISTS \(Self.quoted(entity.name + "." + property.name)) ON \(table) (\(Self.quoted(property.name)))") }
  }
  func metadata(_ key: String) -> String? { if case .text(let value)? = try? run("SELECT value FROM \"_metadata\" WHERE key = ?", [.text(key)]).first?.first { value } else { nil } }
  func setMetadata(_ key: String, _ value: String) throws { try run("INSERT OR REPLACE INTO \"_metadata\" VALUES (?, ?)", [.text(key), .text(value)]) }

  // MARK: Rows
  func rows(_ entity: EntityInfo, key: Int64? = nil) throws -> [(key: Int64, row: [String: Column])] {
    let names = entity.properties.filter(\.isColumn).map(\.name)
    let sql = "SELECT \((["_key"] + names).map(Self.quoted).joined(separator: ", ")) FROM \(Self.quoted(entity.name))" + (key == nil ? " ORDER BY \"_key\"" : " WHERE \"_key\" = ?")
    return try run(sql, key.map { [.int($0)] } ?? []).map { values in
      guard case .int(let key) = values[0] else { fatalError() }
      return (key, Dictionary(uniqueKeysWithValues: zip(names, values.dropFirst())))
    }
  }
  func write(_ entity: EntityInfo, _ key: Int64, _ row: [String: Column]) throws {
    let names = entity.properties.filter(\.isColumn).map(\.name)
    try run("INSERT OR REPLACE INTO \(Self.quoted(entity.name)) (\((["_key"] + names).map(Self.quoted).joined(separator: ", "))) VALUES (?\(String(repeating: ", ?", count: names.count)))", [.int(key)] + names.map { row[$0] ?? .null })
  }
  func remove(_ entity: String, _ key: Int64) throws { try run("DELETE FROM \(Self.quoted(entity)) WHERE \"_key\" = ?", [.int(key)]) }
  func keys(_ entity: String, where values: [(name: String, value: Column)]) throws -> [Int64] {
    let test = values.map { Self.quoted($0.name) + " IS ?" }.joined(separator: " AND ")
    return try run("SELECT \"_key\" FROM \(Self.quoted(entity)) WHERE \(test) ORDER BY \"_key\"", values.map(\.value)).compactMap { if case .int(let key) = $0[0] { key } else { nil } }
  }

  // MARK: Contexts
  func listen(_ context: ModelContext) { lock.withLock { listeners.removeAll { $0.context == nil }; listeners.append(Listener(context: context)) } }
  func announce(_ ids: Set<PersistentIdentifier>, from sender: ModelContext?) { for listener in lock.withLock({ listeners }) { if let context = listener.context, context !== sender { context.othersSaved(ids) } } }
}
