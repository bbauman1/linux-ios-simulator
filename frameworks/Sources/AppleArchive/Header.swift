import Foundation
import System

// Foundation doesn't bring these along.
@_silgen_name("llistxattr") private func llistxattr(_ path: UnsafePointer<CChar>, _ names: UnsafeMutablePointer<CChar>?, _ size: Int) -> Int
@_silgen_name("lgetxattr") private func lgetxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeMutableRawPointer?, _ size: Int) -> Int
@_silgen_name("lsetxattr") private func lsetxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeRawPointer?, _ size: Int, _ flags: Int32) -> Int32

public struct ArchiveHash: RawRepresentable, Hashable, CustomStringConvertible, Sendable {
  public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let crc32 = Self(rawValue: 1), sha1 = Self(rawValue: 2), sha256 = Self(rawValue: 3), sha384 = Self(rawValue: 4), sha512 = Self(rawValue: 5)
  public var size: Int { [0, 4, 20, 32, 48, 64][rawValue < 6 ? Int(rawValue) : 0] }
  public static let maxSize = 64
  public var description: String { ["none", "crc32", "sha1", "sha256", "sha384", "sha512"][rawValue < 6 ? Int(rawValue) : 0] }
}

/// What an archive says about one of its entries: fields with names of three letters. Data that belongs to a field follows the header.
public class ArchiveHeader: BidirectionalCollection, CustomStringConvertible, @unchecked Sendable {
  public struct FieldKey: Hashable, CustomStringConvertible, Sendable, ExpressibleByStringLiteral {
    let name: String; public init(_ s: String) { name = s.uppercased() }; public init(stringLiteral value: String) { self.init(value) }
    public var description: String { name }
    var bytes: [UInt8]? { let b = Array(name.utf8); return b.count == 3 && b.allSatisfy { $0 > 32 && $0 < 127 } ? b : nil }
  }
  public struct FieldType: RawRepresentable, Hashable, CustomStringConvertible, Sendable {
    public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let flag = Self(rawValue: 0), uint = Self(rawValue: 1), string = Self(rawValue: 2), hash = Self(rawValue: 3), timespec = Self(rawValue: 4), blob = Self(rawValue: 5)
    public var description: String { rawValue < 6 ? ["flag", "uint", "string", "hash", "timespec", "blob"][Int(rawValue)] : "unknown" }
  }
  public enum Field: Sendable {
    case flag(key: FieldKey), uint(key: FieldKey, value: UInt64), string(key: FieldKey, value: String), hash(key: FieldKey, hashFunction: ArchiveHash, value: ContiguousArray<UInt8>)
    case timespec(key: FieldKey, value: timespec), blob(key: FieldKey, size: UInt64, offset: UInt64 = 0)
    public var key: FieldKey { switch self { case .flag(let k), .uint(let k, _), .string(let k, _), .hash(let k, _, _), .timespec(let k, _), .blob(let k, _, _): k } }
    public var type: FieldType { switch self { case .flag: .flag; case .uint: .uint; case .string: .string; case .hash: .hash; case .timespec: .timespec; case .blob: .blob } }
  }
  public struct EntryType: RawRepresentable, Hashable, CustomStringConvertible, Sendable {
    public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }
    private init(_ letter: Unicode.Scalar) { rawValue = letter.value }
    public static let regularFile = Self("F"), directory = Self("D"), link = Self("L"), fifo = Self("P"), characterSpecial = Self("C"), blockSpecial = Self("B"), socket = Self("S"), whiteout = Self("W"), door = Self("R"), port = Self("T"), metadata = Self("M")
    public var description: String { Unicode.Scalar(rawValue).map { String(Character($0)) } ?? "?" }
  }
  public struct EntryMessage: RawRepresentable, Hashable, CustomStringConvertible, Sendable {
    public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let searchPruneDirectory = Self(rawValue: 10), searchExclude = Self(rawValue: 11), searchFail = Self(rawValue: 12), extractBegin = Self(rawValue: 20), extractEnd = Self(rawValue: 21), extractFail = Self(rawValue: 22), extractAttributes = Self(rawValue: 23), extractXAT = Self(rawValue: 24), extractACL = Self(rawValue: 25)
    public static let encodeScanning = Self(rawValue: 30), encodeWriting = Self(rawValue: 31), convertExclude = Self(rawValue: 40), processExclude = Self(rawValue: 50), decodeReading = Self(rawValue: 60)
    public var description: String { [10: "searchPruneDirectory", 11: "searchExclude", 12: "searchFail", 20: "extractBegin", 21: "extractEnd", 22: "extractFail", 23: "extractAttributes", 24: "extractXAT", 25: "extractACL", 30: "encodeScanning", 31: "encodeWriting", 40: "convertExclude", 50: "processExclude", 60: "decodeReading"][rawValue] ?? "unknown" }
  }
  public struct EntryMessageStatus: RawRepresentable, Hashable, CustomStringConvertible, Sendable {
    public var rawValue: Int32; public init(rawValue: Int32) { self.rawValue = rawValue }
    /// For searchExclude, convertExclude and processExclude, `skip` leaves the entry out.
    public static let ok = Self(rawValue: 0), skip = Self(rawValue: 1), cancel = Self(rawValue: -1)
    public var description: String { self == .ok ? "ok" : self == .skip ? "skip" : "cancel" }
  }
  public enum EntryFilterData: Sendable { case entryAttributes(EntryAttributes), entryXAT(EntryXATBlob), header(ArchiveHeader) }
  public typealias EntryFilter = (EntryMessage, FilePath, EntryFilterData?) -> EntryMessageStatus
  public class EntryAttributes: @unchecked Sendable { public var uid, gid, mod, flg: UInt32?, mtm, ctm, btm: timespec?; init() {} }

  public class FieldKeySet: CustomStringConvertible, SetAlgebra, @unchecked Sendable {
    public typealias Element = FieldKey; public typealias ArrayLiteralElement = FieldKey
    var keys: [FieldKey]  // in the order in which they are written
    static let known = ["TYP", "PAT", "LNK", "DEV", "UID", "GID", "MOD", "FLG", "MTM", "BTM", "CTM", "XAT", "ACL", "SIZ", "CKS", "SH1", "SH2", "SH3", "SH5", "DUZ", "IDX", "IDZ", "YEC", "YAF", "DAT"]
    public required init() { keys = [] }
    /// Names separated by commas, such as "TYP,PAT,DAT"
    public init?(_ s: String) {
      let names = s.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces).uppercased() }; guard names.allSatisfy(Self.known.contains) else { return nil }; keys = Self.known.filter(names.contains).map { FieldKey($0) }
    }
    public init(copying: FieldKeySet) { keys = copying.keys }
    private init(_ keys: [FieldKey]) { self.keys = keys }
    public static var defaultForArchive: FieldKeySet { .init("TYP,PAT,LNK,DEV,DAT,UID,GID,MOD,FLG,MTM,BTM,CTM")! }
    public static var defaultForManifest: FieldKeySet { .init("TYP,PAT,LNK,DEV,UID,GID,MOD,FLG,MTM,BTM,CTM,SH2,SIZ,DUZ,IDX")! }
    public var description: String { keys.map(\.name).joined(separator: ",") }
    public var isEmpty: Bool { keys.isEmpty }
    public static func == (a: FieldKeySet, b: FieldKeySet) -> Bool { Set(a.keys) == Set(b.keys) }
    public func contains(_ key: FieldKey) -> Bool { keys.contains(key) }
    @discardableResult public func insert(_ key: FieldKey) -> (inserted: Bool, memberAfterInsert: FieldKey) { if keys.contains(key) { return (false, key) }; keys.append(key); return (true, key) }
    @discardableResult public func update(with key: FieldKey) -> FieldKey? { insert(key).inserted ? nil : key }
    @discardableResult public func remove(_ key: FieldKey) -> FieldKey? { guard let i = keys.firstIndex(of: key) else { return nil }; return keys.remove(at: i) }
    private func made(_ keys: [FieldKey]) -> Self { let new = Self(); new.keys = keys; return new }
    public func union(_ other: __owned FieldKeySet) -> Self { made(keys + other.keys.filter { !keys.contains($0) }) }
    public func intersection(_ other: FieldKeySet) -> Self { made(keys.filter(other.contains)) }
    public func subtracting(_ other: FieldKeySet) -> Self { made(keys.filter { !other.contains($0) }) }
    public func symmetricDifference(_ other: __owned FieldKeySet) -> Self { made(keys.filter { !other.contains($0) } + other.keys.filter { !keys.contains($0) }) }
    public func formUnion(_ other: __owned FieldKeySet) { keys = union(other).keys }
    public func formIntersection(_ other: FieldKeySet) { keys = intersection(other).keys }
    public func formSymmetricDifference(_ other: __owned FieldKeySet) { keys = symmetricDifference(other).keys }
    public func subtract(_ other: FieldKeySet) { keys = subtracting(other).keys }
  }

  // Extended attributes: for each its size (4 bytes, with these), its name, a zero and its value
  public class EntryXATBlob: RandomAccessCollection, CustomStringConvertible, @unchecked Sendable {
    public struct ExtendedAttribute: Sendable { public var key: String, data: ContiguousArray<UInt8>; public init(key: String, data: ContiguousArray<UInt8>) { self.key = key; self.data = data } }
    private var all: [ExtendedAttribute] = []
    public init() {}
    public init?(directory: FilePath, path: FilePath, flags: ArchiveFlags = []) {
      let file = directory.appending(path.components).string, n = llistxattr(file, nil, 0); guard n >= 0 else { return nil }; var names = [CChar](repeating: 0, count: n + 1); guard llistxattr(file, &names, n) >= 0 else { return nil }
      for name in names.prefix(n).split(separator: 0).map({ String(decoding: $0.map(UInt8.init(bitPattern:)), as: UTF8.self) }) where name.hasPrefix("user.") {
        let size = lgetxattr(file, name, nil, 0); guard size >= 0 else { continue }; var value = ContiguousArray<UInt8>(repeating: 0, count: size); let got = value.withUnsafeMutableBytes { lgetxattr(file, name, $0.baseAddress, size) }; if got == size { all.append(.init(key: String(name.dropFirst(5)), data: value)) }
      }
    }
    public init?(withAAEncodedData bytes: UnsafeBufferPointer<UInt8>) {
      var at = 0; while at < bytes.count {
        guard at + 4 <= bytes.count else { return nil }; let size = Int(little(bytes[at..<at + 4])); guard size >= 5, at + size <= bytes.count, let end = bytes[(at + 4)..<(at + size)].firstIndex(of: 0) else { return nil }
        all.append(.init(key: String(decoding: bytes[(at + 4)..<end], as: UTF8.self), data: .init(bytes[(end + 1)..<(at + size)]))); at += size
      }
    }
    public func apply(directory: FilePath, path: FilePath, flags: ArchiveFlags = []) throws { let file = directory.appending(path.components).string; for one in all { guard one.data.withUnsafeBytes({ lsetxattr(file, "user." + one.key, $0.baseAddress, $0.count, 0) }) == 0 || flags.contains(.ignoreOperationNotPermitted) else { throw ArchiveError.ioError } } }
    public var startIndex: Int { 0 }; public var endIndex: Int { all.count }
    public subscript(i: Int) -> ExtendedAttribute { get { all[i] } set { all[i] = newValue } }
    public func append(_ one: ExtendedAttribute) { all.append(one) }
    @discardableResult public func remove(at i: Int) -> ExtendedAttribute { all.remove(at: i) }
    public func removeAll() { all = [] }
    public func withAAEncodedData<R>(_ body: (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R { try all.flatMap { little(UInt64($0.key.utf8.count + $0.data.count + 5), 4) + Array($0.key.utf8) + [0] + $0.data }.withUnsafeBufferPointer(body) }
    public var description: String { all.map { "\($0.key): \($0.data.count) bytes" }.joined(separator: "\n") }
  }

  private var fields: [Field] = []
  public init() {}
  public init(copying: ArchiveHeader) { fields = copying.fields }
  /// Reads what the file system says about a file.
  public init?(keySet: FieldKeySet, directory: FilePath, path: FilePath, flags: ArchiveFlags = []) {
    let file = path.isEmpty ? directory.string : directory.appending(path.components).string; var info = stat(); guard lstat(file, &info) == 0 else { return nil }
    let kind: EntryType = switch info.st_mode & S_IFMT { case S_IFREG: .regularFile; case S_IFDIR: .directory; case S_IFLNK: .link; case S_IFIFO: .fifo; case S_IFCHR: .characterSpecial; case S_IFBLK: .blockSpecial; default: .socket }
    let regular = kind == .regularFile, size = UInt64(Swift.max(0, info.st_size)); func add(_ k: FieldKey, _ v: some BinaryInteger) { fields.append(.uint(key: k, value: UInt64(truncatingIfNeeded: v))) }
    add("TYP", kind.rawValue); fields.append(.string(key: "PAT", value: path.string)); var hashes: [(FieldKey, ArchiveHash)] = []
    if kind == .link { guard let to = try? FileManager.default.destinationOfSymbolicLink(atPath: file) else { return nil }; fields.append(.string(key: "LNK", value: to)) }
    if kind == .characterSpecial || kind == .blockSpecial { add("DEV", info.st_rdev) }
    for key in keySet.keys {
      switch key.name {
      case "UID": add(key, info.st_uid)
      case "GID": add(key, info.st_gid)
      case "MOD": add(key, info.st_mode & 0o7777)
      case "FLG": add(key, 0)
      case "MTM": fields.append(.timespec(key: key, value: info.st_mtim))
      case "CTM": fields.append(.timespec(key: key, value: info.st_ctim))
      case "SIZ": if regular { add(key, size) }
      case "DUZ": if regular { add(key, info.st_blocks * 512) }
      case "XAT": if let all = EntryXATBlob(directory: directory, path: path), !all.isEmpty { fields.append(.blob(key: key, size: UInt64(all.withAAEncodedData(\.count)))) }
      case "CKS": hashes.append((key, .crc32))
      case "SH1": hashes.append((key, .sha1))
      case "SH2": hashes.append((key, .sha256))
      case "SH3": hashes.append((key, .sha384))
      case "SH5": hashes.append((key, .sha512))
      default: break  // BTM and ACL, which Linux doesn't have in this form, and what only archives know
      }
    }
    if regular, !hashes.isEmpty { guard let made = digests(of: file, hashes.map(\.1)) else { return nil }; for (one, value) in zip(hashes, made) { fields.append(.hash(key: one.0, hashFunction: one.1, value: value)) } }
    if regular, keySet.contains("DAT") { fields.append(.blob(key: "DAT", size: size)) }
  }

  // "AA01", the size of the header (2 bytes, the lowest first, as all numbers), and the fields: three letters, one for the type, and the value
  public init?(withAAEncodedData bytes: UnsafeBufferPointer<UInt8>) { guard let made = Self.read(Array(bytes)) else { return nil }; fields = made }
  private static func read(_ b: [UInt8]) -> [Field]? {
    guard b.count >= 6, b.starts(with: Array("AA01".utf8)) || b.starts(with: Array("YAA1".utf8)), Int(little(b[4..<6])) == b.count else { return nil }; var at = 6, all: [Field] = []
    while at < b.count {
      guard at + 4 <= b.count else { return nil }; let key = FieldKey(String(decoding: b[at..<at + 3], as: UTF8.self)), kind = Character(UnicodeScalar(b[at + 3])); at += 4
      func take(_ n: Int) -> ArraySlice<UInt8>? { guard at + n <= b.count else { return nil }; defer { at += n }; return b[at..<at + n] }
      switch kind {
      case "*": all.append(.flag(key: key))
      case "1", "2", "4", "8": guard let v = take(kind.wholeNumberValue!) else { return nil }; all.append(.uint(key: key, value: little(v)))
      case "A", "B", "C": guard let v = take(kind == "A" ? 2 : kind == "B" ? 4 : 8) else { return nil }; all.append(.blob(key: key, size: little(v)))
      case "F", "G", "H", "I", "J": let function = ArchiveHash(rawValue: UInt32(kind.asciiValue! - 69)); guard let v = take(function.size) else { return nil }; all.append(.hash(key: key, hashFunction: function, value: .init(v)))
      case "S", "T": guard let s = take(8), let n = kind == "T" ? take(4) : [] else { return nil }; all.append(.timespec(key: key, value: Foundation.timespec(tv_sec: Int(Int64(bitPattern: little(s))), tv_nsec: Int(little(n)))))
      case "P": guard let n = take(2), let v = take(Int(little(n))) else { return nil }; all.append(.string(key: key, value: String(decoding: v, as: UTF8.self)))
      default: return nil
      }
    }
    return all
  }
  var encoded: [UInt8]? {
    var b: [UInt8] = []
    for one in fields {
      guard let key = one.key.bytes else { return nil }; b += key; func size(_ v: UInt64) -> Int { v < 1 << 8 ? 1 : v < 1 << 16 ? 2 : v < 1 << 32 ? 4 : 8 }
      switch one {
      case .flag: b += Array("*".utf8)
      case .uint(_, let v): b += Array("\(size(v))".utf8) + little(v, size(v))
      case .blob(_, let v, _): let n = Swift.max(2, size(v)); b += Array((n == 2 ? "A" : n == 4 ? "B" : "C").utf8) + little(v, n)
      case .hash(_, let function, let v): guard v.count == function.size, function.size > 0 else { return nil }; b += [UInt8(69 + function.rawValue)] + v
      case .timespec(_, let v): b += Array((v.tv_nsec == 0 ? "S" : "T").utf8) + little(UInt64(bitPattern: Int64(v.tv_sec)), 8) + (v.tv_nsec == 0 ? [] : little(UInt64(v.tv_nsec), 4))
      case .string(_, let v): guard v.utf8.count < 1 << 16 else { return nil }; b += Array("P".utf8) + little(UInt64(v.utf8.count), 2) + Array(v.utf8)
      }
    }
    return b.count + 6 < 1 << 16 ? Array("AA01".utf8) + little(UInt64(b.count + 6), 2) + b : nil
  }
  public func withAAEncodedData<R>(_ body: (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R { try (encoded ?? []).withUnsafeBufferPointer(body) }

  public var startIndex: Int { 0 }; public var endIndex: Int { fields.count }
  public func index(after i: Int) -> Int { i + 1 }; public func index(before i: Int) -> Int { i - 1 }
  public subscript(i: Int) -> Field { get { fields[i] } set { fields[i] = newValue } }
  public func field(forKey key: FieldKey) -> Field? { fields.first { $0.key == key } }
  public func append(_ field: Field) { fields.append(field) }
  @discardableResult public func remove(at i: Int) -> Field { fields.remove(at: i) }
  public func removeAll() { fields = [] }
  func number(_ key: FieldKey) -> UInt64? { if case .uint(_, let v)? = field(forKey: key) { v } else { nil } }
  func time(_ key: FieldKey) -> timespec? { if case .timespec(_, let v)? = field(forKey: key) { v } else { nil } }
  func text(_ key: FieldKey) -> String? { if case .string(_, let v)? = field(forKey: key) { v } else { nil } }
  private func set(_ field: Field) { if let i = fields.firstIndex(where: { $0.key == field.key }) { fields[i] = field } else { fields.append(field) } }
  public var entryType: EntryType? { get { number("TYP").map { .init(rawValue: UInt32(truncatingIfNeeded: $0)) } } set { if let newValue { set(.uint(key: "TYP", value: UInt64(newValue.rawValue))) } else { fields.removeAll { $0.key == "TYP" } } } }
  public var entryPath: FilePath? { get { text("PAT").map { FilePath($0) } } set { if let newValue { set(.string(key: "PAT", value: newValue.string)) } else { fields.removeAll { $0.key == "PAT" } } } }
  public var description: String {
    fields.map { switch $0 { case .flag(let k): "\(k)"; case .uint(let k, let v): k == "TYP" ? "\(k): \(EntryType(rawValue: UInt32(truncatingIfNeeded: v)))" : "\(k): \(v)"; case .string(let k, let v): "\(k): \(v)"; case .hash(let k, _, let v): "\(k): " + v.map { String($0 >> 4, radix: 16) + String($0 & 15, radix: 16) }.joined(); case .timespec(let k, let v): "\(k): \(v.tv_sec).\(v.tv_nsec)"; case .blob(let k, let size, _): "\(k): \(size) bytes" } }.joined(separator: "\n")
  }
}
func little(_ b: some Collection<UInt8>) -> UInt64 { b.reversed().reduce(0) { $0 << 8 | UInt64($1) } }
func little(_ v: UInt64, _ n: Int) -> [UInt8] { (0..<n).map { UInt8(truncatingIfNeeded: v >> (8 * $0)) } }
