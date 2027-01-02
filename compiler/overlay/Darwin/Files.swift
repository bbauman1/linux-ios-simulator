// The parts of Apple's C library that have another shape or don't exist on Linux: file descriptors, copies, folders and C types.
// Where glibc has a function with other types, both are there, and glibc's is chosen if nothing says which one is meant.
import Glibc
import SimDarwin

public typealias off_t = Int64
/// The C library's numbers are a `long`, which Swift keeps apart from Int64. These read and write the same 8 bytes.
extension flock {
  public var l_start: Int64 {
    get { withUnsafeBytes(of: self) { $0.load(fromByteOffset: 8, as: Int64.self) } }
    set { withUnsafeMutableBytes(of: &self) { $0.storeBytes(of: newValue, toByteOffset: 8, as: Int64.self) } }
  }
  public var l_len: Int64 {
    get { withUnsafeBytes(of: self) { $0.load(fromByteOffset: 16, as: Int64.self) } }
    set { withUnsafeMutableBytes(of: &self) { $0.storeBytes(of: newValue, toByteOffset: 16, as: Int64.self) } }
  }
}
public typealias mode_t = UInt16
public let S_IFMT: mode_t = 0o170000, S_IFIFO: mode_t = 0o10000, S_IFCHR: mode_t = 0o20000, S_IFDIR: mode_t = 0o40000, S_IFBLK: mode_t = 0o60000, S_IFREG: mode_t = 0o100000
public let S_IFLNK: mode_t = 0o120000, S_IFSOCK: mode_t = 0o140000, S_ISUID: mode_t = 0o4000, S_ISGID: mode_t = 0o2000, S_ISVTX: mode_t = 0o1000, S_IRWXU: mode_t = 0o700
public let S_IRUSR: mode_t = 0o400, S_IWUSR: mode_t = 0o200, S_IXUSR: mode_t = 0o100, S_IRWXG: mode_t = 0o70, S_IRGRP: mode_t = 0o40, S_IWGRP: mode_t = 0o20
public let S_IXGRP: mode_t = 0o10, S_IRWXO: mode_t = 0o7, S_IROTH: mode_t = 0o4, S_IWOTH: mode_t = 0o2, S_IXOTH: mode_t = 0o1
public typealias dev_t = Int32
public typealias ino_t = UInt64
public typealias ino64_t = UInt64
public typealias __darwin_ino64_t = UInt64

extension stat {
  private func field<T>(_ read: (UnsafeRawPointer) -> T) -> T { withUnsafeBytes(of: self) { read($0.baseAddress!) } }
  public var _mode: UInt32 { field(sim_st_mode) }
  @_disfavoredOverload public var st_size: Int64 { get { field(sim_st_size) } set { sim_set_st_size(&self, newValue) } }
  @_disfavoredOverload public var st_blocks: Int64 { field(sim_st_blocks) }
  @_disfavoredOverload public var st_dev: Int32 { Int32(truncatingIfNeeded: field(sim_st_dev)) }
  @_disfavoredOverload public var st_ino: UInt64 { field(sim_st_ino) }
  @_disfavoredOverload public var st_mode: UInt16 { get { UInt16(truncatingIfNeeded: _mode) } set { sim_set_st_mode(&self, UInt32(newValue)) } }
}

// Swift 6 allows these with Apple's headers, although they are variables there too.
private nonisolated(unsafe) let input = Glibc.stdin!, output = Glibc.stdout!, errors = Glibc.stderr!
public var stdin: UnsafeMutablePointer<FILE> { input }
public var stdout: UnsafeMutablePointer<FILE> { output }
public var stderr: UnsafeMutablePointer<FILE> { errors }

/// No library here has Apple's header. MachO has this function with the header's type.
@_disfavoredOverload public func _dyld_get_image_header(_ index: UInt32) -> UnsafeRawPointer? { nil }

