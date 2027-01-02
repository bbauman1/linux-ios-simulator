// The Core Foundation functions that apps use most, on GNUstep's classes. The types and constants come from frameworks/Sources/CoreFoundation, whose
// own functions call the C library in stock Swift's Foundation, which isn't here.
// Collections made without Core Foundation's own callbacks can hold plain pointers, which are boxed: see CFCollections.swift.
// What Create and Copy functions give is managed by Swift.

func _object(_ p: UnsafeRawPointer?) -> AnyObject { Unmanaged<AnyObject>.fromOpaque(p!).takeUnretainedValue() }
func _pointer(_ x: Any?) -> UnsafeRawPointer? { x.flatMap { let x = $0 as AnyObject; return x is _Plain ? (x as! _Plain).pointer : UnsafeRawPointer(Unmanaged.passUnretained(x).toOpaque()) } }
private func ns(_ r: CFRange) -> NSRange { NSRange(location: r.location, length: r.length) }
private func cf(_ r: NSRange) -> CFRange { r.location == NSNotFound ? CFRange(location: kCFNotFound, length: 0) : CFRange(location: r.location, length: r.length) }
private func order(_ r: ComparisonResult) -> CFComparisonResult { CFComparisonResult(rawValue: r.rawValue)! }
private typealias Values = UnsafeMutablePointer<UnsafeRawPointer?>

public typealias CFUUID = NSUUID
public func CFHash(_ value: CFTypeRef!) -> CFHashCode { CFHashCode(bitPattern: (value as? NSObject)?.hash ?? 0) }
public func CFSetGetTypeID() -> CFTypeID { 17 }
public func CFCharacterSetGetTypeID() -> CFTypeID { 33 }
public func CFLocaleGetTypeID() -> CFTypeID { 35 }
public func CFCalendarGetTypeID() -> CFTypeID { 36 }
public func CFUUIDGetTypeID() -> CFTypeID { 38 }
public func CFTimeZoneGetTypeID() -> CFTypeID { 43 }

// MARK: Arrays
public func CFArrayCreate(_ allocator: CFAllocator!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!, _ count: CFIndex, _ callbacks: UnsafePointer<CFArrayCallBacks>!) -> CFArray! {
  let made = CFArrayCreateMutable(nil, 0, callbacks)!; for i in 0..<count { made.add(_value(values[i], made)) }; return _asPlain(made, made.copy() as! NSArray)
}
public func CFArrayCreateMutable(_ allocator: CFAllocator!, _ capacity: CFIndex, _ callbacks: UnsafePointer<CFArrayCallBacks>!) -> CFMutableArray! { let made = NSMutableArray(); if let callbacks { _mark(made, .init(callbacks.pointee)) } else { _mark(made, .none) }; return made }
public func CFArrayCreateCopy(_ allocator: CFAllocator!, _ array: CFArray!) -> CFArray! { _asPlain(array, array.copy() as! NSArray) }
public func CFArrayCreateMutableCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ array: CFArray!) -> CFMutableArray! { _asPlain(array, array.mutableCopy() as! NSMutableArray) }
/// The pointer is valid as long as the array is alive and not changed.
public func CFArrayGetValueAtIndex(_ array: CFArray!, _ index: CFIndex) -> UnsafeRawPointer! { _pointer(array.object(at: index)) }
public func CFArrayGetValues(_ array: CFArray!, _ range: CFRange, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!) { for i in 0..<range.length { values[i] = _pointer(array.object(at: range.location + i)) } }
private func places(_ array: NSArray, _ range: CFRange, _ value: UnsafeRawPointer?) -> [Int] {
  let wanted = _value(value, array); return (range.location..<(range.location + range.length)).filter { let own = array.object(at: $0) as AnyObject; return own === wanted || own.isEqual(wanted) }
}
public func CFArrayContainsValue(_ array: CFArray!, _ range: CFRange, _ value: UnsafeRawPointer!) -> Bool { !places(array, range, value).isEmpty }
public func CFArrayGetCountOfValue(_ array: CFArray!, _ range: CFRange, _ value: UnsafeRawPointer!) -> CFIndex { places(array, range, value).count }
public func CFArrayGetFirstIndexOfValue(_ array: CFArray!, _ range: CFRange, _ value: UnsafeRawPointer!) -> CFIndex { places(array, range, value).first ?? kCFNotFound }
public func CFArrayGetLastIndexOfValue(_ array: CFArray!, _ range: CFRange, _ value: UnsafeRawPointer!) -> CFIndex { places(array, range, value).last ?? kCFNotFound }
public func CFArrayAppendValue(_ array: CFMutableArray!, _ value: UnsafeRawPointer!) { array.add(_value(value, array)) }
public func CFArrayAppendArray(_ array: CFMutableArray!, _ other: CFArray!, _ range: CFRange) { for i in 0..<range.length { array.add(other.object(at: range.location + i)) } }
public func CFArrayInsertValueAtIndex(_ array: CFMutableArray!, _ index: CFIndex, _ value: UnsafeRawPointer!) { array.insert(_value(value, array), at: index) }
public func CFArraySetValueAtIndex(_ array: CFMutableArray!, _ index: CFIndex, _ value: UnsafeRawPointer!) { if index == array.count { array.add(_value(value, array)) } else { array.replaceObject(at: index, with: _value(value, array)) } }
public func CFArrayRemoveValueAtIndex(_ array: CFMutableArray!, _ index: CFIndex) { array.removeObject(at: index) }
public func CFArrayRemoveAllValues(_ array: CFMutableArray!) { array.removeAllObjects() }
public func CFArrayExchangeValuesAtIndices(_ array: CFMutableArray!, _ a: CFIndex, _ b: CFIndex) { array.exchangeObject(at: a, withObjectAt: b) }
public func CFArrayReplaceValues(_ array: CFMutableArray!, _ range: CFRange, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!, _ count: CFIndex) {
  let new = (0..<count).map { _value(values[$0], array) }  // before any of them goes with the old ones
  for _ in 0..<range.length { array.removeObject(at: range.location) }; for (i, value) in new.enumerated() { array.insert(value, at: range.location + i) }
}
public func CFArrayApplyFunction(_ array: CFArray!, _ range: CFRange, _ applier: CFArrayApplierFunction!, _ context: UnsafeMutableRawPointer!) { for i in 0..<range.length { applier(_pointer(array.object(at: range.location + i)), context) } }
public func CFArraySortValues(_ array: CFMutableArray!, _ range: CFRange, _ comparator: CFComparatorFunction!, _ context: UnsafeMutableRawPointer!) {
  let own = (0..<range.length).map { array.object(at: range.location + $0) as AnyObject }.sorted { comparator(_pointer($0), _pointer($1), context) < 0 }
  for (i, value) in own.enumerated() { array.replaceObject(at: range.location + i, with: value) }
}
public func CFArrayBSearchValues(_ array: CFArray!, _ range: CFRange, _ value: UnsafeRawPointer!, _ comparator: CFComparatorFunction!, _ context: UnsafeMutableRawPointer!) -> CFIndex {
  var low = range.location, high = range.location + range.length
  while low < high { let middle = (low + high) / 2; if comparator(_pointer(array.object(at: middle)), value, context) < 0 { low = middle + 1 } else { high = middle } }
  return low
}

