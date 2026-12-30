import Foundation
@_implementationOnly import zlib

// The map data that every source is turned into: tiles with areas, lines and points, whose kinds say how MapKit draws them.

/// In the order in which they are drawn. scripts/make-world.py knows some of the numbers.
public enum Kind: UInt8, Sendable {
  // Areas
  case land = 1, urban, commercial, industrial, farmland, grass, wood, park, ice, sand, school, hospital, airport, cemetery, pitch, plaza, water, building
  // Lines
  case river = 40, runway, taxiway, ferry, rail, path, service, minor, tertiary, secondary, primary, trunk, motorway, stateLine, countryLine
  // Points
  case country = 80, state, city, town, village, suburb, ocean, lake, place, peak, houseNumber
  /// The shape of a country, only to find out which one a place is in.
  case countryArea = 100
  public var isArea: Bool { rawValue < 40 || self == .countryArea }
  public var isLine: Bool { (40..<80).contains(rawValue) }
  public var isPoint: Bool { (80..<100).contains(rawValue) }
  /// Ways for cars, and for people.
  public var isRoad: Bool { (Self.path.rawValue...Self.motorway.rawValue).contains(rawValue) }
}
public struct Flags: OptionSet, Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let bridge = Self(rawValue: 1), tunnel = Self(rawValue: 2), ramp = Self(rawValue: 4)
  /// Cars go only in the direction of the line, or only against it.
  public static let oneWay = Self(rawValue: 8), against = Self(rawValue: 16)
}

public struct Feature: Sendable {
  public var kind: Kind
  /// Lower is more important.
  public var rank: UInt8 = 0, flags: Flags = []
  /// `extra` is the number of a road, the category of a place, "c" and "r" for the capital of a country or region.
  public var name = "", extra = ""
  /// Of a place: street and number, city, region, postal code, country, phone and web address, with a tab between them.
  public var contact = ""
  /// Of a building, in meters.
  public var height: UInt16 = 0
  /// Rings or lines. 0...1 is the width of the tile.
  public var parts: [[SIMD2<Float>]] = [] {
    didSet {
      low = SIMD2(repeating: .infinity); high = -low
      for part in parts { for p in part { low = pointwiseMin(low, p); high = pointwiseMax(high, p) } }
    }
  }
  /// The box around it.
  public private(set) var low = SIMD2<Float>(repeating: .infinity), high = SIMD2<Float>(repeating: -.infinity)
  public init(kind: Kind) { self.kind = kind }
}

public struct TileID: Hashable, Sendable {
  public var z: Int, x: Int, y: Int
  public init(z: Int, x: Int, y: Int) { self.z = z; self.x = x; self.y = y }
  public func ancestor(at zoom: Int) -> TileID { zoom >= z ? self : .init(z: zoom, x: x >> (z - zoom), y: y >> (z - zoom)) }
  /// The tile around a place of the world, whose sides are 1 long.
  public init(z: Int, at p: SIMD2<Double>) {
    let n = Double(1 << z), last = Double((1 << z) - 1)
    self.init(z: z, x: Int(min(max(p.x * n, 0), last)), y: Int(min(max(p.y * n, 0), last)))
  }
  public var origin: SIMD2<Double> { SIMD2(Double(x), Double(y)) * side }
  public var side: Double { 1 / Double(1 << z) }
}
public struct Tile: Sendable {
  public var id: TileID
  /// In the order of their kinds.
  public let features: [Feature]
  private let ranges: [Kind: Range<Int>]
  public init(id: TileID, features: [Feature]) {
    self.id = id
    var groups: [Kind: [Feature]] = [:], all: [Feature] = [], ranges: [Kind: Range<Int>] = [:]
    for f in features { groups[f.kind, default: []].append(f) }
    for (kind, group) in groups.sorted(by: { $0.key.rawValue < $1.key.rawValue }) { ranges[kind] = all.count..<all.count + group.count; all += group }
    self.features = all; self.ranges = ranges
  }
  public subscript(kind: Kind) -> ArraySlice<Feature> { ranges[kind].map { features[$0] } ?? [] }
  /// A point of the tile as a place of the world, whose sides are 1 long.
  public func world(_ p: SIMD2<Float>) -> SIMD2<Double> { id.origin + SIMD2<Double>(p) * id.side }
}

struct Corrupt: Error {}

// MARK: The format, which make-world.py writes too. Numbers are varints, as in protocol buffers.

struct Reader {
  let data: UnsafeRawBufferPointer
  var at = 0
  init(_ data: UnsafeRawBufferPointer) { self.data = data }
  var isAtEnd: Bool { at >= data.count }
  mutating func byte() throws -> UInt8 {
    guard at < data.count else { throw Corrupt() }
    defer { at += 1 }
    return data[at]
  }
  mutating func varint() throws -> UInt64 {
    var result: UInt64 = 0, shift: UInt64 = 0
    while true {
      let b = try byte()
      result |= UInt64(b & 127) << shift
      if b < 128 { return result }
      shift += 7
      if shift > 63 { throw Corrupt() }
    }
  }
  /// A number of things that each take at least a byte.
  mutating func count() throws -> Int {
    let n = try varint()
    guard n <= UInt64(data.count - at) else { throw Corrupt() }
    return Int(n)
  }
  mutating func signed() throws -> Int { let n = try varint(); return Int(Int64(bitPattern: (n >> 1) ^ (0 &- (n & 1)))) }
  mutating func bytes(_ n: Int) throws -> UnsafeRawBufferPointer {
    guard n >= 0, n <= data.count - at else { throw Corrupt() }
    defer { at += n }
    return UnsafeRawBufferPointer(rebasing: data[at..<at + n])
  }
  mutating func text() throws -> String { let n = try count(); return String(decoding: try bytes(n), as: UTF8.self) }
}
struct Writer {
  var data: [UInt8] = []
  mutating func varint(_ n: Int) { var n = UInt64(bitPattern: Int64(n)); while n > 127 { data.append(UInt8(n & 127 | 128)); n >>= 7 }; data.append(UInt8(n)) }
  mutating func signed(_ n: Int) { varint((n << 1) ^ (n >> 63)) }
  mutating func text(_ s: String) { let bytes = Array(s.utf8); varint(bytes.count); data += bytes }
}

