// Names for files and sockets. The compiler for Objective-C has its own, in compiler/overlay/Darwin/Files.swift.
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

// Numbers on Apple, cases of an enumeration on Linux. FoundationShadow.swift has these too, for code that also imports Foundation.
public var SOCK_STREAM: Int32 { 1 }
public var SOCK_DGRAM: Int32 { 2 }
public var SOCK_RAW: Int32 { 3 }
public var AI_DEFAULT: Int32 { AI_V4MAPPED | AI_ADDRCONFIG }
