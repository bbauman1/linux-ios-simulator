// Apple's C library as Swift sees it: Glibc, the additions in Darwin.h, and the names whose shape differs on Linux.
@_exported import Darwin
@_exported import Glibc
@_exported import os_lock

// MARK: Extended attributes
public func getxattr(_ path: UnsafePointer<CChar>!, _ name: UnsafePointer<CChar>!, _ value: UnsafeMutableRawPointer!, _ size: Int, _ position: UInt32, _ options: Int32) -> Int {
  sim_getxattr(path, -1, name, value, size, position, options)
}
public func fgetxattr(_ fd: Int32, _ name: UnsafePointer<CChar>!, _ value: UnsafeMutableRawPointer!, _ size: Int, _ position: UInt32, _ options: Int32) -> Int {
  sim_getxattr(nil, fd, name, value, size, position, options)
}
@discardableResult
public func setxattr(_ path: UnsafePointer<CChar>!, _ name: UnsafePointer<CChar>!, _ value: UnsafeRawPointer!, _ size: Int, _ position: UInt32, _ options: Int32) -> Int32 {
  sim_setxattr(path, -1, name, value, size, position, options)
}
@discardableResult
public func fsetxattr(_ fd: Int32, _ name: UnsafePointer<CChar>!, _ value: UnsafeRawPointer!, _ size: Int, _ position: UInt32, _ options: Int32) -> Int32 {
  sim_setxattr(nil, fd, name, value, size, position, options)
}
@discardableResult
public func removexattr(_ path: UnsafePointer<CChar>!, _ name: UnsafePointer<CChar>!, _ options: Int32) -> Int32 {
  sim_removexattr(path, -1, name, options)
}
@discardableResult
public func fremovexattr(_ fd: Int32, _ name: UnsafePointer<CChar>!, _ options: Int32) -> Int32 {
  sim_removexattr(nil, fd, name, options)
}
public func listxattr(_ path: UnsafePointer<CChar>!, _ names: UnsafeMutablePointer<CChar>!, _ size: Int, _ options: Int32) -> Int {
  sim_listxattr(path, -1, names, size, options)
}
public func flistxattr(_ fd: Int32, _ names: UnsafeMutablePointer<CChar>!, _ size: Int, _ options: Int32) -> Int {
  sim_listxattr(nil, fd, names, size, options)
}

// MARK: Threads
/// Names the calling thread. Linux keeps the first 15 bytes.
@discardableResult
public func pthread_setname_np(_ name: UnsafePointer<CChar>) -> Int32 { sim_setthreadname(name) }
/// What `dladdr` finds out about an address. Glibc's module leaves it out.
public struct Dl_info {
  public var dli_fname: UnsafePointer<CChar>?, dli_fbase: UnsafeMutableRawPointer?, dli_sname: UnsafePointer<CChar>?, dli_saddr: UnsafeMutableRawPointer?
  public init() {}
}
public func dladdr(_ address: UnsafeRawPointer!, _ info: UnsafeMutablePointer<Dl_info>!) -> Int32 { _dladdr(address, info) }
@_silgen_name("dladdr") private func _dladdr(_ address: UnsafeRawPointer?, _ info: UnsafeMutableRawPointer?) -> Int32
@discardableResult
public func pthread_threadid_np(_ thread: pthread_t, _ identifier: UnsafeMutablePointer<UInt64>!) -> Int32 {
  pthread_threadid_np(UnsafeRawPointer(bitPattern: thread), identifier)
}

// MARK: Structures
/// The size of the names in `utsname`: 256 on Apple's systems, 65 in Linux's structure.
public var _SYS_NAMELEN: Int32 { 65 }
/// A plain number on Apple's systems, as `funopen` has it.
extension stat {
  public var st_atimespec: timespec { get { st_atim } set { st_atim = newValue } }
  public var st_mtimespec: timespec { get { st_mtim } set { st_mtim = newValue } }
  public var st_ctimespec: timespec { get { st_ctim } set { st_ctim = newValue } }
  /// Linux's stat does not tell when a file was made, so this is the earliest time it does tell.
  public var st_birthtimespec: timespec {
    [st_atim, st_mtim, st_ctim].min { ($0.tv_sec, $0.tv_nsec) < ($1.tv_sec, $1.tv_nsec) }!
  }
}
extension dirent {
  public var d_namlen: UInt16 { withUnsafeBytes(of: d_name) { UInt16($0.firstIndex(of: 0) ?? $0.count) } }
}

// MARK: Byte order
public func OSSwapInt16(_ value: UInt16) -> UInt16 { value.byteSwapped }
public func OSSwapInt32(_ value: UInt32) -> UInt32 { value.byteSwapped }
public func OSSwapInt64(_ value: UInt64) -> UInt64 { value.byteSwapped }


public var XATTR_CREATE: Int32 { 2 }
public var XATTR_REPLACE: Int32 { 4 }

// Apple's headers don't say whether these can give nothing. FoundationShadow.swift has them too, for code that also imports Foundation.
public func localtime(_ time: UnsafePointer<time_t>!) -> UnsafeMutablePointer<tm>! { Glibc.localtime(time) }
public func gmtime(_ time: UnsafePointer<time_t>!) -> UnsafeMutablePointer<tm>! { Glibc.gmtime(time) }
@discardableResult public func strftime(_ text: UnsafeMutablePointer<CChar>!, _ size: Int, _ format: UnsafePointer<CChar>!, _ time: UnsafePointer<tm>!) -> Int { Glibc.strftime(text, size, format, time) }
@discardableResult public func mktime(_ time: UnsafeMutablePointer<tm>!) -> time_t { Glibc.mktime(time) }

// MARK: Paths of open files
public var MAXPATHLEN: Int32 { 1024 }
public var F_GETPATH: Int32 { 50 }
// Linux refuses these two, which callers take as a hint that didn't work.
public var F_NOCACHE: Int32 { 48 }
public var F_FULLFSYNC: Int32 { 51 }
/// Takes a pointer to characters, so that it comes before Glibc's with a raw pointer.
@discardableResult public func fcntl(_ fd: Int32, _ command: Int32, _ value: UnsafeMutablePointer<CChar>) -> Int32 {
  guard command == F_GETPATH else { return Glibc.fcntl(fd, command, UnsafeMutableRawPointer(value)) }
  let length = readlink("/proc/self/fd/\(fd)", value, Int(MAXPATHLEN) - 1)
  guard length >= 0 else { return -1 }
  value[length] = 0; return 0
}
