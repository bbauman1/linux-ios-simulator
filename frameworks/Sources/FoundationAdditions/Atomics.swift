// Apple's Foundation shows these parts of Darwin and Dispatch too. They are disfavored, so that a file that imports Darwin as well uses the ones there.
@_implementationOnly import CLocalized

@_disfavoredOverload public var NSEC_PER_SEC: UInt64 { 1_000_000_000 }
@_disfavoredOverload public var NSEC_PER_MSEC: UInt64 { 1_000_000 }
@_disfavoredOverload public var NSEC_PER_USEC: UInt64 { 1000 }
@_disfavoredOverload public var USEC_PER_SEC: UInt64 { 1_000_000 }
@_disfavoredOverload public var MSEC_PER_SEC: UInt64 { 1000 }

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
