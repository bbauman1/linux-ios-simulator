// Names that only Apple's systems have, so files that import Foundation alone can have them too. compiler/overlay builds this file into SimDarwin.
import Glibc

public typealias __darwin_suseconds_t = suseconds_t
public typealias __darwin_time_t = time_t
public typealias __darwin_size_t = Int
public typealias __darwin_ssize_t = Int
public typealias __darwin_pid_t = pid_t
public typealias __darwin_uid_t = uid_t
public typealias __darwin_gid_t = gid_t
public typealias __darwin_socklen_t = socklen_t

// Apple's names for the two kinds of a signal's handler, which share their place
public struct __sigaction_u {
  public var __sa_handler: (@convention(c) (Int32) -> Void)?
  public var __sa_sigaction: (@convention(c) (Int32, UnsafeMutablePointer<siginfo_t>?, UnsafeMutableRawPointer?) -> Void)? {
    get { unsafeBitCast(__sa_handler, to: (@convention(c) (Int32, UnsafeMutablePointer<siginfo_t>?, UnsafeMutableRawPointer?) -> Void)?.self) }
    set { __sa_handler = unsafeBitCast(newValue, to: (@convention(c) (Int32) -> Void)?.self) }
  }
  public init() {}
  public init(__sa_handler: (@convention(c) (Int32) -> Void)?) { self.__sa_handler = __sa_handler }
  public init(__sa_sigaction: (@convention(c) (Int32, UnsafeMutablePointer<siginfo_t>?, UnsafeMutableRawPointer?) -> Void)?) { self.__sa_sigaction = __sa_sigaction }
}
extension sigaction {
  public var __sigaction_u: __sigaction_u {
    get { .init(__sa_handler: __sigaction_handler.sa_handler) }
    set { __sigaction_handler.sa_handler = newValue.__sa_handler }
  }
}
/// glibc's is too large for the signed field that it is for.
public let SA_RESETHAND = Int32(bitPattern: 0x80000000)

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
