// Bonjour's older classes. Nothing announces services here: a browser goes on searching without finding any, and publishing
// and resolving fail, as they do on a device without a network.
import Foundation

public protocol NetServiceDelegate: NSObjectProtocol {
  func netServiceWillPublish(_ sender: NetService)
  func netServiceDidPublish(_ sender: NetService)
  func netService(_ sender: NetService, didNotPublish errorDict: [String: NSNumber])
  func netServiceWillResolve(_ sender: NetService)
  func netServiceDidResolveAddress(_ sender: NetService)
  func netService(_ sender: NetService, didNotResolve errorDict: [String: NSNumber])
  func netServiceDidStop(_ sender: NetService)
  func netService(_ sender: NetService, didUpdateTXTRecord data: Data)
  func netService(_ sender: NetService, didAcceptConnectionWith inputStream: InputStream, outputStream: OutputStream)
}
extension NetServiceDelegate {
  public func netServiceWillPublish(_ sender: NetService) {}
  public func netServiceDidPublish(_ sender: NetService) {}
  public func netService(_ sender: NetService, didNotPublish errorDict: [String: NSNumber]) {}
  public func netServiceWillResolve(_ sender: NetService) {}
  public func netServiceDidResolveAddress(_ sender: NetService) {}
  public func netService(_ sender: NetService, didNotResolve errorDict: [String: NSNumber]) {}
  public func netServiceDidStop(_ sender: NetService) {}
  public func netService(_ sender: NetService, didUpdateTXTRecord data: Data) {}
  public func netService(_ sender: NetService, didAcceptConnectionWith inputStream: InputStream, outputStream: OutputStream) {}
}
public protocol NetServiceBrowserDelegate: NSObjectProtocol {
  func netServiceBrowserWillSearch(_ browser: NetServiceBrowser)
  func netServiceBrowserDidStopSearch(_ browser: NetServiceBrowser)
  func netServiceBrowser(_ browser: NetServiceBrowser, didNotSearch errorDict: [String: NSNumber])
  func netServiceBrowser(_ browser: NetServiceBrowser, didFindDomain domainString: String, moreComing: Bool)
  func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool)
  func netServiceBrowser(_ browser: NetServiceBrowser, didRemoveDomain domainString: String, moreComing: Bool)
  func netServiceBrowser(_ browser: NetServiceBrowser, didRemove service: NetService, moreComing: Bool)
}
extension NetServiceBrowserDelegate {
  public func netServiceBrowserWillSearch(_ browser: NetServiceBrowser) {}
  public func netServiceBrowserDidStopSearch(_ browser: NetServiceBrowser) {}
  public func netServiceBrowser(_ browser: NetServiceBrowser, didNotSearch errorDict: [String: NSNumber]) {}
  public func netServiceBrowser(_ browser: NetServiceBrowser, didFindDomain domainString: String, moreComing: Bool) {}
  public func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {}
  public func netServiceBrowser(_ browser: NetServiceBrowser, didRemoveDomain domainString: String, moreComing: Bool) {}
  public func netServiceBrowser(_ browser: NetServiceBrowser, didRemove service: NetService, moreComing: Bool) {}
}

