import CoreFoundation
import Dispatch
import Glibc
import ObjectiveC
internal import Synchronization

// Core Foundation's sockets and streams. Its streams are Foundation's own classes, so `as InputStream` costs nothing, as on iOS.

@_silgen_name("sim_fcntl") private func control(_ fd: Int32, _ what: Int32, _ value: Int32 = 0) -> Int32

/// Tells once that a descriptor can be read or written, each time that it is armed.
private final class Watch: @unchecked Sendable {
  private let source: any DispatchSourceProtocol, lock = NSLock()
  private var armed = false, over = false
  init(_ fd: Int32, writes: Bool, _ ready: @escaping () -> Void) {
    source = writes ? DispatchSource.makeWriteSource(fileDescriptor: fd, queue: Watch.queue) : DispatchSource.makeReadSource(fileDescriptor: fd, queue: Watch.queue)
    source.setEventHandler { [weak self] in if let self, self.disarm() { ready() } }
  }
  private static let queue = DispatchQueue(label: "com.apple.CFSocket.private")
  func arm() { lock.lock(); defer { lock.unlock() }; if !armed, !over { armed = true; source.resume() } }
  @discardableResult func disarm() -> Bool { lock.lock(); defer { lock.unlock() }; guard armed, !over else { return false }; armed = false; source.suspend(); return true }
  /// Calls back once the descriptor is no longer looked at, so that it can be closed.
  func cancel(_ done: @escaping () -> Void) {
    lock.lock(); defer { lock.unlock() }
    guard !over else { return }
    over = true; source.setCancelHandler(handler: done); source.cancel(); if !armed { source.resume() }
  }
  deinit { cancel {} }
}
/// Closes a descriptor after everything that watches it has let go.
private func close(_ fd: Int32, after watches: [Watch?]) {
  let group = DispatchGroup()
  for one in watches { if let one { group.enter(); one.cancel { group.leave() } } }
  group.notify(queue: .global()) { Glibc.close(fd) }
}
private func address(_ fd: Int32, _ get: (Int32, UnsafeMutablePointer<sockaddr>?, UnsafeMutablePointer<socklen_t>?) -> Int32) -> CFData? {
  var room = sockaddr_storage(), size = socklen_t(MemoryLayout<sockaddr_storage>.size)
  let result = withUnsafeMutablePointer(to: &room) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { get(fd, $0, &size) } }
  return result < 0 ? nil : NSData(bytes: &room, length: Int(min(size, socklen_t(MemoryLayout<sockaddr_storage>.size))))
}
private func with<T>(_ address: CFData, _ body: (UnsafePointer<sockaddr>, socklen_t) -> T) -> T { body(address.bytes.assumingMemoryBound(to: sockaddr.self), socklen_t(address.length)) }

// MARK: Sockets