// MARK: Dictionaries
public func CFDictionaryCreate(_ allocator: CFAllocator!, _ keys: UnsafeMutablePointer<UnsafeRawPointer?>!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!, _ count: CFIndex,
                               _ keyCallbacks: UnsafePointer<CFDictionaryKeyCallBacks>!, _ valueCallbacks: UnsafePointer<CFDictionaryValueCallBacks>!) -> CFDictionary! {
  let made = CFDictionaryCreateMutable(nil, 0, keyCallbacks, valueCallbacks)!; for i in 0..<count { CFDictionaryAddValue(made, keys[i], values[i]) }; return _asPlain(made, made.copy() as! NSDictionary)
}
public func CFDictionaryCreateMutable(_ allocator: CFAllocator!, _ capacity: CFIndex, _ keyCallbacks: UnsafePointer<CFDictionaryKeyCallBacks>!, _ valueCallbacks: UnsafePointer<CFDictionaryValueCallBacks>!) -> CFMutableDictionary! {
  let made = NSMutableDictionary(); _mark(made, valueCallbacks.map { .init($0.pointee) } ?? .none); _mark(made, keyCallbacks.map { .init($0.pointee) } ?? .none, keys: true); return made
}
public func CFDictionaryCreateCopy(_ allocator: CFAllocator!, _ dictionary: CFDictionary!) -> CFDictionary! { _asPlain(dictionary, dictionary.copy() as! NSDictionary) }
public func CFDictionaryCreateMutableCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ dictionary: CFDictionary!) -> CFMutableDictionary! { _asPlain(dictionary, dictionary.mutableCopy() as! NSMutableDictionary) }
public func CFDictionaryGetValue(_ dictionary: CFDictionary!, _ key: UnsafeRawPointer!) -> UnsafeRawPointer! { _pointer(dictionary.object(forKey: _value(key, dictionary, keys: true))) }
public func CFDictionaryGetValueIfPresent(_ dictionary: CFDictionary!, _ key: UnsafeRawPointer!, _ value: UnsafeMutablePointer<UnsafeRawPointer?>!) -> Bool {
  guard let found = CFDictionaryGetValue(dictionary, key) else { return false }
  value?.pointee = found; return true
}
public func CFDictionaryContainsKey(_ dictionary: CFDictionary!, _ key: UnsafeRawPointer!) -> Bool { dictionary.object(forKey: _value(key, dictionary, keys: true)) != nil }
public func CFDictionaryContainsValue(_ dictionary: CFDictionary!, _ value: UnsafeRawPointer!) -> Bool { CFDictionaryGetCountOfValue(dictionary, value) > 0 }
public func CFDictionaryGetCountOfKey(_ dictionary: CFDictionary!, _ key: UnsafeRawPointer!) -> CFIndex { CFDictionaryContainsKey(dictionary, key) ? 1 : 0 }
public func CFDictionaryGetCountOfValue(_ dictionary: CFDictionary!, _ value: UnsafeRawPointer!) -> CFIndex {
  let wanted = _value(value, dictionary); var count = 0; dictionary.enumerateKeysAndObjects(options: []) { _, own, _ in if (own as AnyObject).isEqual(wanted) { count += 1 } }; return count
}
public func CFDictionaryGetKeysAndValues(_ dictionary: CFDictionary!, _ keys: UnsafeMutablePointer<UnsafeRawPointer?>!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!) {
  var i = 0; dictionary.enumerateKeysAndObjects(options: []) { key, value, _ in keys?[i] = _pointer(key); values?[i] = _pointer(value); i += 1 }
}
public func CFDictionaryApplyFunction(_ dictionary: CFDictionary!, _ applier: CFDictionaryApplierFunction!, _ context: UnsafeMutableRawPointer!) {
  dictionary.enumerateKeysAndObjects(options: []) { key, value, _ in applier(_pointer(key), _pointer(value), context) }
}
public func CFDictionarySetValue(_ dictionary: CFMutableDictionary!, _ key: UnsafeRawPointer!, _ value: UnsafeRawPointer!) { dictionary.setObject(_value(value, dictionary), forKey: _value(key, dictionary, keys: true) as! any NSCopying) }
public func CFDictionaryAddValue(_ dictionary: CFMutableDictionary!, _ key: UnsafeRawPointer!, _ value: UnsafeRawPointer!) { if !CFDictionaryContainsKey(dictionary, key) { CFDictionarySetValue(dictionary, key, value) } }
public func CFDictionaryReplaceValue(_ dictionary: CFMutableDictionary!, _ key: UnsafeRawPointer!, _ value: UnsafeRawPointer!) { if CFDictionaryContainsKey(dictionary, key) { CFDictionarySetValue(dictionary, key, value) } }
public func CFDictionaryRemoveValue(_ dictionary: CFMutableDictionary!, _ key: UnsafeRawPointer!) { dictionary.removeObject(forKey: _value(key, dictionary, keys: true)) }
public func CFDictionaryRemoveAllValues(_ dictionary: CFMutableDictionary!) { dictionary.removeAllObjects() }

// MARK: Sets
public func CFSetCreate(_ allocator: CFAllocator!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!, _ count: CFIndex, _ callbacks: UnsafePointer<CFSetCallBacks>!) -> CFSet! {
  let made = CFSetCreateMutable(nil, 0, callbacks)!; for i in 0..<count { made.add(_value(values[i], made)) }; return _asPlain(made, made.copy() as! NSSet)
}
public func CFSetCreateMutable(_ allocator: CFAllocator!, _ capacity: CFIndex, _ callbacks: UnsafePointer<CFSetCallBacks>!) -> CFMutableSet! { let made = NSMutableSet(); _mark(made, callbacks.map { .init($0.pointee) } ?? .none); return made }
public func CFSetCreateCopy(_ allocator: CFAllocator!, _ set: CFSet!) -> CFSet! { _asPlain(set, set.copy() as! NSSet) }
public func CFSetCreateMutableCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ set: CFSet!) -> CFMutableSet! { _asPlain(set, set.mutableCopy() as! NSMutableSet) }
public func CFSetGetCount(_ set: CFSet!) -> CFIndex { set.count }
public func CFSetGetValue(_ set: CFSet!, _ value: UnsafeRawPointer!) -> UnsafeRawPointer! { _pointer(set.member(_value(value, set))) }
public func CFSetGetValueIfPresent(_ set: CFSet!, _ value: UnsafeRawPointer!, _ found: UnsafeMutablePointer<UnsafeRawPointer?>!) -> Bool { guard let own = CFSetGetValue(set, value) else { return false }; found?.pointee = own; return true }
public func CFSetContainsValue(_ set: CFSet!, _ value: UnsafeRawPointer!) -> Bool { set.member(_value(value, set)) != nil }
public func CFSetGetCountOfValue(_ set: CFSet!, _ value: UnsafeRawPointer!) -> CFIndex { CFSetContainsValue(set, value) ? 1 : 0 }
public func CFSetGetValues(_ set: CFSet!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!) { for (i, value) in (set.allObjects as NSArray).enumerated() { values[i] = _pointer(value) } }
public func CFSetApplyFunction(_ set: CFSet!, _ applier: CFSetApplierFunction!, _ context: UnsafeMutableRawPointer!) { for value in set.allObjects as NSArray { applier(_pointer(value), context) } }
public func CFSetAddValue(_ set: CFMutableSet!, _ value: UnsafeRawPointer!) { set.add(_value(value, set)) }
public func CFSetSetValue(_ set: CFMutableSet!, _ value: UnsafeRawPointer!) { let new = _value(value, set); set.remove(new); set.add(new) }
public func CFSetReplaceValue(_ set: CFMutableSet!, _ value: UnsafeRawPointer!) { if CFSetContainsValue(set, value) { CFSetSetValue(set, value) } }
public func CFSetRemoveValue(_ set: CFMutableSet!, _ value: UnsafeRawPointer!) { set.remove(_value(value, set)) }
public func CFSetRemoveAllValues(_ set: CFMutableSet!) { set.removeAllObjects() }

