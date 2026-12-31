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
@_alwaysEmitIntoClient public var ICMP_ECHOREPLY: Int32 { 0 }
@_alwaysEmitIntoClient public var ICMP_UNREACH: Int32 { 3 }
@_alwaysEmitIntoClient public var ICMP_ECHO: Int32 { 8 }
@_alwaysEmitIntoClient public var ICMP_TIMXCEED: Int32 { 11 }

// Linux has no such setting for a socket. Turning it on makes the app ignore SIGPIPE, unless it handles that itself.
// The pointers aren't optional, so that Swift prefers these to Linux's functions.
@_alwaysEmitIntoClient public var SO_NOSIGPIPE: Int32 { 0x1022 }
@_alwaysEmitIntoClient public func setsockopt(_ socket: Int32, _ level: Int32, _ option: Int32, _ value: UnsafeRawPointer, _ size: socklen_t) -> Int32 {
  guard level == SOL_SOCKET, option == SO_NOSIGPIPE else { return Glibc.setsockopt(socket, level, option, value, size) }
  if size >= 4, value.loadUnaligned(as: Int32.self) != 0 {
    var now = sigaction()
    if sigaction(SIGPIPE, nil, &now) == 0, now.__sigaction_handler.sa_handler == nil { signal(SIGPIPE, SIG_IGN) }
  }
  return 0
}
@_alwaysEmitIntoClient public func getsockopt(_ socket: Int32, _ level: Int32, _ option: Int32, _ value: UnsafeMutableRawPointer, _ size: UnsafeMutablePointer<socklen_t>) -> Int32 {
  guard level == SOL_SOCKET, option == SO_NOSIGPIPE else { return Glibc.getsockopt(socket, level, option, value, size) }
  if size.pointee >= 4 { value.storeBytes(of: 0, as: Int32.self); size.pointee = 4 }
  return 0
}

extension timeval {
  /// Apple's microseconds are an Int32.
  @_disfavoredOverload @_alwaysEmitIntoClient public init(tv_sec: Int, tv_usec: Int32) { self.init(tv_sec: tv_sec, tv_usec: Int(tv_usec)) }
}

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
