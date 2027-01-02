@_exported import Foundation
import Dispatch
import Glibc

// DNS service discovery in C. Services that the app registers are found by the same app. Host names and records are looked up with the system's resolver.
// Nothing is announced on the network.

public typealias DNSServiceRef = OpaquePointer
public typealias DNSRecordRef = OpaquePointer
public typealias DNSServiceFlags = UInt32
public typealias DNSServiceProtocol = UInt32
public typealias DNSServiceErrorType = Int32
public typealias dnssd_sock_t = Int32

public let kDNSServiceFlagsMoreComing: Int = 0x1, kDNSServiceFlagsAdd: Int = 0x2, kDNSServiceFlagsDefault: Int = 0x4, kDNSServiceFlagsNoAutoRename: Int = 0x8,
  kDNSServiceFlagsShared: Int = 0x10, kDNSServiceFlagsUnique: Int = 0x20, kDNSServiceFlagsBrowseDomains: Int = 0x40, kDNSServiceFlagsRegistrationDomains: Int = 0x80,
  kDNSServiceFlagsLongLivedQuery: Int = 0x100, kDNSServiceFlagsAllowRemoteQuery: Int = 0x200, kDNSServiceFlagsForceMulticast: Int = 0x400,
  kDNSServiceFlagsReturnIntermediates: Int = 0x1000, kDNSServiceFlagsShareConnection: Int = 0x4000, kDNSServiceFlagsSuppressUnusable: Int = 0x8000,
  kDNSServiceFlagsTimeout: Int = 0x10000, kDNSServiceFlagsIncludeP2P: Int = 0x20000, kDNSServiceFlagsWakeOnResolve: Int = 0x40000
public let kDNSServiceProtocol_IPv4: Int = 1, kDNSServiceProtocol_IPv6: Int = 2, kDNSServiceProtocol_UDP: Int = 0x10, kDNSServiceProtocol_TCP: Int = 0x20
public let kDNSServiceInterfaceIndexAny: UInt32 = 0, kDNSServiceInterfaceIndexLocalOnly = UInt32.max, kDNSServiceInterfaceIndexUnicast = UInt32.max - 1, kDNSServiceInterfaceIndexP2P = UInt32.max - 2
public let kDNSServiceMaxServiceName = 64, kDNSServiceMaxDomainName = 1009
public let kDNSServiceErr_NoError: Int = 0, kDNSServiceErr_Unknown: Int = -65537, kDNSServiceErr_NoSuchName: Int = -65538, kDNSServiceErr_NoMemory: Int = -65539,
  kDNSServiceErr_BadParam: Int = -65540, kDNSServiceErr_BadReference: Int = -65541, kDNSServiceErr_BadState: Int = -65542, kDNSServiceErr_BadFlags: Int = -65543,
  kDNSServiceErr_Unsupported: Int = -65544, kDNSServiceErr_NotInitialized: Int = -65545, kDNSServiceErr_AlreadyRegistered: Int = -65547, kDNSServiceErr_NameConflict: Int = -65548,
  kDNSServiceErr_Invalid: Int = -65549, kDNSServiceErr_Firewall: Int = -65550, kDNSServiceErr_Incompatible: Int = -65551, kDNSServiceErr_BadInterfaceIndex: Int = -65552,
  kDNSServiceErr_Refused: Int = -65553, kDNSServiceErr_NoSuchRecord: Int = -65554, kDNSServiceErr_NoAuth: Int = -65555, kDNSServiceErr_NoSuchKey: Int = -65556,
  kDNSServiceErr_NATTraversal: Int = -65557, kDNSServiceErr_DoubleNAT: Int = -65558, kDNSServiceErr_BadTime: Int = -65559, kDNSServiceErr_BadSig: Int = -65560,
  kDNSServiceErr_BadKey: Int = -65561, kDNSServiceErr_Transient: Int = -65562, kDNSServiceErr_ServiceNotRunning: Int = -65563, kDNSServiceErr_NATPortMappingUnsupported: Int = -65564,
  kDNSServiceErr_NATPortMappingDisabled: Int = -65565, kDNSServiceErr_NoRouter: Int = -65566, kDNSServiceErr_PollingMode: Int = -65567, kDNSServiceErr_Timeout: Int = -65568,
  kDNSServiceErr_DefunctConnection: Int = -65569, kDNSServiceErr_PolicyDenied: Int = -65570, kDNSServiceErr_NotPermitted: Int = -65571
