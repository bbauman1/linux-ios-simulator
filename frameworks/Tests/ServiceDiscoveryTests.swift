import Foundation
import dnssd
// Runs on a background queue, so it is not written inside main()
private let address: DNSServiceGetAddrInfoReply = { _, flags, _, code, _, address, _, context in
  if code == 0, let address, address.pointee.sa_family == AF_INET { address.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { Main.log.append("\(UInt32(bigEndian: $0.pointee.sin_addr.s_addr))") } }
  if flags & 1 == 0 { Unmanaged<DispatchSemaphore>.fromOpaque(context!).takeUnretainedValue().signal() }
}
@main struct Main {
  nonisolated(unsafe) static var log: [String] = []
  nonisolated static func main() {
    // Within the app: a browser hears of a service, resolves it, and hears that it is gone
    let browse: DNSServiceBrowseReply = { _, flags, _, _, name, type, domain, _ in Main.log.append("\(flags & 2 != 0 ? "+" : "-")\(String(cString: name!))|\(String(cString: type!))|\(String(cString: domain!))") }
    let register: DNSServiceRegisterReply = { _, _, code, name, _, _, context in Main.log.append("registered \(code) \(String(cString: name!)) \(context!.load(as: Int.self))") }
    var number = 7, browser: DNSServiceRef?, first: DNSServiceRef?, second: DNSServiceRef?; let record: [UInt8] = [6] + Array("path=/".utf8) + [4] + Array("flag".utf8) + [2] + Array("e=".utf8)
    same(DNSServiceBrowse(&browser, 0, 0, "_http._tcp", nil, browse, nil), 0, "a browser starts")
    same(DNSServiceRegister(&first, 0, 0, "My.App", "_http._tcp", nil, nil, UInt16(8080).bigEndian, UInt16(record.count), record, register, &number), 0, "a service starts")
    same(DNSServiceProcessResult(first), 0, "its answer is read"); same(log.last, "registered 0 My.App 7", "with name and context")
    same(DNSServiceProcessResult(browser), 0, "the browser's too"); same(log.last, "+My.App|_http._tcp.|local.", "it found the service")
    same(DNSServiceRegister(&second, 0, 0, "My.App", "_http._tcp", nil, nil, 1, 0, nil, register, &number), 0, "the same name again"); _ = DNSServiceProcessResult(second); same(log.last, "registered 0 My.App (2) 7", "gets a number")
    var third: DNSServiceRef?; same(DNSServiceRegister(&third, kDNSServiceFlagsNoAutoRename, 0, "My.App", "_http._tcp", nil, nil, 1, 0, nil, nil, nil), kDNSServiceErr_NameConflict, "or is refused")
    same(DNSServiceRegister(&third, 0, 0, "x", "http", nil, nil, 1, 0, nil, nil, nil), kDNSServiceErr_BadParam, "a wrong type")
    var resolver: DNSServiceRef?
    let resolve: DNSServiceResolveReply = { _, _, _, _, full, host, port, length, text, _ in
      var n: UInt8 = 0; let p = TXTRecordGetValuePtr(length, text, "PATH", &n); Main.log.append("\(String(cString: full!)) \(UInt16(bigEndian: port)) \(String(decoding: UnsafeRawBufferPointer(start: p, count: Int(n)), as: UTF8.self)) \(String(cString: host!).hasSuffix(".local."))")
    }
    same(DNSServiceResolve(&resolver, 0, 0, "My.App", "_http._tcp", "local", resolve, nil), 0, "resolving"); _ = DNSServiceProcessResult(resolver)
    same(log.last, "My\\.App._http._tcp.local. 8080 / true", "port, text and host")
    _ = DNSServiceProcessResult(browser); DNSServiceRefDeallocate(first); _ = DNSServiceProcessResult(browser); same(log.last, "-My.App|_http._tcp.|local.", "the browser hears that it is gone")
    same(DNSServiceProcessResult(first), kDNSServiceErr_BadReference, "a request that has ended")
    // TXT records
    same(TXTRecordGetCount(UInt16(record.count), record), 3, "three entries"); same(TXTRecordContainsKey(UInt16(record.count), record, "Flag"), 1, "keys ignore case"); same(TXTRecordContainsKey(UInt16(record.count), record, "no"), 0, "a missing key")
    var key = [CChar](repeating: 0, count: 256), size: UInt8 = 9, value: UnsafeRawPointer?
    same(TXTRecordGetItemAtIndex(UInt16(record.count), record, 1, 256, &key, &size, &value), 0, "an entry by index"); check(String(cString: key) == "flag" && size == 0 && value == nil, "without a value")
    same(TXTRecordGetItemAtIndex(UInt16(record.count), record, 2, 256, &key, &size, &value), 0, "the last"); check(String(cString: key) == "e" && size == 0 && value != nil, "with an empty value")
    same(TXTRecordGetItemAtIndex(UInt16(record.count), record, 3, 256, &key, &size, &value), kDNSServiceErr_Invalid, "past the end")
    // Addresses, on a queue
    let done = DispatchSemaphore(value: 0); var lookup: DNSServiceRef?
    same(DNSServiceGetAddrInfo(&lookup, 0, 0, kDNSServiceProtocol_IPv4, "localhost", address, Unmanaged.passUnretained(done).toOpaque()), 0, "looking up a host")
    same(DNSServiceSetDispatchQueue(lookup, .global()), 0, "with a queue"); check(done.wait(timeout: .now() + 5) == .success, "it answers"); same(log.last, "2130706433", "127.0.0.1")
    DNSServiceRefDeallocate(lookup); DNSServiceRefDeallocate(browser); DNSServiceRefDeallocate(resolver); DNSServiceRefDeallocate(second)
    finish("dnssd")
  }
}
