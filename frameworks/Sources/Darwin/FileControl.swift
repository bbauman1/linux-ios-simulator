// Paths of open files. The compiler for Objective-C has its own, in compiler/overlay/Darwin/Files.swift.
import Glibc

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
