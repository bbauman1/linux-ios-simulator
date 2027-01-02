import Foundation

// Files of Universal Scene Description, from the format's public description: .usdc (packed), .usda (text, see USDText.swift) and .usdz
// (an archive that isn't compressed). One file is a layer: a tree of things with fields. USDStage.swift puts layers together.

struct USDError: LocalizedError { let text: String; init(_ text: String) { self.text = text }; var errorDescription: String? { text } }

/// Another file, or another place in this one, that a thing takes its contents from
struct USDReference { var asset = "", path = "", offset = 0.0, scale = 1.0 }

public indirect enum _USDValue {
  case number(Double), word(String), asset(String), words([String]), assets([String]), paths([String]), ints([Int32])
  /// Numbers in a row, and how many belong together: 3 for points, 4 for turns (x, y, z, w), 16 for matrices
  case floats([Float], Int)
  case dictionary([String: _USDValue]), references([USDReferenceBox])
  /// Values for points in time. They are read when they are asked for.
  case samples([Double], [() -> _USDValue?])
  /// Nothing here, although a weaker layer may say something
  case blocked

  public var number: Double? { switch self { case .number(let n): n; case .ints(let i) where i.count == 1: Double(i[0]); case .floats(let f, 1) where f.count == 1: Double(f[0]); default: nil } }
  public var word: String? { switch self { case .word(let w), .asset(let w): w; case .words(let w) where w.count == 1: w[0]; case .assets(let w) where w.count == 1: w[0]; default: nil } }
  public var words: [String] { switch self { case .words(let w), .paths(let w), .assets(let w): w; case .word(let w), .asset(let w): [w]; default: [] } }
  public var floats: [Float] { switch self { case .floats(let f, _): f; case .number(let n): [Float(n)]; case .ints(let i): i.map(Float.init); default: [] } }
  public var ints: [Int32] { switch self { case .ints(let i): i; case .number(let n): Int32(exactly: n).map { [$0] } ?? []; case .floats(let f, _): f.map { Int32(max(-2e9, min(2e9, $0.isNaN ? 0 : $0))) }; default: [] } }
}
/// Hides the type of references from the public enumeration
public struct USDReferenceBox { let to: USDReference }

/// One thing in a layer: a prim or a property, with its fields
final class USDSpec {
  let name: String
  var fields: [String: () -> _USDValue?] = [:], properties: [(name: String, spec: USDSpec)] = [], children: [USDSpec] = [], variants: [String: [String: USDSpec]] = [:]
  init(_ name: String) { self.name = name }
  subscript(_ field: String) -> _USDValue? { fields[field]?() }
  func at(_ path: String) -> USDSpec? { var now: USDSpec? = self; for part in path.split(separator: "/") { now = now?.children.first { $0.name == part } }; return now }
  /// Puts the children in the order that the file asks for
  func order(_ names: [String]) { let place = Dictionary(names.enumerated().map { ($1, $0) }, uniquingKeysWith: { a, _ in a }); children = children.enumerated().sorted { (place[$0.1.name] ?? Int.max, $0.0) < (place[$1.1.name] ?? Int.max, $1.0) }.map(\.1) }
}