// MARK: Data
public func CFDataCreate(_ allocator: CFAllocator!, _ bytes: UnsafePointer<UInt8>!, _ length: CFIndex) -> CFData! { bytes.map { NSData(bytes: $0, length: length) } ?? NSData() }
public func CFDataCreateCopy(_ allocator: CFAllocator!, _ data: CFData!) -> CFData! { (data.copy() as! NSData) }
public func CFDataCreateMutableCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ data: CFData!) -> CFMutableData! { (data.mutableCopy() as! NSMutableData) }
public func CFDataGetBytes(_ data: CFData!, _ range: CFRange, _ buffer: UnsafeMutablePointer<UInt8>!) { data.getBytes(buffer, range: ns(range)) }
public func CFDataGetMutableBytePtr(_ data: CFMutableData!) -> UnsafeMutablePointer<UInt8>! { data.mutableBytes.assumingMemoryBound(to: UInt8.self) }
public func CFDataAppendBytes(_ data: CFMutableData!, _ bytes: UnsafePointer<UInt8>!, _ length: CFIndex) { data.append(bytes, length: length) }
public func CFDataSetLength(_ data: CFMutableData!, _ length: CFIndex) { data.length = length }
public func CFDataIncreaseLength(_ data: CFMutableData!, _ extra: CFIndex) { data.length += extra }
public func CFDataReplaceBytes(_ data: CFMutableData!, _ range: CFRange, _ bytes: UnsafePointer<UInt8>!, _ length: CFIndex) { data.replaceBytes(in: ns(range), withBytes: bytes, length: length) }
public func CFDataDeleteBytes(_ data: CFMutableData!, _ range: CFRange) { data.replaceBytes(in: ns(range), withBytes: nil, length: 0) }
public func CFDataFind(_ data: CFData!, _ part: CFData!, _ range: CFRange, _ flags: CFDataSearchFlags) -> CFRange {
  let all = data as Data, start = all.startIndex + range.location
  var options: Data.SearchOptions = []; if flags.contains(.backwards) { options.insert(.backwards) }; if flags.contains(.anchored) { options.insert(.anchored) }
  return all.range(of: part as Data, options: options, in: start..<(start + range.length)).map { CFRange(location: $0.lowerBound - all.startIndex, length: $0.count) } ?? CFRange(location: kCFNotFound, length: 0)
}

// MARK: Numbers and dates
public func CFBooleanGetValue(_ value: CFBoolean!) -> Bool { value.boolValue }
public func CFNumberCreate(_ allocator: CFAllocator!, _ type: CFNumberType, _ p: UnsafeRawPointer!) -> CFNumber! {
  switch type {
  case .sInt8Type, .charType: NSNumber(value: Int32(p.load(as: Int8.self)))
  case .sInt16Type, .shortType: NSNumber(value: p.loadUnaligned(as: Int16.self))
  case .sInt32Type, .intType: NSNumber(value: p.loadUnaligned(as: Int32.self))
  case .float32Type, .floatType: NSNumber(value: p.loadUnaligned(as: Float.self))
  case .float64Type, .doubleType, .cgFloatType: NSNumber(value: p.loadUnaligned(as: Double.self))
  default: NSNumber(value: p.loadUnaligned(as: Int.self))
  }
}
public func CFNumberGetType(_ number: CFNumber!) -> CFNumberType {
  switch String(cString: number.objCType) { case "c", "B": .sInt8Type; case "C", "s": .sInt16Type; case "S", "i": .sInt32Type; case "f": .float32Type; case "d": .float64Type; default: .sInt64Type }
}
private func size(_ type: CFNumberType) -> Int { switch type { case .sInt8Type, .charType: 1; case .sInt16Type, .shortType: 2; case .sInt32Type, .intType, .float32Type, .floatType: 4; default: 8 } }
public func CFNumberGetByteSize(_ number: CFNumber!) -> CFIndex { size(CFNumberGetType(number)) }
public func CFNumberIsFloatType(_ number: CFNumber!) -> Bool { ["f", "d"].contains(String(cString: number.objCType)) }
/// False if the number doesn't fit, as on Apple's systems. What comes nearest is stored then too.
@discardableResult public func CFNumberGetValue(_ number: CFNumber!, _ type: CFNumberType, _ p: UnsafeMutableRawPointer!) -> Bool {
  func whole<T: FixedWidthInteger>(_: T.Type) -> Bool {
    if CFNumberIsFloatType(number) { let value = number.doubleValue; p.storeBytes(of: value.isNaN ? 0 : value >= Double(T.max) ? T.max : value <= Double(T.min) ? T.min : T(value), as: T.self); return T(exactly: value) != nil }
    let value = number.int64Value; p.storeBytes(of: T(truncatingIfNeeded: value), as: T.self); return T(exactly: value) != nil
  }
  switch type {
  case .sInt8Type, .charType: return whole(Int8.self)
  case .sInt16Type, .shortType: return whole(Int16.self)
  case .sInt32Type, .intType: return whole(Int32.self)
  case .float32Type, .floatType: p.storeBytes(of: number.floatValue, as: Float.self); return Double(number.floatValue) == number.doubleValue
  case .float64Type, .doubleType, .cgFloatType: p.storeBytes(of: number.doubleValue, as: Double.self); return CFNumberIsFloatType(number) || Int64(exactly: number.doubleValue) == number.int64Value
  default: return whole(Int.self)
  }
}
public func CFNumberCompare(_ a: CFNumber!, _ b: CFNumber!, _ context: UnsafeMutableRawPointer!) -> CFComparisonResult { order(a.compare(b)) }
public func CFDateCreate(_ allocator: CFAllocator!, _ at: CFAbsoluteTime) -> CFDate! { NSDate(timeIntervalSinceReferenceDate: at) }
public func CFDateGetAbsoluteTime(_ date: CFDate!) -> CFAbsoluteTime { date.timeIntervalSinceReferenceDate }
public func CFDateGetTimeIntervalSinceDate(_ a: CFDate!, _ b: CFDate!) -> CFTimeInterval { CFDateGetAbsoluteTime(a) - CFDateGetAbsoluteTime(b) }
public func CFDateCompare(_ a: CFDate!, _ b: CFDate!, _ context: UnsafeMutableRawPointer!) -> CFComparisonResult { let x = CFDateGetAbsoluteTime(a), y = CFDateGetAbsoluteTime(b); return x < y ? .compareLessThan : x > y ? .compareGreaterThan : .compareEqualTo }

