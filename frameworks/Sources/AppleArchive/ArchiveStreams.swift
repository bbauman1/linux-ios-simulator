import CryptoKit
import Foundation
import System

public protocol ArchiveStreamProtocol {
  func readHeader() throws -> ArchiveHeader?
  func writeHeader(_ header: ArchiveHeader) throws
  func readBlob(key: ArchiveHeader.FieldKey, into buffer: UnsafeMutableRawBufferPointer) throws
  func writeBlob(key: ArchiveHeader.FieldKey, from buffer: UnsafeRawBufferPointer) throws
  func cancel()
  func close() throws
}
extension ArchiveStreamProtocol {
  public func readHeader() throws -> ArchiveHeader? { throw ArchiveError.ioError }
  public func writeHeader(_ header: ArchiveHeader) throws { throw ArchiveError.ioError }
  public func readBlob(key: ArchiveHeader.FieldKey, into buffer: UnsafeMutableRawBufferPointer) throws { throw ArchiveError.ioError }
  public func writeBlob(key: ArchiveHeader.FieldKey, from buffer: UnsafeRawBufferPointer) throws { throw ArchiveError.ioError }
  public func cancel() {}
  public func close() throws {}
}

/// A stream of entries, each with its header and the data that belongs to it, in the order of the header's fields.
public class ArchiveStream: ArchiveStreamProtocol, @unchecked Sendable {
  public typealias EntryFilter = ArchiveHeader.EntryFilter
  let inner: any ArchiveStreamProtocol; private let lock = NSLock(); private var isClosed = false, isCancelled = false
  init(_ inner: any ArchiveStreamProtocol) { self.inner = inner }
  private func open() throws { guard lock.withLock({ !isClosed && !isCancelled }) else { throw ArchiveError.ioError } }
  public func readHeader() throws -> ArchiveHeader? { try open(); return try inner.readHeader() }
  public func writeHeader(_ header: ArchiveHeader) throws { try open(); try inner.writeHeader(header) }
  public func readBlob(key: ArchiveHeader.FieldKey, into buffer: UnsafeMutableRawBufferPointer) throws { try open(); try inner.readBlob(key: key, into: buffer) }
  public func writeBlob(key: ArchiveHeader.FieldKey, from buffer: UnsafeRawBufferPointer) throws { try open(); try inner.writeBlob(key: key, from: buffer) }
  public func cancel() { lock.withLock { isCancelled = true }; inner.cancel() }
  public func close() throws { guard lock.withLock({ defer { isClosed = true }; return !isClosed }) else { return }; try inner.close() }
  private static func with<E>(_ stream: ArchiveStream?, _ body: (ArchiveStream) throws -> E) throws -> E {
    guard let stream else { throw ArchiveError.ioError }
    let made: E; do { made = try body(stream) } catch { stream.cancel(); try? stream.close(); throw error }
    try stream.close(); return made
  }

