import Dispatch
import Foundation
import Glibc

// Streams over sockets. libFoundation leaves them to CFNetwork, which Linux doesn't have, so they are made here with its
// functions for streams of one's own. Each direction has its own copy of the socket and its own CFSocket for the run loop.

private typealias Made = UnsafeMutableRawPointer

/// One connection, shared by its two streams.
private final class Connection: @unchecked Sendable {
  enum State { case idle, connecting, open, failed(Int32) }
  let lock = NSCondition(), host: String?, port: UInt32
  private(set) var state = State.idle, native: Int32
  var closesNative: Bool
  private var waiting: [() -> Void] = []
  init(native: Int32) { host = nil; port = 0; self.native = native; closesNative = false; state = .open }
  init(host: String, port: UInt32) { self.host = host; self.port = port; native = -1; closesNative = true }
  deinit { if closesNative, native >= 0 { close(native) } }
  /// Starts connecting unless that has happened, and calls back once it is over. Returns false if it is over already.
  func start(_ done: @escaping () -> Void) -> Bool {
    lock.lock(); defer { lock.unlock() }
    switch state {
    case .open, .failed: return false
    case .connecting: waiting.append(done); return true
    case .idle: state = .connecting; waiting.append(done); Thread.detachNewThread { [self] in connectNow() }; return true
    }
  }
  /// Waits until the connection is there or has failed.
  func wait() -> Int32 {
    lock.lock(); defer { lock.unlock() }
    while case .connecting = state { lock.wait() }
    if case .failed(let error) = state { return error }; return 0
  }
  private func connectNow() {
    var hints = addrinfo(), list: UnsafeMutablePointer<addrinfo>?, error: Int32 = EHOSTUNREACH, socket: Int32 = -1
    hints.ai_socktype = Int32(SOCK_STREAM.rawValue)
    if getaddrinfo(host, String(port), &hints, &list) == 0 {
      var next = list
      while let at = next?.pointee, socket < 0 {
        next = at.ai_next
        let tried = Glibc.socket(at.ai_family, at.ai_socktype | Int32(SOCK_CLOEXEC.rawValue), at.ai_protocol); guard tried >= 0 else { error = errno; continue }
        if connect(tried, at.ai_addr, at.ai_addrlen) == 0 { socket = tried } else { error = errno; close(tried) }
      }
      freeaddrinfo(list)
    }
    lock.lock(); native = socket; state = socket >= 0 ? .open : .failed(error); let calls = waiting; waiting = []; lock.broadcast(); lock.unlock()
    for call in calls { call() }
  }
}

