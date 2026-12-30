import Foundation
import FoundationNetworking

// Linux Foundation has URLSessionWebSocketTask, but its libcurl is built without web sockets, so every task ended with
// "unsupported URL". The task's methods are replaced here (see MethodFixes.swift) and speak RFC 6455 themselves, over the
// Network module's TCP and TLS. That library is only loaded by the first task.

private typealias Task = URLSessionWebSocketTask

#if !SIM_OBJC_RUNTIME
private struct FieldInfo { var name: UnsafePointer<CChar>?, release: (@convention(c) (UnsafePointer<CChar>?) -> Void)?, isStrong = false, isVar = false }
@_silgen_name("swift_reflectionMirror_recursiveCount") private func fieldCount(_: Any.Type) -> Int
@_silgen_name("swift_reflectionMirror_recursiveChildMetadata") private func fieldType(_: Any.Type, index: Int, fieldMetadata: UnsafeMutablePointer<FieldInfo>) -> Any.Type
@_silgen_name("swift_reflectionMirror_recursiveChildOffset") private func fieldOffset(_: Any.Type, index: Int) -> Int
/// Where the task keeps its properties. Foundation's setters for them are private, and left out of its library, so the values
/// are stored in place. Mirror finds properties the same way.
private let fields: [String: (type: Any.Type, offset: Int)] = {
  var all: [String: (Any.Type, Int)] = [:]
  for i in 0..<fieldCount(URLSessionWebSocketTask.self) {
    var info = FieldInfo()
    let type = fieldType(URLSessionWebSocketTask.self, index: i, fieldMetadata: &info)
    if let name = info.name { all[String(cString: name)] = (type, fieldOffset(URLSessionWebSocketTask.self, index: i)) }
    info.release?(info.name)
  }
  return all
}()
extension URLSessionWebSocketTask {
  private func place<T>(_ name: String, _ type: T.Type) -> UnsafeMutablePointer<T>? {
    guard let field = fields[name], field.type == type else { return nil }
    return (Unmanaged.passUnretained(self).toOpaque() + field.offset).assumingMemoryBound(to: type)
  }
  fileprivate func store<T>(_ name: String, _ value: T) {
    guard let place = place(name, T.self) else { return }
    if name.hasPrefix("_"), let queue = self.place("syncQ", DispatchQueue.self)?.pointee { queue.sync { place.pointee = value } } else { place.pointee = value }
  }
  fileprivate var itsQueue: DispatchQueue { place("workQueue", DispatchQueue.self)!.pointee }
  /// Foundation doesn't use this property when its methods are replaced. Here it says that the task has nothing more to do,
  /// because `state` only changes later, on the delegate's queue. Guarded by the lock in Socket.
  fileprivate var isOver: Bool { get { place("handshakeCompleted", Bool.self)?.pointee ?? false } set { store("handshakeCompleted", newValue) } }
  /// What sending and receiving end with once the task is over
  fileprivate var errorAfterwards: Error { if let error, (error as? URLError)?.code != .networkConnectionLost { error } else { Socket.notConnected } }
  /// Foundation's type for this isn't public. Its first word is the object.
  fileprivate var itsSession: URLSession? {
    guard let field = fields["session"] else { return nil }
    return (Unmanaged.passUnretained(self).toOpaque() + field.offset).load(as: AnyObject?.self) as? URLSession
  }
  @_silgen_name("tapsim_ws_resume") public func _socketResume() { Socket.of(self)?.resume() }
  @_silgen_name("tapsim_ws_cancel") public func _socketCancel() { Socket.of(self)?.cancel() }
  @_silgen_name("tapsim_ws_close") public func _socketClose(with code: CloseCode, reason: Data?) { Socket.of(self)?.close(code, reason) }
  @_silgen_name("tapsim_ws_send") public func _socketSend(_ message: Message, completionHandler: @Sendable @escaping (Error?) -> Void) {
    guard let socket = Socket.of(self) else { return completionHandler(errorAfterwards) }
    socket.send(message, completionHandler)
  }
  @_silgen_name("tapsim_ws_receive") public func _socketReceive(completionHandler: @Sendable @escaping (Result<Message, Error>) -> Void) {
    guard let socket = Socket.of(self) else { return completionHandler(.failure(errorAfterwards)) }
    socket.receive(completionHandler)
  }
  @_silgen_name("tapsim_ws_ping") public func _socketPing(pongReceiveHandler: @Sendable @escaping (Error?) -> Void) {
    guard let socket = Socket.of(self) else { return pongReceiveHandler(errorAfterwards) }
    socket.ping(pongReceiveHandler)
  }
  // Foundation's own async versions call its handler versions directly, not through the method table.
  @_silgen_name("tapsim_ws_send_async") public func _socketSend(_ message: Message) async throws {
    try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in _socketSend(message) { if let e = $0 { c.resume(throwing: e) } else { c.resume() } } }
  }
  @_silgen_name("tapsim_ws_receive_async") public func _socketReceive() async throws -> Message {
    try await withCheckedThrowingContinuation { c in _socketReceive { c.resume(with: $0) } }
  }
  @_silgen_name("tapsim_ws_ping_async") public func _socketPing() async throws {
    try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in _socketPing { if let e = $0 { c.resume(throwing: e) } else { c.resume() } } }
  }
}
let socketMethods: [(type: AnyClass, old: String, new: String)] = {
  let task = "$s20FoundationNetworking23URLSessionWebSocketTaskC"
  return [
    ("6resumeyyF", "resume"), ("6cancelyyF", "cancel"), ("6cancel4with6reasonyAC9CloseCodeO_0A10Essentials4DataVSgtF", "close"),
    ("4send_17completionHandleryAC7MessageO_ys5Error_pSgYbctF", "send"), ("7receive17completionHandleryys6ResultOyAC7MessageOs5Error_pGYbc_tF", "receive"),
    ("8sendPing18pongReceiveHandleryys5Error_pSgYbc_tF", "ping"), ("4sendyyAC7MessageOYaKFTu", "send_asyncTu"),
    ("7receiveAC7MessageOyYaKFTu", "receive_asyncTu"), ("8sendPingyyYaKFTu", "ping_asyncTu"),
  ].map { (URLSessionWebSocketTask.self, task + $0.0, "tapsim_ws_" + $0.1) }
}()
extension URLSessionWebSocketTask {
  /// Foundation's own way to call the delegate and to let go of the task. It has to happen on Foundation's queue, where
  /// the session also adds a new task to its list.
  private func report(_ body: (URLProtocolClient, URLProtocol) -> Void) {
    itsQueue.sync { let p = URLProtocol(task: self, cachedResponse: nil, client: nil); if let client = p.client { body(client, p) } }
  }
  fileprivate func tellOpened(_ response: HTTPURLResponse) { report { $0.urlProtocol($1, didReceive: response, cacheStoragePolicy: .notAllowed) } }  // calls didOpenWithProtocol
  /// Calls didCloseWith and didCompleteWithError.
  fileprivate func tellEnded(_ error: Error?) { report { if let error { $0.urlProtocol($1, didFailWithError: error) } else { $0.urlProtocolDidFinishLoading($1) } } }
}
private let networkLibrary = "libNetwork.so"
#else
// GNUstep has no such task, so this is the whole of it.
@objc public protocol URLSessionWebSocketDelegate: URLSessionTaskDelegate {
  @objc(URLSession:webSocketTask:didOpenWithProtocol:) optional func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?)
  @objc(URLSession:webSocketTask:didCloseWithCode:reason:) optional func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?)
}
open class URLSessionWebSocketTask: URLSessionTask, @unchecked Sendable {
  @objc(NSURLSessionWebSocketCloseCode) public enum CloseCode: Int, Sendable {
    case invalid = 0, normalClosure = 1000, goingAway, protocolError, unsupportedData, noStatusReceived = 1005, abnormalClosure, invalidFramePayloadData
    case policyViolation, messageTooBig, mandatoryExtensionMissing, internalServerError, tlsHandshakeFailure = 1015
  }
  public enum Message: Sendable { case data(Data), string(String) }