/// Where the files of a model are: a folder, or the inside of a .usdz
final class USDPlace {
  let url: URL, archive: Data?, entries: [String: Range<Int>], first: String?
  init(folder: URL) { (url, archive, entries, first) = (folder, nil, [:], nil) }
  init(archive d: Data, url: URL) throws {
    var all: [String: Range<Int>] = [:], first: String?
    try d.withUnsafeBytes { b in
      func n(_ at: Int, _ size: Int) throws -> Int { guard at >= 0, at + size <= b.count else { throw USDError("The archive ends too early.") }; return (0..<size).reduce(0) { $0 | Int(b[at + $1]) << (8 * $1) } }
      // The list of files is at the end, after a mark that stands before a comment of any length.
      var end = b.count - 22; while end >= max(0, b.count - 65_557), try n(end, 4) != 0x0605_4b50 { end -= 1 }
      guard end >= 0, try n(end, 4) == 0x0605_4b50 else { throw USDError("The file isn't a USDZ archive.") }
      var at = try n(end + 16, 4)
      for _ in 0..<(try n(end + 10, 2)) {
        guard try n(at, 4) == 0x0201_4b50 else { throw USDError("The archive's list of files is damaged.") }
        let size = try n(at + 20, 4), nameSize = try n(at + 28, 2), local = try n(at + 42, 4); guard at + 46 + nameSize <= b.count else { throw USDError("The archive ends too early.") }
        let name = String(decoding: b[(at + 46)..<(at + 46 + nameSize)], as: UTF8.self), start = local + 30 + (try n(local + 26, 2)) + (try n(local + 28, 2))
        if try n(at + 10, 2) == 0, start + size <= b.count, !name.hasSuffix("/") { all[name] = start..<start + size; if first == nil { first = name } }
        at += 46 + nameSize + (try n(at + 30, 2)) + (try n(at + 32, 2))
      }
    }
    (self.url, archive, entries, self.first) = (url, d, all, first)
  }
  /// `base` is the folder inside the archive, or of the disk, that the file with this name is in.
  func find(_ asset: String, from file: String) -> String? {
    let folder = (file as NSString).deletingLastPathComponent
    func clean(_ p: String) -> String { var out: [Substring] = []; for part in p.split(separator: "/") where part != "." { if part == "..", !out.isEmpty, out.last != ".." { out.removeLast() } else { out.append(part) } }; return (p.hasPrefix("/") ? "/" : "") + out.joined(separator: "/") }
    if archive != nil {
      for p in [clean(folder + "/" + asset), clean(asset)].map({ $0.hasPrefix("/") ? String($0.dropFirst()) : $0 }) where entries[p] != nil { return p }
      return entries.keys.sorted().first { $0.hasSuffix("/" + clean(asset)) || ($0 as NSString).lastPathComponent == (asset as NSString).lastPathComponent }
    }
    let path = asset.hasPrefix("/") ? asset : asset.hasPrefix("file://") ? URL(string: asset)?.path ?? asset : clean((folder.hasPrefix("/") ? folder : url.path + "/" + folder) + "/" + asset)
    if FileManager.default.fileExists(atPath: path) { return path }
    let near = url.appendingPathComponent((asset as NSString).lastPathComponent).path; return FileManager.default.fileExists(atPath: near) ? near : nil
  }
  func data(_ name: String) throws -> Data {
    guard let archive else { return try Data(contentsOf: URL(fileURLWithPath: name.hasPrefix("/") ? name : url.path + "/" + name)) }
    guard let r = entries[name] else { throw USDError("The archive has no \(name).") }; return archive.subdata(in: archive.startIndex + r.lowerBound..<archive.startIndex + r.upperBound)
  }
  /// As Model I/O names a file inside an archive: `toy.usdz[0/wood.png]`
  func address(_ name: String) -> URL { archive == nil ? URL(fileURLWithPath: name.hasPrefix("/") ? name : url.path + "/" + name) : URL(fileURLWithPath: url.path + "[" + name + "]") }
  /// A file on disk, or one inside an archive
  static func data(at url: URL) -> Data? {
    let p = url.path; guard p.hasSuffix("]"), let open = p.range(of: ".usdz[", options: .caseInsensitive) else { return try? Data(contentsOf: url) }
    let file = URL(fileURLWithPath: String(p[..<open.upperBound].dropLast())), name = String(p[open.upperBound...].dropLast())
    return (try? Data(contentsOf: file, options: .mappedIfSafe)).flatMap { try? USDPlace(archive: $0, url: file) }.flatMap { try? $0.data(name) }
  }
}

func usdLayer(_ data: Data) throws -> USDSpec {
  if data.starts(with: Array("PXR-USDC".utf8)) { return try USDCrate(data).root }
  if data.starts(with: Array("#usda".utf8)) { return try USDText(data).read() }
  throw USDError("The file isn't a USD model.")
}

// MARK: Packed files

private final class USDCrate {
  let root = USDSpec("")
  private let data: Data, version: Int
  private var tokens: [String] = [], strings: [Int] = [], paths: [String] = [], fields: [(name: Int, rep: UInt64)] = [], sets: [UInt32] = []

