/// A request to load a URL. Holds an NSMutableURLRequest and copies it before the first change.
public struct URLRequest: Equatable, Hashable, @unchecked Sendable {
  public typealias CachePolicy = NSURLRequest.CachePolicy
  private final class Storage { let request: NSMutableURLRequest; init(_ r: NSMutableURLRequest) { request = r } }
  private var storage: Storage
  private var request: NSMutableURLRequest { storage.request }
  private mutating func own() -> NSMutableURLRequest {
    if !isKnownUniquelyReferenced(&storage) { storage = Storage(storage.request.mutableCopy() as! NSMutableURLRequest) }
    return storage.request
  }

  public init(url: URL, cachePolicy: CachePolicy = .useProtocolCachePolicy, timeoutInterval: TimeInterval = 60) {
    storage = Storage(NSMutableURLRequest(url: url, cachePolicy: cachePolicy, timeoutInterval: timeoutInterval))
  }
  public var url: URL? { get { request.url } set { own().url = newValue } }
  public var cachePolicy: CachePolicy { get { request.cachePolicy } set { own().cachePolicy = newValue } }
  public var timeoutInterval: TimeInterval { get { request.timeoutInterval } set { own().timeoutInterval = newValue } }
  public var mainDocumentURL: URL? { get { request.mainDocumentURL } set { own().mainDocumentURL = newValue } }
  public var httpMethod: String? { get { request.httpMethod ?? "GET" } set { own().httpMethod = newValue ?? "GET" } }
  public var httpBody: Data? { get { request.httpBody } set { own().httpBody = newValue } }
  public var httpBodyStream: InputStream? { get { request.httpBodyStream } set { own().httpBodyStream = newValue } }
  public var httpShouldHandleCookies: Bool { get { request.httpShouldHandleCookies } set { own().httpShouldHandleCookies = newValue } }
  public var allHTTPHeaderFields: [String: String]? {
    get { request.allHTTPHeaderFields as? [String: String] } set { own().allHTTPHeaderFields = newValue }
  }
  public func value(forHTTPHeaderField field: String) -> String? { request.value(forHTTPHeaderField: field) }
  public mutating func setValue(_ value: String?, forHTTPHeaderField field: String) { own().setValue(value, forHTTPHeaderField: field) }
  public mutating func addValue(_ value: String, forHTTPHeaderField field: String) { own().addValue(value, forHTTPHeaderField: field) }

  // Kept here, because GNUstep's requests don't have them.
  public typealias NetworkServiceType = NSURLRequest.NetworkServiceType
  public var networkServiceType = NetworkServiceType.default
  public var allowsCellularAccess = true, allowsExpensiveNetworkAccess = true, allowsConstrainedNetworkAccess = true, assumesHTTP3Capable = false
  public var httpShouldUsePipelining = false
  /// Whether the person or the app chose the address
  public typealias Attribution = NSURLRequest.Attribution
  public var attribution = Attribution.developer

  public static func == (a: URLRequest, b: URLRequest) -> Bool { a.storage === b.storage || a.request.isEqual(b.request) }
  public func hash(into h: inout Hasher) { h.combine(request.hash) }
}
extension URLRequest: CustomStringConvertible, CustomDebugStringConvertible {
  public var description: String { url?.description ?? "url: nil" }
  public var debugDescription: String { description }
}
extension URLRequest: _FoundationValue {
  public typealias _ObjectiveCType = NSURLRequest
  public func _bridgeToObjectiveC() -> NSURLRequest { request.copy() as! NSURLRequest }
  public init?(_bridging source: NSURLRequest) { storage = Storage(source.mutableCopy() as! NSMutableURLRequest) }
}

/// Kept, but not followed.
extension NSURLRequest {
  public enum NetworkServiceType: UInt, Sendable { case `default` = 0, voip, video, background, voice, responsiveData = 6, avStreaming = 8, responsiveAV, callSignaling = 11 }
  public enum Attribution: UInt, Sendable { case developer = 0, user }
}
extension URLSessionConfiguration {
  public var networkServiceType: NSURLRequest.NetworkServiceType {
    get { NSURLRequest.NetworkServiceType(rawValue: UInt(__networkServiceType)) ?? .default }
    set { __networkServiceType = Int(newValue.rawValue) }
  }
}
