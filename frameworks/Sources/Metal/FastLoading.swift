internal import Compression
import Dispatch
import Foundation

// Loading files straight into buffers and textures. Command buffers of a queue run in order here, so barriers hold by themselves. Files that were packed with MTLIOCompressionContext can be read back, but not Apple's own packed files, whose format isn't documented.

public enum MTLIOPriority: Int, Sendable { case high = 0, normal, low }
public enum MTLIOCommandQueueType: Int, Sendable { case concurrent = 0, serial }
public enum MTLIOStatus: Int, Sendable { case pending = 0, cancelled, error, complete }
public enum MTLIOCompressionMethod: Int, Sendable {
  case zlib = 0, lzfse, lz4, lzma, lzBitmap
  fileprivate var algorithm: compression_algorithm { switch self { case .zlib: COMPRESSION_ZLIB; case .lzfse: COMPRESSION_LZFSE; case .lz4: COMPRESSION_LZ4; case .lzma: COMPRESSION_LZMA; case .lzBitmap: COMPRESSION_LZBITMAP } }
}
public enum MTLIOCompressionStatus: Int, Sendable { case complete = 0, error }
public let MTLIOErrorDomain = "MTLIOErrorDomain"
public struct MTLIOError: Error, CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable { case urlInvalid = 1, `internal` = 2 }
  public let code: Code, text: String
  public init(_ code: Code, userInfo: [String: Any] = [:]) { self.code = code; text = userInfo[NSLocalizedDescriptionKey] as? String ?? "" }
  init(_ code: Code, _ text: String) { self.code = code; self.text = text }
  public static var errorDomain: String { MTLIOErrorDomain }
  public var errorCode: Int { code.rawValue }
  public var errorUserInfo: [String: Any] { [NSLocalizedDescriptionKey: text] }
  public static var urlInvalid: Code { .urlInvalid }
  public static var `internal`: Code { .internal }
}
public protocol MTLIOFileHandle: NSObjectProtocol, Sendable { var label: String? { get set } }
public protocol MTLIOScratchBuffer: NSObjectProtocol { var buffer: any MTLBuffer { get } }
public protocol MTLIOScratchBufferAllocator: NSObjectProtocol { func makeScratchBuffer(minimumSize: Int) -> (any MTLIOScratchBuffer)? }
open class MTLIOCommandQueueDescriptor: NSObject, NSCopying {
  open var maxCommandBufferCount = 64, maxCommandsInFlight = 0, priority = MTLIOPriority.normal, type = MTLIOCommandQueueType.concurrent, scratchBufferAllocator: (any MTLIOScratchBufferAllocator)?
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); c.maxCommandBufferCount = maxCommandBufferCount; c.maxCommandsInFlight = maxCommandsInFlight; c.priority = priority; c.type = type; c.scratchBufferAllocator = scratchBufferAllocator; return c }
}
public typealias MTLIOCommandBufferHandler = @Sendable (any MTLIOCommandBuffer) -> Void
public protocol MTLIOCommandQueue: NSObjectProtocol, Sendable {
  var label: String? { get set }
  func enqueueBarrier()
  func makeCommandBuffer() -> any MTLIOCommandBuffer
  func makeCommandBufferWithUnretainedReferences() -> any MTLIOCommandBuffer
}
public protocol MTLIOCommandBuffer: NSObjectProtocol {
  var label: String? { get set }
  var status: MTLIOStatus { get }
  var error: (any Error)? { get }
  func load(_ buffer: any MTLBuffer, offset: Int, size: Int, sourceHandle: any MTLIOFileHandle, sourceHandleOffset: Int)
  func load(_ texture: any MTLTexture, slice: Int, level: Int, size: MTLSize, sourceBytesPerRow: Int, sourceBytesPerImage: Int, destinationOrigin: MTLOrigin, sourceHandle: any MTLIOFileHandle, sourceHandleOffset: Int)
  func loadBytes(_ pointer: UnsafeMutableRawPointer, size: Int, sourceHandle: any MTLIOFileHandle, sourceHandleOffset: Int)
  func copyStatus(buffer: any MTLBuffer, offset: Int)
  func addBarrier()
  func addCompletedHandler(_ block: @escaping MTLIOCommandBufferHandler)
  func enqueue()
  func commit()
  func tryCancel()
  func waitUntilCompleted()
  func signalEvent(_ event: any MTLSharedEvent, value: UInt64)
  func waitForEvent(_ event: any MTLSharedEvent, value: UInt64)
  func pushDebugGroup(_ string: String)
  func popDebugGroup()
}
extension MTLIOCommandBuffer { public func completed() async { let me = Unchecked(self); await withCheckedContinuation { c in me.value.addCompletedHandler { _ in c.resume() } } } }
extension MTLDevice {
  public func makeIOFileHandle(url: URL) throws -> any MTLIOFileHandle { try LoadedFile(url, nil) }
  public func makeIOFileHandle(url: URL, compressionMethod: MTLIOCompressionMethod) throws -> any MTLIOFileHandle { try LoadedFile(url, compressionMethod) }
  public func makeIOCommandQueue(descriptor: MTLIOCommandQueueDescriptor) throws -> any MTLIOCommandQueue { LoadQueue(descriptor.priority) }
}