extension Tile {
  init(id: TileID, compressed: UnsafeRawBufferPointer) throws {
    let raw = try inflated(compressed)
    self = try raw.withUnsafeBytes { try Tile(id: id, plain: $0) }
  }
  private init(id: TileID, plain: UnsafeRawBufferPointer) throws {
    var r = Reader(plain)
    guard try r.bytes(4).elementsEqual("TMT2".utf8) else { throw Corrupt() }
    let extent = Float(try r.varint()), texts = try (0..<r.count()).map { _ in try r.text() }
    let count = try r.count()
    var features: [Feature] = []; features.reserveCapacity(count)
    func text(_ i: UInt64) throws -> String { guard i < texts.count else { throw Corrupt() }; return texts[Int(i)] }
    for _ in 0..<count {
      let kind = Kind(rawValue: try r.byte()), rank = try r.byte(), flags = try r.byte()
      let name = try text(r.varint()), extra = try text(r.varint()), contact = try text(r.varint()), height = try r.varint()
      var x = 0, y = 0, parts: [[SIMD2<Float>]] = []
      for _ in 0..<(try r.count()) {
        let n = try r.count()
        var part: [SIMD2<Float>] = []; part.reserveCapacity(n)
        for _ in 0..<n { x &+= try r.signed(); y &+= try r.signed(); part.append(SIMD2(Float(x), Float(y)) / extent) }
        parts.append(part)
      }
      guard let kind else { continue }  // from a newer version
      var feature = Feature(kind: kind)
      feature.rank = rank; feature.flags = Flags(rawValue: flags); feature.name = name; feature.extra = extra; feature.contact = contact; feature.height = UInt16(clamping: height); feature.parts = parts
      features.append(feature)
    }
    self.init(id: id, features: features)
  }
  func encoded(extent: Int = 8192) -> Data {
    var texts = [""], indexes = ["": 0], body = Writer()
    func index(_ s: String) -> Int { if let i = indexes[s] { return i }; indexes[s] = texts.count; texts.append(s); return texts.count - 1 }
    for f in features {
      body.data += [f.kind.rawValue, f.rank, f.flags.rawValue]
      body.varint(index(f.name)); body.varint(index(f.extra)); body.varint(index(f.contact)); body.varint(Int(f.height)); body.varint(f.parts.count)
      var x = 0, y = 0
      for part in f.parts {
        body.varint(part.count)
        for p in part { let px = Int((p.x * Float(extent)).rounded()), py = Int((p.y * Float(extent)).rounded()); body.signed(px - x); body.signed(py - y); x = px; y = py }
      }
    }
    var head = Writer(); head.data = Array("TMT2".utf8)
    head.varint(extent); head.varint(texts.count); texts.forEach { head.text($0) }; head.varint(features.count)
    return deflated(head.data + body.data)
  }
}

// MARK: zlib

/// Undoes zlib's and gzip's compression. Stops at 256 MB, which no real tile comes near.
func inflated(_ source: UnsafeRawBufferPointer) throws -> [UInt8] {
  var stream = z_stream()
  guard inflateInit2_(&stream, 47, ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size)) == Z_OK else { throw Corrupt() }
  defer { inflateEnd(&stream) }
  stream.next_in = UnsafeMutablePointer(mutating: source.bindMemory(to: UInt8.self).baseAddress)
  stream.avail_in = UInt32(source.count)
  var result = [UInt8](repeating: 0, count: max(source.count * 5, 4096)), length = 0
  while true {
    let status = result.withUnsafeMutableBufferPointer { buffer -> Int32 in
      stream.next_out = buffer.baseAddress! + length; stream.avail_out = UInt32(buffer.count - length)
      let status = inflate(&stream, Z_NO_FLUSH)
      length = buffer.count - Int(stream.avail_out)
      return status
    }
    if status == Z_STREAM_END { break }
    guard status == Z_OK, stream.avail_out == 0 || stream.avail_in > 0, result.count < 1 << 28 else { throw Corrupt() }
    if stream.avail_out == 0 { result += [UInt8](repeating: 0, count: result.count) }
  }
  result.removeLast(result.count - length)
  return result
}
func deflated(_ source: [UInt8]) -> Data {
  var size = compressBound(UInt(source.count))
  var result = [UInt8](repeating: 0, count: Int(size))
  compress2(&result, &size, source, UInt(source.count), 6)
  return Data(result.prefix(Int(size)))
}
