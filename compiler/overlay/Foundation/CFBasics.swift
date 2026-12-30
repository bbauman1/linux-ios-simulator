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
