import Foundation
import Glibc

// The older way to announce and find services with Bonjour. As in the dnssd module, services are known within the app itself, and
// nothing is sent to the network: an app that looks for other devices finds none.

public protocol NetServiceDelegate: AnyObject {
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

public protocol NetServiceBrowserDelegate: AnyObject {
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

/// "_music._tcp." and "_music._tcp" are the same type, and "" means the local domain.
private func withDot(_ s: String) -> String { s.isEmpty || s.hasSuffix(".") ? s : s + "." }
private func domainName(_ s: String) -> String { s.isEmpty ? "local." : withDot(s) }
private func problem(_ code: NetService.ErrorCode) -> [String: NSNumber] { [NetService.errorCode: NSNumber(value: code.rawValue), NetService.errorDomain: 10] }

/// Delegates hear from the run loop of the thread that made the object.
private struct Teller: @unchecked Sendable {
  private let loop = RunLoop.current
  func callAsFunction(_ delay: TimeInterval = 0, _ body: @escaping @Sendable () -> Void) {
    if delay == 0, loop === RunLoop.current { loop.perform(body) } else { loop.add(Timer(fire: Date(timeIntervalSinceNow: delay), interval: delay, repeats: false) { _ in body() }, forMode: .common) }
  }
}

/// What the app has announced, and who is looking.
private final class Announced: @unchecked Sendable {
  static let shared = Announced()
  var services: [NetService] = [], searches: [() -> NetServiceBrowser?] = []
  func tell(_ service: NetService, added: Bool) {
    searches.removeAll { $0() == nil }
    for browser in searches.compactMap({ $0() }) { browser.changed(service, added: added) }
  }
}

open class NetService: NSObject, @unchecked Sendable {
  public static let errorCode = "NSNetServicesErrorCode", errorDomain = "NSNetServicesErrorDomain"
  public enum ErrorCode: Int, Sendable {
    case unknownError = -72000, collisionError = -72001, notFoundError = -72002, activityInProgress = -72003, badArgumentError = -72004
    case cancelledError = -72005, invalidError = -72006, timeoutError = -72007, missingRequiredConfigurationError = -72008
  }
  public struct Options: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let noAutoRename = Options(rawValue: 1), listenForConnections = Options(rawValue: 2)
  }
  open weak var delegate: (any NetServiceDelegate)?
  private let later = Teller()
  open var includesPeerToPeer = false
  open private(set) var name: String
  public let type: String, domain: String
  open private(set) var port: Int
  open private(set) var hostName: String?
  open private(set) var addresses: [Data]?
  private var text: Data?, published = false, watching = false, run = 0
  fileprivate weak var source: NetService?

  public init(domain: String, type: String, name: String, port: Int32) {
    self.domain = domainName(domain); self.type = withDot(type); self.name = name; self.port = Int(port)
  }
  public convenience init(domain: String, type: String, name: String) { self.init(domain: domain, type: type, name: name, port: -1) }
  open override var description: String { "<NetService \(domain) \(type) \(name) \(port)>" }

  /// The app's run loop is the only one that is used.
  open func schedule(in aRunLoop: RunLoop, forMode mode: RunLoop.Mode) {}
  open func remove(from aRunLoop: RunLoop, forMode mode: RunLoop.Mode) {}

  open func publish() { publish(options: []) }
  open func publish(options: Options) {
    run += 1; let mine = run
    later { [self] in
      guard run == mine else { return }
      delegate?.netServiceWillPublish(self)
      guard !published else { delegate?.netService(self, didNotPublish: problem(.activityInProgress)); return }
      // Taking connections as streams isn't there, and a service without a port can't be announced.
      guard port > 0, !options.contains(.listenForConnections) else { delegate?.netService(self, didNotPublish: problem(.badArgumentError)); return }
      if name.isEmpty { name = ProcessInfo.processInfo.hostName }
      let taken = Set(Announced.shared.services.filter { $0.type == type && $0.domain == domain }.map(\.name))
      if taken.contains(name) {
        guard !options.contains(.noAutoRename) else { delegate?.netService(self, didNotPublish: problem(.collisionError)); return }
        let first = name; var n = 2; while taken.contains("\(first) (\(n))") { n += 1 }; name = "\(first) (\(n))"
      }
      published = true; Announced.shared.services.append(self)
      delegate?.netServiceDidPublish(self); Announced.shared.tell(self, added: true)
    }
  }

  open func resolve() { resolve(withTimeout: 5) }
  open func resolve(withTimeout timeout: TimeInterval) {
    run += 1; let mine = run
    later { [self] in
      guard run == mine else { return }
      delegate?.netServiceWillResolve(self); look(mine, until: timeout > 0 ? Date() + timeout : nil)
    }
  }
  private func look(_ mine: Int, until end: Date?) {
    guard run == mine else { return }
    if let found = Announced.shared.services.first(where: { $0.name == name && $0.type == type && $0.domain == domain }) {
      source = found; port = found.port; text = found.text ?? Data([0]); hostName = (ProcessInfo.processInfo.hostName.split(separator: ".").first.map(String.init) ?? "localhost") + ".local."
      // Both ways to this machine: 127.0.0.1 and ::1
      var four = sockaddr_in(), six = sockaddr_in6(), one = in6_addr()
      four.sin_family = sa_family_t(AF_INET); four.sin_port = UInt16(truncatingIfNeeded: port).bigEndian; four.sin_addr.s_addr = UInt32(0x7f000001).bigEndian
      withUnsafeMutableBytes(of: &one) { $0[15] = 1 }
      six.sin6_family = sa_family_t(AF_INET6); six.sin6_port = four.sin_port; six.sin6_addr = one
      addresses = [withUnsafeBytes(of: &four) { Data($0) }, withUnsafeBytes(of: &six) { Data($0) }]
      delegate?.netServiceDidResolveAddress(self)
    } else if let end, end <= Date() {
      delegate?.netService(self, didNotResolve: problem(.timeoutError))
    } else {
      later(0.1) { [weak self] in self?.look(mine, until: end) }
    }
  }
  open func stop() {
    run += 1; let was = published; published = false
    later { [self] in
      if was { Announced.shared.services.removeAll { $0 === self }; Announced.shared.tell(self, added: false) }
      delegate?.netServiceDidStop(self)
    }
  }