  private let lock = NSRecursiveLock()
  private var values: [String: Any] = [:]
  private var request: URLRequest?, number = 0, limit = 1 << 20, over = false
  fileprivate var itsSession: URLSession?
  private func value<T>(_ name: String) -> T? { lock.lock(); defer { lock.unlock() }; return values[name] as? T }
  fileprivate func store(_ name: String, _ value: Any?) { lock.lock(); values[name] = value; lock.unlock() }
  fileprivate var isOver: Bool { get { lock.lock(); defer { lock.unlock() }; return over } set { lock.lock(); over = newValue; lock.unlock() } }
  fileprivate var errorAfterwards: Error { if let error, (error as? URLError)?.code != .networkConnectionLost { error } else { Socket.notConnected } }

  fileprivate convenience init(_ request: URLRequest, _ session: URLSession) {
    self.init()
    self.request = request; itsSession = session; number = Int(session._addForeignTask(self))
  }
  open override var taskIdentifier: Int { number }
  open override var originalRequest: URLRequest? { request }
  open override var currentRequest: URLRequest? { request }
  open override var state: URLSessionTask.State { value("_state") ?? .suspended }
  open override var response: URLResponse? { value("_response") }
  open override var error: Error? { value("error") }
  open var closeCode: CloseCode { value("closeCode") ?? .invalid }
  open var closeReason: Data? { value("closeReason") }
  open var maximumMessageSize: Int { get { lock.lock(); defer { lock.unlock() }; return limit } set { lock.lock(); limit = newValue; lock.unlock() } }