  private func load<T: FixedWidthInteger>(_ at: Int, _: T.Type = T.self) throws -> T {
    guard at >= 0, at <= data.count - MemoryLayout<T>.size else { throw USDError("The USD file ends too early.") }
    return data.withUnsafeBytes { T(littleEndian: $0.loadUnaligned(fromByteOffset: at, as: T.self)) }
  }
  private func size(_ at: inout Int) throws -> Int { let n: UInt64 = try load(at); at += 8; guard n < 1 << 40 else { throw USDError("The USD file is damaged.") }; return Int(n) }
  private func piece(_ at: Int, _ count: Int) throws -> [UInt8] { guard at >= 0, count >= 0, at <= data.count - count else { throw USDError("The USD file ends too early.") }; return data.withUnsafeBytes { [UInt8]($0[at..<at + count]) } }

  init(_ d: Data) throws {
    data = d.startIndex == 0 ? d : Data(d); version = d.count > 11 ? Int(data[8]) << 16 | Int(data[9]) << 8 | Int(data[10]) : 0
    guard version >= 0x0004_00 else { throw USDError("The USD file is of an early version that can't be read.") }
    var at = Int(try load(16, Int64.self)), sections: [String: Int] = [:]
    for _ in 0..<min(try size(&at), 64) { let name = try piece(at, 16).prefix { $0 != 0 }; sections[String(decoding: name, as: UTF8.self)] = Int(try load(at + 16, Int64.self)); at += 32 }
    func section(_ n: String) throws -> Int { guard let s = sections[n] else { throw USDError("The USD file has no part named \(n).") }; return s }

    at = try section("TOKENS"); let count = try size(&at), full = try size(&at), packed = try size(&at)
    let words = try unpack(try piece(at, packed), full)
    tokens = words.split(separator: 0, omittingEmptySubsequences: false).prefix(count).map { String(decoding: $0, as: UTF8.self) }
    at = try section("STRINGS"); let many = try size(&at); guard many <= data.count / 4 else { throw USDError("The USD file is damaged.") }; strings = try (0..<many).map { Int(try load(at + 4 * $0, UInt32.self)) }

    at = try section("FIELDS"); let n = try size(&at), names = try ints(&at, n), repSize = try size(&at), reps = try unpack(try piece(at, repSize), n * 8)
    fields = reps.withUnsafeBytes { r in names.enumerated().map { (Int($1), r.loadUnaligned(fromByteOffset: 8 * $0, as: UInt64.self)) } }
    at = try section("FIELDSETS"); sets = try ints(&at, try size(&at)).map { UInt32(bitPattern: $0) }
    at = try section("PATHS"); let places = try size(&at), coded = try size(&at); guard places < 1 << 26 else { throw USDError("The USD file is damaged.") }
    let index = try ints(&at, coded), elements = try ints(&at, coded), jumps = try ints(&at, coded)
    let specs = try tree(places, index, elements, jumps)
    at = try section("SPECS"); let s = try size(&at), where_ = try ints(&at, s), which = try ints(&at, s), _ = try ints(&at, s)
    for i in 0..<s {
      guard specs.indices.contains(Int(where_[i])), let spec = specs[Int(where_[i])] else { continue }
      var k = Int(which[i]); while k >= 0, k < sets.count, sets[k] != .max { let f = Int(sets[k]); if f < fields.count, let name = token(fields[f].name) { let rep = fields[f].rep; spec.fields[name] = { [self] in try? value(rep) } }; k += 1 }
    }
    for spec in specs { if let spec, spec.fields["primChildren"] != nil, spec.children.count > 1 { spec.order(spec["primChildren"]?.words ?? []) } }
  }
  private func token(_ i: Int) -> String? { tokens.indices.contains(i) ? tokens[i] : nil }