public final class CFSocket: _CFOwn, @unchecked Sendable {
  public override class var _cfTypeID: CFTypeID { 57 }
  fileprivate let native: Int32, types: CFOptionFlags, call: CFSocketCallBack, info: CFInfo, context: CFSocketContext
  fileprivate let lock = NSRecursiveLock()
  fileprivate var flags = kCFSocketAutomaticallyReenableDataCallBack | kCFSocketCloseOnInvalidate, enabled: CFOptionFlags, valid = true, connected = false, connecting = false
  fileprivate var source: CFRunLoopSource?, loops = 0
  private var canRead = false, canWrite = false, reading: Watch!, writing: Watch!
  fileprivate init(_ native: Int32, _ types: CFOptionFlags, _ call: @escaping CFSocketCallBack, _ context: CFSocketContext?) {
    self.native = native; self.types = types; enabled = types; self.call = call; info = CFInfo(context); self.context = context ?? .init()
    super.init()
    reading = Watch(native, writes: false) { [weak self] in self?.ready { $0.canRead = true } }
    writing = Watch(native, writes: true) { [weak self] in self?.ready { $0.canWrite = true } }
    connected = address(native, getpeername) != nil
  }
  private func ready(_ mark: (CFSocket) -> Void) { lock.lock(); mark(self); let source = source; lock.unlock(); source?.signalAndWake() }
  /// Looks at the descriptor for what the callbacks still want.
  fileprivate func watch() {
    lock.lock(); defer { lock.unlock() }
    guard valid, loops > 0 else { return }
    if enabled & 3 != 0, !canRead, !connecting { reading.arm() }
    if !canWrite, enabled & 8 != 0 || (connecting && types & 4 != 0) { writing.arm() }
  }
  fileprivate func perform() {
    lock.lock(); let read = canRead && enabled & 3 != 0, write = canWrite; canRead = false; canWrite = false; let kind = CFSocketCallBackType(rawValue: types & 3); lock.unlock()
    if write, valid {
      if connecting {
        connecting = false; connected = true
        var error: Int32 = 0, size = socklen_t(4); getsockopt(native, SOL_SOCKET, SO_ERROR, &error, &size)
        if types & 4 != 0 { if error == 0 { call(self, .connectCallBack, nil, nil, info.pointer) } else { call(self, .connectCallBack, nil, &error, info.pointer) } }
      } else if enabled & 8 != 0 {
        if flags & kCFSocketAutomaticallyReenableWriteCallBack == 0 { enabled &= ~8 }
        call(self, .writeCallBack, nil, nil, info.pointer)
      }
    }
    if read, valid {
      if flags & 3 & kind.rawValue == 0 { enabled &= ~3 }
      switch kind {
      case .acceptCallBack:
        var new: Int32 = -1
        let from = address(native) { new = accept($0, $1, $2); return new }
        if new >= 0 { _ = control(new, F_SETFD, FD_CLOEXEC); call(self, .acceptCallBack, from, &new, info.pointer) }
      case .dataCallBack:
        var bytes = [UInt8](repeating: 0, count: 65536), n = 0
        let from = address(native) { n = recvfrom($0, &bytes, bytes.count, 0, $1, $2); return Int32(n) }
        if n <= 0 { enabled &= ~3 }
        let data = NSData(bytes: bytes, length: max(n, 0))
        withExtendedLifetime(data) { call(self, .dataCallBack, from, UnsafeRawPointer(Unmanaged.passUnretained(data).toOpaque()), info.pointer) }
      default: call(self, .readCallBack, nil, nil, info.pointer)
      }
    }
    watch()
  }
  fileprivate func invalidate() {
    lock.lock(); guard valid else { lock.unlock(); return }
    valid = false; let source = source, closes = flags & kCFSocketCloseOnInvalidate != 0; self.source = nil; lock.unlock()
    source?.invalidate()
    if closes { shutdown(native, Int32(SHUT_RDWR)); close(native, after: [reading, writing]) } else { reading.cancel {}; writing.cancel {} }
    info.end()
  }
  deinit { if valid { reading.cancel {}; writing.cancel {} } }
}
public func CFSocketGetTypeID() -> CFTypeID { CFSocket._cfTypeID }
public func CFSocketCreate(_ allocator: CFAllocator!, _ family: Int32, _ type: Int32, _ proto: Int32, _ types: CFOptionFlags, _ callout: CFSocketCallBack!, _ context: UnsafePointer<CFSocketContext>!) -> CFSocket! {
  let family = family <= 0 ? PF_INET : family, type = type <= 0 && family == PF_INET ? Int32(Glibc.SOCK_STREAM.rawValue) : type
  let proto = proto <= 0 && family == PF_INET ? Int32(type == Int32(Glibc.SOCK_DGRAM.rawValue) ? IPPROTO_UDP : IPPROTO_TCP) : max(proto, 0)
  let fd = socket(family, type | Int32(Glibc.SOCK_CLOEXEC.rawValue), proto)
  return fd < 0 ? nil : CFSocketCreateWithNative(allocator, fd, types, callout, context)
}
public func CFSocketCreateWithNative(_ allocator: CFAllocator!, _ native: CFSocketNativeHandle, _ types: CFOptionFlags, _ callout: CFSocketCallBack!, _ context: UnsafePointer<CFSocketContext>!) -> CFSocket! {
  control(native, F_GETFD) < 0 ? nil : CFSocket(native, types, callout ?? { _, _, _, _, _ in }, context?.pointee)
}
public func CFSocketGetContext(_ socket: CFSocket!, _ context: UnsafeMutablePointer<CFSocketContext>!) { context.pointee = socket.context; context.pointee.info = socket.info.pointer }
public func CFSocketGetNative(_ socket: CFSocket!) -> CFSocketNativeHandle { socket.valid ? socket.native : -1 }
public func CFSocketIsValid(_ socket: CFSocket!) -> Bool { socket.valid }
public func CFSocketInvalidate(_ socket: CFSocket!) { socket.invalidate() }
public func CFSocketGetSocketFlags(_ socket: CFSocket!) -> CFOptionFlags { socket.flags }
public func CFSocketSetSocketFlags(_ socket: CFSocket!, _ flags: CFOptionFlags) { socket.flags = flags }
public func CFSocketEnableCallBacks(_ socket: CFSocket!, _ types: CFOptionFlags) { socket.lock.lock(); socket.enabled |= types & socket.types; socket.lock.unlock(); socket.watch() }
public func CFSocketDisableCallBacks(_ socket: CFSocket!, _ types: CFOptionFlags) { socket.lock.lock(); socket.enabled &= ~types; socket.lock.unlock() }
public func CFSocketCopyAddress(_ socket: CFSocket!) -> CFData! { address(socket.native, getsockname) }
public func CFSocketCopyPeerAddress(_ socket: CFSocket!) -> CFData! { address(socket.native, getpeername) }
public func CFSocketCreateRunLoopSource(_ allocator: CFAllocator!, _ socket: CFSocket!, _ order: CFIndex) -> CFRunLoopSource! {
  socket.lock.lock(); defer { socket.lock.unlock() }
  guard socket.valid else { return nil }
  if let made = socket.source { return made }
  var context = CFRunLoopSourceContext(); nonisolated(unsafe) let socket = socket!
  context.schedule = { _, _, _ in socket.lock.lock(); socket.loops += 1; socket.lock.unlock(); socket.watch() }
  context.cancel = { _, _, _ in socket.lock.lock(); socket.loops -= 1; socket.lock.unlock() }
  context.perform = { _ in socket.perform() }
  socket.source = CFRunLoopSource(context, order: order); return socket.source
}
@discardableResult public func CFSocketSetAddress(_ socket: CFSocket!, _ address: CFData!) -> CFSocketError {
  guard with(address, { bind(socket.native, $0, $1) }) == 0 else { return .error }
  listen(socket.native, 256); return .success   // which does nothing on a socket for datagrams
}
/// With a timeout below zero it returns at once, and the connect callback tells how it went.
public func CFSocketConnectToAddress(_ socket: CFSocket!, _ address: CFData!, _ timeout: CFTimeInterval) -> CFSocketError {
  let fd = socket.native, flags = control(fd, F_GETFL)
  _ = control(fd, F_SETFL, flags | O_NONBLOCK); defer { _ = control(fd, F_SETFL, flags) }
  let result = with(address) { connect(fd, $0, $1) }
  if timeout < 0, result == 0 || errno == EINPROGRESS { socket.lock.lock(); socket.connecting = true; socket.lock.unlock(); socket.watch(); return .success }
  if result != 0 {
    guard errno == EINPROGRESS else { return .error }
    var one = pollfd(fd: fd, events: Int16(POLLOUT), revents: 0)
    guard poll(&one, 1, Int32(min(timeout * 1000, 1e9))) > 0 else { return .timeout }
    var error: Int32 = 0, size = socklen_t(4); getsockopt(fd, SOL_SOCKET, SO_ERROR, &error, &size)
    if error != 0 { errno = error; return .error }
  }
  socket.connected = true; socket.watch(); return .success
}
public func CFSocketSendData(_ socket: CFSocket!, _ address: CFData!, _ data: CFData!, _ timeout: CFTimeInterval) -> CFSocketError {
  var sent = 0; let end = Date(timeIntervalSinceNow: timeout)
  repeat {
    let bytes = data.bytes + sent, left = data.length - sent, flags = Int32(MSG_NOSIGNAL) | (timeout > 0 ? Int32(MSG_DONTWAIT) : 0)
    let n = address.map { with($0) { sendto(socket.native, bytes, left, flags, $0, $1) } } ?? send(socket.native, bytes, left, flags)
    if n >= 0 { sent += n } else if errno == EAGAIN, timeout > 0 {
      var one = pollfd(fd: socket.native, events: Int16(POLLOUT), revents: 0)
      guard poll(&one, 1, Int32(max(0, min(end.timeIntervalSinceNow * 1000, 1e9)))) > 0 else { return .timeout }
    } else if errno != EINTR { return .error }
  } while sent < data.length
  return .success
}