  public static func encodeStream(writingTo stream: ArchiveByteStream, selectUsing filter: EntryFilter? = nil, flags: ArchiveFlags = [], threadCount: Int = 0) -> ArchiveStream? { .init(Encoder(stream, filter)) }
  public static func withEncodeStream<E>(writingTo stream: ArchiveByteStream, selectUsing filter: EntryFilter? = nil, flags: ArchiveFlags = [], threadCount: Int = 0, _ body: (ArchiveStream) throws -> E) throws -> E { try withoutActuallyEscaping(filter ?? { _, _, _ in .ok }) { try with(encodeStream(writingTo: stream, selectUsing: $0, flags: flags), body) } }
  public static func decodeStream(readingFrom stream: ArchiveByteStream, selectUsing filter: EntryFilter? = nil, flags: ArchiveFlags = [], threadCount: Int = 0) -> ArchiveStream? { .init(Decoder(stream, filter)) }
  public static func withDecodeStream<E>(readingFrom stream: ArchiveByteStream, selectUsing filter: EntryFilter? = nil, flags: ArchiveFlags = [], threadCount: Int = 0, _ body: (ArchiveStream) throws -> E) throws -> E { try with(decodeStream(readingFrom: stream, selectUsing: filter, flags: flags), body) }
  /// Writes the entries as files into a folder that exists.
  public static func extractStream(extractingTo directory: FilePath, selectUsing filter: EntryFilter? = nil, flags: ArchiveFlags = [], threadCount: Int = 0) -> ArchiveStream? { var isFolder: ObjCBool = false; guard FileManager.default.fileExists(atPath: directory.string, isDirectory: &isFolder), isFolder.boolValue else { return nil }; return .init(Extractor(directory, filter, flags)) }
  public static func withExtractStream<E>(extractingTo directory: FilePath, selectUsing filter: EntryFilter? = nil, flags: ArchiveFlags = [], threadCount: Int = 0, _ body: (ArchiveStream) throws -> E) throws -> E { try with(extractStream(extractingTo: directory, selectUsing: filter, flags: flags), body) }
  /// Hands entries on with some fields left out, and with digests and sizes of their data put in.
  public static func convertStream(writingTo stream: ArchiveStream, insertKeySet: ArchiveHeader.FieldKeySet, removeKeySet: ArchiveHeader.FieldKeySet, selectUsing filter: EntryFilter? = nil, flags: ArchiveFlags = [], threadCount: Int = 0) -> ArchiveStream? { .init(Converter(stream, insertKeySet, removeKeySet, filter)) }
  public static func withConvertStream<E>(writingTo stream: ArchiveStream, insertKeySet: ArchiveHeader.FieldKeySet, removeKeySet: ArchiveHeader.FieldKeySet, selectUsing filter: EntryFilter? = nil, flags: ArchiveFlags = [], threadCount: Int = 0, _ body: (ArchiveStream) throws -> E) throws -> E { try with(convertStream(writingTo: stream, insertKeySet: insertKeySet, removeKeySet: removeKeySet, selectUsing: filter, flags: flags), body) }
  public static func customStream<C: ArchiveStreamProtocol>(instance: C) -> ArchiveStream? { .init(instance) }
  public static func withStream<C: ArchiveStreamProtocol, E>(wrapping instance: C, _ body: (ArchiveStream) throws -> E) throws -> E { try with(.init(instance), body) }

  /// Copies all entries that are left of `input`, and says how many bytes of data they had.
  @discardableResult public static func process(readingFrom input: ArchiveStream, writingTo output: ArchiveStream, selectUsing filter: EntryFilter? = nil, flags: ArchiveFlags = [], threadCount: Int = 0) throws -> Int {
    let room = UnsafeMutableRawBufferPointer.allocate(byteCount: 1 << 16, alignment: 16); defer { room.deallocate() }; var all = 0
    while let header = try input.readHeader() {
      if let filter, !(try passes(filter(.processExclude, header.entryPath ?? FilePath(), .header(header)))) { continue }
      try output.writeHeader(header)
      for case .blob(let key, let size, _) in header { var left = Int(clamping: size); while left > 0 { let part = UnsafeMutableRawBufferPointer(rebasing: room[..<min(left, room.count)]); try input.readBlob(key: key, into: part); try output.writeBlob(key: key, from: UnsafeRawBufferPointer(part)); left -= part.count; all += part.count } }
    }
    return all
  }

