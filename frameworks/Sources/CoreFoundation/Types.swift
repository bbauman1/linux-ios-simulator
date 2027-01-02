import Foundation

// MARK: Ranges
public struct CFRange: Equatable, Sendable {
    public var location, length: CFIndex
    public init() { location = 0; length = 0 }
    public init(location: CFIndex, length: CFIndex) { self.location = location; self.length = length }
}
public func CFRangeMake(_ location: CFIndex, _ length: CFIndex) -> CFRange { CFRange(location: location, length: length) }
public let kCFNotFound: CFIndex = -1

// MARK: Types
/// For the classes of other modules, such as CTFont, that have a type of their own in Core Foundation.
public protocol _CFTyped: AnyObject { static var _cfTypeID: CFTypeID { get } }
@_silgen_name("swift_retainCount") private func retainCount(_ object: UnsafeMutableRawPointer) -> UInt
/// How many hold the object, in Swift's count. Apps compare it before and after some work.
public func CFGetRetainCount(_ value: CFTypeRef!) -> CFIndex { value.map { CFIndex(retainCount(Unmanaged.passUnretained($0).toOpaque())) } ?? 0 }
private let made = NSLock()
nonisolated(unsafe) private var numbers: [ObjectIdentifier: CFTypeID] = [:]
/// A number for a class of another module, such as SecKey, that has none of its own. Numbers are handed out in the order of asking, as at Apple.
public func _cfTypeID(of type: AnyClass) -> CFTypeID { made.withLock { if let old = numbers[ObjectIdentifier(type)] { return old }; let new = CFTypeID(1000 + numbers.count); numbers[ObjectIdentifier(type)] = new; return new } }
public func CFGetTypeID(_ value: CFTypeRef!) -> CFTypeID {
    switch value {
    case let made as _CFObject: made.ownType
    case let own as _CFTyped: type(of: own)._cfTypeID
    case is NSString: CFStringGetTypeID()
    case let number as NSNumber: number === kCFBooleanTrue || number === kCFBooleanFalse || String(cString: number.objCType) == "c" ? CFBooleanGetTypeID() : CFNumberGetTypeID()
    case is NSDictionary: CFDictionaryGetTypeID()
    case is NSArray: CFArrayGetTypeID()
    case is NSData: CFDataGetTypeID()
    case is NSDate: CFDateGetTypeID()
    case is NSNull: CFNullGetTypeID()
    case is NSURL: CFURLGetTypeID()
    case is NSError: CFErrorGetTypeID()
    case is NSAttributedString: CFAttributedStringGetTypeID()
    case is NSLocale: CFLocaleGetTypeID()
    case is NSTimeZone: CFTimeZoneGetTypeID()
    case is NSCalendar: CFCalendarGetTypeID()
    case is NSCharacterSet: CFCharacterSetGetTypeID()
    case is NSSet: CFSetGetTypeID()
    #if SIM_OBJC_RUNTIME   // The objects behind CGColor, CGImage and others say it themselves.
    case is NSUUID: CFUUIDGetTypeID()
    case let object as NSObject:
        if case let ask = NSSelectorFromString("sim_cfTypeID"), object.responds(to: ask) {
            CFTypeID(unsafeBitCast(object.method(for: ask), to: (@convention(c) (NSObject, Selector) -> UInt).self)(object, ask))
        } else { _cfTypeID(of: type(of: object)) }
    #endif
    case let other?: _cfTypeID(of: type(of: other))
    default: 1
    }
}
public func CFStringGetTypeID() -> CFTypeID { 7 }
public func CFNullGetTypeID() -> CFTypeID { 16 }
public func CFDictionaryGetTypeID() -> CFTypeID { 18 }
public func CFArrayGetTypeID() -> CFTypeID { 19 }
public func CFDataGetTypeID() -> CFTypeID { 20 }
public func CFBooleanGetTypeID() -> CFTypeID { 21 }
public func CFNumberGetTypeID() -> CFTypeID { 22 }
public func CFErrorGetTypeID() -> CFTypeID { 27 }
public func CFURLGetTypeID() -> CFTypeID { 29 }
public func CFDateGetTypeID() -> CFTypeID { 42 }
public func CFAttributedStringGetTypeID() -> CFTypeID { 62 }
public func CFEqual(_ a: CFTypeRef!, _ b: CFTypeRef!) -> Bool { a === b || (a as? NSObject).map { $0.isEqual(b) } ?? false }
public func CFCopyDescription(_ value: CFTypeRef!) -> CFString! { "\(value!)" as NSString }

// MARK: Collections
public func CFArrayGetCount(_ array: CFArray!) -> CFIndex { array.count }
public func CFDictionaryGetCount(_ dictionary: CFDictionary!) -> CFIndex { dictionary.count }

// MARK: Attributed strings
public func CFAttributedStringCreate(_ allocator: CFAllocator?, _ string: CFString!, _ attributes: CFDictionary!) -> CFAttributedString! {
    var all: [NSAttributedString.Key: Any] = [:]
    attributes?.enumerateKeysAndObjects(options: []) { key, value, _ in if let key = key as? String { all[NSAttributedString.Key(key)] = value } }
    return NSAttributedString(string: string as String, attributes: all)
}
public func CFAttributedStringGetLength(_ string: CFAttributedString!) -> CFIndex { string.length }
public func CFAttributedStringGetString(_ string: CFAttributedString!) -> CFString! { string.string as NSString }
