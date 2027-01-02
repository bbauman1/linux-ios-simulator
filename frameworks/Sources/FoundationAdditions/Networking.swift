import Foundation
import FoundationNetworking

/// Part of Security, which Apple's Foundation brings along.
public typealias SSLCipherSuite = UInt16

#if SIM_OBJC_RUNTIME // GNUstep has no metrics
extension URLSessionTaskTransactionMetrics {
    public var localPort: Int? { nil }
    public var remotePort: Int? { nil }
}
#else
/// Numbers on Apple's systems, text in the Foundation for Linux
extension URLSessionTaskTransactionMetrics {
    public var localPort: Int? { (Mirror(reflecting: self).descendant("localPort") as? String).flatMap { Int($0) } }
    public var remotePort: Int? { (Mirror(reflecting: self).descendant("remotePort") as? String).flatMap { Int($0) } }
}
#endif

// Settings that Linux Foundation lacks or only lets apps read. They change nothing here.
extension URLSessionConfiguration {
  /// It never waits, so a request without a network fails at once.
  @_disfavoredOverload public var waitsForConnectivity: Bool { get { false } set {} }
}
extension URLSessionTask {
  @_disfavoredOverload public var prefersIncrementalDelivery: Bool { get { true } set {} }
}
/// Nobody calls these; they are here for code that passes the calls on.
extension URLSessionDelegate {
  public func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {}
}
extension URLSessionTaskDelegate {
#if !SIM_OBJC_RUNTIME // there the protocol asks for it itself
  public func urlSession(_ session: URLSession, didCreateTask task: URLSessionTask) {}
#endif
  public func urlSession(_ session: URLSession, taskIsWaitingForConnectivity task: URLSessionTask) {}
}

/// Linux only has the forms with a delegate, which don't fulfil a protocol that asks for these. An app's own functions of these names win.
extension URLSession {
  @_disfavoredOverload public func data(from url: URL) async throws -> (Data, URLResponse) { try await data(from: url, delegate: nil) }
  @_disfavoredOverload public func data(for request: URLRequest) async throws -> (Data, URLResponse) { try await data(for: request, delegate: nil) }
}

/// Nothing that was cut off can go on: Linux has no data to resume from. These end like a download with data that iOS can't use, with "unsupported URL".
extension URLSession {
  private static var nowhere: URLRequest { URLRequest(url: URL(string: "resume://nothing")!) }
  public func uploadTask(withResumeData resumeData: Data) -> URLSessionUploadTask { uploadTask(with: Self.nowhere, from: Data()) }
  public func uploadTask(withResumeData resumeData: Data, completionHandler: @escaping @Sendable (Data?, URLResponse?, (any Error)?) -> Void) -> URLSessionUploadTask {
    uploadTask(with: Self.nowhere, from: Data(), completionHandler: completionHandler)
  }
  public func upload(resumeFrom resumeData: Data, delegate: (any URLSessionTaskDelegate)? = nil) async throws -> (Data, URLResponse) { try await data(for: Self.nowhere, delegate: delegate) }
  public func download(resumeFrom resumeData: Data, delegate: (any URLSessionTaskDelegate)? = nil) async throws -> (URL, URLResponse) { try await download(for: Self.nowhere, delegate: delegate) }
}

// MARK: Responses that arrive piece by piece

