import Foundation
import Glibc

// Sockets as Apple's C library shows them: every constant is an Int32. In Glibc some are an Int or a type of their own. These are disfavored,
// so that code written for Linux, such as Int32(SOCK_STREAM.rawValue), still means Glibc's.
@_disfavoredOverload public var SOCK_STREAM: Int32 { Int32(Glibc.SOCK_STREAM.rawValue) }
@_disfavoredOverload public var SOCK_DGRAM: Int32 { Int32(Glibc.SOCK_DGRAM.rawValue) }
@_disfavoredOverload public var SOCK_RAW: Int32 { Int32(Glibc.SOCK_RAW.rawValue) }
@_disfavoredOverload public var SOCK_SEQPACKET: Int32 { Int32(Glibc.SOCK_SEQPACKET.rawValue) }
@_disfavoredOverload public var SOCK_RDM: Int32 { Int32(Glibc.SOCK_RDM.rawValue) }
@_disfavoredOverload public var SHUT_RD: Int32 { Int32(Glibc.SHUT_RD) }
@_disfavoredOverload public var SHUT_WR: Int32 { Int32(Glibc.SHUT_WR) }
@_disfavoredOverload public var SHUT_RDWR: Int32 { Int32(Glibc.SHUT_RDWR) }
@_disfavoredOverload public var IPPROTO_IP: Int32 { Int32(Glibc.IPPROTO_IP) }
@_disfavoredOverload public var IPPROTO_ICMP: Int32 { Int32(Glibc.IPPROTO_ICMP) }
@_disfavoredOverload public var IPPROTO_TCP: Int32 { Int32(Glibc.IPPROTO_TCP) }
@_disfavoredOverload public var IPPROTO_UDP: Int32 { Int32(Glibc.IPPROTO_UDP) }
@_disfavoredOverload public var IPPROTO_IPV6: Int32 { Int32(Glibc.IPPROTO_IPV6) }
@_disfavoredOverload public var IPPROTO_ICMPV6: Int32 { Int32(Glibc.IPPROTO_ICMPV6) }
@_disfavoredOverload public var IPPROTO_RAW: Int32 { Int32(Glibc.IPPROTO_RAW) }
@_disfavoredOverload public var MSG_OOB: Int32 { Int32(Glibc.MSG_OOB) }
@_disfavoredOverload public var MSG_PEEK: Int32 { Int32(Glibc.MSG_PEEK) }
@_disfavoredOverload public var MSG_DONTROUTE: Int32 { Int32(Glibc.MSG_DONTROUTE) }
@_disfavoredOverload public var MSG_WAITALL: Int32 { Int32(Glibc.MSG_WAITALL) }
@_disfavoredOverload public var MSG_DONTWAIT: Int32 { Int32(Glibc.MSG_DONTWAIT) }
@_disfavoredOverload public var MSG_TRUNC: Int32 { Int32(Glibc.MSG_TRUNC) }
@_disfavoredOverload public var MSG_CTRUNC: Int32 { Int32(Glibc.MSG_CTRUNC) }
@_disfavoredOverload public var MSG_EOR: Int32 { Int32(Glibc.MSG_EOR) }
@_disfavoredOverload public var MSG_NOSIGNAL: Int32 { Int32(Glibc.MSG_NOSIGNAL) }

/// How long a quiet connection waits before it asks whether the other side is still there. Linux calls it TCP_KEEPIDLE.
public var TCP_KEEPALIVE: Int32 { TCP_KEEPIDLE }
/// Writing to a closed connection gives an error instead of ending the app. Linux has no such option for one socket.
public var SO_NOSIGPIPE: Int32 { 0x1022 }
/// How many bytes wait to be read. Linux tells this through ioctl.
public var SO_NREAD: Int32 { 0x1020 }

/// `setsockopt` with Apple's options too. FoundationShadow.swift puts it in the place of Glibc's.
public func simulatorSetSocketOption(_ socket: Int32, _ level: Int32, _ name: Int32, _ value: UnsafeRawPointer!, _ size: socklen_t) -> Int32 {
  guard level == SOL_SOCKET, name == SO_NOSIGPIPE else { return Glibc.setsockopt(socket, level, name, value, size) }
  if value != nil, size >= 4, value.loadUnaligned(as: Int32.self) != 0 { _ = quietPipes }
  return 0
}
/// The signal is off for the whole app, unless the app handles it by itself.
private let quietPipes: Void = {
  var now = sigaction(); sigaction(SIGPIPE, nil, &now)
  if now.__sigaction_handler.sa_handler == nil { signal(SIGPIPE, SIG_IGN) }
}()
public func simulatorGetSocketOption(_ socket: Int32, _ level: Int32, _ name: Int32, _ value: UnsafeMutableRawPointer!, _ size: UnsafeMutablePointer<socklen_t>!) -> Int32 {
  guard level == SOL_SOCKET, name == SO_NREAD || name == SO_NOSIGPIPE else { return Glibc.getsockopt(socket, level, name, value, size) }
  guard let value, let size, size.pointee >= 4 else { errno = EINVAL; return -1 }
  var answer: Int32 = 0
  if name == SO_NREAD { guard ioctl(socket, UInt(FIONREAD), &answer) == 0 else { return -1 } } else {
    var now = sigaction(); sigaction(SIGPIPE, nil, &now); answer = now.__sigaction_handler.sa_handler == nil ? 0 : 1
  }
  value.storeBytes(of: answer, as: Int32.self); size.pointee = 4; return 0
}
