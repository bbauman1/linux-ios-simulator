import Foundation

// Collections with callbacks are made by the Core Foundation inside libFoundation, since only that one can hold plain pointers.

public typealias CFComparatorFunction = @convention(c) (UnsafeRawPointer?, UnsafeRawPointer?, UnsafeMutableRawPointer?) -> CFComparisonResult.RawValue
public typealias CFArrayRetainCallBack = @convention(c) (UnsafeRawPointer?, UnsafeRawPointer?) -> UnsafeRawPointer?
public typealias CFArrayReleaseCallBack = @convention(c) (UnsafeRawPointer?, UnsafeRawPointer?) -> Void
public typealias CFArrayCopyDescriptionCallBack = @convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?
public typealias CFArrayEqualCallBack = @convention(c) (UnsafeRawPointer?, UnsafeRawPointer?) -> UInt8
public typealias CFDictionaryRetainCallBack = CFArrayRetainCallBack
public typealias CFSetRetainCallBack = CFArrayRetainCallBack
public typealias CFBagRetainCallBack = CFArrayRetainCallBack
public typealias CFDictionaryReleaseCallBack = CFArrayReleaseCallBack
public typealias CFSetReleaseCallBack = CFArrayReleaseCallBack
public typealias CFBagReleaseCallBack = CFArrayReleaseCallBack
public typealias CFDictionaryCopyDescriptionCallBack = CFArrayCopyDescriptionCallBack
public typealias CFSetCopyDescriptionCallBack = CFArrayCopyDescriptionCallBack
public typealias CFBagCopyDescriptionCallBack = CFArrayCopyDescriptionCallBack
public typealias CFDictionaryEqualCallBack = CFArrayEqualCallBack
public typealias CFSetEqualCallBack = CFArrayEqualCallBack
public typealias CFBagEqualCallBack = CFArrayEqualCallBack
public typealias CFDictionaryHashCallBack = @convention(c) (UnsafeRawPointer?) -> CFHashCode
public typealias CFSetHashCallBack = CFDictionaryHashCallBack
public typealias CFBagHashCallBack = CFDictionaryHashCallBack

public struct CFArrayCallBacks {
  public var version: CFIndex = 0, retain: CFArrayRetainCallBack?, release: CFArrayReleaseCallBack?, copyDescription: CFArrayCopyDescriptionCallBack?, equal: CFArrayEqualCallBack?
  public init() {}
  public init(version: CFIndex, retain: CFArrayRetainCallBack?, release: CFArrayReleaseCallBack?, copyDescription: CFArrayCopyDescriptionCallBack?, equal: CFArrayEqualCallBack?) { self.version = version; self.retain = retain; self.release = release; self.copyDescription = copyDescription; self.equal = equal }
}
public typealias CFDictionaryValueCallBacks = CFArrayCallBacks
public struct CFDictionaryKeyCallBacks {
  public var version: CFIndex = 0, retain: CFArrayRetainCallBack?, release: CFArrayReleaseCallBack?, copyDescription: CFArrayCopyDescriptionCallBack?, equal: CFArrayEqualCallBack?, hash: CFDictionaryHashCallBack?
  public init() {}
  public init(version: CFIndex, retain: CFArrayRetainCallBack?, release: CFArrayReleaseCallBack?, copyDescription: CFArrayCopyDescriptionCallBack?, equal: CFArrayEqualCallBack?, hash: CFDictionaryHashCallBack?) { self.version = version; self.retain = retain; self.release = release; self.copyDescription = copyDescription; self.equal = equal; self.hash = hash }
}
public typealias CFSetCallBacks = CFDictionaryKeyCallBacks
public typealias CFBagCallBacks = CFDictionaryKeyCallBacks
nonisolated(unsafe) public var kCFTypeArrayCallBacks: CFArrayCallBacks = number("kCFTypeArrayCallBacks")
nonisolated(unsafe) public var kCFTypeDictionaryKeyCallBacks: CFDictionaryKeyCallBacks = number("kCFTypeDictionaryKeyCallBacks"), kCFCopyStringDictionaryKeyCallBacks: CFDictionaryKeyCallBacks = number("kCFCopyStringDictionaryKeyCallBacks")
nonisolated(unsafe) public var kCFTypeDictionaryValueCallBacks: CFDictionaryValueCallBacks = number("kCFTypeDictionaryValueCallBacks")
nonisolated(unsafe) public var kCFTypeSetCallBacks: CFSetCallBacks = number("kCFTypeSetCallBacks"), kCFCopyStringSetCallBacks: CFSetCallBacks = number("kCFCopyStringSetCallBacks")
nonisolated(unsafe) public var kCFTypeBagCallBacks: CFBagCallBacks = number("kCFTypeBagCallBacks"), kCFCopyStringBagCallBacks: CFBagCallBacks = number("kCFCopyStringBagCallBacks")

