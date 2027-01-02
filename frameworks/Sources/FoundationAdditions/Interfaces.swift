import Foundation
import Glibc

// A phone's Wi-Fi is the interface en0, its cellular network pdp_ip0. Apps that show their own address look for these names,
// so the machine's first connected interface goes by one of them. FoundationShadow.swift gives these to apps in place of Linux's.

private func connects(_ name: UnsafePointer<CChar>, _ flags: UInt32) -> Bool {
  let up = UInt32(IFF_UP) | UInt32(IFF_RUNNING)
  return flags & up == up && flags & UInt32(IFF_LOOPBACK) == 0 && ["e", "w"].contains(String(cString: name).prefix(1))
}
private var network: String? { ProcessInfo.processInfo.environment["SIM_NETWORK"] }

public func _getifaddrs(_ result: UnsafeMutablePointer<UnsafeMutablePointer<ifaddrs>?>!) -> Int32 {
  let code = Glibc.getifaddrs(result)
  guard code == 0, let first = result.pointee else { return code }
  // The first one with an address: a machine can have others that lead nowhere.
  let all = sequence(first: first, next: { $0.pointee.ifa_next })
  let real = all.first { connects($0.pointee.ifa_name, $0.pointee.ifa_flags) && $0.pointee.ifa_addr.map { Int32($0.pointee.sa_family) == AF_INET } ?? false }.map { String(cString: $0.pointee.ifa_name) }
  var last: UnsafeMutablePointer<ifaddrs>?
  for entry in Array(all) {
    let name = String(cString: entry.pointee.ifa_name)
    if name == real, name.utf8.count >= 3 {
      // All names are in the one piece of memory that freeifaddrs gives back, so a longer one can't go there.
      if network == "cellular" { entry.pointee.ifa_name = UnsafeMutablePointer(mutating: cellular) } else { strcpy(entry.pointee.ifa_name, "en0") }
    }
    if network == "none", entry != first, entry.pointee.ifa_flags & UInt32(IFF_LOOPBACK) == 0 { last?.pointee.ifa_next = entry.pointee.ifa_next } else { last = entry }
  }
  return code
}
nonisolated(unsafe) private let cellular: UnsafePointer<CChar> = UnsafePointer(strdup("pdp_ip0")!)

/// The number of an interface by its name here
public func _if_nametoindex(_ name: UnsafePointer<CChar>!) -> UInt32 {
  let index = Glibc.if_nametoindex(name)
  if index != 0 || name == nil { return index }
  var list: UnsafeMutablePointer<ifaddrs>?, real: UnsafeMutablePointer<ifaddrs>?
  guard _getifaddrs(&list) == 0, Glibc.getifaddrs(&real) == 0 else { return 0 }
  defer { freeifaddrs(list); freeifaddrs(real) }
  // Both lists are in the same order.
  for (ours, its) in zip(sequence(first: list!, next: { $0.pointee.ifa_next }), sequence(first: real!, next: { $0.pointee.ifa_next })) where strcmp(ours.pointee.ifa_name, name) == 0 { return Glibc.if_nametoindex(its.pointee.ifa_name) }
  return 0
}
