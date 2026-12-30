import CoreFoundation

// The few names that frameworks/Sources/CoreFoundation/Types.swift needs from files that call the Core Foundation inside
// stock Swift's Foundation, which isn't here. The type numbers are the ones that Core Foundation has.

public typealias CFUUID = NSUUID
public typealias CFPropertyList = AnyObject
public typealias CFErrorPointer = UnsafeMutablePointer<Unmanaged<CFError>?>
/// The base class of Core Foundation's own objects on stock Swift. Here they are all Foundation's, so nothing derives from it.
class _CFObject { var ownType: CFTypeID { 1 } }
public func CFLocaleGetTypeID() -> CFTypeID { 26 }
public func CFTimeZoneGetTypeID() -> CFTypeID { 25 }
public func CFCalendarGetTypeID() -> CFTypeID { 24 }
public func CFCharacterSetGetTypeID() -> CFTypeID { 23 }
public func CFSetGetTypeID() -> CFTypeID { 17 }
public func CFUUIDGetTypeID() -> CFTypeID { 38 }
/// The pointer is valid as long as the array is alive and not changed.
public func CFArrayGetValueAtIndex(_ array: CFArray!, _ index: CFIndex) -> UnsafeRawPointer! {
  UnsafeRawPointer(Unmanaged.passUnretained(array.object(at: index) as AnyObject).toOpaque())
}

public func CFDataCreate(_ allocator: CFAllocator!, _ bytes: UnsafePointer<UInt8>!, _ length: CFIndex) -> CFData! { NSData(bytes: bytes, length: length) }
public func CFDataCreateCopy(_ allocator: CFAllocator!, _ data: CFData!) -> CFData! { (data.copy() as! NSData) }
public func CFDataCreateMutableCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ data: CFData!) -> CFMutableData! { (data.mutableCopy() as! NSMutableData) }
public func CFDataGetBytes(_ data: CFData!, _ range: CFRange, _ buffer: UnsafeMutablePointer<UInt8>!) {
  data.getBytes(buffer, range: NSRange(location: range.location, length: range.length))
}
/// The pointer is valid as long as `data` is alive and its length stays.
public func CFDataGetMutableBytePtr(_ data: CFMutableData!) -> UnsafeMutablePointer<UInt8>! {
  (data.mutableBytes as UnsafeMutableRawPointer?)?.assumingMemoryBound(to: UInt8.self)
}
public func CFDataSetLength(_ data: CFMutableData!, _ length: CFIndex) { data.length = length }
public func CFDataIncreaseLength(_ data: CFMutableData!, _ extra: CFIndex) { data.increaseLength(by: extra) }
public func CFDataAppendBytes(_ data: CFMutableData!, _ bytes: UnsafePointer<UInt8>!, _ length: CFIndex) { data.append(bytes, length: length) }
public func CFDataReplaceBytes(_ data: CFMutableData!, _ range: CFRange, _ bytes: UnsafePointer<UInt8>!, _ length: CFIndex) {
  data.replaceBytes(in: NSRange(location: range.location, length: range.length), withBytes: bytes, length: length)
}
public func CFDataDeleteBytes(_ data: CFMutableData!, _ range: CFRange) {
  data.replaceBytes(in: NSRange(location: range.location, length: range.length), withBytes: nil, length: 0)
}