  /// Adds a folder with everything in it, or one file. `path` limits this to a part of the folder.
  public func writeDirectoryContents(archiveFrom directory: FilePath, path: FilePath? = nil, keySet: ArchiveHeader.FieldKeySet, selectUsing filter: EntryFilter? = nil, flags: ArchiveFlags = [], threadCount: Int = 0) throws {
    func visit(_ path: FilePath) throws {
      let data: () -> ArchiveHeader.EntryFilterData? = { ArchiveHeader(keySet: .init("TYP,PAT")!, directory: directory, path: path).map { .header($0) } }; var skipped = false
      if let filter { skipped = !(try passes(filter(.searchExclude, path, data()))) }
      guard let header = ArchiveHeader(keySet: keySet, directory: directory, path: path, flags: flags) else { if let filter, try passes(filter(.searchFail, path, nil)) { return }; throw ArchiveError.ioError }
      if header.entryType == .socket { return }  // nothing that can be stored
      let file = path.isEmpty ? directory.string : directory.appending(path.components).string
      if !skipped { try writeHeader(header); try writeData(of: header, directory, path, file) }
      guard header.entryType == .directory else { return }; if let filter, !(try passes(filter(.searchPruneDirectory, path, data()))) { return }
      for name in try FileManager.default.contentsOfDirectory(atPath: file).sorted() { try visit(path.appending(name)) }
    }
    try visit(FilePath(root: nil, (path ?? FilePath()).components))
  }
  private func writeData(of header: ArchiveHeader, _ directory: FilePath, _ path: FilePath, _ file: String) throws {
    for case .blob(let key, let size, _) in header {
      if key == "XAT" { guard let all = ArchiveHeader.EntryXATBlob(directory: directory, path: path) else { throw ArchiveError.ioError }; try all.withAAEncodedData { guard $0.count == size else { throw ArchiveError.ioError }; try writeBlob(key: key, from: UnsafeRawBufferPointer($0)) }; continue }
      let fd = try FileDescriptor.open(FilePath(file), .readOnly, options: .noFollow); defer { try? fd.close() }; let room = UnsafeMutableRawBufferPointer.allocate(byteCount: 1 << 16, alignment: 16); defer { room.deallocate() }; var left = Int(clamping: size)
      while left > 0 { let n = try fd.read(into: UnsafeMutableRawBufferPointer(rebasing: room[..<min(left, room.count)])); guard n > 0 else { throw ArchiveError.ioError }; try writeBlob(key: key, from: UnsafeRawBufferPointer(rebasing: room[..<n])); left -= n }  // a file that shrinks meanwhile would spoil the archive
    }
  }
}
private func passes(_ status: ArchiveHeader.EntryMessageStatus) throws -> Bool { if status == .cancel { throw ArchiveError.ioError }; return status != .skip }

/// The data that a header promises, which has to come in its order
private struct Promise {
  private var left: [(key: ArchiveHeader.FieldKey, size: UInt64)] = []
  init() {}
  init(_ header: ArchiveHeader) { left = header.compactMap { if case .blob(let key, let size, _) = $0, size > 0 { (key, size) } else { nil } } }
  var isKept: Bool { left.isEmpty }
  var rest: UInt64 { left.reduce(0) { $0 &+ $1.size } }
  mutating func take(_ key: ArchiveHeader.FieldKey, _ n: Int) throws { if n == 0 { return }; guard let first = left.first, first.key == key, first.size >= UInt64(n) else { throw ArchiveError.invalidValue }; left[0].size -= UInt64(n); if left[0].size == 0 { left.removeFirst() } }
}
private final class Encoder: ArchiveStreamProtocol {
  let to: ArchiveByteStream, filter: ArchiveHeader.EntryFilter?; var promise = Promise(), isCancelled = false
  init(_ to: ArchiveByteStream, _ filter: ArchiveHeader.EntryFilter?) { self.to = to; self.filter = filter }
  func writeHeader(_ header: ArchiveHeader) throws {
    guard promise.isKept, let bytes = header.encoded else { throw ArchiveError.invalidValue }; if let filter { _ = try passes(filter(.encodeWriting, header.entryPath ?? FilePath(), .header(header))) }
    try to.writeAll(bytes); promise = Promise(header)
  }
  func writeBlob(key: ArchiveHeader.FieldKey, from buffer: UnsafeRawBufferPointer) throws { try promise.take(key, buffer.count); try to.writeAll(buffer) }
  func cancel() { isCancelled = true }
  func close() throws { guard isCancelled || promise.isKept else { throw ArchiveError.invalidValue } }
}
private final class Decoder: ArchiveStreamProtocol {
  let from: ArchiveByteStream, filter: ArchiveHeader.EntryFilter?; var promise = Promise()
  init(_ from: ArchiveByteStream, _ filter: ArchiveHeader.EntryFilter?) { self.from = from; self.filter = filter }
  func readHeader() throws -> ArchiveHeader? {
    var skip = promise.rest; while skip > 0 { let n = Int(min(skip, 1 << 16)); _ = try from.readAll(n); skip -= UInt64(n) }; promise = Promise()
    let start = try from.readUp(to: 6); if start.isEmpty { return nil }; guard start.count == 6, case let size = Int(little(start[4...])), size >= 6 else { throw ArchiveError.invalidValue }
    guard let header = (start + (try from.readAll(size - 6))).withUnsafeBufferPointer({ ArchiveHeader(withAAEncodedData: $0) }) else { throw ArchiveError.invalidValue }
    promise = Promise(header); if let filter { _ = try passes(filter(.decodeReading, header.entryPath ?? FilePath(), .header(header))) }; return header
  }
  func readBlob(key: ArchiveHeader.FieldKey, into buffer: UnsafeMutableRawBufferPointer) throws { try promise.take(key, buffer.count); buffer.copyBytes(from: try from.readAll(buffer.count)) }
}