final class LoadedFile: NSObject, MTLIOFileHandle, @unchecked Sendable {
  var label: String?
  private let file: FileHandle, pack: Pack?, lock = NSLock(); private var last: (Int, [UInt8])?
  init(_ url: URL, _ method: MTLIOCompressionMethod?) throws {
    guard url.isFileURL, let f = try? FileHandle(forReadingFrom: url) else { throw MTLIOError(.urlInvalid, "The file at \(url.path) can't be opened.") }
    file = f; pack = try method.map { try Pack(f, $0) }
  }
  deinit { try? file.close() }
  private func plain(_ at: Int, _ n: Int) throws -> Data {
    try file.seek(toOffset: UInt64(at)); guard let d = try file.read(upToCount: n), d.count == n else { throw MTLIOError(.internal, "The file ends before what should be loaded.") }; return d
  }
  func read(_ at: Int, _ n: Int, to: UnsafeMutableRawPointer) throws {
    guard n > 0 else { return }; guard at >= 0 else { throw MTLIOError(.internal, "The place in the file is negative.") }
    try lock.withLock {
      guard let pack else { try plain(at, n).copyBytes(to: UnsafeMutableRawBufferPointer(start: to, count: n)); return }
      var done = 0
      while done < n {
        let i = (at + done) / pack.chunk, skip = (at + done) % pack.chunk; guard i < pack.places.count - 1 else { throw MTLIOError(.internal, "The file ends before what should be loaded.") }
        if last?.0 != i {
          let d = try plain(pack.places[i], pack.places[i + 1] - pack.places[i]); var out = [UInt8](repeating: 0, count: pack.chunk)
          let got = d.withUnsafeBytes { compression_decode_buffer(&out, pack.chunk, $0.bindMemory(to: UInt8.self).baseAddress!, d.count, nil, pack.method.algorithm) }
          guard got > 0 else { throw MTLIOError(.internal, "The file isn't packed the way it was opened.") }; out.removeLast(pack.chunk - got); last = (i, out)
        }
        let bytes = last!.1, k = min(n - done, bytes.count - skip); guard k > 0 else { throw MTLIOError(.internal, "The file ends before what should be loaded.") }
        bytes.withUnsafeBytes { memcpy(to + done, $0.baseAddress! + skip, k) }; done += k
      }
    }
  }
}
/// Where the chunks of a packed file lie: "TSMTLIO1", the method, the size of a chunk, how many there are, the length of each, and then the chunks
private struct Pack {
  static let mark = Data("TSMTLIO1".utf8)
  let method: MTLIOCompressionMethod, chunk: Int, places: [Int]
  init(_ f: FileHandle, _ m: MTLIOCompressionMethod) throws {
    func numbers(_ n: Int) throws -> [Int] { guard n >= 0, n < 1 << 32, let d = try f.read(upToCount: n * 8), d.count == n * 8 else { throw MTLIOError(.internal, "The packed file is cut off.") }; return (0..<n).map { i in d.withUnsafeBytes { Int($0.loadUnaligned(fromByteOffset: i * 8, as: Int64.self)) } } }
    guard try f.read(upToCount: 8) == Self.mark else { throw MTLIOError(.internal, "Only files that MTLIOCompressionContext wrote on this system can be read.") }
    let head = try numbers(3); guard head[0] == m.rawValue, head[1] > 0 else { throw MTLIOError(.internal, "The file was packed with another method.") }
    var at = 32 + head[2] * 8, all = [at]; for n in try numbers(head[2]) { at += n; all.append(at) }; method = m; chunk = head[1]; places = all
  }
}
final class LoadQueue: NSObject, MTLIOCommandQueue, @unchecked Sendable {
  var label: String?
  let queue: DispatchQueue
  init(_ p: MTLIOPriority) { queue = DispatchQueue(label: "Metal loading", qos: p == .high ? .userInitiated : p == .low ? .utility : .default) }
  func enqueueBarrier() {}
  func makeCommandBuffer() -> any MTLIOCommandBuffer { LoadBuffer(self) }
  func makeCommandBufferWithUnretainedReferences() -> any MTLIOCommandBuffer { LoadBuffer(self) }
}
final class LoadBuffer: NSObject, MTLIOCommandBuffer, @unchecked Sendable {
  var label: String?
  private let queue: LoadQueue, lock = NSLock(), over = DispatchGroup()
  private var commands: [() throws -> Void] = [], handlers: [MTLIOCommandBufferHandler] = [], state = MTLIOStatus.pending, trouble: (any Error)?, cancelled = false, committed = false
  init(_ q: LoadQueue) { queue = q; super.init(); over.enter() }
  deinit { if !committed { over.leave() } }
  var status: MTLIOStatus { lock.withLock { state } }
  var error: (any Error)? { lock.withLock { trouble } }
  private func add(_ c: @escaping () throws -> Void) { precondition(!committed, "The command buffer was committed already."); commands.append(c) }
  private func file(_ h: any MTLIOFileHandle) -> LoadedFile { guard let f = h as? LoadedFile else { fatalError("The file handle comes from another device.") }; return f }
  func load(_ buffer: any MTLBuffer, offset: Int, size: Int, sourceHandle: any MTLIOFileHandle, sourceHandleOffset: Int) {
    precondition(offset >= 0 && size >= 0 && offset + size <= buffer.length, "The buffer is too small for what should be loaded."); let f = file(sourceHandle); add { try f.read(sourceHandleOffset, size, to: buffer.contents() + offset) }
  }
  func load(_ texture: any MTLTexture, slice: Int, level: Int, size: MTLSize, sourceBytesPerRow: Int, sourceBytesPerImage: Int, destinationOrigin: MTLOrigin, sourceHandle: any MTLIOFileHandle, sourceHandleOffset: Int) {
    let f = file(sourceHandle), row = sourceBytesPerRow, image = sourceBytesPerImage > 0 ? sourceBytesPerImage : row * size.height, n = image * size.depth
    add {
      let p = UnsafeMutableRawPointer.allocate(byteCount: max(1, n), alignment: 16); defer { p.deallocate() }; try f.read(sourceHandleOffset, n, to: p)
      texture.replace(region: MTLRegion(origin: destinationOrigin, size: size), mipmapLevel: level, slice: slice, withBytes: p, bytesPerRow: row, bytesPerImage: image)
    }
  }
  func loadBytes(_ pointer: UnsafeMutableRawPointer, size: Int, sourceHandle: any MTLIOFileHandle, sourceHandleOffset: Int) { let f = file(sourceHandle); add { try f.read(sourceHandleOffset, size, to: pointer) } }
  func copyStatus(buffer: any MTLBuffer, offset: Int) { lock.withLock { statusTo.append((buffer, offset)) } }
  private var statusTo: [(any MTLBuffer, Int)] = [], signals: [(any MTLSharedEvent, UInt64)] = []
  func addBarrier() {}
  func addCompletedHandler(_ block: @escaping MTLIOCommandBufferHandler) { if lock.withLock({ () -> Bool in if state == .pending { handlers.append(block); return false }; return true }) { block(self) } }  // completed() can ask after the end
  func enqueue() {}
  func commit() {
    precondition(!committed, "The command buffer was committed already."); committed = true
    queue.queue.async { [self] in
      var end = MTLIOStatus.complete, why: (any Error)?
      for c in commands { if lock.withLock({ cancelled }) { end = .cancelled; break }; do { try c() } catch { end = .error; why = error; break } }
      commands = []; let after = lock.withLock { state = end; trouble = why; return (handlers, statusTo, signals) }
      for (b, at) in after.1 { b.contents().storeBytes(of: end.rawValue, toByteOffset: at, as: Int.self) }
      for (e, v) in after.2 where e.signaledValue < v { e.signaledValue = v }  // whoever waits must not wait forever after an error
      for h in after.0 { h(self) }; over.leave()
    }
  }
  func tryCancel() { lock.withLock { cancelled = true } }
  func waitUntilCompleted() { over.wait() }
  func signalEvent(_ event: any MTLSharedEvent, value: UInt64) { add { [self] in event.signaledValue = value; lock.withLock { signals.removeAll { $0.0 === event && $0.1 <= value } } }; signals.append((event, value)) }
  func waitForEvent(_ event: any MTLSharedEvent, value: UInt64) { add { while !event.wait(untilSignaledValue: value, timeoutMS: 1000) {} } }
  func pushDebugGroup(_ string: String) {}
  func popDebugGroup() {}
}