// MARK: Text
private func encoding(_ e: CFStringEncoding) -> String.Encoding { String.Encoding(rawValue: UInt(CFStringConvertEncodingToNSStringEncoding(e))) }
private func options(_ f: CFStringCompareFlags) -> NSString.CompareOptions { NSString.CompareOptions(rawValue: UInt(f.rawValue & ~48)) }
private func whole(_ s: NSString) -> CFRange { CFRange(location: 0, length: s.length) }
public func CFStringGetLength(_ s: CFString!) -> CFIndex { s.length }
public func CFStringGetCharacterAtIndex(_ s: CFString!, _ i: CFIndex) -> UniChar { s.character(at: i) }
public func CFStringGetCharacters(_ s: CFString!, _ range: CFRange, _ buffer: UnsafeMutablePointer<UniChar>!) { s.getCharacters(buffer, range: ns(range)) }
/// Nothing here keeps text as plain characters, and callers have to expect nil.
public func CFStringGetCharactersPtr(_ s: CFString!) -> UnsafePointer<UniChar>! { nil }
public func CFStringGetCStringPtr(_ s: CFString!, _ e: CFStringEncoding) -> UnsafePointer<CChar>! { nil }
public func CFStringGetCString(_ s: CFString!, _ buffer: UnsafeMutablePointer<CChar>!, _ size: CFIndex, _ e: CFStringEncoding) -> Bool {
  guard let data = (s as String).data(using: encoding(e)), data.count < size else { return false }
  for (i, byte) in data.enumerated() { buffer[i] = CChar(bitPattern: byte) }; buffer[data.count] = 0; return true
}
public func CFStringGetBytes(_ s: CFString!, _ range: CFRange, _ e: CFStringEncoding, _ loss: UInt8, _ external: Bool, _ buffer: UnsafeMutablePointer<UInt8>!, _ size: CFIndex, _ used: UnsafeMutablePointer<CFIndex>!) -> CFIndex {
  // UTF-16 and UTF-32 without a byte order get this machine's. A mark comes once, and only for text that leaves the app.
  var e = encoding(e), at = range.location, count = 0; let end = range.location + range.length, wide = e == .utf16 ? 2 : e == .utf32 ? 4 : 0
  if wide > 0 {
    e = wide == 2 ? .utf16LittleEndian : .utf32LittleEndian
    if external, buffer == nil || size >= wide { if let buffer { for i in 0..<wide { buffer[i] = i == 0 ? 0xFF : i == 1 ? 0xFE : 0 } }; count = wide }
  }
  while at < end {
    let one = s.rangeOfComposedCharacterSequence(at: at), part = s.substring(with: NSRange(location: at, length: min(NSMaxRange(one), end) - at))
    guard let data = part.data(using: e) ?? (loss != 0 ? Data([loss]) : nil), buffer == nil || count + data.count <= size else { break }
    if let buffer { for (i, byte) in data.enumerated() { buffer[count + i] = byte } }
    count += data.count; at += part.utf16.count
  }
  used?.pointee = count; return at - range.location
}
public func CFStringGetMaximumSizeForEncoding(_ length: CFIndex, _ e: CFStringEncoding) -> CFIndex { switch encoding(e) { case .utf8: length * 3; case .utf16, .utf16BigEndian, .utf16LittleEndian: length * 2 + 2; case .utf32, .utf32BigEndian, .utf32LittleEndian: length * 4 + 4; default: length } }
public func CFStringGetMaximumSizeOfFileSystemRepresentation(_ s: CFString!) -> CFIndex { s.length * 3 + 1 }
public func CFStringGetFileSystemRepresentation(_ s: CFString!, _ buffer: UnsafeMutablePointer<CChar>!, _ size: CFIndex) -> Bool { CFStringGetCString(s, buffer, size, CFStringConvertNSStringEncodingToEncoding(4)) }
public func CFStringGetIntValue(_ s: CFString!) -> Int32 { s.intValue }
public func CFStringGetDoubleValue(_ s: CFString!) -> Double { s.doubleValue }
public func CFStringGetSystemEncoding() -> CFStringEncoding { 0 }
public func CFStringGetFastestEncoding(_ s: CFString!) -> CFStringEncoding { CFStringGetSmallestEncoding(s) }
public func CFStringGetSmallestEncoding(_ s: CFString!) -> CFStringEncoding { (s as String).utf8.allSatisfy { $0 < 128 } ? 0x0600 : 0x0100 }
public func CFStringHasPrefix(_ s: CFString!, _ prefix: CFString!) -> Bool { s.hasPrefix(prefix as String) }
public func CFStringHasSuffix(_ s: CFString!, _ suffix: CFString!) -> Bool { s.hasSuffix(suffix as String) }
public func CFStringGetRangeOfComposedCharactersAtIndex(_ s: CFString!, _ i: CFIndex) -> CFRange { cf(s.rangeOfComposedCharacterSequence(at: i)) }
public func CFStringGetLineBounds(_ s: CFString!, _ range: CFRange, _ start: UnsafeMutablePointer<CFIndex>!, _ end: UnsafeMutablePointer<CFIndex>!, _ contentsEnd: UnsafeMutablePointer<CFIndex>!) {
  var a = 0, b = 0, c = 0; s.getLineStart(&a, end: &b, contentsEnd: &c, for: ns(range)); start?.pointee = CFIndex(a); end?.pointee = CFIndex(b); contentsEnd?.pointee = CFIndex(c)
}
public func CFStringGetParagraphBounds(_ s: CFString!, _ range: CFRange, _ start: UnsafeMutablePointer<CFIndex>!, _ end: UnsafeMutablePointer<CFIndex>!, _ contentsEnd: UnsafeMutablePointer<CFIndex>!) { CFStringGetLineBounds(s, range, start, end, contentsEnd) }

public func CFStringCreateCopy(_ allocator: CFAllocator!, _ s: CFString!) -> CFString! { (s.copy() as! NSString) }
public func CFStringCreateMutable(_ allocator: CFAllocator!, _ capacity: CFIndex) -> CFMutableString! { NSMutableString() }
public func CFStringCreateMutableCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ s: CFString!) -> CFMutableString! { (s.mutableCopy() as! NSMutableString) }
public func CFStringCreateWithCString(_ allocator: CFAllocator!, _ text: UnsafePointer<CChar>!, _ e: CFStringEncoding) -> CFString! { String(data: Data(bytes: text, count: strlen(text)), encoding: encoding(e)).map { $0 as NSString } }
public func CFStringCreateWithBytes(_ allocator: CFAllocator!, _ bytes: UnsafePointer<UInt8>!, _ length: CFIndex, _ e: CFStringEncoding, _ external: Bool) -> CFString! { String(data: bytes.map { Data(bytes: $0, count: length) } ?? Data(), encoding: encoding(e)).map { $0 as NSString } }
public func CFStringCreateWithCharacters(_ allocator: CFAllocator!, _ characters: UnsafePointer<UniChar>!, _ length: CFIndex) -> CFString! { NSString(characters: characters, length: length) }
public func CFStringCreateWithSubstring(_ allocator: CFAllocator!, _ s: CFString!, _ range: CFRange) -> CFString! { s.substring(with: ns(range)) as NSString }
public func CFStringCreateWithFileSystemRepresentation(_ allocator: CFAllocator!, _ text: UnsafePointer<CChar>!) -> CFString! { String(cString: text) as NSString }
public func CFStringCreateWithFormatAndArguments(_ allocator: CFAllocator!, _ options: CFDictionary!, _ format: CFString!, _ arguments: CVaListPointer) -> CFString! { NSString(format: format as String, arguments: arguments) }
public func CFStringCreateExternalRepresentation(_ allocator: CFAllocator!, _ s: CFString!, _ e: CFStringEncoding, _ loss: UInt8) -> CFData! { (s as String).data(using: encoding(e), allowLossyConversion: loss != 0).map { $0 as NSData } }
public func CFStringCreateFromExternalRepresentation(_ allocator: CFAllocator!, _ data: CFData!, _ e: CFStringEncoding) -> CFString! { String(data: data as Data, encoding: encoding(e)).map { $0 as NSString } }
public func CFStringCreateArrayBySeparatingStrings(_ allocator: CFAllocator!, _ s: CFString!, _ separator: CFString!) -> CFArray! { (s as String).components(separatedBy: separator as String) as NSArray }
public func CFStringCreateByCombiningStrings(_ allocator: CFAllocator!, _ array: CFArray!, _ separator: CFString!) -> CFString! { array.componentsJoined(by: separator as String) as NSString }

