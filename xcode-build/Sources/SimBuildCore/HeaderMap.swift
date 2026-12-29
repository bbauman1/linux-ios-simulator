import Foundation

/// Writes clang header maps, which let `#import "Foo.h"` find a header anywhere in a target.
enum HeaderMap {
    static func data(_ entries: [String: String]) -> Data {
        var strings: [UInt8] = [0]
        var offsets: [String: UInt32] = [:]
        func offset(_ text: String) -> UInt32 {
            if let known = offsets[text] { return known }
            let position = UInt32(strings.count)
            strings += Array(text.utf8) + [0]
            offsets[text] = position
            return position
        }
        var bucketCount = 8
        while bucketCount * 3 < entries.count * 4 + 4 { bucketCount *= 2 }
        var buckets = [(UInt32, UInt32, UInt32)](repeating: (0, 0, 0), count: bucketCount)
        for key in entries.keys.sorted() {
            guard let path = entries[key] else { continue }
            let name = path.lastPathComponent
            let value = (offset(key), offset(String(path.dropLast(name.count))), offset(name))
            var index = hash(key) & (bucketCount - 1)
            while buckets[index].0 != 0 { index = (index + 1) & (bucketCount - 1) }
            buckets[index] = value
        }
        let headerSize = 24
        var data = Data()
        func append32(_ value: UInt32) { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }
        func append16(_ value: UInt16) { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }
        append32(0x686D_6170) // "hmap"
        append16(1)
        append16(0)
        append32(UInt32(headerSize + bucketCount * 12))
        append32(UInt32(entries.count))
        append32(UInt32(bucketCount))
        append32(UInt32(entries.values.map(\.utf8.count).max() ?? 0))
        for bucket in buckets { append32(bucket.0); append32(bucket.1); append32(bucket.2) }
        data.append(contentsOf: strings)
        return data
    }

    private static func hash(_ key: String) -> Int {
        var result: UInt32 = 0
        for byte in key.utf8 {
            let lower = (65...90).contains(byte) ? byte + 32 : byte
            result = result &+ UInt32(lower) &* 13
        }
        return Int(result)
    }
}
