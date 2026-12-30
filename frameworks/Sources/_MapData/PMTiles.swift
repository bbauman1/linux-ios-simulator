import Foundation

/// One file with all tiles of a map, on a disk or on a server that hands out parts of files. https://docs.protomaps.com/pmtiles/
final class PMTiles: @unchecked Sendable {
  private struct Entry { var id: UInt64, run: UInt64, length: Int, offset: Int }
  private let read: (Range<Int>) throws -> Data
  private let leaves: Int, tiles: Int, root: [Entry], packsDirectories: Bool
  private let lock = NSLock()
  private var known: [Int: [Entry]] = [:]
  let minZoom: Int, maxZoom: Int, holdsVectors: Bool

  init(_ read: @escaping (Range<Int>) throws -> Data) throws {
    self.read = read
    let head = try read(0..<16384)  // the header and the first directory fit in it
    guard head.count >= 127, head.prefix(7).elementsEqual("PMTiles".utf8), head[head.startIndex + 7] == 3 else { throw Corrupt() }
    func number(_ i: Int) -> Int { head.withUnsafeBytes { Int(truncatingIfNeeded: UInt64(littleEndian: $0.loadUnaligned(fromByteOffset: 8 + 8 * i, as: UInt64.self))) } }
    func byte(_ i: Int) -> UInt8 { head[head.startIndex + i] }
    guard byte(97) == 1 || byte(97) == 2, byte(98) <= 2 else { throw Corrupt() }  // Brotli and Zstandard are allowed, but nobody seems to use them
    leaves = number(4); tiles = number(6); packsDirectories = byte(97) == 2
    holdsVectors = byte(99) <= 1; minZoom = Int(byte(100)); maxZoom = Int(byte(101))
    let start = number(0), length = number(1)
    guard start >= 127, length >= 0, start + length <= head.count else { throw Corrupt() }
    root = try Self.directory(head.subdata(in: head.startIndex + start..<head.startIndex + start + length), packed: packsDirectories)
  }
  private static func directory(_ data: Data, packed: Bool) throws -> [Entry] {
    let raw = packed ? try data.withUnsafeBytes(inflated) : [UInt8](data)
    return try raw.withUnsafeBytes { bytes in
      var r = Reader(bytes), id: UInt64 = 0
      let n = try r.count()
      var entries = try (0..<n).map { _ -> Entry in id &+= try r.varint(); return Entry(id: id, run: 0, length: 0, offset: 0) }
      for i in 0..<n { entries[i].run = try r.varint() }
      for i in 0..<n { entries[i].length = Int(truncatingIfNeeded: try r.varint()) }
      for i in 0..<n {
        let v = Int(truncatingIfNeeded: try r.varint())
        entries[i].offset = v == 0 && i > 0 ? entries[i - 1].offset &+ entries[i - 1].length : v &- 1
        guard entries[i].offset >= 0, (0..<1 << 28).contains(entries[i].length) else { throw Corrupt() }
      }
      return entries
    }
  }
  /// The number of a tile: all levels one after the other, each along a Hilbert curve.
  static func number(_ id: TileID) -> UInt64 {
    var x = id.x, y = id.y, d: UInt64 = 0, s = (1 << id.z) / 2
    let n = 1 << id.z
    while s > 0 {
      let rx = x & s > 0, ry = y & s > 0
      d += UInt64(s) * UInt64(s) * (ry ? (rx ? 2 : 1) : (rx ? 3 : 0))
      if !ry { if rx { x = n - 1 - x; y = n - 1 - y }; swap(&x, &y) }
      s /= 2
    }
    return ((1 << (2 * UInt64(id.z))) - 1) / 3 + d
  }
  func tile(_ id: TileID) throws -> Data? {
    let number = Self.number(id)
    var entries = root
    for _ in 0..<4 {
      // The last entry that starts at or before the number
      var low = 0, high = entries.count
      while low < high { let middle = (low + high) / 2; if entries[middle].id <= number { low = middle + 1 } else { high = middle } }
      guard low > 0 else { return nil }
      let entry = entries[low - 1]
      if entry.run > 0 { return number < entry.id + entry.run ? try read(tiles + entry.offset..<tiles + entry.offset + entry.length) : nil }
      if let known = lock.withLock({ known[entry.offset] }) { entries = known; continue }
      entries = try Self.directory(read(leaves + entry.offset..<leaves + entry.offset + entry.length), packed: packsDirectories)
      lock.withLock { known[entry.offset] = entries }
    }
    throw Corrupt()
  }
}