public let kDNSServiceClass_IN = 1
public let kDNSServiceType_A = 1, kDNSServiceType_NS = 2, kDNSServiceType_CNAME = 5, kDNSServiceType_SOA = 6, kDNSServiceType_PTR = 12, kDNSServiceType_HINFO = 13, kDNSServiceType_MX = 15,
  kDNSServiceType_TXT = 16, kDNSServiceType_AAAA = 28, kDNSServiceType_LOC = 29, kDNSServiceType_SRV = 33, kDNSServiceType_NAPTR = 35, kDNSServiceType_DNAME = 39, kDNSServiceType_OPT = 41,
  kDNSServiceType_DS = 43, kDNSServiceType_RRSIG = 46, kDNSServiceType_NSEC = 47, kDNSServiceType_DNSKEY = 48, kDNSServiceType_TLSA = 52, kDNSServiceType_SVCB = 64, kDNSServiceType_HTTPS = 65,
  kDNSServiceType_ANY = 255

public typealias DNSServiceRegisterReply = @convention(c) (DNSServiceRef?, DNSServiceFlags, DNSServiceErrorType, UnsafePointer<CChar>?, UnsafePointer<CChar>?, UnsafePointer<CChar>?, UnsafeMutableRawPointer?) -> Void
public typealias DNSServiceBrowseReply = @convention(c) (DNSServiceRef?, DNSServiceFlags, UInt32, DNSServiceErrorType, UnsafePointer<CChar>?, UnsafePointer<CChar>?, UnsafePointer<CChar>?, UnsafeMutableRawPointer?) -> Void
public typealias DNSServiceResolveReply = @convention(c) (DNSServiceRef?, DNSServiceFlags, UInt32, DNSServiceErrorType, UnsafePointer<CChar>?, UnsafePointer<CChar>?, UInt16, UInt16, UnsafePointer<UInt8>?, UnsafeMutableRawPointer?) -> Void
public typealias DNSServiceGetAddrInfoReply = @convention(c) (DNSServiceRef?, DNSServiceFlags, UInt32, DNSServiceErrorType, UnsafePointer<CChar>?, UnsafePointer<sockaddr>?, UInt32, UnsafeMutableRawPointer?) -> Void
public typealias DNSServiceQueryRecordReply = @convention(c) (DNSServiceRef?, DNSServiceFlags, UInt32, DNSServiceErrorType, UnsafePointer<CChar>?, UInt16, UInt16, UInt16, UnsafeRawPointer?, UInt32, UnsafeMutableRawPointer?) -> Void
public typealias DNSServiceDomainEnumReply = @convention(c) (DNSServiceRef?, DNSServiceFlags, UInt32, DNSServiceErrorType, UnsafePointer<CChar>?, UnsafeMutableRawPointer?) -> Void

private struct Service { let name: String, type: String, domain: String, host: String, port: UInt16, text: [UInt8] }

/// One request. Its answers wait until the app reads them, or go to the queue that the app has set.
private final class Request: @unchecked Sendable {
  var waiting: [() -> Void] = [], queue: DispatchQueue?, ended = false, wantsType: String?, found: ((Service, Bool) -> Void)?, own: Service?
  let ends: (read: Int32, write: Int32)
  init?() { var pair: [Int32] = [0, 0]; guard pipe(&pair) == 0 else { return nil }; for end in pair { _ = fcntl(end, F_SETFD, FD_CLOEXEC) }; ends = (pair[0], pair[1]) }
  deinit { close(ends.read); close(ends.write) }
}
private final class Center: @unchecked Sendable {
  static let shared = Center()
  let lock = NSRecursiveLock(); var requests: [OpaquePointer: Request] = [:]
  func start(_ out: UnsafeMutablePointer<DNSServiceRef?>?, _ body: (Request, DNSServiceRef) -> Void) -> DNSServiceErrorType {
    guard let out else { return DNSServiceErrorType(kDNSServiceErr_BadParam) }; guard let it = Request() else { return DNSServiceErrorType(kDNSServiceErr_NoMemory) }
    let ref = OpaquePointer(Unmanaged.passUnretained(it).toOpaque()); lock.lock(); defer { lock.unlock() }
    requests[ref] = it; out.pointee = ref; body(it, ref); return 0
  }
  func tell(_ it: Request, _ body: @escaping () -> Void) {
    lock.lock(); defer { lock.unlock() }; guard !it.ended else { return }
    if let queue = it.queue { deliver(it, queue, body) } else { it.waiting.append(body); var one: UInt8 = 1; _ = write(it.ends.write, &one, 1) }
  }
  func deliver(_ it: Request, _ queue: DispatchQueue, _ body: @escaping () -> Void) {
    nonisolated(unsafe) let body = body; queue.async { self.lock.lock(); let ended = it.ended; self.lock.unlock(); if !ended { body() } }
  }
  subscript(ref: DNSServiceRef?) -> Request? { lock.lock(); defer { lock.unlock() }; return ref.flatMap { requests[$0] } }
}
private func text(_ p: UnsafePointer<CChar>?) -> String? { p.map { String(cString: $0) }.flatMap { $0.isEmpty ? nil : $0 } }
private func dotted(_ s: String) -> String { s.hasSuffix(".") ? s : s + "." }
private func valid(_ type: String) -> Bool { let p = type.split(separator: "."); return p.count == 2 && p[0].hasPrefix("_") && p[0].count > 1 && (p[1] == "_tcp" || p[1] == "_udp") }
private var hostName: String { let name = ProcessInfo.processInfo.hostName.split(separator: ".").first.map(String.init) ?? "localhost"; return name + ".local." }

