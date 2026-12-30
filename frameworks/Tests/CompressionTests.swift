import Compression
import Foundation
import SQLite3
import zlib

@main struct Main {
    static func main() throws {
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
        // Swift's filters, in small pieces
        var small = Data(), ended = false
        let output = try OutputFilter(.compress, using: .zlib, bufferCapacity: 100) { if let piece = $0 { small.append(piece) } else { ended = true } }
        for start in stride(from: 0, to: text.count, by: 777) { try output.write(text[start..<min(start + 777, text.count)]) }
        try output.finalize(); check(ended && small.count < text.count / 20, "output filter: \(small.count) bytes")
        var at = 0, whole = Data()
        let input = try InputFilter<Data>(.decompress, using: .zlib) { let piece = small[at..<min(at + min($0, 10), small.count)]; at += piece.count; return piece.isEmpty ? nil : piece }
        while let piece = try input.readData(ofLength: 1000) { check(piece.count <= 1000, "piece"); whole.append(piece) }
        same(whole, Data(text), "input filter")
        do { let broken = try InputFilter<Data>(.decompress, using: .zlib) { _ in Data([0xff, 0xff, 0xff]) }; _ = try broken.readData(ofLength: 5); check(false, "no data at all") } catch { check(error is FilterError, "broken data") }
        do { _ = try OutputFilter(.compress, using: .lzfse) { _ in }; check(false, "LZFSE") } catch { check(error is FilterError, "LZFSE is not supported") }
        for (name, kind) in [("Brotli", COMPRESSION_BROTLI), ("LZMA", COMPRESSION_LZMA)] {
            let n = compression_encode_buffer(&packed, packed.count, text, text.count, nil, kind)
            check(n > 0 && n < text.count / 20, "\(name) compressed to \(n) bytes")
            back = [UInt8](repeating: 0, count: text.count)
            same(compression_decode_buffer(&back, back.count, packed, n, nil, kind), text.count, "\(name) decoded size"); check(back == text, "\(name) round trip")
            same(compression_decode_buffer(&back, 100, packed, n, nil, kind), 100, "\(name), a short buffer is filled")
            same(compression_decode_buffer(&back, back.count, packed, n / 2, nil, kind), 0, "\(name), truncated input")
        }
        same(compression_decode_buffer(&back, back.count, [0x0b, 0x02, 0x80, 0x68, 0x65, 0x6c, 0x6c, 0x6f, 0x03], 9, nil, COMPRESSION_BROTLI), 5, "Brotli from elsewhere"); same(Array(back[..<5]), Array("hello".utf8), "Brotli text")
        same(Algorithm(rawValue: COMPRESSION_LZFSE), .lzfse, "algorithm")
        var db: OpaquePointer?
        same(sqlite3_open(":memory:", &db), SQLITE_OK, "SQLite opens")
        same(sqlite3_exec(db, "create table t(a); insert into t values (1)", nil, nil, nil), SQLITE_OK, "SQLite runs")
        sqlite3_close(db)
        finish("Compression, zlib, SQLite3")
    }
}
