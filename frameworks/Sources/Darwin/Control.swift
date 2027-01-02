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

extension extern_proc { public var p_starttime: timeval { get { p_un.__p_starttime } set { p_un.__p_starttime = newValue } } }
/// RUSAGE_SELF has a type of its own on Linux.
@discardableResult public func getrusage(_ who: __rusage_who, _ usage: UnsafeMutablePointer<rusage>!) -> Int32 { Glibc.getrusage(Int32(bitPattern: UInt32(truncatingIfNeeded: who.rawValue)), usage) }
