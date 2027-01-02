import Foundation
import SQLite3

// What Apple's SQLite has and Ubuntu's was built without. GRDB uses snapshots to watch a database.
@main struct SQLiteTests {
  static func main() {
    let path = NSTemporaryDirectory() + "snapshots-\(UUID().uuidString).sqlite"
    func open() -> OpaquePointer? { var db: OpaquePointer?; sqlite3_open(path, &db); return db }
    func number(_ db: OpaquePointer?, _ query: String) -> Int32 {
      var statement: OpaquePointer?; defer { sqlite3_finalize(statement) }
      return sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK && sqlite3_step(statement) == SQLITE_ROW ? sqlite3_column_int(statement, 0) : -1
    }
    let writer = open(), reader = open(), later = open()
    sqlite3_exec(writer, "PRAGMA journal_mode = WAL; CREATE TABLE note (id INTEGER); INSERT INTO note VALUES (1)", nil, nil, nil)
    sqlite3_exec(reader, "BEGIN", nil, nil, nil)
    var before: UnsafeMutablePointer<sqlite3_snapshot>?, after: UnsafeMutablePointer<sqlite3_snapshot>?
    check(number(reader, "SELECT COUNT(*) FROM note") == 1, "a reader sees one row")
    check(sqlite3_snapshot_get(reader, "main", &before) == SQLITE_OK && before != nil, "a snapshot is taken")
    sqlite3_exec(writer, "INSERT INTO note VALUES (2); BEGIN; SELECT * FROM note", nil, nil, nil)
    check(sqlite3_snapshot_get(writer, "main", &after) == SQLITE_OK && sqlite3_snapshot_cmp(before!, after!) < 0, "another one is later")
    _ = number(later, "SELECT COUNT(*) FROM note"); sqlite3_exec(later, "BEGIN", nil, nil, nil)
    check(sqlite3_snapshot_open(later, "main", before!) == SQLITE_OK && number(later, "SELECT COUNT(*) FROM note") == 1, "a third connection opens the first one")
    sqlite3_snapshot_free(before!); sqlite3_snapshot_free(after!)
    for option in ["ENABLE_PREUPDATE_HOOK", "ENABLE_FTS5", "ENABLE_COLUMN_METADATA"] { check(sqlite3_compileoption_used(option) == 1, option) }
    check(number(writer, "SELECT length(uuid()) = 36 AND uuid() <> uuid() AND uuid() LIKE '________-____-4___-____-____________'") == 1, "uuid() makes a new one each time")
    check(number(writer, "SELECT uuid_str('{A0EEBC99-9C0B4EF8BB6D-6BB9BD380A11}') = 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11' AND uuid_str(uuid_blob('a0eebc999c0b4ef8bb6d6bb9bd380a11')) = 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11'") == 1, "UUIDs as text and as bytes")
    check(number(writer, "SELECT uuid_str('a0eebc99') IS NULL AND uuid_blob(x'00') IS NULL AND uuid_str(1) IS NULL AND uuid_str('{a0eebc999c0b4ef8bb6d6bb9bd380a11') IS NULL") == 1, "what is no UUID")
    for db in [writer, reader, later] { sqlite3_close_v2(db) }
    for end in ["", "-wal", "-shm"] { try? FileManager.default.removeItem(atPath: path + end) }
    finish("SQLiteTests")
  }
}