// MARK: Packing files

public typealias MTLIOCompressionContext = UnsafeMutableRawPointer
private final class Packer {
  let path: String, method: MTLIOCompressionMethod, chunk: Int; var waiting = Data(), sizes: [Int] = [], packed = Data(), broken = false
  init(_ p: String, _ m: MTLIOCompressionMethod, _ c: Int) { path = p; method = m; chunk = c }
  func pack(_ d: Data) {
    var out = [UInt8](repeating: 0, count: d.count * 2 + 4096); let n = d.withUnsafeBytes { compression_encode_buffer(&out, out.count, $0.bindMemory(to: UInt8.self).baseAddress!, d.count, nil, method.algorithm) }
    if n == 0 { broken = true } else { sizes.append(n); packed.append(contentsOf: out[..<n]) }
  }
}
public func MTLIOCompressionContextDefaultChunkSize() -> Int { 65536 }
public func MTLIOCreateCompressionContext(_ path: String, _ type: MTLIOCompressionMethod, _ chunkSize: Int) -> MTLIOCompressionContext? {
  // LZ4, LZFSE and LZBitmap can't be written here.
  let trial = Packer(path, type, max(1, chunkSize)); trial.pack(Data(repeating: 7, count: 64)); guard chunkSize > 0, !trial.broken, FileManager.default.createFile(atPath: path, contents: nil) else { return nil }
  return Unmanaged.passRetained(Packer(path, type, chunkSize)).toOpaque()
}
public func MTLIOCompressionContextAppendData(_ context: MTLIOCompressionContext, _ data: UnsafeRawPointer, _ size: Int) {
  let p = Unmanaged<Packer>.fromOpaque(context).takeUnretainedValue(); p.waiting.append(data.assumingMemoryBound(to: UInt8.self), count: size)
  var at = 0; while p.waiting.count - at >= p.chunk { p.pack(p.waiting.subdata(in: at..<at + p.chunk)); at += p.chunk }; if at > 0 { p.waiting = p.waiting.subdata(in: at..<p.waiting.count) }
}
@discardableResult public func MTLIOFlushAndDestroyCompressionContext(_ context: MTLIOCompressionContext) -> MTLIOCompressionStatus {
  let p = Unmanaged<Packer>.fromOpaque(context).takeRetainedValue(); if !p.waiting.isEmpty { p.pack(p.waiting) }; guard !p.broken else { return .error }
  var d = Pack.mark; for n in [p.method.rawValue, p.chunk, p.sizes.count] + p.sizes { withUnsafeBytes(of: Int64(n)) { d.append(contentsOf: $0) } }; d.append(p.packed)
  return (try? d.write(to: URL(fileURLWithPath: p.path))) == nil ? .error : .complete
}
