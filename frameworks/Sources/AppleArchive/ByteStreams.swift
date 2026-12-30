@_exported import Foundation
import Compression
import System

public let APPLE_ARCHIVE_API_VERSION: Int32 = 1200
public enum ArchiveError: Swift.Error, Sendable { case invalidValue, ioError }

public struct ArchiveCompression: Hashable, Sendable {
  let letter: UInt8, algorithm: Algorithm?
  private init(_ letter: Character, _ algorithm: Algorithm?) { self.letter = letter.asciiValue!; self.algorithm = algorithm }
  public static let none = Self("-", nil), lzfse = Self("e", .lzfse), lz4 = Self("4", .lz4), lzma = Self("x", .lzma), zlib = Self("z", .zlib), lzbitmap = Self("b", .lzbitmap), lzraven = Self("r", nil)
  public init(algo: Algorithm) { self = switch algo { case .lzfse: .lzfse; case .lz4: .lz4; case .lzma: .lzma; case .zlib: .zlib; case .lzbitmap: .lzbitmap; default: .none } }
  init?(letter: UInt8) { guard let one = [Self.none, .lzfse, .lz4, .lzma, .zlib, .lzbitmap].first(where: { $0.letter == letter }) else { return nil }; self = one }
  var works: Bool { self != .lzraven && self != .lzbitmap }
}
public struct ArchiveFlags: OptionSet, Sendable {
  public let rawValue: UInt64; public init(rawValue: UInt64) { self.rawValue = rawValue }
  public static func verbosity(level: Int) -> Self { .init(rawValue: UInt64(max(0, min(level, 3)))) }
  public static let ignoreOperationNotPermitted = Self(rawValue: 1 << 2), replaceAttributes = Self(rawValue: 1 << 6), archiveDeduplicateData = Self(rawValue: 1 << 11), extractNoAutoDeduplicate = Self(rawValue: 1 << 13), extractNoAutoSparse = Self(rawValue: 1 << 12)
}

public protocol ArchiveByteStreamProtocol {
  func read(into buffer: UnsafeMutableRawBufferPointer) throws -> Int
  func read(into buffer: UnsafeMutableRawBufferPointer, atOffset offset: Int64) throws -> Int
  func write(from buffer: UnsafeRawBufferPointer) throws -> Int
  func write(from buffer: UnsafeRawBufferPointer, atOffset offset: Int64) throws -> Int
  func seek(toOffset offset: Int64, relativeTo origin: FileDescriptor.SeekOrigin) throws -> Int64
  func cancel()
  func close() throws
}
extension ArchiveByteStreamProtocol {
  public func read(into buffer: UnsafeMutableRawBufferPointer) throws -> Int { throw ArchiveError.ioError }
  public func read(into buffer: UnsafeMutableRawBufferPointer, atOffset offset: Int64) throws -> Int { throw ArchiveError.ioError }
  public func write(from buffer: UnsafeRawBufferPointer) throws -> Int { throw ArchiveError.ioError }
  public func write(from buffer: UnsafeRawBufferPointer, atOffset offset: Int64) throws -> Int { throw ArchiveError.ioError }
  public func seek(toOffset offset: Int64, relativeTo origin: FileDescriptor.SeekOrigin) throws -> Int64 { throw ArchiveError.ioError }
  public func cancel() {}
  public func close() throws {}

  func writeAll(_ bytes: UnsafeRawBufferPointer) throws { var rest = bytes[...]; while !rest.isEmpty { let n = try write(from: UnsafeRawBufferPointer(rebasing: rest)); guard n > 0 else { throw ArchiveError.ioError }; rest = rest.dropFirst(n) } }
  func writeAll(_ bytes: [UInt8]) throws { try bytes.withUnsafeBytes(writeAll) }
  /// As many bytes as there are, up to `count`
  func readUp(to count: Int) throws -> [UInt8] {
    var all: [UInt8] = []  // grows with what is really there, because damaged data can ask for any size
    while all.count < count { var piece = [UInt8](repeating: 0, count: min(count - all.count, 1 << 20)); let n = try piece.withUnsafeMutableBytes { try read(into: $0) }; if n <= 0 { break }; all += piece.prefix(n) }
    return all
  }
  func readAll(_ count: Int) throws -> [UInt8] { let all = try readUp(to: count); guard all.count == count else { throw ArchiveError.ioError }; return all }
}