extension URLSession {
  public struct AsyncBytes: AsyncSequence, Sendable {
    public typealias Element = UInt8
    public let task: URLSessionDataTask
    let chunks: AsyncThrowingStream<Data, any Error>
    public struct AsyncIterator: AsyncIteratorProtocol {
      var chunks: AsyncThrowingStream<Data, any Error>.AsyncIterator, chunk = Data(), at = 0
      public mutating func next() async throws -> UInt8? {
        while at >= chunk.endIndex { guard let more = try await chunks.next() else { return nil }; chunk = more; at = more.startIndex }
        defer { at += 1 }
        return chunk[at]
      }
    }
    public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(chunks: chunks.makeAsyncIterator()) }
  }
  public func bytes(from url: URL, delegate: (any URLSessionTaskDelegate)? = nil) async throws -> (AsyncBytes, URLResponse) { try await bytes(for: URLRequest(url: url), delegate: delegate) }
  /// Returns as soon as the headers are here. Runs in a session of its own with the same configuration, since only a session's delegate hears about pieces.
  public func bytes(for request: URLRequest, delegate: (any URLSessionTaskDelegate)? = nil) async throws -> (AsyncBytes, URLResponse) {
    let (chunks, input) = AsyncThrowingStream<Data, any Error>.makeStream(), receiver = Receiver(input, delegate ?? self.delegate as? any URLSessionTaskDelegate, self)
    let session = URLSession(configuration: configuration, delegate: receiver, delegateQueue: nil), task = session.dataTask(with: request)
    input.onTermination = { _ in task.cancel(); session.finishTasksAndInvalidate() }
    let response = try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { receiver.start($0); task.resume() }
    } onCancel: { task.cancel() }
    return (AsyncBytes(task: task, chunks: chunks), response)
  }
}
private final class Receiver: NSObject, URLSessionDataDelegate, @unchecked Sendable {
  private let lock = NSLock(), input: AsyncThrowingStream<Data, any Error>.Continuation, other: (any URLSessionTaskDelegate)?, session: URLSession
  private var waiting: CheckedContinuation<URLResponse, any Error>?
  init(_ input: AsyncThrowingStream<Data, any Error>.Continuation, _ other: (any URLSessionTaskDelegate)?, _ session: URLSession) { self.input = input; self.other = other; self.session = session }
  func start(_ continuation: CheckedContinuation<URLResponse, any Error>) { lock.withLock { waiting = continuation } }
  private func answer(_ result: Result<URLResponse, any Error>) { lock.withLock { let one = waiting; waiting = nil; return one }?.resume(with: result) }
  func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse, completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) { answer(.success(response)); completionHandler(.allow) }
  func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) { input.yield(data) }
  func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
    if let error { answer(.failure(error)) } else if let response = task.response { answer(.success(response)) } else { answer(.failure(URLError(.badServerResponse))) }
    input.finish(throwing: error)
  }
  #if SIM_OBJC_RUNTIME  // where these methods are optional
  func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
    if other?.urlSession?(self.session, task: task, willPerformHTTPRedirection: response, newRequest: request, completionHandler: completionHandler) == nil { completionHandler(request) }
  }
  func urlSession(_ session: URLSession, task: URLSessionTask, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
    if other?.urlSession?(self.session, task: task, didReceive: challenge, completionHandler: completionHandler) == nil { completionHandler(.performDefaultHandling, nil) }
  }
  #else
  func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
    if let other { other.urlSession(self.session, task: task, willPerformHTTPRedirection: response, newRequest: request, completionHandler: completionHandler) } else { completionHandler(request) }
  }
  func urlSession(_ session: URLSession, task: URLSessionTask, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
    if let other { other.urlSession(self.session, task: task, didReceive: challenge, completionHandler: completionHandler) } else { completionHandler(.performDefaultHandling, nil) }
  }
  #endif
}

/// The lines of a text in UTF-8, without empty ones and without what ends them, as on iOS.
public struct AsyncLineSequence<Base: AsyncSequence>: AsyncSequence where Base.Element == UInt8 {
  public typealias Element = String
  let base: Base
  public struct AsyncIterator: AsyncIteratorProtocol {
    var base: Base.AsyncIterator, line: [UInt8] = []
    public mutating func next() async rethrows -> String? {
      while let byte = try await base.next() {
        line.append(byte)
        // \n, \u{b}, \f and \r, then the two and three byte ones: U+0085, U+2028 and U+2029
        let end = (10...13).contains(byte) ? 1 : line.suffix(2) == [0xC2, 0x85] ? 2 : line.suffix(3) == [0xE2, 0x80, 0xA8] || line.suffix(3) == [0xE2, 0x80, 0xA9] ? 3 : 0
        guard end > 0 else { continue }
        defer { line.removeAll(keepingCapacity: true) }
        if line.count > end { return String(decoding: line.dropLast(end), as: UTF8.self) }
      }
      defer { line = [] }
      return line.isEmpty ? nil : String(decoding: line, as: UTF8.self)
    }
  }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(base: base.makeAsyncIterator()) }
}
extension AsyncLineSequence: Sendable where Base: Sendable {}
extension AsyncSequence where Element == UInt8 { public var lines: AsyncLineSequence<Self> { AsyncLineSequence(base: self) } }
extension URL {
  public var resourceBytes: URLSession.AsyncBytes.Resource { .init(url: self) }
  public var lines: AsyncLineSequence<URLSession.AsyncBytes.Resource> { resourceBytes.lines }
}
extension URLSession.AsyncBytes {
  /// The bytes of a file or an address, loaded when somebody asks for the first one.
  public struct Resource: AsyncSequence, Sendable {
    public typealias Element = UInt8
    let url: URL
    public struct AsyncIterator: AsyncIteratorProtocol {
      let url: URL
      var base: URLSession.AsyncBytes.AsyncIterator?
      public mutating func next() async throws -> UInt8? {
        if base == nil {
          if url.isFileURL { let data = try Data(contentsOf: url); base = .init(chunks: AsyncThrowingStream { $0.yield(data); $0.finish() }.makeAsyncIterator()) }
          else { base = try await URLSession.shared.bytes(from: url).0.makeAsyncIterator() }
        }
        return try await base!.next()
      }
    }
    public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(url: url) }
  }
}

