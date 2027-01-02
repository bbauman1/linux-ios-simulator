// Calls about files that Apple's C library has and Linux's doesn't. compiler/overlay builds this file too.
import Glibc

// MARK: Folders. glibc keeps DIR secret, which Swift shows as OpaquePointer.
public struct DIR { var _unused: Int32 }
@_disfavoredOverload public func opendir(_ path: UnsafePointer<CChar>!) -> UnsafeMutablePointer<DIR>! { (Glibc.opendir(path) as OpaquePointer?).map { .init($0) } }
@_disfavoredOverload public func fdopendir(_ fd: Int32) -> UnsafeMutablePointer<DIR>! { (Glibc.fdopendir(fd) as OpaquePointer?).map { .init($0) } }
public func readdir(_ folder: UnsafeMutablePointer<DIR>!) -> UnsafeMutablePointer<dirent>! { Glibc.readdir(OpaquePointer(folder)) }
public func rewinddir(_ folder: UnsafeMutablePointer<DIR>!) { Glibc.rewinddir(OpaquePointer(folder)) }
public func dirfd(_ folder: UnsafeMutablePointer<DIR>!) -> Int32 { Glibc.dirfd(OpaquePointer(folder)) }
@discardableResult public func closedir(_ folder: UnsafeMutablePointer<DIR>!) -> Int32 { Glibc.closedir(OpaquePointer(folder)) }

// MARK: Copies
public typealias OSStatus = Int32  // MacTypes.h, which packages name through Darwin
public typealias copyfile_flags_t = UInt32
public typealias copyfile_state_t = OpaquePointer
public let COPYFILE_ACL: Int32 = 1, COPYFILE_STAT: Int32 = 2, COPYFILE_XATTR: Int32 = 4, COPYFILE_DATA: Int32 = 8
public let COPYFILE_SECURITY: Int32 = 3, COPYFILE_METADATA: Int32 = 7, COPYFILE_ALL: Int32 = 15
public let COPYFILE_EXCL: Int32 = 1 << 17, COPYFILE_CLONE: Int32 = 1 << 24, COPYFILE_CLONE_FORCE: Int32 = 1 << 25
public let CLONE_NOFOLLOW: Int32 = 1, CLONE_NOOWNERCOPY: Int32 = 2, CLONE_ACL: Int32 = 4
/// Copies the contents, and the permissions if asked. Not the extended attributes.
public func fcopyfile(_ from: Int32, _ to: Int32, _ state: copyfile_state_t?, _ flags: copyfile_flags_t) -> Int32 {
  var info = Glibc.stat()
  guard fstat(from, &info) == 0 else { return -1 }
  if flags & copyfile_flags_t(COPYFILE_DATA) != 0 {
    let size = 1 << 18, block = UnsafeMutableRawPointer.allocate(byteCount: size, alignment: 16)
    defer { block.deallocate() }
    while true {
      let n = Glibc.read(from, block, size)
      if n < 0 { if errno == EINTR { continue }; return -1 }
      if n == 0 { break }
      var done = 0
      while done < n {
        let m = Glibc.write(to, block + done, n - done)
        if m < 0 { if errno == EINTR { continue }; return -1 }
        done += m
      }
    }
  }
  if flags & copyfile_flags_t(COPYFILE_STAT) != 0, Glibc.fchmod(to, Glibc.mode_t(truncatingIfNeeded: info.st_mode) & 0o7777) != 0 { return -1 }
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

// MARK: Renaming
public let RENAME_SECLUDE: Int32 = 1, RENAME_SWAP: Int32 = 2, RENAME_EXCL: Int32 = 4, RENAME_NOFOLLOW_ANY: Int32 = 16
@_silgen_name("renameat2") private func _renameat2(_ a: Int32, _ from: UnsafePointer<CChar>, _ b: Int32, _ to: UnsafePointer<CChar>, _ flags: UInt32) -> Int32
/// With RENAME_EXCL it fails if there is something already, and with RENAME_SWAP the two change places.
public func renameatx_np(_ a: Int32, _ from: UnsafePointer<CChar>!, _ b: Int32, _ to: UnsafePointer<CChar>!, _ flags: UInt32) -> Int32 {
  let alone = flags & UInt32(RENAME_EXCL) != 0, swap = flags & UInt32(RENAME_SWAP) != 0
  if alone, swap { errno = EINVAL; return -1 }
  let result = _renameat2(a, from, b, to, alone ? 1 : swap ? 2 : 0)
  // Some file systems can't do it in one step.
  guard result != 0, errno == EINVAL, alone else { return result }
  if faccessat(b, to, F_OK, 0x100 /* the link itself */) == 0 { errno = EEXIST; return -1 }
  return Glibc.renameat(a, from, b, to)
}
public func renamex_np(_ from: UnsafePointer<CChar>!, _ to: UnsafePointer<CChar>!, _ flags: UInt32) -> Int32 { renameatx_np(-100 /* the current folder */, from, -100, to, flags) }

// MARK: Times and flags
/// The numbers are Linux's, because its kernel reads them.
public let UTIME_NOW: Int32 = (1 << 30) - 1, UTIME_OMIT: Int32 = (1 << 30) - 2
public let UF_SETTABLE: Int32 = 0xFFFF, UF_NODUMP: Int32 = 1, UF_IMMUTABLE: Int32 = 2, UF_APPEND: Int32 = 4, UF_OPAQUE: Int32 = 8
public let UF_COMPRESSED: Int32 = 0x20, UF_TRACKED: Int32 = 0x40, UF_DATAVAULT: Int32 = 0x80, UF_HIDDEN: Int32 = 0x8000
public let SF_ARCHIVED: Int32 = 0x10000, SF_IMMUTABLE: Int32 = 0x20000, SF_APPEND: Int32 = 0x40000, SF_RESTRICTED: Int32 = 0x80000, SF_DATALESS: Int32 = 0x40000000
extension stat {
  /// Linux keeps no such flags: no file is hidden, locked or only in iCloud.
  public var st_flags: UInt32 { 0 }
}
private func noFlags(_ flags: UInt32) -> Int32 { if flags == 0 { return 0 }; errno = EOPNOTSUPP; return -1 }
public func chflags(_ path: UnsafePointer<CChar>!, _ flags: UInt32) -> Int32 { Glibc.access(path, F_OK) == 0 ? noFlags(flags) : -1 }
public func lchflags(_ path: UnsafePointer<CChar>!, _ flags: UInt32) -> Int32 { faccessat(-100, path, F_OK, 0x100) == 0 ? noFlags(flags) : -1 }
public func fchflags(_ fd: Int32, _ flags: UInt32) -> Int32 { Glibc.fcntl(fd, F_GETFD) >= 0 ? noFlags(flags) : -1 }
