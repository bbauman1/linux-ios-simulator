// Linux declares these as an enumeration and as Int, and Apple's functions take them as they are. Only files that import Darwin itself get these: others
// may be written for Linux too.
@_alwaysEmitIntoClient public var SOCK_STREAM: Int32 { 1 }
@_alwaysEmitIntoClient public var SOCK_DGRAM: Int32 { 2 }
@_alwaysEmitIntoClient public var SOCK_RAW: Int32 { 3 }
@_alwaysEmitIntoClient public var IPPROTO_IP: Int32 { 0 }
@_alwaysEmitIntoClient public var IPPROTO_ICMP: Int32 { 1 }
@_alwaysEmitIntoClient public var IPPROTO_TCP: Int32 { 6 }
@_alwaysEmitIntoClient public var IPPROTO_UDP: Int32 { 17 }
@_alwaysEmitIntoClient public var IPPROTO_IPV6: Int32 { 41 }
@_alwaysEmitIntoClient public var IPPROTO_ICMPV6: Int32 { 58 }
@_alwaysEmitIntoClient public var IPPROTO_RAW: Int32 { 255 }
/// The kernel's own sockets, which tunnels use. There are none here.
@_alwaysEmitIntoClient public var AF_SYSTEM: Int32 { 32 }
@_alwaysEmitIntoClient public var PF_SYSTEM: Int32 { 32 }
@_alwaysEmitIntoClient public var ICMP_ECHOREPLY: Int32 { 0 }
@_alwaysEmitIntoClient public var ICMP_UNREACH: Int32 { 3 }
@_alwaysEmitIntoClient public var ICMP_ECHO: Int32 { 8 }
@_alwaysEmitIntoClient public var ICMP_TIMXCEED: Int32 { 11 }

/// See darwin.c for what it does. Foundation has the name too, for files that import only that.
@_disfavoredOverload @_alwaysEmitIntoClient public var SO_NOSIGPIPE: Int32 { 0x1022 }

// What FD_SET, FD_CLR and FD_ISSET are in Apple's headers
@_alwaysEmitIntoClient public func __darwin_fd_set(_ file: Int32, _ set: UnsafeMutablePointer<fd_set>) {
  guard file >= 0, file < 1024 else { return }
  UnsafeMutableRawPointer(set).assumingMemoryBound(to: UInt.self)[Int(file) / 64] |= 1 << UInt(file % 64)
}
@_alwaysEmitIntoClient public func __darwin_fd_clr(_ file: Int32, _ set: UnsafeMutablePointer<fd_set>) {
  guard file >= 0, file < 1024 else { return }
  UnsafeMutableRawPointer(set).assumingMemoryBound(to: UInt.self)[Int(file) / 64] &= ~(1 << UInt(file % 64))
}
@_alwaysEmitIntoClient public func __darwin_fd_isset(_ file: Int32, _ set: UnsafePointer<fd_set>) -> Int32 {
  guard file >= 0, file < 1024 else { return 0 }
  return UnsafeRawPointer(set).assumingMemoryBound(to: UInt.self)[Int(file) / 64] >> UInt(file % 64) & 1 == 1 ? 1 : 0
}