extension FileHandle {
  /// The bytes from the current place on, read a piece at a time.
  public struct AsyncBytes: AsyncSequence, Sendable {
    public typealias Element = UInt8
    let handle: FileHandle
    public struct AsyncIterator: AsyncIteratorProtocol {
      let handle: FileHandle
      var chunk = Data(), at = 0
      public mutating func next() async throws -> UInt8? {
        if at >= chunk.endIndex { guard let more = try handle.read(upToCount: 16384), !more.isEmpty else { return nil }; chunk = more; at = more.startIndex }
        defer { at += 1 }
        return chunk[at]
      }
    }
    public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(handle: handle) }
  }
  public var bytes: AsyncBytes { AsyncBytes(handle: self) }
}

#if !SIM_OBJC_RUNTIME
extension URLRequest {
  /// Kept nowhere: a Linux machine's network is neither expensive nor in Low Data Mode, so these change nothing.
  @_disfavoredOverload public var allowsConstrainedNetworkAccess: Bool { get { true } set {} }
  @_disfavoredOverload public var allowsExpensiveNetworkAccess: Bool { get { true } set {} }
  @_disfavoredOverload public var assumesHTTP3Capable: Bool { get { false } set {} }
  /// Whether the person or the app chose the address. Kept nowhere, as iOS uses it only for its privacy report.
  public typealias Attribution = NSURLRequest.Attribution
  @_disfavoredOverload public var attribution: Attribution { get { .developer } set {} }
}
extension NSURLRequest { public enum Attribution: UInt, Sendable { case developer = 0, user } }
extension URLSessionConfiguration {
  @_disfavoredOverload public var allowsConstrainedNetworkAccess: Bool { get { true } set {} }
  @_disfavoredOverload public var allowsExpensiveNetworkAccess: Bool { get { true } set {} }
  /// There is no system here that goes on with transfers after the app has ended, so they run as long as the app does.
  public class func background(withIdentifier identifier: String) -> URLSessionConfiguration { .default }
  /// These two only matter for transfers that go on without the app.
  @_disfavoredOverload public var sessionSendsLaunchEvents: Bool { get { false } set {} }
  @_disfavoredOverload public var isDiscretionary: Bool { get { false } set {} }
}
extension URLSession {
  @_disfavoredOverload public var allTasks: [URLSessionTask] { get async { await withCheckedContinuation { done in getAllTasks { done.resume(returning: $0) } } } }
}
public struct URLThumbnailDictionaryItem: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let NSThumbnail1024x1024SizeKey = Self(rawValue: "NSThumbnail1024x1024SizeKey")
}
extension URLResourceKey {
  @_disfavoredOverload public static let fileProtectionKey = Self(rawValue: "NSURLFileProtectionKey")
  @_disfavoredOverload public static let volumeAvailableCapacityForImportantUsageKey = Self(rawValue: "NSURLVolumeAvailableCapacityForImportantUsageKey")
  @_disfavoredOverload public static let volumeAvailableCapacityForOpportunisticUsageKey = Self(rawValue: "NSURLVolumeAvailableCapacityForOpportunisticUsageKey")
}
extension URLResourceValues {
  /// The app's folders are all on one volume, and nothing on it is cleared to make room.
  @_disfavoredOverload public var volumeAvailableCapacityForImportantUsage: Int64? {
    (try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory())[.systemFreeSize] as? NSNumber)?.int64Value
  }
  @_disfavoredOverload public var volumeAvailableCapacityForOpportunisticUsage: Int64? { volumeAvailableCapacityForImportantUsage }
  /// Files aren't encrypted here.
  @_disfavoredOverload public var fileProtection: URLFileProtection? { URLFileProtection.none }
}
#endif

extension URLCache {
  public convenience init(memoryCapacity: Int, diskCapacity: Int, directory: URL? = nil) {
    self.init(memoryCapacity: memoryCapacity, diskCapacity: diskCapacity, diskPath: directory?.path)
  }
}