typealias Values = UnsafeMutablePointer<UnsafeRawPointer?>
typealias Raw = UnsafeRawPointer
@_silgen_name("CFArrayCreate") private func arrayCreate(_ a: Raw?, _ v: Values?, _ n: CFIndex, _ c: Raw?) -> Raw?
@_silgen_name("CFArrayCreateMutable") private func arrayCreateMutable(_ a: Raw?, _ n: CFIndex, _ c: Raw?) -> Raw?
@_silgen_name("CFArrayGetValueAtIndex") private func arrayValue(_ a: CFArray, _ i: CFIndex) -> Raw?
@_silgen_name("CFArraySortValues") private func arraySort(_ a: CFMutableArray, _ r: CFRange, _ c: CFComparatorFunction, _ x: UnsafeMutableRawPointer?)
@_silgen_name("CFArrayBSearchValues") private func arraySearch(_ a: CFArray, _ r: CFRange, _ v: Raw?, _ c: CFComparatorFunction, _ x: UnsafeMutableRawPointer?) -> CFIndex
@_silgen_name("CFSetCreate") private func setCreate(_ a: Raw?, _ v: Values?, _ n: CFIndex, _ c: Raw?) -> Raw?
@_silgen_name("CFSetCreateMutable") private func setCreateMutable(_ a: Raw?, _ n: CFIndex, _ c: Raw?) -> Raw?
@_silgen_name("CFBagCreate") private func bagCreate(_ a: Raw?, _ v: Values?, _ n: CFIndex, _ c: Raw?) -> UnsafeMutableRawPointer?
@_silgen_name("CFBagCreateMutable") private func bagCreateMutable(_ a: Raw?, _ n: CFIndex, _ c: Raw?) -> UnsafeMutableRawPointer?
@_silgen_name("CFBagApplyFunction") private func bagApply(_ a: Raw, _ f: CFSetApplierFunction, _ x: UnsafeMutableRawPointer?)
@_silgen_name("CFDictionaryCreate") private func dictionaryCreate(_ a: Raw?, _ k: Values?, _ v: Values?, _ n: CFIndex, _ kc: Raw?, _ vc: Raw?) -> Raw?
@_silgen_name("CFDictionaryCreateMutable") private func dictionaryCreateMutable(_ a: Raw?, _ n: CFIndex, _ kc: Raw?, _ vc: Raw?) -> Raw?
@_silgen_name("CFBinaryHeapCreate") private func heapCreate(_ a: Raw?, _ n: CFIndex, _ c: Raw?, _ x: Raw?) -> UnsafeMutableRawPointer?
@_silgen_name("CFBinaryHeapApplyFunction") private func heapApply(_ a: Raw, _ f: CFSetApplierFunction, _ x: UnsafeMutableRawPointer?)
@_silgen_name("CFTreeCreate") private func treeCreate(_ a: Raw?, _ c: Raw?) -> UnsafeMutableRawPointer?
@_silgen_name("CFTreeGetContext") private func treeGetContext(_ a: Raw, _ c: UnsafeMutableRawPointer?)
@_silgen_name("CFTreeSetContext") private func treeSetContext(_ a: Raw, _ c: Raw?)

