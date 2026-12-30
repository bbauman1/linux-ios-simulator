import Foundation
import FoundationNetworking

// Linux Foundation has URLSessionWebSocketTask, but its libcurl is built without web sockets, so every task ended with
// "unsupported URL". The task's methods are replaced here (see MethodFixes.swift) by our own in WebSocket.swift.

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
  func store<T>(_ name: String, _ value: T) {
    guard let place = place(name, T.self) else { return }
    if name.hasPrefix("_"), let queue = self.place("syncQ", DispatchQueue.self)?.pointee { queue.sync { place.pointee = value } } else { place.pointee = value }
  }
  var itsQueue: DispatchQueue { place("workQueue", DispatchQueue.self)!.pointee }
  /// Foundation doesn't use this property when its methods are replaced. Here it says that the task has nothing more to do,
  /// because `state` only changes later, on the delegate's queue. Guarded by the lock in Socket.
  var isOver: Bool { get { place("handshakeCompleted", Bool.self)?.pointee ?? false } set { store("handshakeCompleted", newValue) } }
  /// What sending and receiving end with once the task is over
  var errorAfterwards: Error { if let error, (error as? URLError)?.code != .networkConnectionLost { error } else { Socket.notConnected } }
  /// Foundation's type for this isn't public. Its first word is the object.
  var itsSession: URLSession? {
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
  /// Calls didOpenWithProtocol
  func tellOpened(_ response: HTTPURLResponse) { report { $0.urlProtocol($1, didReceive: response, cacheStoragePolicy: .notAllowed) } }
  /// Calls didCloseWith, when there is no error, and didCompleteWithError
  func tellEnded(_ error: Error?) { report { if let error { $0.urlProtocol($1, didFailWithError: error) } else { $0.urlProtocolDidFinishLoading($1) } } }
}