// MARK: Socket streams

/// One connection, shared by its two streams.
private final class Connection: @unchecked Sendable {
  enum State { case idle, connecting, open, failed(Int32) }
  let lock = NSCondition(), host: String?, port: UInt32
  private(set) var state = State.idle, native: Int32
  var closesNative: Bool
  private var waiting: [() -> Void] = []
  init(native: Int32) { host = nil; port = 0; self.native = native; closesNative = false; state = .open }
  init(host: String, port: UInt32) { self.host = host; self.port = port; native = -1; closesNative = true }
  deinit { if closesNative, native >= 0 { Glibc.close(native) } }
  /// Starts connecting unless that has happened, and calls back once it is over.
  func start(_ done: @escaping () -> Void) {
    lock.lock()
    switch state {
    case .open, .failed: lock.unlock(); done()
    case .connecting: waiting.append(done); lock.unlock()
    case .idle: state = .connecting; waiting.append(done); lock.unlock(); Thread.detachNewThread { [self] in connectNow() }
    }
  }
  /// Waits until the connection is there or has failed.
  func wait() -> Int32 {
    lock.lock(); defer { lock.unlock() }
    while case .connecting = state { lock.wait() }
    if case .failed(let error) = state { return error }; return 0
  }
  private func connectNow() {
    var hints = addrinfo(), list: UnsafeMutablePointer<addrinfo>?, error: Int32 = EHOSTUNREACH, made: Int32 = -1
    hints.ai_socktype = Int32(Glibc.SOCK_STREAM.rawValue)
    if getaddrinfo(host, String(port), &hints, &list) == 0 {
      var next = list
      while let at = next?.pointee, made < 0 {
        next = at.ai_next
        let tried = socket(at.ai_family, at.ai_socktype | Int32(Glibc.SOCK_CLOEXEC.rawValue), at.ai_protocol); guard tried >= 0 else { error = errno; continue }
        if connect(tried, at.ai_addr, at.ai_addrlen) == 0 { made = tried } else { error = errno; Glibc.close(tried) }
      }
      freeaddrinfo(list)
    }
    lock.lock(); native = made; state = made >= 0 ? .open : .failed(error); let calls = waiting; waiting = []; lock.broadcast(); lock.unlock()
    for call in calls { call() }
  }
}