public func DNSServiceRegister(_ sdRef: UnsafeMutablePointer<DNSServiceRef?>!, _ flags: DNSServiceFlags, _ interfaceIndex: UInt32, _ name: UnsafePointer<CChar>!, _ regtype: UnsafePointer<CChar>!,
  _ domain: UnsafePointer<CChar>!, _ host: UnsafePointer<CChar>!, _ port: UInt16, _ txtLen: UInt16, _ txtRecord: UnsafeRawPointer!, _ callBack: DNSServiceRegisterReply!, _ context: UnsafeMutableRawPointer!) -> DNSServiceErrorType {
  // A type can carry subtypes after commas
  guard let type = text(regtype)?.split(separator: ",").first.map(String.init), valid(type) else { return DNSServiceErrorType(kDNSServiceErr_BadParam) }
  let wanted = text(name) ?? String(hostName.dropLast(7)), domain = dotted(text(domain) ?? "local"), record = txtRecord.map { Array(UnsafeRawBufferPointer(start: $0, count: Int(txtLen))) } ?? [0]
  let center = Center.shared; center.lock.lock(); defer { center.lock.unlock() }
  var name = wanted, number = 2; func taken() -> Bool { center.requests.values.contains { $0.own.map { $0.name == name && $0.type == dotted(type) && $0.domain == domain } ?? false } }
  if taken(), flags & UInt32(kDNSServiceFlagsNoAutoRename) != 0 { return DNSServiceErrorType(kDNSServiceErr_NameConflict) }
  while taken() { name = "\(wanted) (\(number))"; number += 1 }
  let service = Service(name: name, type: dotted(type), domain: domain, host: dotted(text(host) ?? hostName), port: port, text: record)
  nonisolated(unsafe) let context = context, callBack = callBack
  return center.start(sdRef) { it, ref in
    it.own = service
    if let callBack { center.tell(it) { callBack(ref, UInt32(kDNSServiceFlagsAdd), 0, service.name, service.type, service.domain, context) } }
    for other in center.requests.values where other.wantsType == service.type { other.found?(service, true) }
  }
}
public func DNSServiceBrowse(_ sdRef: UnsafeMutablePointer<DNSServiceRef?>!, _ flags: DNSServiceFlags, _ interfaceIndex: UInt32, _ regtype: UnsafePointer<CChar>!, _ domain: UnsafePointer<CChar>!,
  _ callBack: DNSServiceBrowseReply!, _ context: UnsafeMutableRawPointer!) -> DNSServiceErrorType {
  guard let type = text(regtype)?.split(separator: ",").first.map(String.init), valid(type), let callBack else { return DNSServiceErrorType(kDNSServiceErr_BadParam) }
  let domain = text(domain).map(dotted), center = Center.shared; nonisolated(unsafe) let context = context
  return center.start(sdRef) { it, ref in
    it.wantsType = dotted(type)
    it.found = { [weak it] service, there in
      guard let it, domain == nil || domain == service.domain else { return }
      center.tell(it) { callBack(ref, there ? UInt32(kDNSServiceFlagsAdd) : 0, 1, 0, service.name, service.type, service.domain, context) }
    }
    for other in center.requests.values { if let own = other.own, own.type == it.wantsType { it.found?(own, true) } }
  }
}
public func DNSServiceResolve(_ sdRef: UnsafeMutablePointer<DNSServiceRef?>!, _ flags: DNSServiceFlags, _ interfaceIndex: UInt32, _ name: UnsafePointer<CChar>!, _ regtype: UnsafePointer<CChar>!, _ domain: UnsafePointer<CChar>!,
  _ callBack: DNSServiceResolveReply!, _ context: UnsafeMutableRawPointer!) -> DNSServiceErrorType {
  guard let name = text(name), let type = text(regtype).map(dotted), let domain = text(domain).map(dotted), let callBack else { return DNSServiceErrorType(kDNSServiceErr_BadParam) }
  let center = Center.shared; nonisolated(unsafe) let context = context
  return center.start(sdRef) { it, ref in
    // As on iOS, a name that nobody has is waited for
    it.wantsType = type
    it.found = { [weak it] service, there in
      guard let it, there, service.name == name, service.domain == domain else { return }
      center.tell(it) {
        let full = (0..<1).map { _ in var out = [CChar](repeating: 0, count: kDNSServiceMaxDomainName); _ = DNSServiceConstructFullName(&out, service.name, service.type, service.domain); return out }[0]
        service.text.withUnsafeBufferPointer { callBack(ref, 0, 1, 0, full, service.host, service.port, UInt16($0.count), $0.baseAddress, context) }
      }
    }
    for other in center.requests.values { if let own = other.own, own.type == type { it.found?(own, true) } }
  }
}
/// Asks the system's resolver, away from the caller, and hands over the addresses one by one.
private func look(_ host: String, _ protocols: DNSServiceProtocol, _ body: @escaping @Sendable ([[UInt8]], Int32) -> Void) {
  DispatchQueue.global().async {
    var hints = addrinfo(), list: UnsafeMutablePointer<addrinfo>?; hints.ai_socktype = Int32(SOCK_STREAM.rawValue)
    hints.ai_family = protocols & 3 == UInt32(kDNSServiceProtocol_IPv4) ? AF_INET : protocols & 3 == UInt32(kDNSServiceProtocol_IPv6) ? AF_INET6 : AF_UNSPEC
    let mine = host.lowercased() == hostName.lowercased(), code = getaddrinfo(mine ? "localhost" : host.hasSuffix(".") ? String(host.dropLast()) : host, nil, &hints, &list); defer { if let list { freeaddrinfo(list) } }
    var out: [[UInt8]] = [], next = list
    while let it = next { if let address = it.pointee.ai_addr { out.append(Array(UnsafeRawBufferPointer(start: address, count: Int(it.pointee.ai_addrlen)))) }; next = it.pointee.ai_next }
    body(out, code == 0 ? 0 : code == EAI_AGAIN ? DNSServiceErrorType(kDNSServiceErr_ServiceNotRunning) : DNSServiceErrorType(kDNSServiceErr_NoSuchRecord))
  }
}
public func DNSServiceGetAddrInfo(_ sdRef: UnsafeMutablePointer<DNSServiceRef?>!, _ flags: DNSServiceFlags, _ interfaceIndex: UInt32, _ protocol: DNSServiceProtocol, _ hostname: UnsafePointer<CChar>!,
  _ callBack: DNSServiceGetAddrInfoReply!, _ context: UnsafeMutableRawPointer!) -> DNSServiceErrorType {
  guard let host = text(hostname), let callBack else { return DNSServiceErrorType(kDNSServiceErr_BadParam) }; nonisolated(unsafe) let context = context
  return Center.shared.start(sdRef) { it, ref in
    look(host, `protocol`) { addresses, code in
      if addresses.isEmpty { Center.shared.tell(it) { callBack(ref, 0, 0, code == 0 ? DNSServiceErrorType(kDNSServiceErr_NoSuchRecord) : code, dotted(host), nil, 0, context) } }
      for (i, bytes) in addresses.enumerated() {
        Center.shared.tell(it) { bytes.withUnsafeBytes { callBack(ref, UInt32(kDNSServiceFlagsAdd) | (i + 1 < addresses.count ? UInt32(kDNSServiceFlagsMoreComing) : 0), 0, 0, dotted(host), $0.baseAddress!.assumingMemoryBound(to: sockaddr.self), 60, context) } }
      }
    }
  }
}
public func DNSServiceQueryRecord(_ sdRef: UnsafeMutablePointer<DNSServiceRef?>!, _ flags: DNSServiceFlags, _ interfaceIndex: UInt32, _ fullname: UnsafePointer<CChar>!, _ rrtype: UInt16, _ rrclass: UInt16,
  _ callBack: DNSServiceQueryRecordReply!, _ context: UnsafeMutableRawPointer!) -> DNSServiceErrorType {
  guard let host = text(fullname), let callBack else { return DNSServiceErrorType(kDNSServiceErr_BadParam) }; nonisolated(unsafe) let context = context
  guard rrtype == kDNSServiceType_A || rrtype == kDNSServiceType_AAAA else {
    return Center.shared.start(sdRef) { it, ref in
      ask(host, Int32(rrclass), Int32(rrtype)) { records, code in
        if records.isEmpty { Center.shared.tell(it) { callBack(ref, 0, 0, code == 0 ? DNSServiceErrorType(kDNSServiceErr_NoSuchRecord) : code, dotted(host), rrtype, rrclass, 0, nil, 0, context) } }
        for (i, record) in records.enumerated() {
          Center.shared.tell(it) { record.data.withUnsafeBytes { callBack(ref, UInt32(kDNSServiceFlagsAdd) | (i + 1 < records.count ? UInt32(kDNSServiceFlagsMoreComing) : 0), 0, 0, record.name, record.type, rrclass, UInt16($0.count), $0.baseAddress, record.life, context) } }
        }
      }
    }
  }
  let four = rrtype == kDNSServiceType_A
  return Center.shared.start(sdRef) { it, ref in
    look(host, four ? UInt32(kDNSServiceProtocol_IPv4) : UInt32(kDNSServiceProtocol_IPv6)) { addresses, code in
      if addresses.isEmpty { Center.shared.tell(it) { callBack(ref, 0, 0, code == 0 ? DNSServiceErrorType(kDNSServiceErr_NoSuchRecord) : code, dotted(host), rrtype, rrclass, 0, nil, 0, context) } }
      for (i, bytes) in addresses.enumerated() {
        let data = four ? Array(bytes[4..<8]) : Array(bytes[8..<24])
        Center.shared.tell(it) { data.withUnsafeBytes { callBack(ref, UInt32(kDNSServiceFlagsAdd) | (i + 1 < addresses.count ? UInt32(kDNSServiceFlagsMoreComing) : 0), 0, 0, dotted(host), rrtype, rrclass, UInt16($0.count), $0.baseAddress, 60, context) } }
      }
    }
  }
}
public func DNSServiceEnumerateDomains(_ sdRef: UnsafeMutablePointer<DNSServiceRef?>!, _ flags: DNSServiceFlags, _ interfaceIndex: UInt32, _ callBack: DNSServiceDomainEnumReply!, _ context: UnsafeMutableRawPointer!) -> DNSServiceErrorType {
  guard let callBack else { return DNSServiceErrorType(kDNSServiceErr_BadParam) }; nonisolated(unsafe) let context = context
  return Center.shared.start(sdRef) { it, ref in Center.shared.tell(it) { callBack(ref, UInt32(kDNSServiceFlagsAdd) | UInt32(kDNSServiceFlagsDefault), 0, 0, "local.", context) } }
}
public func DNSServiceSetDispatchQueue(_ service: DNSServiceRef!, _ queue: DispatchQueue!) -> DNSServiceErrorType {
  let center = Center.shared; guard let it = center[service] else { return DNSServiceErrorType(kDNSServiceErr_BadReference) }
  center.lock.lock(); defer { center.lock.unlock() }; it.queue = queue
  if let queue { let waiting = it.waiting; it.waiting = []; for body in waiting { center.deliver(it, queue, body) } }
  return 0
}
public func DNSServiceRefSockFD(_ sdRef: DNSServiceRef!) -> dnssd_sock_t { Center.shared[sdRef]?.ends.read ?? -1 }
/// Waits for an answer if none is there, as Apple's does.
public func DNSServiceProcessResult(_ sdRef: DNSServiceRef!) -> DNSServiceErrorType {
  guard let it = Center.shared[sdRef] else { return DNSServiceErrorType(kDNSServiceErr_BadReference) }
  var byte: UInt8 = 0; guard read(it.ends.read, &byte, 1) == 1 else { return DNSServiceErrorType(kDNSServiceErr_ServiceNotRunning) }
  Center.shared.lock.lock(); let body = it.waiting.isEmpty ? nil : it.waiting.removeFirst(); Center.shared.lock.unlock(); body?(); return 0
}
public func DNSServiceRefDeallocate(_ sdRef: DNSServiceRef!) {
  let center = Center.shared; center.lock.lock(); defer { center.lock.unlock() }
  guard let it = sdRef.flatMap({ center.requests.removeValue(forKey: $0) }) else { return }
  it.ended = true; it.waiting = []
  if let own = it.own { for other in center.requests.values where other.wantsType == own.type { other.found?(own, false) } }
}

