// Numbers on Apple, cases of an enumeration on Linux.
// The compiler for Objective-C has its own, in compiler/overlay/Darwin.
import Glibc

public var SOCK_STREAM: Int32 { 1 }
public var SOCK_DGRAM: Int32 { 2 }
public var SOCK_RAW: Int32 { 3 }
public var AI_DEFAULT: Int32 { AI_V4MAPPED | AI_ADDRCONFIG }