public func CFStringCompare(_ a: CFString!, _ b: CFString!, _ flags: CFStringCompareFlags) -> CFComparisonResult { CFStringCompareWithOptions(a, b, whole(a), flags) }
public func CFStringCompareWithOptions(_ a: CFString!, _ b: CFString!, _ range: CFRange, _ flags: CFStringCompareFlags) -> CFComparisonResult { CFStringCompareWithOptionsAndLocale(a, b, range, flags, nil) }
public func CFStringCompareWithOptionsAndLocale(_ a: CFString!, _ b: CFString!, _ range: CFRange, _ flags: CFStringCompareFlags, _ locale: CFLocale!) -> CFComparisonResult {
  if flags.contains(.compareLocalized) { return order(a.compare(b as String, options: options(flags), range: ns(range), locale: locale.map { $0 as Locale } ?? Locale.current)) }
  return order(a.compare(b as String, options: options(flags), range: ns(range)))
}
public func CFStringFind(_ s: CFString!, _ part: CFString!, _ flags: CFStringCompareFlags) -> CFRange { cf(s.range(of: part as String, options: options(flags))) }
public func CFStringFindWithOptions(_ s: CFString!, _ part: CFString!, _ range: CFRange, _ flags: CFStringCompareFlags, _ result: UnsafeMutablePointer<CFRange>!) -> Bool {
  let found = s.range(of: part as String, options: options(flags), range: ns(range)); if found.location != NSNotFound { result?.pointee = cf(found) }; return found.location != NSNotFound
}
public func CFStringFindWithOptionsAndLocale(_ s: CFString!, _ part: CFString!, _ range: CFRange, _ flags: CFStringCompareFlags, _ locale: CFLocale!, _ result: UnsafeMutablePointer<CFRange>!) -> Bool { CFStringFindWithOptions(s, part, range, flags, result) }
public func CFStringFindCharacterFromSet(_ s: CFString!, _ set: CFCharacterSet!, _ range: CFRange, _ flags: CFStringCompareFlags, _ result: UnsafeMutablePointer<CFRange>!) -> Bool {
  let found = s.rangeOfCharacter(from: set as CharacterSet, options: options(flags), range: ns(range)); if found.location != NSNotFound { result?.pointee = cf(found) }; return found.location != NSNotFound
}
public func CFStringCreateArrayWithFindResults(_ allocator: CFAllocator!, _ s: CFString!, _ part: CFString!, _ range: CFRange, _ flags: CFStringCompareFlags) -> CFArray! {
  let made = NSMutableArray(); var left = range, found = CFRange()
  while left.length > 0, CFStringFindWithOptions(s, part, left, flags, &found) {
    made.add(NSData(bytes: &found, length: MemoryLayout<CFRange>.size)); let end = left.location + left.length
    left = flags.contains(.compareBackwards) ? CFRange(location: left.location, length: found.location - left.location) : CFRange(location: found.location + max(found.length, 1), length: end - found.location - max(found.length, 1))
  }
  return made.count == 0 ? nil : made
}

public func CFStringAppend(_ s: CFMutableString!, _ other: CFString!) { s.append(other as String) }
public func CFStringAppendCString(_ s: CFMutableString!, _ text: UnsafePointer<CChar>!, _ e: CFStringEncoding) { if let more = CFStringCreateWithCString(nil, text, e) { s.append(more as String) } }
public func CFStringAppendCharacters(_ s: CFMutableString!, _ characters: UnsafePointer<UniChar>!, _ count: CFIndex) { s.append(NSString(characters: characters, length: count) as String) }
public func CFStringAppendFormatAndArguments(_ s: CFMutableString!, _ options: CFDictionary!, _ format: CFString!, _ arguments: CVaListPointer) { s.append(NSString(format: format as String, arguments: arguments) as String) }
public func CFStringInsert(_ s: CFMutableString!, _ i: CFIndex, _ other: CFString!) { s.insert(other as String, at: i) }
public func CFStringDelete(_ s: CFMutableString!, _ range: CFRange) { s.deleteCharacters(in: ns(range)) }
public func CFStringReplace(_ s: CFMutableString!, _ range: CFRange, _ other: CFString!) { s.replaceCharacters(in: ns(range), with: other as String) }
public func CFStringReplaceAll(_ s: CFMutableString!, _ other: CFString!) { s.setString(other as String) }
public func CFStringFindAndReplace(_ s: CFMutableString!, _ part: CFString!, _ new: CFString!, _ range: CFRange, _ flags: CFStringCompareFlags) -> CFIndex { CFIndex(s.replaceOccurrences(of: part as String, with: new as String, options: options(flags), range: ns(range))) }
public func CFStringTrim(_ s: CFMutableString!, _ part: CFString!) {
  while part.length > 0, s.hasPrefix(part as String) { s.deleteCharacters(in: NSRange(location: 0, length: part.length)) }
  while part.length > 0, s.hasSuffix(part as String) { s.deleteCharacters(in: NSRange(location: s.length - part.length, length: part.length)) }
}
public func CFStringTrimWhitespace(_ s: CFMutableString!) { s.setString((s as String).trimmingCharacters(in: .whitespacesAndNewlines)) }
public func CFStringPad(_ s: CFMutableString!, _ pad: CFString!, _ length: CFIndex, _ start: CFIndex) {
  if s.length > length { s.deleteCharacters(in: NSRange(location: length, length: s.length - length)) }
  else if let pad, pad.length > 0 { var i = start; while s.length < length { s.append(pad.substring(with: NSRange(location: i % pad.length, length: 1))); i += 1 } }
}
public func CFStringLowercase(_ s: CFMutableString!, _ locale: CFLocale!) { s.setString((s as String).lowercased(with: locale.map { $0 as Locale })) }
public func CFStringUppercase(_ s: CFMutableString!, _ locale: CFLocale!) { s.setString((s as String).uppercased(with: locale.map { $0 as Locale })) }
public func CFStringCapitalize(_ s: CFMutableString!, _ locale: CFLocale!) { s.setString((s as String).capitalized(with: locale.map { $0 as Locale })) }
public func CFStringFold(_ s: CFMutableString!, _ flags: CFStringCompareFlags, _ locale: CFLocale!) { s.setString((s as String).folding(options: options(flags), locale: locale.map { $0 as Locale })) }
public func CFStringNormalize(_ s: CFMutableString!, _ form: CFStringNormalizationForm) {
  let text = s as NSString
  let made = switch form { case .D: text.decomposedStringWithCanonicalMapping; case .KD: text.decomposedStringWithCompatibilityMapping; case .C: text.precomposedStringWithCanonicalMapping; case .KC: text.precomposedStringWithCompatibilityMapping }
  s.setString(made)
}