/// What a socket's two kinds of stream have in common. `owner` is the stream.
private final class End: @unchecked Sendable {
  let connection: Connection, reads: Bool
  weak var owner: Stream?
  weak var receiver: (any StreamDelegate)?
  private let lock = NSRecursiveLock()
  private var state = Stream.Status.notOpen, error: Int32 = 0, fd: Int32 = -1, watch: Watch?, pending: Stream.Event = [], queue: DispatchQueue?
  private var source: CFRunLoopSource!
  init(_ connection: Connection, reads: Bool) {
    self.connection = connection; self.reads = reads
    var context = CFRunLoopSourceContext(); context.perform = { [weak self] _ in self?.deliver() }
    source = CFRunLoopSource(context, order: 0)
  }
  deinit { source.invalidate(); if fd >= 0 { close(fd, after: [watch]) } }
  private func locked<T>(_ body: () -> T) -> T { lock.lock(); defer { lock.unlock() }; return body() }
  var status: Stream.Status { locked { state } }
  var failure: (any Error)? { locked { state == .error ? NSError(domain: NSPOSIXErrorDomain, code: Int(error)) : nil } }

  private func post(_ event: Stream.Event) {
    locked { pending.formUnion(event) }
    if let queue = locked({ queue }) { queue.async { [self] in deliver() } } else { source.signalAndWake() }
  }
  private func deliver() {
    guard let owner else { return }
    let events = locked { () -> Stream.Event in defer { pending = [] }; return pending }
    for event in [Stream.Event.openCompleted, .hasBytesAvailable, .hasSpaceAvailable, .errorOccurred, .endEncountered] where events.contains(event) && (status != .closed) {
      receiver?.stream?(owner, handle: event)
    }
  }
  func open() {
    guard locked({ () -> Bool in guard state == .notOpen else { return false }; state = .opening; return true }) else { return }
    connection.start { [weak self] in self?.opened() }
  }
  private func opened() {
    let failed = connection.wait()
    let isOpen = locked { () -> Bool in
      guard state == .opening else { return false }
      if failed == 0 { fd = control(connection.native, F_DUPFD_CLOEXEC, 0) }
      if fd < 0 { state = .error; error = failed == 0 ? errno : failed; return false }
      state = .open
      watch = Watch(fd, writes: !reads) { [weak self] in self?.ready() }
      return true
    }
    if isOpen { post(.openCompleted); look() } else if status == .error { post(.errorOccurred) }
  }
  private func look() { locked { if state == .open, source.isScheduled || queue != nil { watch?.arm() } } }
  private func ready() {
    guard reads else { return post(.hasSpaceAvailable) }
    var byte: UInt8 = 0
    let n = locked { fd < 0 ? -1 : recv(fd, &byte, 1, Int32(MSG_PEEK | MSG_DONTWAIT)) }
    if n > 0 { post(.hasBytesAvailable) } else if n == 0 { locked { if state == .open { state = .atEnd } }; post(.endEncountered) }
    else if errno != EAGAIN { fail(errno); post(.errorOccurred) } else { look() }
  }
  private func fail(_ code: Int32) { locked { if state != .closed { state = .error; error = code } } }
  func schedule(_ loop: RunLoop, _ mode: RunLoop.Mode) { CFRunLoopAddSource(loop.getCFRunLoop(), source, CFRunLoopMode(mode.rawValue as NSString)); again() }
  func remove(_ loop: RunLoop, _ mode: RunLoop.Mode) { CFRunLoopRemoveSource(loop.getCFRunLoop(), source, CFRunLoopMode(mode.rawValue as NSString)) }
  func use(_ queue: DispatchQueue?) { locked { self.queue = queue }; again() }
  private func again() { if locked({ !pending.isEmpty }) { post([]) }; look() }
  func canGo() -> Bool { guard status == .open else { return false }; var one = pollfd(fd: fd, events: Int16(reads ? POLLIN : POLLOUT), revents: 0); return poll(&one, 1, 0) > 0 }
  /// Reads or writes, after waiting for the connection.
  func move(_ call: (Int32) -> Int) -> Int {
    if status == .opening { _ = connection.wait(); while status == .opening { usleep(100) } }
    if reads, status == .atEnd { return 0 }
    guard status == .open else { return -1 }
    var n = 0
    repeat {
      n = call(fd)
      if n < 0, errno == EAGAIN { var one = pollfd(fd: fd, events: Int16(reads ? POLLIN : POLLOUT), revents: 0); poll(&one, 1, -1); errno = EINTR }
    } while n < 0 && errno == EINTR
    // The end is told of once, by the watch.
    if n < 0 { fail(errno) } else if n > 0 || reads { look() }
    if n == 0, reads, !(source.isScheduled || queue != nil) { locked { state = .atEnd } }
    return n
  }
  func shut() {
    let (old, watching) = locked { () -> (Int32, Watch?) in defer { fd = -1; watch = nil; state = .closed; pending = [] }; return (fd, watch) }
    source.invalidate()
    if old >= 0 { if !reads, connection.host != nil { shutdown(old, Int32(SHUT_WR)) }; close(old, after: [watching]) }
  }
  func property(_ key: String) -> Any? {
    switch key {
    case "kCFStreamPropertySocketNativeHandle": var fd = connection.native; return fd < 0 ? nil : NSData(bytes: &fd, length: 4)
    case "kCFStreamPropertySocketRemoteHostName": return connection.host.map { $0 as NSString }
    case "kCFStreamPropertySocketRemotePortNumber": return connection.host == nil ? nil : NSNumber(value: connection.port)
    default: return nil
    }
  }
  func set(_ value: Any?, _ key: String) -> Bool {
    guard key == "kCFStreamPropertyShouldCloseNativeSocket" else { return false }
    connection.closesNative = (value as? NSNumber)?.boolValue ?? false; return true
  }
}
private protocol SocketStream: Stream { var end: End { get } }

