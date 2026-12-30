@_exported import Compression
import Foundation

// Swift's own way to compress piece by piece, on top of the C stream.

public enum Algorithm: CaseIterable, Hashable, Sendable {
  case lz4, zlib, lzma, lzfse, brotli, lzbitmap
  public var rawValue: compression_algorithm {
    switch self { case .lz4: COMPRESSION_LZ4; case .zlib: COMPRESSION_ZLIB; case .lzma: COMPRESSION_LZMA; case .lzfse: COMPRESSION_LZFSE; case .brotli: COMPRESSION_BROTLI; case .lzbitmap: COMPRESSION_LZBITMAP }
  }
  public init?(rawValue: compression_algorithm) { guard let one = Self.allCases.first(where: { $0.rawValue == rawValue }) else { return nil }; self = one }
}
public enum FilterOperation: Sendable { case compress, decompress }
public enum FilterError: Error, Sendable { case invalidState, invalidData }

private final class Stream {
  private var stream: compression_stream, buffer: UnsafeMutableBufferPointer<UInt8>
  private(set) var isDone = false
  init(_ operation: FilterOperation, _ algorithm: Algorithm, _ capacity: Int) throws {
    buffer = .allocate(capacity: max(capacity, 1))
    stream = compression_stream(dst_ptr: buffer.baseAddress!, dst_size: 0, src_ptr: UnsafePointer(buffer.baseAddress!), src_size: 0, state: nil)
    guard compression_stream_init(&stream, operation == .compress ? COMPRESSION_STREAM_ENCODE : COMPRESSION_STREAM_DECODE, algorithm.rawValue) == COMPRESSION_STATUS_OK else { throw FilterError.invalidState }  // deinit still runs
  }
  deinit { compression_stream_destroy(&stream); buffer.deallocate() }
  /// Gives `out` everything that `data` leads to.
  func process(_ data: Data, last: Bool, _ out: (Data) throws -> Void) throws {
    if isDone { return }
    try data.withUnsafeBytes { bytes in
      if let start = bytes.bindMemory(to: UInt8.self).baseAddress { stream.src_ptr = start }
      stream.src_size = bytes.count
      while true {
        stream.dst_ptr = buffer.baseAddress!; stream.dst_size = buffer.count
        let before = stream.src_size, status = compression_stream_process(&stream, last ? Int32(COMPRESSION_STREAM_FINALIZE.rawValue) : 0), made = buffer.count - stream.dst_size
        guard status != COMPRESSION_STATUS_ERROR else { throw FilterError.invalidData }
        if made > 0 { try out(Data(bytes: buffer.baseAddress!, count: made)) }
        if status == COMPRESSION_STATUS_END { isDone = true; return }
        if made == 0, stream.src_size == before || stream.src_size == 0 { if last { throw FilterError.invalidData }; return }  // it wants more than there is
      }
    }
  }
}

/// Hands on what it makes of the data written to it, and nil at the end.
public class OutputFilter {
  private var stream: Stream?
  private let write: (Data?) throws -> Void
  public init(_ operation: FilterOperation, using algorithm: Algorithm, bufferCapacity: Int = 65536, writingTo writeBlock: @escaping (Data?) throws -> Void) throws { stream = try Stream(operation, algorithm, bufferCapacity); write = writeBlock }
  public func write<D: DataProtocol>(_ data: D?) throws {
    guard let data, !data.isEmpty else { return try finalize() }
    guard let stream else { throw FilterError.invalidState }
    try stream.process(Data(data), last: false) { try write($0) }
  }
  public func finalize() throws {
    guard let stream else { return }
    self.stream = nil
    try stream.process(Data(), last: true) { try write($0) }
    try write(nil)
  }
}

/// Asks for data when somebody reads from it.
public class InputFilter<D: DataProtocol> {
  private var stream: Stream?, ready = Data()
  private let capacity: Int, read: (Int) throws -> D?
  public init(_ operation: FilterOperation, using algorithm: Algorithm, bufferCapacity: Int = 65536, readingFrom readBlock: @escaping (Int) throws -> D?) throws { stream = try Stream(operation, algorithm, bufferCapacity); capacity = bufferCapacity; read = readBlock }
  /// At most `count` bytes, and nil at the end.
  public func readData(ofLength count: Int) throws -> Data? {
    precondition(count > 0)
    while ready.count < count, let stream {
      let more = try read(capacity), isLast = more?.isEmpty ?? true
      try stream.process(more.map { Data($0) } ?? Data(), last: isLast) { ready.append($0) }
      if isLast || stream.isDone { self.stream = nil }
    }
    guard !ready.isEmpty else { return nil }
    let piece = Data(ready.prefix(count)); ready = Data(ready.dropFirst(count))
    return piece
  }
}