private func object(_ raw: UnsafeRawPointer?) -> AnyObject { Unmanaged<AnyObject>.fromOpaque(raw!).takeUnretainedValue() }
/// Collections of objects are Foundation's own classes, which Swift's `as?` and subscripts understand. Only the others need Core Foundation's.
private func holdsObjects(_ callbacks: UnsafePointer<CFArrayCallBacks>?) -> Bool { same(callbacks?.pointee.retain) }
private func holdsObjects(_ callbacks: UnsafePointer<CFDictionaryKeyCallBacks>?) -> Bool { same(callbacks?.pointee.retain) }
private let objectRetains: [UnsafeRawPointer?] = [kCFTypeArrayCallBacks.retain, kCFTypeDictionaryKeyCallBacks.retain, kCFCopyStringDictionaryKeyCallBacks.retain, kCFTypeDictionaryValueCallBacks.retain, kCFTypeSetCallBacks.retain, kCFCopyStringSetCallBacks.retain].map { unsafeBitCast($0, to: UnsafeRawPointer?.self) }
private func same(_ retain: CFArrayRetainCallBack?) -> Bool { retain != nil && objectRetains.contains(unsafeBitCast(retain, to: UnsafeRawPointer?.self)) }

public func CFArrayCreate(_ allocator: CFAllocator!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!, _ count: CFIndex, _ callbacks: UnsafePointer<CFArrayCallBacks>!) -> CFArray! {
  guard holdsObjects(callbacks) else { return untouched(arrayCreate(nil, values, count, callbacks)) }
  let made = NSMutableArray(); for i in 0..<count { made.add(object(values[i])) }
  return (made.copy() as! NSArray)
}
public func CFArrayCreateMutable(_ allocator: CFAllocator!, _ capacity: CFIndex, _ callbacks: UnsafePointer<CFArrayCallBacks>!) -> CFMutableArray! { holdsObjects(callbacks) ? NSMutableArray() : untouched(arrayCreateMutable(nil, capacity, callbacks)) }
/// The pointer is valid as long as the array is alive and not changed.
public func CFArrayGetValueAtIndex(_ array: CFArray!, _ index: CFIndex) -> UnsafeRawPointer! { arrayValue(array, index) }
public func CFArrayApplyFunction(_ array: CFArray!, _ range: CFRange, _ applier: CFArrayApplierFunction!, _ context: UnsafeMutableRawPointer!) { for i in range.location..<range.location + range.length { applier(CFArrayGetValueAtIndex(array, i), context) } }
public func CFArraySortValues(_ array: CFMutableArray!, _ range: CFRange, _ comparator: CFComparatorFunction!, _ context: UnsafeMutableRawPointer!) { arraySort(array, range, comparator, context) }
public func CFArrayBSearchValues(_ array: CFArray!, _ range: CFRange, _ value: UnsafeRawPointer!, _ comparator: CFComparatorFunction!, _ context: UnsafeMutableRawPointer!) -> CFIndex { arraySearch(array, range, value, comparator, context) }
public func CFSetCreate(_ allocator: CFAllocator!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!, _ count: CFIndex, _ callbacks: UnsafePointer<CFSetCallBacks>!) -> CFSet! {
  guard holdsObjects(callbacks) else { return untouched(setCreate(nil, values, count, callbacks)) }
  let made = NSMutableSet(); for i in 0..<count { made.add(object(values[i])) }
  return (made.copy() as! NSSet)
}
public func CFSetCreateMutable(_ allocator: CFAllocator!, _ capacity: CFIndex, _ callbacks: UnsafePointer<CFSetCallBacks>!) -> CFMutableSet! { holdsObjects(callbacks) ? NSMutableSet() : untouched(setCreateMutable(nil, capacity, callbacks)) }
public func CFSetApplyFunction(_ set: CFSet!, _ applier: CFSetApplierFunction!, _ context: UnsafeMutableRawPointer!) {
  var values = [UnsafeRawPointer?](repeating: nil, count: CFSetGetCount(set)); CFSetGetValues(set, &values)
  for value in values { applier(value, context) }
}
public func CFBagCreate(_ allocator: CFAllocator!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!, _ count: CFIndex, _ callbacks: UnsafePointer<CFBagCallBacks>!) -> CFBag! { bagCreate(nil, values, count, callbacks).map { CFBag($0, owned: true) } }
public func CFBagCreateMutable(_ allocator: CFAllocator!, _ capacity: CFIndex, _ callbacks: UnsafePointer<CFBagCallBacks>!) -> CFMutableBag! { bagCreateMutable(nil, capacity, callbacks).map { CFMutableBag($0, owned: true) } }
public func CFBagApplyFunction(_ bag: CFBag!, _ applier: CFBagApplierFunction!, _ context: UnsafeMutableRawPointer!) { bagApply(bag.raw, applier, context) }
public func CFDictionaryCreate(_ allocator: CFAllocator!, _ keys: UnsafeMutablePointer<UnsafeRawPointer?>!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!, _ count: CFIndex, _ keyCallbacks: UnsafePointer<CFDictionaryKeyCallBacks>!, _ valueCallbacks: UnsafePointer<CFDictionaryValueCallBacks>!) -> CFDictionary! {
  guard holdsObjects(keyCallbacks), holdsObjects(valueCallbacks) else { return untouched(dictionaryCreate(nil, keys, values, count, keyCallbacks, valueCallbacks)) }
  let made = NSMutableDictionary(); for i in 0..<count { made.setObject(object(values[i]), forKey: object(keys[i]) as! NSObject) }
  return (made.copy() as! NSDictionary)
}
public func CFDictionaryCreateMutable(_ allocator: CFAllocator!, _ capacity: CFIndex, _ keyCallbacks: UnsafePointer<CFDictionaryKeyCallBacks>!, _ valueCallbacks: UnsafePointer<CFDictionaryValueCallBacks>!) -> CFMutableDictionary! { holdsObjects(keyCallbacks) && holdsObjects(valueCallbacks) ? NSMutableDictionary() : untouched(dictionaryCreateMutable(nil, capacity, keyCallbacks, valueCallbacks)) }
public func CFDictionaryApplyFunction(_ dictionary: CFDictionary!, _ applier: CFDictionaryApplierFunction!, _ context: UnsafeMutableRawPointer!) {
  var keys = [UnsafeRawPointer?](repeating: nil, count: CFDictionaryGetCount(dictionary)), values = keys; CFDictionaryGetKeysAndValues(dictionary, &keys, &values)
  for (key, value) in zip(keys, values) { applier(key, value, context) }
}