private final class Extractor: ArchiveStreamProtocol {
  let root: FilePath, filter: ArchiveHeader.EntryFilter?, flags: ArchiveFlags
  private var promise = Promise(), entry: (header: ArchiveHeader, path: FilePath, file: String)?, fd: FileDescriptor?, attributes: [UInt8] = [], folders: [(ArchiveHeader, String)] = [], isCancelled = false
  init(_ root: FilePath, _ filter: ArchiveHeader.EntryFilter?, _ flags: ArchiveFlags) { self.root = root; self.filter = filter; self.flags = flags }

  /// Where an entry goes. Nothing may leave the folder: neither by "..", nor through a link that an earlier entry has put there.
  private func place(_ path: FilePath) throws -> String {
    guard path.isRelative || path.isEmpty, !path.components.contains(where: { $0.kind == .parentDirectory }) else { throw ArchiveError.invalidValue }; var at = root
    for part in path.components.dropLast() { at.append(part); var info = stat(); if lstat(at.string, &info) != 0 { guard errno == ENOENT, mkdir(at.string, 0o755) == 0 else { throw ArchiveError.ioError } } else if info.st_mode & S_IFMT != S_IFDIR { throw ArchiveError.invalidValue } }
    if let last = path.components.last { at.append(last) }; return at.string
  }
  func writeHeader(_ header: ArchiveHeader) throws {
    try finish(); let path = header.entryPath ?? FilePath()
    if let filter, !(try passes(filter(.extractBegin, path, .header(header)))) { promise = Promise(header); return }
    if header.entryType == .metadata { promise = Promise(header); return }
    do {
      let file = try place(path); var info = stat(); let exists = lstat(file, &info) == 0, isFolder = exists && info.st_mode & S_IFMT == S_IFDIR
      if exists, !path.isEmpty, !(header.entryType == .directory && isFolder) { guard !isFolder, unlink(file) == 0 else { throw ArchiveError.ioError } }
      switch header.entryType {
      case .directory?: if !isFolder { guard mkdir(file, 0o755) == 0 else { throw ArchiveError.ioError } }
      case .regularFile?: fd = try FileDescriptor.open(FilePath(file), .writeOnly, options: [.create, .exclusiveCreate, .noFollow], permissions: FilePermissions(rawValue: 0o600))
      case .link?: guard let to = header.text("LNK"), symlink(to, file) == 0 else { throw ArchiveError.ioError }
      case .fifo?: guard mkfifo(file, 0o600) == 0 else { throw ArchiveError.ioError }
      default: throw ArchiveError.invalidValue
      }
      entry = (header, path, file); promise = Promise(header)
    } catch { if let filter, try passes(filter(.extractFail, path, .header(header))) == false { promise = Promise(header); return }; throw error }
  }
  func writeBlob(key: ArchiveHeader.FieldKey, from buffer: UnsafeRawBufferPointer) throws { try promise.take(key, buffer.count); guard entry != nil else { return }; if key == "DAT", let fd { _ = try fd.writeAll(buffer) } else if key == "XAT" { attributes += buffer } }
  /// Ends the last entry: its attributes are set once its data is there.
  private func finish() throws {
    guard promise.isKept else { throw ArchiveError.invalidValue }; if let fd { self.fd = nil; try fd.close() }
    guard let (header, path, file) = entry else { return }; entry = nil
    if !attributes.isEmpty { let all = attributes.withUnsafeBufferPointer { ArchiveHeader.EntryXATBlob(withAAEncodedData: $0) }; attributes = []; guard let all else { throw ArchiveError.invalidValue }; if try filter.map({ try passes($0(.extractXAT, path, .entryXAT(all))) }) ?? true { try? all.apply(directory: root, path: path, flags: flags) } }
    if header.entryType == .directory { folders.append((header, file)) } else { try apply(header, path, file) }
    if let filter { _ = try passes(filter(.extractEnd, path, .header(header))) }
  }
  private func apply(_ header: ArchiveHeader, _ path: FilePath, _ file: String) throws {
    let all = ArchiveHeader.EntryAttributes(); all.uid = header.number("UID").map { UInt32(truncatingIfNeeded: $0) }; all.gid = header.number("GID").map { UInt32(truncatingIfNeeded: $0) }; all.mod = header.number("MOD").map { UInt32(truncatingIfNeeded: $0) }; all.flg = header.number("FLG").map { UInt32(truncatingIfNeeded: $0) }; all.mtm = header.time("MTM"); all.ctm = header.time("CTM"); all.btm = header.time("BTM")
    if let filter, !(try passes(filter(.extractAttributes, path, .entryAttributes(all)))) { return }
    if all.uid != nil || all.gid != nil { if lchown(file, all.uid ?? .max, all.gid ?? .max) != 0, !flags.contains(.ignoreOperationNotPermitted), errno != EPERM { throw ArchiveError.ioError } }
    if let mode = all.mod, header.entryType != .link { guard chmod(file, mode & 0o7777) == 0 else { throw ArchiveError.ioError } }
    if let time = all.mtm { _ = utimensat(AT_FDCWD, file, [timespec(tv_sec: 0, tv_nsec: (1 << 30) - 2 /* UTIME_OMIT */), time], AT_SYMLINK_NOFOLLOW) }
  }
  func cancel() { isCancelled = true }
  func close() throws {
    if isCancelled { try? fd?.close(); fd = nil; return }
    // Folders come last, from the inside out: writing into one changes its time, and it may not allow writing.
    defer { try? fd?.close(); fd = nil }; try finish(); for (header, file) in folders.reversed() { try apply(header, header.entryPath ?? FilePath(), file) }
  }
}