open class NetService: NSObject, @unchecked Sendable {
  public enum ErrorCode: Int, Sendable {
    case unknownError = -72000, collisionError, notFoundError, activityInProgress, badArgumentError, cancelledError, invalidError, timeoutError
    case missingRequiredConfigurationError = -72008
  }
  public struct Options: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let noAutoRename = Options(rawValue: 1), listenForConnections = Options(rawValue: 2)
  }
  public static let errorCode = "NSNetServicesErrorCode", errorDomain = "NSNetServicesErrorDomain"

  public let domain: String, type: String, name: String
  open private(set) var port: Int
  open weak var delegate: (any NetServiceDelegate)?
  open var includesPeerToPeer = false
  open var hostName: String? { nil }
  open var addresses: [Data]? { [] }
  private var record: Data?

  public init(domain: String, type: String, name: String, port: Int32) { (self.domain, self.type, self.name, self.port) = (domain, type, name, Int(port)); super.init() }
  public convenience init(domain: String, type: String, name: String) { self.init(domain: domain, type: type, name: name, port: -1) }

  private func tell(_ what: @escaping @Sendable (any NetServiceDelegate, NetService) -> Void) {
    RunLoop.current.perform { if let delegate = self.delegate { what(delegate, self) } }
  }
  private static func error(_ code: ErrorCode) -> [String: NSNumber] { [errorCode: NSNumber(value: code.rawValue), errorDomain: 10] }
  open func publish() { publish(options: []) }
  open func publish(options: Options) { tell { $0.netServiceWillPublish($1); $0.netService($1, didNotPublish: Self.error(.unknownError)) } }
  open func resolve() { resolve(withTimeout: 5) }
  open func resolve(withTimeout timeout: TimeInterval) { tell { $0.netServiceWillResolve($1); $0.netService($1, didNotResolve: Self.error(.timeoutError)) } }
  open func stop() { tell { $0.netServiceDidStop($1) } }
  open func schedule(in loop: RunLoop, forMode mode: RunLoop.Mode) {}
  open func remove(from loop: RunLoop, forMode mode: RunLoop.Mode) {}
  open func startMonitoring() {}
  open func stopMonitoring() {}
  open func txtRecordData() -> Data? { record }
  @discardableResult open func setTXTRecord(_ data: Data?) -> Bool { record = data; return true }
  open func getInputStream(_ input: UnsafeMutablePointer<InputStream?>?, outputStream output: UnsafeMutablePointer<OutputStream?>?) -> Bool { false }

  /// A text record is a list of "key=value", each after a byte with its length.
  open class func data(fromTXTRecord entries: [String: Data]) -> Data {
    var out = Data()
    for (key, value) in entries.sorted(by: { $0.key < $1.key }) {
      let entry = Data(key.utf8) + Data("=".utf8) + value
      guard entry.count < 256 else { continue }
      out.append(UInt8(entry.count)); out.append(entry)
    }
    return out
  }
  open class func dictionary(fromTXTRecord data: Data) -> [String: Data] {
    var out: [String: Data] = [:], rest = data[...]
    while let count = rest.popFirst(), rest.count >= count {
      let entry = rest.prefix(Int(count)); rest = rest.dropFirst(Int(count))
      let parts = entry.split(separator: UInt8(ascii: "="), maxSplits: 1, omittingEmptySubsequences: false)
      if let key = parts.first, !key.isEmpty { out[String(decoding: key, as: UTF8.self)] = parts.count > 1 ? Data(parts[1]) : Data() }
    }
    return out
  }
}

open class NetServiceBrowser: NSObject, @unchecked Sendable {
  open weak var delegate: (any NetServiceBrowserDelegate)?
  open var includesPeerToPeer = false
  private var isSearching = false
  public override init() { super.init() }
  private func tell(_ what: @escaping @Sendable (any NetServiceBrowserDelegate, NetServiceBrowser) -> Void) {
    RunLoop.current.perform { if let delegate = self.delegate { what(delegate, self) } }
  }
  private func search() {
    if isSearching { return tell { $0.netServiceBrowser($1, didNotSearch: [NetService.errorCode: NSNumber(value: NetService.ErrorCode.activityInProgress.rawValue), NetService.errorDomain: 10]) } }
    isSearching = true
    tell { $0.netServiceBrowserWillSearch($1) }
  }
  open func searchForServices(ofType type: String, inDomain domain: String) { search() }
  open func searchForBrowsableDomains() { search() }
  open func searchForRegistrationDomains() { search() }
  open func stop() {
    guard isSearching else { return }
    isSearching = false
    tell { $0.netServiceBrowserDidStopSearch($1) }
  }
  open func schedule(in loop: RunLoop, forMode mode: RunLoop.Mode) {}
  open func remove(from loop: RunLoop, forMode mode: RunLoop.Mode) {}
}
