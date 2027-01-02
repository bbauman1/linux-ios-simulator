// Apple's commands for fcntl. Swift can't choose between two functions with the same types, so Glibc's stays the one that is called, and
// what Linux has no command for is F_GETOWN, which changes nothing and answers 0. Files survive an app that crashes without F_FULLFSYNC too.
// compiler/overlay has a function of its own.
import Glibc

public let F_FULLFSYNC: Int32 = F_GETOWN, F_BARRIERFSYNC: Int32 = F_GETOWN, F_NOCACHE: Int32 = F_GETOWN, F_RDAHEAD: Int32 = F_GETOWN, F_SETNOSIGPIPE: Int32 = F_GETOWN
public let MAXPATHLEN: Int32 = 1024
public let O_EXLOCK: Int32 = 0, O_SHLOCK: Int32 = 0  // Linux can't lock while opening.
/// A type of its own, so that Swift finds the function that goes with it.
public struct _GetPath: Sendable {}
public let F_GETPATH = _GetPath()
@discardableResult public func fcntl(_ fd: Int32, _ command: _GetPath, _ value: UnsafeMutableRawPointer) -> Int32 {
  let path = value.assumingMemoryBound(to: CChar.self), n = readlink("/proc/self/fd/\(fd)", path, Int(MAXPATHLEN) - 1)
  guard n >= 0 else { return -1 }
  path[n] = 0
  return 0
}
/// Opens a link itself. Linux can only refuse to follow it.
public let O_SYMLINK: Int32 = O_NOFOLLOW
@_silgen_name("fallocate") private func _fallocate(_ fd: Int32, _ mode: Int32, _ offset: Int, _ length: Int) -> Int32  // not in the Glibc module
/// A part of a file that gives its space on the disk back and reads as zeros from then on
public struct fpunchhole_t: Sendable {
  public var fp_flags: UInt32, reserved: UInt32, fp_offset: off_t, fp_length: off_t
  public init(fp_flags: UInt32 = 0, reserved: UInt32 = 0, fp_offset: off_t = 0, fp_length: off_t = 0) { self.fp_flags = fp_flags; self.reserved = reserved; self.fp_offset = fp_offset; self.fp_length = fp_length }
}
public struct _PunchHole: Sendable {}
public let F_PUNCHHOLE = _PunchHole()
@discardableResult public func fcntl(_ fd: Int32, _ command: _PunchHole, _ hole: UnsafeMutablePointer<fpunchhole_t>) -> Int32 {
  _fallocate(fd, 3 /* FALLOC_FL_KEEP_SIZE | FALLOC_FL_PUNCH_HOLE */, hole.pointee.fp_offset, hole.pointee.fp_length)
}

// The names of these values are numbers of 32 bits on Apple's systems, and Int here.
@_alwaysEmitIntoClient public func sysconf(_ name: Int) -> Int { sysconf(Int32(truncatingIfNeeded: name)) }
@_alwaysEmitIntoClient public func pathconf(_ path: UnsafePointer<CChar>!, _ name: Int) -> Int { pathconf(path, Int32(truncatingIfNeeded: name)) }
@_alwaysEmitIntoClient public func fpathconf(_ file: Int32, _ name: Int) -> Int { fpathconf(file, Int32(truncatingIfNeeded: name)) }


extension extern_proc { public var p_starttime: timeval { get { p_un.__p_starttime } set { p_un.__p_starttime = newValue } } }
/// RUSAGE_SELF has a type of its own on Linux.
@discardableResult public func getrusage(_ who: __rusage_who, _ usage: UnsafeMutablePointer<rusage>!) -> Int32 { Glibc.getrusage(Int32(bitPattern: UInt32(truncatingIfNeeded: who.rawValue)), usage) }