  /// The places of a file are stored as a walk through their tree. Children come right after their parent, and a jump leads to the next sibling.
  private func tree(_ count: Int, _ index: [Int32], _ elements: [Int32], _ jumps: [Int32]) throws -> [USDSpec?] {
    var out = [USDSpec?](repeating: nil, count: count); paths = Array(repeating: "", count: count)
    var left: [(at: Int, parent: Int)] = [(0, -1)], steps = 0
    while let (start, up) = left.popLast() {
      var at = start, parent = up
      while true {
        steps += 1; guard at < index.count, steps <= index.count, index[at] >= 0, Int(index[at]) < count else { throw USDError("The USD file's list of names is damaged.") }
        let me = Int(index[at]), jump = jumps[at]
        if parent < 0 { paths[me] = "/"; out[me] = root }
        else {
          let property = elements[at] < 0, name = token(Int(elements[at].magnitude)) ?? "", above = paths[parent]
          paths[me] = above + (property ? "." : above.hasSuffix("/") || above.hasSuffix("}") || name.hasPrefix("{") || name.hasPrefix("[") ? "" : "/") + name
          if let owner = out[parent], !name.hasPrefix("[") {
            let spec = USDSpec(name); out[me] = spec
            if property { owner.properties.append((name, spec)) }
            else if name.hasPrefix("{"), let eq = name.firstIndex(of: "=") { let set = String(name[name.index(after: name.startIndex)..<eq]), pick = String(name[name.index(after: eq)...].dropLast()); owner.variants[set, default: [:]][pick] = spec }
            else { owner.children.append(spec) }
          }
        }
        if jump > 0 { left.append((at + Int(jump), parent)) }
        if jump > 0 || jump == -1 { parent = me } else if jump != 0 { break }
        at += 1
      }
    }
    return out
  }

  // MARK: Numbers in few bytes

  /// Whole numbers as differences from the one before, in one, two or four bytes each. Two bits say which, or that it is the most common difference.
  private func ints(_ at: inout Int, _ count: Int) throws -> [Int32] {
    let packed = try size(&at); if count == 0 { at += packed; return [] }; guard count <= packed * 1100 + 64 else { throw USDError("The USD file is damaged.") }
    let b = try unpack(try piece(at, packed), 4 + (count * 2 + 7) / 8 + count * 4); at += packed
    return try b.withUnsafeBytes { b in
      var next = 4 + (count * 2 + 7) / 8, last: Int32 = 0; guard b.count >= next else { throw USDError("The USD file is damaged.") }; let common = b.loadUnaligned(as: Int32.self)
      return try (0..<count).map { i in
        let code = b[4 + i / 4] >> UInt8(i % 4 * 2) & 3, size = [0, 1, 2, 4][Int(code)]; guard next + size <= b.count else { throw USDError("The USD file is damaged.") }
        switch code { case 0: last &+= common; case 1: last &+= Int32(b.load(fromByteOffset: next, as: Int8.self)); case 2: last &+= Int32(b.loadUnaligned(fromByteOffset: next, as: Int16.self)); default: last &+= b.loadUnaligned(fromByteOffset: next, as: Int32.self) }
        next += size; return last
      }
    }
  }
  private func longs(_ at: inout Int, _ count: Int) throws -> [Int32] {
    let packed = try size(&at); guard count <= packed * 1100 + 64 else { throw USDError("The USD file is damaged.") }
    let b = try unpack(try piece(at, packed), 8 + (count * 2 + 7) / 8 + count * 8); at += packed
    return try b.withUnsafeBytes { b in
      var next = 8 + (count * 2 + 7) / 8, last: Int64 = 0; guard b.count >= next else { throw USDError("The USD file is damaged.") }; let common = b.loadUnaligned(as: Int64.self)
      return try (0..<count).map { i in
        let code = b[8 + i / 4] >> UInt8(i % 4 * 2) & 3, size = [0, 2, 4, 8][Int(code)]; guard next + size <= b.count else { throw USDError("The USD file is damaged.") }
        switch code { case 0: last &+= common; case 1: last &+= Int64(b.loadUnaligned(fromByteOffset: next, as: Int16.self)); case 2: last &+= Int64(b.loadUnaligned(fromByteOffset: next, as: Int32.self)); default: last &+= b.loadUnaligned(fromByteOffset: next, as: Int64.self) }
        next += size; return Int32(truncatingIfNeeded: last)
      }
    }
  }
  /// LZ4, in one piece or in several
  private func unpack(_ b: [UInt8], _ limit: Int) throws -> [UInt8] {
    guard let pieces = b.first else { return [] }; var out: [UInt8] = []; out.reserveCapacity(min(limit, b.count * 255))
    func one(_ from: Int, _ to: Int) throws {
      let start = out.count; var at = from
      func long(_ n: Int) throws -> Int { var n = n; if n == 15 { while true { guard at < to else { throw USDError("The USD file is damaged.") }; let c = b[at]; at += 1; n += Int(c); if c != 255 { break } } }; return n }
      while at < to {
        let mark = b[at]; at += 1; let plain = try long(Int(mark >> 4)); guard at + plain <= to, out.count + plain <= limit else { throw USDError("The USD file is damaged.") }
        out += b[at..<at + plain]; at += plain; if at >= to { break }
        guard at + 2 <= to else { throw USDError("The USD file is damaged.") }; let back = Int(b[at]) | Int(b[at + 1]) << 8; at += 2; let n = try long(Int(mark & 15)) + 4
        guard back > 0, back <= out.count - start, out.count + n <= limit else { throw USDError("The USD file is damaged.") }
        let p = out.count - back; if back >= n { out += out[p..<p + n] } else { for i in 0..<n { out.append(out[p + i]) } }
      }
    }
    if pieces == 0 { try one(1, b.count) } else {
      var at = 1; for _ in 0..<pieces { guard at + 4 <= b.count else { throw USDError("The USD file is damaged.") }; let n = (0..<4).reduce(0) { $0 | Int(b[at + $1]) << (8 * $1) }; at += 4; guard n <= b.count - at else { throw USDError("The USD file is damaged.") }; try one(at, at + n); at += n }
    }
    return out
  }