// MARK: Heaps and trees

public struct CFBinaryHeapCompareContext {
  public var version: CFIndex = 0, info: UnsafeMutableRawPointer?, retain: (@convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?)?, release: (@convention(c) (UnsafeRawPointer?) -> Void)?, copyDescription: (@convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?)?
  public init() {}
}
public struct CFBinaryHeapCallBacks {
  public var version: CFIndex = 0, retain: CFArrayRetainCallBack?, release: CFArrayReleaseCallBack?, copyDescription: CFArrayCopyDescriptionCallBack?, compare: CFComparatorFunction?
  public init() {}
  public init(version: CFIndex, retain: CFArrayRetainCallBack?, release: CFArrayReleaseCallBack?, copyDescription: CFArrayCopyDescriptionCallBack?, compare: CFComparatorFunction?) { self.version = version; self.retain = retain; self.release = release; self.copyDescription = copyDescription; self.compare = compare }
}
nonisolated(unsafe) public var kCFStringBinaryHeapCallBacks: CFBinaryHeapCallBacks = number("kCFStringBinaryHeapCallBacks")
public func CFBinaryHeapCreate(_ allocator: CFAllocator!, _ capacity: CFIndex, _ callbacks: UnsafePointer<CFBinaryHeapCallBacks>!, _ context: UnsafePointer<CFBinaryHeapCompareContext>!) -> CFBinaryHeap! { heapCreate(nil, capacity, callbacks, context).map { CFBinaryHeap($0, owned: true) } }
public func CFBinaryHeapApplyFunction(_ heap: CFBinaryHeap!, _ applier: CFBagApplierFunction!, _ context: UnsafeMutableRawPointer!) { heapApply(heap.raw, applier, context) }

