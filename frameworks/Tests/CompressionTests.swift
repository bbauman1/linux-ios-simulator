import Compression
import Foundation
import SQLite3
import zlib

@main struct Main {
    static func main() {
        let text = [UInt8](String(repeating: "The quick brown fox. ", count: 5000).utf8)
        var packed = [UInt8](repeating: 0, count: text.count), back = packed
        let n = compression_encode_buffer(&packed, packed.count, text, text.count, nil, COMPRESSION_ZLIB)
        check(n > 0 && n < text.count / 20, "compressed to \(n) bytes")
        same(compression_decode_buffer(&back, back.count, packed, n, nil, COMPRESSION_ZLIB), text.count, "decoded size")
        check(back == text, "round trip")
        same(compression_encode_buffer(&back, 10, text, text.count, nil, COMPRESSION_ZLIB), 0, "a result that does not fit")
        same(compression_decode_buffer(&back, 100, packed, n, nil, COMPRESSION_ZLIB), 100, "a short buffer is filled")
        same(compression_decode_buffer(&back, back.count, packed, n / 2, nil, COMPRESSION_ZLIB), 0, "truncated input")
        same(compression_encode_buffer(&packed, packed.count, text, text.count, nil, COMPRESSION_LZFSE), 0, "LZFSE is not supported")
        same(crc32(0, Array("123456789".utf8), 9), 0xcbf43926, "zlib")
        var db: OpaquePointer?
        same(sqlite3_open(":memory:", &db), SQLITE_OK, "SQLite opens")
        same(sqlite3_exec(db, "create table t(a); insert into t values (1)", nil, nil, nil), SQLITE_OK, "SQLite runs")
        sqlite3_close(db)
        finish("Compression, zlib, SQLite3")
    }
}
