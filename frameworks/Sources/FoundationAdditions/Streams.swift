import Dispatch
import Foundation

// Stream.getBoundStreams: what is written to one stream can be read from the other.

private final class BoundBuffer: @unchecked Sendable {
  let lock = NSCondition(), capacity: Int
  var bytes: [UInt8], start = 0, count = 0, writerIsDone = false, readerIsDone = false
  weak var input: BoundInput?, output: BoundOutput?
  init(_ capacity: Int) { self.capacity = max(capacity, 1); bytes = [UInt8](repeating: 0, count: self.capacity) }
  func with<T>(_ body: () -> T) -> T { lock.lock(); defer { lock.unlock() }; return body() }
}

/// Calls a stream's delegate from the run loop that the app chose. One event of a kind waits at a time.
private final class Events: @unchecked Sendable {
  private let lock = NSLock()
  private var loops: [(loop: RunLoop, mode: RunLoop.Mode)] = [], waiting: Stream.Event = []
  func add(_ loop: RunLoop, _ mode: RunLoop.Mode) { lock.withLock { loops.append((loop, mode)) } }
  func remove(_ loop: RunLoop, _ mode: RunLoop.Mode) { lock.withLock { loops.removeAll { $0.loop === loop && $0.mode == mode } } }
  /// `stillTrue` is asked again when the event is delivered.
  func send(_ event: Stream.Event, _ stream: Stream, _ stillTrue: @escaping () -> Bool = { true }) {
    let places = lock.withLock { () -> [(loop: RunLoop, mode: RunLoop.Mode)] in
      guard !loops.isEmpty, !waiting.contains(event) else { return [] }
      waiting.insert(event)
      return loops
    }
    guard let first = places.first else { return }
    nonisolated(unsafe) let stream = stream, stillTrue = stillTrue
    let deliver: @Sendable () -> Void = { [self] in
      lock.withLock { _ = waiting.remove(event) }
      if stillTrue() { stream.delegate?.stream(stream, handle: event) }
    }
    if first.loop === RunLoop.main { return DispatchQueue.main.async(execute: deliver) }
    let timer = Timer(timeInterval: 0, repeats: false) { _ in deliver() }
    for place in Set(places.filter { $0.loop === first.loop }.map(\.mode)) { first.loop.add(timer, forMode: place) }
  }
}

private final class BoundInput: InputStream {
  let shared: BoundBuffer, events = Events()
  var status = Stream.Status.notOpen
  private weak var receiver: (any StreamDelegate)?
  init(_ shared: BoundBuffer) { self.shared = shared; super.init(data: Data()) }
  deinit { shared.with { shared.readerIsDone = true; shared.lock.broadcast() } }
  override var delegate: (any StreamDelegate)? { get { receiver } set { receiver = newValue } }
  override var streamStatus: Stream.Status { shared.with { status } }
  override var streamError: Error? { nil }
  override var hasBytesAvailable: Bool { shared.with { status == .open && shared.count > 0 } }
  override func getBuffer(_ buffer: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>, length: UnsafeMutablePointer<Int>) -> Bool { false }
  override func schedule(in loop: RunLoop, forMode mode: RunLoop.Mode) { events.add(loop, mode); if streamStatus == .open { tell() } }
  override func remove(from loop: RunLoop, forMode mode: RunLoop.Mode) { events.remove(loop, mode) }
  override func open() {
    guard shared.with({ () -> Bool in guard status == .notOpen else { return false }; status = .open; return true }) else { return }
    events.send(.openCompleted, self); tell()
  }
  override func close() {
    shared.with { status = .closed; shared.readerIsDone = true; shared.lock.broadcast() }
    shared.output?.tell()
  }
  func tell() {
    let (hasBytes, isOver) = shared.with { (status == .open && shared.count > 0, status == .open && shared.count == 0 && shared.writerIsDone) }
    if hasBytes { events.send(.hasBytesAvailable, self) { [weak self] in self?.hasBytesAvailable ?? false } }
    if isOver { events.send(.endEncountered, self) }
  }
  /// Waits for at least one byte. 0 is the end.
  override func read(_ buffer: UnsafeMutablePointer<UInt8>, maxLength: Int) -> Int {
    let n = shared.with { () -> Int in
      while status == .open, shared.count == 0, !shared.writerIsDone { shared.lock.wait() }
      guard status == .open else { return status == .atEnd ? 0 : -1 }
      let n = min(maxLength, shared.count)
      if n == 0 { if maxLength > 0 { status = .atEnd }; return 0 }
      for i in 0..<n { buffer[i] = shared.bytes[(shared.start + i) % shared.capacity] }
      shared.start = (shared.start + n) % shared.capacity; shared.count -= n
      shared.lock.broadcast()
      return n
    }
    if n > 0 { shared.output?.tell(); tell() }
    return n
  }
}

