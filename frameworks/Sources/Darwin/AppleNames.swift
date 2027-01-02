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