  open override func resume() { Socket.of(self)?.resume() }
  open override func suspend() {}
  open override func cancel() { Socket.of(self)?.cancel() }
  open func cancel(with closeCode: CloseCode, reason: Data?) { Socket.of(self)?.close(closeCode, reason) }
  open func send(_ message: Message, completionHandler: @escaping @Sendable (Error?) -> Void) {
    guard let socket = Socket.of(self) else { return completionHandler(errorAfterwards) }
    socket.send(message, completionHandler)
  }
  open func receive(completionHandler: @escaping @Sendable (Result<Message, Error>) -> Void) {
    guard let socket = Socket.of(self) else { return completionHandler(.failure(errorAfterwards)) }
    socket.receive(completionHandler)
  }
  open func sendPing(pongReceiveHandler: @escaping @Sendable (Error?) -> Void) {
    guard let socket = Socket.of(self) else { return pongReceiveHandler(errorAfterwards) }
    socket.ping(pongReceiveHandler)
  }
  public func send(_ message: Message) async throws {
    try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in send(message) { if let e = $0 { c.resume(throwing: e) } else { c.resume() } } }
  }
  public func receive() async throws -> Message { try await withCheckedThrowingContinuation { c in receive { c.resume(with: $0) } } }
  public func sendPing() async throws {
    try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in sendPing { if let e = $0 { c.resume(throwing: e) } else { c.resume() } } }
  }

  private var listener: (any URLSessionWebSocketDelegate)? { delegate as? any URLSessionWebSocketDelegate ?? itsSession?.delegate as? any URLSessionWebSocketDelegate }
  fileprivate func tellOpened(_ response: HTTPURLResponse) {
    store("_response", response)
    let name: String? = value("protocolPicked")
    itsSession?.delegateQueue.addOperation { [self] in if let session = itsSession { listener?.urlSession?(session, webSocketTask: self, didOpenWithProtocol: name) } }
  }
  fileprivate func tellEnded(_ error: Error?) {
    store("_state", URLSessionTask.State.completed)
    itsSession?.delegateQueue.addOperation { [self] in
      guard let session = itsSession else { return }
      if error == nil { listener?.urlSession?(session, webSocketTask: self, didCloseWith: closeCode, reason: closeReason) }
      (delegate ?? session.delegate as? any URLSessionTaskDelegate)?.urlSession?(session, task: self, didCompleteWithError: error)
      session._dropForeignTask(self)
    }
  }
}
extension URLSession {
  public func webSocketTask(with request: URLRequest) -> URLSessionWebSocketTask { URLSessionWebSocketTask(request, self) }
  public func webSocketTask(with url: URL) -> URLSessionWebSocketTask { webSocketTask(with: URLRequest(url: url)) }
  public func webSocketTask(with url: URL, protocols: [String]) -> URLSessionWebSocketTask {
    var request = URLRequest(url: url)
    if !protocols.isEmpty { request.setValue(protocols.joined(separator: ", "), forHTTPHeaderField: "Sec-WebSocket-Protocol") }
    return webSocketTask(with: request)
  }
}
private let networkLibrary = "libswiftNetwork.so"
#endif