/// A stream of bytes: a file, memory, a compressor in front of another stream, or an app's own.
public class ArchiveByteStream: ArchiveByteStreamProtocol, @unchecked Sendable {
  let inner: any ArchiveByteStreamProtocol; private let lock = NSLock(); private var isClosed = false, isCancelled = false
  init(_ inner: any ArchiveByteStreamProtocol) { self.inner = inner }
  private func open() throws { guard lock.withLock({ !isClosed && !isCancelled }) else { throw ArchiveError.ioError } }
  public func read(into buffer: UnsafeMutableRawBufferPointer) throws -> Int { try open(); return buffer.isEmpty ? 0 : try inner.read(into: buffer) }
  public func read(into buffer: UnsafeMutableRawBufferPointer, atOffset offset: Int64) throws -> Int { try open(); return buffer.isEmpty ? 0 : try inner.read(into: buffer, atOffset: offset) }
  public func write(from buffer: UnsafeRawBufferPointer) throws -> Int { try open(); return buffer.isEmpty ? 0 : try inner.write(from: buffer) }
  public func write(from buffer: UnsafeRawBufferPointer, atOffset offset: Int64) throws -> Int { try open(); return buffer.isEmpty ? 0 : try inner.write(from: buffer, atOffset: offset) }
  public func seek(toOffset offset: Int64, relativeTo origin: FileDescriptor.SeekOrigin) throws -> Int64 { try open(); return try inner.seek(toOffset: offset, relativeTo: origin) }
  public func cancel() { lock.withLock { isCancelled = true }; inner.cancel() }
  public func close() throws { guard lock.withLock({ defer { isClosed = true }; return !isClosed }) else { return }; try inner.close() }
  public func close(updatingContext: ArchiveEncryptionContext) throws { try close() }

  static func with<S: ArchiveByteStream, E>(_ stream: S?, _ body: (S) throws -> E) throws -> E {
    guard let stream else { throw ArchiveError.ioError }
    let made: E; do { made = try body(stream) } catch { stream.cancel(); try? stream.close(); throw error }
    try stream.close(); return made
  }

  // Files
  public static func fileStream(fd: FileDescriptor, automaticClose: Bool = true) -> ArchiveByteStream? { .init(File(fd, automaticClose)) }
  public static func withFileStream<E>(fd: FileDescriptor, automaticClose: Bool = true, _ body: (ArchiveByteStream) throws -> E) throws -> E { try with(fileStream(fd: fd, automaticClose: automaticClose), body) }
  public static func fileStream(path: FilePath, mode: FileDescriptor.AccessMode, options: FileDescriptor.OpenOptions, permissions: FilePermissions) -> ArchiveByteStream? { (try? FileDescriptor.open(path, mode, options: options, permissions: permissions)).map { .init(File($0, true)) } }
  public static func withFileStream<E>(path: FilePath, mode: FileDescriptor.AccessMode, options: FileDescriptor.OpenOptions, permissions: FilePermissions, _ body: (ArchiveByteStream) throws -> E) throws -> E { try with(fileStream(path: path, mode: mode, options: options, permissions: permissions), body) }
  public static func temporaryFileStream() -> ArchiveByteStream? {
    var name = Array((NSTemporaryDirectory() + "/archive.XXXXXX").utf8CString); let fd = mkstemp(&name); guard fd >= 0 else { return nil }; unlink(name); return .init(File(FileDescriptor(rawValue: fd), true))
  }
  public static func withTemporaryFileStream<E>(_ body: (ArchiveByteStream) throws -> E) throws -> E { try with(temporaryFileStream(), body) }
  public static func customStream<C: ArchiveByteStreamProtocol>(instance: C) -> ArchiveByteStream? { .init(instance) }
  public static func withStream<C: ArchiveByteStreamProtocol, E>(wrapping instance: C, _ body: (ArchiveByteStream) throws -> E) throws -> E { try with(.init(instance), body) }
  /// What is written to `output` can be read from `input`, on another thread. Writing waits once `capacity` bytes are in between.
  public static func sharedBufferPipe(capacity: Int) -> (output: ArchiveByteStream, input: ArchiveByteStream)? { guard capacity > 0 else { return nil }; let pipe = Pipe(capacity); return (.init(PipeEnd(pipe, writes: true)), .init(PipeEnd(pipe, writes: false))) }

