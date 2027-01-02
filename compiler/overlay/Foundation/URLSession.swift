// The async half of URLSession. The rest is GNUstep's NSURLSession, renamed.

extension URLSession {
  public func data(for request: URLRequest, delegate: (any URLSessionTaskDelegate)? = nil) async throws -> (Data, URLResponse) {
    try await run(delegate) { done in self.dataTask(with: request, completionHandler: done) }
  }
  public func data(from url: URL, delegate: (any URLSessionTaskDelegate)? = nil) async throws -> (Data, URLResponse) {
    try await run(delegate) { done in self.dataTask(with: url, completionHandler: done) }
  }
  public func upload(for request: URLRequest, from bodyData: Data, delegate: (any URLSessionTaskDelegate)? = nil) async throws -> (Data, URLResponse) {
    try await run(delegate) { done in self.uploadTask(with: request, from: bodyData, completionHandler: done) }
  }
  public func upload(for request: URLRequest, fromFile fileURL: URL, delegate: (any URLSessionTaskDelegate)? = nil) async throws -> (Data, URLResponse) {
    try await run(delegate) { done in self.uploadTask(with: request, fromFile: fileURL, completionHandler: done) }
  }
  public func download(for request: URLRequest, delegate: (any URLSessionTaskDelegate)? = nil) async throws -> (URL, URLResponse) {
    try await run(delegate) { done in self.downloadTask(with: request) { done(Self.keep($0), $1, $2) } }
  }
  public func download(from url: URL, delegate: (any URLSessionTaskDelegate)? = nil) async throws -> (URL, URLResponse) {
    try await run(delegate) { done in self.downloadTask(with: url) { done(Self.keep($0), $1, $2) } }
  }

  /// The session deletes a downloaded file when its completion handler returns, which is before an async caller sees it.
  private static func keep(_ file: URL?) -> URL? {
    guard let file else { return nil }
    let kept = file.deletingLastPathComponent().appendingPathComponent("CFNetworkDownload_\(UUID().uuidString).tmp")
    do { try FileManager.default.moveItem(at: file, to: kept); return kept } catch { return file }
  }

  private func run<Value>(
    _ delegate: (any URLSessionTaskDelegate)?,
    _ make: (@escaping (Value?, URLResponse?, (any Error)?) -> Void) -> URLSessionTask
  ) async throws -> (Value, URLResponse) {
    let running = RunningTask()
    return try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<(Value, URLResponse), any Error>) in
        let task = make { value, response, error in
          if let error { continuation.resume(throwing: error) }
          else if let value, let response { continuation.resume(returning: (value, response)) }
          else { continuation.resume(throwing: URLError(.badServerResponse)) }
        }
        if let delegate { task.delegate = delegate }
        running.start(task)
      }
    } onCancel: { running.cancel() }
  }
}

/// Lets a Swift task that is cancelled early also cancel its request.
private final class RunningTask: @unchecked Sendable {
  private let lock = NSLock()
  private var task: URLSessionTask?
  private var cancelled = false
  func start(_ t: URLSessionTask) {
    lock.lock(); task = t; let stop = cancelled; lock.unlock()
    t.resume()
    if stop { t.cancel() }
  }
  func cancel() {
    lock.lock(); cancelled = true; let t = task; lock.unlock()
    t?.cancel()
  }
}

extension URLSessionTaskTransactionMetrics {
  /// The connection's ends and its encryption aren't told.
  public var negotiatedTLSProtocolVersion: tls_protocol_version_t? { nil }
  public var negotiatedTLSCipherSuite: tls_ciphersuite_t? { nil }
}

extension URLSessionTaskMetrics {
  /// Where an answer came from
  public enum ResourceFetchType: Int, Sendable { case unknown, networkLoad, serverPush, localCache }
  /// How a server's address was looked up
  public enum DomainResolutionProtocol: Int, Sendable { case unknown, udp, tcp, tls, https }
  /// From the start of the first transaction to the end of the last
  public var taskInterval: DateInterval {
    let starts = transactionMetrics.compactMap(\.fetchStartDate), ends = transactionMetrics.compactMap(\.responseEndDate)
    let start = starts.min() ?? Date()
    return DateInterval(start: start, end: max(start, ends.max() ?? start))
  }
}

extension URLSessionTaskTransactionMetrics {
  /// GNUstep doesn't say which answers its cache gave.
  public var resourceFetchType: URLSessionTaskMetrics.ResourceFetchType { .networkLoad }
  public var domainResolutionProtocol: URLSessionTaskMetrics.DomainResolutionProtocol { .unknown }
  public var negotiatedTLSProtocolVersion: tls_protocol_version_t? { nil }
  public var negotiatedTLSCipherSuite: tls_ciphersuite_t? { nil }
}