private final class SocketInput: InputStream, SocketStream {
  let end: End
  init(_ connection: Connection) { end = End(connection, reads: true); super.init(data: Data()); end.owner = self }
  deinit { end.shut() }
  override var delegate: (any StreamDelegate)? { get { end.receiver } set { end.receiver = newValue } }
  override var streamStatus: Stream.Status { end.status }
  override var streamError: (any Error)? { end.failure }
  override var hasBytesAvailable: Bool { end.canGo() }
  override func open() { end.open() }
  override func close() { end.shut() }
  override func schedule(in loop: RunLoop, forMode mode: RunLoop.Mode) { end.schedule(loop, mode) }
  override func remove(from loop: RunLoop, forMode mode: RunLoop.Mode) { end.remove(loop, mode) }
  override func getBuffer(_ buffer: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>, length: UnsafeMutablePointer<Int>) -> Bool { false }
  override func read(_ buffer: UnsafeMutablePointer<UInt8>, maxLength: Int) -> Int { end.move { recv($0, buffer, maxLength, 0) } }
  override func property(forKey key: Stream.PropertyKey) -> Any? { end.property(key.rawValue) }
  override func setProperty(_ value: Any?, forKey key: Stream.PropertyKey) -> Bool { end.set(value, key.rawValue) }
}
private final class SocketOutput: OutputStream, SocketStream {
  let end: End
  init(_ connection: Connection) { end = End(connection, reads: false); super.init(toMemory: ()); end.owner = self }
  override init(toMemory: ()) { end = End(Connection(native: -1), reads: false); super.init(toMemory: ()) }
  deinit { end.shut() }
  override var delegate: (any StreamDelegate)? { get { end.receiver } set { end.receiver = newValue } }
  override var streamStatus: Stream.Status { end.status }
  override var streamError: (any Error)? { end.failure }
  override var hasSpaceAvailable: Bool { end.canGo() }
  override func open() { end.open() }
  override func close() { end.shut() }
  override func schedule(in loop: RunLoop, forMode mode: RunLoop.Mode) { end.schedule(loop, mode) }
  override func remove(from loop: RunLoop, forMode mode: RunLoop.Mode) { end.remove(loop, mode) }
  override func write(_ buffer: UnsafePointer<UInt8>, maxLength: Int) -> Int { end.move { send($0, buffer, maxLength, Int32(MSG_NOSIGNAL)) } }
  override func property(forKey key: Stream.PropertyKey) -> Any? { end.property(key.rawValue) }
  override func setProperty(_ value: Any?, forKey key: Stream.PropertyKey) -> Bool { end.set(value, key.rawValue) }
}
extension Stream {
  /// Two streams over one connection to a host. The connection is made when the first of them is opened.
  public class func getStreamsToHost(withName hostname: String, port: Int, inputStream: AutoreleasingUnsafeMutablePointer<InputStream?>?, outputStream: AutoreleasingUnsafeMutablePointer<OutputStream?>?) {
    let connection = Connection(host: hostname, port: UInt32(port))
    inputStream?.pointee = SocketInput(connection); outputStream?.pointee = SocketOutput(connection)
  }
}

// MARK: Streams

public typealias CFReadStream = InputStream
public typealias CFWriteStream = OutputStream