private final class BoundOutput: OutputStream {
  let shared: BoundBuffer, events = Events()
  var status = Stream.Status.notOpen
  private weak var receiver: (any StreamDelegate)?
  init(_ shared: BoundBuffer) { self.shared = shared; super.init(toMemory: ()) }
  required init(toMemory: ()) { shared = BoundBuffer(1); super.init(toMemory: ()) }
  deinit { shared.with { shared.writerIsDone = true; shared.lock.broadcast() }; shared.input?.tell() }
  override var delegate: (any StreamDelegate)? { get { receiver } set { receiver = newValue } }
  override var streamStatus: Stream.Status { shared.with { status } }
  override var streamError: Error? { shared.with { status == .error } ? NSError(domain: NSPOSIXErrorDomain, code: Int(EPIPE)) : nil }
  override var hasSpaceAvailable: Bool { shared.with { status == .open && shared.count < shared.capacity } }
  override func schedule(in loop: RunLoop, forMode mode: RunLoop.Mode) { events.add(loop, mode); if streamStatus == .open { tell() } }
  override func remove(from loop: RunLoop, forMode mode: RunLoop.Mode) { events.remove(loop, mode) }
  override func open() {
    guard shared.with({ () -> Bool in guard status == .notOpen else { return false }; status = .open; return true }) else { return }
    events.send(.openCompleted, self); tell()
  }
  override func close() {
    shared.with { status = .closed; shared.writerIsDone = true; shared.lock.broadcast() }
    shared.input?.tell()
  }
  func tell() {
    if shared.with({ status == .open && shared.readerIsDone }) { shared.with { status = .error }; return events.send(.errorOccurred, self) }
    if hasSpaceAvailable { events.send(.hasSpaceAvailable, self) { [weak self] in self?.hasSpaceAvailable ?? false } }
  }
  /// Waits for room, then takes as much as fits. -1 if nobody can read it any more.
  override func write(_ buffer: UnsafePointer<UInt8>, maxLength: Int) -> Int {
    let n = shared.with { () -> Int in
      while status == .open, shared.count == shared.capacity, !shared.readerIsDone { shared.lock.wait() }
      guard status == .open else { return -1 }
      guard !shared.readerIsDone else { status = .error; return -1 }
      let n = min(maxLength, shared.capacity - shared.count), end = shared.start + shared.count
      for i in 0..<max(n, 0) { shared.bytes[(end + i) % shared.capacity] = buffer[i] }
      shared.count += n
      shared.lock.broadcast()
      return n
    }
    if n > 0 { shared.input?.tell(); tell() }
    return n
  }
}

extension Stream {
  public class func getBoundStreams(withBufferSize bufferSize: Int, inputStream: UnsafeMutablePointer<InputStream?>?, outputStream: UnsafeMutablePointer<OutputStream?>?) {
    let shared = BoundBuffer(bufferSize), input = BoundInput(shared), output = BoundOutput(shared)
    shared.input = input; shared.output = output
    inputStream?.pointee = input; outputStream?.pointee = output
  }
}

// MARK: streamError
// Linux Foundation stops the program when streamError is read and there is no error. An extension cannot override it, so
// the getter in the class's method table is replaced when this library is loaded.
extension InputStream {
  @_silgen_name("$s10Foundation11InputStreamC11streamErrors0E0_pSgvg") private func foundationsError() -> (any Error)?
  @_silgen_name("tapsim_input_stream_error") public func _safeError() -> (any Error)? { streamStatus == .error ? foundationsError() : nil }
}
extension OutputStream {
  @_silgen_name("$s10Foundation12OutputStreamC11streamErrors0E0_pSgvg") private func foundationsError() -> (any Error)?
  @_silgen_name("tapsim_output_stream_error") public func _safeError() -> (any Error)? { streamStatus == .error ? foundationsError() : nil }
}
@_cdecl("tapsim_fix_streams") func fixStreams() {
  for (type, name, better) in [(InputStream.self as AnyClass, "$s10Foundation11InputStreamC11streamErrors0E0_pSgvg", "tapsim_input_stream_error"), (OutputStream.self as AnyClass, "$s10Foundation12OutputStreamC11streamErrors0E0_pSgvg", "tapsim_output_stream_error")] {
    guard let old = dlsym(nil, name), let new = dlsym(nil, better) else { continue }
    let metadata = unsafeBitCast(type, to: UnsafeMutableRawPointer.self)
    let size = Int(metadata.load(fromByteOffset: 32, as: UInt32.self)) - Int(metadata.load(fromByteOffset: 36, as: UInt32.self))
    guard size > 0, size < 1 << 16 else { continue }
    for offset in stride(from: 40, to: size, by: 8) where metadata.load(fromByteOffset: offset, as: UnsafeMutableRawPointer?.self) == old {
      let place = metadata + offset, page = UnsafeMutableRawPointer(bitPattern: Int(bitPattern: place) & ~(Int(getpagesize()) - 1))!
      guard mprotect(page, Int(getpagesize()), PROT_READ | PROT_WRITE) == 0 else { continue }
      place.storeBytes(of: new, as: UnsafeMutableRawPointer.self)
    }
  }
}
