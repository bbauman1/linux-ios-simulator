import Foundation

@_silgen_name("CFRetain") private func retain(_ object: UnsafeRawPointer) -> UnsafeMutableRawPointer
@_silgen_name("CFRelease") private func release(_ object: UnsafeRawPointer)
@_silgen_name("CFEqual") private func equal(_ a: UnsafeRawPointer, _ b: UnsafeRawPointer) -> UInt8
private let hashOf = unsafeBitCast(dlsym(nil, "CFHash"), to: (@convention(c) (UnsafeRawPointer) -> UInt).self)
@_silgen_name("CFGetTypeID") private func typeID(_ a: UnsafeRawPointer) -> UInt
@_silgen_name("CFCopyDescription") private func describe(_ a: UnsafeRawPointer) -> UnsafeRawPointer?

// MARK: Passing objects

func taken<T>(_ raw: UnsafeRawPointer?) -> T? { raw.map { usable(Unmanaged<AnyObject>.fromOpaque($0).takeRetainedValue()) as! T } }
private let plainDictionary: AnyClass = Swift.type(of: Unmanaged<AnyObject>.fromOpaque(makeDictionary(nil, 0, symbol("kCFTypeDictionaryKeyCallBacks"), symbol("kCFTypeDictionaryValueCallBacks"))).takeRetainedValue())
private let makeDictionary = unsafeBitCast(dlsym(nil, "CFDictionaryCreateMutable"), to: (@convention(c) (UnsafeRawPointer?, CFIndex, UnsafeRawPointer?, UnsafeRawPointer?) -> UnsafeRawPointer).self)
private let readDictionary = unsafeBitCast(dlsym(nil, "CFDictionaryGetKeysAndValues"), to: (@convention(c) (UnsafeRawPointer, UnsafeMutablePointer<UnsafeRawPointer?>, UnsafeMutablePointer<UnsafeRawPointer?>) -> Void).self)
/// The dictionaries that Core Foundation makes crash when Swift looks up a `String` in them, so they become Foundation's own.
/// Those inside arrays and other dictionaries too, which is what property lists are.
func usable(_ value: AnyObject) -> AnyObject {
  if Swift.type(of: value) == plainDictionary, let dictionary = value as? NSDictionary {
    var keys = [UnsafeRawPointer?](repeating: nil, count: dictionary.count), values = keys
    readDictionary(Unmanaged.passUnretained(value).toOpaque(), &keys, &values)
    let made = NSMutableDictionary()
    for (key, value) in zip(keys, values) { made.setObject(usable(Unmanaged<AnyObject>.fromOpaque(value!).takeUnretainedValue()), forKey: Unmanaged<AnyObject>.fromOpaque(key!).takeUnretainedValue() as! NSObject) }
    return made
  }
  if let array = value as? NSArray, String(describing: Swift.type(of: value)) == "_NSCFArray", array.count > 0 {
    let made = NSMutableArray(); for item in array { made.add(usable(item as AnyObject)) }; return made
  }
  guard String(describing: Swift.type(of: value)) == "__NSCFType" else { return value }
  let raw = UnsafeRawPointer(Unmanaged.passUnretained(value).toOpaque()), type = typeID(raw)
  if type == CFLocaleGetTypeID() { return NSLocale(localeIdentifier: text(getName("CFLocaleGetIdentifier", raw))) }
  if type == CFTimeZoneGetTypeID() { let name = text(getName("CFTimeZoneGetName", raw)); return NSTimeZone(name: name) ?? NSTimeZone(abbreviation: name) ?? NSTimeZone(forSecondsFromGMT: 0) }
  if type == CFCalendarGetTypeID() { return NSCalendar(identifier: NSCalendar.Identifier(rawValue: text(getName("CFCalendarGetIdentifier", raw)))) ?? value }
  if type == CFErrorGetTypeID() {
    let code = unsafeBitCast(dlsym(nil, "CFErrorGetCode"), to: (@convention(c) (UnsafeRawPointer) -> CFIndex).self)(raw)
    let info: NSDictionary? = taken(getName("CFErrorCopyUserInfo", raw)); var all: [String: Any] = [:]
    info?.enumerateKeysAndObjects(options: []) { key, value, _ in if let key = key as? String { all[key] = value } }
    return NSError(domain: text(getName("CFErrorGetDomain", raw)), code: code, userInfo: all)
  }
  return value
}
private func getName(_ function: String, _ raw: UnsafeRawPointer) -> UnsafeRawPointer? { unsafeBitCast(dlsym(nil, function), to: (@convention(c) (UnsafeRawPointer) -> UnsafeRawPointer?).self)(raw) }
private func text(_ raw: UnsafeRawPointer?) -> String { raw.map { Unmanaged<NSString>.fromOpaque($0).takeUnretainedValue() as String } ?? "" }