  // MARK: Values

  /// How a kind of numbers is stored: what each is, and how many belong together
  private enum Kind { case half, float, double, int, wide, byte }
  private static func shape(_ type: Int) -> (Kind, Int)? {
    switch type {
    case 1, 2: (.byte, 1); case 3, 4: (.int, 1); case 5, 6: (.wide, 1); case 7: (.half, 1); case 8: (.float, 1); case 9, 56: (.double, 1)
    case 13: (.double, 4); case 14: (.double, 9); case 15: (.double, 16); case 16: (.double, 4); case 17: (.float, 4); case 18: (.half, 4)
    case 19: (.double, 2); case 20: (.float, 2); case 21: (.half, 2); case 22: (.int, 2); case 23: (.double, 3); case 24: (.float, 3); case 25: (.half, 3); case 26: (.int, 3)
    case 27: (.double, 4); case 28: (.float, 4); case 29: (.half, 4); case 30: (.int, 4)
    default: nil
    }
  }
  private static func half(_ h: UInt16) -> Float {
    let e = Int(h >> 10 & 31), m = Float(h & 1023) / 1024, v = e == 0 ? m * 0x1p-14 : e == 31 ? (m == 0 ? .infinity : .nan) : Float(sign: .plus, exponent: e - 15, significand: 1 + m); return h >> 15 == 0 ? v : -v
  }
  private func floats(_ at: Int, _ count: Int, _ kind: Kind) throws -> [Float] {
    let size = switch kind { case .byte: 1; case .half: 2; case .float, .int: 4; case .double, .wide: 8 }
    guard at >= 0, count >= 0, count <= data.count, at <= data.count - count * size else { throw USDError("The USD file ends too early.") }
    return data.withUnsafeBytes { b in
      if kind == .float { return [Float](unsafeUninitializedCapacity: count) { p, n in if count > 0 { UnsafeMutableRawBufferPointer(p).copyMemory(from: UnsafeRawBufferPointer(rebasing: b[at..<at + 4 * count])) }; n = count } }
      return (0..<count).map { i in
        let o = at + i * size
        switch kind { case .byte: return Float(b[o]); case .half: return Self.half(b.loadUnaligned(fromByteOffset: o, as: UInt16.self)); case .int: return Float(b.loadUnaligned(fromByteOffset: o, as: Int32.self)); case .wide: return Float(b.loadUnaligned(fromByteOffset: o, as: Int64.self)); case .double: return Float(b.loadUnaligned(fromByteOffset: o, as: Double.self)); case .float: return 0 }
      }
    }
  }
  private func indexes(_ at: inout Int, wide: Bool = true) throws -> [Int] { let n = try size(&at); guard n <= data.count / 4 else { throw USDError("The USD file is damaged.") }; defer { at += 4 * n }; return try (0..<n).map { Int(try load(at + 4 * $0, UInt32.self)) } }
  private func string(_ i: Int) -> String { strings.indices.contains(i) ? token(strings[i]) ?? "" : "" }
  private func path(_ i: Int) -> String { paths.indices.contains(i) ? paths[i] : "" }