/// One direction of a connection.
private final class End: @unchecked Sendable {
  let connection: Connection, reads: Bool, lock = NSRecursiveLock()
  var fd: Int32 = -1, socket: CFSocket?, source: CFRunLoopSource?, loops: [(CFRunLoop, CFRunLoopMode)] = [], stream: Made?, closed = false
  init(_ connection: Connection, reads: Bool) { self.connection = connection; self.reads = reads }
  func ready() -> Bool {
    lock.lock(); defer { lock.unlock() }
    if fd < 0, !closed { fd = fcntl(connection.native, F_DUPFD_CLOEXEC, 0) }
    return fd >= 0
  }
  func poll(_ timeout: Int32) -> Bool { var one = pollfd(fd: fd, events: Int16(reads ? POLLIN : POLLOUT), revents: 0); return Glibc.poll(&one, 1, timeout) > 0 }
  /// Watches the socket on every run loop that the stream is scheduled on.
  func watch() {
    lock.lock(); defer { lock.unlock() }
    guard !closed, ready(), !loops.isEmpty else { return }
    if socket == nil {
      let type: CFSocketCallBackType = reads ? .readCallBack : .writeCallBack
      socket = CFSocketCreateWithNative(nil, fd, type.rawValue, { [weak self] _, _, _, _, _ in self?.signal() }, nil)
      CFSocketSetSocketFlags(socket, 0)
      source = CFSocketCreateRunLoopSource(nil, socket, 0)
    }
    for (loop, mode) in loops { CFRunLoopAddSource(loop, source, mode) }
    CFSocketEnableCallBacks(socket, (reads ? CFSocketCallBackType.readCallBack : .writeCallBack).rawValue)
  }
  func signal() {
    guard let stream, !closed else { return }
    if !reads { writeSignal(stream, CFStreamEventType.canAcceptBytes.rawValue, nil); return }
    var byte: UInt8 = 0
    let n = recv(fd, &byte, 1, Int32(MSG_PEEK | MSG_DONTWAIT))
    if n > 0 { readSignal(stream, CFStreamEventType.hasBytesAvailable.rawValue, nil) } else if n == 0 { readSignal(stream, CFStreamEventType.endEncountered.rawValue, nil) }
    else if errno != EAGAIN { let error = makeError(errno); readSignal(stream, CFStreamEventType.errorOccurred.rawValue, error); releaseError(error) }
  }
  /// Tells the stream how connecting went.
  func opened() {
    let failed = connection.wait(); guard let stream, !closed else { return }
    let signal = reads ? readSignal : writeSignal
    if failed != 0 { let error = makeError(failed); signal(stream, CFStreamEventType.errorOccurred.rawValue, error); releaseError(error); return }
    signal(stream, CFStreamEventType.openCompleted.rawValue, nil); watch()
  }
  func shut() {
    lock.lock(); defer { lock.unlock() }
    closed = true
    if let socket { CFSocketSetSocketFlags(socket, 0); CFSocketInvalidate(socket) }; socket = nil; source = nil; loops = []
    if fd >= 0 { if !reads, connection.host != nil { shutdown(fd, Int32(SHUT_WR)) }; close(fd); fd = -1 }
  }
  static func of(_ info: Made?) -> End { Unmanaged<End>.fromOpaque(info!).takeUnretainedValue() }
}

private let newError = unsafeBitCast(dlsym(nil, "CFErrorCreate"), to: (@convention(c) (Raw?, Raw, CFIndex, Raw?) -> Made).self)
private let releaseError = unsafeBitCast(dlsym(nil, "CFRelease"), to: (@convention(c) (Made) -> Void).self)
private func makeError(_ code: Int32) -> Made { newError(nil, dlsym(nil, "kCFErrorDomainPOSIX").load(as: Raw.self), CFIndex(code), nil) }
private typealias ErrorOut = UnsafeMutablePointer<Made?>?

@_silgen_name("CFReadStreamSignalEvent") private func readSignal(_ s: Raw, _ event: UInt, _ error: Raw?)
@_silgen_name("CFWriteStreamSignalEvent") private func writeSignal(_ s: Raw, _ event: UInt, _ error: Raw?)
@_silgen_name("CFReadStreamCreate") private func newReadStream(_ a: Raw?, _ callbacks: Raw, _ info: Made) -> Made?
@_silgen_name("CFWriteStreamCreate") private func newWriteStream(_ a: Raw?, _ callbacks: Raw, _ info: Made) -> Made?

