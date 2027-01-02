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
  public var dli_fname: UnsafePointer<CChar>!, dli_fbase: UnsafeMutableRawPointer!, dli_sname: UnsafePointer<CChar>!, dli_saddr: UnsafeMutableRawPointer!
  public init() {}
}
public func dladdr(_ address: UnsafeRawPointer!, _ info: UnsafeMutablePointer<Dl_info>!) -> Int32 { _dladdr(address, info) }
@_silgen_name("dladdr") private func _dladdr(_ address: UnsafeRawPointer?, _ info: UnsafeMutableRawPointer?) -> Int32
@discardableResult
public func pthread_threadid_np(_ thread: pthread_t, _ identifier: UnsafeMutablePointer<UInt64>!) -> Int32 {
  pthread_threadid_np(UnsafeRawPointer(bitPattern: thread), identifier)
}

@_silgen_name("pthread_getattr_np") private func _getattr(_ thread: pthread_t, _ attributes: UnsafeMutableRawPointer) -> Int32
private func _stack(_ thread: pthread_t) -> (top: UnsafeMutableRawPointer?, size: Int) {
  var attributes = pthread_attr_t(), low: UnsafeMutableRawPointer?, size = 0
  guard _getattr(thread, &attributes) == 0 else { return (nil, 0) }
  defer { pthread_attr_destroy(&attributes) }
  pthread_attr_getstack(&attributes, &low, &size)
  return (low.map { $0 + size }, size)
}
/// Where a thread's stack begins, at its highest address
public func pthread_get_stackaddr_np(_ thread: pthread_t) -> UnsafeMutableRawPointer { _stack(thread).top! }
public func pthread_get_stacksize_np(_ thread: pthread_t) -> Int { _stack(thread).size }

// MARK: Sine and cosine together
public struct __double2 { public var __sinval = 0.0, __cosval = 0.0; public init() {} }
public struct __float2 { public var __sinval: Float = 0, __cosval: Float = 0; public init() {} }
public func __sincos_stret(_ x: Double) -> __double2 { var r = __double2(); (r.__sinval, r.__cosval) = (sin(x), cos(x)); return r }
public func __sincosf_stret(_ x: Float) -> __float2 { var r = __float2(); (r.__sinval, r.__cosval) = (sinf(x), cosf(x)); return r }

// MARK: File systems
public let MNT_RDONLY: Int32 = 1, MNT_SYNCHRONOUS: Int32 = 2, MNT_NOEXEC: Int32 = 4, MNT_NOSUID: Int32 = 8, MNT_LOCAL: Int32 = 0x1000, MNT_SNAPSHOT: Int32 = 0x4000_0000
/// Apple's types, without the folder where the file system is mounted and its device. In Swift a function can't share its name with
/// a structure, so a call makes one that holds the result: `statfs(path, &s) == 0` compares it.
public struct statfs: Equatable, ExpressibleByIntegerLiteral {
  public var f_bsize: UInt32 = 0, f_iosize: Int32 = 0, f_blocks: UInt64 = 0, f_bfree: UInt64 = 0, f_bavail: UInt64 = 0, f_files: UInt64 = 0, f_ffree: UInt64 = 0
  public var f_owner: uid_t = 0, f_type: UInt32 = 0, f_flags: UInt32 = 0, f_fssubtype: UInt32 = 0
  private var result: Int32 = 0
  public init() {}
  public init(integerLiteral value: Int32) { result = value }
  @discardableResult public init(_ path: UnsafePointer<CChar>!, _ to: UnsafeMutablePointer<statfs>!) {
    var s = statvfs()
    result = statvfs(path, &s)
    guard result == 0 else { return }
    var r = statfs()
    (r.f_bsize, r.f_iosize, r.f_blocks, r.f_bfree, r.f_bavail) = (UInt32(s.f_frsize), Int32(s.f_bsize), UInt64(s.f_blocks), UInt64(s.f_bfree), UInt64(s.f_bavail))
    (r.f_files, r.f_ffree) = (UInt64(s.f_files), UInt64(s.f_ffree))
    // Linux has the same number for a disk that can only be read, and others for the rest.
    r.f_flags = UInt32(MNT_LOCAL) | UInt32(s.f_flag & 1) | (s.f_flag & 2 != 0 ? UInt32(MNT_NOSUID) : 0) | (s.f_flag & 8 != 0 ? UInt32(MNT_NOEXEC) : 0)
    to.pointee = r
  }
  public static func == (a: statfs, b: statfs) -> Bool { a.result == b.result }
}

