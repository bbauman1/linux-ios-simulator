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
public typealias ino64_t = UInt64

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

@_disfavoredOverload @discardableResult public func fseeko(_ file: UnsafeMutablePointer<FILE>!, _ offset: off_t, _ from: Int32) -> Int32 { Glibc.fseeko(file, Int(offset), from) }
@_disfavoredOverload public func ftello(_ file: UnsafeMutablePointer<FILE>!) -> off_t { off_t(Glibc.ftello(file)) }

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
public func fcntl(_ fd: Int32, _ command: Int32, _ value: UnsafeMutableRawPointer) -> Int32 {
  guard command == F_GETPATH else { return Glibc.fcntl(fd, command, value) }
  let path = value.assumingMemoryBound(to: CChar.self), n = readlink("/proc/self/fd/\(fd)", path, Int(PATH_MAX) - 1)
  guard n >= 0 else { return -1 }
  path[n] = 0
  return 0
}

// MARK: Folders. glibc keeps DIR secret, which Swift shows as OpaquePointer.
public struct DIR { var _unused: Int32 }
@_disfavoredOverload public func opendir(_ path: UnsafePointer<CChar>!) -> UnsafeMutablePointer<DIR>! { (Glibc.opendir(path) as OpaquePointer?).map { .init($0) } }
@_disfavoredOverload public func fdopendir(_ fd: Int32) -> UnsafeMutablePointer<DIR>! { (Glibc.fdopendir(fd) as OpaquePointer?).map { .init($0) } }
public func readdir(_ folder: UnsafeMutablePointer<DIR>!) -> UnsafeMutablePointer<dirent>! { Glibc.readdir(OpaquePointer(folder)) }
public func rewinddir(_ folder: UnsafeMutablePointer<DIR>!) { Glibc.rewinddir(OpaquePointer(folder)) }
public func dirfd(_ folder: UnsafeMutablePointer<DIR>!) -> Int32 { Glibc.dirfd(OpaquePointer(folder)) }
@discardableResult public func closedir(_ folder: UnsafeMutablePointer<DIR>!) -> Int32 { Glibc.closedir(OpaquePointer(folder)) }

// MARK: Copies
public typealias copyfile_flags_t = UInt32
public typealias copyfile_state_t = OpaquePointer
public let COPYFILE_ACL: Int32 = 1, COPYFILE_STAT: Int32 = 2, COPYFILE_XATTR: Int32 = 4, COPYFILE_DATA: Int32 = 8
public let COPYFILE_SECURITY: Int32 = 3, COPYFILE_METADATA: Int32 = 7, COPYFILE_ALL: Int32 = 15
public let COPYFILE_EXCL: Int32 = 1 << 17, COPYFILE_CLONE: Int32 = 1 << 24, COPYFILE_CLONE_FORCE: Int32 = 1 << 25
public let CLONE_NOFOLLOW: Int32 = 1
/// Copies the contents, and the permissions if asked. Not the extended attributes.
public func fcopyfile(_ from: Int32, _ to: Int32, _ state: copyfile_state_t?, _ flags: copyfile_flags_t) -> Int32 {
  var info = Glibc.stat()
  guard fstat(from, &info) == 0 else { return -1 }
  if flags & copyfile_flags_t(COPYFILE_DATA) != 0 {
    var offset: Int = Glibc.lseek(from, 0, SEEK_CUR)
    while true {
      let n = sendfile(to, from, &offset, 1 << 30)
      if n < 0 { if errno == EINTR { continue }; return -1 }
      if n == 0 { break }
    }
  }
  if flags & copyfile_flags_t(COPYFILE_STAT) != 0, Glibc.fchmod(to, info._mode & 0o7777) != 0 { return -1 }
  return 0
}
public func copyfile(_ from: UnsafePointer<CChar>!, _ to: UnsafePointer<CChar>!, _ state: copyfile_state_t?, _ flags: copyfile_flags_t) -> Int32 {
  let a = Glibc.open(from, O_RDONLY | O_CLOEXEC)
  guard a >= 0 else { return -1 }
  defer { close(a) }
  let alone = flags & copyfile_flags_t(COPYFILE_EXCL | COPYFILE_CLONE | COPYFILE_CLONE_FORCE) != 0
  let b = Glibc.open(to, O_WRONLY | O_CREAT | O_CLOEXEC | (alone ? O_EXCL : O_TRUNC), 0o600)
  guard b >= 0 else { return -1 }
  defer { close(b) }
  return fcopyfile(a, b, state, flags & copyfile_flags_t(COPYFILE_CLONE | COPYFILE_CLONE_FORCE) != 0 ? copyfile_flags_t(COPYFILE_ALL) : flags)
}
/// A clone is a full copy here, and only of a file.
public func clonefile(_ from: UnsafePointer<CChar>!, _ to: UnsafePointer<CChar>!, _ flags: UInt32) -> Int32 { copyfile(from, to, nil, copyfile_flags_t(COPYFILE_CLONE)) }
public func fclonefileat(_ from: Int32, _ folder: Int32, _ to: UnsafePointer<CChar>!, _ flags: UInt32) -> Int32 {
  let fd = Glibc.openat(folder, to, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, 0o600)
  guard fd >= 0 else { return -1 }
  defer { close(fd) }
  return fcopyfile(from, fd, nil, copyfile_flags_t(COPYFILE_ALL))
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