private typealias Create = @convention(c) (Made?, Made?) -> Made?
private typealias Finalize = @convention(c) (Made?, Made?) -> Void
private typealias Open = @convention(c) (Made?, ErrorOut, UnsafeMutablePointer<UInt8>?, Made?) -> UInt8
private typealias Asks = @convention(c) (Made?, ErrorOut, Made?) -> UInt8
private typealias Read = @convention(c) (Made?, UnsafeMutablePointer<UInt8>?, CFIndex, ErrorOut, UnsafeMutablePointer<UInt8>?, Made?) -> CFIndex
private typealias Write = @convention(c) (Made?, UnsafePointer<UInt8>?, CFIndex, ErrorOut, Made?) -> CFIndex
private typealias CopyProperty = @convention(c) (Made?, Raw?, Made?) -> Raw?
private typealias SetProperty = @convention(c) (Made?, Raw?, Raw?, Made?) -> UInt8
private typealias RequestEvents = @convention(c) (Made?, CFOptionFlags, Made?) -> Void
private typealias Schedule = @convention(c) (Made?, Made?, Raw?, Made?) -> Void
private struct ReadCallBacks {
  var version = 2, create: Create?, finalize: Finalize?, describe: Raw?, open: Open?, openCompleted: Asks?, read: Read?, buffer: Raw?, canRead: Asks?
  var close: Finalize?, copyProperty: CopyProperty?, setProperty: SetProperty?, requestEvents: RequestEvents?, schedule: Schedule?, unschedule: Schedule?
}
private struct WriteCallBacks {
  var version = 2, create: Create?, finalize: Finalize?, describe: Raw?, open: Open?, openCompleted: Asks?, write: Write?, canWrite: Asks?
  var close: Finalize?, copyProperty: CopyProperty?, setProperty: SetProperty?, requestEvents: RequestEvents?, schedule: Schedule?, unschedule: Schedule?
}

private let create: Create = { stream, info in let end = End.of(info); end.stream = stream; return Unmanaged.passRetained(end).toOpaque() }
private let finalize: Finalize = { _, info in let end = End.of(info); end.shut(); end.stream = nil; Unmanaged.passUnretained(end).release() }
private let open: Open = { stream, error, complete, info in
  let end = End.of(info)
  let later = end.connection.start { end.opened() }
  if later { complete?.pointee = 0; return 1 }
  let failed = end.connection.wait(); if failed != 0 { error?.pointee = makeError(failed); complete?.pointee = 1; return 0 }
  complete?.pointee = 1; end.watch(); return 1
}
private let openCompleted: Asks = { _, error, info in
  let connection = End.of(info).connection
  if case .connecting = connection.state { return 0 }
  let failed = connection.wait(); if failed != 0 { error?.pointee = makeError(failed) }; return 1
}
private let can: Asks = { _, _, info in let end = End.of(info); if case .open = end.connection.state, end.ready() { return end.poll(0) ? 1 : 0 }; return 0 }
private let shut: Finalize = { _, info in End.of(info).shut() }
private func text(_ key: CFStreamPropertyKey) -> String { key.rawValue as String }
private let copyProperty: CopyProperty = { _, name, info in
  let end = End.of(info), name = name.map { Unmanaged<NSString>.fromOpaque($0).takeUnretainedValue() as String } ?? ""
  let value: AnyObject?
  switch name {
  case text(CFStreamPropertyKey.socketNativeHandle): var fd = end.connection.native; value = fd < 0 ? nil : NSData(bytes: &fd, length: 4)
  case text(CFStreamPropertyKey.socketRemoteHostName): value = end.connection.host.map { $0 as NSString }
  case text(CFStreamPropertyKey.socketRemotePortNumber): value = end.connection.host == nil ? nil : NSNumber(value: end.connection.port)
  default: value = nil
  }
  return value.map { Raw(Unmanaged.passRetained($0).toOpaque()) }
}
private let setProperty: SetProperty = { _, name, value, info in
  guard let name, let value, Unmanaged<NSString>.fromOpaque(name).takeUnretainedValue() as String == "kCFStreamPropertyShouldCloseNativeSocket" else { return 0 }
  End.of(info).connection.closesNative = (Unmanaged<AnyObject>.fromOpaque(value).takeUnretainedValue() as? NSNumber)?.boolValue ?? false; return 1
}
private let schedule: Schedule = { _, loop, mode, info in
  let end = End.of(info); guard let loop, let mode: CFString = borrowed(mode) else { return }
  // A read or write that has to wait for the connection runs the loop in this mode until the stream is open.
  if mode == "_kCFStreamBlockingOpenMode" { end.opened(); return }
  end.lock.lock(); end.loops.append((CFRunLoop(loop, owned: false), CFRunLoopMode(rawValue: mode))); end.lock.unlock()
  if case .open = end.connection.state, end.fd >= 0 { end.watch() }
}
private let unschedule: Schedule = { _, loop, mode, info in
  let end = End.of(info); guard let loop, let mode: CFString = borrowed(mode) else { return }
  end.lock.lock(); defer { end.lock.unlock() }
  let gone = CFRunLoop(loop, owned: false); end.loops.removeAll { $0.0 == gone && $0.1.rawValue == mode }
  if let source = end.source { CFRunLoopRemoveSource(gone, source, CFRunLoopMode(rawValue: mode)) }
}
private let read: Read = { _, buffer, length, error, atEnd, info in
  let end = End.of(info), failed = end.connection.wait()
  guard failed == 0, end.ready() else { error?.pointee = makeError(failed == 0 ? ENOTCONN : failed); return -1 }
  var n: Int; repeat { n = recv(end.fd, buffer, length, 0) } while n < 0 && errno == EINTR || (n < 0 && errno == EAGAIN && end.poll(-1))
  if n < 0 { error?.pointee = makeError(errno) }; atEnd?.pointee = n == 0 ? 1 : 0
  if n > 0, let socket = end.socket { CFSocketEnableCallBacks(socket, CFSocketCallBackType.readCallBack.rawValue) }
  return n
}
private let write: Write = { _, buffer, length, error, info in
  let end = End.of(info), failed = end.connection.wait()
  guard failed == 0, end.ready() else { error?.pointee = makeError(failed == 0 ? ENOTCONN : failed); return -1 }
  var n: Int; repeat { n = send(end.fd, buffer, length, Int32(MSG_NOSIGNAL)) } while n < 0 && errno == EINTR || (n < 0 && errno == EAGAIN && end.poll(-1))
  if n < 0 { error?.pointee = makeError(errno) }
  if n > 0, let socket = end.socket { CFSocketEnableCallBacks(socket, CFSocketCallBackType.writeCallBack.rawValue) }
  return n
}

