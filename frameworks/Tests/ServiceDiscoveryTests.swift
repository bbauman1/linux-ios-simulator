import Foundation
import FoundationAdditions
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
    var third: DNSServiceRef?; same(DNSServiceRegister(&third, UInt32(kDNSServiceFlagsNoAutoRename), 0, "My.App", "_http._tcp", nil, nil, 1, 0, nil, nil, nil), DNSServiceErrorType(kDNSServiceErr_NameConflict), "or is refused")
    same(DNSServiceRegister(&third, 0, 0, "x", "http", nil, nil, 1, 0, nil, nil, nil), DNSServiceErrorType(kDNSServiceErr_BadParam), "a wrong type")
    var resolver: DNSServiceRef?
    let resolve: DNSServiceResolveReply = { _, _, _, _, full, host, port, length, text, _ in
      var n: UInt8 = 0; let p = TXTRecordGetValuePtr(length, text, "PATH", &n); Main.log.append("\(String(cString: full!)) \(UInt16(bigEndian: port)) \(String(decoding: UnsafeRawBufferPointer(start: p, count: Int(n)), as: UTF8.self)) \(String(cString: host!).hasSuffix(".local."))")
    }
    same(DNSServiceResolve(&resolver, 0, 0, "My.App", "_http._tcp", "local", resolve, nil), 0, "resolving"); _ = DNSServiceProcessResult(resolver)
    same(log.last, "My\\.App._http._tcp.local. 8080 / true", "port, text and host")
    _ = DNSServiceProcessResult(browser); DNSServiceRefDeallocate(first); _ = DNSServiceProcessResult(browser); same(log.last, "-My.App|_http._tcp.|local.", "the browser hears that it is gone")
    same(DNSServiceProcessResult(first), DNSServiceErrorType(kDNSServiceErr_BadReference), "a request that has ended")
    // TXT records
    same(TXTRecordGetCount(UInt16(record.count), record), 3, "three entries"); same(TXTRecordContainsKey(UInt16(record.count), record, "Flag"), 1, "keys ignore case"); same(TXTRecordContainsKey(UInt16(record.count), record, "no"), 0, "a missing key")
    var key = [CChar](repeating: 0, count: 256), size: UInt8 = 9, value: UnsafeRawPointer?
    same(TXTRecordGetItemAtIndex(UInt16(record.count), record, 1, 256, &key, &size, &value), 0, "an entry by index"); check(String(cString: key) == "flag" && size == 0 && value == nil, "without a value")
    same(TXTRecordGetItemAtIndex(UInt16(record.count), record, 2, 256, &key, &size, &value), 0, "the last"); check(String(cString: key) == "e" && size == 0 && value != nil, "with an empty value")
    same(TXTRecordGetItemAtIndex(UInt16(record.count), record, 3, 256, &key, &size, &value), DNSServiceErrorType(kDNSServiceErr_Invalid), "past the end")
    // Addresses, on a queue
    let done = DispatchSemaphore(value: 0); var lookup: DNSServiceRef?
    same(DNSServiceGetAddrInfo(&lookup, 0, 0, UInt32(kDNSServiceProtocol_IPv4), "localhost", address, Unmanaged.passUnretained(done).toOpaque()), 0, "looking up a host")
    same(DNSServiceSetDispatchQueue(lookup, .global()), 0, "with a queue"); check(done.wait(timeout: .now() + 5) == .success, "it answers"); same(log.last, "2130706433", "127.0.0.1")
    DNSServiceRefDeallocate(lookup); DNSServiceRefDeallocate(browser); DNSServiceRefDeallocate(resolver); DNSServiceRefDeallocate(second)
    // Mail servers of a domain, whose names point back into the reply
    func name(_ parts: String...) -> [UInt8] { parts.flatMap { [UInt8($0.utf8.count)] + Array($0.utf8) } }
    let question = name("mail", "test") + [0] + [0, 15, 0, 1], head: [UInt8] = [0, 1, 0x81, 0x80, 0, 1, 0, 3, 0, 0, 0, 0]
    func answer(_ type: UInt8, _ data: [UInt8]) -> [UInt8] { [0xC0, 12, 0, type, 0, 1, 0, 0, 1, 44, 0, UInt8(data.count)] + data }
    let packet = head + question + answer(15, [0, 10] + name("mx1") + [0xC0, 12]) + answer(16, name("v=spf1")) + answer(15, [0, 20] + name("mx2") + [0xC0, 17])
    let mail = _dnsRecords(packet, type: 15); same(mail.map(\.name), ["mail.test.", "mail.test."], "two servers"); same(mail.first?.life, 300, "for five minutes")
    same(mail.map(\.data), [[0, 10] + name("mx1", "mail", "test") + [0], [0, 20] + name("mx2", "test") + [0]], "written out"); same(_dnsRecords(packet, type: 16).first?.data, name("v=spf1"), "a text")
    same(_dnsRecords(Array(packet.prefix(60)), type: 15).count, 1, "a reply that was cut"); same(_dnsRecords(head + [0xC0, 12, 0, 15, 0, 1], type: 15), [], "a name that points at itself")
    let asked = DispatchSemaphore(value: 0); var question2: DNSServiceRef?
    same(DNSServiceQueryRecord(&question2, 0, 0, "nothing.invalid", UInt16(kDNSServiceType_MX), UInt16(kDNSServiceClass_IN), { @Sendable _, _, _, code, _, _, _, _, _, _, context in
      Main.log.append("\(code != 0)"); Unmanaged<DispatchSemaphore>.fromOpaque(context!).takeUnretainedValue().signal() }, Unmanaged.passUnretained(asked).toOpaque()), 0, "asks for mail servers")
    DNSServiceSetDispatchQueue(question2, .global()); check(asked.wait(timeout: .now() + 20) == .success && log.last == "true", "no such domain"); DNSServiceRefDeallocate(question2)
    // The same with Foundation's older classes
    let ear = Listener(), browser2 = NetServiceBrowser(); browser2.delegate = ear; browser2.searchForServices(ofType: "_music._tcp", inDomain: "")
    let piano = NetService(domain: "", type: "_music._tcp.", name: "Piano", port: 4000); piano.delegate = ear; piano.setTXTRecord(NetService.data(fromTXTRecord: ["a": Data("1".utf8)])); piano.publish()
    RunLoop.main.run(until: Date() + 0.4); piano.stop(); RunLoop.main.run(until: Date() + 0.2); browser2.stop()
    let nobody = NetService(domain: "", type: "_x._tcp", name: "No"); nobody.delegate = ear; nobody.resolve(withTimeout: 0.2); RunLoop.main.run(until: Date() + 0.5)
    same(ear.heard.sorted(), ["found Piano", "lost Piano", "not resolved No", "published Piano", "resolved 4000 1", "will search"], "NetService")
    finish("dnssd")
  }
}
final class Listener: NSObject, NetServiceBrowserDelegate, NetServiceDelegate {
  var heard: [String] = [], found: NetService?
  func netServiceBrowserWillSearch(_ browser: NetServiceBrowser) { heard.append("will search") }
  func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) { heard.append("found " + service.name); found = service; service.delegate = self; service.resolve(withTimeout: 1) }
  func netServiceBrowser(_ browser: NetServiceBrowser, didRemove service: NetService, moreComing: Bool) { heard.append("lost " + service.name) }
  func netServiceDidPublish(_ sender: NetService) { heard.append("published " + sender.name) }
  func netServiceDidResolveAddress(_ sender: NetService) { heard.append("resolved \(sender.port) " + String(decoding: NetService.dictionary(fromTXTRecord: sender.txtRecordData() ?? Data())["a"] ?? Data(), as: UTF8.self)) }
  func netService(_ sender: NetService, didNotResolve errorDict: [String: NSNumber]) { heard.append("not resolved " + sender.name) }
}