public struct CFTreeContext {
  public var version: CFIndex = 0, info: UnsafeMutableRawPointer?, retain: (@convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?)?, release: (@convention(c) (UnsafeRawPointer?) -> Void)?, copyDescription: (@convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?)?
  public init() {}
  public init(version: CFIndex, info: UnsafeMutableRawPointer!, retain: (@convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?)?, release: (@convention(c) (UnsafeRawPointer?) -> Void)?, copyDescription: (@convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?)?) { self.version = version; self.info = info; self.retain = retain; self.release = release; self.copyDescription = copyDescription }
}
public func CFTreeCreate(_ allocator: CFAllocator!, _ context: UnsafePointer<CFTreeContext>!) -> CFTree! { treeCreate(nil, context).map { CFTree($0, owned: true) } }
public func CFTreeGetContext(_ tree: CFTree!, _ context: UnsafeMutablePointer<CFTreeContext>!) { treeGetContext(tree.raw, context) }
public func CFTreeSetContext(_ tree: CFTree!, _ context: UnsafePointer<CFTreeContext>!) { treeSetContext(tree.raw, context) }
/// The children are handed out as objects of their own, so the function gets `CFTree`s and not pointers.
public func CFTreeApplyFunctionToChildren(_ tree: CFTree!, _ applier: (UnsafeRawPointer?, UnsafeMutableRawPointer?) -> Void, _ context: UnsafeMutableRawPointer!) {
  for i in 0..<CFTreeGetChildCount(tree) { let child = CFTreeGetChildAtIndex(tree, i)!; withExtendedLifetime(child) { applier(Unmanaged.passUnretained(child).toOpaque(), context) } }
}
public func CFTreeSortChildren(_ tree: CFTree!, _ comparator: (UnsafeRawPointer?, UnsafeRawPointer?, UnsafeMutableRawPointer?) -> CFComparisonResult, _ context: UnsafeMutableRawPointer!) {
  let all = (0..<CFTreeGetChildCount(tree)).map { CFTreeGetChildAtIndex(tree, $0)! }
  let sorted = all.sorted { comparator(Unmanaged.passUnretained($0).toOpaque(), Unmanaged.passUnretained($1).toOpaque(), context) == .compareLessThan }
  CFTreeRemoveAllChildren(tree); for child in sorted { CFTreeAppendChild(tree, child) }
}

// MARK: UUIDs, errors, text with values

private typealias Bytes16 = (UInt64, UInt64)
@_silgen_name("CFUUIDCreateFromUUIDBytes") private func uuidCreate(_ a: Raw?, _ low: UInt64, _ high: UInt64) -> UnsafeMutableRawPointer?
@_silgen_name("CFUUIDGetUUIDBytes") private func uuidBytes(_ u: Raw) -> Bytes16
public func CFUUIDCreateFromUUIDBytes(_ allocator: CFAllocator!, _ bytes: CFUUIDBytes) -> CFUUID! { let words = unsafeBitCast(bytes, to: Bytes16.self); return uuidCreate(nil, words.0, words.1).map { CFUUID($0, owned: true) } }
public func CFUUIDGetUUIDBytes(_ uuid: CFUUID!) -> CFUUIDBytes { unsafeBitCast(uuidBytes(uuid.raw), to: CFUUIDBytes.self) }
extension CFUUIDBytes { public init(byte0: UInt8, byte1: UInt8, byte2: UInt8, byte3: UInt8, byte4: UInt8, byte5: UInt8, byte6: UInt8, byte7: UInt8, byte8: UInt8, byte9: UInt8, byte10: UInt8, byte11: UInt8, byte12: UInt8, byte13: UInt8, byte14: UInt8, byte15: UInt8) { self = unsafeBitCast((byte0, byte1, byte2, byte3, byte4, byte5, byte6, byte7, byte8, byte9, byte10, byte11, byte12, byte13, byte14, byte15), to: CFUUIDBytes.self) } }

