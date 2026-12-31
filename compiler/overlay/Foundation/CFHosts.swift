// CFHost: the addresses of a name, asked at once and on the caller's thread.
import CoreFoundation
import Glibc

open class CFHost: NSObject, @unchecked Sendable {
  let name: String?, given: Data?
  var addresses: [Data]?, names: [String]?
  init(name: String?, address: Data?) { self.name = name; given = address }
}
public enum CFHostInfoType: Int32, Sendable { case addresses, names, reachability }
public func CFHostCreateWithName(_ allocator: CFAllocator?, _ name: CFString) -> Unmanaged<CFHost> { .passRetained(CFHost(name: name as String, address: nil)) }
public func CFHostCreateWithAddress(_ allocator: CFAllocator?, _ address: CFData) -> Unmanaged<CFHost> { .passRetained(CFHost(name: nil, address: address as Data)) }
/// Waits for the answer. Reachability isn't told.
public func CFHostStartInfoResolution(_ host: CFHost, _ info: CFHostInfoType, _ error: UnsafeMutablePointer<CFStreamError>?) -> Bool {
  func fail(_ code: Int32) -> Bool { error?.pointee = CFStreamError(domain: 12, error: code); return false }  // kCFStreamErrorDomainNetDB
  switch info {
  case .addresses:
    if let given = host.given { host.addresses = [given]; return true }
    var hints = addrinfo(), list: UnsafeMutablePointer<addrinfo>?
    hints.ai_socktype = Int32(SOCK_STREAM.rawValue)
    let result = getaddrinfo(host.name ?? "", nil, &hints, &list)
    guard result == 0 else { return fail(result) }
    defer { freeaddrinfo(list) }
    host.addresses = sequence(first: list, next: { $0?.pointee.ai_next }).compactMap { $0.map { Data(bytes: $0.pointee.ai_addr, count: Int($0.pointee.ai_addrlen)) } }
    return true
  case .names:
    if let name = host.name { host.names = [name]; return true }
    guard let given = host.given else { return fail(EAI_NONAME) }
    var name = [CChar](repeating: 0, count: 1025)
    let result = given.withUnsafeBytes { getnameinfo($0.baseAddress!.assumingMemoryBound(to: sockaddr.self), socklen_t(given.count), &name, 1025, nil, 0, NI_NAMEREQD) }
    guard result == 0 else { return fail(result) }
    host.names = [String(cString: name)]
    return true
  case .reachability: return fail(EAI_FAIL)
  }
}
public func CFHostGetAddressing(_ host: CFHost, _ resolved: UnsafeMutablePointer<DarwinBoolean>?) -> Unmanaged<CFArray>? {
  resolved?.pointee = DarwinBoolean(host.addresses != nil)
  return host.addresses.map { .passUnretained(kept(host, $0 as NSArray)) }
}
public func CFHostGetNames(_ host: CFHost, _ resolved: UnsafeMutablePointer<DarwinBoolean>?) -> Unmanaged<CFArray>? {
  resolved?.pointee = DarwinBoolean(host.names != nil)
  return host.names.map { .passUnretained(kept(host, $0 as NSArray)) }
}
public func CFHostCancelInfoResolution(_ host: CFHost, _ info: CFHostInfoType) {}
/// The caller doesn't own what a Get function returns, so it lives as long as this pool.
private func kept(_ host: CFHost, _ array: NSArray) -> CFArray { _ = Unmanaged.passRetained(array).autorelease(); return array as CFArray }
