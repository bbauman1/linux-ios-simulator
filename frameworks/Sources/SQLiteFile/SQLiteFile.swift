import Foundation
@_implementationOnly import SQLite3

// Compiled into both SwiftData and CoreData.
enum Column: Equatable { case null, int(Int64), real(Double), text(String), blob(Data) }

/// A file of SQLite, or a database in memory for the path ":memory:".
class SQLiteFile: @unchecked Sendable {
  let path: String, lock = NSRecursiveLock()
  private var db: OpaquePointer?, statements: [String: OpaquePointer] = [:], depth = 0
  init(_ path: String, readOnly: Bool = false) throws {
    self.path = path
    // SQLite reads on after damage to the file's first page while the log beside it still holds that page. Core Data doesn't.
    if let start = FileHandle(forReadingAtPath: path)?.readData(ofLength: 16), !start.isEmpty, start != Data("SQLite format 3\0".utf8) {
      throw NSError(domain: "NSSQLiteErrorDomain", code: Int(SQLITE_NOTADB), userInfo: [NSLocalizedDescriptionKey: "file is not a database", NSFilePathErrorKey: path])
    }
    let flags = readOnly ? SQLITE_OPEN_READONLY : SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE
    guard sqlite3_open_v2(path, &db, flags | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else { let error = problem(path); sqlite3_close(db); db = nil; throw error }
    sqlite3_busy_timeout(db, 5000)
    if !readOnly { try run("PRAGMA journal_mode=WAL") }
  }
  deinit { for statement in statements.values { sqlite3_finalize(statement) }; sqlite3_close(db) }

  static func quoted(_ name: String) -> String { "\"" + name.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }

  var lastRow: Int64 { sqlite3_last_insert_rowid(db) }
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
}
