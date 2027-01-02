import Foundation

// Records of a tag, a length and a value, which smart cards and passports speak. They need no card, so they work.

public typealias TKTLVTag = UInt64

open class TKTLVRecord: NSObject, @unchecked Sendable {
  public let tag: TKTLVTag, value: Data
  /// The whole record as bytes
  public let data: Data
  fileprivate init(_ tag: TKTLVTag, _ value: Data, _ data: Data) { self.tag = tag; self.value = value; self.data = data }
  /// The record that `data` starts with. Only the subclasses know how theirs are written.
  public init?(from data: Data) { return nil }
  open class func sequenceOfRecords(from data: Data) -> [TKTLVRecord]? { nil }

  /// Every record in `data`, or nil if something else is between them.
  fileprivate static func all(_ data: Data, _ one: (Data) -> TKTLVRecord?) -> [TKTLVRecord]? {
    var rest = data, found: [TKTLVRecord] = []
    while !rest.isEmpty {
      guard let record = one(rest) else { return nil }
      found.append(record); rest = rest.dropFirst(record.data.count)
    }
    return found
  }
  open override func isEqual(_ object: Any?) -> Bool { (object as? TKTLVRecord).map { type(of: $0) == type(of: self) && $0.data == data } ?? false }
  open override var hash: Int { data.hashValue }
}

/// The long form of ISO 7816-4: tags of several bytes, and lengths that say how many bytes they have.
open class TKBERTLVRecord: TKTLVRecord, @unchecked Sendable {
  public init(tag: TKTLVTag, value: Data) { super.init(tag, Data(value), Self.data(forTag: tag) + Self.length(value.count) + value) }
  public convenience init(tag: TKTLVTag, records: [TKTLVRecord]) { self.init(tag: tag, value: records.reduce(into: Data()) { $0 += $1.data }) }
  public override init?(from data: Data) {
    guard let (tag, value, all) = Self.read(data) else { return nil }
    super.init(tag, value, all)
  }
  open override class func sequenceOfRecords(from data: Data) -> [TKTLVRecord]? { all(data) { TKBERTLVRecord(from: $0) } }
  open class func data(forTag tag: TKTLVTag) -> Data { bytes(tag) }

  private static func bytes(_ number: UInt64) -> Data {
    let all = Data((0..<8).reversed().map { UInt8(truncatingIfNeeded: number >> (8 * UInt64($0))) }).drop { $0 == 0 }
    return all.isEmpty ? Data([0]) : Data(all)
  }
  private static func length(_ n: Int) -> Data {
    if n < 128 { return Data([UInt8(n)]) }
    let size = bytes(UInt64(n))
    return Data([0x80 | UInt8(size.count)]) + size
  }
  private static func read(_ data: Data) -> (TKTLVTag, Data, Data)? {
    var at = data.startIndex
    func next() -> UInt8? { guard at < data.endIndex else { return nil }; defer { at += 1 }; return data[at] }
    guard let first = next() else { return nil }
    var tag = TKTLVTag(first), size = 0
    if first & 0x1f == 0x1f {  // more bytes follow, each but the last with its highest bit set
      var more = true
      while more {
        guard tag >> 56 == 0, let byte = next() else { return nil }
        tag = tag << 8 | TKTLVTag(byte); more = byte & 0x80 != 0
      }
    }
    guard let short = next() else { return nil }
    if short < 0x80 { size = Int(short) } else {
      guard short > 0x80, short <= 0x84 else { return nil }  // 0x80 alone is a length that the value itself has to end
      for _ in 0..<(short & 0x7f) { guard let byte = next() else { return nil }; size = size << 8 | Int(byte) }
    }
    guard data.endIndex - at >= size else { return nil }
    return (tag, Data(data[at..<at + size]), Data(data[data.startIndex..<at + size]))
  }
}

/// One byte for the tag, and one or three for the length
open class TKSimpleTLVRecord: TKTLVRecord, @unchecked Sendable {
  public init(tag: UInt8, value: Data) {
    let n = value.count
    super.init(TKTLVTag(tag), Data(value), Data(n < 255 ? [tag, UInt8(n)] : [tag, 255, UInt8(truncatingIfNeeded: n >> 8), UInt8(truncatingIfNeeded: n)]) + value)
  }
  public override init?(from data: Data) {
    let b = [UInt8](data.prefix(4))
    guard b.count >= 2, b[1] < 255 || b.count == 4 else { return nil }
    let head = b[1] < 255 ? 2 : 4, size = b[1] < 255 ? Int(b[1]) : Int(b[2]) << 8 | Int(b[3])
    guard data.count >= head + size else { return nil }
    super.init(TKTLVTag(b[0]), Data(data.dropFirst(head).prefix(size)), Data(data.prefix(head + size)))
  }
  open override class func sequenceOfRecords(from data: Data) -> [TKTLVRecord]? { all(data) { TKSimpleTLVRecord(from: $0) } }
}

/// Tag and length share one byte, as in the historical bytes of a card.
open class TKCompactTLVRecord: TKTLVRecord, @unchecked Sendable {
  public init(tag: UInt8, value: Data) { super.init(TKTLVTag(tag & 15), Data(value.prefix(15)), Data([tag << 4 | UInt8(min(value.count, 15))]) + value.prefix(15)) }
  public override init?(from data: Data) {
    guard let first = data.first, data.count > Int(first & 15) else { return nil }
    super.init(TKTLVTag(first >> 4), Data(data.dropFirst().prefix(Int(first & 15))), Data(data.prefix(1 + Int(first & 15))))
  }
  open override class func sequenceOfRecords(from data: Data) -> [TKTLVRecord]? { all(data) { TKCompactTLVRecord(from: $0) } }
}