/// Secure Transport's versions, with the names that Swift gives them. The Security framework has the same type.
@frozen public enum SSLProtocol: Int32, Sendable {
  case sslProtocolUnknown = 0, sslProtocol2 = 1, sslProtocol3 = 2, sslProtocol3Only = 3, sslProtocolAll = 6
  case tlsProtocol1 = 4, tlsProtocol1Only = 5, tlsProtocol11 = 7, tlsProtocol12 = 8, tlsProtocol13 = 10, tlsProtocolMaxSupported = 999, dtlsProtocol1 = 9, dtlsProtocol12 = 11
  init(_ v: tls_protocol_version_t) { self = switch v { case .TLSv10: .tlsProtocol1; case .TLSv11: .tlsProtocol11; case .TLSv12: .tlsProtocol12; case .DTLSv10: .dtlsProtocol1; case .DTLSv12: .dtlsProtocol12; default: .tlsProtocol13 } }
  public var _version: tls_protocol_version_t { switch self { case .tlsProtocol1, .tlsProtocol1Only: .TLSv10; case .tlsProtocol11: .TLSv11; case .tlsProtocol13, .tlsProtocolMaxSupported: .TLSv13; case .dtlsProtocol1: .DTLSv10; case .dtlsProtocol12: .DTLSv12; default: .TLSv12 } }
}
extension URLSessionConfiguration {
  private func version(_ key: String, _ usual: tls_protocol_version_t) -> tls_protocol_version_t { (connectionProxyDictionary?[key] as? UInt16).flatMap(tls_protocol_version_t.init) ?? usual }
  private func set(_ version: tls_protocol_version_t, _ key: String) { connectionProxyDictionary = (connectionProxyDictionary ?? [:]).merging([key: version.rawValue]) { $1 } }
  /// Kept in the proxy dictionary, which is copied together with the configuration. The connections choose for themselves: 1.2 or 1.3.
  public var tlsMinimumSupportedProtocolVersion: tls_protocol_version_t { get { version("_tlsMinimum", .TLSv12) } set { set(newValue, "_tlsMinimum") } }
  public var tlsMaximumSupportedProtocolVersion: tls_protocol_version_t { get { version("_tlsMaximum", .TLSv13) } set { set(newValue, "_tlsMaximum") } }
}
extension URLSessionConfiguration {
  /// The older names, which use Secure Transport's versions
  @available(*, deprecated, renamed: "tlsMinimumSupportedProtocolVersion")
  public var tlsMinimumSupportedProtocol: SSLProtocol { get { SSLProtocol(tlsMinimumSupportedProtocolVersion) } set { tlsMinimumSupportedProtocolVersion = newValue._version } }
  @available(*, deprecated, renamed: "tlsMaximumSupportedProtocolVersion")
  public var tlsMaximumSupportedProtocol: SSLProtocol { get { SSLProtocol(tlsMaximumSupportedProtocolVersion) } set { tlsMaximumSupportedProtocolVersion = newValue._version } }
  /// Linux has the name but forbids its use.
  public enum _MultipathServiceType: Int, Sendable { case none, handover, interactive, aggregate }
  /// Kept only: there is one network.
  public var multipathServiceType: _MultipathServiceType { get { connectionProxyDictionary?["_multipath"] as? _MultipathServiceType ?? .none } set { connectionProxyDictionary = (connectionProxyDictionary ?? [:]).merging(["_multipath": newValue]) { $1 } } }
}

// Apple's responses can be made with nothing, as tests do. An extension can't add init(), but these answer to the same call.
extension URLResponse {
  public convenience init(_simulator: Void = ()) { self.init(url: URL(string: "about:blank")!, mimeType: nil, expectedContentLength: -1, textEncodingName: nil) }
}
extension HTTPURLResponse {
  public convenience init(_simulatorHTTP: Void = ()) { self.init(url: URL(string: "about:blank")!, statusCode: 200, httpVersion: nil, headerFields: nil)! }
}

#if !SIM_OBJC_RUNTIME
extension URLRequest.NetworkServiceType {
  public static var avStreaming: Self { .video }
  public static var responsiveAV: Self { .video }
  public static var responsiveData: Self { .default }
  public static var callSignaling: Self { .networkServiceTypeCallSignaling }
}
#endif

#if !SIM_OBJC_RUNTIME
// Linux's Foundation has the type of these tasks but can't make one. Libraries name them more often than apps use them.
extension URLSession {
  public func streamTask(withHostName hostname: String, port: Int) -> URLSessionStreamTask { fatalError("tapsim has no stream tasks: \(hostname):\(port)") }
  public func streamTask(with service: NetService) -> URLSessionStreamTask { fatalError("tapsim has no stream tasks: \(service.name)") }
}
#endif

public struct HTTPCookieStringPolicy: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ value: String) { rawValue = value }
  public static let sameSiteLax = Self("lax"), sameSiteStrict = Self("strict")
}
extension HTTPCookiePropertyKey { public static let sameSitePolicy = HTTPCookiePropertyKey(rawValue: "SameSite") }
extension HTTPCookie {
  public var sameSitePolicy: HTTPCookieStringPolicy? { (properties?[.sameSitePolicy] as? String).map { .init($0.lowercased()) } }
}