/// Foundation's locales, time zones, calendars and errors hold a value of Swift's, so Core Foundation can't read them and gets one of its own.
private nonisolated(unsafe) var natives: [String: UnsafeRawPointer] = [:]
private let nativesLock = NSLock()
private func cached(_ key: String, _ make: () -> UnsafeRawPointer?) -> UnsafeRawPointer? {
  nativesLock.lock(); defer { nativesLock.unlock() }
  if let known = natives[key] { return known }
  let made = make(); natives[key] = made; return made
}
private func make(_ function: String, _ name: String) -> UnsafeRawPointer? { unsafeBitCast(dlsym(nil, function), to: (@convention(c) (UnsafeRawPointer?, UnsafeRawPointer) -> UnsafeRawPointer?).self)(nil, UnsafeRawPointer(Unmanaged.passRetained(name as NSString).toOpaque())) }
func native(_ value: AnyObject?) -> UnsafeRawPointer? {
  switch value {
  case let own as _CFObject: return UnsafeRawPointer(own.raw)
  case let locale as NSLocale: let name = (locale as Locale).identifier; return cached("locale " + name) { make("CFLocaleCreate", name) }
  case let zone as NSTimeZone: return cached("zone " + zone.name) {
    unsafeBitCast(dlsym(nil, "CFTimeZoneCreateWithName"), to: (@convention(c) (UnsafeRawPointer?, UnsafeRawPointer, UInt8) -> UnsafeRawPointer?).self)(nil, UnsafeRawPointer(Unmanaged.passRetained(zone.name as NSString).toOpaque()), 1) }
  case let calendar as NSCalendar: return cached("calendar " + calendar.calendarIdentifier.rawValue) { make("CFCalendarCreateWithIdentifier", calendar.calendarIdentifier.rawValue) }
  default: return value.map { UnsafeRawPointer(Unmanaged.passUnretained($0).toOpaque()) }
  }
}
func handed<T: AnyObject>(_ raw: UnsafeRawPointer?) -> Unmanaged<T>? { (taken(raw) as T?).map { Unmanaged.passRetained($0) } }
/// As it is, for collections of plain pointers.
func untouched<T>(_ raw: UnsafeRawPointer?) -> T? { raw.map { Unmanaged<AnyObject>.fromOpaque($0).takeRetainedValue() as! T } }
func borrowed<T>(_ raw: UnsafeRawPointer?) -> T? { raw.map { usable(Unmanaged<AnyObject>.fromOpaque($0).takeUnretainedValue()) as! T } }
private func symbol(_ name: String) -> UnsafeMutableRawPointer { guard let at = dlsym(nil, name) else { fatalError("Foundation has no \(name)") }; return at }
func constant(_ name: String) -> CFString { borrowed(symbol(name).load(as: UnsafeRawPointer?.self))! }
func number<T>(_ name: String) -> T { symbol(name).load(as: T.self) }
/// Core Foundation's own null allocator tells it to leave memory alone. The others all use malloc here.
func plain(_ allocator: CFAllocator?) -> UnsafeRawPointer? { allocator != nil && allocator === kCFAllocatorNull ? symbol("kCFAllocatorNull").load(as: UnsafeRawPointer?.self) : nil }

/// A type without a class in Foundation. On Apple's systems these are objects of Core Foundation itself; here an object holds one.
open class _CFObject: NSObject, _CFTyped, @unchecked Sendable {
  let raw: UnsafeMutableRawPointer
  required public init(_ raw: UnsafeMutableRawPointer, owned: Bool) { self.raw = owned ? raw : retain(raw) }
  deinit { release(raw) }
  public class var _cfTypeID: CFTypeID { 1 }
  var ownType: CFTypeID { typeID(raw) }
  open override func isEqual(_ other: Any?) -> Bool { (other as? _CFObject).map { equal(raw, $0.raw) != 0 } ?? false }
  open override var hash: Int { Int(bitPattern: hashOf(raw)) }
  open override var description: String { (taken(describe(raw)) as NSString?) as String? ?? "" }
}
public class CFBag: _CFObject, @unchecked Sendable {}
public final class CFMutableBag: CFBag, @unchecked Sendable {}
public final class CFBinaryHeap: _CFObject, @unchecked Sendable {}
public class CFBitVector: _CFObject, @unchecked Sendable {}
public final class CFMutableBitVector: CFBitVector, @unchecked Sendable {}
public final class CFBundle: _CFObject, @unchecked Sendable {}
public final class CFTree: _CFObject, @unchecked Sendable {}
public final class CFSocket: _CFObject, @unchecked Sendable {}
public final class CFRunLoopSource: _CFObject, @unchecked Sendable {}
public final class CFRunLoopTimer: _CFObject, @unchecked Sendable {}
public final class CFRunLoopObserver: _CFObject, @unchecked Sendable {}
public final class CFReadStream: _CFObject, @unchecked Sendable {}
public final class CFWriteStream: _CFObject, @unchecked Sendable {}
public final class CFNumberFormatter: _CFObject, @unchecked Sendable {}
public final class CFDateFormatter: _CFObject, @unchecked Sendable {}
public final class CFUUID: _CFObject, @unchecked Sendable {}
public typealias CFMutableAttributedString = NSMutableAttributedString
public typealias CFCharacterSet = NSCharacterSet
public typealias CFMutableCharacterSet = NSMutableCharacterSet
public typealias CFTimeZone = NSTimeZone
public typealias CFCalendar = NSCalendar
public typealias CFPropertyList = AnyObject
public typealias CFNull = NSNull
public let kCFNull: CFNull! = NSNull()