  open func startMonitoring() { watching = true; if let text { later { [self] in delegate?.netService(self, didUpdateTXTRecord: text) } } }
  open func stopMonitoring() { watching = false }
  open func txtRecordData() -> Data? { text }
  @discardableResult open func setTXTRecord(_ recordData: Data?) -> Bool {
    text = recordData
    if published { later { [self] in Announced.shared.tell(self, text: recordData ?? Data()) } }
    return true
  }
  fileprivate func changed(_ new: Data) { text = new; if watching { delegate?.netService(self, didUpdateTXTRecord: new) } }

  /// A text record is a row of pieces: a length, then key=value.
  open class func data(fromTXTRecord txtDictionary: [String: Data]) -> Data {
    txtDictionary.sorted { $0.key < $1.key }.reduce(into: Data()) { out, item in
      let body = Data(item.key.utf8) + Data("=".utf8) + item.value
      if body.count <= 255 { out.append(UInt8(body.count)); out.append(body) }
    }
  }
  open class func dictionary(fromTXTRecord txtData: Data) -> [String: Data] {
    let bytes = [UInt8](txtData); var all: [String: Data] = [:], at = 0
    while at < bytes.count {
      let item = bytes[(at + 1)...].prefix(Int(bytes[at])), end = item.firstIndex(of: 0x3d) ?? item.endIndex
      at += 1 + Int(bytes[at])
      let key = String(decoding: item[..<end], as: UTF8.self)
      if !key.isEmpty, all[key] == nil { all[key] = Data(item[end...].dropFirst()) }
    }
    return all
  }
  /// False, and no streams, unless the service has been resolved.
  @discardableResult open func getInputStream(_ inputStream: UnsafeMutablePointer<InputStream?>?, outputStream: UnsafeMutablePointer<OutputStream?>?) -> Bool { false }
}

extension Announced {
  fileprivate func tell(_ service: NetService, text: Data) {
    searches.removeAll { $0() == nil }
    for browser in searches.compactMap({ $0() }) { for found in browser.found where found.source === service { found.changed(text) } }
  }
}

open class NetServiceBrowser: NSObject, @unchecked Sendable {
  open weak var delegate: (any NetServiceBrowserDelegate)?
  private let later = Teller()
  open var includesPeerToPeer = false
  fileprivate var found: [NetService] = []
  private var type: String?, domain = "local.", busy = false, run = 0
  open func schedule(in aRunLoop: RunLoop, forMode mode: RunLoop.Mode) {}
  open func remove(from aRunLoop: RunLoop, forMode mode: RunLoop.Mode) {}

  open func searchForBrowsableDomains() { domains() }
  open func searchForRegistrationDomains() { domains() }
  private func domains() { start { [self] in type = nil; delegate?.netServiceBrowser(self, didFindDomain: "local.", moreComing: false) } }
  open func searchForServices(ofType type: String, inDomain domainString: String) {
    start { [self] in
      self.type = withDot(type); domain = domainName(domainString); found = []
      let there = Announced.shared.services.filter { $0.type == self.type && $0.domain == domain }
      Announced.shared.searches.append { [weak self] in self }
      for (i, service) in there.enumerated() { add(service, more: i + 1 < there.count) }
    }
  }
  private func start(_ body: @escaping @Sendable () -> Void) {
    guard !busy else { later { [self] in delegate?.netServiceBrowser(self, didNotSearch: problem(.activityInProgress)) }; return }
    busy = true; run += 1; let mine = run
    later { [self] in delegate?.netServiceBrowserWillSearch(self); if run == mine { body() } }
  }
  open func stop() {
    guard busy else { return }
    busy = false; run += 1; type = nil
    later { [self] in
      if !busy { Announced.shared.searches.removeAll { $0() === self } }
      delegate?.netServiceBrowserDidStopSearch(self)
    }
  }
  private func add(_ service: NetService, more: Bool) {
    let copy = NetService(domain: service.domain, type: service.type, name: service.name); copy.source = service
    found.append(copy); delegate?.netServiceBrowser(self, didFind: copy, moreComing: more)
  }
  fileprivate func changed(_ service: NetService, added: Bool) {
    guard service.type == type, service.domain == domain else { return }
    if added { add(service, more: false) } else if let i = found.firstIndex(where: { $0.source === service }) { delegate?.netServiceBrowser(self, didRemove: found.remove(at: i), moreComing: false) }
  }
}

extension NSDate {
    public class var now: Date { Date() }
    /// Apple's gives the old kind of date again. Linux's own gives a `Date`, which stays the answer where either would do.
    @_disfavoredOverload public func addingTimeInterval(_ seconds: TimeInterval) -> NSDate { NSDate(timeInterval: seconds, since: self as Date) }
}