public func CFErrorCreate(_ allocator: CFAllocator!, _ domain: CFErrorDomain!, _ code: CFIndex, _ userInfo: CFDictionary!) -> CFError! {
  var info: [String: Any] = [:]
  userInfo?.enumerateKeysAndObjects(options: []) { key, value, _ in if let key = key as? String { info[key] = value } }
  return NSError(domain: domain as String, code: code, userInfo: info)
}
public let kCFErrorDomainPOSIX: CFErrorDomain! = "NSPOSIXErrorDomain", kCFErrorDomainOSStatus: CFErrorDomain! = "NSOSStatusErrorDomain", kCFErrorDomainMach: CFErrorDomain! = "NSMachErrorDomain", kCFErrorDomainCocoa: CFErrorDomain! = "NSCocoaErrorDomain"
public func CFStringCreateWithFormatAndArguments(_ allocator: CFAllocator!, _ options: CFDictionary!, _ format: CFString!, _ arguments: CVaListPointer) -> CFString! { NSString(format: format as String, arguments: arguments) }
public func CFStringAppendFormatAndArguments(_ string: CFMutableString!, _ options: CFDictionary!, _ format: CFString!, _ arguments: CVaListPointer) { string.append(NSString(format: format as String, arguments: arguments) as String) }

public let kCFAbsoluteTimeIntervalSince1970: CFTimeInterval = 978_307_200, kCFAbsoluteTimeIntervalSince1904: CFTimeInterval = 3_061_152_000
public let kCFCoreFoundationVersionNumber: Double = 5027.1
public let kCFNumberNaN: CFNumber! = NSNumber(value: Double.nan), kCFNumberNegativeInfinity: CFNumber! = NSNumber(value: -Double.infinity), kCFNumberPositiveInfinity: CFNumber! = NSNumber(value: Double.infinity)
public let kCFCalendarComponentsWrap: CFOptionFlags = 1
public var kCFPropertyListReadCorruptError: CFIndex { 3840 }
public var kCFPropertyListReadUnknownVersionError: CFIndex { 3841 }
public var kCFPropertyListReadStreamError: CFIndex { 3842 }
public var kCFPropertyListWriteStreamError: CFIndex { 3851 }
public var kCFBundleExecutableArchitectureI386: Int { 7 }
public var kCFBundleExecutableArchitecturePPC: Int { 18 }
public var kCFBundleExecutableArchitectureX86_64: Int { 0x1000007 }
public var kCFBundleExecutableArchitecturePPC64: Int { 0x1000012 }
public var kCFBundleExecutableArchitectureARM64: Int { 0x100000c }