  // Compression
  public static func compressionStream(using algorithm: ArchiveCompression, writingTo stream: ArchiveByteStream, blockSize: Int = 1 << 20, flags: ArchiveFlags = [], threadCount: Int = 0) -> ArchiveByteStream? { guard algorithm.works, blockSize > 0 else { return nil }; return .init(Compressor(algorithm, stream, blockSize, started: false)) }
  public static func withCompressionStream<E>(using algorithm: ArchiveCompression, writingTo stream: ArchiveByteStream, blockSize: Int = 1 << 20, flags: ArchiveFlags = [], threadCount: Int = 0, _ body: (ArchiveByteStream) throws -> E) throws -> E { try with(compressionStream(using: algorithm, writingTo: stream, blockSize: blockSize), body) }
  /// Carries on with a compressed stream that can also be read. New data begins a new block.
  public static func compressionStream(appendingTo stream: ArchiveByteStream, flags: ArchiveFlags = [], threadCount: Int = 0) -> ArchiveByteStream? {
    guard let blocks = try? BlockReader(stream), blocks.algorithm.works, (try? stream.seek(toOffset: blocks.end, relativeTo: .start)) != nil else { return nil }; return .init(Compressor(blocks.algorithm, stream, blocks.blockSize, started: true))
  }
  public static func withCompressionStream<E>(appendingTo stream: ArchiveByteStream, flags: ArchiveFlags = [], threadCount: Int = 0, _ body: (ArchiveByteStream) throws -> E) throws -> E { try with(compressionStream(appendingTo: stream), body) }
  public static func decompressionStream(readingFrom stream: ArchiveByteStream, flags: ArchiveFlags = [], threadCount: Int = 0) -> ArchiveByteStream? {
    guard let head = try? stream.readAll(12), let (algorithm, _) = header(head) else { return nil }; return .init(Decompressor(algorithm, stream))
  }
  public static func withDecompressionStream<E>(readingFrom stream: ArchiveByteStream, flags: ArchiveFlags = [], threadCount: Int = 0, _ body: (ArchiveByteStream) throws -> E) throws -> E { try with(decompressionStream(readingFrom: stream), body) }
  public static func randomAccessDecompressionStream(readingFrom stream: ArchiveByteStream, allocationLimit: Int = .max, flags: ArchiveFlags = [], threadCount: Int = 0) -> ArchiveByteStream? { (try? BlockReader(stream)).map { .init($0) } }
  public static func withRandomAccessDecompressionStream<E>(readingFrom stream: ArchiveByteStream, allocationLimit: Int = .max, flags: ArchiveFlags = [], threadCount: Int = 0, _ body: (ArchiveByteStream) throws -> E) throws -> E { try with(randomAccessDecompressionStream(readingFrom: stream), body) }