// MARK: Offsets
@_disfavoredOverload @discardableResult public func lseek(_ fd: Int32, _ offset: Int64, _ from: Int32) -> Int64 { Int64(Glibc.lseek(fd, Int(offset), from)) }
@_disfavoredOverload @discardableResult public func fseeko(_ file: UnsafeMutablePointer<FILE>!, _ offset: Int64, _ from: Int32) -> Int32 { Glibc.fseeko(file, Int(offset), from) }
@_disfavoredOverload public func ftello(_ file: UnsafeMutablePointer<FILE>!) -> Int64 { Int64(Glibc.ftello(file)) }
@_disfavoredOverload @discardableResult public func ftruncate(_ fd: Int32, _ size: Int64) -> Int32 { Glibc.ftruncate(fd, Int(size)) }
@_disfavoredOverload @discardableResult public func truncate(_ path: UnsafePointer<CChar>!, _ size: Int64) -> Int32 { Glibc.truncate(path, Int(size)) }
@_disfavoredOverload @discardableResult public func pread(_ fd: Int32, _ data: UnsafeMutableRawPointer!, _ count: Int, _ offset: Int64) -> Int { Glibc.pread(fd, data, count, Int(offset)) }
@_disfavoredOverload @discardableResult public func pwrite(_ fd: Int32, _ data: UnsafeRawPointer!, _ count: Int, _ offset: Int64) -> Int { Glibc.pwrite(fd, data, count, Int(offset)) }
@_disfavoredOverload public func mmap(_ address: UnsafeMutableRawPointer!, _ length: Int, _ protection: Int32, _ flags: Int32, _ fd: Int32, _ offset: Int64) -> UnsafeMutableRawPointer! {
  Glibc.mmap(address, length, protection, flags, fd, Int(offset))
}
@_disfavoredOverload public func open(_ path: UnsafePointer<CChar>, _ flags: Int32, _ mode: UInt16) -> Int32 { Glibc.open(path, flags, Glibc.mode_t(mode)) }
@_disfavoredOverload @discardableResult public func mkdir(_ path: UnsafePointer<CChar>!, _ mode: UInt16) -> Int32 { Glibc.mkdir(path, Glibc.mode_t(mode)) }
@_disfavoredOverload @discardableResult public func lchmod(_ path: UnsafePointer<CChar>!, _ mode: UInt16) -> Int32 { Glibc.lchmod(path, Glibc.mode_t(mode)) }
@_disfavoredOverload @discardableResult public func chmod(_ path: UnsafePointer<CChar>!, _ mode: UInt16) -> Int32 { Glibc.chmod(path, Glibc.mode_t(mode)) }

@_disfavoredOverload @discardableResult public func fchmod(_ fd: Int32, _ mode: UInt16) -> Int32 { Glibc.fchmod(fd, Glibc.mode_t(mode)) }
@_disfavoredOverload @discardableResult public func umask(_ mode: UInt16) -> UInt16 { UInt16(Glibc.umask(Glibc.mode_t(mode))) }

// MARK: Memory. Apple's take nil, and do nothing if the count is 0 too.
@_disfavoredOverload @discardableResult public func memcpy(_ to: UnsafeMutableRawPointer!, _ from: UnsafeRawPointer!, _ count: Int) -> UnsafeMutableRawPointer! {
  if count > 0 { to.copyMemory(from: from, byteCount: count) }
  return to
}
@_disfavoredOverload @discardableResult public func memmove(_ to: UnsafeMutableRawPointer!, _ from: UnsafeRawPointer!, _ count: Int) -> UnsafeMutableRawPointer! {
  if count > 0 { to.copyMemory(from: from, byteCount: count) }
  return to
}
@_disfavoredOverload @discardableResult public func memset(_ to: UnsafeMutableRawPointer!, _ value: Int32, _ count: Int) -> UnsafeMutableRawPointer! {
  if count > 0 { to.initializeMemory(as: UInt8.self, repeating: UInt8(truncatingIfNeeded: value), count: count) }
  return to
}
@_disfavoredOverload public func memcmp(_ a: UnsafeRawPointer!, _ b: UnsafeRawPointer!, _ count: Int) -> Int32 { count > 0 ? Glibc.memcmp(a!, b!, count) : 0 }

// MARK: fcntl
public let F_GETPATH: Int32 = 50, F_FULLFSYNC: Int32 = 51, F_BARRIERFSYNC: Int32 = 85, F_NOCACHE: Int32 = 48, F_RDAHEAD: Int32 = 45, F_SETNOSIGPIPE: Int32 = 73
public let O_EXLOCK: Int32 = 0, O_SHLOCK: Int32 = 0 // Linux can't lock while opening.
public func fcntl(_ fd: Int32, _ command: Int32) -> Int32 {
  switch command {
  case F_FULLFSYNC, F_BARRIERFSYNC: fsync(fd)
  case F_NOCACHE, F_RDAHEAD, F_SETNOSIGPIPE, F_GETPATH: 0
  default: Glibc.fcntl(fd, command)
  }
}
public func fcntl(_ fd: Int32, _ command: Int32, _ value: Int32) -> Int32 {
  switch command {
  case F_FULLFSYNC, F_BARRIERFSYNC, F_NOCACHE, F_RDAHEAD, F_SETNOSIGPIPE: fcntl(fd, command)
  default: Glibc.fcntl(fd, command, value)
  }
}
@_silgen_name("fallocate") private func _fallocate(_ fd: Int32, _ mode: Int32, _ offset: Int, _ length: Int) -> Int32  // not in the Glibc module
/// A part of a file that gives its space on the disk back and reads as zeros from then on
public struct fpunchhole_t: Sendable {
  public var fp_flags: UInt32, reserved: UInt32, fp_offset: off_t, fp_length: off_t
  public init(fp_flags: UInt32 = 0, reserved: UInt32 = 0, fp_offset: off_t = 0, fp_length: off_t = 0) { self.fp_flags = fp_flags; self.reserved = reserved; self.fp_offset = fp_offset; self.fp_length = fp_length }
}
public let F_PUNCHHOLE: Int32 = 99
/// Opens a link itself. Linux can only refuse to follow it.
public let O_SYMLINK: Int32 = O_NOFOLLOW
public func fcntl(_ fd: Int32, _ command: Int32, _ value: UnsafeMutableRawPointer) -> Int32 {
  if command == F_PUNCHHOLE {
    let hole = value.assumingMemoryBound(to: fpunchhole_t.self).pointee
    return _fallocate(fd, 3 /* FALLOC_FL_KEEP_SIZE | FALLOC_FL_PUNCH_HOLE */, Int(hole.fp_offset), Int(hole.fp_length))
  }
  guard command == F_GETPATH else { return Glibc.fcntl(fd, command, value) }
  let path = value.assumingMemoryBound(to: CChar.self), n = readlink("/proc/self/fd/\(fd)", path, 1023)  // a buffer has Apple's MAXPATHLEN
  guard n >= 0 else { return -1 }
  path[n] = 0
  return 0
}