private func pair(_ connection: Connection, _ read: UnsafeMutablePointer<Unmanaged<CFReadStream>?>?, _ write: UnsafeMutablePointer<Unmanaged<CFWriteStream>?>?) {
  read?.pointee = .passRetained(SocketInput(connection)); write?.pointee = .passRetained(SocketOutput(connection))
}
public func CFStreamCreatePairWithSocket(_ allocator: CFAllocator!, _ socket: CFSocketNativeHandle, _ read: UnsafeMutablePointer<Unmanaged<CFReadStream>?>!, _ write: UnsafeMutablePointer<Unmanaged<CFWriteStream>?>!) { pair(Connection(native: socket), read, write) }
public func CFStreamCreatePairWithSocketToHost(_ allocator: CFAllocator!, _ host: CFString!, _ port: UInt32, _ read: UnsafeMutablePointer<Unmanaged<CFReadStream>?>!, _ write: UnsafeMutablePointer<Unmanaged<CFWriteStream>?>!) { pair(Connection(host: host as String, port: port), read, write) }
public func CFStreamCreateBoundPair(_ allocator: CFAllocator!, _ read: UnsafeMutablePointer<Unmanaged<CFReadStream>?>!, _ write: UnsafeMutablePointer<Unmanaged<CFWriteStream>?>!, _ size: CFIndex) {
  var input: InputStream?, output: OutputStream?
  Stream.getBoundStreams(withBufferSize: size, inputStream: &input, outputStream: &output)
  read?.pointee = input.map { .passRetained($0) }; write?.pointee = output.map { .passRetained($0) }
}
public func CFReadStreamCreateWithBytesNoCopy(_ allocator: CFAllocator!, _ bytes: UnsafePointer<UInt8>!, _ length: CFIndex, _ deallocator: CFAllocator!) -> CFReadStream! { InputStream(data: Data(bytes: bytes, count: length)) }
public func CFReadStreamCreateWithFile(_ allocator: CFAllocator!, _ url: CFURL!) -> CFReadStream! { InputStream(url: url as URL) }
public func CFWriteStreamCreateWithFile(_ allocator: CFAllocator!, _ url: CFURL!) -> CFWriteStream! { (url as URL).isFileURL ? OutputStream(toFileAtPath: (url as URL).path, append: false) : nil }
public func CFWriteStreamCreateWithAllocatedBuffers(_ allocator: CFAllocator!, _ buffers: CFAllocator!) -> CFWriteStream! { OutputStream(toMemory: ()) }
public func CFWriteStreamCreateWithBuffer(_ allocator: CFAllocator!, _ buffer: UnsafeMutablePointer<UInt8>!, _ capacity: CFIndex) -> CFWriteStream! { OutputStream(toBuffer: buffer, capacity: capacity) }

