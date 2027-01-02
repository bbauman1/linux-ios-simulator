import Dispatch
import Glibc

// Records other than addresses, such as the mail servers of a domain. The system's resolver sends the question and gives back the answer as it came.
@_silgen_name("res_query") private func res_query(_ name: UnsafePointer<CChar>, _ kind: Int32, _ type: Int32, _ answer: UnsafeMutablePointer<UInt8>, _ room: Int32) -> Int32
@_silgen_name("__h_errno_location") private func lookupError() -> UnsafeMutablePointer<Int32>

public struct _DNSRecord: Sendable, Equatable { public var name: String, type: UInt16, life: UInt32, data: [UInt8] }

/// The answers of a reply that have the type. Names inside of them are written out, as Apple's service does, because the app doesn't see what they point to.
public func _dnsRecords(_ packet: [UInt8], type wanted: UInt16) -> [_DNSRecord] {
  struct Broken: Error {}
  var at = 0
  func byte() throws -> UInt8 { guard at < packet.count else { throw Broken() }; defer { at += 1 }; return packet[at] }
  func short() throws -> UInt16 { UInt16(try byte()) << 8 | UInt16(try byte()) }
  /// A name with its lengths, ending with a zero
  func name() throws -> [UInt8] {
    var out: [UInt8] = [], back: Int?, jumps = 0
    while true {
      let count = Int(try byte())
      if count & 0xC0 == 0xC0 { let to = (count & 0x3F) << 8 | Int(try byte()); jumps += 1; if back == nil { back = at }; guard jumps < 64 else { throw Broken() }; at = to; continue }
      guard count < 64, out.count + count < 255 else { throw Broken() }
      out.append(UInt8(count)); if count == 0 { break }
      for _ in 0..<count { out.append(try byte()) }
    }
    if let back { at = back }; return out
  }
  /// With dots, and a backslash before those that belong to a part
  func text(_ name: [UInt8]) -> String {
    var out: [UInt8] = [], i = 0
    while i < name.count, name[i] > 0 { for c in name[(i + 1)...(i + Int(name[i]))] { if c == 46 || c == 92 { out.append(92) }; out.append(c) }; out.append(46); i += Int(name[i]) + 1 }
    return out.isEmpty ? "." : String(decoding: out, as: UTF8.self)
  }
  var found: [_DNSRecord] = []
  do {
    at = 4; let questions = try short(), answers = try short(); at = 12
    for _ in 0..<questions { _ = try name(); at += 4 }
    for _ in 0..<answers {
      let owner = try name(), type = try short(); _ = try short(); let life = UInt32(try short()) << 16 | UInt32(try short()), count = Int(try short()), end = at + count
      guard end <= packet.count else { throw Broken() }
      func plain(_ count: Int) throws -> [UInt8] { try (0..<count).map { _ in try byte() } }
      if type == wanted || wanted == 255 {
        let data = switch type {
        case 2, 5, 12, 39: try name()  // NS, CNAME, PTR, DNAME
        case 15: try plain(2) + name()  // MX
        case 33: try plain(6) + name()  // SRV
        case 6: try name() + name() + plain(20)  // SOA
        default: Array(packet[at..<end])
        }
        found.append(_DNSRecord(name: text(owner), type: type, life: life, data: data))
      }
      at = end
    }
  } catch {}
  return found
}
func ask(_ host: String, _ kind: Int32, _ type: Int32, _ body: @escaping @Sendable ([_DNSRecord], Int32) -> Void) {
  DispatchQueue.global().async {
    var packet = [UInt8](repeating: 0, count: 65535); let count = res_query(host, kind, type, &packet, Int32(packet.count))
    if count < 0 { return body([], lookupError().pointee == 2 ? DNSServiceErrorType(kDNSServiceErr_ServiceNotRunning) : DNSServiceErrorType(kDNSServiceErr_NoSuchRecord)) }  // 2: no answer, try again
    body(_dnsRecords(Array(packet.prefix(Int(count))), type: UInt16(type)), 0)
  }
}
