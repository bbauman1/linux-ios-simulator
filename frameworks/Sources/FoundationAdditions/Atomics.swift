// Apple's Foundation shows these parts of Darwin and Dispatch too. They are disfavored, so that a file that imports Darwin as well uses the ones there.
import Glibc
@_implementationOnly import CLocalized

@_disfavoredOverload public var NSEC_PER_SEC: UInt64 { 1_000_000_000 }
@_disfavoredOverload public var NSEC_PER_MSEC: UInt64 { 1_000_000 }
@_disfavoredOverload public var NSEC_PER_USEC: UInt64 { 1000 }
@_disfavoredOverload public var USEC_PER_SEC: UInt64 { 1_000_000 }
@_disfavoredOverload public var MSEC_PER_SEC: UInt64 { 1000 }
/// The size of the names in `utsname`, 256 at Apple and 65 in Linux's structure
@_disfavoredOverload public var _SYS_NAMELEN: Int32 { 65 }

@_disfavoredOverload @discardableResult public func OSAtomicIncrement32(_ value: UnsafeMutablePointer<Int32>!) -> Int32 { sim_add32(1, value) }
@_disfavoredOverload @discardableResult public func OSAtomicDecrement32(_ value: UnsafeMutablePointer<Int32>!) -> Int32 { sim_add32(-1, value) }
@_disfavoredOverload @discardableResult public func OSAtomicIncrement32Barrier(_ value: UnsafeMutablePointer<Int32>!) -> Int32 { sim_add32(1, value) }
@_disfavoredOverload @discardableResult public func OSAtomicDecrement32Barrier(_ value: UnsafeMutablePointer<Int32>!) -> Int32 { sim_add32(-1, value) }
@_disfavoredOverload @discardableResult public func OSAtomicAdd32(_ amount: Int32, _ value: UnsafeMutablePointer<Int32>!) -> Int32 { sim_add32(amount, value) }
@_disfavoredOverload @discardableResult public func OSAtomicIncrement64(_ value: UnsafeMutablePointer<Int64>!) -> Int64 { sim_add64(1, value) }
@_disfavoredOverload @discardableResult public func OSAtomicDecrement64(_ value: UnsafeMutablePointer<Int64>!) -> Int64 { sim_add64(-1, value) }
@_disfavoredOverload @discardableResult public func OSAtomicAdd64(_ amount: Int64, _ value: UnsafeMutablePointer<Int64>!) -> Int64 { sim_add64(amount, value) }
@_disfavoredOverload public func OSAtomicCompareAndSwap32(_ old: Int32, _ new: Int32, _ value: UnsafeMutablePointer<Int32>!) -> Bool { sim_swap32(old, new, value) }
@_disfavoredOverload public func OSAtomicCompareAndSwap32Barrier(_ old: Int32, _ new: Int32, _ value: UnsafeMutablePointer<Int32>!) -> Bool { sim_swap32(old, new, value) }
@_disfavoredOverload public func OSAtomicCompareAndSwap64(_ old: Int64, _ new: Int64, _ value: UnsafeMutablePointer<Int64>!) -> Bool { sim_swap64(old, new, value) }
@_disfavoredOverload public func OSAtomicCompareAndSwap64Barrier(_ old: Int64, _ new: Int64, _ value: UnsafeMutablePointer<Int64>!) -> Bool { sim_swap64(old, new, value) }

/// The one in libDarwin.so, which is next to this library. On the compiler for Objective-C it has another name.
private typealias Sysctl = @convention(c) (UnsafePointer<CChar>?, UnsafeMutableRawPointer?, UnsafeMutablePointer<Int>?, UnsafeMutableRawPointer?, Int) -> Int32
private let darwinSysctl: Sysctl? = (dlopen("libDarwin.so", RTLD_NOW) ?? dlopen("libswiftSimDarwin.so", RTLD_NOW)).flatMap { dlsym($0, "sysctlbyname") }.map { unsafeBitCast($0, to: Sysctl.self) }
@_disfavoredOverload
public func sysctlbyname(_ name: UnsafePointer<CChar>!, _ old: UnsafeMutableRawPointer!, _ oldLength: UnsafeMutablePointer<Int>!, _ new: UnsafeMutableRawPointer!, _ newLength: Int) -> Int32 {
  guard let darwinSysctl else { errno = ENOENT; return -1 }
  return darwinSysctl(name, old, oldLength, new, newLength)
}