private func pair(_ connection: Connection, _ reading: UnsafeMutablePointer<Unmanaged<CFReadStream>?>?, _ writing: UnsafeMutablePointer<Unmanaged<CFWriteStream>?>?) {
  if let reading {
    let end = End(connection, reads: true)
    var calls = ReadCallBacks(create: create, finalize: finalize, open: open, openCompleted: openCompleted, read: read, canRead: can, close: shut, copyProperty: copyProperty, setProperty: setProperty, schedule: schedule, unschedule: unschedule)
    reading.pointee = newReadStream(nil, &calls, Unmanaged.passUnretained(end).toOpaque()).map { Unmanaged.passRetained(CFReadStream($0, owned: true)) }
  }
  if let writing {
    let end = End(connection, reads: false)
    var calls = WriteCallBacks(create: create, finalize: finalize, open: open, openCompleted: openCompleted, write: write, canWrite: can, close: shut, copyProperty: copyProperty, setProperty: setProperty, schedule: schedule, unschedule: unschedule)
    writing.pointee = newWriteStream(nil, &calls, Unmanaged.passUnretained(end).toOpaque()).map { Unmanaged.passRetained(CFWriteStream($0, owned: true)) }
  }
}
public func CFStreamCreatePairWithSocket(_ allocator: CFAllocator!, _ socket: CFSocketNativeHandle, _ read: UnsafeMutablePointer<Unmanaged<CFReadStream>?>!, _ write: UnsafeMutablePointer<Unmanaged<CFWriteStream>?>!) { pair(Connection(native: socket), read, write) }
public func CFStreamCreatePairWithSocketToHost(_ allocator: CFAllocator!, _ host: CFString!, _ port: UInt32, _ read: UnsafeMutablePointer<Unmanaged<CFReadStream>?>!, _ write: UnsafeMutablePointer<Unmanaged<CFWriteStream>?>!) { pair(Connection(host: host as String, port: port), read, write) }