  // Encryption isn't there yet, so these can't be made.
  public static func encryptionStream(appendingTo stream: ArchiveByteStream, encryptionContext: ArchiveEncryptionContext, flags: ArchiveFlags = [], threadCount: Int = 0) -> ArchiveByteStream? { nil }
  public static func encryptionStream(writingTo stream: ArchiveByteStream, encryptionContext: ArchiveEncryptionContext, flags: ArchiveFlags = [], threadCount: Int = 0) -> ArchiveByteStream? { nil }
  public static func decryptionStream(readingFrom stream: ArchiveByteStream, encryptionContext: ArchiveEncryptionContext, flags: ArchiveFlags = [], threadCount: Int = 0) -> ArchiveByteStream? { nil }
  public static func randomAccessDecryptionStream(readingFrom stream: ArchiveByteStream, encryptionContext: ArchiveEncryptionContext, allocationLimit: Int = .max, flags: ArchiveFlags = [], threadCount: Int = 0) -> ArchiveByteStream? { nil }

  /// Copies everything that is left of `input`.
  @discardableResult public static func process(readingFrom input: ArchiveByteStream, writingTo output: ArchiveByteStream) throws -> Int64 {
    let room = UnsafeMutableRawBufferPointer.allocate(byteCount: 1 << 16, alignment: 16); defer { room.deallocate() }; var all: Int64 = 0
    while true { let n = try input.read(into: room); if n <= 0 { return all }; try output.writeAll(UnsafeRawBufferPointer(rebasing: room[..<n])); all += Int64(n) }
  }
}

private final class File: ArchiveByteStreamProtocol {
  let fd: FileDescriptor, closes: Bool
  init(_ fd: FileDescriptor, _ closes: Bool) { self.fd = fd; self.closes = closes }
  func read(into buffer: UnsafeMutableRawBufferPointer) throws -> Int { try fd.read(into: buffer) }
  func read(into buffer: UnsafeMutableRawBufferPointer, atOffset offset: Int64) throws -> Int { try fd.read(fromAbsoluteOffset: offset, into: buffer) }
  func write(from buffer: UnsafeRawBufferPointer) throws -> Int { try fd.write(buffer) }
  func write(from buffer: UnsafeRawBufferPointer, atOffset offset: Int64) throws -> Int { try fd.write(toAbsoluteOffset: offset, buffer) }
  func seek(toOffset offset: Int64, relativeTo origin: FileDescriptor.SeekOrigin) throws -> Int64 { try fd.seek(offset: offset, from: origin) }
  func close() throws { if closes { try fd.close() } }
}

private final class Pipe: @unchecked Sendable {
  let capacity: Int, change = NSCondition(); var bytes: [UInt8] = [], start = 0, isWritten = false, isRead = false, isCancelled = false
  init(_ capacity: Int) { self.capacity = capacity }
}
private struct PipeEnd: ArchiveByteStreamProtocol {
  let pipe: Pipe, writes: Bool
  init(_ pipe: Pipe, writes: Bool) { self.pipe = pipe; self.writes = writes }
  func write(from buffer: UnsafeRawBufferPointer) throws -> Int {
    guard writes else { throw ArchiveError.ioError }; pipe.change.lock(); defer { pipe.change.unlock() }
    while pipe.bytes.count - pipe.start >= pipe.capacity, !pipe.isRead, !pipe.isCancelled { pipe.change.wait() }
    if pipe.isRead || pipe.isCancelled { throw ArchiveError.ioError }  // nobody will read it
    if pipe.start > 0 { pipe.bytes.removeFirst(pipe.start); pipe.start = 0 }
    let n = min(buffer.count, pipe.capacity - pipe.bytes.count); pipe.bytes += buffer[..<n]; pipe.change.broadcast(); return n
  }
  func read(into buffer: UnsafeMutableRawBufferPointer) throws -> Int {
    guard !writes else { throw ArchiveError.ioError }; pipe.change.lock(); defer { pipe.change.unlock() }
    while pipe.bytes.count == pipe.start, !pipe.isWritten, !pipe.isCancelled { pipe.change.wait() }; if pipe.isCancelled { throw ArchiveError.ioError }
    let n = min(buffer.count, pipe.bytes.count - pipe.start); pipe.bytes.withUnsafeBytes { buffer.copyMemory(from: UnsafeRawBufferPointer(rebasing: $0[pipe.start..<pipe.start + n])) }; pipe.start += n; pipe.change.broadcast(); return n
  }
  func cancel() { pipe.change.lock(); pipe.isCancelled = true; pipe.change.broadcast(); pipe.change.unlock() }
  func close() throws { pipe.change.lock(); if writes { pipe.isWritten = true } else { pipe.isRead = true }; pipe.change.broadcast(); pipe.change.unlock() }
}