/// A date of the Gregorian calendar, for the functions that Apple replaced by CFCalendar in iOS 8.
public struct CFGregorianDate: Sendable { public var year: Int32 = 0, month: Int8 = 0, day: Int8 = 0, hour: Int8 = 0, minute: Int8 = 0, second: Double = 0; public init() {}; public init(year: Int32, month: Int8, day: Int8, hour: Int8, minute: Int8, second: Double) { self.year = year; self.month = month; self.day = day; self.hour = hour; self.minute = minute; self.second = second } }
private func gregorian(_ zone: CFTimeZone?) -> Calendar { var calendar = Calendar(identifier: .gregorian); calendar.timeZone = zone.map { $0 as TimeZone } ?? TimeZone(secondsFromGMT: 0)!; return calendar }
public func CFAbsoluteTimeGetGregorianDate(_ at: CFAbsoluteTime, _ zone: CFTimeZone!) -> CFGregorianDate {
  let parts = gregorian(zone).dateComponents([.year, .month, .day, .hour, .minute, .second], from: Date(timeIntervalSinceReferenceDate: at.rounded(.down)))
  return CFGregorianDate(year: Int32(parts.year!), month: Int8(parts.month!), day: Int8(parts.day!), hour: Int8(parts.hour!), minute: Int8(parts.minute!), second: Double(parts.second!) + at - at.rounded(.down))
}
public func CFGregorianDateGetAbsoluteTime(_ date: CFGregorianDate, _ zone: CFTimeZone!) -> CFAbsoluteTime {
  gregorian(zone).date(from: DateComponents(year: Int(date.year), month: Int(date.month), day: Int(date.day), hour: Int(date.hour), minute: Int(date.minute)))!.timeIntervalSinceReferenceDate + date.second
}

/// libFoundation leaves this one out for the dictionaries that Swift makes.
public func CFDictionaryGetValueIfPresent(_ dictionary: CFDictionary!, _ key: UnsafeRawPointer!, _ value: UnsafeMutablePointer<UnsafeRawPointer?>!) -> Bool {
  guard let found = CFDictionaryGetValue(dictionary, key) else {
    guard CFDictionaryContainsKey(dictionary, key) else { return false }
    value?.pointee = nil; return true
  }
  value?.pointee = found; return true
}

// MARK: Copies

private func own(_ value: AnyObject) -> Bool { String(describing: Swift.type(of: value)).hasPrefix("_NSCF") }
@_silgen_name("CFArrayCreateCopy") private func arrayCopy(_ a: Raw?, _ v: CFArray) -> Raw?
@_silgen_name("CFArrayCreateMutableCopy") private func arrayMutableCopy(_ a: Raw?, _ n: CFIndex, _ v: CFArray) -> Raw?
@_silgen_name("CFSetCreateCopy") private func setCopy(_ a: Raw?, _ v: CFSet) -> Raw?
@_silgen_name("CFSetCreateMutableCopy") private func setMutableCopy(_ a: Raw?, _ n: CFIndex, _ v: CFSet) -> Raw?
@_silgen_name("CFDictionaryCreateCopy") private func dictionaryCopy(_ a: Raw?, _ v: CFDictionary) -> Raw?
@_silgen_name("CFDictionaryCreateMutableCopy") private func dictionaryMutableCopy(_ a: Raw?, _ n: CFIndex, _ v: CFDictionary) -> Raw?
public func CFArrayCreateCopy(_ allocator: CFAllocator!, _ array: CFArray!) -> CFArray! { own(array) ? untouched(arrayCopy(nil, array)) : (array.copy() as! NSArray) }
public func CFArrayCreateMutableCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ array: CFArray!) -> CFMutableArray! { own(array) ? untouched(arrayMutableCopy(nil, capacity, array)) : (array.mutableCopy() as! NSMutableArray) }
public func CFSetCreateCopy(_ allocator: CFAllocator!, _ set: CFSet!) -> CFSet! { own(set) ? untouched(setCopy(nil, set)) : (set.copy() as! NSSet) }
public func CFSetCreateMutableCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ set: CFSet!) -> CFMutableSet! { own(set) ? untouched(setMutableCopy(nil, capacity, set)) : (set.mutableCopy() as! NSMutableSet) }
public func CFDictionaryCreateCopy(_ allocator: CFAllocator!, _ dictionary: CFDictionary!) -> CFDictionary! { own(dictionary) ? untouched(dictionaryCopy(nil, dictionary)) : (dictionary.copy() as! NSDictionary) }
public func CFDictionaryCreateMutableCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ dictionary: CFDictionary!) -> CFMutableDictionary! { own(dictionary) ? untouched(dictionaryMutableCopy(nil, capacity, dictionary)) : (dictionary.mutableCopy() as! NSMutableDictionary) }
