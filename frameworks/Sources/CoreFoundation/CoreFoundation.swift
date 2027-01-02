// The part of CoreFoundation that Swift app code touches, on top of the Foundation that ships with Swift for
// Linux. That Foundation does not expose its CF types, so here each CF type is the NS class it is bridged to on
// Apple's systems. `value as CFDictionary` and `ref as? Data` then work as app code expects.
@_exported import Foundation
import Dispatch

public typealias CFTypeRef = AnyObject
public typealias CFString = NSString
public typealias CFMutableString = NSMutableString
public typealias CFData = NSData
public typealias CFMutableData = NSMutableData
public typealias CFDictionary = NSDictionary
public typealias CFMutableDictionary = NSMutableDictionary
public typealias CFArray = NSArray
public typealias CFMutableArray = NSMutableArray
public typealias CFNumber = NSNumber
public typealias CFBoolean = NSNumber
public typealias CFDate = NSDate
public typealias CFURL = NSURL
public typealias CFError = NSError
public typealias CFAttributedString = NSAttributedString
public typealias CFLocale = NSLocale
public typealias CFIndex = Int
public typealias CFSet = NSSet
public typealias CFMutableSet = NSMutableSet
public typealias UniChar = UInt16
public typealias CFOptionFlags = UInt
public typealias CFHashCode = UInt
public typealias CFTypeID = UInt
public typealias CFTimeInterval = Double
public typealias CFAbsoluteTime = Double

/// An Objective-C class, so that a C function can take one.
public final class CFAllocator: NSObject, @unchecked Sendable {}
public typealias CFAllocatorRetainCallBack = @convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?
public typealias CFAllocatorReleaseCallBack = @convention(c) (UnsafeRawPointer?) -> Void
public typealias CFAllocatorCopyDescriptionCallBack = @convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?
// Swift code only ever passes these on, so nil (the default allocator) is enough.
public let kCFAllocatorDefault: CFAllocator? = nil
/// The one that means "leave this memory alone"; the others all allocate as usual.
public let kCFAllocatorNull: CFAllocator? = CFAllocator(), kCFAllocatorMalloc: CFAllocator? = CFAllocator(), kCFAllocatorMallocZone: CFAllocator? = CFAllocator(), kCFAllocatorSystemDefault: CFAllocator? = CFAllocator()

public let kCFBooleanTrue: CFBoolean! = NSNumber(value: true)
public let kCFBooleanFalse: CFBoolean! = NSNumber(value: false)

nonisolated(unsafe) public let kCFBundleVersionKey: CFString! = "CFBundleVersion"
nonisolated(unsafe) public let kCFBundleIdentifierKey: CFString! = "CFBundleIdentifier"
nonisolated(unsafe) public let kCFBundleNameKey: CFString! = "CFBundleName"
nonisolated(unsafe) public let kCFBundleExecutableKey: CFString! = "CFBundleExecutable"

public func CFAbsoluteTimeGetCurrent() -> CFAbsoluteTime { Date.timeIntervalSinceReferenceDate }

public func CFDataCreateMutable(_ allocator: CFAllocator?, _ capacity: CFIndex) -> CFMutableData! {
    NSMutableData(capacity: capacity)
}
public func CFDataGetLength(_ data: CFData!) -> CFIndex { data.length }
/// The pointer is valid as long as `data` is alive and not changed.
public func CFDataGetBytePtr(_ data: CFData!) -> UnsafePointer<UInt8>! {
    (data.bytes as UnsafeRawPointer?)?.assumingMemoryBound(to: UInt8.self)
}

public typealias OSStatus = Int32
public typealias FourCharCode = UInt32
public typealias OSType = FourCharCode
public let noErr: OSStatus = 0

/// Apple's version refuses text that RFC 3986 does not allow, and so does this one: nothing gets percent-encoded for the caller.
public func CFURLCreateWithString(_ allocator: CFAllocator?, _ string: CFString!, _ base: CFURL!) -> CFURL! {
    let text = string as String
    guard let url = base.map({ URL(string: text, relativeTo: $0 as URL) }) ?? URL(string: text), url.relativeString == text else { return nil }
    return url as NSURL
}

// MARK: Errors
public func CFErrorGetDomain(_ error: CFError!) -> CFErrorDomain! { error.domain as NSString }
public func CFErrorGetCode(_ error: CFError!) -> CFIndex { error.code }
public func CFErrorCopyUserInfo(_ error: CFError!) -> CFDictionary! { NSDictionary(dictionary: error.userInfo) }
public func CFErrorCopyDescription(_ error: CFError!) -> CFString! { error.localizedDescription as NSString }
public typealias CFErrorDomain = CFString

// CFNetwork's names for the versions of HTTP
nonisolated(unsafe) public let kCFHTTPVersion1_0: CFString = "HTTP/1.0"
nonisolated(unsafe) public let kCFHTTPVersion1_1: CFString = "HTTP/1.1"
nonisolated(unsafe) public let kCFHTTPVersion2_0: CFString = "HTTP/2.0"
nonisolated(unsafe) public let kCFHTTPVersion3_0: CFString = "HTTP/3.0"