// MARK: Structures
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
extension addrinfo {
  /// Apple's has the name before the address.
  public init(ai_flags: Int32, ai_family: Int32, ai_socktype: Int32, ai_protocol: Int32, ai_addrlen: socklen_t, ai_canonname: UnsafeMutablePointer<CChar>!, ai_addr: UnsafeMutablePointer<sockaddr>!,
              ai_next: UnsafeMutablePointer<addrinfo>!) {
    self.init(ai_flags: ai_flags, ai_family: ai_family, ai_socktype: ai_socktype, ai_protocol: ai_protocol, ai_addrlen: ai_addrlen, ai_addr: ai_addr, ai_canonname: ai_canonname, ai_next: ai_next)
  }
}
extension dirent {
  public var d_namlen: UInt16 { withUnsafeBytes(of: d_name) { UInt16($0.firstIndex(of: 0) ?? $0.count) } }
}

// MARK: Byte order
public func OSSwapInt16(_ value: UInt16) -> UInt16 { value.byteSwapped }
public func OSSwapInt32(_ value: UInt32) -> UInt32 { value.byteSwapped }
public func OSSwapInt64(_ value: UInt64) -> UInt64 { value.byteSwapped }


/// The room for each of the names in `utsname`. 256 on Apple's systems; here it is what Linux has, because apps read that many bytes.
public var _SYS_NAMELEN: Int32 { 65 }
public var XATTR_CREATE: Int32 { 2 }
public var XATTR_REPLACE: Int32 { 4 }

// Apple's headers don't say whether these can give nothing. FoundationShadow.swift has them too, for code that also imports Foundation.
public func localtime(_ time: UnsafePointer<time_t>!) -> UnsafeMutablePointer<tm>! { Glibc.localtime(time) }
public func gmtime(_ time: UnsafePointer<time_t>!) -> UnsafeMutablePointer<tm>! { Glibc.gmtime(time) }
@discardableResult public func strftime(_ text: UnsafeMutablePointer<CChar>!, _ size: Int, _ format: UnsafePointer<CChar>!, _ time: UnsafePointer<tm>!) -> Int { Glibc.strftime(text, size, format, time) }
@discardableResult public func mktime(_ time: UnsafeMutablePointer<tm>!) -> time_t { Glibc.mktime(time) }

/// The header of an IP packet, with the names that BSD gives its fields
public struct ip {
  private var first: UInt8 = 0
  public var ip_tos: UInt8 = 0, ip_len: UInt16 = 0, ip_id: UInt16 = 0, ip_off: UInt16 = 0, ip_ttl: UInt8 = 0, ip_p: UInt8 = 0, ip_sum: UInt16 = 0
  public var ip_src = in_addr(), ip_dst = in_addr()
  public var ip_hl: UInt32 { get { UInt32(first & 15) } set { first = first & 0xf0 | UInt8(newValue & 15) } }
  public var ip_v: UInt32 { get { UInt32(first >> 4) } set { first = first & 15 | UInt8(newValue & 15) << 4 } }
  public init() {}
}

/// Apple's microseconds are an Int32. A function, because the compiler sometimes misses an initializer added to a type of C.
@_disfavoredOverload @_alwaysEmitIntoClient public func timeval(tv_sec: Int, tv_usec: Int32) -> Glibc.timeval {
  var t = Glibc.timeval()
  t.tv_sec = tv_sec; t.tv_usec = Int(tv_usec)
  return t
}