private final class Converter: ArchiveStreamProtocol {
  let to: ArchiveStream, insert, remove: ArchiveHeader.FieldKeySet, filter: ArchiveHeader.EntryFilter?; var promise = Promise(), waiting: ArchiveHeader?, blobs: [(key: ArchiveHeader.FieldKey, bytes: [UInt8])] = [], number: UInt64 = 0, isSkipped = false, isCancelled = false
  init(_ to: ArchiveStream, _ insert: ArchiveHeader.FieldKeySet, _ remove: ArchiveHeader.FieldKeySet, _ filter: ArchiveHeader.EntryFilter?) { self.to = to; self.insert = insert; self.remove = remove; self.filter = filter }
  func writeHeader(_ header: ArchiveHeader) throws { try finish(); promise = Promise(header); isSkipped = try filter.map { !(try passes($0(.convertExclude, header.entryPath ?? FilePath(), .header(header)))) } ?? false; waiting = isSkipped ? nil : header }
  func writeBlob(key: ArchiveHeader.FieldKey, from buffer: UnsafeRawBufferPointer) throws { try promise.take(key, buffer.count); if isSkipped { return }; if blobs.last?.key != key { blobs.append((key, [])) }; blobs[blobs.count - 1].bytes += buffer }
  private func finish() throws {
    guard promise.isKept else { throw ArchiveError.invalidValue }; guard let old = waiting else { return }; waiting = nil; let new = ArchiveHeader(), all = blobs; blobs = []; var after: [ArchiveHeader.Field] = []
    for field in old where !remove.contains(field.key) { if case .blob = field { after.append(field) } else { new.append(field) } }
    let data = all.first { $0.key == "DAT" }?.bytes ?? [], hashes: [String: ArchiveHash] = ["CKS": .crc32, "SH1": .sha1, "SH2": .sha256, "SH3": .sha384, "SH5": .sha512]
    for key in insert.keys where old.field(forKey: key) == nil {
      if key == "IDX" { new.append(.uint(key: key, value: number)) } else if old.field(forKey: "DAT") != nil { if key == "SIZ" { new.append(.uint(key: key, value: UInt64(data.count))) } else if let kind = hashes[key.name] { var it = Digest(kind); it.add(data); new.append(.hash(key: key, hashFunction: kind, value: it.value)) } }
    }
    number += 1; after.forEach(new.append); try to.writeHeader(new); for one in all where !remove.contains(one.key) { try one.bytes.withUnsafeBytes { try to.writeBlob(key: one.key, from: $0) } }
  }
  func cancel() { isCancelled = true; to.cancel() }
  func close() throws { if !isCancelled { try finish() } }
}

