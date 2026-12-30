import Dispatch

// GNUstep's URLSession has no web sockets. The work is done by Socket in frameworks/Sources/FoundationAdditions/WebSocket.swift.

@objc(NSURLSessionWebSocketTask) open class URLSessionWebSocketTask: URLSessionTask, @unchecked Sendable {
  public enum Message: Sendable { case data(Data), string(String) }
  @objc(NSURLSessionWebSocketCloseCode) public enum CloseCode: Int, Sendable {
    case invalid = 0, normalClosure = 1000, goingAway, protocolError, unsupportedData
    case noStatusReceived = 1005, abnormalClosure, invalidFramePayloadData, policyViolation, messageTooBig, mandatoryExtensionMissing, internalServerError
    case tlsHandshakeFailure = 1015
  }
  private struct Values {
    var closeCode = CloseCode.invalid, closeReason: Data?, state = URLSessionTask.State.suspended, response: URLResponse?, error: (any Error)?
    var picked: String?, isOver = false, maximum = 1 << 20
  }
  private let guarded = NSLock(), number: Int, request: URLRequest
  private var values = Values()
  let itsSession: URLSession?
  private func read<T>(_ path: KeyPath<Values, T>) -> T { guarded.lock(); defer { guarded.unlock() }; return values[keyPath: path] }
  private func write<T>(_ path: WritableKeyPath<Values, T>, _ value: T) { guarded.lock(); defer { guarded.unlock() }; values[keyPath: path] = value }
  nonisolated(unsafe) private static var last = 1 << 20
  private static let counting = NSLock()

  init(_ session: URLSession, _ request: URLRequest) {
    itsSession = session; self.request = request
    Self.counting.lock(); Self.last += 1; number = Self.last; Self.counting.unlock()
    super.init()
  }

  @objc open var closeCode: CloseCode { read(\.closeCode) }
  @objc open var closeReason: Data? { read(\.closeReason) }
  @objc open var maximumMessageSize: Int { get { read(\.maximum) } set { write(\.maximum, newValue) } }
  open override var state: URLSessionTask.State { read(\.state) }
  open override var response: URLResponse? { read(\.response) }
  open override var error: (any Error)? { read(\.error) }
  open override var originalRequest: URLRequest? { request }
  open override var currentRequest: URLRequest? { request }
  open override var taskIdentifier: Int { number }

  open override func resume() { Socket.of(self)?.resume() }
  open override func suspend() {}
  open override func cancel() { Socket.of(self)?.cancel() }
  @objc(cancelWithCloseCode:reason:) open func cancel(with closeCode: CloseCode, reason: Data?) { Socket.of(self)?.close(closeCode, reason) }
  public func send(_ message: Message, completionHandler: @escaping @Sendable ((any Error)?) -> Void) {
    guard let socket = Socket.of(self) else { return completionHandler(errorAfterwards) }
    socket.send(message, completionHandler)
  }
  public func receive(completionHandler: @escaping @Sendable (Result<Message, any Error>) -> Void) {
    guard let socket = Socket.of(self) else { return completionHandler(.failure(errorAfterwards)) }
    socket.receive(completionHandler)
  }
  @nonobjc public func sendPing(pongReceiveHandler: @escaping @Sendable ((any Error)?) -> Void) {
    guard let socket = Socket.of(self) else { return pongReceiveHandler(errorAfterwards) }
    socket.ping(pongReceiveHandler)
  }
  public func send(_ message: Message) async throws {
    try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, any Error>) in send(message) { if let e = $0 { c.resume(throwing: e) } else { c.resume() } } }
  }
  public func receive() async throws -> Message { try await withCheckedThrowingContinuation { c in receive { c.resume(with: $0) } } }

  // MARK: What Socket needs

  var isOver: Bool { get { read(\.isOver) } set { write(\.isOver, newValue) } }
  private var errorAfterwards: any Error { if let error, (error as? URLError)?.code != .networkConnectionLost { error } else { Socket.notConnected } }
  func store<T>(_ name: String, _ value: T) {
    switch name {
    case "closeCode": if let v = value as? CloseCode { write(\.closeCode, v) }
    case "closeReason": write(\.closeReason, value as? Data)
    case "_state": if let v = value as? URLSessionTask.State { write(\.state, v) }
    case "_response": write(\.response, value as? URLResponse)
    case "protocolPicked": write(\.picked, value as? String)
    case "error": write(\.error, value as? any Error)
    default: break
    }
  }
  private func tell(_ body: @escaping @Sendable (URLSession, (any URLSessionTaskDelegate)?, (any URLSessionWebSocketDelegate)?) -> Void) {
    guard let session = itsSession else { return }
    session.delegateQueue.addOperation { [self] in
      let one = delegate ?? session.delegate as? any URLSessionTaskDelegate
      body(session, one, one as? any URLSessionWebSocketDelegate)
    }
  }
  func tellOpened(_ response: HTTPURLResponse) {
    write(\.response, response); let picked = read(\.picked)
    tell { [self] session, _, d in d?.urlSession?(session, webSocketTask: self, didOpenWithProtocol: picked) }
  }
  func tellEnded(_ error: (any Error)?) {
    write(\.state, .completed); let code = closeCode, reason = closeReason
    tell { [self] session, one, d in
      if error == nil { d?.urlSession?(session, webSocketTask: self, didCloseWith: code, reason: reason) }
      one?.urlSession?(session, task: self, didCompleteWithError: error)
    }
  }
}

@objc(NSURLSessionWebSocketDelegate) public protocol URLSessionWebSocketDelegate: URLSessionTaskDelegate {
  @objc(URLSession:webSocketTask:didOpenWithProtocol:)
  optional func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?)
  @objc(URLSession:webSocketTask:didCloseWithCode:reason:)
  optional func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?)
}

extension URLSession {
  public func webSocketTask(with request: URLRequest) -> URLSessionWebSocketTask { URLSessionWebSocketTask(self, request) }
  public func webSocketTask(with url: URL) -> URLSessionWebSocketTask { webSocketTask(with: URLRequest(url: url)) }
  public func webSocketTask(with url: URL, protocols: [String]) -> URLSessionWebSocketTask {
    var request = URLRequest(url: url)
    if !protocols.isEmpty { request.setValue(protocols.joined(separator: ", "), forHTTPHeaderField: "Sec-WebSocket-Protocol") }
    return webSocketTask(with: request)
  }
}