// MARK: Values

public typealias UTF32Char = UInt32
public typealias CFBit = UInt32
public typealias CFSocketNativeHandle = Int32
public typealias CFArrayApplierFunction = @convention(c) (UnsafeRawPointer?, UnsafeMutableRawPointer?) -> Void
public typealias CFSetApplierFunction = @convention(c) (UnsafeRawPointer?, UnsafeMutableRawPointer?) -> Void
public typealias CFBagApplierFunction = @convention(c) (UnsafeRawPointer?, UnsafeMutableRawPointer?) -> Void
public typealias CFDictionaryApplierFunction = @convention(c) (UnsafeRawPointer?, UnsafeRawPointer?, UnsafeMutableRawPointer?) -> Void
/// A C `Boolean`. Linux has none in its standard library.
public struct DarwinBoolean: ExpressibleByBooleanLiteral, Equatable, CustomStringConvertible, Sendable { var value: UInt8; public init(_ value: Bool) { self.value = value ? 1 : 0 }; public init(booleanLiteral value: Bool) { self.init(value) }; public var boolValue: Bool { value != 0 }; public var description: String { boolValue.description } }
public struct CFStreamError: Sendable { public var domain: CFIndex = 0, error: Int32 = 0; public init() {}; public init(domain: CFIndex, error: Int32) { self.domain = domain; self.error = error } }
public struct CFUUIDBytes: Equatable, Sendable { public var byte0: UInt8 = 0, byte1: UInt8 = 0, byte2: UInt8 = 0, byte3: UInt8 = 0, byte4: UInt8 = 0, byte5: UInt8 = 0, byte6: UInt8 = 0, byte7: UInt8 = 0, byte8: UInt8 = 0, byte9: UInt8 = 0, byte10: UInt8 = 0, byte11: UInt8 = 0, byte12: UInt8 = 0, byte13: UInt8 = 0, byte14: UInt8 = 0, byte15: UInt8 = 0; public init() {} }