private typealias PipeHandler = @convention(c) (UnsafeMutableRawPointer, Int32, UnsafeRawPointer?, Int, Int32) -> Void
/// Pipe.swift in the Network module, which lies next to this library.
private struct Pipes: @unchecked Sendable {
  let open: @convention(c) (UnsafePointer<CChar>, UInt16, Int32, UnsafePointer<CChar>?, UInt16, UnsafePointer<CChar>?, UnsafeMutableRawPointer, PipeHandler) -> UnsafeMutableRawPointer
  let send: @convention(c) (UnsafeMutableRawPointer, UnsafeRawPointer, Int) -> Void
  let close: @convention(c) (UnsafeMutableRawPointer) -> Void
  static let shared: Pipes? = {
    guard let library = dlopen(networkLibrary, RTLD_NOW), let open = dlsym(library, "tapsim_pipe_open"), let send = dlsym(library, "tapsim_pipe_send"), let close = dlsym(library, "tapsim_pipe_close") else { return nil }
    return Pipes(open: unsafeBitCast(open, to: (@convention(c) (UnsafePointer<CChar>, UInt16, Int32, UnsafePointer<CChar>?, UInt16, UnsafePointer<CChar>?, UnsafeMutableRawPointer, PipeHandler) -> UnsafeMutableRawPointer).self),
                 send: unsafeBitCast(send, to: (@convention(c) (UnsafeMutableRawPointer, UnsafeRawPointer, Int) -> Void).self),
                 close: unsafeBitCast(close, to: (@convention(c) (UnsafeMutableRawPointer) -> Void).self))
  }()
}

/// What one task does. Everything but `of` happens on `work`.
private final class Socket: @unchecked Sendable {
  static let notConnected = NSError(domain: NSPOSIXErrorDomain, code: 57, userInfo: [NSLocalizedDescriptionKey: "Socket is not connected"])  // Apple's number for ENOTCONN, which apps compare with
  private static let tooLong = NSError(domain: NSPOSIXErrorDomain, code: 40, userInfo: [NSLocalizedDescriptionKey: "Message too long"])
  private static let lock = NSLock()
  nonisolated(unsafe) private static var all: [ObjectIdentifier: Socket] = [:]
  /// nil when the task is over
  static func of(_ task: Task) -> Socket? {
    lock.withLock {
      if let socket = all[ObjectIdentifier(task)] { return socket }
      guard !task.isOver, task.state != .completed, let session = task.itsSession else { return nil }
      let socket = Socket(task, session)
      all[ObjectIdentifier(task)] = socket
      return socket
    }
  }

  private enum Phase { case idle, connecting, open, closing, over }
  private let task: Task, session: URLSession, work = DispatchQueue(label: "URLSessionWebSocketTask")
  private var phase = Phase.idle, pipe: UnsafeMutableRawPointer?, key = "", timer: DispatchWorkItem?
  private var early: [(bytes: [UInt8], done: @Sendable (Error?) -> Void)] = []  // frames that wait for the handshake
  private var received: [Task.Message] = [], receivers: [@Sendable (Result<Task.Message, Error>) -> Void] = [], pongs: [@Sendable (Error?) -> Void] = []
  private var input: [UInt8] = [], message: [UInt8] = [], messageKind: UInt8 = 0
  private var failure: Error?  // why nothing can be received any more

  init(_ task: Task, _ session: URLSession) { self.task = task; self.session = session }
  private func tell(_ body: @escaping @Sendable () -> Void) { session.delegateQueue.addOperation(body) }

  // MARK: What the app calls

  func resume() {
    work.async { [self] in
      guard phase == .idle else { return }
      phase = .connecting
      task.store("_state", URLSessionTask.State.running)
      connect()
    }
  }
  func cancel() { work.async { [self] in finish(urlError(.cancelled)) } }
  func close(_ code: Task.CloseCode, _ reason: Data?) {
    work.async { [self] in
      guard phase == .open else { return finish(urlError(.cancelled)) }
      task.store("closeCode", code); task.store("closeReason", reason)
      beginClosing(code.rawValue, reason ?? Data())
    }
  }
  func send(_ message: Task.Message, _ done: @escaping @Sendable (Error?) -> Void) {
    work.async { [self] in
      let bytes = switch message {
      case .data(let data): Self.frame(2, [UInt8](data))
      case .string(let text): Self.frame(1, Array(text.utf8))
      @unknown default: [UInt8]()
      }
      switch phase {
      case .idle, .connecting: early.append((bytes, done))
      case .open: write(bytes); tell { done(nil) }
      case .closing, .over: let error = failure ?? Self.notConnected; tell { done(error) }
      }
    }
  }
  func receive(_ done: @escaping @Sendable (Result<Task.Message, Error>) -> Void) { work.async { [self] in receivers.append(done); deliver() } }
  func ping(_ done: @escaping @Sendable (Error?) -> Void) {
    work.async { [self] in
      switch phase {
      case .idle, .connecting: early.append((Self.frame(9, []), { _ in })); pongs.append(done)
      case .open: pongs.append(done); write(Self.frame(9, []))
      case .closing, .over: let error = failure ?? Self.notConnected; tell { done(error) }
      }
    }
  }