// MARK: Sets of characters
public func CFCharacterSetGetPredefined(_ which: CFCharacterSetPredefinedSet) -> CFCharacterSet! {
  let set: CharacterSet = switch which {
  case .control: .controlCharacters; case .whitespace: .whitespaces; case .whitespaceAndNewline: .whitespacesAndNewlines; case .decimalDigit: .decimalDigits; case .letter: .letters
  case .lowercaseLetter: .lowercaseLetters; case .uppercaseLetter: .uppercaseLetters; case .nonBase: .nonBaseCharacters; case .decomposable: .decomposables; case .alphaNumeric: .alphanumerics
  case .punctuation: .punctuationCharacters; case .illegal: .illegalCharacters; case .capitalizedLetter: .capitalizedLetters; case .symbol: .symbols; case .newline: .newlines }
  return set as NSCharacterSet
}
public func CFCharacterSetCreateWithCharactersInString(_ allocator: CFAllocator!, _ s: CFString!) -> CFCharacterSet! { CharacterSet(charactersIn: s as String) as NSCharacterSet }
public func CFCharacterSetCreateWithCharactersInRange(_ allocator: CFAllocator!, _ range: CFRange) -> CFCharacterSet! { NSCharacterSet(range: ns(range)) }
public func CFCharacterSetCreateCopy(_ allocator: CFAllocator!, _ set: CFCharacterSet!) -> CFCharacterSet! { (set.copy() as! NSCharacterSet) }
public func CFCharacterSetCreateInvertedSet(_ allocator: CFAllocator!, _ set: CFCharacterSet!) -> CFCharacterSet! { (set as CharacterSet).inverted as NSCharacterSet }
public func CFCharacterSetCreateMutable(_ allocator: CFAllocator!) -> CFMutableCharacterSet! { NSMutableCharacterSet() }
public func CFCharacterSetCreateMutableCopy(_ allocator: CFAllocator!, _ set: CFCharacterSet!) -> CFMutableCharacterSet! { (set.mutableCopy() as! NSMutableCharacterSet) }
public func CFCharacterSetIsCharacterMember(_ set: CFCharacterSet!, _ c: UniChar) -> Bool { set.characterIsMember(c) }
public func CFCharacterSetIsLongCharacterMember(_ set: CFCharacterSet!, _ c: UTF32Char) -> Bool { set.longCharacterIsMember(c) }
public func CFCharacterSetAddCharactersInRange(_ set: CFMutableCharacterSet!, _ range: CFRange) { set.addCharacters(in: ns(range)) }
public func CFCharacterSetAddCharactersInString(_ set: CFMutableCharacterSet!, _ s: CFString!) { set.addCharacters(in: s as String) }
public func CFCharacterSetRemoveCharactersInRange(_ set: CFMutableCharacterSet!, _ range: CFRange) { set.removeCharacters(in: ns(range)) }
public func CFCharacterSetRemoveCharactersInString(_ set: CFMutableCharacterSet!, _ s: CFString!) { set.removeCharacters(in: s as String) }
public func CFCharacterSetUnion(_ set: CFMutableCharacterSet!, _ other: CFCharacterSet!) { set.formUnion(with: other as CharacterSet) }
public func CFCharacterSetIntersect(_ set: CFMutableCharacterSet!, _ other: CFCharacterSet!) { set.formIntersection(with: other as CharacterSet) }
public func CFCharacterSetInvert(_ set: CFMutableCharacterSet!) { set.invert() }

// MARK: Locales and time zones
public func CFLocaleCopyCurrent() -> CFLocale! { Locale.current as NSLocale }
public func CFLocaleGetSystem() -> CFLocale! { Locale(identifier: "") as NSLocale }
public func CFLocaleCreate(_ allocator: CFAllocator!, _ identifier: CFLocaleIdentifier!) -> CFLocale! { Locale(identifier: identifier.rawValue as String) as NSLocale }
public func CFLocaleCreateCopy(_ allocator: CFAllocator!, _ locale: CFLocale!) -> CFLocale! { locale }
public func CFLocaleGetIdentifier(_ locale: CFLocale!) -> CFLocaleIdentifier! { CFLocaleIdentifier(rawValue: (locale as Locale).identifier as NSString) }
public func CFLocaleCopyPreferredLanguages() -> CFArray! { Locale.preferredLanguages as NSArray }
public func CFLocaleCopyAvailableLocaleIdentifiers() -> CFArray! { Locale.availableIdentifiers as NSArray }
public func CFTimeZoneCopySystem() -> CFTimeZone! { TimeZone.current as NSTimeZone }
public func CFTimeZoneCopyDefault() -> CFTimeZone! { TimeZone.current as NSTimeZone }
public func CFTimeZoneCopyKnownNames() -> CFArray! { TimeZone.knownTimeZoneIdentifiers as NSArray }
public func CFTimeZoneCreateWithName(_ allocator: CFAllocator!, _ name: CFString!, _ abbreviation: Bool) -> CFTimeZone! { (TimeZone(identifier: name as String) ?? (abbreviation ? TimeZone(abbreviation: name as String) : nil)).map { $0 as NSTimeZone } }
public func CFTimeZoneCreateWithTimeIntervalFromGMT(_ allocator: CFAllocator!, _ seconds: CFTimeInterval) -> CFTimeZone! { TimeZone(secondsFromGMT: Int(seconds)).map { $0 as NSTimeZone } }
public func CFTimeZoneGetName(_ zone: CFTimeZone!) -> CFString! { (zone as TimeZone).identifier as NSString }
public func CFTimeZoneGetSecondsFromGMT(_ zone: CFTimeZone!, _ at: CFAbsoluteTime) -> CFTimeInterval { Double((zone as TimeZone).secondsFromGMT(for: Date(timeIntervalSinceReferenceDate: at))) }
public func CFTimeZoneCopyAbbreviation(_ zone: CFTimeZone!, _ at: CFAbsoluteTime) -> CFString! { (zone as TimeZone).abbreviation(for: Date(timeIntervalSinceReferenceDate: at)).map { $0 as NSString } }
public func CFTimeZoneIsDaylightSavingTime(_ zone: CFTimeZone!, _ at: CFAbsoluteTime) -> Bool { (zone as TimeZone).isDaylightSavingTime(for: Date(timeIntervalSinceReferenceDate: at)) }
public func CFTimeZoneGetDaylightSavingTimeOffset(_ zone: CFTimeZone!, _ at: CFAbsoluteTime) -> CFTimeInterval { (zone as TimeZone).daylightSavingTimeOffset(for: Date(timeIntervalSinceReferenceDate: at)) }

// MARK: UUIDs
public func CFUUIDCreate(_ allocator: CFAllocator!) -> CFUUID! { UUID() as NSUUID }
public func CFUUIDCreateFromString(_ allocator: CFAllocator!, _ s: CFString!) -> CFUUID! { UUID(uuidString: s as String).map { $0 as NSUUID } }
public func CFUUIDCreateString(_ allocator: CFAllocator!, _ uuid: CFUUID!) -> CFString! { (uuid as UUID).uuidString as NSString }
public func CFUUIDCreateFromUUIDBytes(_ allocator: CFAllocator!, _ bytes: CFUUIDBytes) -> CFUUID! { UUID(uuid: unsafeBitCast(bytes, to: uuid_t.self)) as NSUUID }
public func CFUUIDGetUUIDBytes(_ uuid: CFUUID!) -> CFUUIDBytes { unsafeBitCast((uuid as UUID).uuid, to: CFUUIDBytes.self) }