private func opened(_ stream: Stream) -> Bool { stream.open(); return stream.streamStatus != .error }
private func shownError(_ stream: Stream) -> CFStreamError { (stream.streamError as NSError?).map { CFStreamError(domain: $0.domain == NSPOSIXErrorDomain ? 1 : $0.domain == NSOSStatusErrorDomain ? 2 : -1, error: Int32(truncatingIfNeeded: $0.code)) } ?? .init() }
private func key(_ key: CFStreamPropertyKey) -> Stream.PropertyKey {
  switch key.rawValue as String {
  case "kCFStreamPropertyDataWritten": .dataWrittenToMemoryStreamKey
  case "kCFStreamPropertyFileCurrentOffset": .fileCurrentOffsetKey
  case let other: Stream.PropertyKey(rawValue: other)
  }
}
public func CFReadStreamGetTypeID() -> CFTypeID { 55 }
public func CFWriteStreamGetTypeID() -> CFTypeID { 56 }
@discardableResult public func CFReadStreamOpen(_ stream: CFReadStream!) -> Bool { opened(stream) }
@discardableResult public func CFWriteStreamOpen(_ stream: CFWriteStream!) -> Bool { opened(stream) }
public func CFReadStreamClose(_ stream: CFReadStream!) { stream.close() }
public func CFWriteStreamClose(_ stream: CFWriteStream!) { stream.close() }
public func CFReadStreamGetStatus(_ stream: CFReadStream!) -> CFStreamStatus { CFStreamStatus(rawValue: Int(stream.streamStatus.rawValue))! }
public func CFWriteStreamGetStatus(_ stream: CFWriteStream!) -> CFStreamStatus { CFStreamStatus(rawValue: Int(stream.streamStatus.rawValue))! }
public func CFReadStreamGetError(_ stream: CFReadStream!) -> CFStreamError { shownError(stream) }
public func CFWriteStreamGetError(_ stream: CFWriteStream!) -> CFStreamError { shownError(stream) }
public func CFReadStreamCopyError(_ stream: CFReadStream!) -> CFError! { stream.streamError as NSError? }
public func CFWriteStreamCopyError(_ stream: CFWriteStream!) -> CFError! { stream.streamError as NSError? }
@discardableResult public func CFReadStreamRead(_ stream: CFReadStream!, _ buffer: UnsafeMutablePointer<UInt8>!, _ length: CFIndex) -> CFIndex { stream.read(buffer, maxLength: length) }
@discardableResult public func CFWriteStreamWrite(_ stream: CFWriteStream!, _ buffer: UnsafePointer<UInt8>!, _ length: CFIndex) -> CFIndex { stream.write(buffer, maxLength: length) }
public func CFReadStreamHasBytesAvailable(_ stream: CFReadStream!) -> Bool { stream.hasBytesAvailable }
@discardableResult public func CFWriteStreamCanAcceptBytes(_ stream: CFWriteStream!) -> Bool { stream.hasSpaceAvailable }
/// Only streams over memory have a buffer to show. The others give nothing, which Core Foundation allows.
public func CFReadStreamGetBuffer(_ stream: CFReadStream!, _ most: CFIndex, _ length: UnsafeMutablePointer<CFIndex>!) -> UnsafePointer<UInt8>! {
  var buffer: UnsafeMutablePointer<UInt8>?, n = 0
  guard stream.getBuffer(&buffer, length: &n), let buffer else { length?.pointee = 0; return nil }
  let given = most > 0 ? min(n, most) : n; length?.pointee = given
  // These bytes count as read. They stay where they are, in the stream's own data.
  withUnsafeTemporaryAllocation(of: UInt8.self, capacity: max(given, 1)) { _ = stream.read($0.baseAddress!, maxLength: given) }
  return UnsafePointer(buffer)
}
public func CFReadStreamCopyProperty(_ stream: CFReadStream!, _ name: CFStreamPropertyKey!) -> CFTypeRef! { stream.property(forKey: key(name)).map { $0 as AnyObject } }
public func CFWriteStreamCopyProperty(_ stream: CFWriteStream!, _ name: CFStreamPropertyKey!) -> CFTypeRef! { stream.property(forKey: key(name)).map { $0 as AnyObject } }
@discardableResult public func CFReadStreamSetProperty(_ stream: CFReadStream!, _ name: CFStreamPropertyKey!, _ value: CFTypeRef!) -> Bool { stream.setProperty(value, forKey: key(name)) }
@discardableResult public func CFWriteStreamSetProperty(_ stream: CFWriteStream!, _ name: CFStreamPropertyKey!, _ value: CFTypeRef!) -> Bool { stream.setProperty(value, forKey: key(name)) }
private func mode(_ mode: CFRunLoopMode) -> RunLoop.Mode { switch mode { case .defaultMode: .default; case .commonModes: .common; default: RunLoop.Mode(rawValue: mode.rawValue as String) } }
private func schedule(_ stream: Stream, _ loop: CFRunLoop, _ name: CFRunLoopMode) { stream.schedule(in: loop.loop, forMode: mode(name)) }
public func CFReadStreamScheduleWithRunLoop(_ stream: CFReadStream!, _ loop: CFRunLoop!, _ mode: CFRunLoopMode!) { schedule(stream, loop, mode) }
public func CFWriteStreamScheduleWithRunLoop(_ stream: CFWriteStream!, _ loop: CFRunLoop!, _ mode: CFRunLoopMode!) { schedule(stream, loop, mode) }
public func CFReadStreamUnscheduleFromRunLoop(_ stream: CFReadStream!, _ loop: CFRunLoop!, _ name: CFRunLoopMode!) { stream.remove(from: loop.loop, forMode: mode(name)) }
public func CFWriteStreamUnscheduleFromRunLoop(_ stream: CFWriteStream!, _ loop: CFRunLoop!, _ name: CFRunLoopMode!) { stream.remove(from: loop.loop, forMode: mode(name)) }
/// Streams over files and memory have no queue of their own to call back on. This calls their delegate there: bytes are available until the
/// end, then the end, once. A delegate that moves nothing is asked less and less often.
private final class Feeder: @unchecked Sendable {
  private static let all = Mutex<[ObjectIdentifier: Feeder]>([:])
  static func use(_ queue: DispatchQueue?, _ stream: Stream) {
    let id = ObjectIdentifier(stream)
    all.withLock { all in
      guard let queue else { all.removeValue(forKey: id)?.stopped.store(true, ordering: .relaxed); return }
      if let feeder = all[id], feeder.stream === stream, feeder.queue === queue { return }
      all[id]?.stopped.store(true, ordering: .relaxed)
      let feeder = Feeder(stream, queue, id); all[id] = feeder; feeder.next(after: 0)
    }
  }
  private weak var stream: Stream?
  private let queue: DispatchQueue, id: ObjectIdentifier, stopped = Atomic(false)
  private var place = -1, wait = 0.0  // both only on the queue
  private init(_ stream: Stream, _ queue: DispatchQueue, _ id: ObjectIdentifier) { self.stream = stream; self.queue = queue; self.id = id }