  // MARK: Opening

  private func connect() {
    guard let request = task.originalRequest, let url = request.url, let host = url.host, !host.isEmpty, let scheme = url.scheme?.lowercased(), ["ws", "wss", "http", "https"].contains(scheme),
          (1...65535).contains(url.port ?? 80) else { return finish(urlError(.unsupportedURL)) }
    guard let pipes = Pipes.shared else { return finish(urlError(.unsupportedURL, "Web sockets need the Network module's library, \(networkLibrary), next to Foundation's")) }
    let isSecure = scheme == "wss" || scheme == "https", port = url.port ?? (isSecure ? 443 : 80)
    let seconds = request.timeoutInterval > 0 ? request.timeoutInterval : 60
    let item = DispatchWorkItem { [weak self] in guard let self else { return }; finish(urlError(.timedOut)) }
    timer = item; work.asyncAfter(deadline: .now() + seconds, execute: item)
    let proxy = Self.proxy(for: host, port, isSecure: isSecure)
    let context = Unmanaged.passRetained(self).toOpaque()  // until event 3
    pipe = pipes.open(host, UInt16(port), isSecure ? 1 : 0, proxy?.host, proxy?.port ?? 0, proxy?.request, context) { context, event, bytes, count, code in
      let me = Unmanaged<Socket>.fromOpaque(context)
      let socket = event == 3 ? me.takeRetainedValue() : me.takeUnretainedValue(), data = bytes.map { [UInt8](UnsafeRawBufferPointer(start: $0, count: count)) } ?? []
      socket.work.async {
        switch event {
        case 1: socket.shakeHands()
        case 2: socket.input += data; socket.read()
        default: socket.ended(count, code)
        }
      }
    }
  }

  /// The proxy that the environment names, as curl reads it. Machines in the cloud often reach the outside only through one.
  private static func proxy(for host: String, _ port: Int, isSecure: Bool) -> (host: String, port: UInt16, request: String)? {
    let environment = ProcessInfo.processInfo.environment
    func value(_ names: String...) -> String? { names.lazy.compactMap { environment[$0] }.first { !$0.isEmpty } }
    let name = host.lowercased()
    if name == "localhost" || name == "::1" || name.hasPrefix("127.") { return nil }
    for item in (value("no_proxy", "NO_PROXY") ?? "").lowercased().split(whereSeparator: { ", ".contains($0) }) {
      let domain = item.drop { $0 == "." }
      if item == "*" || name == domain || name.hasSuffix("." + domain) { return nil }
    }
    guard var address = isSecure ? value("https_proxy", "HTTPS_PROXY", "all_proxy", "ALL_PROXY") : value("http_proxy", "all_proxy", "ALL_PROXY") else { return nil }
    if !address.contains("://") { address = "http://" + address }
    guard let url = URL(string: address), url.scheme == "http", let proxy = url.host else { return nil }
    let place = (host.contains(":") ? "[\(host)]" : host) + ":\(port)"
    var request = "CONNECT \(place) HTTP/1.1\r\nHost: \(place)\r\n"
    if let user = url.user(percentEncoded: false) { request += "Proxy-Authorization: Basic \(Data("\(user):\(url.password(percentEncoded: false) ?? "")".utf8).base64EncodedString())\r\n" }
    return (proxy, UInt16(clamping: url.port ?? 1080), request + "\r\n")
  }