// MARK: Priorities of reading and writing, which Linux decides itself
public let IOPOL_TYPE_DISK: Int32 = 0, IOPOL_SCOPE_PROCESS: Int32 = 0, IOPOL_SCOPE_THREAD: Int32 = 1
public let IOPOL_DEFAULT: Int32 = 0, IOPOL_IMPORTANT: Int32 = 1, IOPOL_PASSIVE: Int32 = 2, IOPOL_THROTTLE: Int32 = 3, IOPOL_UTILITY: Int32 = 4, IOPOL_STANDARD: Int32 = 5
@discardableResult public func setiopolicy_np(_ type: Int32, _ scope: Int32, _ policy: Int32) -> Int32 { 0 }
public func getiopolicy_np(_ type: Int32, _ scope: Int32) -> Int32 { IOPOL_DEFAULT }

extension extern_proc { public var p_starttime: timeval { get { p_un.__p_starttime } set { p_un.__p_starttime = newValue } } }

// MARK: Limits
// The numbers are Linux's, because its kernel reads them. Apple's constants are plain numbers, Glibc's a type of their own.
public let RLIMIT_CPU: Int32 = 0, RLIMIT_FSIZE: Int32 = 1, RLIMIT_DATA: Int32 = 2, RLIMIT_STACK: Int32 = 3, RLIMIT_CORE: Int32 = 4
public let RLIMIT_RSS: Int32 = 5, RLIMIT_NPROC: Int32 = 6, RLIMIT_NOFILE: Int32 = 7, RLIMIT_MEMLOCK: Int32 = 8, RLIMIT_AS: Int32 = 9

// MARK: Files that may not have opened
// Apple's headers don't say whether a FILE may be nil, so what fopen returned goes straight into these. Like there, nil stops the program.
public typealias _File = UnsafeMutablePointer<FILE>
@_disfavoredOverload @discardableResult public func fwrite(_ from: UnsafeRawPointer!, _ size: Int, _ count: Int, _ file: _File!) -> Int { Glibc.fwrite(from!, size, count, file!) }
@_disfavoredOverload @discardableResult public func fread(_ to: UnsafeMutableRawPointer!, _ size: Int, _ count: Int, _ file: _File!) -> Int { Glibc.fread(to!, size, count, file!) }
@_disfavoredOverload @discardableResult public func fclose(_ file: _File!) -> Int32 { Glibc.fclose(file!) }
@_disfavoredOverload @discardableResult public func fflush(_ file: _File?) -> Int32 { Glibc.fflush(file) }
@_disfavoredOverload @discardableResult public func fseek(_ file: _File!, _ offset: Int, _ whence: Int32) -> Int32 { Glibc.fseek(file!, offset, whence) }
@_disfavoredOverload public func ftell(_ file: _File!) -> Int { Glibc.ftell(file!) }
@_disfavoredOverload public func feof(_ file: _File!) -> Int32 { Glibc.feof(file!) }
@_disfavoredOverload @discardableResult public func fputs(_ text: UnsafePointer<CChar>!, _ file: _File!) -> Int32 { Glibc.fputs(text!, file!) }
@_disfavoredOverload @discardableResult public func fgets(_ to: UnsafeMutablePointer<CChar>!, _ size: Int32, _ file: _File!) -> UnsafeMutablePointer<CChar>? { Glibc.fgets(to!, size, file!) }
/// A plain number on Apple's systems, as `funopen` has it. Glibc's is a structure.
public typealias fpos_t = Int64
/// Opens a file only to watch it. Linux has no such mode, so it opens for reading.
public let O_EVTONLY: Int32 = O_RDONLY
/// RUSAGE_SELF has a type of its own on Linux.
@discardableResult public func getrusage(_ who: __rusage_who, _ usage: UnsafeMutablePointer<rusage>!) -> Int32 { Glibc.getrusage(Int32(bitPattern: UInt32(truncatingIfNeeded: who.rawValue)), usage) }

// The names of these values are numbers of 32 bits on Apple's systems, and Int here.
@_alwaysEmitIntoClient public func sysconf(_ name: Int) -> Int { sysconf(Int32(truncatingIfNeeded: name)) }
@_alwaysEmitIntoClient public func pathconf(_ path: UnsafePointer<CChar>!, _ name: Int) -> Int { pathconf(path, Int32(truncatingIfNeeded: name)) }
@_alwaysEmitIntoClient public func fpathconf(_ file: Int32, _ name: Int) -> Int { fpathconf(file, Int32(truncatingIfNeeded: name)) }