// A compressed stream: "pbz" and a letter for the algorithm, the block size, and then for each block its size, its compressed size and
// its bytes. The numbers have 8 bytes, the highest first. A block that didn't get smaller is stored as it is.

private func bytes(_ v: UInt64) -> [UInt8] { (0..<8).map { UInt8(truncatingIfNeeded: v >> (56 - 8 * $0)) } }
private func number(_ b: some Collection<UInt8>) -> UInt64 { b.reduce(0) { $0 << 8 | UInt64($1) } }
private func header(_ b: [UInt8]) -> (ArchiveCompression, Int)? {
  guard b.count == 12, b.starts(with: Array("pbz".utf8)), let kind = ArchiveCompression(letter: b[3]), kind.works, let size = Int(exactly: number(b[4...])), size > 0 else { return nil }; return (kind, size)
}
private func sizes(_ b: [UInt8]) throws -> (raw: Int, packed: Int) { guard b.count == 16, let raw = Int(exactly: number(b[..<8])), let packed = Int(exactly: number(b[8...])), raw > 0, packed > 0, packed <= raw, raw <= 1 << 32 else { throw ArchiveError.invalidValue }; return (raw, packed) }
private func unpack(_ packed: [UInt8], _ raw: Int, _ kind: ArchiveCompression) throws -> [UInt8] {
  if packed.count == raw { return packed }; guard let algorithm = kind.algorithm, let room = malloc(raw) else { throw ArchiveError.invalidValue }; defer { free(room) }
  guard compression_decode_buffer(room.assumingMemoryBound(to: UInt8.self), raw, packed, packed.count, nil, algorithm.rawValue) == raw else { throw ArchiveError.invalidValue }; return Array(UnsafeRawBufferPointer(start: room, count: raw))
}
private final class Compressor: ArchiveByteStreamProtocol {
  let kind: ArchiveCompression, to: ArchiveByteStream, size: Int; var waiting: [UInt8] = [], isStarted: Bool, isCancelled = false
  init(_ kind: ArchiveCompression, _ to: ArchiveByteStream, _ size: Int, started: Bool) { self.kind = kind; self.to = to; self.size = size; isStarted = started }
  private func start() throws { if !isStarted { isStarted = true; try to.writeAll(Array("pbz".utf8) + [kind.letter] + bytes(UInt64(size))) } }
  private func block() throws {
    try start(); guard !waiting.isEmpty else { return }; var packed = waiting
    if let algorithm = kind.algorithm { var room = [UInt8](repeating: 0, count: waiting.count); let n = compression_encode_buffer(&room, room.count - 1, waiting, waiting.count, nil, algorithm.rawValue); if n > 0 { packed = Array(room[..<n]) } }
    try to.writeAll(bytes(UInt64(waiting.count)) + bytes(UInt64(packed.count))); try to.writeAll(packed); waiting.removeAll(keepingCapacity: true)
  }
  func write(from buffer: UnsafeRawBufferPointer) throws -> Int { var rest = buffer[...]; while !rest.isEmpty { let n = min(rest.count, size - waiting.count); waiting += rest.prefix(n); rest = rest.dropFirst(n); if waiting.count == size { try block() } }; return buffer.count }
  func cancel() { isCancelled = true }
  func close() throws { if !isCancelled { try block() } }
}
private final class Decompressor: ArchiveByteStreamProtocol {
  let kind: ArchiveCompression, from: ArchiveByteStream; var ready: [UInt8] = [], at = 0
  init(_ kind: ArchiveCompression, _ from: ArchiveByteStream) { self.kind = kind; self.from = from }
  func read(into buffer: UnsafeMutableRawBufferPointer) throws -> Int {
    var made = 0
    while made < buffer.count {
      if at == ready.count { let head = try from.readUp(to: 16); if head.isEmpty { break }; let (raw, packed) = try sizes(head); ready = try unpack(try from.readAll(packed), raw, kind); at = 0 }
      let n = min(buffer.count - made, ready.count - at); ready.withUnsafeBytes { UnsafeMutableRawBufferPointer(rebasing: buffer[made..<made + n]).copyMemory(from: UnsafeRawBufferPointer(rebasing: $0[at..<at + n])) }; at += n; made += n
    }
    return made
  }
}
/// Reads a compressed stream from any place, for which the stream below must be able to do the same.
private final class BlockReader: ArchiveByteStreamProtocol {
  let from: ArchiveByteStream, algorithm: ArchiveCompression, blockSize: Int; private(set) var end: Int64 = 12
  private var blocks: [(start: Int64, raw: Int, at: Int64, packed: Int)] = [], place: Int64 = 0, open: (index: Int, bytes: [UInt8])?
  init(_ from: ArchiveByteStream) throws {
    self.from = from; func bytes(_ n: Int, _ at: Int64) throws -> [UInt8] { try Self.bytes(from, n, at) }
    guard let (kind, size) = header(try bytes(12, 0)) else { throw ArchiveError.invalidValue }; algorithm = kind; blockSize = size; var raw: Int64 = 0
    while true { let head = try bytes(16, end); if head.isEmpty { break }; let one = try sizes(head); blocks.append((raw, one.raw, end + 16, one.packed)); raw += Int64(one.raw); end += 16 + Int64(one.packed) }
  }
  private static func bytes(_ from: ArchiveByteStream, _ n: Int, _ at: Int64) throws -> [UInt8] { var all = [UInt8](repeating: 0, count: n), done = 0; while done < n { let k = try all.withUnsafeMutableBytes { try from.read(into: UnsafeMutableRawBufferPointer(rebasing: $0[done...]), atOffset: at + Int64(done)) }; if k <= 0 { break }; done += k }; return Array(all[..<done]) }
  private var size: Int64 { blocks.last.map { $0.start + Int64($0.raw) } ?? 0 }
  func read(into buffer: UnsafeMutableRawBufferPointer, atOffset offset: Int64) throws -> Int {
    guard offset >= 0 else { throw ArchiveError.invalidValue }; var made = 0
    while made < buffer.count, offset + Int64(made) < size {
      let at = offset + Int64(made); var low = 0, high = blocks.count - 1; while low < high { let middle = (low + high + 1) / 2; if blocks[middle].start <= at { low = middle } else { high = middle - 1 } }
      let block = blocks[low]; if open?.index != low { let packed = try Self.bytes(from, block.packed, block.at); guard packed.count == block.packed else { throw ArchiveError.ioError }; open = (low, try unpack(packed, block.raw, algorithm)) }
      let inside = Int(at - block.start), n = min(buffer.count - made, block.raw - inside); open!.bytes.withUnsafeBytes { UnsafeMutableRawBufferPointer(rebasing: buffer[made..<made + n]).copyMemory(from: UnsafeRawBufferPointer(rebasing: $0[inside..<inside + n])) }; made += n
    }
    return made
  }
  func read(into buffer: UnsafeMutableRawBufferPointer) throws -> Int { let n = try read(into: buffer, atOffset: place); place += Int64(n); return n }
  func seek(toOffset offset: Int64, relativeTo origin: FileDescriptor.SeekOrigin) throws -> Int64 { let new = offset + (origin == .start ? 0 : origin == .end ? size : place); guard new >= 0 else { throw ArchiveError.invalidValue }; place = new; return new }
}
