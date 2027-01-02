import Glibc

// Apple's headers don't say whether these pointers can be missing, so Swift code passes optional ones. Linux says that they can't be.
// The same for files is in Files.swift, and for memcpy and its like in Darwin.swift. The stock route has these in FoundationAdditions/OptionalPointers.swift.
@_disfavoredOverload @discardableResult public func closedir(_ folder: OpaquePointer!) -> Int32 { Glibc.closedir(folder!) }
@_disfavoredOverload public func readdir(_ folder: OpaquePointer!) -> UnsafeMutablePointer<dirent>! { Glibc.readdir(folder!) }
@_disfavoredOverload public func strlen(_ text: UnsafePointer<CChar>!) -> Int { Glibc.strlen(text!) }
@_disfavoredOverload public func strdup(_ text: UnsafePointer<CChar>!) -> UnsafeMutablePointer<CChar>! { Glibc.strdup(text!) }
@_disfavoredOverload public func atoi(_ text: UnsafePointer<CChar>!) -> Int32 { Glibc.atoi(text!) }
@_disfavoredOverload public func strcmp(_ text: UnsafePointer<CChar>!, _ other: UnsafePointer<CChar>!) -> Int32 { Glibc.strcmp(text!, other!) }
/// Names kept as bytes, such as the ones in a StaticString. C's own function takes them too, but the one above hides it.
@_disfavoredOverload public func strcmp(_ text: UnsafePointer<UInt8>, _ other: UnsafePointer<UInt8>) -> Int32 { Glibc.strcmp(text, other) }
@_disfavoredOverload public func strlen(_ text: UnsafePointer<UInt8>) -> Int { Glibc.strlen(text) }
@_disfavoredOverload public func access(_ path: UnsafePointer<CChar>!, _ mode: Int32) -> Int32 { Glibc.access(path!, mode) }
@_disfavoredOverload @discardableResult public func unlink(_ path: UnsafePointer<CChar>!) -> Int32 { Glibc.unlink(path!) }
@_disfavoredOverload @discardableResult public func pthread_key_create(_ key: UnsafeMutablePointer<pthread_key_t>!, _ end: (@convention(c) (UnsafeMutableRawPointer) -> Void)?) -> Int32 {
  Glibc.pthread_key_create(key!, unsafeBitCast(end, to: (@convention(c) (UnsafeMutableRawPointer?) -> Void)?.self))
}