/// Dots, backslashes and control characters of the service's name are written with a backslash.
@discardableResult public func DNSServiceConstructFullName(_ fullName: UnsafeMutablePointer<CChar>!, _ service: UnsafePointer<CChar>!, _ regtype: UnsafePointer<CChar>!, _ domain: UnsafePointer<CChar>!) -> DNSServiceErrorType {
  guard let type = text(regtype), let domain = text(domain), let fullName else { return DNSServiceErrorType(kDNSServiceErr_BadParam) }
  var out: [UInt8] = []
  if let service = text(service) {
    for c in service.utf8 {
      if c <= 32 { out += [92, 48 + c / 100, 48 + c / 10 % 10, 48 + c % 10] } else { if c == 46 || c == 92 { out.append(92) }; out.append(c) }
    }
    out.append(46)
  }
  out += Array(dotted(type).utf8) + Array(dotted(domain).utf8); guard out.count < kDNSServiceMaxDomainName else { return DNSServiceErrorType(kDNSServiceErr_BadParam) }
  for (i, c) in out.enumerated() { fullName[i] = CChar(bitPattern: c) }; fullName[out.count] = 0; return 0
}

// TXT records: a list of "key=value", each behind its length
private func entries(_ length: UInt16, _ record: UnsafeRawPointer?) -> [(key: String, value: Range<Int>?)] {
  guard let record else { return [] }; var out: [(key: String, value: Range<Int>?)] = [], at = 0; let length = Int(length)
  while at < length {
    let n = Int(record.load(fromByteOffset: at, as: UInt8.self)), from = at + 1, to = from + n; guard to <= length else { break }; at = to; guard n > 0 else { continue }
    let bytes = UnsafeRawBufferPointer(start: record + from, count: n), equals = bytes.firstIndex(of: 61)
    out.append((String(decoding: bytes[..<(equals ?? n)], as: UTF8.self), equals.map { from + $0 + 1..<to }))
  }
  return out
}
private func entry(_ length: UInt16, _ record: UnsafeRawPointer?, _ key: UnsafePointer<CChar>?) -> (key: String, value: Range<Int>?)? { text(key).flatMap { key in entries(length, record).first { $0.key.lowercased() == key.lowercased() } } }
public func TXTRecordContainsKey(_ txtLen: UInt16, _ txtRecord: UnsafeRawPointer!, _ key: UnsafePointer<CChar>!) -> Int32 { entry(txtLen, txtRecord, key) == nil ? 0 : 1 }
public func TXTRecordGetCount(_ txtLen: UInt16, _ txtRecord: UnsafeRawPointer!) -> UInt16 { UInt16(entries(txtLen, txtRecord).count) }
public func TXTRecordGetValuePtr(_ txtLen: UInt16, _ txtRecord: UnsafeRawPointer!, _ key: UnsafePointer<CChar>!, _ valueLen: UnsafeMutablePointer<UInt8>!) -> UnsafeRawPointer! {
  guard let value = entry(txtLen, txtRecord, key)?.value else { return nil }; valueLen?.pointee = UInt8(value.count); return txtRecord + value.lowerBound
}
public func TXTRecordGetItemAtIndex(_ txtLen: UInt16, _ txtRecord: UnsafeRawPointer!, _ itemIndex: UInt16, _ keyBufLen: UInt16, _ key: UnsafeMutablePointer<CChar>!, _ valueLen: UnsafeMutablePointer<UInt8>!,
  _ value: UnsafeMutablePointer<UnsafeRawPointer?>!) -> DNSServiceErrorType {
  let all = entries(txtLen, txtRecord); guard Int(itemIndex) < all.count else { return DNSServiceErrorType(kDNSServiceErr_Invalid) }
  let it = all[Int(itemIndex)], bytes = Array(it.key.utf8); guard bytes.count < Int(keyBufLen) else { return DNSServiceErrorType(kDNSServiceErr_NoMemory) }
  for (i, c) in bytes.enumerated() { key[i] = CChar(bitPattern: c) }; key[bytes.count] = 0
  valueLen.pointee = UInt8(it.value?.count ?? 0); value.pointee = it.value.map { txtRecord + $0.lowerBound }; return 0
}