  private func shakeHands() {
    guard phase == .connecting, let request = task.originalRequest, let url = request.url, var parts = URLComponents(url: url, resolvingAgainstBaseURL: true), let host = url.host else { return }
    key = Data((0..<16).map { _ in UInt8.random(in: 0...255) }).base64EncodedString()
    let isSecure = ["wss", "https"].contains(url.scheme?.lowercased())
    parts.scheme = isSecure ? "https" : "http"
    var headers: [(name: String, value: String)] = []
    func set(_ name: String, _ value: String) { headers.removeAll { $0.name.caseInsensitiveCompare(name) == .orderedSame }; headers.append((name, value)) }
    let named = host.contains(":") && !host.hasPrefix("[") ? "[\(host)]" : host
    set("Host", url.port.map { $0 == (isSecure ? 443 : 80) ? named : "\(named):\($0)" } ?? named)
    if request.httpShouldHandleCookies, session.configuration.httpShouldSetCookies, let web = parts.url, let cookies = session.configuration.httpCookieStorage?.cookies(for: web), !cookies.isEmpty {
      for (name, value) in HTTPCookie.requestHeaderFields(with: cookies) { set(name, value) }
    }
    for (name, value) in session.configuration.httpAdditionalHeaders ?? [:] { if let name = name as? String { set(name, "\(value)") } }
    for (name, value) in request.allHTTPHeaderFields ?? [:] { set(name.replacingOccurrences(of: "Sec-Websocket-", with: "Sec-WebSocket-"), value) }  // URLRequest changes the case
    set("Upgrade", "websocket"); set("Connection", "Upgrade"); set("Sec-WebSocket-Key", key); set("Sec-WebSocket-Version", "13")
    let path = (parts.percentEncodedPath.isEmpty ? "/" : parts.percentEncodedPath) + (parts.percentEncodedQuery.map { "?" + $0 } ?? "")
    func clean(_ text: String) -> String { String(String.UnicodeScalarView(text.unicodeScalars.filter { $0 != "\r" && $0 != "\n" })) }
    write(Array("GET \(path) HTTP/1.1\r\n\(headers.map { clean("\($0.name): \($0.value)") + "\r\n" }.joined())\r\n".utf8))
  }
  /// False when the answer isn't complete, or isn't the right one.
  private func readAnswer() -> Bool {
    guard let end = input.indices.dropLast(3).first(where: { input[$0] == 13 && input[$0 + 1] == 10 && input[$0 + 2] == 13 && input[$0 + 3] == 10 }) else {
      if input.count > 1 << 18 { finish(urlError(.badServerResponse)) }
      return false
    }
    let lines = String(decoding: input[..<end], as: UTF8.self).components(separatedBy: "\r\n")
    input.removeSubrange(...(end + 3))
    let status = lines[0].split(separator: " ", maxSplits: 2)
    var fields: [String: String] = [:]
    for line in lines.dropFirst() {
      guard let colon = line.firstIndex(of: ":") else { continue }
      let name = String(line[..<colon]), value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
      let known = fields.keys.first { $0.caseInsensitiveCompare(name) == .orderedSame }
      fields[known ?? name] = known.map { fields[$0]! + ", " + value } ?? value
    }
    guard status.count > 1, status[0].hasPrefix("HTTP/1."), let code = Int(status[1]), let url = task.originalRequest?.url,
          let response = HTTPURLResponse(url: url, statusCode: code, httpVersion: String(status[0]), headerFields: fields) else { finish(urlError(.badServerResponse)); return false }
    func field(_ name: String) -> String? { response.value(forHTTPHeaderField: name) }
    let accept = Data(Self.sha1(Array((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").utf8))).base64EncodedString()
    guard code == 101, field("Upgrade")?.lowercased() == "websocket", field("Sec-WebSocket-Accept") == accept, field("Sec-WebSocket-Extensions") == nil else {
      task.store("_response", response as URLResponse?)
      finish(urlError(.badServerResponse))
      return false
    }
    if let web = Self.webURL(url), let storage = session.configuration.httpCookieStorage, session.configuration.httpShouldSetCookies {
      storage.setCookies(HTTPCookie.cookies(withResponseHeaderFields: fields, for: web), for: web, mainDocumentURL: nil)
    }
    timer?.cancel()
    phase = .open
    task.store("protocolPicked", field("Sec-WebSocket-Protocol"))
    task.tellOpened(response)
    for (bytes, done) in early { write(bytes); tell { done(nil) } }
    early = []
    return true
  }
  private static func webURL(_ url: URL) -> URL? {
    var parts = URLComponents(url: url, resolvingAgainstBaseURL: true)
    parts?.scheme = ["wss", "https"].contains(url.scheme?.lowercased()) ? "https" : "http"
    return parts?.url
  }
  // MARK: Frames

  private func write(_ bytes: [UInt8]) { if let pipe { Pipes.shared?.send(pipe, bytes, bytes.count) } }
  private static func frame(_ kind: UInt8, _ body: [UInt8]) -> [UInt8] {
    var out: [UInt8] = [0x80 | kind]
    out.reserveCapacity(body.count + 14)
    switch body.count {
    case ..<126: out.append(0x80 | UInt8(body.count))
    case ..<65536: out += [0x80 | 126, UInt8(body.count >> 8), UInt8(body.count & 255)]
    default: out.append(0x80 | 127); for shift in stride(from: 56, through: 0, by: -8) { out.append(UInt8(truncatingIfNeeded: body.count >> shift)) }
    }
    let mask = (0..<4).map { _ in UInt8.random(in: 0...255) }
    out += mask
    for (i, byte) in body.enumerated() { out.append(byte ^ mask[i & 3]) }
    return out
  }
  private func read() {
    if phase == .connecting, !readAnswer() { return }
    var at = 0
    defer { input.removeFirst(min(at, input.count)) }
    while phase == .open || phase == .closing, input.count - at >= 2 {
      let first = input[at], kind = first & 15, isLast = first & 0x80 != 0
      var length = Int(input[at + 1] & 127), head = 2
      let isControl = kind >= 8
      guard first & 0x70 == 0, input[at + 1] & 0x80 == 0, [0, 1, 2, 8, 9, 10].contains(kind), !isControl || isLast && length < 126, isControl || (kind == 0) == (messageKind != 0) else { return refuse(1002) }
      if length >= 126 {
        let extra = length == 126 ? 2 : 8
        guard input.count - at >= 2 + extra else { return }
        if extra == 8, input[at + 2] & 0x80 != 0 { return refuse(1002) }
        length = input[(at + 2)..<(at + 2 + extra)].reduce(0) { $0 << 8 | Int($1) }
        head += extra
      }
      let limit = task.maximumMessageSize
      if !isControl, limit > 0, length > limit - message.count { failure = Self.tooLong; return refuse(1009) }
      guard input.count - at - head >= length else { return }
      let body = Array(input[(at + head)..<(at + head + length)])
      at += head + length
      switch kind {
      case 8: return closed(body)
      case 9: if phase == .open { write(Self.frame(10, body)) }
      case 10: if !pongs.isEmpty { let done = pongs.removeFirst(); tell { done(nil) } }
      default:
        message += body
        if kind != 0 { messageKind = kind }
        guard isLast else { continue }
        if messageKind == 1 {
          guard let text = String(validating: message, as: UTF8.self) else { return refuse(1007) }
          received.append(.string(text))
        } else { received.append(.data(Data(message))) }
        message = []; messageKind = 0
        deliver()
      }
    }
  }
  /// Messages that came before the end can still be received after it.
  private func deliver() {
    while !receivers.isEmpty, !received.isEmpty { let done = receivers.removeFirst(), item = received.removeFirst(); tell { done(.success(item)) } }
    guard phase == .closing || phase == .over else { return }
    let error = failure ?? Self.notConnected
    for done in receivers { tell { done(.failure(error)) } }
    receivers = []
    if phase == .over, received.isEmpty { forget() }
  }

  // MARK: Closing

  /// Sends the close frame, and gives the other side three seconds to answer it.
  private func beginClosing(_ code: Int, _ reason: Data) {
    phase = .closing
    // 1005, 1006 and 1015 only exist on this side, and never travel.
    write(Self.frame(8, code < 1000 || [1005, 1006, 1015].contains(code) ? [] : [UInt8(code >> 8), UInt8(code & 255)] + reason.prefix(123)))
    let item = DispatchWorkItem { [weak self] in self?.finish(nil) }
    timer = item; work.asyncAfter(deadline: .now() + 3, execute: item)
    deliver()
  }
  /// The other side broke the rules.
  private func refuse(_ code: Int) {
    guard phase == .open else { return finish(nil) }
    task.store("closeCode", Task.CloseCode(rawValue: code) ?? .protocolError)
    write(Self.frame(8, [UInt8(code >> 8), UInt8(code & 255)]))
    finish(failure ?? urlError(.networkConnectionLost))
  }
  private func closed(_ body: [UInt8]) {
    if phase == .open {
      let code = body.count >= 2 ? Int(body[0]) << 8 | Int(body[1]) : 1005
      write(Self.frame(8, body))
      task.store("closeCode", Task.CloseCode(rawValue: code) ?? .invalid)
      task.store("closeReason", body.count > 2 ? Data(body[2...]) : nil)
    }
    finish(nil)
  }
  private func ended(_ kind: Int, _ code: Int32) {
    if phase == .closing { return finish(nil) }
    if phase == .open { task.store("closeCode", Task.CloseCode.abnormalClosure); return finish(urlError(.networkConnectionLost)) }
    let reason: URLError.Code = switch (kind, code) {
    case (0, _): .networkConnectionLost
    case (1, ETIMEDOUT): .timedOut
    case (1, ENETUNREACH): .notConnectedToInternet
    case (2, _): .cannotFindHost
    case (3, -9814): .serverCertificateHasBadDate
    case (3, -9807), (3, -9843): .serverCertificateUntrusted
    case (3, _): .secureConnectionFailed
    default: .cannotConnectToHost
    }
    finish(urlError(reason))
  }
  private func urlError(_ code: URLError.Code, _ text: String? = nil) -> URLError {
    var info: [String: Any] = [:]
    if let url = task.originalRequest?.url { info[NSURLErrorFailingURLErrorKey] = url; info[NSURLErrorFailingURLStringErrorKey] = url.absoluteString }
    if let text { info[NSLocalizedDescriptionKey] = text }
    return URLError(code, userInfo: info)
  }
  /// nil when the close frames went both ways
  private func finish(_ error: Error?) {
    guard phase != .over else { return }
    let wasOpen = phase == .open || phase == .closing
    phase = .over
    timer?.cancel()
    if let pipe { Pipes.shared?.close(pipe) }
    pipe = nil
    if failure == nil, let error, !wasOpen || (error as? URLError)?.code == .cancelled { failure = error }
    let reason = failure ?? Self.notConnected
    for (_, done) in early { tell { done(reason) } }
    for done in pongs { tell { done(reason) } }
    early = []; pongs = []; input = []
    deliver()
    if let error {
      task.store("error", error as Error?)
    }
    task.tellEnded(error)
  }
  private func forget() { Self.lock.withLock { task.isOver = true; Self.all[ObjectIdentifier(task)] = nil } }

  private static func sha1(_ input: [UInt8]) -> [UInt8] {
    var h: [UInt32] = [0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476, 0xc3d2e1f0], data = input + [0x80]
    while data.count % 64 != 56 { data.append(0) }
    for shift in stride(from: 56, through: 0, by: -8) { data.append(UInt8(truncatingIfNeeded: (input.count * 8) >> shift)) }
    func turn(_ x: UInt32, _ n: UInt32) -> UInt32 { x << n | x >> (32 - n) }
    for block in stride(from: 0, to: data.count, by: 64) {
      var w = (0..<16).map { i in (0..<4).reduce(UInt32(0)) { $0 << 8 | UInt32(data[block + i * 4 + $1]) } }
      for i in 16..<80 { w.append(turn(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1)) }
      var (a, b, c, d, e) = (h[0], h[1], h[2], h[3], h[4])
      for i in 0..<80 {
        let (f, k): (UInt32, UInt32) = switch i {
        case ..<20: (b & c | ~b & d, 0x5a827999)
        case ..<40: (b ^ c ^ d, 0x6ed9eba1)
        case ..<60: (b & c | b & d | c & d, 0x8f1bbcdc)
        default: (b ^ c ^ d, 0xca62c1d6)
        }
        (a, b, c, d, e) = (turn(a, 5) &+ f &+ e &+ k &+ w[i], a, turn(b, 30), c, d)
      }
      h[0] &+= a; h[1] &+= b; h[2] &+= c; h[3] &+= d; h[4] &+= e
    }
    return h.flatMap { [UInt8($0 >> 24), UInt8($0 >> 16 & 255), UInt8($0 >> 8 & 255), UInt8($0 & 255)] }
  }
}