// MARK: Addresses
private func text(_ s: String?) -> CFString! { s.map { $0 as NSString } }
public func CFURLGetString(_ url: CFURL!) -> CFString! { text((url as URL).relativeString) }
/// Where a part is in the bytes of the URL, and where it is with the signs around it. An absent part has only a place where it would be.
public func CFURLGetByteRangeForComponent(_ url: CFURL!, _ component: CFURLComponentType, _ withSeparators: UnsafeMutablePointer<CFRange>?) -> CFRange {
  let bytes = Array((url as URL).relativeString.utf8), end = bytes.count
  func first(_ signs: String, from: Int, to: Int) -> Int? { bytes[from..<to].firstIndex { signs.utf8.contains($0) } }
  func answer(_ part: Range<Int>?, _ outer: Range<Int>) -> CFRange {
    withSeparators?.pointee = CFRange(location: outer.lowerBound, length: outer.count)
    return part.map { CFRange(location: $0.lowerBound, length: $0.count) } ?? CFRange(location: kCFNotFound, length: 0)
  }
  var start = 0, scheme: Range<Int>?
  if let colon = first(":/?#", from: 0, to: end), bytes[colon] == UInt8(ascii: ":"), colon > 0 { scheme = 0..<colon; start = colon + 1 }
  let hash = first("#", from: start, to: end), question = first("?", from: start, to: hash ?? end), pathEnd = question ?? hash ?? end
  let hasNet = bytes[start...].starts(with: "//".utf8), netStart = hasNet ? start + 2 : start
  let netEnd = hasNet ? first("/", from: netStart, to: pathEnd) ?? pathEnd : start
  let at = hasNet ? bytes[netStart..<netEnd].lastIndex(of: UInt8(ascii: "@")) : nil
  let hostStart = at.map { $0 + 1 } ?? netStart
  let bracket = hasNet ? bytes[hostStart..<netEnd].lastIndex(of: UInt8(ascii: "]")) : nil
  let portSign = hasNet ? first(":", from: bracket ?? hostStart, to: netEnd) : nil
  let secret = at.flatMap { first(":", from: netStart, to: $0) }
  switch component {
  case .scheme: return answer(scheme, 0..<(scheme == nil ? 0 : hasNet ? netStart : start))
  case .netLocation: return answer(hasNet ? netStart..<netEnd : nil, start..<netEnd)
  case .path: return answer(netEnd..<pathEnd, netEnd..<(question.map { $0 + 1 } ?? pathEnd))
  case .resourceSpecifier: return answer(pathEnd < end ? pathEnd..<end : nil, pathEnd..<end)
  case .user: return answer(at.map { netStart..<(secret ?? $0) }, start..<(at.map { (secret ?? $0) + 1 } ?? netStart))
  case .password: return answer(secret.map { $0 + 1..<at! }, (secret ?? hostStart)..<hostStart)
  case .userInfo: return answer(at.map { netStart..<$0 }, start..<hostStart)
  case .host: return answer(hasNet ? hostStart..<(portSign ?? netEnd) : nil, (at ?? start)..<(portSign.map { $0 + 1 } ?? netEnd))
  case .port: return answer(portSign.map { $0 + 1..<netEnd }, (portSign ?? netEnd)..<netEnd)
  case .parameterString: return answer(nil, pathEnd..<pathEnd)
  case .query: return answer(question.map { $0 + 1..<(hash ?? end) }, pathEnd..<(question == nil ? pathEnd : hash.map { $0 + 1 } ?? end))
  case .fragment: return answer(hash.map { $0 + 1..<end }, (hash ?? end)..<end)
  }
}
public func CFURLGetBaseURL(_ url: CFURL!) -> CFURL! { (url as URL).baseURL.map { $0 as NSURL } }
public func CFURLCopyAbsoluteURL(_ url: CFURL!) -> CFURL! { (url as URL).absoluteURL as NSURL }
public func CFURLCopyScheme(_ url: CFURL!) -> CFString! { text((url as URL).scheme) }
public func CFURLCopyHostName(_ url: CFURL!) -> CFString! { text((url as URL).host) }
public func CFURLGetPortNumber(_ url: CFURL!) -> Int32 { (url as URL).port.map { Int32($0) } ?? -1 }
public func CFURLCopyUserName(_ url: CFURL!) -> CFString! { text((url as URL).user) }
public func CFURLCopyPassword(_ url: CFURL!) -> CFString! { text((url as URL).password) }
public func CFURLCopyPath(_ url: CFURL!) -> CFString! { text((url as URL).path(percentEncoded: true)) }
public func CFURLCopyQueryString(_ url: CFURL!, _ leave: CFString!) -> CFString! { text((url as URL).query(percentEncoded: leave != nil)) }
public func CFURLCopyFragment(_ url: CFURL!, _ leave: CFString!) -> CFString! { text((url as URL).fragment(percentEncoded: leave != nil)) }
public func CFURLCopyLastPathComponent(_ url: CFURL!) -> CFString! { text((url as URL).lastPathComponent) }
public func CFURLCopyPathExtension(_ url: CFURL!) -> CFString! { let e = (url as URL).pathExtension; return e.isEmpty ? nil : text(e) }
public func CFURLHasDirectoryPath(_ url: CFURL!) -> Bool { (url as URL).hasDirectoryPath }
public func CFURLCopyFileSystemPath(_ url: CFURL!, _ style: CFURLPathStyle) -> CFString! { text((url as URL).path) }
public func CFURLGetFileSystemRepresentation(_ url: CFURL!, _ against: Bool, _ buffer: UnsafeMutablePointer<UInt8>!, _ size: CFIndex) -> Bool {
  let bytes = Array((url as URL).path.utf8) + [0]; guard (url as URL).isFileURL, bytes.count <= size else { return false }
  for (i, byte) in bytes.enumerated() { buffer[i] = byte }; return true
}
public func CFURLCreateWithFileSystemPath(_ allocator: CFAllocator!, _ path: CFString!, _ style: CFURLPathStyle, _ isDirectory: Bool) -> CFURL! { URL(fileURLWithPath: path as String, isDirectory: isDirectory) as NSURL }
public func CFURLCreateFromFileSystemRepresentation(_ allocator: CFAllocator!, _ bytes: UnsafePointer<UInt8>!, _ length: CFIndex, _ isDirectory: Bool) -> CFURL! {
  URL(fileURLWithPath: String(decoding: UnsafeBufferPointer(start: bytes, count: length), as: UTF8.self), isDirectory: isDirectory) as NSURL
}
public func CFURLCreateCopyAppendingPathComponent(_ allocator: CFAllocator!, _ url: CFURL!, _ part: CFString!, _ isDirectory: Bool) -> CFURL! { (url as URL).appendingPathComponent(part as String, isDirectory: isDirectory) as NSURL }
public func CFURLCreateCopyAppendingPathExtension(_ allocator: CFAllocator!, _ url: CFURL!, _ part: CFString!) -> CFURL! { (url as URL).appendingPathExtension(part as String) as NSURL }
public func CFURLCreateCopyDeletingLastPathComponent(_ allocator: CFAllocator!, _ url: CFURL!) -> CFURL! { (url as URL).deletingLastPathComponent() as NSURL }
public func CFURLCreateCopyDeletingPathExtension(_ allocator: CFAllocator!, _ url: CFURL!) -> CFURL! { (url as URL).deletingPathExtension() as NSURL }
public func CFURLCreateStringByAddingPercentEscapes(_ allocator: CFAllocator!, _ s: CFString!, _ leave: CFString!, _ escape: CFString!, _ e: CFStringEncoding) -> CFString! {
  // What RFC 2396 lets through, as on Apple's systems
  var allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.!~*'();/?:@&=+$,")
  if let escape { allowed.subtract(CharacterSet(charactersIn: escape as String)) }; if let leave { allowed.formUnion(CharacterSet(charactersIn: leave as String)) }
  return text((s as String).addingPercentEncoding(withAllowedCharacters: allowed))
}
public func CFURLCreateStringByReplacingPercentEscapes(_ allocator: CFAllocator!, _ s: CFString!, _ leave: CFString!) -> CFString! { leave == nil ? s : text((s as String).removingPercentEncoding) }
public func CFURLCreateStringByReplacingPercentEscapesUsingEncoding(_ allocator: CFAllocator!, _ s: CFString!, _ leave: CFString!, _ e: CFStringEncoding) -> CFString! { CFURLCreateStringByReplacingPercentEscapes(allocator, s, leave) }