  private func next(after wait: Double) { queue.asyncAfter(deadline: .now() + wait) { self.turn() } }
  private func end() { Self.all.withLock { all in if all[id] === self { all[id] = nil } } }
  private func turn() {
    guard !stopped.load(ordering: .relaxed), let stream else { return end() }
    switch stream.streamStatus {
    case .closed: return end()
    case .notOpen, .opening: wait = min(max(wait * 2, 0.001), 0.05)
    case .error: end(); tell(stream, .errorOccurred); return
    case .atEnd: end(); tell(stream, .endEncountered); return
    default:
      let now = (stream.property(forKey: .fileCurrentOffsetKey) as? NSNumber)?.intValue
      wait = now == nil || now != place ? 0 : min(max(wait * 2, 0.0005), 0.02); place = now ?? -1
      tell(stream, stream is InputStream ? .hasBytesAvailable : .hasSpaceAvailable)
    }
    next(after: wait)
  }
  /// A stream without a delegate is its own.
  private func tell(_ stream: Stream, _ event: Stream.Event) { if let ears = stream.delegate, ears !== stream { ears.stream?(stream, handle: event) } }
}
private func use(_ queue: DispatchQueue?, _ stream: Stream) { if let own = stream as? any SocketStream { own.end.use(queue) } else { Feeder.use(queue, stream) } }
public func CFReadStreamSetDispatchQueue(_ stream: CFReadStream!, _ queue: DispatchQueue!) { use(queue, stream) }
public func CFWriteStreamSetDispatchQueue(_ stream: CFWriteStream!, _ queue: DispatchQueue!) { use(queue, stream) }

/// A stream's client in Core Foundation, as the delegate that Foundation asks for.
private final class Client: NSObject, StreamDelegate {
  let events: CFOptionFlags, info: CFInfo, call: (Stream, CFStreamEventType, UnsafeMutableRawPointer?) -> Void
  init(_ events: CFOptionFlags, _ info: CFInfo, _ call: @escaping (Stream, CFStreamEventType, UnsafeMutableRawPointer?) -> Void) { self.events = events; self.info = info; self.call = call }
  func stream(_ stream: Stream, handle event: Stream.Event) { if UInt(event.rawValue) & events != 0 { call(stream, CFStreamEventType(rawValue: UInt(event.rawValue)), info.pointer) } }
}
private let clientKey = UnsafeRawPointer(UnsafeMutableRawPointer.allocate(byteCount: 1, alignment: 1))
private func set(_ client: Client?, _ stream: Stream) -> Bool { stream.delegate = client; objc_setAssociatedObject(stream, clientKey, client, .OBJC_ASSOCIATION_RETAIN); return true }
@discardableResult public func CFReadStreamSetClient(_ stream: CFReadStream!, _ events: CFOptionFlags, _ callout: CFReadStreamClientCallBack!, _ context: UnsafeMutablePointer<CFStreamClientContext>!) -> Bool {
  set(callout.map { call in Client(events, CFInfo(stream: context?.pointee)) { call($0 as? InputStream, $1, $2) } }, stream)
}
@discardableResult public func CFWriteStreamSetClient(_ stream: CFWriteStream!, _ events: CFOptionFlags, _ callout: CFWriteStreamClientCallBack!, _ context: UnsafeMutablePointer<CFStreamClientContext>!) -> Bool {
  set(callout.map { call in Client(events, CFInfo(stream: context?.pointee)) { call($0 as? OutputStream, $1, $2) } }, stream)
}
extension CFStreamPropertyKey {
  public static var appendToFile: CFStreamPropertyKey { .init("kCFStreamPropertyAppendToFile") }
  public static var dataWritten: CFStreamPropertyKey { .init("kCFStreamPropertyDataWritten") }
  public static var fileCurrentOffset: CFStreamPropertyKey { .init("kCFStreamPropertyFileCurrentOffset") }
  public static var socketNativeHandle: CFStreamPropertyKey { .init("kCFStreamPropertySocketNativeHandle") }
  public static var socketRemoteHostName: CFStreamPropertyKey { .init("kCFStreamPropertySocketRemoteHostName") }
  public static var socketRemotePortNumber: CFStreamPropertyKey { .init("kCFStreamPropertySocketRemotePortNumber") }
}

// With Apple's options too, in the place of Glibc's. FoundationShadow.swift does the same with stock Swift.
@discardableResult public func setsockopt(_ socket: Int32, _ level: Int32, _ name: Int32, _ value: UnsafeRawPointer!, _ size: socklen_t) -> Int32 { simulatorSetSocketOption(socket, level, name, value, size) }
@discardableResult public func getsockopt(_ socket: Int32, _ level: Int32, _ name: Int32, _ value: UnsafeMutableRawPointer!, _ size: UnsafeMutablePointer<socklen_t>!) -> Int32 { simulatorGetSocketOption(socket, level, name, value, size) }
// SOCK_STREAM and the others are an Int32 here, as Apple's are. Code written for Linux takes them apart: Int32(SOCK_STREAM.rawValue).
extension Int32 { @_disfavoredOverload public var rawValue: UInt32 { UInt32(bitPattern: self) } }