/// The digests that an archive can hold. CKS is the checksum of the POSIX command cksum.
struct Digest {
  private enum State { case crc(UInt32, UInt64), sha1(Insecure.SHA1), sha256(SHA256), sha384(SHA384), sha512(SHA512) }
  private var state: State
  private static let table: [UInt32] = (0..<256).map { n in (0..<8).reduce(UInt32(n) << 24) { v, _ in v & 0x8000_0000 != 0 ? v << 1 ^ 0x04C1_1DB7 : v << 1 } }
  init(_ kind: ArchiveHash) { state = switch kind { case .crc32: .crc(0, 0); case .sha1: .sha1(.init()); case .sha256: .sha256(.init()); case .sha384: .sha384(.init()); default: .sha512(.init()) } }
  private static func crc(_ from: UInt32, _ bytes: some Sequence<UInt8>) -> UInt32 { bytes.reduce(from) { $0 << 8 ^ table[Int($0 >> 24 ^ UInt32($1))] } }
  mutating func add(_ b: [UInt8]) {
    switch state {
    case .crc(let v, let n): state = .crc(Self.crc(v, b), n + UInt64(b.count))
    case .sha1(var h): h.update(data: b); state = .sha1(h)
    case .sha256(var h): h.update(data: b); state = .sha256(h)
    case .sha384(var h): h.update(data: b); state = .sha384(h)
    case .sha512(var h): h.update(data: b); state = .sha512(h)
    }
  }
  var value: ContiguousArray<UInt8> {
    switch state {
    case .crc(let v, let n): var size: [UInt8] = [], left = n; while left > 0 { size.append(UInt8(truncatingIfNeeded: left)); left >>= 8 }; return .init(little(UInt64(~Self.crc(v, size)), 4))
    case .sha1(let h): return .init(h.finalize()); case .sha256(let h): return .init(h.finalize()); case .sha384(let h): return .init(h.finalize()); case .sha512(let h): return .init(h.finalize())
    }
  }
}
func digests(of file: String, _ kinds: [ArchiveHash]) -> [ContiguousArray<UInt8>]? {
  guard let handle = FileHandle(forReadingAtPath: file) else { return nil }; defer { try? handle.close() }; var all = kinds.map(Digest.init)
  while let piece = try? handle.read(upToCount: 1 << 18), !piece.isEmpty { let bytes = Array(piece); for i in all.indices { all[i].add(bytes) } }
  return all.map(\.value)
}