public func CFURLCreateWithBytes(_ allocator: CFAllocator!, _ bytes: UnsafePointer<UInt8>!, _ length: CFIndex, _ e: CFStringEncoding, _ base: CFURL!) -> CFURL! {
  String(data: bytes.map { Data(bytes: $0, count: length) } ?? Data(), encoding: encoding(e)).flatMap { URL(string: $0, relativeTo: base as URL?) }.map { $0 as NSURL }
}
public func CFURLCreateAbsoluteURLWithBytes(_ allocator: CFAllocator!, _ bytes: UnsafePointer<UInt8>!, _ length: CFIndex, _ e: CFStringEncoding, _ base: CFURL!, _ compatible: Bool) -> CFURL! {
  CFURLCreateWithBytes(allocator, bytes, length, e, base).map { ($0 as URL).absoluteURL as NSURL }
}
public func CFURLCreateFromFileSystemRepresentationRelativeToBase(_ allocator: CFAllocator!, _ bytes: UnsafePointer<UInt8>!, _ length: CFIndex, _ isDirectory: Bool, _ base: CFURL!) -> CFURL! {
  URL(fileURLWithPath: String(decoding: UnsafeBufferPointer(start: bytes, count: length), as: UTF8.self), isDirectory: isDirectory, relativeTo: base as URL?) as NSURL
}
/// How many bytes the address has, or -1 if they don't fit.
public func CFURLGetBytes(_ url: CFURL!, _ buffer: UnsafeMutablePointer<UInt8>!, _ size: CFIndex) -> CFIndex {
  let bytes = Array((url as URL).relativeString.utf8); guard let buffer else { return bytes.count }; guard bytes.count <= size else { return -1 }
  for (i, byte) in bytes.enumerated() { buffer[i] = byte }; return bytes.count
}

// MARK: Bytes that the new object takes over. A string is a copy here, so it lets go of them at once.
private func release(_ bytes: UnsafeRawPointer!, _ with: CFAllocator!) { if with !== kCFAllocatorNull { free(UnsafeMutableRawPointer(mutating: bytes)) } }
public func CFDataCreateWithBytesNoCopy(_ allocator: CFAllocator!, _ bytes: UnsafePointer<UInt8>!, _ length: CFIndex, _ with: CFAllocator!) -> CFData! {
  NSData(bytesNoCopy: UnsafeMutableRawPointer(mutating: bytes), length: length, freeWhenDone: with !== kCFAllocatorNull)
}
public func CFStringCreateWithBytesNoCopy(_ allocator: CFAllocator!, _ bytes: UnsafePointer<UInt8>!, _ length: CFIndex, _ e: CFStringEncoding, _ external: Bool, _ with: CFAllocator!) -> CFString! {
  guard let text = CFStringCreateWithBytes(allocator, bytes, length, e, external) else { return nil }; release(bytes, with); return text
}
public func CFStringCreateWithCStringNoCopy(_ allocator: CFAllocator!, _ bytes: UnsafePointer<CChar>!, _ e: CFStringEncoding, _ with: CFAllocator!) -> CFString! {
  guard let text = CFStringCreateWithCString(allocator, bytes, e) else { return nil }; release(bytes, with); return text
}

// MARK: Property lists
private func failure(_ error: any Error, _ to: UnsafeMutablePointer<Unmanaged<CFError>?>?) { to?.pointee = Unmanaged.passRetained(error as NSError) }
public func CFPropertyListCreateData(_ allocator: CFAllocator!, _ list: CFPropertyList!, _ format: CFPropertyListFormat, _ options: CFOptionFlags, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Unmanaged<CFData>! {
  do { return Unmanaged.passRetained(try PropertyListSerialization.data(fromPropertyList: list!, format: PropertyListSerialization.PropertyListFormat(rawValue: UInt(format.rawValue))!, options: 0) as NSData) } catch let e { failure(e, error); return nil }
}
public func CFPropertyListCreateWithData(_ allocator: CFAllocator!, _ data: CFData!, _ options: CFOptionFlags, _ format: UnsafeMutablePointer<CFPropertyListFormat>!, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Unmanaged<CFPropertyList>! {
  do {
    var found = PropertyListSerialization.PropertyListFormat.xml
    let list = try PropertyListSerialization.propertyList(from: data as Data, options: PropertyListSerialization.ReadOptions(rawValue: UInt(options)), format: &found)
    format?.pointee = CFPropertyListFormat(rawValue: CFIndex(found.rawValue)) ?? .xmlFormat_v1_0; return Unmanaged.passRetained(list as AnyObject)
  } catch let e { failure(e, error); return nil }
}
public func CFPropertyListIsValid(_ list: CFPropertyList!, _ format: CFPropertyListFormat) -> Bool { PropertyListSerialization.propertyList(list!, isValidFor: PropertyListSerialization.PropertyListFormat(rawValue: UInt(format.rawValue))!) }

// MARK: Attributed text
private func key(_ s: CFString) -> NSAttributedString.Key { NSAttributedString.Key(s as String) }
private func keys(_ d: CFDictionary?) -> [NSAttributedString.Key: Any] { var all: [NSAttributedString.Key: Any] = [:]; d?.enumerateKeysAndObjects(options: []) { k, value, _ in if let k = k as? String { all[NSAttributedString.Key(k)] = value } }; return all }
public func CFAttributedStringCreateCopy(_ allocator: CFAllocator!, _ s: CFAttributedString!) -> CFAttributedString! { (s.copy() as! NSAttributedString) }
public func CFAttributedStringCreateMutable(_ allocator: CFAllocator!, _ capacity: CFIndex) -> CFMutableAttributedString! { NSMutableAttributedString() }
public func CFAttributedStringCreateMutableCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ s: CFAttributedString!) -> CFMutableAttributedString! { (s.mutableCopy() as! NSMutableAttributedString) }
public func CFAttributedStringCreateWithSubstring(_ allocator: CFAllocator!, _ s: CFAttributedString!, _ range: CFRange) -> CFAttributedString! { s.attributedSubstring(from: ns(range)) }
public func CFAttributedStringGetAttribute(_ s: CFAttributedString!, _ i: CFIndex, _ name: CFString!, _ range: UnsafeMutablePointer<CFRange>!) -> CFTypeRef! {
  var found = NSRange(); let value = s.attribute(key(name), at: i, effectiveRange: &found); range?.pointee = cf(found); return value.map { $0 as AnyObject }
}
public func CFAttributedStringSetAttribute(_ s: CFMutableAttributedString!, _ range: CFRange, _ name: CFString!, _ value: CFTypeRef!) { if let value { s.addAttribute(key(name), value: value, range: ns(range)) } else { s.removeAttribute(key(name), range: ns(range)) } }
public func CFAttributedStringSetAttributes(_ s: CFMutableAttributedString!, _ range: CFRange, _ all: CFDictionary!, _ clear: Bool) { if clear { s.setAttributes(keys(all), range: ns(range)) } else { s.addAttributes(keys(all), range: ns(range)) } }
public func CFAttributedStringRemoveAttribute(_ s: CFMutableAttributedString!, _ range: CFRange, _ name: CFString!) { s.removeAttribute(key(name), range: ns(range)) }
public func CFAttributedStringReplaceString(_ s: CFMutableAttributedString!, _ range: CFRange, _ new: CFString!) { s.replaceCharacters(in: ns(range), with: new as String) }
public func CFAttributedStringReplaceAttributedString(_ s: CFMutableAttributedString!, _ range: CFRange, _ new: CFAttributedString!) { s.replaceCharacters(in: ns(range), with: new) }
public func CFAttributedStringBeginEditing(_ s: CFMutableAttributedString!) { s.beginEditing() }
public func CFAttributedStringEndEditing(_ s: CFMutableAttributedString!) { s.endEditing() }
