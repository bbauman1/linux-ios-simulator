import Foundation

/// One SQLite file: a table for each model, a column for each property.
final class Store: SQLiteFile, @unchecked Sendable {
  /// The same each time the file is opened, because tokens and identifiers that apps keep name it.
  private(set) var identifier = UUID().uuidString
  var isInMemory: Bool { path == ":memory:" }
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
    do { try super.init(path); try run("CREATE TABLE IF NOT EXISTS \"_metadata\" (key TEXT PRIMARY KEY, value TEXT)") } catch { throw SwiftDataError.loadIssueModelContainer }
    if let kept = metadata("identifier") { identifier = kept } else { try? setMetadata("identifier", identifier) }
  }

  // MARK: Tables
  private var schemaColumns: [String: Set<String>] = [:]
  /// SQLite keeps these names, in any case, for the key of a row, and doesn't let a table have columns of that name.
  private static func column(_ name: String) -> String { ["rowid", "oid", "_rowid_"].contains(name.lowercased()) ? "." + name : name }
  /// Makes the table fit the model: new properties become columns that hold the default value, and `originalName` renames.
  /// Columns that no property uses any more stay as they are.
  func prepare(_ entity: EntityInfo) throws {
    let table = Self.quoted(entity.name)
    try run("CREATE TABLE IF NOT EXISTS \(table) (\"_key\" INTEGER PRIMARY KEY)")
    var columns = Set(try run("SELECT name FROM pragma_table_info(?)", [.text(entity.name)]).compactMap { row -> String? in if case .text(let name) = row[0] { name } else { nil } })
    for property in entity.properties where property.isColumn && !columns.contains(Self.column(property.name)) {
      let name = Self.quoted(Self.column(property.name))
      if let old = property.originalName, case let old = Self.column(old), columns.contains(old), entity.byName[old] == nil { try run("ALTER TABLE \(table) RENAME COLUMN \(Self.quoted(old)) TO \(name)"); columns.remove(old) } else {
        try run("ALTER TABLE \(table) ADD COLUMN \(name)")
        if let value = property.defaultColumn, value != .null { try run("UPDATE \(table) SET \(name) = ?", [value]) }
      }
      columns.insert(Self.column(property.name))
    }
    for property in entity.properties where property.target != nil && !property.isMany { try run("CREATE INDEX IF NOT EXISTS \(Self.quoted(entity.name + "." + property.name)) ON \(table) (\(Self.quoted(Self.column(property.name))))") }
  }
  func metadata(_ key: String) -> String? { if case .text(let value)? = try? run("SELECT value FROM \"_metadata\" WHERE key = ?", [.text(key)]).first?.first { value } else { nil } }
  func setMetadata(_ key: String, _ value: String) throws { try run("INSERT OR REPLACE INTO \"_metadata\" VALUES (?, ?)", [.text(key), .text(value)]) }

  // MARK: Rows
  func rows(_ entity: EntityInfo, key: Int64? = nil) throws -> [(key: Int64, row: [String: Column])] {
    let names = entity.properties.filter(\.isColumn).map(\.name)
    let sql = "SELECT \((["_key"] + names.map(Self.column)).map(Self.quoted).joined(separator: ", ")) FROM \(Self.quoted(entity.name))" + (key == nil ? " ORDER BY \"_key\"" : " WHERE \"_key\" = ?")
    return try run(sql, key.map { [.int($0)] } ?? []).map { values in
      guard case .int(let key) = values[0] else { fatalError() }
      return (key, Dictionary(uniqueKeysWithValues: zip(names, values.dropFirst())))
    }
  }
  func write(_ entity: EntityInfo, _ key: Int64, _ row: [String: Column]) throws {
    let names = entity.properties.filter(\.isColumn).map(\.name)
    try run("INSERT OR REPLACE INTO \(Self.quoted(entity.name)) (\((["_key"] + names.map(Self.column)).map(Self.quoted).joined(separator: ", "))) VALUES (?\(String(repeating: ", ?", count: names.count)))", [.int(key)] + names.map { row[$0] ?? .null })
  }
  func remove(_ entity: String, _ key: Int64) throws { try run("DELETE FROM \(Self.quoted(entity)) WHERE \"_key\" = ?", [.int(key)]) }
  func keys(_ entity: String, where values: [(name: String, value: Column)]) throws -> [Int64] {
    let test = values.map { Self.quoted(Self.column($0.name)) + " IS ?" }.joined(separator: " AND ")
    return try run("SELECT \"_key\" FROM \(Self.quoted(entity)) WHERE \(test) ORDER BY \"_key\"", values.map(\.value)).compactMap { if case .int(let key) = $0[0] { key } else { nil } }
  }

  // MARK: Contexts
  func listen(_ context: ModelContext) { lock.withLock { listeners.removeAll { $0.context == nil }; listeners.append(Listener(context: context)) } }
  func announce(_ ids: Set<PersistentIdentifier>, from sender: ModelContext?) { for listener in lock.withLock({ listeners }) { if let context = listener.context, context !== sender { context.othersSaved(ids) } } }
}