public enum CFComparisonResult: CFIndex, Sendable { case compareLessThan = -1, compareEqualTo, compareGreaterThan }
public struct CFStringCompareFlags: OptionSet, Sendable { public let rawValue: CFOptionFlags; public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }; public static let compareCaseInsensitive = Self(rawValue: 1), compareBackwards = Self(rawValue: 4), compareAnchored = Self(rawValue: 8), compareNonliteral = Self(rawValue: 16), compareLocalized = Self(rawValue: 32), compareNumerically = Self(rawValue: 64), compareDiacriticInsensitive = Self(rawValue: 128), compareWidthInsensitive = Self(rawValue: 256), compareForcedOrdering = Self(rawValue: 512) }
public enum CFNumberType: CFIndex, Sendable { case sInt8Type = 1, sInt16Type, sInt32Type, sInt64Type, float32Type, float64Type, charType, shortType, intType, longType, longLongType, floatType, doubleType, cfIndexType, nsIntegerType, cgFloatType; public static var maxType: Self { .cgFloatType } }
public struct CFCalendarUnit: OptionSet, Sendable { public let rawValue: CFOptionFlags; public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }; public static let era = Self(rawValue: 1 << 1), year = Self(rawValue: 1 << 2), month = Self(rawValue: 1 << 3), day = Self(rawValue: 1 << 4), hour = Self(rawValue: 1 << 5), minute = Self(rawValue: 1 << 6), second = Self(rawValue: 1 << 7), weekday = Self(rawValue: 1 << 9), weekdayOrdinal = Self(rawValue: 1 << 10), quarter = Self(rawValue: 1 << 11), weekOfMonth = Self(rawValue: 1 << 12), weekOfYear = Self(rawValue: 1 << 13), yearForWeekOfYear = Self(rawValue: 1 << 14), dayOfYear = Self(rawValue: 1 << 16) }
public enum CFDateFormatterStyle: CFIndex, Sendable { case noStyle = 0, shortStyle, mediumStyle, longStyle, fullStyle }
public enum CFNumberFormatterStyle: CFIndex, Sendable { case noStyle = 0, decimalStyle, currencyStyle, percentStyle, scientificStyle, spellOutStyle, ordinalStyle, currencyISOCodeStyle = 8, currencyPluralStyle, currencyAccountingStyle }
public enum CFPropertyListFormat: CFIndex, Sendable { case openStepFormat = 1, xmlFormat_v1_0 = 100, binaryFormat_v1_0 = 200 }
public struct CFPropertyListMutabilityOptions: OptionSet, Sendable { public let rawValue: CFOptionFlags; public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }; public static let mutableContainers = Self(rawValue: 1), mutableContainersAndLeaves = Self(rawValue: 2) }
public enum CFURLPathStyle: CFIndex, Sendable { case cfurlposixPathStyle = 0, cfurlhfsPathStyle, cfurlWindowsPathStyle }
public enum CFURLComponentType: CFIndex, Sendable { case scheme = 1, netLocation, path, resourceSpecifier, user, password, userInfo, host, port, parameterString, query, fragment }
public enum CFCharacterSetPredefinedSet: CFIndex, Sendable { case control = 1, whitespace, whitespaceAndNewline, decimalDigit, letter, lowercaseLetter, uppercaseLetter, nonBase, decomposable, alphaNumeric, punctuation, illegal, capitalizedLetter, symbol, newline }
public struct CFDataSearchFlags: OptionSet, Sendable { public let rawValue: CFOptionFlags; public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }; public static let backwards = Self(rawValue: 1), anchored = Self(rawValue: 2) }
public enum CFStringNormalizationForm: CFIndex, Sendable { case D = 0, KD, C, KC }
public enum CFTimeZoneNameStyle: CFIndex, Sendable { case standard = 0, shortStandard, daylightSaving, shortDaylightSaving, generic, shortGeneric }
public enum CFLocaleLanguageDirection: CFIndex, Sendable { case unknown = 0, leftToRight, rightToLeft, topToBottom, bottomToTop }
public enum CFSocketError: CFIndex, Sendable { case success = 0, error = -1, timeout = -2 }
public struct CFRunLoopActivity: OptionSet, Sendable { public let rawValue: CFOptionFlags; public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }; public static let entry = Self(rawValue: 1), beforeTimers = Self(rawValue: 2), beforeSources = Self(rawValue: 4), beforeWaiting = Self(rawValue: 32), afterWaiting = Self(rawValue: 64), exit = Self(rawValue: 128), allActivities = Self(rawValue: 0x0FFF_FFFF) }
public enum CFStreamStatus: CFIndex, Sendable { case notOpen = 0, opening, open, reading, writing, atEnd, closed, error }
public struct CFISO8601DateFormatOptions: OptionSet, Sendable { public let rawValue: CFOptionFlags; public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }; public static let withYear = Self(rawValue: 1), withMonth = Self(rawValue: 2), withWeekOfYear = Self(rawValue: 4), withDay = Self(rawValue: 16), withTime = Self(rawValue: 32), withTimeZone = Self(rawValue: 64), withSpaceBetweenDateAndTime = Self(rawValue: 128), withDashSeparatorInDate = Self(rawValue: 256), withColonSeparatorInTime = Self(rawValue: 512), withColonSeparatorInTimeZone = Self(rawValue: 1024), withFractionalSeconds = Self(rawValue: 2048), withFullDate = Self(rawValue: 275), withFullTime = Self(rawValue: 1632), withInternetDateTime = Self(rawValue: 1907) }
public struct CFCalendarIdentifier: RawRepresentable, Hashable, @unchecked Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue }; public init(_ rawValue: CFString) { self.rawValue = rawValue } }
public struct CFLocaleIdentifier: RawRepresentable, Hashable, @unchecked Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue }; public init(_ rawValue: CFString) { self.rawValue = rawValue } }
public struct CFLocaleKey: RawRepresentable, Hashable, @unchecked Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue }; public init(_ rawValue: CFString) { self.rawValue = rawValue } }
public struct CFNumberFormatterKey: RawRepresentable, Hashable, @unchecked Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue }; public init(_ rawValue: CFString) { self.rawValue = rawValue } }
public struct CFDateFormatterKey: RawRepresentable, Hashable, @unchecked Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue }; public init(_ rawValue: CFString) { self.rawValue = rawValue } }
public struct CFStreamPropertyKey: RawRepresentable, Hashable, @unchecked Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue }; public init(_ rawValue: CFString) { self.rawValue = rawValue } }
public struct CFNotificationName: RawRepresentable, Hashable, @unchecked Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue }; public init(_ rawValue: CFString) { self.rawValue = rawValue } }
public typealias CFErrorPointer = UnsafeMutablePointer<Unmanaged<CFError>?>