  private func value(_ rep: UInt64, _ depth: Int = 0) throws -> _USDValue? {
    let type = Int(rep >> 48 & 0xff), payload = Int(rep & 0xffff_ffff_ffff), array = rep >> 63 == 1, inlined = rep >> 62 & 1 == 1, packed = rep >> 61 & 1 == 1, low = UInt32(truncatingIfNeeded: rep)
    guard depth < 64 else { return nil }; var at = payload
    if array { return try list(type, payload, packed) }
    if let (kind, parts) = Self.shape(type) {
      if inlined {
        switch type {
        case 1, 2: return .number(Double(low & 0xff)); case 3, 5: return .number(Double(Int32(bitPattern: low))); case 4, 6: return .number(Double(low))
        case 7: return .number(Double(Self.half(UInt16(truncatingIfNeeded: low)))); case 8, 9, 56: return .number(Double(Float(bitPattern: low)))
        default: break
        }
        // Small whole numbers, one byte each. Matrices only store the middle.
        func small(_ i: Int) -> Float { Float(Int8(truncatingIfNeeded: payload >> (8 * i))) }
        if let side = [13: 2, 14: 3, 15: 4][type] { var m = [Float](repeating: 0, count: side * side); for i in 0..<side { m[i * side + i] = small(i) }; return .floats(m, side * side) }
        return .floats((0..<parts).map(small), parts)
      }
      if parts == 1 { if kind == .double { return .number(Double(bitPattern: try load(at))) }; if kind == .wide { return .number(Double(try load(at, Int64.self))) } }
      let all = try floats(at, parts, kind); return parts == 1 ? .number(Double(all[0])) : .floats(all, parts)
    }
    switch type {
    case 10: return .word(string(inlined ? Int(low) : Int(try load(at, UInt32.self))))
    case 11: return .word(token(inlined ? Int(low) : Int(try load(at, UInt32.self))) ?? "")
    case 12: return .asset(inlined ? token(Int(low)) ?? "" : string(Int(try load(at, UInt32.self))))
    case 31:
      if inlined { return .dictionary([:]) }; var all: [String: _USDValue] = [:]
      for _ in 0..<min(try size(&at), 100_000) { let name = string(Int(try load(at, UInt32.self))); at += 4; at += Int(try load(at, Int64.self)); all[name] = try value(try load(at), depth + 1); at += 8 }
      return .dictionary(all)
    case 32, 33, 34, 35, 36, 38, 55:  // what a layer puts at the front or the end of a list, or the whole list
      let bits: UInt8 = try load(at); at += 1; var front: [_USDValue] = [], end: [_USDValue] = [], whole: _USDValue?
      for bit in [2, 4, 32, 64, 8, 16] as [UInt8] where bits & bit != 0 {
        let one: _USDValue
        switch type {
        case 32: one = .words(try indexes(&at).map { token($0) ?? "" }); case 33: one = .words(try indexes(&at).map(string)); case 34: one = .paths(try indexes(&at).map(path)); case 36, 38: one = .ints(try indexes(&at).map { Int32(truncatingIfNeeded: $0) })
        default: one = .references(try (0..<min(try size(&at), 100_000)).map { _ in try reference(&at, type == 35) })
        }
        if bit == 2 { whole = one } else if bit == 32 { front.append(one) } else if bit == 4 || bit == 64 { end.append(one) }
      }
      if bits & 1 != 0 { return whole ?? .words([]) }
      let all = front + end; guard var out = all.first else { return .words([]) }
      for more in all.dropFirst() { switch (out, more) { case (.words(let a), .words(let b)): out = .words(a + b); case (.paths(let a), .paths(let b)): out = .paths(a + b); case (.references(let a), .references(let b)): out = .references(a + b); default: break } }
      return out
    case 40: return .paths(try indexes(&at).map(path)); case 41: return .words(try indexes(&at).map { token($0) ?? "" }); case 50: return .words(try indexes(&at).map(string))
    case 42, 43, 44: return .number(Double(low))
    case 45: var all: [String: _USDValue] = [:]; for _ in 0..<min(try size(&at), 10_000) { all[string(Int(try load(at, UInt32.self)))] = .word(string(Int(try load(at + 4, UInt32.self)))); at += 8 }; return .dictionary(all)
    case 46:
      at += Int(try load(at, Int64.self)); let times = try value(try load(at), depth + 1)?.floats.map(Double.init) ?? []; at += 8
      at += Int(try load(at, Int64.self)); let n = try size(&at); guard n <= data.count / 8, n == times.count else { throw USDError("The USD file's movements are damaged.") }
      return .samples(times, try (0..<n).map { i in let rep: UInt64 = try load(at + 8 * i); return { [self] in try? value(rep, depth + 1) } })
    case 47: return .references([try reference(&at, false)])
    case 48: let n = try size(&at); return .floats(try floats(at, n, .double), 1)
    case 49: let n = try size(&at); return .floats(try floats(at, 2 * n, .double), 2)
    case 51: return .blocked
    case 52: at += Int(try load(at, Int64.self)); return try value(try load(at), depth + 1)
    default: return nil
    }
  }
  private func reference(_ at: inout Int, _ more: Bool) throws -> USDReferenceBox {
    var r = USDReference(asset: string(Int(try load(at, UInt32.self)))); let p = path(Int(try load(at + 4, UInt32.self))); r.path = p == "/" ? "" : p; at += 8
    if more || version >= 0x0008_00 { r.offset = Double(bitPattern: try load(at)); r.scale = Double(bitPattern: try load(at + 8)); at += 16 }
    if more { for _ in 0..<min(try size(&at), 10_000) { at += 4; at += Int(try load(at, Int64.self)) + 8 } }
    return USDReferenceBox(to: r)
  }
  private func list(_ type: Int, _ payload: Int, _ packed: Bool) throws -> _USDValue? {
    var at = payload, n = 0
    if payload != 0 { if version < 0x0005_00 { at += 4 }; if version < 0x0007_00 { n = Int(try load(at, UInt32.self)); at += 4 } else { n = try size(&at) } }
    guard n <= 1 << 30 else { throw USDError("The USD file is damaged.") }
    if let (kind, parts) = Self.shape(type) {
      if n == 0 { return kind == .int || kind == .wide ? .ints([]) : .floats([], parts) }
      if packed, n >= 16, version >= 0x0005_00 {
        if kind == .int, parts == 1 { return .ints(try ints(&at, n)) }; if kind == .wide { return .ints(try longs(&at, n)) }
        let code: UInt8 = try load(at); at += 1
        if code == 105 { return .floats(try ints(&at, n).map(Float.init), 1) }  // i: whole numbers
        guard code == 116 else { throw USDError("The USD file packs numbers in an unknown way.") }  // t: a table of the values
        let many = Int(try load(at, UInt32.self)); at += 4; let table = try floats(at, many, kind); at += many * (kind == .half ? 2 : kind == .float ? 4 : 8)
        return .floats(try ints(&at, n).map { table.indices.contains(Int($0)) ? table[Int($0)] : 0 }, 1)
      }
      if kind == .int, parts == 1 { guard at <= data.count - 4 * n else { throw USDError("The USD file ends too early.") }; return data.withUnsafeBytes { b in .ints((0..<n).map { b.loadUnaligned(fromByteOffset: at + 4 * $0, as: Int32.self) }) } }
      return .floats(try floats(at, n * parts, kind), parts)
    }
    guard n <= data.count / 4 else { throw USDError("The USD file is damaged.") }; func numbers() throws -> [Int] { try (0..<n).map { Int(try load(at + 4 * $0, UInt32.self)) } }
    switch type { case 10: return .words(try numbers().map(string)); case 11: return .words(try numbers().map { token($0) ?? "" }); case 12: return .assets(try numbers().map(string)); default: return nil }
  }
}
