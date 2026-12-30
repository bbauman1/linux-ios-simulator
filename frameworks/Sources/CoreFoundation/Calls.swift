// Made from the list of Core Foundation's names. The functions are in libFoundation, which doesn't show them to Swift.
// What a Create or Copy function gives belongs to the caller; anything else is only borrowed.
import Foundation

@_silgen_name("CFAbsoluteTimeGetDayOfWeek") private func _CFAbsoluteTimeGetDayOfWeek(_ a: CFAbsoluteTime, _ b: UnsafeRawPointer?) -> Int32
public func CFAbsoluteTimeGetDayOfWeek(_ a: CFAbsoluteTime, _ b: CFTimeZone!) -> Int32 { _CFAbsoluteTimeGetDayOfWeek(a, native(b)) }
@_silgen_name("CFAbsoluteTimeGetDayOfYear") private func _CFAbsoluteTimeGetDayOfYear(_ a: CFAbsoluteTime, _ b: UnsafeRawPointer?) -> Int32
public func CFAbsoluteTimeGetDayOfYear(_ a: CFAbsoluteTime, _ b: CFTimeZone!) -> Int32 { _CFAbsoluteTimeGetDayOfYear(a, native(b)) }
@_silgen_name("CFAbsoluteTimeGetWeekOfYear") private func _CFAbsoluteTimeGetWeekOfYear(_ a: CFAbsoluteTime, _ b: UnsafeRawPointer?) -> Int32
public func CFAbsoluteTimeGetWeekOfYear(_ a: CFAbsoluteTime, _ b: CFTimeZone!) -> Int32 { _CFAbsoluteTimeGetWeekOfYear(a, native(b)) }
@_silgen_name("CFAllocatorAllocate") private func _CFAllocatorAllocate(_ a: UnsafeRawPointer?, _ b: CFIndex, _ c: CFOptionFlags) -> UnsafeMutableRawPointer?
public func CFAllocatorAllocate(_ a: CFAllocator!, _ b: CFIndex, _ c: CFOptionFlags) -> UnsafeMutableRawPointer! { _CFAllocatorAllocate(plain(a), b, c) }
@_silgen_name("CFAllocatorDeallocate") private func _CFAllocatorDeallocate(_ a: UnsafeRawPointer?, _ b: UnsafeMutableRawPointer?)
public func CFAllocatorDeallocate(_ a: CFAllocator!, _ b: UnsafeMutableRawPointer!) { _CFAllocatorDeallocate(plain(a), b) }
@_silgen_name("CFAllocatorGetPreferredSizeForSize") private func _CFAllocatorGetPreferredSizeForSize(_ a: UnsafeRawPointer?, _ b: CFIndex, _ c: CFOptionFlags) -> CFIndex
public func CFAllocatorGetPreferredSizeForSize(_ a: CFAllocator!, _ b: CFIndex, _ c: CFOptionFlags) -> CFIndex { _CFAllocatorGetPreferredSizeForSize(plain(a), b, c) }
@_silgen_name("CFAllocatorGetTypeID") private func _CFAllocatorGetTypeID() -> CFTypeID
public func CFAllocatorGetTypeID() -> CFTypeID { _CFAllocatorGetTypeID() }
@_silgen_name("CFAllocatorReallocate") private func _CFAllocatorReallocate(_ a: UnsafeRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFIndex, _ d: CFOptionFlags) -> UnsafeMutableRawPointer?
public func CFAllocatorReallocate(_ a: CFAllocator!, _ b: UnsafeMutableRawPointer!, _ c: CFIndex, _ d: CFOptionFlags) -> UnsafeMutableRawPointer! { _CFAllocatorReallocate(plain(a), b, c, d) }
@_silgen_name("CFAllocatorSetDefault") private func _CFAllocatorSetDefault(_ a: UnsafeRawPointer?)
public func CFAllocatorSetDefault(_ a: CFAllocator!) { _CFAllocatorSetDefault(plain(a)) }
@_silgen_name("CFArrayAppendArray") private func _CFArrayAppendArray(_ a: CFMutableArray?, _ b: CFArray?, _ c: CFRange)
public func CFArrayAppendArray(_ a: CFMutableArray!, _ b: CFArray!, _ c: CFRange) { _CFArrayAppendArray(a, b, c) }
@_silgen_name("CFArrayAppendValue") private func _CFArrayAppendValue(_ a: CFMutableArray?, _ b: UnsafeRawPointer?)
public func CFArrayAppendValue(_ a: CFMutableArray!, _ b: UnsafeRawPointer!) { _CFArrayAppendValue(a, b) }
@_silgen_name("CFArrayContainsValue") private func _CFArrayContainsValue(_ a: CFArray?, _ b: CFRange, _ c: UnsafeRawPointer?) -> UInt8
public func CFArrayContainsValue(_ a: CFArray!, _ b: CFRange, _ c: UnsafeRawPointer!) -> Bool { _CFArrayContainsValue(a, b, c) != 0 }
@_silgen_name("CFArrayExchangeValuesAtIndices") private func _CFArrayExchangeValuesAtIndices(_ a: CFMutableArray?, _ b: CFIndex, _ c: CFIndex)
public func CFArrayExchangeValuesAtIndices(_ a: CFMutableArray!, _ b: CFIndex, _ c: CFIndex) { _CFArrayExchangeValuesAtIndices(a, b, c) }
@_silgen_name("CFArrayGetCountOfValue") private func _CFArrayGetCountOfValue(_ a: CFArray?, _ b: CFRange, _ c: UnsafeRawPointer?) -> CFIndex
public func CFArrayGetCountOfValue(_ a: CFArray!, _ b: CFRange, _ c: UnsafeRawPointer!) -> CFIndex { _CFArrayGetCountOfValue(a, b, c) }
@_silgen_name("CFArrayGetFirstIndexOfValue") private func _CFArrayGetFirstIndexOfValue(_ a: CFArray?, _ b: CFRange, _ c: UnsafeRawPointer?) -> CFIndex
public func CFArrayGetFirstIndexOfValue(_ a: CFArray!, _ b: CFRange, _ c: UnsafeRawPointer!) -> CFIndex { _CFArrayGetFirstIndexOfValue(a, b, c) }
@_silgen_name("CFArrayGetLastIndexOfValue") private func _CFArrayGetLastIndexOfValue(_ a: CFArray?, _ b: CFRange, _ c: UnsafeRawPointer?) -> CFIndex
public func CFArrayGetLastIndexOfValue(_ a: CFArray!, _ b: CFRange, _ c: UnsafeRawPointer!) -> CFIndex { _CFArrayGetLastIndexOfValue(a, b, c) }
@_silgen_name("CFArrayGetValues") private func _CFArrayGetValues(_ a: CFArray?, _ b: CFRange, _ c: UnsafeMutablePointer<UnsafeRawPointer?>?)
public func CFArrayGetValues(_ a: CFArray!, _ b: CFRange, _ c: UnsafeMutablePointer<UnsafeRawPointer?>!) { _CFArrayGetValues(a, b, c) }
@_silgen_name("CFArrayInsertValueAtIndex") private func _CFArrayInsertValueAtIndex(_ a: CFMutableArray?, _ b: CFIndex, _ c: UnsafeRawPointer?)
public func CFArrayInsertValueAtIndex(_ a: CFMutableArray!, _ b: CFIndex, _ c: UnsafeRawPointer!) { _CFArrayInsertValueAtIndex(a, b, c) }
@_silgen_name("CFArrayRemoveAllValues") private func _CFArrayRemoveAllValues(_ a: CFMutableArray?)
public func CFArrayRemoveAllValues(_ a: CFMutableArray!) { _CFArrayRemoveAllValues(a) }
@_silgen_name("CFArrayRemoveValueAtIndex") private func _CFArrayRemoveValueAtIndex(_ a: CFMutableArray?, _ b: CFIndex)
public func CFArrayRemoveValueAtIndex(_ a: CFMutableArray!, _ b: CFIndex) { _CFArrayRemoveValueAtIndex(a, b) }
@_silgen_name("CFArrayReplaceValues") private func _CFArrayReplaceValues(_ a: CFMutableArray?, _ b: CFRange, _ c: UnsafeMutablePointer<UnsafeRawPointer?>?, _ d: CFIndex)
public func CFArrayReplaceValues(_ a: CFMutableArray!, _ b: CFRange, _ c: UnsafeMutablePointer<UnsafeRawPointer?>!, _ d: CFIndex) { _CFArrayReplaceValues(a, b, c, d) }
@_silgen_name("CFArraySetValueAtIndex") private func _CFArraySetValueAtIndex(_ a: CFMutableArray?, _ b: CFIndex, _ c: UnsafeRawPointer?)
public func CFArraySetValueAtIndex(_ a: CFMutableArray!, _ b: CFIndex, _ c: UnsafeRawPointer!) { _CFArraySetValueAtIndex(a, b, c) }
@_silgen_name("CFAttributedStringBeginEditing") private func _CFAttributedStringBeginEditing(_ a: CFMutableAttributedString?)
public func CFAttributedStringBeginEditing(_ a: CFMutableAttributedString!) { _CFAttributedStringBeginEditing(a) }
@_silgen_name("CFAttributedStringCreateCopy") private func _CFAttributedStringCreateCopy(_ a: UnsafeRawPointer?, _ b: CFAttributedString?) -> UnsafeRawPointer?
public func CFAttributedStringCreateCopy(_ a: CFAllocator!, _ b: CFAttributedString!) -> CFAttributedString! { taken(_CFAttributedStringCreateCopy(plain(a), b)) }
@_silgen_name("CFAttributedStringCreateMutable") private func _CFAttributedStringCreateMutable(_ a: UnsafeRawPointer?, _ b: CFIndex) -> UnsafeRawPointer?
public func CFAttributedStringCreateMutable(_ a: CFAllocator!, _ b: CFIndex) -> CFMutableAttributedString! { taken(_CFAttributedStringCreateMutable(plain(a), b)) }
@_silgen_name("CFAttributedStringCreateMutableCopy") private func _CFAttributedStringCreateMutableCopy(_ a: UnsafeRawPointer?, _ b: CFIndex, _ c: CFAttributedString?) -> UnsafeRawPointer?
public func CFAttributedStringCreateMutableCopy(_ a: CFAllocator!, _ b: CFIndex, _ c: CFAttributedString!) -> CFMutableAttributedString! { taken(_CFAttributedStringCreateMutableCopy(plain(a), b, c)) }
@_silgen_name("CFAttributedStringCreateWithSubstring") private func _CFAttributedStringCreateWithSubstring(_ a: UnsafeRawPointer?, _ b: CFAttributedString?, _ c: CFRange) -> UnsafeRawPointer?
public func CFAttributedStringCreateWithSubstring(_ a: CFAllocator!, _ b: CFAttributedString!, _ c: CFRange) -> CFAttributedString! { taken(_CFAttributedStringCreateWithSubstring(plain(a), b, c)) }
@_silgen_name("CFAttributedStringEndEditing") private func _CFAttributedStringEndEditing(_ a: CFMutableAttributedString?)
public func CFAttributedStringEndEditing(_ a: CFMutableAttributedString!) { _CFAttributedStringEndEditing(a) }
@_silgen_name("CFAttributedStringGetAttribute") private func _CFAttributedStringGetAttribute(_ a: CFAttributedString?, _ b: CFIndex, _ c: CFString?, _ d: UnsafeMutablePointer<CFRange>?) -> UnsafeRawPointer?
public func CFAttributedStringGetAttribute(_ a: CFAttributedString!, _ b: CFIndex, _ c: CFString!, _ d: UnsafeMutablePointer<CFRange>!) -> CFTypeRef! { borrowed(_CFAttributedStringGetAttribute(a, b, c, d)) }
@_silgen_name("CFAttributedStringGetAttributeAndLongestEffectiveRange") private func _CFAttributedStringGetAttributeAndLongestEffectiveRange(_ a: CFAttributedString?, _ b: CFIndex, _ c: CFString?, _ d: CFRange, _ e: UnsafeMutablePointer<CFRange>?) -> UnsafeRawPointer?
public func CFAttributedStringGetAttributeAndLongestEffectiveRange(_ a: CFAttributedString!, _ b: CFIndex, _ c: CFString!, _ d: CFRange, _ e: UnsafeMutablePointer<CFRange>!) -> CFTypeRef! { borrowed(_CFAttributedStringGetAttributeAndLongestEffectiveRange(a, b, c, d, e)) }
@_silgen_name("CFAttributedStringGetAttributes") private func _CFAttributedStringGetAttributes(_ a: CFAttributedString?, _ b: CFIndex, _ c: UnsafeMutablePointer<CFRange>?) -> UnsafeRawPointer?
public func CFAttributedStringGetAttributes(_ a: CFAttributedString!, _ b: CFIndex, _ c: UnsafeMutablePointer<CFRange>!) -> CFDictionary! { borrowed(_CFAttributedStringGetAttributes(a, b, c)) }
@_silgen_name("CFAttributedStringGetAttributesAndLongestEffectiveRange") private func _CFAttributedStringGetAttributesAndLongestEffectiveRange(_ a: CFAttributedString?, _ b: CFIndex, _ c: CFRange, _ d: UnsafeMutablePointer<CFRange>?) -> UnsafeRawPointer?
public func CFAttributedStringGetAttributesAndLongestEffectiveRange(_ a: CFAttributedString!, _ b: CFIndex, _ c: CFRange, _ d: UnsafeMutablePointer<CFRange>!) -> CFDictionary! { borrowed(_CFAttributedStringGetAttributesAndLongestEffectiveRange(a, b, c, d)) }
@_silgen_name("CFAttributedStringGetMutableString") private func _CFAttributedStringGetMutableString(_ a: CFMutableAttributedString?) -> UnsafeRawPointer?
public func CFAttributedStringGetMutableString(_ a: CFMutableAttributedString!) -> CFMutableString! { borrowed(_CFAttributedStringGetMutableString(a)) }
@_silgen_name("CFAttributedStringRemoveAttribute") private func _CFAttributedStringRemoveAttribute(_ a: CFMutableAttributedString?, _ b: CFRange, _ c: CFString?)
public func CFAttributedStringRemoveAttribute(_ a: CFMutableAttributedString!, _ b: CFRange, _ c: CFString!) { _CFAttributedStringRemoveAttribute(a, b, c) }
@_silgen_name("CFAttributedStringReplaceAttributedString") private func _CFAttributedStringReplaceAttributedString(_ a: CFMutableAttributedString?, _ b: CFRange, _ c: CFAttributedString?)
public func CFAttributedStringReplaceAttributedString(_ a: CFMutableAttributedString!, _ b: CFRange, _ c: CFAttributedString!) { _CFAttributedStringReplaceAttributedString(a, b, c) }
@_silgen_name("CFAttributedStringReplaceString") private func _CFAttributedStringReplaceString(_ a: CFMutableAttributedString?, _ b: CFRange, _ c: CFString?)
public func CFAttributedStringReplaceString(_ a: CFMutableAttributedString!, _ b: CFRange, _ c: CFString!) { _CFAttributedStringReplaceString(a, b, c) }
@_silgen_name("CFAttributedStringSetAttribute") private func _CFAttributedStringSetAttribute(_ a: CFMutableAttributedString?, _ b: CFRange, _ c: CFString?, _ d: UnsafeRawPointer?)
public func CFAttributedStringSetAttribute(_ a: CFMutableAttributedString!, _ b: CFRange, _ c: CFString!, _ d: CFTypeRef!) { _CFAttributedStringSetAttribute(a, b, c, native(d)) }
@_silgen_name("CFAttributedStringSetAttributes") private func _CFAttributedStringSetAttributes(_ a: CFMutableAttributedString?, _ b: CFRange, _ c: CFDictionary?, _ d: UInt8)
public func CFAttributedStringSetAttributes(_ a: CFMutableAttributedString!, _ b: CFRange, _ c: CFDictionary!, _ d: Bool) { _CFAttributedStringSetAttributes(a, b, c, d ? 1 : 0) }
@_silgen_name("CFBagAddValue") private func _CFBagAddValue(_ a: UnsafeMutableRawPointer?, _ b: UnsafeRawPointer?)
public func CFBagAddValue(_ a: CFMutableBag!, _ b: UnsafeRawPointer!) { _CFBagAddValue(a?.raw, b) }
@_silgen_name("CFBagContainsValue") private func _CFBagContainsValue(_ a: UnsafeMutableRawPointer?, _ b: UnsafeRawPointer?) -> UInt8
public func CFBagContainsValue(_ a: CFBag!, _ b: UnsafeRawPointer!) -> Bool { _CFBagContainsValue(a?.raw, b) != 0 }
@_silgen_name("CFBagCreateCopy") private func _CFBagCreateCopy(_ a: UnsafeRawPointer?, _ b: UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?
public func CFBagCreateCopy(_ a: CFAllocator!, _ b: CFBag!) -> CFBag! { _CFBagCreateCopy(plain(a), b?.raw).map { CFBag($0, owned: true) } }
@_silgen_name("CFBagCreateMutableCopy") private func _CFBagCreateMutableCopy(_ a: UnsafeRawPointer?, _ b: CFIndex, _ c: UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?
public func CFBagCreateMutableCopy(_ a: CFAllocator!, _ b: CFIndex, _ c: CFBag!) -> CFMutableBag! { _CFBagCreateMutableCopy(plain(a), b, c?.raw).map { CFMutableBag($0, owned: true) } }
@_silgen_name("CFBagGetCount") private func _CFBagGetCount(_ a: UnsafeMutableRawPointer?) -> CFIndex
public func CFBagGetCount(_ a: CFBag!) -> CFIndex { _CFBagGetCount(a?.raw) }
@_silgen_name("CFBagGetCountOfValue") private func _CFBagGetCountOfValue(_ a: UnsafeMutableRawPointer?, _ b: UnsafeRawPointer?) -> CFIndex
public func CFBagGetCountOfValue(_ a: CFBag!, _ b: UnsafeRawPointer!) -> CFIndex { _CFBagGetCountOfValue(a?.raw, b) }
@_silgen_name("CFBagGetTypeID") private func _CFBagGetTypeID() -> CFTypeID
public func CFBagGetTypeID() -> CFTypeID { _CFBagGetTypeID() }
@_silgen_name("CFBagGetValue") private func _CFBagGetValue(_ a: UnsafeMutableRawPointer?, _ b: UnsafeRawPointer?) -> UnsafeRawPointer?
public func CFBagGetValue(_ a: CFBag!, _ b: UnsafeRawPointer!) -> UnsafeRawPointer! { _CFBagGetValue(a?.raw, b) }
@_silgen_name("CFBagGetValueIfPresent") private func _CFBagGetValueIfPresent(_ a: UnsafeMutableRawPointer?, _ b: UnsafeRawPointer?, _ c: UnsafeMutablePointer<UnsafeRawPointer?>?) -> UInt8
public func CFBagGetValueIfPresent(_ a: CFBag!, _ b: UnsafeRawPointer!, _ c: UnsafeMutablePointer<UnsafeRawPointer?>!) -> Bool { _CFBagGetValueIfPresent(a?.raw, b, c) != 0 }
@_silgen_name("CFBagGetValues") private func _CFBagGetValues(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutablePointer<UnsafeRawPointer?>?)
public func CFBagGetValues(_ a: CFBag!, _ b: UnsafeMutablePointer<UnsafeRawPointer?>!) { _CFBagGetValues(a?.raw, b) }
@_silgen_name("CFBagRemoveAllValues") private func _CFBagRemoveAllValues(_ a: UnsafeMutableRawPointer?)
public func CFBagRemoveAllValues(_ a: CFMutableBag!) { _CFBagRemoveAllValues(a?.raw) }
@_silgen_name("CFBagRemoveValue") private func _CFBagRemoveValue(_ a: UnsafeMutableRawPointer?, _ b: UnsafeRawPointer?)
public func CFBagRemoveValue(_ a: CFMutableBag!, _ b: UnsafeRawPointer!) { _CFBagRemoveValue(a?.raw, b) }
@_silgen_name("CFBagReplaceValue") private func _CFBagReplaceValue(_ a: UnsafeMutableRawPointer?, _ b: UnsafeRawPointer?)
public func CFBagReplaceValue(_ a: CFMutableBag!, _ b: UnsafeRawPointer!) { _CFBagReplaceValue(a?.raw, b) }
@_silgen_name("CFBagSetValue") private func _CFBagSetValue(_ a: UnsafeMutableRawPointer?, _ b: UnsafeRawPointer?)
public func CFBagSetValue(_ a: CFMutableBag!, _ b: UnsafeRawPointer!) { _CFBagSetValue(a?.raw, b) }
@_silgen_name("CFBinaryHeapAddValue") private func _CFBinaryHeapAddValue(_ a: UnsafeMutableRawPointer?, _ b: UnsafeRawPointer?)
public func CFBinaryHeapAddValue(_ a: CFBinaryHeap!, _ b: UnsafeRawPointer!) { _CFBinaryHeapAddValue(a?.raw, b) }
@_silgen_name("CFBinaryHeapContainsValue") private func _CFBinaryHeapContainsValue(_ a: UnsafeMutableRawPointer?, _ b: UnsafeRawPointer?) -> UInt8
public func CFBinaryHeapContainsValue(_ a: CFBinaryHeap!, _ b: UnsafeRawPointer!) -> Bool { _CFBinaryHeapContainsValue(a?.raw, b) != 0 }
@_silgen_name("CFBinaryHeapCreateCopy") private func _CFBinaryHeapCreateCopy(_ a: UnsafeRawPointer?, _ b: CFIndex, _ c: UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?
public func CFBinaryHeapCreateCopy(_ a: CFAllocator!, _ b: CFIndex, _ c: CFBinaryHeap!) -> CFBinaryHeap! { _CFBinaryHeapCreateCopy(plain(a), b, c?.raw).map { CFBinaryHeap($0, owned: true) } }
@_silgen_name("CFBinaryHeapGetCount") private func _CFBinaryHeapGetCount(_ a: UnsafeMutableRawPointer?) -> CFIndex
public func CFBinaryHeapGetCount(_ a: CFBinaryHeap!) -> CFIndex { _CFBinaryHeapGetCount(a?.raw) }
@_silgen_name("CFBinaryHeapGetCountOfValue") private func _CFBinaryHeapGetCountOfValue(_ a: UnsafeMutableRawPointer?, _ b: UnsafeRawPointer?) -> CFIndex
public func CFBinaryHeapGetCountOfValue(_ a: CFBinaryHeap!, _ b: UnsafeRawPointer!) -> CFIndex { _CFBinaryHeapGetCountOfValue(a?.raw, b) }
@_silgen_name("CFBinaryHeapGetMinimum") private func _CFBinaryHeapGetMinimum(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFBinaryHeapGetMinimum(_ a: CFBinaryHeap!) -> UnsafeRawPointer! { _CFBinaryHeapGetMinimum(a?.raw) }
@_silgen_name("CFBinaryHeapGetMinimumIfPresent") private func _CFBinaryHeapGetMinimumIfPresent(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutablePointer<UnsafeRawPointer?>?) -> UInt8
public func CFBinaryHeapGetMinimumIfPresent(_ a: CFBinaryHeap!, _ b: UnsafeMutablePointer<UnsafeRawPointer?>!) -> Bool { _CFBinaryHeapGetMinimumIfPresent(a?.raw, b) != 0 }
@_silgen_name("CFBinaryHeapGetTypeID") private func _CFBinaryHeapGetTypeID() -> CFTypeID
public func CFBinaryHeapGetTypeID() -> CFTypeID { _CFBinaryHeapGetTypeID() }
@_silgen_name("CFBinaryHeapGetValues") private func _CFBinaryHeapGetValues(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutablePointer<UnsafeRawPointer?>?)
public func CFBinaryHeapGetValues(_ a: CFBinaryHeap!, _ b: UnsafeMutablePointer<UnsafeRawPointer?>!) { _CFBinaryHeapGetValues(a?.raw, b) }
@_silgen_name("CFBinaryHeapRemoveAllValues") private func _CFBinaryHeapRemoveAllValues(_ a: UnsafeMutableRawPointer?)
public func CFBinaryHeapRemoveAllValues(_ a: CFBinaryHeap!) { _CFBinaryHeapRemoveAllValues(a?.raw) }
@_silgen_name("CFBinaryHeapRemoveMinimumValue") private func _CFBinaryHeapRemoveMinimumValue(_ a: UnsafeMutableRawPointer?)
public func CFBinaryHeapRemoveMinimumValue(_ a: CFBinaryHeap!) { _CFBinaryHeapRemoveMinimumValue(a?.raw) }
@_silgen_name("CFBitVectorContainsBit") private func _CFBitVectorContainsBit(_ a: UnsafeMutableRawPointer?, _ b: CFRange, _ c: CFBit) -> UInt8
public func CFBitVectorContainsBit(_ a: CFBitVector!, _ b: CFRange, _ c: CFBit) -> Bool { _CFBitVectorContainsBit(a?.raw, b, c) != 0 }
@_silgen_name("CFBitVectorCreate") private func _CFBitVectorCreate(_ a: UnsafeRawPointer?, _ b: UnsafePointer<UInt8>?, _ c: CFIndex) -> UnsafeMutableRawPointer?
public func CFBitVectorCreate(_ a: CFAllocator!, _ b: UnsafePointer<UInt8>!, _ c: CFIndex) -> CFBitVector! { _CFBitVectorCreate(plain(a), b, c).map { CFBitVector($0, owned: true) } }
@_silgen_name("CFBitVectorCreateCopy") private func _CFBitVectorCreateCopy(_ a: UnsafeRawPointer?, _ b: UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?
public func CFBitVectorCreateCopy(_ a: CFAllocator!, _ b: CFBitVector!) -> CFBitVector! { _CFBitVectorCreateCopy(plain(a), b?.raw).map { CFBitVector($0, owned: true) } }
@_silgen_name("CFBitVectorCreateMutable") private func _CFBitVectorCreateMutable(_ a: UnsafeRawPointer?, _ b: CFIndex) -> UnsafeMutableRawPointer?
public func CFBitVectorCreateMutable(_ a: CFAllocator!, _ b: CFIndex) -> CFMutableBitVector! { _CFBitVectorCreateMutable(plain(a), b).map { CFMutableBitVector($0, owned: true) } }
@_silgen_name("CFBitVectorCreateMutableCopy") private func _CFBitVectorCreateMutableCopy(_ a: UnsafeRawPointer?, _ b: CFIndex, _ c: UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?
public func CFBitVectorCreateMutableCopy(_ a: CFAllocator!, _ b: CFIndex, _ c: CFBitVector!) -> CFMutableBitVector! { _CFBitVectorCreateMutableCopy(plain(a), b, c?.raw).map { CFMutableBitVector($0, owned: true) } }
@_silgen_name("CFBitVectorFlipBitAtIndex") private func _CFBitVectorFlipBitAtIndex(_ a: UnsafeMutableRawPointer?, _ b: CFIndex)
public func CFBitVectorFlipBitAtIndex(_ a: CFMutableBitVector!, _ b: CFIndex) { _CFBitVectorFlipBitAtIndex(a?.raw, b) }
@_silgen_name("CFBitVectorFlipBits") private func _CFBitVectorFlipBits(_ a: UnsafeMutableRawPointer?, _ b: CFRange)
public func CFBitVectorFlipBits(_ a: CFMutableBitVector!, _ b: CFRange) { _CFBitVectorFlipBits(a?.raw, b) }
@_silgen_name("CFBitVectorGetBitAtIndex") private func _CFBitVectorGetBitAtIndex(_ a: UnsafeMutableRawPointer?, _ b: CFIndex) -> CFBit
public func CFBitVectorGetBitAtIndex(_ a: CFBitVector!, _ b: CFIndex) -> CFBit { _CFBitVectorGetBitAtIndex(a?.raw, b) }
@_silgen_name("CFBitVectorGetBits") private func _CFBitVectorGetBits(_ a: UnsafeMutableRawPointer?, _ b: CFRange, _ c: UnsafeMutablePointer<UInt8>?)
public func CFBitVectorGetBits(_ a: CFBitVector!, _ b: CFRange, _ c: UnsafeMutablePointer<UInt8>!) { _CFBitVectorGetBits(a?.raw, b, c) }
@_silgen_name("CFBitVectorGetCount") private func _CFBitVectorGetCount(_ a: UnsafeMutableRawPointer?) -> CFIndex
public func CFBitVectorGetCount(_ a: CFBitVector!) -> CFIndex { _CFBitVectorGetCount(a?.raw) }
@_silgen_name("CFBitVectorGetCountOfBit") private func _CFBitVectorGetCountOfBit(_ a: UnsafeMutableRawPointer?, _ b: CFRange, _ c: CFBit) -> CFIndex
public func CFBitVectorGetCountOfBit(_ a: CFBitVector!, _ b: CFRange, _ c: CFBit) -> CFIndex { _CFBitVectorGetCountOfBit(a?.raw, b, c) }
@_silgen_name("CFBitVectorGetFirstIndexOfBit") private func _CFBitVectorGetFirstIndexOfBit(_ a: UnsafeMutableRawPointer?, _ b: CFRange, _ c: CFBit) -> CFIndex
public func CFBitVectorGetFirstIndexOfBit(_ a: CFBitVector!, _ b: CFRange, _ c: CFBit) -> CFIndex { _CFBitVectorGetFirstIndexOfBit(a?.raw, b, c) }
@_silgen_name("CFBitVectorGetLastIndexOfBit") private func _CFBitVectorGetLastIndexOfBit(_ a: UnsafeMutableRawPointer?, _ b: CFRange, _ c: CFBit) -> CFIndex
public func CFBitVectorGetLastIndexOfBit(_ a: CFBitVector!, _ b: CFRange, _ c: CFBit) -> CFIndex { _CFBitVectorGetLastIndexOfBit(a?.raw, b, c) }
@_silgen_name("CFBitVectorGetTypeID") private func _CFBitVectorGetTypeID() -> CFTypeID
public func CFBitVectorGetTypeID() -> CFTypeID { _CFBitVectorGetTypeID() }
@_silgen_name("CFBitVectorSetAllBits") private func _CFBitVectorSetAllBits(_ a: UnsafeMutableRawPointer?, _ b: CFBit)
public func CFBitVectorSetAllBits(_ a: CFMutableBitVector!, _ b: CFBit) { _CFBitVectorSetAllBits(a?.raw, b) }
@_silgen_name("CFBitVectorSetBitAtIndex") private func _CFBitVectorSetBitAtIndex(_ a: UnsafeMutableRawPointer?, _ b: CFIndex, _ c: CFBit)
public func CFBitVectorSetBitAtIndex(_ a: CFMutableBitVector!, _ b: CFIndex, _ c: CFBit) { _CFBitVectorSetBitAtIndex(a?.raw, b, c) }
@_silgen_name("CFBitVectorSetBits") private func _CFBitVectorSetBits(_ a: UnsafeMutableRawPointer?, _ b: CFRange, _ c: CFBit)
public func CFBitVectorSetBits(_ a: CFMutableBitVector!, _ b: CFRange, _ c: CFBit) { _CFBitVectorSetBits(a?.raw, b, c) }
@_silgen_name("CFBitVectorSetCount") private func _CFBitVectorSetCount(_ a: UnsafeMutableRawPointer?, _ b: CFIndex)
public func CFBitVectorSetCount(_ a: CFMutableBitVector!, _ b: CFIndex) { _CFBitVectorSetCount(a?.raw, b) }
@_silgen_name("CFBooleanGetValue") private func _CFBooleanGetValue(_ a: CFBoolean?) -> UInt8
public func CFBooleanGetValue(_ a: CFBoolean!) -> Bool { _CFBooleanGetValue(a) != 0 }
@_silgen_name("CFBundleCopyAuxiliaryExecutableURL") private func _CFBundleCopyAuxiliaryExecutableURL(_ a: UnsafeMutableRawPointer?, _ b: CFString?) -> UnsafeRawPointer?
public func CFBundleCopyAuxiliaryExecutableURL(_ a: CFBundle!, _ b: CFString!) -> CFURL! { taken(_CFBundleCopyAuxiliaryExecutableURL(a?.raw, b)) }
@_silgen_name("CFBundleCopyBuiltInPlugInsURL") private func _CFBundleCopyBuiltInPlugInsURL(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFBundleCopyBuiltInPlugInsURL(_ a: CFBundle!) -> CFURL! { taken(_CFBundleCopyBuiltInPlugInsURL(a?.raw)) }
@_silgen_name("CFBundleCopyBundleLocalizations") private func _CFBundleCopyBundleLocalizations(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFBundleCopyBundleLocalizations(_ a: CFBundle!) -> CFArray! { taken(_CFBundleCopyBundleLocalizations(a?.raw)) }
@_silgen_name("CFBundleCopyBundleURL") private func _CFBundleCopyBundleURL(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFBundleCopyBundleURL(_ a: CFBundle!) -> CFURL! { taken(_CFBundleCopyBundleURL(a?.raw)) }
@_silgen_name("CFBundleCopyExecutableArchitectures") private func _CFBundleCopyExecutableArchitectures(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFBundleCopyExecutableArchitectures(_ a: CFBundle!) -> CFArray! { taken(_CFBundleCopyExecutableArchitectures(a?.raw)) }
@_silgen_name("CFBundleCopyExecutableArchitecturesForURL") private func _CFBundleCopyExecutableArchitecturesForURL(_ a: CFURL?) -> UnsafeRawPointer?
public func CFBundleCopyExecutableArchitecturesForURL(_ a: CFURL!) -> CFArray! { taken(_CFBundleCopyExecutableArchitecturesForURL(a)) }
@_silgen_name("CFBundleCopyExecutableURL") private func _CFBundleCopyExecutableURL(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFBundleCopyExecutableURL(_ a: CFBundle!) -> CFURL! { taken(_CFBundleCopyExecutableURL(a?.raw)) }
@_silgen_name("CFBundleCopyInfoDictionaryForURL") private func _CFBundleCopyInfoDictionaryForURL(_ a: CFURL?) -> UnsafeRawPointer?
public func CFBundleCopyInfoDictionaryForURL(_ a: CFURL!) -> CFDictionary! { taken(_CFBundleCopyInfoDictionaryForURL(a)) }
@_silgen_name("CFBundleCopyInfoDictionaryInDirectory") private func _CFBundleCopyInfoDictionaryInDirectory(_ a: CFURL?) -> UnsafeRawPointer?
public func CFBundleCopyInfoDictionaryInDirectory(_ a: CFURL!) -> CFDictionary! { taken(_CFBundleCopyInfoDictionaryInDirectory(a)) }
@_silgen_name("CFBundleCopyLocalizationsForPreferences") private func _CFBundleCopyLocalizationsForPreferences(_ a: CFArray?, _ b: CFArray?) -> UnsafeRawPointer?
public func CFBundleCopyLocalizationsForPreferences(_ a: CFArray!, _ b: CFArray!) -> CFArray! { taken(_CFBundleCopyLocalizationsForPreferences(a, b)) }
@_silgen_name("CFBundleCopyLocalizationsForURL") private func _CFBundleCopyLocalizationsForURL(_ a: CFURL?) -> UnsafeRawPointer?
public func CFBundleCopyLocalizationsForURL(_ a: CFURL!) -> CFArray! { taken(_CFBundleCopyLocalizationsForURL(a)) }
@_silgen_name("CFBundleCopyLocalizedString") private func _CFBundleCopyLocalizedString(_ a: UnsafeMutableRawPointer?, _ b: CFString?, _ c: CFString?, _ d: CFString?) -> UnsafeRawPointer?
public func CFBundleCopyLocalizedString(_ a: CFBundle!, _ b: CFString!, _ c: CFString!, _ d: CFString!) -> CFString! { taken(_CFBundleCopyLocalizedString(a?.raw, b, c, d)) }
@_silgen_name("CFBundleCopyPreferredLocalizationsFromArray") private func _CFBundleCopyPreferredLocalizationsFromArray(_ a: CFArray?) -> UnsafeRawPointer?
public func CFBundleCopyPreferredLocalizationsFromArray(_ a: CFArray!) -> CFArray! { taken(_CFBundleCopyPreferredLocalizationsFromArray(a)) }
@_silgen_name("CFBundleCopyPrivateFrameworksURL") private func _CFBundleCopyPrivateFrameworksURL(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFBundleCopyPrivateFrameworksURL(_ a: CFBundle!) -> CFURL! { taken(_CFBundleCopyPrivateFrameworksURL(a?.raw)) }
@_silgen_name("CFBundleCopyResourceURL") private func _CFBundleCopyResourceURL(_ a: UnsafeMutableRawPointer?, _ b: CFString?, _ c: CFString?, _ d: CFString?) -> UnsafeRawPointer?
public func CFBundleCopyResourceURL(_ a: CFBundle!, _ b: CFString!, _ c: CFString!, _ d: CFString!) -> CFURL! { taken(_CFBundleCopyResourceURL(a?.raw, b, c, d)) }
@_silgen_name("CFBundleCopyResourceURLForLocalization") private func _CFBundleCopyResourceURLForLocalization(_ a: UnsafeMutableRawPointer?, _ b: CFString?, _ c: CFString?, _ d: CFString?, _ e: CFString?) -> UnsafeRawPointer?
public func CFBundleCopyResourceURLForLocalization(_ a: CFBundle!, _ b: CFString!, _ c: CFString!, _ d: CFString!, _ e: CFString!) -> CFURL! { taken(_CFBundleCopyResourceURLForLocalization(a?.raw, b, c, d, e)) }
@_silgen_name("CFBundleCopyResourceURLInDirectory") private func _CFBundleCopyResourceURLInDirectory(_ a: CFURL?, _ b: CFString?, _ c: CFString?, _ d: CFString?) -> UnsafeRawPointer?
public func CFBundleCopyResourceURLInDirectory(_ a: CFURL!, _ b: CFString!, _ c: CFString!, _ d: CFString!) -> CFURL! { taken(_CFBundleCopyResourceURLInDirectory(a, b, c, d)) }
@_silgen_name("CFBundleCopyResourceURLsOfType") private func _CFBundleCopyResourceURLsOfType(_ a: UnsafeMutableRawPointer?, _ b: CFString?, _ c: CFString?) -> UnsafeRawPointer?
public func CFBundleCopyResourceURLsOfType(_ a: CFBundle!, _ b: CFString!, _ c: CFString!) -> CFArray! { taken(_CFBundleCopyResourceURLsOfType(a?.raw, b, c)) }
@_silgen_name("CFBundleCopyResourceURLsOfTypeForLocalization") private func _CFBundleCopyResourceURLsOfTypeForLocalization(_ a: UnsafeMutableRawPointer?, _ b: CFString?, _ c: CFString?, _ d: CFString?) -> UnsafeRawPointer?
public func CFBundleCopyResourceURLsOfTypeForLocalization(_ a: CFBundle!, _ b: CFString!, _ c: CFString!, _ d: CFString!) -> CFArray! { taken(_CFBundleCopyResourceURLsOfTypeForLocalization(a?.raw, b, c, d)) }
@_silgen_name("CFBundleCopyResourceURLsOfTypeInDirectory") private func _CFBundleCopyResourceURLsOfTypeInDirectory(_ a: CFURL?, _ b: CFString?, _ c: CFString?) -> UnsafeRawPointer?
public func CFBundleCopyResourceURLsOfTypeInDirectory(_ a: CFURL!, _ b: CFString!, _ c: CFString!) -> CFArray! { taken(_CFBundleCopyResourceURLsOfTypeInDirectory(a, b, c)) }
@_silgen_name("CFBundleCopyResourcesDirectoryURL") private func _CFBundleCopyResourcesDirectoryURL(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFBundleCopyResourcesDirectoryURL(_ a: CFBundle!) -> CFURL! { taken(_CFBundleCopyResourcesDirectoryURL(a?.raw)) }
@_silgen_name("CFBundleCopySharedFrameworksURL") private func _CFBundleCopySharedFrameworksURL(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFBundleCopySharedFrameworksURL(_ a: CFBundle!) -> CFURL! { taken(_CFBundleCopySharedFrameworksURL(a?.raw)) }
@_silgen_name("CFBundleCopySharedSupportURL") private func _CFBundleCopySharedSupportURL(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFBundleCopySharedSupportURL(_ a: CFBundle!) -> CFURL! { taken(_CFBundleCopySharedSupportURL(a?.raw)) }
@_silgen_name("CFBundleCopySupportFilesDirectoryURL") private func _CFBundleCopySupportFilesDirectoryURL(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFBundleCopySupportFilesDirectoryURL(_ a: CFBundle!) -> CFURL! { taken(_CFBundleCopySupportFilesDirectoryURL(a?.raw)) }
@_silgen_name("CFBundleCreate") private func _CFBundleCreate(_ a: UnsafeRawPointer?, _ b: CFURL?) -> UnsafeMutableRawPointer?
public func CFBundleCreate(_ a: CFAllocator!, _ b: CFURL!) -> CFBundle! { _CFBundleCreate(plain(a), b).map { CFBundle($0, owned: true) } }
@_silgen_name("CFBundleCreateBundlesFromDirectory") private func _CFBundleCreateBundlesFromDirectory(_ a: UnsafeRawPointer?, _ b: CFURL?, _ c: CFString?) -> UnsafeRawPointer?
public func CFBundleCreateBundlesFromDirectory(_ a: CFAllocator!, _ b: CFURL!, _ c: CFString!) -> CFArray! { taken(_CFBundleCreateBundlesFromDirectory(plain(a), b, c)) }
@_silgen_name("CFBundleGetAllBundles") private func _CFBundleGetAllBundles() -> UnsafeRawPointer?
public func CFBundleGetAllBundles() -> CFArray! { borrowed(_CFBundleGetAllBundles()) }
@_silgen_name("CFBundleGetBundleWithIdentifier") private func _CFBundleGetBundleWithIdentifier(_ a: CFString?) -> UnsafeMutableRawPointer?
public func CFBundleGetBundleWithIdentifier(_ a: CFString!) -> CFBundle! { _CFBundleGetBundleWithIdentifier(a).map { CFBundle($0, owned: false) } }
@_silgen_name("CFBundleGetDataPointerForName") private func _CFBundleGetDataPointerForName(_ a: UnsafeMutableRawPointer?, _ b: CFString?) -> UnsafeMutableRawPointer?
public func CFBundleGetDataPointerForName(_ a: CFBundle!, _ b: CFString!) -> UnsafeMutableRawPointer! { _CFBundleGetDataPointerForName(a?.raw, b) }
@_silgen_name("CFBundleGetDataPointersForNames") private func _CFBundleGetDataPointersForNames(_ a: UnsafeMutableRawPointer?, _ b: CFArray?, _ c: UnsafeMutablePointer<UnsafeMutableRawPointer?>?)
public func CFBundleGetDataPointersForNames(_ a: CFBundle!, _ b: CFArray!, _ c: UnsafeMutablePointer<UnsafeMutableRawPointer?>!) { _CFBundleGetDataPointersForNames(a?.raw, b, c) }
@_silgen_name("CFBundleGetDevelopmentRegion") private func _CFBundleGetDevelopmentRegion(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFBundleGetDevelopmentRegion(_ a: CFBundle!) -> CFString! { borrowed(_CFBundleGetDevelopmentRegion(a?.raw)) }
@_silgen_name("CFBundleGetFunctionPointerForName") private func _CFBundleGetFunctionPointerForName(_ a: UnsafeMutableRawPointer?, _ b: CFString?) -> UnsafeMutableRawPointer?
public func CFBundleGetFunctionPointerForName(_ a: CFBundle!, _ b: CFString!) -> UnsafeMutableRawPointer! { _CFBundleGetFunctionPointerForName(a?.raw, b) }
@_silgen_name("CFBundleGetFunctionPointersForNames") private func _CFBundleGetFunctionPointersForNames(_ a: UnsafeMutableRawPointer?, _ b: CFArray?, _ c: UnsafeMutablePointer<UnsafeMutableRawPointer?>?)
public func CFBundleGetFunctionPointersForNames(_ a: CFBundle!, _ b: CFArray!, _ c: UnsafeMutablePointer<UnsafeMutableRawPointer?>!) { _CFBundleGetFunctionPointersForNames(a?.raw, b, c) }
@_silgen_name("CFBundleGetIdentifier") private func _CFBundleGetIdentifier(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFBundleGetIdentifier(_ a: CFBundle!) -> CFString! { borrowed(_CFBundleGetIdentifier(a?.raw)) }
@_silgen_name("CFBundleGetInfoDictionary") private func _CFBundleGetInfoDictionary(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFBundleGetInfoDictionary(_ a: CFBundle!) -> CFDictionary! { borrowed(_CFBundleGetInfoDictionary(a?.raw)) }
@_silgen_name("CFBundleGetLocalInfoDictionary") private func _CFBundleGetLocalInfoDictionary(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFBundleGetLocalInfoDictionary(_ a: CFBundle!) -> CFDictionary! { borrowed(_CFBundleGetLocalInfoDictionary(a?.raw)) }
@_silgen_name("CFBundleGetMainBundle") private func _CFBundleGetMainBundle() -> UnsafeMutableRawPointer?
public func CFBundleGetMainBundle() -> CFBundle! { _CFBundleGetMainBundle().map { CFBundle($0, owned: false) } }
@_silgen_name("CFBundleGetPackageInfo") private func _CFBundleGetPackageInfo(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutablePointer<UInt32>?, _ c: UnsafeMutablePointer<UInt32>?)
public func CFBundleGetPackageInfo(_ a: CFBundle!, _ b: UnsafeMutablePointer<UInt32>!, _ c: UnsafeMutablePointer<UInt32>!) { _CFBundleGetPackageInfo(a?.raw, b, c) }
@_silgen_name("CFBundleGetPackageInfoInDirectory") private func _CFBundleGetPackageInfoInDirectory(_ a: CFURL?, _ b: UnsafeMutablePointer<UInt32>?, _ c: UnsafeMutablePointer<UInt32>?) -> UInt8
public func CFBundleGetPackageInfoInDirectory(_ a: CFURL!, _ b: UnsafeMutablePointer<UInt32>!, _ c: UnsafeMutablePointer<UInt32>!) -> Bool { _CFBundleGetPackageInfoInDirectory(a, b, c) != 0 }
@_silgen_name("CFBundleGetTypeID") private func _CFBundleGetTypeID() -> CFTypeID
public func CFBundleGetTypeID() -> CFTypeID { _CFBundleGetTypeID() }
@_silgen_name("CFBundleGetValueForInfoDictionaryKey") private func _CFBundleGetValueForInfoDictionaryKey(_ a: UnsafeMutableRawPointer?, _ b: CFString?) -> UnsafeRawPointer?
public func CFBundleGetValueForInfoDictionaryKey(_ a: CFBundle!, _ b: CFString!) -> CFTypeRef! { borrowed(_CFBundleGetValueForInfoDictionaryKey(a?.raw, b)) }
@_silgen_name("CFBundleGetVersionNumber") private func _CFBundleGetVersionNumber(_ a: UnsafeMutableRawPointer?) -> UInt32
public func CFBundleGetVersionNumber(_ a: CFBundle!) -> UInt32 { _CFBundleGetVersionNumber(a?.raw) }
@_silgen_name("CFBundleIsExecutableLoaded") private func _CFBundleIsExecutableLoaded(_ a: UnsafeMutableRawPointer?) -> UInt8
@discardableResult public func CFBundleIsExecutableLoaded(_ a: CFBundle!) -> Bool { _CFBundleIsExecutableLoaded(a?.raw) != 0 }
@_silgen_name("CFBundleLoadExecutable") private func _CFBundleLoadExecutable(_ a: UnsafeMutableRawPointer?) -> UInt8
@discardableResult public func CFBundleLoadExecutable(_ a: CFBundle!) -> Bool { _CFBundleLoadExecutable(a?.raw) != 0 }
@_silgen_name("CFBundleLoadExecutableAndReturnError") private func _CFBundleLoadExecutableAndReturnError(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> UInt8
@discardableResult public func CFBundleLoadExecutableAndReturnError(_ a: CFBundle!, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool { _CFBundleLoadExecutableAndReturnError(a?.raw, b) != 0 }
@_silgen_name("CFBundlePreflightExecutable") private func _CFBundlePreflightExecutable(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> UInt8
public func CFBundlePreflightExecutable(_ a: CFBundle!, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool { _CFBundlePreflightExecutable(a?.raw, b) != 0 }
@_silgen_name("CFBundleUnloadExecutable") private func _CFBundleUnloadExecutable(_ a: UnsafeMutableRawPointer?)
public func CFBundleUnloadExecutable(_ a: CFBundle!) { _CFBundleUnloadExecutable(a?.raw) }
@_silgen_name("CFCalendarGetTypeID") private func _CFCalendarGetTypeID() -> CFTypeID
public func CFCalendarGetTypeID() -> CFTypeID { _CFCalendarGetTypeID() }
@_silgen_name("CFCharacterSetAddCharactersInRange") private func _CFCharacterSetAddCharactersInRange(_ a: CFMutableCharacterSet?, _ b: CFRange)
public func CFCharacterSetAddCharactersInRange(_ a: CFMutableCharacterSet!, _ b: CFRange) { _CFCharacterSetAddCharactersInRange(a, b) }
@_silgen_name("CFCharacterSetAddCharactersInString") private func _CFCharacterSetAddCharactersInString(_ a: CFMutableCharacterSet?, _ b: CFString?)
public func CFCharacterSetAddCharactersInString(_ a: CFMutableCharacterSet!, _ b: CFString!) { _CFCharacterSetAddCharactersInString(a, b) }
@_silgen_name("CFCharacterSetCreateBitmapRepresentation") private func _CFCharacterSetCreateBitmapRepresentation(_ a: UnsafeRawPointer?, _ b: CFCharacterSet?) -> UnsafeRawPointer?
public func CFCharacterSetCreateBitmapRepresentation(_ a: CFAllocator!, _ b: CFCharacterSet!) -> CFData! { taken(_CFCharacterSetCreateBitmapRepresentation(plain(a), b)) }
@_silgen_name("CFCharacterSetCreateCopy") private func _CFCharacterSetCreateCopy(_ a: UnsafeRawPointer?, _ b: CFCharacterSet?) -> UnsafeRawPointer?
public func CFCharacterSetCreateCopy(_ a: CFAllocator!, _ b: CFCharacterSet!) -> CFCharacterSet! { taken(_CFCharacterSetCreateCopy(plain(a), b)) }
@_silgen_name("CFCharacterSetCreateInvertedSet") private func _CFCharacterSetCreateInvertedSet(_ a: UnsafeRawPointer?, _ b: CFCharacterSet?) -> UnsafeRawPointer?
public func CFCharacterSetCreateInvertedSet(_ a: CFAllocator!, _ b: CFCharacterSet!) -> CFCharacterSet! { taken(_CFCharacterSetCreateInvertedSet(plain(a), b)) }
@_silgen_name("CFCharacterSetCreateMutable") private func _CFCharacterSetCreateMutable(_ a: UnsafeRawPointer?) -> UnsafeRawPointer?
public func CFCharacterSetCreateMutable(_ a: CFAllocator!) -> CFMutableCharacterSet! { taken(_CFCharacterSetCreateMutable(plain(a))) }
@_silgen_name("CFCharacterSetCreateMutableCopy") private func _CFCharacterSetCreateMutableCopy(_ a: UnsafeRawPointer?, _ b: CFCharacterSet?) -> UnsafeRawPointer?
public func CFCharacterSetCreateMutableCopy(_ a: CFAllocator!, _ b: CFCharacterSet!) -> CFMutableCharacterSet! { taken(_CFCharacterSetCreateMutableCopy(plain(a), b)) }
@_silgen_name("CFCharacterSetCreateWithBitmapRepresentation") private func _CFCharacterSetCreateWithBitmapRepresentation(_ a: UnsafeRawPointer?, _ b: CFData?) -> UnsafeRawPointer?
public func CFCharacterSetCreateWithBitmapRepresentation(_ a: CFAllocator!, _ b: CFData!) -> CFCharacterSet! { taken(_CFCharacterSetCreateWithBitmapRepresentation(plain(a), b)) }
@_silgen_name("CFCharacterSetCreateWithCharactersInRange") private func _CFCharacterSetCreateWithCharactersInRange(_ a: UnsafeRawPointer?, _ b: CFRange) -> UnsafeRawPointer?
public func CFCharacterSetCreateWithCharactersInRange(_ a: CFAllocator!, _ b: CFRange) -> CFCharacterSet! { taken(_CFCharacterSetCreateWithCharactersInRange(plain(a), b)) }
@_silgen_name("CFCharacterSetCreateWithCharactersInString") private func _CFCharacterSetCreateWithCharactersInString(_ a: UnsafeRawPointer?, _ b: CFString?) -> UnsafeRawPointer?
public func CFCharacterSetCreateWithCharactersInString(_ a: CFAllocator!, _ b: CFString!) -> CFCharacterSet! { taken(_CFCharacterSetCreateWithCharactersInString(plain(a), b)) }
@_silgen_name("CFCharacterSetGetPredefined") private func _CFCharacterSetGetPredefined(_ a: Int) -> UnsafeRawPointer?
public func CFCharacterSetGetPredefined(_ a: CFCharacterSetPredefinedSet) -> CFCharacterSet! { borrowed(_CFCharacterSetGetPredefined(a.rawValue)) }
@_silgen_name("CFCharacterSetGetTypeID") private func _CFCharacterSetGetTypeID() -> CFTypeID
public func CFCharacterSetGetTypeID() -> CFTypeID { _CFCharacterSetGetTypeID() }
@_silgen_name("CFCharacterSetHasMemberInPlane") private func _CFCharacterSetHasMemberInPlane(_ a: CFCharacterSet?, _ b: CFIndex) -> UInt8
@discardableResult public func CFCharacterSetHasMemberInPlane(_ a: CFCharacterSet!, _ b: CFIndex) -> Bool { _CFCharacterSetHasMemberInPlane(a, b) != 0 }
@_silgen_name("CFCharacterSetIntersect") private func _CFCharacterSetIntersect(_ a: CFMutableCharacterSet?, _ b: CFCharacterSet?)
public func CFCharacterSetIntersect(_ a: CFMutableCharacterSet!, _ b: CFCharacterSet!) { _CFCharacterSetIntersect(a, b) }
@_silgen_name("CFCharacterSetInvert") private func _CFCharacterSetInvert(_ a: CFMutableCharacterSet?)
public func CFCharacterSetInvert(_ a: CFMutableCharacterSet!) { _CFCharacterSetInvert(a) }
@_silgen_name("CFCharacterSetIsCharacterMember") private func _CFCharacterSetIsCharacterMember(_ a: CFCharacterSet?, _ b: UniChar) -> UInt8
@discardableResult public func CFCharacterSetIsCharacterMember(_ a: CFCharacterSet!, _ b: UniChar) -> Bool { _CFCharacterSetIsCharacterMember(a, b) != 0 }
@_silgen_name("CFCharacterSetIsLongCharacterMember") private func _CFCharacterSetIsLongCharacterMember(_ a: CFCharacterSet?, _ b: UTF32Char) -> UInt8
@discardableResult public func CFCharacterSetIsLongCharacterMember(_ a: CFCharacterSet!, _ b: UTF32Char) -> Bool { _CFCharacterSetIsLongCharacterMember(a, b) != 0 }
@_silgen_name("CFCharacterSetIsSupersetOfSet") private func _CFCharacterSetIsSupersetOfSet(_ a: CFCharacterSet?, _ b: CFCharacterSet?) -> UInt8
@discardableResult public func CFCharacterSetIsSupersetOfSet(_ a: CFCharacterSet!, _ b: CFCharacterSet!) -> Bool { _CFCharacterSetIsSupersetOfSet(a, b) != 0 }
@_silgen_name("CFCharacterSetRemoveCharactersInRange") private func _CFCharacterSetRemoveCharactersInRange(_ a: CFMutableCharacterSet?, _ b: CFRange)
public func CFCharacterSetRemoveCharactersInRange(_ a: CFMutableCharacterSet!, _ b: CFRange) { _CFCharacterSetRemoveCharactersInRange(a, b) }
@_silgen_name("CFCharacterSetRemoveCharactersInString") private func _CFCharacterSetRemoveCharactersInString(_ a: CFMutableCharacterSet?, _ b: CFString?)
public func CFCharacterSetRemoveCharactersInString(_ a: CFMutableCharacterSet!, _ b: CFString!) { _CFCharacterSetRemoveCharactersInString(a, b) }
@_silgen_name("CFCharacterSetUnion") private func _CFCharacterSetUnion(_ a: CFMutableCharacterSet?, _ b: CFCharacterSet?)
public func CFCharacterSetUnion(_ a: CFMutableCharacterSet!, _ b: CFCharacterSet!) { _CFCharacterSetUnion(a, b) }
@_silgen_name("CFCopyHomeDirectoryURL") private func _CFCopyHomeDirectoryURL() -> UnsafeRawPointer?
public func CFCopyHomeDirectoryURL() -> CFURL! { taken(_CFCopyHomeDirectoryURL()) }
@_silgen_name("CFCopyTypeIDDescription") private func _CFCopyTypeIDDescription(_ a: CFTypeID) -> UnsafeRawPointer?
public func CFCopyTypeIDDescription(_ a: CFTypeID) -> CFString! { taken(_CFCopyTypeIDDescription(a)) }
@_silgen_name("CFDataAppendBytes") private func _CFDataAppendBytes(_ a: CFMutableData?, _ b: UnsafePointer<UInt8>?, _ c: CFIndex)
public func CFDataAppendBytes(_ a: CFMutableData!, _ b: UnsafePointer<UInt8>!, _ c: CFIndex) { _CFDataAppendBytes(a, b, c) }
@_silgen_name("CFDataCreate") private func _CFDataCreate(_ a: UnsafeRawPointer?, _ b: UnsafePointer<UInt8>?, _ c: CFIndex) -> UnsafeRawPointer?
public func CFDataCreate(_ a: CFAllocator!, _ b: UnsafePointer<UInt8>!, _ c: CFIndex) -> CFData! { taken(_CFDataCreate(plain(a), b, c)) }
@_silgen_name("CFDataCreateCopy") private func _CFDataCreateCopy(_ a: UnsafeRawPointer?, _ b: CFData?) -> UnsafeRawPointer?
public func CFDataCreateCopy(_ a: CFAllocator!, _ b: CFData!) -> CFData! { taken(_CFDataCreateCopy(plain(a), b)) }
@_silgen_name("CFDataCreateMutableCopy") private func _CFDataCreateMutableCopy(_ a: UnsafeRawPointer?, _ b: CFIndex, _ c: CFData?) -> UnsafeRawPointer?
public func CFDataCreateMutableCopy(_ a: CFAllocator!, _ b: CFIndex, _ c: CFData!) -> CFMutableData! { taken(_CFDataCreateMutableCopy(plain(a), b, c)) }
@_silgen_name("CFDataCreateWithBytesNoCopy") private func _CFDataCreateWithBytesNoCopy(_ a: UnsafeRawPointer?, _ b: UnsafePointer<UInt8>?, _ c: CFIndex, _ d: UnsafeRawPointer?) -> UnsafeRawPointer?
public func CFDataCreateWithBytesNoCopy(_ a: CFAllocator!, _ b: UnsafePointer<UInt8>!, _ c: CFIndex, _ d: CFAllocator!) -> CFData! { taken(_CFDataCreateWithBytesNoCopy(plain(a), b, c, plain(d))) }
@_silgen_name("CFDataDeleteBytes") private func _CFDataDeleteBytes(_ a: CFMutableData?, _ b: CFRange)
public func CFDataDeleteBytes(_ a: CFMutableData!, _ b: CFRange) { _CFDataDeleteBytes(a, b) }
@_silgen_name("CFDataFind") private func _CFDataFind(_ a: CFData?, _ b: CFData?, _ c: CFRange, _ d: UInt) -> CFRange
public func CFDataFind(_ a: CFData!, _ b: CFData!, _ c: CFRange, _ d: CFDataSearchFlags) -> CFRange { _CFDataFind(a, b, c, d.rawValue) }
@_silgen_name("CFDataGetBytes") private func _CFDataGetBytes(_ a: CFData?, _ b: CFRange, _ c: UnsafeMutablePointer<UInt8>?)
public func CFDataGetBytes(_ a: CFData!, _ b: CFRange, _ c: UnsafeMutablePointer<UInt8>!) { _CFDataGetBytes(a, b, c) }
@_silgen_name("CFDataGetMutableBytePtr") private func _CFDataGetMutableBytePtr(_ a: CFMutableData?) -> UnsafeMutablePointer<UInt8>?
public func CFDataGetMutableBytePtr(_ a: CFMutableData!) -> UnsafeMutablePointer<UInt8>! { _CFDataGetMutableBytePtr(a) }
@_silgen_name("CFDataIncreaseLength") private func _CFDataIncreaseLength(_ a: CFMutableData?, _ b: CFIndex)
public func CFDataIncreaseLength(_ a: CFMutableData!, _ b: CFIndex) { _CFDataIncreaseLength(a, b) }
@_silgen_name("CFDataReplaceBytes") private func _CFDataReplaceBytes(_ a: CFMutableData?, _ b: CFRange, _ c: UnsafePointer<UInt8>?, _ d: CFIndex)
public func CFDataReplaceBytes(_ a: CFMutableData!, _ b: CFRange, _ c: UnsafePointer<UInt8>!, _ d: CFIndex) { _CFDataReplaceBytes(a, b, c, d) }
@_silgen_name("CFDataSetLength") private func _CFDataSetLength(_ a: CFMutableData?, _ b: CFIndex)
public func CFDataSetLength(_ a: CFMutableData!, _ b: CFIndex) { _CFDataSetLength(a, b) }
@_silgen_name("CFDateCompare") private func _CFDateCompare(_ a: CFDate?, _ b: CFDate?, _ c: UnsafeMutableRawPointer?) -> Int
public func CFDateCompare(_ a: CFDate!, _ b: CFDate!, _ c: UnsafeMutableRawPointer!) -> CFComparisonResult { CFComparisonResult(rawValue: _CFDateCompare(a, b, c))! }
@_silgen_name("CFDateCreate") private func _CFDateCreate(_ a: UnsafeRawPointer?, _ b: CFAbsoluteTime) -> UnsafeRawPointer?
public func CFDateCreate(_ a: CFAllocator!, _ b: CFAbsoluteTime) -> CFDate! { taken(_CFDateCreate(plain(a), b)) }
@_silgen_name("CFDateFormatterCopyProperty") private func _CFDateFormatterCopyProperty(_ a: UnsafeMutableRawPointer?, _ b: CFString?) -> UnsafeRawPointer?
public func CFDateFormatterCopyProperty(_ a: CFDateFormatter!, _ b: CFDateFormatterKey!) -> CFTypeRef! { taken(_CFDateFormatterCopyProperty(a?.raw, b?.rawValue)) }
@_silgen_name("CFDateFormatterCreate") private func _CFDateFormatterCreate(_ a: UnsafeRawPointer?, _ b: UnsafeRawPointer?, _ c: Int, _ d: Int) -> UnsafeMutableRawPointer?
public func CFDateFormatterCreate(_ a: CFAllocator!, _ b: CFLocale!, _ c: CFDateFormatterStyle, _ d: CFDateFormatterStyle) -> CFDateFormatter! { _CFDateFormatterCreate(plain(a), native(b), c.rawValue, d.rawValue).map { CFDateFormatter($0, owned: true) } }
@_silgen_name("CFDateFormatterCreateDateFormatFromTemplate") private func _CFDateFormatterCreateDateFormatFromTemplate(_ a: UnsafeRawPointer?, _ b: CFString?, _ c: CFOptionFlags, _ d: UnsafeRawPointer?) -> UnsafeRawPointer?
public func CFDateFormatterCreateDateFormatFromTemplate(_ a: CFAllocator!, _ b: CFString!, _ c: CFOptionFlags, _ d: CFLocale!) -> CFString! { taken(_CFDateFormatterCreateDateFormatFromTemplate(plain(a), b, c, native(d))) }
@_silgen_name("CFDateFormatterCreateDateFromString") private func _CFDateFormatterCreateDateFromString(_ a: UnsafeRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFString?, _ d: UnsafeMutablePointer<CFRange>?) -> UnsafeRawPointer?
public func CFDateFormatterCreateDateFromString(_ a: CFAllocator!, _ b: CFDateFormatter!, _ c: CFString!, _ d: UnsafeMutablePointer<CFRange>!) -> CFDate! { taken(_CFDateFormatterCreateDateFromString(plain(a), b?.raw, c, d)) }
@_silgen_name("CFDateFormatterCreateISO8601Formatter") private func _CFDateFormatterCreateISO8601Formatter(_ a: UnsafeRawPointer?, _ b: UInt) -> UnsafeMutableRawPointer?
public func CFDateFormatterCreateISO8601Formatter(_ a: CFAllocator!, _ b: CFISO8601DateFormatOptions) -> CFDateFormatter! { _CFDateFormatterCreateISO8601Formatter(plain(a), b.rawValue).map { CFDateFormatter($0, owned: true) } }
@_silgen_name("CFDateFormatterCreateStringWithAbsoluteTime") private func _CFDateFormatterCreateStringWithAbsoluteTime(_ a: UnsafeRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFAbsoluteTime) -> UnsafeRawPointer?
public func CFDateFormatterCreateStringWithAbsoluteTime(_ a: CFAllocator!, _ b: CFDateFormatter!, _ c: CFAbsoluteTime) -> CFString! { taken(_CFDateFormatterCreateStringWithAbsoluteTime(plain(a), b?.raw, c)) }
@_silgen_name("CFDateFormatterCreateStringWithDate") private func _CFDateFormatterCreateStringWithDate(_ a: UnsafeRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFDate?) -> UnsafeRawPointer?
public func CFDateFormatterCreateStringWithDate(_ a: CFAllocator!, _ b: CFDateFormatter!, _ c: CFDate!) -> CFString! { taken(_CFDateFormatterCreateStringWithDate(plain(a), b?.raw, c)) }
@_silgen_name("CFDateFormatterGetAbsoluteTimeFromString") private func _CFDateFormatterGetAbsoluteTimeFromString(_ a: UnsafeMutableRawPointer?, _ b: CFString?, _ c: UnsafeMutablePointer<CFRange>?, _ d: UnsafeMutablePointer<CFAbsoluteTime>?) -> UInt8
public func CFDateFormatterGetAbsoluteTimeFromString(_ a: CFDateFormatter!, _ b: CFString!, _ c: UnsafeMutablePointer<CFRange>!, _ d: UnsafeMutablePointer<CFAbsoluteTime>!) -> Bool { _CFDateFormatterGetAbsoluteTimeFromString(a?.raw, b, c, d) != 0 }
@_silgen_name("CFDateFormatterGetDateStyle") private func _CFDateFormatterGetDateStyle(_ a: UnsafeMutableRawPointer?) -> Int
public func CFDateFormatterGetDateStyle(_ a: CFDateFormatter!) -> CFDateFormatterStyle { CFDateFormatterStyle(rawValue: _CFDateFormatterGetDateStyle(a?.raw))! }
@_silgen_name("CFDateFormatterGetFormat") private func _CFDateFormatterGetFormat(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFDateFormatterGetFormat(_ a: CFDateFormatter!) -> CFString! { borrowed(_CFDateFormatterGetFormat(a?.raw)) }
@_silgen_name("CFDateFormatterGetLocale") private func _CFDateFormatterGetLocale(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFDateFormatterGetLocale(_ a: CFDateFormatter!) -> CFLocale! { borrowed(_CFDateFormatterGetLocale(a?.raw)) }
@_silgen_name("CFDateFormatterGetTimeStyle") private func _CFDateFormatterGetTimeStyle(_ a: UnsafeMutableRawPointer?) -> Int
public func CFDateFormatterGetTimeStyle(_ a: CFDateFormatter!) -> CFDateFormatterStyle { CFDateFormatterStyle(rawValue: _CFDateFormatterGetTimeStyle(a?.raw))! }
@_silgen_name("CFDateFormatterGetTypeID") private func _CFDateFormatterGetTypeID() -> CFTypeID
public func CFDateFormatterGetTypeID() -> CFTypeID { _CFDateFormatterGetTypeID() }
@_silgen_name("CFDateFormatterSetFormat") private func _CFDateFormatterSetFormat(_ a: UnsafeMutableRawPointer?, _ b: CFString?)
public func CFDateFormatterSetFormat(_ a: CFDateFormatter!, _ b: CFString!) { _CFDateFormatterSetFormat(a?.raw, b) }
@_silgen_name("CFDateFormatterSetProperty") private func _CFDateFormatterSetProperty(_ a: UnsafeMutableRawPointer?, _ b: CFString?, _ c: UnsafeRawPointer?)
public func CFDateFormatterSetProperty(_ a: CFDateFormatter!, _ b: CFString!, _ c: CFTypeRef!) { _CFDateFormatterSetProperty(a?.raw, b, native(c)) }
@_silgen_name("CFDateGetAbsoluteTime") private func _CFDateGetAbsoluteTime(_ a: CFDate?) -> CFAbsoluteTime
public func CFDateGetAbsoluteTime(_ a: CFDate!) -> CFAbsoluteTime { _CFDateGetAbsoluteTime(a) }
@_silgen_name("CFDateGetTimeIntervalSinceDate") private func _CFDateGetTimeIntervalSinceDate(_ a: CFDate?, _ b: CFDate?) -> CFTimeInterval
public func CFDateGetTimeIntervalSinceDate(_ a: CFDate!, _ b: CFDate!) -> CFTimeInterval { _CFDateGetTimeIntervalSinceDate(a, b) }
@_silgen_name("CFDictionaryAddValue") private func _CFDictionaryAddValue(_ a: CFMutableDictionary?, _ b: UnsafeRawPointer?, _ c: UnsafeRawPointer?)
public func CFDictionaryAddValue(_ a: CFMutableDictionary!, _ b: UnsafeRawPointer!, _ c: UnsafeRawPointer!) { _CFDictionaryAddValue(a, b, c) }
@_silgen_name("CFDictionaryContainsKey") private func _CFDictionaryContainsKey(_ a: CFDictionary?, _ b: UnsafeRawPointer?) -> UInt8
public func CFDictionaryContainsKey(_ a: CFDictionary!, _ b: UnsafeRawPointer!) -> Bool { _CFDictionaryContainsKey(a, b) != 0 }
@_silgen_name("CFDictionaryContainsValue") private func _CFDictionaryContainsValue(_ a: CFDictionary?, _ b: UnsafeRawPointer?) -> UInt8
public func CFDictionaryContainsValue(_ a: CFDictionary!, _ b: UnsafeRawPointer!) -> Bool { _CFDictionaryContainsValue(a, b) != 0 }
@_silgen_name("CFDictionaryGetCountOfKey") private func _CFDictionaryGetCountOfKey(_ a: CFDictionary?, _ b: UnsafeRawPointer?) -> CFIndex
public func CFDictionaryGetCountOfKey(_ a: CFDictionary!, _ b: UnsafeRawPointer!) -> CFIndex { _CFDictionaryGetCountOfKey(a, b) }
@_silgen_name("CFDictionaryGetCountOfValue") private func _CFDictionaryGetCountOfValue(_ a: CFDictionary?, _ b: UnsafeRawPointer?) -> CFIndex
public func CFDictionaryGetCountOfValue(_ a: CFDictionary!, _ b: UnsafeRawPointer!) -> CFIndex { _CFDictionaryGetCountOfValue(a, b) }
@_silgen_name("CFDictionaryGetKeysAndValues") private func _CFDictionaryGetKeysAndValues(_ a: CFDictionary?, _ b: UnsafeMutablePointer<UnsafeRawPointer?>?, _ c: UnsafeMutablePointer<UnsafeRawPointer?>?)
public func CFDictionaryGetKeysAndValues(_ a: CFDictionary!, _ b: UnsafeMutablePointer<UnsafeRawPointer?>!, _ c: UnsafeMutablePointer<UnsafeRawPointer?>!) { _CFDictionaryGetKeysAndValues(a, b, c) }
@_silgen_name("CFDictionaryGetValue") private func _CFDictionaryGetValue(_ a: CFDictionary?, _ b: UnsafeRawPointer?) -> UnsafeRawPointer?
public func CFDictionaryGetValue(_ a: CFDictionary!, _ b: UnsafeRawPointer!) -> UnsafeRawPointer! { _CFDictionaryGetValue(a, b) }
@_silgen_name("CFDictionaryRemoveAllValues") private func _CFDictionaryRemoveAllValues(_ a: CFMutableDictionary?)
public func CFDictionaryRemoveAllValues(_ a: CFMutableDictionary!) { _CFDictionaryRemoveAllValues(a) }
@_silgen_name("CFDictionaryRemoveValue") private func _CFDictionaryRemoveValue(_ a: CFMutableDictionary?, _ b: UnsafeRawPointer?)
public func CFDictionaryRemoveValue(_ a: CFMutableDictionary!, _ b: UnsafeRawPointer!) { _CFDictionaryRemoveValue(a, b) }
@_silgen_name("CFDictionaryReplaceValue") private func _CFDictionaryReplaceValue(_ a: CFMutableDictionary?, _ b: UnsafeRawPointer?, _ c: UnsafeRawPointer?)
public func CFDictionaryReplaceValue(_ a: CFMutableDictionary!, _ b: UnsafeRawPointer!, _ c: UnsafeRawPointer!) { _CFDictionaryReplaceValue(a, b, c) }
@_silgen_name("CFDictionarySetValue") private func _CFDictionarySetValue(_ a: CFMutableDictionary?, _ b: UnsafeRawPointer?, _ c: UnsafeRawPointer?)
public func CFDictionarySetValue(_ a: CFMutableDictionary!, _ b: UnsafeRawPointer!, _ c: UnsafeRawPointer!) { _CFDictionarySetValue(a, b, c) }
@_silgen_name("CFHash") private func _CFHash(_ a: UnsafeRawPointer?) -> CFHashCode
public func CFHash(_ a: CFTypeRef!) -> CFHashCode { _CFHash(native(a)) }
@_silgen_name("CFLocaleCopyAvailableLocaleIdentifiers") private func _CFLocaleCopyAvailableLocaleIdentifiers() -> UnsafeRawPointer?
public func CFLocaleCopyAvailableLocaleIdentifiers() -> CFArray! { taken(_CFLocaleCopyAvailableLocaleIdentifiers()) }
@_silgen_name("CFLocaleCopyCommonISOCurrencyCodes") private func _CFLocaleCopyCommonISOCurrencyCodes() -> UnsafeRawPointer?
public func CFLocaleCopyCommonISOCurrencyCodes() -> CFArray! { taken(_CFLocaleCopyCommonISOCurrencyCodes()) }
@_silgen_name("CFLocaleCopyCurrent") private func _CFLocaleCopyCurrent() -> UnsafeRawPointer?
public func CFLocaleCopyCurrent() -> CFLocale! { taken(_CFLocaleCopyCurrent()) }
@_silgen_name("CFLocaleCopyDisplayNameForPropertyValue") private func _CFLocaleCopyDisplayNameForPropertyValue(_ a: UnsafeRawPointer?, _ b: CFString?, _ c: CFString?) -> UnsafeRawPointer?
public func CFLocaleCopyDisplayNameForPropertyValue(_ a: CFLocale!, _ b: CFLocaleKey!, _ c: CFString!) -> CFString! { taken(_CFLocaleCopyDisplayNameForPropertyValue(native(a), b?.rawValue, c)) }
@_silgen_name("CFLocaleCopyISOCountryCodes") private func _CFLocaleCopyISOCountryCodes() -> UnsafeRawPointer?
public func CFLocaleCopyISOCountryCodes() -> CFArray! { taken(_CFLocaleCopyISOCountryCodes()) }
@_silgen_name("CFLocaleCopyISOCurrencyCodes") private func _CFLocaleCopyISOCurrencyCodes() -> UnsafeRawPointer?
public func CFLocaleCopyISOCurrencyCodes() -> CFArray! { taken(_CFLocaleCopyISOCurrencyCodes()) }
@_silgen_name("CFLocaleCopyISOLanguageCodes") private func _CFLocaleCopyISOLanguageCodes() -> UnsafeRawPointer?
public func CFLocaleCopyISOLanguageCodes() -> CFArray! { taken(_CFLocaleCopyISOLanguageCodes()) }
@_silgen_name("CFLocaleCopyPreferredLanguages") private func _CFLocaleCopyPreferredLanguages() -> UnsafeRawPointer?
public func CFLocaleCopyPreferredLanguages() -> CFArray! { taken(_CFLocaleCopyPreferredLanguages()) }
@_silgen_name("CFLocaleCreate") private func _CFLocaleCreate(_ a: UnsafeRawPointer?, _ b: CFString?) -> UnsafeRawPointer?
public func CFLocaleCreate(_ a: CFAllocator!, _ b: CFLocaleIdentifier!) -> CFLocale! { taken(_CFLocaleCreate(plain(a), b?.rawValue)) }
@_silgen_name("CFLocaleCreateCanonicalLanguageIdentifierFromString") private func _CFLocaleCreateCanonicalLanguageIdentifierFromString(_ a: UnsafeRawPointer?, _ b: CFString?) -> UnsafeRawPointer?
public func CFLocaleCreateCanonicalLanguageIdentifierFromString(_ a: CFAllocator!, _ b: CFString!) -> CFLocaleIdentifier! { (taken(_CFLocaleCreateCanonicalLanguageIdentifierFromString(plain(a), b)) as CFString?).map { CFLocaleIdentifier(rawValue: $0) } }
@_silgen_name("CFLocaleCreateCanonicalLocaleIdentifierFromString") private func _CFLocaleCreateCanonicalLocaleIdentifierFromString(_ a: UnsafeRawPointer?, _ b: CFString?) -> UnsafeRawPointer?
public func CFLocaleCreateCanonicalLocaleIdentifierFromString(_ a: CFAllocator!, _ b: CFString!) -> CFLocaleIdentifier! { (taken(_CFLocaleCreateCanonicalLocaleIdentifierFromString(plain(a), b)) as CFString?).map { CFLocaleIdentifier(rawValue: $0) } }
@_silgen_name("CFLocaleCreateComponentsFromLocaleIdentifier") private func _CFLocaleCreateComponentsFromLocaleIdentifier(_ a: UnsafeRawPointer?, _ b: CFString?) -> UnsafeRawPointer?
public func CFLocaleCreateComponentsFromLocaleIdentifier(_ a: CFAllocator!, _ b: CFLocaleIdentifier!) -> CFDictionary! { taken(_CFLocaleCreateComponentsFromLocaleIdentifier(plain(a), b?.rawValue)) }
@_silgen_name("CFLocaleCreateCopy") private func _CFLocaleCreateCopy(_ a: UnsafeRawPointer?, _ b: UnsafeRawPointer?) -> UnsafeRawPointer?
public func CFLocaleCreateCopy(_ a: CFAllocator!, _ b: CFLocale!) -> CFLocale! { taken(_CFLocaleCreateCopy(plain(a), native(b))) }
@_silgen_name("CFLocaleCreateLocaleIdentifierFromComponents") private func _CFLocaleCreateLocaleIdentifierFromComponents(_ a: UnsafeRawPointer?, _ b: CFDictionary?) -> UnsafeRawPointer?
public func CFLocaleCreateLocaleIdentifierFromComponents(_ a: CFAllocator!, _ b: CFDictionary!) -> CFLocaleIdentifier! { (taken(_CFLocaleCreateLocaleIdentifierFromComponents(plain(a), b)) as CFString?).map { CFLocaleIdentifier(rawValue: $0) } }
@_silgen_name("CFLocaleCreateLocaleIdentifierFromWindowsLocaleCode") private func _CFLocaleCreateLocaleIdentifierFromWindowsLocaleCode(_ a: UnsafeRawPointer?, _ b: UInt32) -> UnsafeRawPointer?
public func CFLocaleCreateLocaleIdentifierFromWindowsLocaleCode(_ a: CFAllocator!, _ b: UInt32) -> CFLocaleIdentifier! { (taken(_CFLocaleCreateLocaleIdentifierFromWindowsLocaleCode(plain(a), b)) as CFString?).map { CFLocaleIdentifier(rawValue: $0) } }
@_silgen_name("CFLocaleGetIdentifier") private func _CFLocaleGetIdentifier(_ a: UnsafeRawPointer?) -> UnsafeRawPointer?
public func CFLocaleGetIdentifier(_ a: CFLocale!) -> CFLocaleIdentifier! { (borrowed(_CFLocaleGetIdentifier(native(a))) as CFString?).map { CFLocaleIdentifier(rawValue: $0) } }
@_silgen_name("CFLocaleGetLanguageCharacterDirection") private func _CFLocaleGetLanguageCharacterDirection(_ a: CFString?) -> Int
public func CFLocaleGetLanguageCharacterDirection(_ a: CFString!) -> CFLocaleLanguageDirection { CFLocaleLanguageDirection(rawValue: _CFLocaleGetLanguageCharacterDirection(a))! }
@_silgen_name("CFLocaleGetLanguageLineDirection") private func _CFLocaleGetLanguageLineDirection(_ a: CFString?) -> Int
public func CFLocaleGetLanguageLineDirection(_ a: CFString!) -> CFLocaleLanguageDirection { CFLocaleLanguageDirection(rawValue: _CFLocaleGetLanguageLineDirection(a))! }
@_silgen_name("CFLocaleGetSystem") private func _CFLocaleGetSystem() -> UnsafeRawPointer?
public func CFLocaleGetSystem() -> CFLocale! { borrowed(_CFLocaleGetSystem()) }
@_silgen_name("CFLocaleGetTypeID") private func _CFLocaleGetTypeID() -> CFTypeID
public func CFLocaleGetTypeID() -> CFTypeID { _CFLocaleGetTypeID() }
@_silgen_name("CFLocaleGetValue") private func _CFLocaleGetValue(_ a: UnsafeRawPointer?, _ b: CFString?) -> UnsafeRawPointer?
public func CFLocaleGetValue(_ a: CFLocale!, _ b: CFLocaleKey!) -> CFTypeRef! { borrowed(_CFLocaleGetValue(native(a), b?.rawValue)) }
@_silgen_name("CFLocaleGetWindowsLocaleCodeFromLocaleIdentifier") private func _CFLocaleGetWindowsLocaleCodeFromLocaleIdentifier(_ a: CFString?) -> UInt32
public func CFLocaleGetWindowsLocaleCodeFromLocaleIdentifier(_ a: CFLocaleIdentifier!) -> UInt32 { _CFLocaleGetWindowsLocaleCodeFromLocaleIdentifier(a?.rawValue) }
@_silgen_name("CFNumberCompare") private func _CFNumberCompare(_ a: CFNumber?, _ b: CFNumber?, _ c: UnsafeMutableRawPointer?) -> Int
public func CFNumberCompare(_ a: CFNumber!, _ b: CFNumber!, _ c: UnsafeMutableRawPointer!) -> CFComparisonResult { CFComparisonResult(rawValue: _CFNumberCompare(a, b, c))! }
@_silgen_name("CFNumberCreate") private func _CFNumberCreate(_ a: UnsafeRawPointer?, _ b: Int, _ c: UnsafeRawPointer?) -> UnsafeRawPointer?
public func CFNumberCreate(_ a: CFAllocator!, _ b: CFNumberType, _ c: UnsafeRawPointer!) -> CFNumber! { taken(_CFNumberCreate(plain(a), b.rawValue, c)) }
@_silgen_name("CFNumberFormatterCopyProperty") private func _CFNumberFormatterCopyProperty(_ a: UnsafeMutableRawPointer?, _ b: CFString?) -> UnsafeRawPointer?
public func CFNumberFormatterCopyProperty(_ a: CFNumberFormatter!, _ b: CFNumberFormatterKey!) -> CFTypeRef! { taken(_CFNumberFormatterCopyProperty(a?.raw, b?.rawValue)) }
@_silgen_name("CFNumberFormatterCreate") private func _CFNumberFormatterCreate(_ a: UnsafeRawPointer?, _ b: UnsafeRawPointer?, _ c: Int) -> UnsafeMutableRawPointer?
public func CFNumberFormatterCreate(_ a: CFAllocator!, _ b: CFLocale!, _ c: CFNumberFormatterStyle) -> CFNumberFormatter! { _CFNumberFormatterCreate(plain(a), native(b), c.rawValue).map { CFNumberFormatter($0, owned: true) } }
@_silgen_name("CFNumberFormatterCreateNumberFromString") private func _CFNumberFormatterCreateNumberFromString(_ a: UnsafeRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFString?, _ d: UnsafeMutablePointer<CFRange>?, _ e: CFOptionFlags) -> UnsafeRawPointer?
public func CFNumberFormatterCreateNumberFromString(_ a: CFAllocator!, _ b: CFNumberFormatter!, _ c: CFString!, _ d: UnsafeMutablePointer<CFRange>!, _ e: CFOptionFlags) -> CFNumber! { taken(_CFNumberFormatterCreateNumberFromString(plain(a), b?.raw, c, d, e)) }
@_silgen_name("CFNumberFormatterCreateStringWithNumber") private func _CFNumberFormatterCreateStringWithNumber(_ a: UnsafeRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFNumber?) -> UnsafeRawPointer?
public func CFNumberFormatterCreateStringWithNumber(_ a: CFAllocator!, _ b: CFNumberFormatter!, _ c: CFNumber!) -> CFString! { taken(_CFNumberFormatterCreateStringWithNumber(plain(a), b?.raw, c)) }
@_silgen_name("CFNumberFormatterCreateStringWithValue") private func _CFNumberFormatterCreateStringWithValue(_ a: UnsafeRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: Int, _ d: UnsafeRawPointer?) -> UnsafeRawPointer?
public func CFNumberFormatterCreateStringWithValue(_ a: CFAllocator!, _ b: CFNumberFormatter!, _ c: CFNumberType, _ d: UnsafeRawPointer!) -> CFString! { taken(_CFNumberFormatterCreateStringWithValue(plain(a), b?.raw, c.rawValue, d)) }
@_silgen_name("CFNumberFormatterGetDecimalInfoForCurrencyCode") private func _CFNumberFormatterGetDecimalInfoForCurrencyCode(_ a: CFString?, _ b: UnsafeMutablePointer<Int32>?, _ c: UnsafeMutablePointer<Double>?) -> UInt8
public func CFNumberFormatterGetDecimalInfoForCurrencyCode(_ a: CFString!, _ b: UnsafeMutablePointer<Int32>!, _ c: UnsafeMutablePointer<Double>!) -> Bool { _CFNumberFormatterGetDecimalInfoForCurrencyCode(a, b, c) != 0 }
@_silgen_name("CFNumberFormatterGetFormat") private func _CFNumberFormatterGetFormat(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFNumberFormatterGetFormat(_ a: CFNumberFormatter!) -> CFString! { borrowed(_CFNumberFormatterGetFormat(a?.raw)) }
@_silgen_name("CFNumberFormatterGetLocale") private func _CFNumberFormatterGetLocale(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFNumberFormatterGetLocale(_ a: CFNumberFormatter!) -> CFLocale! { borrowed(_CFNumberFormatterGetLocale(a?.raw)) }
@_silgen_name("CFNumberFormatterGetStyle") private func _CFNumberFormatterGetStyle(_ a: UnsafeMutableRawPointer?) -> Int
public func CFNumberFormatterGetStyle(_ a: CFNumberFormatter!) -> CFNumberFormatterStyle { CFNumberFormatterStyle(rawValue: _CFNumberFormatterGetStyle(a?.raw))! }
@_silgen_name("CFNumberFormatterGetTypeID") private func _CFNumberFormatterGetTypeID() -> CFTypeID
public func CFNumberFormatterGetTypeID() -> CFTypeID { _CFNumberFormatterGetTypeID() }
@_silgen_name("CFNumberFormatterGetValueFromString") private func _CFNumberFormatterGetValueFromString(_ a: UnsafeMutableRawPointer?, _ b: CFString?, _ c: UnsafeMutablePointer<CFRange>?, _ d: Int, _ e: UnsafeMutableRawPointer?) -> UInt8
public func CFNumberFormatterGetValueFromString(_ a: CFNumberFormatter!, _ b: CFString!, _ c: UnsafeMutablePointer<CFRange>!, _ d: CFNumberType, _ e: UnsafeMutableRawPointer!) -> Bool { _CFNumberFormatterGetValueFromString(a?.raw, b, c, d.rawValue, e) != 0 }
@_silgen_name("CFNumberFormatterSetFormat") private func _CFNumberFormatterSetFormat(_ a: UnsafeMutableRawPointer?, _ b: CFString?)
public func CFNumberFormatterSetFormat(_ a: CFNumberFormatter!, _ b: CFString!) { _CFNumberFormatterSetFormat(a?.raw, b) }
@_silgen_name("CFNumberFormatterSetProperty") private func _CFNumberFormatterSetProperty(_ a: UnsafeMutableRawPointer?, _ b: CFString?, _ c: UnsafeRawPointer?)
public func CFNumberFormatterSetProperty(_ a: CFNumberFormatter!, _ b: CFNumberFormatterKey!, _ c: CFTypeRef!) { _CFNumberFormatterSetProperty(a?.raw, b?.rawValue, native(c)) }
@_silgen_name("CFNumberGetByteSize") private func _CFNumberGetByteSize(_ a: CFNumber?) -> CFIndex
public func CFNumberGetByteSize(_ a: CFNumber!) -> CFIndex { _CFNumberGetByteSize(a) }
@_silgen_name("CFNumberGetType") private func _CFNumberGetType(_ a: CFNumber?) -> Int
public func CFNumberGetType(_ a: CFNumber!) -> CFNumberType { CFNumberType(rawValue: _CFNumberGetType(a))! }
@_silgen_name("CFNumberGetValue") private func _CFNumberGetValue(_ a: CFNumber?, _ b: Int, _ c: UnsafeMutableRawPointer?) -> UInt8
public func CFNumberGetValue(_ a: CFNumber!, _ b: CFNumberType, _ c: UnsafeMutableRawPointer!) -> Bool { _CFNumberGetValue(a, b.rawValue, c) != 0 }
@_silgen_name("CFNumberIsFloatType") private func _CFNumberIsFloatType(_ a: CFNumber?) -> UInt8
public func CFNumberIsFloatType(_ a: CFNumber!) -> Bool { _CFNumberIsFloatType(a) != 0 }
@_silgen_name("CFPlugInAddInstanceForFactory") private func _CFPlugInAddInstanceForFactory(_ a: UnsafeMutableRawPointer?)
public func CFPlugInAddInstanceForFactory(_ a: CFUUID!) { _CFPlugInAddInstanceForFactory(a?.raw) }
@_silgen_name("CFPlugInFindFactoriesForPlugInType") private func _CFPlugInFindFactoriesForPlugInType(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFPlugInFindFactoriesForPlugInType(_ a: CFUUID!) -> CFArray! { borrowed(_CFPlugInFindFactoriesForPlugInType(a?.raw)) }
@_silgen_name("CFPlugInGetTypeID") private func _CFPlugInGetTypeID() -> CFTypeID
public func CFPlugInGetTypeID() -> CFTypeID { _CFPlugInGetTypeID() }
@_silgen_name("CFPlugInInstanceCreate") private func _CFPlugInInstanceCreate(_ a: UnsafeRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?
public func CFPlugInInstanceCreate(_ a: CFAllocator!, _ b: CFUUID!, _ c: CFUUID!) -> UnsafeMutableRawPointer! { _CFPlugInInstanceCreate(plain(a), b?.raw, c?.raw) }
@_silgen_name("CFPlugInInstanceGetTypeID") private func _CFPlugInInstanceGetTypeID() -> CFTypeID
public func CFPlugInInstanceGetTypeID() -> CFTypeID { _CFPlugInInstanceGetTypeID() }
@_silgen_name("CFPlugInRegisterPlugInType") private func _CFPlugInRegisterPlugInType(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutableRawPointer?) -> UInt8
public func CFPlugInRegisterPlugInType(_ a: CFUUID!, _ b: CFUUID!) -> Bool { _CFPlugInRegisterPlugInType(a?.raw, b?.raw) != 0 }
@_silgen_name("CFPlugInRemoveInstanceForFactory") private func _CFPlugInRemoveInstanceForFactory(_ a: UnsafeMutableRawPointer?)
public func CFPlugInRemoveInstanceForFactory(_ a: CFUUID!) { _CFPlugInRemoveInstanceForFactory(a?.raw) }
@_silgen_name("CFPlugInUnregisterFactory") private func _CFPlugInUnregisterFactory(_ a: UnsafeMutableRawPointer?) -> UInt8
public func CFPlugInUnregisterFactory(_ a: CFUUID!) -> Bool { _CFPlugInUnregisterFactory(a?.raw) != 0 }
@_silgen_name("CFPlugInUnregisterPlugInType") private func _CFPlugInUnregisterPlugInType(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutableRawPointer?) -> UInt8
public func CFPlugInUnregisterPlugInType(_ a: CFUUID!, _ b: CFUUID!) -> Bool { _CFPlugInUnregisterPlugInType(a?.raw, b?.raw) != 0 }
@_silgen_name("CFPreferencesAddSuitePreferencesToApp") private func _CFPreferencesAddSuitePreferencesToApp(_ a: CFString, _ b: CFString)
public func CFPreferencesAddSuitePreferencesToApp(_ a: CFString, _ b: CFString) { _CFPreferencesAddSuitePreferencesToApp(a, b) }
@_silgen_name("CFPreferencesAppSynchronize") private func _CFPreferencesAppSynchronize(_ a: CFString) -> UInt8
@discardableResult public func CFPreferencesAppSynchronize(_ a: CFString) -> Bool { _CFPreferencesAppSynchronize(a) != 0 }
@_silgen_name("CFPreferencesCopyAppValue") private func _CFPreferencesCopyAppValue(_ a: CFString, _ b: CFString) -> UnsafeRawPointer?
public func CFPreferencesCopyAppValue(_ a: CFString, _ b: CFString) -> CFPropertyList? { taken(_CFPreferencesCopyAppValue(a, b)) }
@_silgen_name("CFPreferencesCopyApplicationList") private func _CFPreferencesCopyApplicationList(_ a: CFString, _ b: CFString) -> UnsafeRawPointer?
public func CFPreferencesCopyApplicationList(_ a: CFString, _ b: CFString) -> CFArray? { taken(_CFPreferencesCopyApplicationList(a, b)) }
@_silgen_name("CFPreferencesCopyKeyList") private func _CFPreferencesCopyKeyList(_ a: CFString, _ b: CFString, _ c: CFString) -> UnsafeRawPointer?
public func CFPreferencesCopyKeyList(_ a: CFString, _ b: CFString, _ c: CFString) -> CFArray? { taken(_CFPreferencesCopyKeyList(a, b, c)) }
@_silgen_name("CFPreferencesCopyMultiple") private func _CFPreferencesCopyMultiple(_ a: CFArray?, _ b: CFString, _ c: CFString, _ d: CFString) -> UnsafeRawPointer?
public func CFPreferencesCopyMultiple(_ a: CFArray?, _ b: CFString, _ c: CFString, _ d: CFString) -> CFDictionary { taken(_CFPreferencesCopyMultiple(a, b, c, d))! }
@_silgen_name("CFPreferencesCopyValue") private func _CFPreferencesCopyValue(_ a: CFString, _ b: CFString, _ c: CFString, _ d: CFString) -> UnsafeRawPointer?
public func CFPreferencesCopyValue(_ a: CFString, _ b: CFString, _ c: CFString, _ d: CFString) -> CFPropertyList? { taken(_CFPreferencesCopyValue(a, b, c, d)) }
@_silgen_name("CFPreferencesGetAppBooleanValue") private func _CFPreferencesGetAppBooleanValue(_ a: CFString, _ b: CFString, _ c: UnsafeMutablePointer<DarwinBoolean>?) -> UInt8
public func CFPreferencesGetAppBooleanValue(_ a: CFString, _ b: CFString, _ c: UnsafeMutablePointer<DarwinBoolean>?) -> Bool { _CFPreferencesGetAppBooleanValue(a, b, c) != 0 }
@_silgen_name("CFPreferencesGetAppIntegerValue") private func _CFPreferencesGetAppIntegerValue(_ a: CFString, _ b: CFString, _ c: UnsafeMutablePointer<DarwinBoolean>?) -> CFIndex
public func CFPreferencesGetAppIntegerValue(_ a: CFString, _ b: CFString, _ c: UnsafeMutablePointer<DarwinBoolean>?) -> CFIndex { _CFPreferencesGetAppIntegerValue(a, b, c) }
@_silgen_name("CFPreferencesRemoveSuitePreferencesFromApp") private func _CFPreferencesRemoveSuitePreferencesFromApp(_ a: CFString, _ b: CFString)
public func CFPreferencesRemoveSuitePreferencesFromApp(_ a: CFString, _ b: CFString) { _CFPreferencesRemoveSuitePreferencesFromApp(a, b) }
@_silgen_name("CFPreferencesSetAppValue") private func _CFPreferencesSetAppValue(_ a: CFString, _ b: UnsafeRawPointer?, _ c: CFString)
public func CFPreferencesSetAppValue(_ a: CFString, _ b: CFPropertyList?, _ c: CFString) { _CFPreferencesSetAppValue(a, native(b), c) }
@_silgen_name("CFPreferencesSetMultiple") private func _CFPreferencesSetMultiple(_ a: CFDictionary?, _ b: CFArray?, _ c: CFString, _ d: CFString, _ e: CFString)
public func CFPreferencesSetMultiple(_ a: CFDictionary?, _ b: CFArray?, _ c: CFString, _ d: CFString, _ e: CFString) { _CFPreferencesSetMultiple(a, b, c, d, e) }
@_silgen_name("CFPreferencesSetValue") private func _CFPreferencesSetValue(_ a: CFString, _ b: UnsafeRawPointer?, _ c: CFString, _ d: CFString, _ e: CFString)
public func CFPreferencesSetValue(_ a: CFString, _ b: CFPropertyList?, _ c: CFString, _ d: CFString, _ e: CFString) { _CFPreferencesSetValue(a, native(b), c, d, e) }
@_silgen_name("CFPreferencesSynchronize") private func _CFPreferencesSynchronize(_ a: CFString, _ b: CFString, _ c: CFString) -> UInt8
@discardableResult public func CFPreferencesSynchronize(_ a: CFString, _ b: CFString, _ c: CFString) -> Bool { _CFPreferencesSynchronize(a, b, c) != 0 }
@_silgen_name("CFPropertyListCreateData") private func _CFPropertyListCreateData(_ a: UnsafeRawPointer?, _ b: UnsafeRawPointer?, _ c: Int, _ d: CFOptionFlags, _ e: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> UnsafeRawPointer?
public func CFPropertyListCreateData(_ a: CFAllocator!, _ b: CFPropertyList!, _ c: CFPropertyListFormat, _ d: CFOptionFlags, _ e: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Unmanaged<CFData>! { handed(_CFPropertyListCreateData(plain(a), native(b), c.rawValue, d, e)) }
@_silgen_name("CFPropertyListCreateDeepCopy") private func _CFPropertyListCreateDeepCopy(_ a: UnsafeRawPointer?, _ b: UnsafeRawPointer?, _ c: CFOptionFlags) -> UnsafeRawPointer?
public func CFPropertyListCreateDeepCopy(_ a: CFAllocator!, _ b: CFPropertyList!, _ c: CFOptionFlags) -> CFPropertyList! { taken(_CFPropertyListCreateDeepCopy(plain(a), native(b), c)) }
@_silgen_name("CFPropertyListCreateFromStream") private func _CFPropertyListCreateFromStream(_ a: UnsafeRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFIndex, _ d: CFOptionFlags, _ e: UnsafeMutableRawPointer?, _ f: UnsafeMutablePointer<Unmanaged<CFString>?>?) -> UnsafeRawPointer?
public func CFPropertyListCreateFromStream(_ a: CFAllocator!, _ b: CFReadStream!, _ c: CFIndex, _ d: CFOptionFlags, _ e: UnsafeMutablePointer<CFPropertyListFormat>!, _ f: UnsafeMutablePointer<Unmanaged<CFString>?>!) -> Unmanaged<CFPropertyList>! { handed(_CFPropertyListCreateFromStream(plain(a), b?.raw, c, d, UnsafeMutableRawPointer(mutating: e), f)) }
@_silgen_name("CFPropertyListCreateFromXMLData") private func _CFPropertyListCreateFromXMLData(_ a: UnsafeRawPointer?, _ b: CFData?, _ c: CFOptionFlags, _ d: UnsafeMutablePointer<Unmanaged<CFString>?>?) -> UnsafeRawPointer?
public func CFPropertyListCreateFromXMLData(_ a: CFAllocator!, _ b: CFData!, _ c: CFOptionFlags, _ d: UnsafeMutablePointer<Unmanaged<CFString>?>!) -> Unmanaged<CFPropertyList>! { handed(_CFPropertyListCreateFromXMLData(plain(a), b, c, d)) }
@_silgen_name("CFPropertyListCreateWithData") private func _CFPropertyListCreateWithData(_ a: UnsafeRawPointer?, _ b: CFData?, _ c: CFOptionFlags, _ d: UnsafeMutableRawPointer?, _ e: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> UnsafeRawPointer?
public func CFPropertyListCreateWithData(_ a: CFAllocator!, _ b: CFData!, _ c: CFOptionFlags, _ d: UnsafeMutablePointer<CFPropertyListFormat>!, _ e: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Unmanaged<CFPropertyList>! { handed(_CFPropertyListCreateWithData(plain(a), b, c, UnsafeMutableRawPointer(mutating: d), e)) }
@_silgen_name("CFPropertyListCreateWithStream") private func _CFPropertyListCreateWithStream(_ a: UnsafeRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFIndex, _ d: CFOptionFlags, _ e: UnsafeMutableRawPointer?, _ f: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> UnsafeRawPointer?
public func CFPropertyListCreateWithStream(_ a: CFAllocator!, _ b: CFReadStream!, _ c: CFIndex, _ d: CFOptionFlags, _ e: UnsafeMutablePointer<CFPropertyListFormat>!, _ f: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Unmanaged<CFPropertyList>! { handed(_CFPropertyListCreateWithStream(plain(a), b?.raw, c, d, UnsafeMutableRawPointer(mutating: e), f)) }
@_silgen_name("CFPropertyListCreateXMLData") private func _CFPropertyListCreateXMLData(_ a: UnsafeRawPointer?, _ b: UnsafeRawPointer?) -> UnsafeRawPointer?
public func CFPropertyListCreateXMLData(_ a: CFAllocator!, _ b: CFPropertyList!) -> Unmanaged<CFData>! { handed(_CFPropertyListCreateXMLData(plain(a), native(b))) }
@_silgen_name("CFPropertyListIsValid") private func _CFPropertyListIsValid(_ a: UnsafeRawPointer?, _ b: Int) -> UInt8
public func CFPropertyListIsValid(_ a: CFPropertyList!, _ b: CFPropertyListFormat) -> Bool { _CFPropertyListIsValid(native(a), b.rawValue) != 0 }
@_silgen_name("CFPropertyListWrite") private func _CFPropertyListWrite(_ a: UnsafeRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: Int, _ d: CFOptionFlags, _ e: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> CFIndex
@discardableResult public func CFPropertyListWrite(_ a: CFPropertyList!, _ b: CFWriteStream!, _ c: CFPropertyListFormat, _ d: CFOptionFlags, _ e: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> CFIndex { _CFPropertyListWrite(native(a), b?.raw, c.rawValue, d, e) }
@_silgen_name("CFPropertyListWriteToStream") private func _CFPropertyListWriteToStream(_ a: UnsafeRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: Int, _ d: UnsafeMutablePointer<Unmanaged<CFString>?>?) -> CFIndex
@discardableResult public func CFPropertyListWriteToStream(_ a: CFPropertyList!, _ b: CFWriteStream!, _ c: CFPropertyListFormat, _ d: UnsafeMutablePointer<Unmanaged<CFString>?>!) -> CFIndex { _CFPropertyListWriteToStream(native(a), b?.raw, c.rawValue, d) }
@_silgen_name("CFReadStreamClose") private func _CFReadStreamClose(_ a: UnsafeMutableRawPointer?)
public func CFReadStreamClose(_ a: CFReadStream!) { _CFReadStreamClose(a?.raw) }
@_silgen_name("CFReadStreamCopyError") private func _CFReadStreamCopyError(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFReadStreamCopyError(_ a: CFReadStream!) -> CFError! { taken(_CFReadStreamCopyError(a?.raw)) }
@_silgen_name("CFReadStreamCopyProperty") private func _CFReadStreamCopyProperty(_ a: UnsafeMutableRawPointer?, _ b: CFString?) -> UnsafeRawPointer?
public func CFReadStreamCopyProperty(_ a: CFReadStream!, _ b: CFStreamPropertyKey!) -> CFTypeRef! { taken(_CFReadStreamCopyProperty(a?.raw, b?.rawValue)) }
@_silgen_name("CFReadStreamCreateWithBytesNoCopy") private func _CFReadStreamCreateWithBytesNoCopy(_ a: UnsafeRawPointer?, _ b: UnsafePointer<UInt8>?, _ c: CFIndex, _ d: UnsafeRawPointer?) -> UnsafeMutableRawPointer?
public func CFReadStreamCreateWithBytesNoCopy(_ a: CFAllocator!, _ b: UnsafePointer<UInt8>!, _ c: CFIndex, _ d: CFAllocator!) -> CFReadStream! { _CFReadStreamCreateWithBytesNoCopy(plain(a), b, c, plain(d)).map { CFReadStream($0, owned: true) } }
@_silgen_name("CFReadStreamCreateWithFile") private func _CFReadStreamCreateWithFile(_ a: UnsafeRawPointer?, _ b: CFURL?) -> UnsafeMutableRawPointer?
public func CFReadStreamCreateWithFile(_ a: CFAllocator!, _ b: CFURL!) -> CFReadStream! { _CFReadStreamCreateWithFile(plain(a), b).map { CFReadStream($0, owned: true) } }
@_silgen_name("CFReadStreamGetBuffer") private func _CFReadStreamGetBuffer(_ a: UnsafeMutableRawPointer?, _ b: CFIndex, _ c: UnsafeMutablePointer<CFIndex>?) -> UnsafePointer<UInt8>?
public func CFReadStreamGetBuffer(_ a: CFReadStream!, _ b: CFIndex, _ c: UnsafeMutablePointer<CFIndex>!) -> UnsafePointer<UInt8>! { _CFReadStreamGetBuffer(a?.raw, b, c) }
@_silgen_name("CFReadStreamGetError") private func _CFReadStreamGetError(_ a: UnsafeMutableRawPointer?) -> CFStreamError
public func CFReadStreamGetError(_ a: CFReadStream!) -> CFStreamError { _CFReadStreamGetError(a?.raw) }
@_silgen_name("CFReadStreamGetStatus") private func _CFReadStreamGetStatus(_ a: UnsafeMutableRawPointer?) -> Int
public func CFReadStreamGetStatus(_ a: CFReadStream!) -> CFStreamStatus { CFStreamStatus(rawValue: _CFReadStreamGetStatus(a?.raw))! }
@_silgen_name("CFReadStreamGetTypeID") private func _CFReadStreamGetTypeID() -> CFTypeID
public func CFReadStreamGetTypeID() -> CFTypeID { _CFReadStreamGetTypeID() }
@_silgen_name("CFReadStreamHasBytesAvailable") private func _CFReadStreamHasBytesAvailable(_ a: UnsafeMutableRawPointer?) -> UInt8
public func CFReadStreamHasBytesAvailable(_ a: CFReadStream!) -> Bool { _CFReadStreamHasBytesAvailable(a?.raw) != 0 }
@_silgen_name("CFReadStreamOpen") private func _CFReadStreamOpen(_ a: UnsafeMutableRawPointer?) -> UInt8
@discardableResult public func CFReadStreamOpen(_ a: CFReadStream!) -> Bool { _CFReadStreamOpen(a?.raw) != 0 }
@_silgen_name("CFReadStreamRead") private func _CFReadStreamRead(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutablePointer<UInt8>?, _ c: CFIndex) -> CFIndex
@discardableResult public func CFReadStreamRead(_ a: CFReadStream!, _ b: UnsafeMutablePointer<UInt8>!, _ c: CFIndex) -> CFIndex { _CFReadStreamRead(a?.raw, b, c) }
@_silgen_name("CFReadStreamScheduleWithRunLoop") private func _CFReadStreamScheduleWithRunLoop(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFString?)
public func CFReadStreamScheduleWithRunLoop(_ a: CFReadStream!, _ b: CFRunLoop!, _ c: CFRunLoopMode!) { _CFReadStreamScheduleWithRunLoop(a?.raw, b?.raw, c?.rawValue) }
@_silgen_name("CFReadStreamSetProperty") private func _CFReadStreamSetProperty(_ a: UnsafeMutableRawPointer?, _ b: CFString?, _ c: UnsafeRawPointer?) -> UInt8
@discardableResult public func CFReadStreamSetProperty(_ a: CFReadStream!, _ b: CFStreamPropertyKey!, _ c: CFTypeRef!) -> Bool { _CFReadStreamSetProperty(a?.raw, b?.rawValue, native(c)) != 0 }
@_silgen_name("CFReadStreamUnscheduleFromRunLoop") private func _CFReadStreamUnscheduleFromRunLoop(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFString?)
public func CFReadStreamUnscheduleFromRunLoop(_ a: CFReadStream!, _ b: CFRunLoop!, _ c: CFRunLoopMode!) { _CFReadStreamUnscheduleFromRunLoop(a?.raw, b?.raw, c?.rawValue) }
@_silgen_name("CFRunLoopAddCommonMode") private func _CFRunLoopAddCommonMode(_ a: UnsafeMutableRawPointer?, _ b: CFString?)
public func CFRunLoopAddCommonMode(_ a: CFRunLoop!, _ b: CFRunLoopMode!) { _CFRunLoopAddCommonMode(a?.raw, b?.rawValue) }
@_silgen_name("CFRunLoopAddObserver") private func _CFRunLoopAddObserver(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFString?)
public func CFRunLoopAddObserver(_ a: CFRunLoop!, _ b: CFRunLoopObserver!, _ c: CFRunLoopMode!) { _CFRunLoopAddObserver(a?.raw, b?.raw, c?.rawValue) }
@_silgen_name("CFRunLoopAddSource") private func _CFRunLoopAddSource(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFString?)
public func CFRunLoopAddSource(_ a: CFRunLoop!, _ b: CFRunLoopSource!, _ c: CFRunLoopMode!) { _CFRunLoopAddSource(a?.raw, b?.raw, c?.rawValue) }
@_silgen_name("CFRunLoopAddTimer") private func _CFRunLoopAddTimer(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFString?)
public func CFRunLoopAddTimer(_ a: CFRunLoop!, _ b: CFRunLoopTimer!, _ c: CFRunLoopMode!) { _CFRunLoopAddTimer(a?.raw, b?.raw, c?.rawValue) }
@_silgen_name("CFRunLoopContainsObserver") private func _CFRunLoopContainsObserver(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFString?) -> UInt8
public func CFRunLoopContainsObserver(_ a: CFRunLoop!, _ b: CFRunLoopObserver!, _ c: CFRunLoopMode!) -> Bool { _CFRunLoopContainsObserver(a?.raw, b?.raw, c?.rawValue) != 0 }
@_silgen_name("CFRunLoopContainsSource") private func _CFRunLoopContainsSource(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFString?) -> UInt8
public func CFRunLoopContainsSource(_ a: CFRunLoop!, _ b: CFRunLoopSource!, _ c: CFRunLoopMode!) -> Bool { _CFRunLoopContainsSource(a?.raw, b?.raw, c?.rawValue) != 0 }
@_silgen_name("CFRunLoopContainsTimer") private func _CFRunLoopContainsTimer(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFString?) -> UInt8
public func CFRunLoopContainsTimer(_ a: CFRunLoop!, _ b: CFRunLoopTimer!, _ c: CFRunLoopMode!) -> Bool { _CFRunLoopContainsTimer(a?.raw, b?.raw, c?.rawValue) != 0 }
@_silgen_name("CFRunLoopCopyAllModes") private func _CFRunLoopCopyAllModes(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFRunLoopCopyAllModes(_ a: CFRunLoop!) -> CFArray! { taken(_CFRunLoopCopyAllModes(a?.raw)) }
@_silgen_name("CFRunLoopCopyCurrentMode") private func _CFRunLoopCopyCurrentMode(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFRunLoopCopyCurrentMode(_ a: CFRunLoop!) -> CFRunLoopMode! { (taken(_CFRunLoopCopyCurrentMode(a?.raw)) as CFString?).map { CFRunLoopMode(rawValue: $0) } }
@_silgen_name("CFRunLoopGetNextTimerFireDate") private func _CFRunLoopGetNextTimerFireDate(_ a: UnsafeMutableRawPointer?, _ b: CFString?) -> CFAbsoluteTime
public func CFRunLoopGetNextTimerFireDate(_ a: CFRunLoop!, _ b: CFRunLoopMode!) -> CFAbsoluteTime { _CFRunLoopGetNextTimerFireDate(a?.raw, b?.rawValue) }
@_silgen_name("CFRunLoopGetTypeID") private func _CFRunLoopGetTypeID() -> CFTypeID
public func CFRunLoopGetTypeID() -> CFTypeID { _CFRunLoopGetTypeID() }
@_silgen_name("CFRunLoopObserverDoesRepeat") private func _CFRunLoopObserverDoesRepeat(_ a: UnsafeMutableRawPointer?) -> UInt8
public func CFRunLoopObserverDoesRepeat(_ a: CFRunLoopObserver!) -> Bool { _CFRunLoopObserverDoesRepeat(a?.raw) != 0 }
@_silgen_name("CFRunLoopObserverGetActivities") private func _CFRunLoopObserverGetActivities(_ a: UnsafeMutableRawPointer?) -> CFOptionFlags
public func CFRunLoopObserverGetActivities(_ a: CFRunLoopObserver!) -> CFOptionFlags { _CFRunLoopObserverGetActivities(a?.raw) }
@_silgen_name("CFRunLoopObserverGetOrder") private func _CFRunLoopObserverGetOrder(_ a: UnsafeMutableRawPointer?) -> CFIndex
public func CFRunLoopObserverGetOrder(_ a: CFRunLoopObserver!) -> CFIndex { _CFRunLoopObserverGetOrder(a?.raw) }
@_silgen_name("CFRunLoopObserverGetTypeID") private func _CFRunLoopObserverGetTypeID() -> CFTypeID
public func CFRunLoopObserverGetTypeID() -> CFTypeID { _CFRunLoopObserverGetTypeID() }
@_silgen_name("CFRunLoopObserverInvalidate") private func _CFRunLoopObserverInvalidate(_ a: UnsafeMutableRawPointer?)
public func CFRunLoopObserverInvalidate(_ a: CFRunLoopObserver!) { _CFRunLoopObserverInvalidate(a?.raw) }
@_silgen_name("CFRunLoopObserverIsValid") private func _CFRunLoopObserverIsValid(_ a: UnsafeMutableRawPointer?) -> UInt8
public func CFRunLoopObserverIsValid(_ a: CFRunLoopObserver!) -> Bool { _CFRunLoopObserverIsValid(a?.raw) != 0 }
@_silgen_name("CFRunLoopRemoveObserver") private func _CFRunLoopRemoveObserver(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFString?)
public func CFRunLoopRemoveObserver(_ a: CFRunLoop!, _ b: CFRunLoopObserver!, _ c: CFRunLoopMode!) { _CFRunLoopRemoveObserver(a?.raw, b?.raw, c?.rawValue) }
@_silgen_name("CFRunLoopRemoveSource") private func _CFRunLoopRemoveSource(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFString?)
public func CFRunLoopRemoveSource(_ a: CFRunLoop!, _ b: CFRunLoopSource!, _ c: CFRunLoopMode!) { _CFRunLoopRemoveSource(a?.raw, b?.raw, c?.rawValue) }
@_silgen_name("CFRunLoopRemoveTimer") private func _CFRunLoopRemoveTimer(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFString?)
public func CFRunLoopRemoveTimer(_ a: CFRunLoop!, _ b: CFRunLoopTimer!, _ c: CFRunLoopMode!) { _CFRunLoopRemoveTimer(a?.raw, b?.raw, c?.rawValue) }
@_silgen_name("CFRunLoopSourceGetOrder") private func _CFRunLoopSourceGetOrder(_ a: UnsafeMutableRawPointer?) -> CFIndex
public func CFRunLoopSourceGetOrder(_ a: CFRunLoopSource!) -> CFIndex { _CFRunLoopSourceGetOrder(a?.raw) }
@_silgen_name("CFRunLoopSourceGetTypeID") private func _CFRunLoopSourceGetTypeID() -> CFTypeID
public func CFRunLoopSourceGetTypeID() -> CFTypeID { _CFRunLoopSourceGetTypeID() }
@_silgen_name("CFRunLoopSourceInvalidate") private func _CFRunLoopSourceInvalidate(_ a: UnsafeMutableRawPointer?)
public func CFRunLoopSourceInvalidate(_ a: CFRunLoopSource!) { _CFRunLoopSourceInvalidate(a?.raw) }
@_silgen_name("CFRunLoopSourceIsValid") private func _CFRunLoopSourceIsValid(_ a: UnsafeMutableRawPointer?) -> UInt8
public func CFRunLoopSourceIsValid(_ a: CFRunLoopSource!) -> Bool { _CFRunLoopSourceIsValid(a?.raw) != 0 }
@_silgen_name("CFRunLoopSourceSignal") private func _CFRunLoopSourceSignal(_ a: UnsafeMutableRawPointer?)
public func CFRunLoopSourceSignal(_ a: CFRunLoopSource!) { _CFRunLoopSourceSignal(a?.raw) }
@_silgen_name("CFRunLoopTimerDoesRepeat") private func _CFRunLoopTimerDoesRepeat(_ a: UnsafeMutableRawPointer?) -> UInt8
public func CFRunLoopTimerDoesRepeat(_ a: CFRunLoopTimer!) -> Bool { _CFRunLoopTimerDoesRepeat(a?.raw) != 0 }
@_silgen_name("CFRunLoopTimerGetInterval") private func _CFRunLoopTimerGetInterval(_ a: UnsafeMutableRawPointer?) -> CFTimeInterval
public func CFRunLoopTimerGetInterval(_ a: CFRunLoopTimer!) -> CFTimeInterval { _CFRunLoopTimerGetInterval(a?.raw) }
@_silgen_name("CFRunLoopTimerGetNextFireDate") private func _CFRunLoopTimerGetNextFireDate(_ a: UnsafeMutableRawPointer?) -> CFAbsoluteTime
public func CFRunLoopTimerGetNextFireDate(_ a: CFRunLoopTimer!) -> CFAbsoluteTime { _CFRunLoopTimerGetNextFireDate(a?.raw) }
@_silgen_name("CFRunLoopTimerGetOrder") private func _CFRunLoopTimerGetOrder(_ a: UnsafeMutableRawPointer?) -> CFIndex
public func CFRunLoopTimerGetOrder(_ a: CFRunLoopTimer!) -> CFIndex { _CFRunLoopTimerGetOrder(a?.raw) }
@_silgen_name("CFRunLoopTimerGetTolerance") private func _CFRunLoopTimerGetTolerance(_ a: UnsafeMutableRawPointer?) -> CFTimeInterval
public func CFRunLoopTimerGetTolerance(_ a: CFRunLoopTimer!) -> CFTimeInterval { _CFRunLoopTimerGetTolerance(a?.raw) }
@_silgen_name("CFRunLoopTimerGetTypeID") private func _CFRunLoopTimerGetTypeID() -> CFTypeID
public func CFRunLoopTimerGetTypeID() -> CFTypeID { _CFRunLoopTimerGetTypeID() }
@_silgen_name("CFRunLoopTimerInvalidate") private func _CFRunLoopTimerInvalidate(_ a: UnsafeMutableRawPointer?)
public func CFRunLoopTimerInvalidate(_ a: CFRunLoopTimer!) { _CFRunLoopTimerInvalidate(a?.raw) }
@_silgen_name("CFRunLoopTimerIsValid") private func _CFRunLoopTimerIsValid(_ a: UnsafeMutableRawPointer?) -> UInt8
public func CFRunLoopTimerIsValid(_ a: CFRunLoopTimer!) -> Bool { _CFRunLoopTimerIsValid(a?.raw) != 0 }
@_silgen_name("CFRunLoopTimerSetNextFireDate") private func _CFRunLoopTimerSetNextFireDate(_ a: UnsafeMutableRawPointer?, _ b: CFAbsoluteTime)
public func CFRunLoopTimerSetNextFireDate(_ a: CFRunLoopTimer!, _ b: CFAbsoluteTime) { _CFRunLoopTimerSetNextFireDate(a?.raw, b) }
@_silgen_name("CFRunLoopTimerSetTolerance") private func _CFRunLoopTimerSetTolerance(_ a: UnsafeMutableRawPointer?, _ b: CFTimeInterval)
public func CFRunLoopTimerSetTolerance(_ a: CFRunLoopTimer!, _ b: CFTimeInterval) { _CFRunLoopTimerSetTolerance(a?.raw, b) }
@_silgen_name("CFSetAddValue") private func _CFSetAddValue(_ a: CFMutableSet?, _ b: UnsafeRawPointer?)
public func CFSetAddValue(_ a: CFMutableSet!, _ b: UnsafeRawPointer!) { _CFSetAddValue(a, b) }
@_silgen_name("CFSetContainsValue") private func _CFSetContainsValue(_ a: CFSet?, _ b: UnsafeRawPointer?) -> UInt8
@discardableResult public func CFSetContainsValue(_ a: CFSet!, _ b: UnsafeRawPointer!) -> Bool { _CFSetContainsValue(a, b) != 0 }
@_silgen_name("CFSetGetCount") private func _CFSetGetCount(_ a: CFSet?) -> CFIndex
@discardableResult public func CFSetGetCount(_ a: CFSet!) -> CFIndex { _CFSetGetCount(a) }
@_silgen_name("CFSetGetCountOfValue") private func _CFSetGetCountOfValue(_ a: CFSet?, _ b: UnsafeRawPointer?) -> CFIndex
@discardableResult public func CFSetGetCountOfValue(_ a: CFSet!, _ b: UnsafeRawPointer!) -> CFIndex { _CFSetGetCountOfValue(a, b) }
@_silgen_name("CFSetGetTypeID") private func _CFSetGetTypeID() -> CFTypeID
public func CFSetGetTypeID() -> CFTypeID { _CFSetGetTypeID() }
@_silgen_name("CFSetGetValue") private func _CFSetGetValue(_ a: CFSet?, _ b: UnsafeRawPointer?) -> UnsafeRawPointer?
public func CFSetGetValue(_ a: CFSet!, _ b: UnsafeRawPointer!) -> UnsafeRawPointer! { _CFSetGetValue(a, b) }
@_silgen_name("CFSetGetValueIfPresent") private func _CFSetGetValueIfPresent(_ a: CFSet?, _ b: UnsafeRawPointer?, _ c: UnsafeMutablePointer<UnsafeRawPointer?>?) -> UInt8
@discardableResult public func CFSetGetValueIfPresent(_ a: CFSet!, _ b: UnsafeRawPointer!, _ c: UnsafeMutablePointer<UnsafeRawPointer?>!) -> Bool { _CFSetGetValueIfPresent(a, b, c) != 0 }
@_silgen_name("CFSetGetValues") private func _CFSetGetValues(_ a: CFSet?, _ b: UnsafeMutablePointer<UnsafeRawPointer?>?)
public func CFSetGetValues(_ a: CFSet!, _ b: UnsafeMutablePointer<UnsafeRawPointer?>!) { _CFSetGetValues(a, b) }
@_silgen_name("CFSetRemoveAllValues") private func _CFSetRemoveAllValues(_ a: CFMutableSet?)
public func CFSetRemoveAllValues(_ a: CFMutableSet!) { _CFSetRemoveAllValues(a) }
@_silgen_name("CFSetRemoveValue") private func _CFSetRemoveValue(_ a: CFMutableSet?, _ b: UnsafeRawPointer?)
public func CFSetRemoveValue(_ a: CFMutableSet!, _ b: UnsafeRawPointer!) { _CFSetRemoveValue(a, b) }
@_silgen_name("CFSetReplaceValue") private func _CFSetReplaceValue(_ a: CFMutableSet?, _ b: UnsafeRawPointer?)
public func CFSetReplaceValue(_ a: CFMutableSet!, _ b: UnsafeRawPointer!) { _CFSetReplaceValue(a, b) }
@_silgen_name("CFSetSetValue") private func _CFSetSetValue(_ a: CFMutableSet?, _ b: UnsafeRawPointer?)
public func CFSetSetValue(_ a: CFMutableSet!, _ b: UnsafeRawPointer!) { _CFSetSetValue(a, b) }
@_silgen_name("CFShow") private func _CFShow(_ a: UnsafeRawPointer?)
public func CFShow(_ a: CFTypeRef!) { _CFShow(native(a)) }
@_silgen_name("CFShowStr") private func _CFShowStr(_ a: CFString?)
public func CFShowStr(_ a: CFString!) { _CFShowStr(a) }
@_silgen_name("CFSocketConnectToAddress") private func _CFSocketConnectToAddress(_ a: UnsafeMutableRawPointer?, _ b: CFData?, _ c: CFTimeInterval) -> Int
public func CFSocketConnectToAddress(_ a: CFSocket!, _ b: CFData!, _ c: CFTimeInterval) -> CFSocketError { CFSocketError(rawValue: _CFSocketConnectToAddress(a?.raw, b, c))! }
@_silgen_name("CFSocketCopyAddress") private func _CFSocketCopyAddress(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFSocketCopyAddress(_ a: CFSocket!) -> CFData! { taken(_CFSocketCopyAddress(a?.raw)) }
@_silgen_name("CFSocketCopyPeerAddress") private func _CFSocketCopyPeerAddress(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFSocketCopyPeerAddress(_ a: CFSocket!) -> CFData! { taken(_CFSocketCopyPeerAddress(a?.raw)) }
@_silgen_name("CFSocketCreateRunLoopSource") private func _CFSocketCreateRunLoopSource(_ a: UnsafeRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFIndex) -> UnsafeMutableRawPointer?
public func CFSocketCreateRunLoopSource(_ a: CFAllocator!, _ b: CFSocket!, _ c: CFIndex) -> CFRunLoopSource! { _CFSocketCreateRunLoopSource(plain(a), b?.raw, c).map { CFRunLoopSource($0, owned: true) } }
@_silgen_name("CFSocketDisableCallBacks") private func _CFSocketDisableCallBacks(_ a: UnsafeMutableRawPointer?, _ b: CFOptionFlags)
public func CFSocketDisableCallBacks(_ a: CFSocket!, _ b: CFOptionFlags) { _CFSocketDisableCallBacks(a?.raw, b) }
@_silgen_name("CFSocketEnableCallBacks") private func _CFSocketEnableCallBacks(_ a: UnsafeMutableRawPointer?, _ b: CFOptionFlags)
public func CFSocketEnableCallBacks(_ a: CFSocket!, _ b: CFOptionFlags) { _CFSocketEnableCallBacks(a?.raw, b) }
@_silgen_name("CFSocketGetDefaultNameRegistryPortNumber") private func _CFSocketGetDefaultNameRegistryPortNumber() -> UInt16
public func CFSocketGetDefaultNameRegistryPortNumber() -> UInt16 { _CFSocketGetDefaultNameRegistryPortNumber() }
@_silgen_name("CFSocketGetNative") private func _CFSocketGetNative(_ a: UnsafeMutableRawPointer?) -> CFSocketNativeHandle
public func CFSocketGetNative(_ a: CFSocket!) -> CFSocketNativeHandle { _CFSocketGetNative(a?.raw) }
@_silgen_name("CFSocketGetSocketFlags") private func _CFSocketGetSocketFlags(_ a: UnsafeMutableRawPointer?) -> CFOptionFlags
public func CFSocketGetSocketFlags(_ a: CFSocket!) -> CFOptionFlags { _CFSocketGetSocketFlags(a?.raw) }
@_silgen_name("CFSocketGetTypeID") private func _CFSocketGetTypeID() -> CFTypeID
public func CFSocketGetTypeID() -> CFTypeID { _CFSocketGetTypeID() }
@_silgen_name("CFSocketInvalidate") private func _CFSocketInvalidate(_ a: UnsafeMutableRawPointer?)
public func CFSocketInvalidate(_ a: CFSocket!) { _CFSocketInvalidate(a?.raw) }
@_silgen_name("CFSocketIsValid") private func _CFSocketIsValid(_ a: UnsafeMutableRawPointer?) -> UInt8
public func CFSocketIsValid(_ a: CFSocket!) -> Bool { _CFSocketIsValid(a?.raw) != 0 }
@_silgen_name("CFSocketSendData") private func _CFSocketSendData(_ a: UnsafeMutableRawPointer?, _ b: CFData?, _ c: CFData?, _ d: CFTimeInterval) -> Int
public func CFSocketSendData(_ a: CFSocket!, _ b: CFData!, _ c: CFData!, _ d: CFTimeInterval) -> CFSocketError { CFSocketError(rawValue: _CFSocketSendData(a?.raw, b, c, d))! }
@_silgen_name("CFSocketSetAddress") private func _CFSocketSetAddress(_ a: UnsafeMutableRawPointer?, _ b: CFData?) -> Int
@discardableResult public func CFSocketSetAddress(_ a: CFSocket!, _ b: CFData!) -> CFSocketError { CFSocketError(rawValue: _CFSocketSetAddress(a?.raw, b))! }
@_silgen_name("CFSocketSetDefaultNameRegistryPortNumber") private func _CFSocketSetDefaultNameRegistryPortNumber(_ a: UInt16)
public func CFSocketSetDefaultNameRegistryPortNumber(_ a: UInt16) { _CFSocketSetDefaultNameRegistryPortNumber(a) }
@_silgen_name("CFSocketSetSocketFlags") private func _CFSocketSetSocketFlags(_ a: UnsafeMutableRawPointer?, _ b: CFOptionFlags)
public func CFSocketSetSocketFlags(_ a: CFSocket!, _ b: CFOptionFlags) { _CFSocketSetSocketFlags(a?.raw, b) }
@_silgen_name("CFStringAppend") private func _CFStringAppend(_ a: CFMutableString?, _ b: CFString?)
public func CFStringAppend(_ a: CFMutableString!, _ b: CFString!) { _CFStringAppend(a, b) }
@_silgen_name("CFStringAppendCString") private func _CFStringAppendCString(_ a: CFMutableString?, _ b: UnsafePointer<CChar>?, _ c: CFStringEncoding)
public func CFStringAppendCString(_ a: CFMutableString!, _ b: UnsafePointer<CChar>!, _ c: CFStringEncoding) { _CFStringAppendCString(a, b, c) }
@_silgen_name("CFStringAppendCharacters") private func _CFStringAppendCharacters(_ a: CFMutableString?, _ b: UnsafePointer<UniChar>?, _ c: CFIndex)
public func CFStringAppendCharacters(_ a: CFMutableString!, _ b: UnsafePointer<UniChar>!, _ c: CFIndex) { _CFStringAppendCharacters(a, b, c) }
@_silgen_name("CFStringCapitalize") private func _CFStringCapitalize(_ a: CFMutableString?, _ b: UnsafeRawPointer?)
public func CFStringCapitalize(_ a: CFMutableString!, _ b: CFLocale!) { _CFStringCapitalize(a, native(b)) }
@_silgen_name("CFStringCompare") private func _CFStringCompare(_ a: CFString?, _ b: CFString?, _ c: UInt) -> Int
public func CFStringCompare(_ a: CFString!, _ b: CFString!, _ c: CFStringCompareFlags) -> CFComparisonResult { CFComparisonResult(rawValue: _CFStringCompare(a, b, c.rawValue))! }
@_silgen_name("CFStringCompareWithOptions") private func _CFStringCompareWithOptions(_ a: CFString?, _ b: CFString?, _ c: CFRange, _ d: UInt) -> Int
public func CFStringCompareWithOptions(_ a: CFString!, _ b: CFString!, _ c: CFRange, _ d: CFStringCompareFlags) -> CFComparisonResult { CFComparisonResult(rawValue: _CFStringCompareWithOptions(a, b, c, d.rawValue))! }
@_silgen_name("CFStringCompareWithOptionsAndLocale") private func _CFStringCompareWithOptionsAndLocale(_ a: CFString?, _ b: CFString?, _ c: CFRange, _ d: UInt, _ e: UnsafeRawPointer?) -> Int
public func CFStringCompareWithOptionsAndLocale(_ a: CFString!, _ b: CFString!, _ c: CFRange, _ d: CFStringCompareFlags, _ e: CFLocale!) -> CFComparisonResult { CFComparisonResult(rawValue: _CFStringCompareWithOptionsAndLocale(a, b, c, d.rawValue, native(e)))! }
@_silgen_name("CFStringConvertEncodingToWindowsCodepage") private func _CFStringConvertEncodingToWindowsCodepage(_ a: CFStringEncoding) -> UInt32
public func CFStringConvertEncodingToWindowsCodepage(_ a: CFStringEncoding) -> UInt32 { _CFStringConvertEncodingToWindowsCodepage(a) }
@_silgen_name("CFStringConvertWindowsCodepageToEncoding") private func _CFStringConvertWindowsCodepageToEncoding(_ a: UInt32) -> CFStringEncoding
public func CFStringConvertWindowsCodepageToEncoding(_ a: UInt32) -> CFStringEncoding { _CFStringConvertWindowsCodepageToEncoding(a) }
@_silgen_name("CFStringCreateArrayBySeparatingStrings") private func _CFStringCreateArrayBySeparatingStrings(_ a: UnsafeRawPointer?, _ b: CFString?, _ c: CFString?) -> UnsafeRawPointer?
public func CFStringCreateArrayBySeparatingStrings(_ a: CFAllocator!, _ b: CFString!, _ c: CFString!) -> CFArray! { taken(_CFStringCreateArrayBySeparatingStrings(plain(a), b, c)) }
@_silgen_name("CFStringCreateArrayWithFindResults") private func _CFStringCreateArrayWithFindResults(_ a: UnsafeRawPointer?, _ b: CFString?, _ c: CFString?, _ d: CFRange, _ e: UInt) -> UnsafeRawPointer?
public func CFStringCreateArrayWithFindResults(_ a: CFAllocator!, _ b: CFString!, _ c: CFString!, _ d: CFRange, _ e: CFStringCompareFlags) -> CFArray! { taken(_CFStringCreateArrayWithFindResults(plain(a), b, c, d, e.rawValue)) }
@_silgen_name("CFStringCreateByCombiningStrings") private func _CFStringCreateByCombiningStrings(_ a: UnsafeRawPointer?, _ b: CFArray?, _ c: CFString?) -> UnsafeRawPointer?
public func CFStringCreateByCombiningStrings(_ a: CFAllocator!, _ b: CFArray!, _ c: CFString!) -> CFString! { taken(_CFStringCreateByCombiningStrings(plain(a), b, c)) }
@_silgen_name("CFStringCreateCopy") private func _CFStringCreateCopy(_ a: UnsafeRawPointer?, _ b: CFString?) -> UnsafeRawPointer?
public func CFStringCreateCopy(_ a: CFAllocator!, _ b: CFString!) -> CFString! { taken(_CFStringCreateCopy(plain(a), b)) }
@_silgen_name("CFStringCreateExternalRepresentation") private func _CFStringCreateExternalRepresentation(_ a: UnsafeRawPointer?, _ b: CFString?, _ c: CFStringEncoding, _ d: UInt8) -> UnsafeRawPointer?
public func CFStringCreateExternalRepresentation(_ a: CFAllocator!, _ b: CFString!, _ c: CFStringEncoding, _ d: UInt8) -> CFData! { taken(_CFStringCreateExternalRepresentation(plain(a), b, c, d)) }
@_silgen_name("CFStringCreateFromExternalRepresentation") private func _CFStringCreateFromExternalRepresentation(_ a: UnsafeRawPointer?, _ b: CFData?, _ c: CFStringEncoding) -> UnsafeRawPointer?
public func CFStringCreateFromExternalRepresentation(_ a: CFAllocator!, _ b: CFData!, _ c: CFStringEncoding) -> CFString! { taken(_CFStringCreateFromExternalRepresentation(plain(a), b, c)) }
@_silgen_name("CFStringCreateMutable") private func _CFStringCreateMutable(_ a: UnsafeRawPointer?, _ b: CFIndex) -> UnsafeRawPointer?
public func CFStringCreateMutable(_ a: CFAllocator!, _ b: CFIndex) -> CFMutableString! { taken(_CFStringCreateMutable(plain(a), b)) }
@_silgen_name("CFStringCreateMutableCopy") private func _CFStringCreateMutableCopy(_ a: UnsafeRawPointer?, _ b: CFIndex, _ c: CFString?) -> UnsafeRawPointer?
public func CFStringCreateMutableCopy(_ a: CFAllocator!, _ b: CFIndex, _ c: CFString!) -> CFMutableString! { taken(_CFStringCreateMutableCopy(plain(a), b, c)) }
@_silgen_name("CFStringCreateMutableWithExternalCharactersNoCopy") private func _CFStringCreateMutableWithExternalCharactersNoCopy(_ a: UnsafeRawPointer?, _ b: UnsafeMutablePointer<UniChar>?, _ c: CFIndex, _ d: CFIndex, _ e: UnsafeRawPointer?) -> UnsafeRawPointer?
public func CFStringCreateMutableWithExternalCharactersNoCopy(_ a: CFAllocator!, _ b: UnsafeMutablePointer<UniChar>!, _ c: CFIndex, _ d: CFIndex, _ e: CFAllocator!) -> CFMutableString! { taken(_CFStringCreateMutableWithExternalCharactersNoCopy(plain(a), b, c, d, plain(e))) }
@_silgen_name("CFStringCreateWithBytes") private func _CFStringCreateWithBytes(_ a: UnsafeRawPointer?, _ b: UnsafePointer<UInt8>?, _ c: CFIndex, _ d: CFStringEncoding, _ e: UInt8) -> UnsafeRawPointer?
public func CFStringCreateWithBytes(_ a: CFAllocator!, _ b: UnsafePointer<UInt8>!, _ c: CFIndex, _ d: CFStringEncoding, _ e: Bool) -> CFString! { taken(_CFStringCreateWithBytes(plain(a), b, c, d, e ? 1 : 0)) }
@_silgen_name("CFStringCreateWithBytesNoCopy") private func _CFStringCreateWithBytesNoCopy(_ a: UnsafeRawPointer?, _ b: UnsafePointer<UInt8>?, _ c: CFIndex, _ d: CFStringEncoding, _ e: UInt8, _ f: UnsafeRawPointer?) -> UnsafeRawPointer?
public func CFStringCreateWithBytesNoCopy(_ a: CFAllocator!, _ b: UnsafePointer<UInt8>!, _ c: CFIndex, _ d: CFStringEncoding, _ e: Bool, _ f: CFAllocator!) -> CFString! { taken(_CFStringCreateWithBytesNoCopy(plain(a), b, c, d, e ? 1 : 0, plain(f))) }
@_silgen_name("CFStringCreateWithCString") private func _CFStringCreateWithCString(_ a: UnsafeRawPointer?, _ b: UnsafePointer<CChar>?, _ c: CFStringEncoding) -> UnsafeRawPointer?
public func CFStringCreateWithCString(_ a: CFAllocator!, _ b: UnsafePointer<CChar>!, _ c: CFStringEncoding) -> CFString! { taken(_CFStringCreateWithCString(plain(a), b, c)) }
@_silgen_name("CFStringCreateWithCStringNoCopy") private func _CFStringCreateWithCStringNoCopy(_ a: UnsafeRawPointer?, _ b: UnsafePointer<CChar>?, _ c: CFStringEncoding, _ d: UnsafeRawPointer?) -> UnsafeRawPointer?
public func CFStringCreateWithCStringNoCopy(_ a: CFAllocator!, _ b: UnsafePointer<CChar>!, _ c: CFStringEncoding, _ d: CFAllocator!) -> CFString! { taken(_CFStringCreateWithCStringNoCopy(plain(a), b, c, plain(d))) }
@_silgen_name("CFStringCreateWithCharacters") private func _CFStringCreateWithCharacters(_ a: UnsafeRawPointer?, _ b: UnsafePointer<UniChar>?, _ c: CFIndex) -> UnsafeRawPointer?
public func CFStringCreateWithCharacters(_ a: CFAllocator!, _ b: UnsafePointer<UniChar>!, _ c: CFIndex) -> CFString! { taken(_CFStringCreateWithCharacters(plain(a), b, c)) }
@_silgen_name("CFStringCreateWithCharactersNoCopy") private func _CFStringCreateWithCharactersNoCopy(_ a: UnsafeRawPointer?, _ b: UnsafePointer<UniChar>?, _ c: CFIndex, _ d: UnsafeRawPointer?) -> UnsafeRawPointer?
public func CFStringCreateWithCharactersNoCopy(_ a: CFAllocator!, _ b: UnsafePointer<UniChar>!, _ c: CFIndex, _ d: CFAllocator!) -> CFString! { taken(_CFStringCreateWithCharactersNoCopy(plain(a), b, c, plain(d))) }
@_silgen_name("CFStringCreateWithFileSystemRepresentation") private func _CFStringCreateWithFileSystemRepresentation(_ a: UnsafeRawPointer?, _ b: UnsafePointer<CChar>?) -> UnsafeRawPointer?
public func CFStringCreateWithFileSystemRepresentation(_ a: CFAllocator!, _ b: UnsafePointer<CChar>!) -> CFString! { taken(_CFStringCreateWithFileSystemRepresentation(plain(a), b)) }
@_silgen_name("CFStringCreateWithSubstring") private func _CFStringCreateWithSubstring(_ a: UnsafeRawPointer?, _ b: CFString?, _ c: CFRange) -> UnsafeRawPointer?
public func CFStringCreateWithSubstring(_ a: CFAllocator!, _ b: CFString!, _ c: CFRange) -> CFString! { taken(_CFStringCreateWithSubstring(plain(a), b, c)) }
@_silgen_name("CFStringDelete") private func _CFStringDelete(_ a: CFMutableString?, _ b: CFRange)
public func CFStringDelete(_ a: CFMutableString!, _ b: CFRange) { _CFStringDelete(a, b) }
@_silgen_name("CFStringFind") private func _CFStringFind(_ a: CFString?, _ b: CFString?, _ c: UInt) -> CFRange
public func CFStringFind(_ a: CFString!, _ b: CFString!, _ c: CFStringCompareFlags) -> CFRange { _CFStringFind(a, b, c.rawValue) }
@_silgen_name("CFStringFindAndReplace") private func _CFStringFindAndReplace(_ a: CFMutableString?, _ b: CFString?, _ c: CFString?, _ d: CFRange, _ e: UInt) -> CFIndex
@discardableResult public func CFStringFindAndReplace(_ a: CFMutableString!, _ b: CFString!, _ c: CFString!, _ d: CFRange, _ e: CFStringCompareFlags) -> CFIndex { _CFStringFindAndReplace(a, b, c, d, e.rawValue) }
@_silgen_name("CFStringFindCharacterFromSet") private func _CFStringFindCharacterFromSet(_ a: CFString?, _ b: CFCharacterSet?, _ c: CFRange, _ d: UInt, _ e: UnsafeMutablePointer<CFRange>?) -> UInt8
@discardableResult public func CFStringFindCharacterFromSet(_ a: CFString!, _ b: CFCharacterSet!, _ c: CFRange, _ d: CFStringCompareFlags, _ e: UnsafeMutablePointer<CFRange>!) -> Bool { _CFStringFindCharacterFromSet(a, b, c, d.rawValue, e) != 0 }
@_silgen_name("CFStringFindWithOptions") private func _CFStringFindWithOptions(_ a: CFString?, _ b: CFString?, _ c: CFRange, _ d: UInt, _ e: UnsafeMutablePointer<CFRange>?) -> UInt8
public func CFStringFindWithOptions(_ a: CFString!, _ b: CFString!, _ c: CFRange, _ d: CFStringCompareFlags, _ e: UnsafeMutablePointer<CFRange>!) -> Bool { _CFStringFindWithOptions(a, b, c, d.rawValue, e) != 0 }
@_silgen_name("CFStringFindWithOptionsAndLocale") private func _CFStringFindWithOptionsAndLocale(_ a: CFString?, _ b: CFString?, _ c: CFRange, _ d: UInt, _ e: UnsafeRawPointer?, _ f: UnsafeMutablePointer<CFRange>?) -> UInt8
public func CFStringFindWithOptionsAndLocale(_ a: CFString!, _ b: CFString!, _ c: CFRange, _ d: CFStringCompareFlags, _ e: CFLocale!, _ f: UnsafeMutablePointer<CFRange>!) -> Bool { _CFStringFindWithOptionsAndLocale(a, b, c, d.rawValue, native(e), f) != 0 }
@_silgen_name("CFStringFold") private func _CFStringFold(_ a: CFMutableString?, _ b: UInt, _ c: UnsafeRawPointer?)
public func CFStringFold(_ a: CFMutableString!, _ b: CFStringCompareFlags, _ c: CFLocale!) { _CFStringFold(a, b.rawValue, native(c)) }
@_silgen_name("CFStringGetBytes") private func _CFStringGetBytes(_ a: CFString?, _ b: CFRange, _ c: CFStringEncoding, _ d: UInt8, _ e: UInt8, _ f: UnsafeMutablePointer<UInt8>?, _ g: CFIndex, _ h: UnsafeMutablePointer<CFIndex>?) -> CFIndex
public func CFStringGetBytes(_ a: CFString!, _ b: CFRange, _ c: CFStringEncoding, _ d: UInt8, _ e: Bool, _ f: UnsafeMutablePointer<UInt8>!, _ g: CFIndex, _ h: UnsafeMutablePointer<CFIndex>!) -> CFIndex { _CFStringGetBytes(a, b, c, d, e ? 1 : 0, f, g, h) }
@_silgen_name("CFStringGetCString") private func _CFStringGetCString(_ a: CFString?, _ b: UnsafeMutablePointer<CChar>?, _ c: CFIndex, _ d: CFStringEncoding) -> UInt8
public func CFStringGetCString(_ a: CFString!, _ b: UnsafeMutablePointer<CChar>!, _ c: CFIndex, _ d: CFStringEncoding) -> Bool { _CFStringGetCString(a, b, c, d) != 0 }
@_silgen_name("CFStringGetCStringPtr") private func _CFStringGetCStringPtr(_ a: CFString?, _ b: CFStringEncoding) -> UnsafePointer<CChar>?
public func CFStringGetCStringPtr(_ a: CFString!, _ b: CFStringEncoding) -> UnsafePointer<CChar>! { _CFStringGetCStringPtr(a, b) }
@_silgen_name("CFStringGetCharacterAtIndex") private func _CFStringGetCharacterAtIndex(_ a: CFString?, _ b: CFIndex) -> UniChar
public func CFStringGetCharacterAtIndex(_ a: CFString!, _ b: CFIndex) -> UniChar { _CFStringGetCharacterAtIndex(a, b) }
@_silgen_name("CFStringGetCharacters") private func _CFStringGetCharacters(_ a: CFString?, _ b: CFRange, _ c: UnsafeMutablePointer<UniChar>?)
public func CFStringGetCharacters(_ a: CFString!, _ b: CFRange, _ c: UnsafeMutablePointer<UniChar>!) { _CFStringGetCharacters(a, b, c) }
@_silgen_name("CFStringGetCharactersPtr") private func _CFStringGetCharactersPtr(_ a: CFString?) -> UnsafePointer<UniChar>?
public func CFStringGetCharactersPtr(_ a: CFString!) -> UnsafePointer<UniChar>! { _CFStringGetCharactersPtr(a) }
@_silgen_name("CFStringGetDoubleValue") private func _CFStringGetDoubleValue(_ a: CFString?) -> Double
public func CFStringGetDoubleValue(_ a: CFString!) -> Double { _CFStringGetDoubleValue(a) }
@_silgen_name("CFStringGetFastestEncoding") private func _CFStringGetFastestEncoding(_ a: CFString?) -> CFStringEncoding
public func CFStringGetFastestEncoding(_ a: CFString!) -> CFStringEncoding { _CFStringGetFastestEncoding(a) }
@_silgen_name("CFStringGetFileSystemRepresentation") private func _CFStringGetFileSystemRepresentation(_ a: CFString?, _ b: UnsafeMutablePointer<CChar>?, _ c: CFIndex) -> UInt8
public func CFStringGetFileSystemRepresentation(_ a: CFString!, _ b: UnsafeMutablePointer<CChar>!, _ c: CFIndex) -> Bool { _CFStringGetFileSystemRepresentation(a, b, c) != 0 }
@_silgen_name("CFStringGetIntValue") private func _CFStringGetIntValue(_ a: CFString?) -> Int32
public func CFStringGetIntValue(_ a: CFString!) -> Int32 { _CFStringGetIntValue(a) }
@_silgen_name("CFStringGetLength") private func _CFStringGetLength(_ a: CFString?) -> CFIndex
public func CFStringGetLength(_ a: CFString!) -> CFIndex { _CFStringGetLength(a) }
@_silgen_name("CFStringGetLineBounds") private func _CFStringGetLineBounds(_ a: CFString?, _ b: CFRange, _ c: UnsafeMutablePointer<CFIndex>?, _ d: UnsafeMutablePointer<CFIndex>?, _ e: UnsafeMutablePointer<CFIndex>?)
public func CFStringGetLineBounds(_ a: CFString!, _ b: CFRange, _ c: UnsafeMutablePointer<CFIndex>!, _ d: UnsafeMutablePointer<CFIndex>!, _ e: UnsafeMutablePointer<CFIndex>!) { _CFStringGetLineBounds(a, b, c, d, e) }
@_silgen_name("CFStringGetMaximumSizeForEncoding") private func _CFStringGetMaximumSizeForEncoding(_ a: CFIndex, _ b: CFStringEncoding) -> CFIndex
public func CFStringGetMaximumSizeForEncoding(_ a: CFIndex, _ b: CFStringEncoding) -> CFIndex { _CFStringGetMaximumSizeForEncoding(a, b) }
@_silgen_name("CFStringGetMaximumSizeOfFileSystemRepresentation") private func _CFStringGetMaximumSizeOfFileSystemRepresentation(_ a: CFString?) -> CFIndex
public func CFStringGetMaximumSizeOfFileSystemRepresentation(_ a: CFString!) -> CFIndex { _CFStringGetMaximumSizeOfFileSystemRepresentation(a) }
@_silgen_name("CFStringGetMostCompatibleMacStringEncoding") private func _CFStringGetMostCompatibleMacStringEncoding(_ a: CFStringEncoding) -> CFStringEncoding
public func CFStringGetMostCompatibleMacStringEncoding(_ a: CFStringEncoding) -> CFStringEncoding { _CFStringGetMostCompatibleMacStringEncoding(a) }
@_silgen_name("CFStringGetNameOfEncoding") private func _CFStringGetNameOfEncoding(_ a: CFStringEncoding) -> UnsafeRawPointer?
public func CFStringGetNameOfEncoding(_ a: CFStringEncoding) -> CFString! { borrowed(_CFStringGetNameOfEncoding(a)) }
@_silgen_name("CFStringGetParagraphBounds") private func _CFStringGetParagraphBounds(_ a: CFString?, _ b: CFRange, _ c: UnsafeMutablePointer<CFIndex>?, _ d: UnsafeMutablePointer<CFIndex>?, _ e: UnsafeMutablePointer<CFIndex>?)
public func CFStringGetParagraphBounds(_ a: CFString!, _ b: CFRange, _ c: UnsafeMutablePointer<CFIndex>!, _ d: UnsafeMutablePointer<CFIndex>!, _ e: UnsafeMutablePointer<CFIndex>!) { _CFStringGetParagraphBounds(a, b, c, d, e) }
@_silgen_name("CFStringGetRangeOfComposedCharactersAtIndex") private func _CFStringGetRangeOfComposedCharactersAtIndex(_ a: CFString?, _ b: CFIndex) -> CFRange
public func CFStringGetRangeOfComposedCharactersAtIndex(_ a: CFString!, _ b: CFIndex) -> CFRange { _CFStringGetRangeOfComposedCharactersAtIndex(a, b) }
@_silgen_name("CFStringGetSmallestEncoding") private func _CFStringGetSmallestEncoding(_ a: CFString?) -> CFStringEncoding
public func CFStringGetSmallestEncoding(_ a: CFString!) -> CFStringEncoding { _CFStringGetSmallestEncoding(a) }
@_silgen_name("CFStringGetSystemEncoding") private func _CFStringGetSystemEncoding() -> CFStringEncoding
public func CFStringGetSystemEncoding() -> CFStringEncoding { _CFStringGetSystemEncoding() }
@_silgen_name("CFStringHasPrefix") private func _CFStringHasPrefix(_ a: CFString?, _ b: CFString?) -> UInt8
public func CFStringHasPrefix(_ a: CFString!, _ b: CFString!) -> Bool { _CFStringHasPrefix(a, b) != 0 }
@_silgen_name("CFStringHasSuffix") private func _CFStringHasSuffix(_ a: CFString?, _ b: CFString?) -> UInt8
public func CFStringHasSuffix(_ a: CFString!, _ b: CFString!) -> Bool { _CFStringHasSuffix(a, b) != 0 }
@_silgen_name("CFStringInsert") private func _CFStringInsert(_ a: CFMutableString?, _ b: CFIndex, _ c: CFString?)
public func CFStringInsert(_ a: CFMutableString!, _ b: CFIndex, _ c: CFString!) { _CFStringInsert(a, b, c) }
@_silgen_name("CFStringLowercase") private func _CFStringLowercase(_ a: CFMutableString?, _ b: UnsafeRawPointer?)
public func CFStringLowercase(_ a: CFMutableString!, _ b: CFLocale!) { _CFStringLowercase(a, native(b)) }
@_silgen_name("CFStringNormalize") private func _CFStringNormalize(_ a: CFMutableString?, _ b: Int)
public func CFStringNormalize(_ a: CFMutableString!, _ b: CFStringNormalizationForm) { _CFStringNormalize(a, b.rawValue) }
@_silgen_name("CFStringPad") private func _CFStringPad(_ a: CFMutableString?, _ b: CFString?, _ c: CFIndex, _ d: CFIndex)
public func CFStringPad(_ a: CFMutableString!, _ b: CFString!, _ c: CFIndex, _ d: CFIndex) { _CFStringPad(a, b, c, d) }
@_silgen_name("CFStringReplace") private func _CFStringReplace(_ a: CFMutableString?, _ b: CFRange, _ c: CFString?)
public func CFStringReplace(_ a: CFMutableString!, _ b: CFRange, _ c: CFString!) { _CFStringReplace(a, b, c) }
@_silgen_name("CFStringReplaceAll") private func _CFStringReplaceAll(_ a: CFMutableString?, _ b: CFString?)
public func CFStringReplaceAll(_ a: CFMutableString!, _ b: CFString!) { _CFStringReplaceAll(a, b) }
@_silgen_name("CFStringSetExternalCharactersNoCopy") private func _CFStringSetExternalCharactersNoCopy(_ a: CFMutableString?, _ b: UnsafeMutablePointer<UniChar>?, _ c: CFIndex, _ d: CFIndex)
public func CFStringSetExternalCharactersNoCopy(_ a: CFMutableString!, _ b: UnsafeMutablePointer<UniChar>!, _ c: CFIndex, _ d: CFIndex) { _CFStringSetExternalCharactersNoCopy(a, b, c, d) }
@_silgen_name("CFStringTransform") private func _CFStringTransform(_ a: CFMutableString?, _ b: UnsafeMutablePointer<CFRange>?, _ c: CFString?, _ d: UInt8) -> UInt8
@discardableResult public func CFStringTransform(_ a: CFMutableString!, _ b: UnsafeMutablePointer<CFRange>!, _ c: CFString!, _ d: Bool) -> Bool { _CFStringTransform(a, b, c, d ? 1 : 0) != 0 }
@_silgen_name("CFStringTrim") private func _CFStringTrim(_ a: CFMutableString?, _ b: CFString?)
public func CFStringTrim(_ a: CFMutableString!, _ b: CFString!) { _CFStringTrim(a, b) }
@_silgen_name("CFStringTrimWhitespace") private func _CFStringTrimWhitespace(_ a: CFMutableString?)
public func CFStringTrimWhitespace(_ a: CFMutableString!) { _CFStringTrimWhitespace(a) }
@_silgen_name("CFStringUppercase") private func _CFStringUppercase(_ a: CFMutableString?, _ b: UnsafeRawPointer?)
public func CFStringUppercase(_ a: CFMutableString!, _ b: CFLocale!) { _CFStringUppercase(a, native(b)) }
@_silgen_name("CFTimeZoneCopyAbbreviation") private func _CFTimeZoneCopyAbbreviation(_ a: UnsafeRawPointer?, _ b: CFAbsoluteTime) -> UnsafeRawPointer?
public func CFTimeZoneCopyAbbreviation(_ a: CFTimeZone!, _ b: CFAbsoluteTime) -> CFString! { taken(_CFTimeZoneCopyAbbreviation(native(a), b)) }
@_silgen_name("CFTimeZoneCopyAbbreviationDictionary") private func _CFTimeZoneCopyAbbreviationDictionary() -> UnsafeRawPointer?
public func CFTimeZoneCopyAbbreviationDictionary() -> CFDictionary! { taken(_CFTimeZoneCopyAbbreviationDictionary()) }
@_silgen_name("CFTimeZoneCopyDefault") private func _CFTimeZoneCopyDefault() -> UnsafeRawPointer?
public func CFTimeZoneCopyDefault() -> CFTimeZone! { taken(_CFTimeZoneCopyDefault()) }
@_silgen_name("CFTimeZoneCopyKnownNames") private func _CFTimeZoneCopyKnownNames() -> UnsafeRawPointer?
public func CFTimeZoneCopyKnownNames() -> CFArray! { taken(_CFTimeZoneCopyKnownNames()) }
@_silgen_name("CFTimeZoneCopyLocalizedName") private func _CFTimeZoneCopyLocalizedName(_ a: UnsafeRawPointer?, _ b: Int, _ c: UnsafeRawPointer?) -> UnsafeRawPointer?
public func CFTimeZoneCopyLocalizedName(_ a: CFTimeZone!, _ b: CFTimeZoneNameStyle, _ c: CFLocale!) -> CFString! { taken(_CFTimeZoneCopyLocalizedName(native(a), b.rawValue, native(c))) }
@_silgen_name("CFTimeZoneCopySystem") private func _CFTimeZoneCopySystem() -> UnsafeRawPointer?
public func CFTimeZoneCopySystem() -> CFTimeZone! { taken(_CFTimeZoneCopySystem()) }
@_silgen_name("CFTimeZoneCreate") private func _CFTimeZoneCreate(_ a: UnsafeRawPointer?, _ b: CFString?, _ c: CFData?) -> UnsafeRawPointer?
public func CFTimeZoneCreate(_ a: CFAllocator!, _ b: CFString!, _ c: CFData!) -> CFTimeZone! { taken(_CFTimeZoneCreate(plain(a), b, c)) }
@_silgen_name("CFTimeZoneCreateWithName") private func _CFTimeZoneCreateWithName(_ a: UnsafeRawPointer?, _ b: CFString?, _ c: UInt8) -> UnsafeRawPointer?
public func CFTimeZoneCreateWithName(_ a: CFAllocator!, _ b: CFString!, _ c: Bool) -> CFTimeZone! { taken(_CFTimeZoneCreateWithName(plain(a), b, c ? 1 : 0)) }
@_silgen_name("CFTimeZoneCreateWithTimeIntervalFromGMT") private func _CFTimeZoneCreateWithTimeIntervalFromGMT(_ a: UnsafeRawPointer?, _ b: CFTimeInterval) -> UnsafeRawPointer?
public func CFTimeZoneCreateWithTimeIntervalFromGMT(_ a: CFAllocator!, _ b: CFTimeInterval) -> CFTimeZone! { taken(_CFTimeZoneCreateWithTimeIntervalFromGMT(plain(a), b)) }
@_silgen_name("CFTimeZoneGetData") private func _CFTimeZoneGetData(_ a: UnsafeRawPointer?) -> UnsafeRawPointer?
public func CFTimeZoneGetData(_ a: CFTimeZone!) -> CFData! { borrowed(_CFTimeZoneGetData(native(a))) }
@_silgen_name("CFTimeZoneGetDaylightSavingTimeOffset") private func _CFTimeZoneGetDaylightSavingTimeOffset(_ a: UnsafeRawPointer?, _ b: CFAbsoluteTime) -> CFTimeInterval
public func CFTimeZoneGetDaylightSavingTimeOffset(_ a: CFTimeZone!, _ b: CFAbsoluteTime) -> CFTimeInterval { _CFTimeZoneGetDaylightSavingTimeOffset(native(a), b) }
@_silgen_name("CFTimeZoneGetName") private func _CFTimeZoneGetName(_ a: UnsafeRawPointer?) -> UnsafeRawPointer?
public func CFTimeZoneGetName(_ a: CFTimeZone!) -> CFString! { borrowed(_CFTimeZoneGetName(native(a))) }
@_silgen_name("CFTimeZoneGetNextDaylightSavingTimeTransition") private func _CFTimeZoneGetNextDaylightSavingTimeTransition(_ a: UnsafeRawPointer?, _ b: CFAbsoluteTime) -> CFAbsoluteTime
public func CFTimeZoneGetNextDaylightSavingTimeTransition(_ a: CFTimeZone!, _ b: CFAbsoluteTime) -> CFAbsoluteTime { _CFTimeZoneGetNextDaylightSavingTimeTransition(native(a), b) }
@_silgen_name("CFTimeZoneGetSecondsFromGMT") private func _CFTimeZoneGetSecondsFromGMT(_ a: UnsafeRawPointer?, _ b: CFAbsoluteTime) -> CFTimeInterval
public func CFTimeZoneGetSecondsFromGMT(_ a: CFTimeZone!, _ b: CFAbsoluteTime) -> CFTimeInterval { _CFTimeZoneGetSecondsFromGMT(native(a), b) }
@_silgen_name("CFTimeZoneGetTypeID") private func _CFTimeZoneGetTypeID() -> CFTypeID
public func CFTimeZoneGetTypeID() -> CFTypeID { _CFTimeZoneGetTypeID() }
@_silgen_name("CFTimeZoneIsDaylightSavingTime") private func _CFTimeZoneIsDaylightSavingTime(_ a: UnsafeRawPointer?, _ b: CFAbsoluteTime) -> UInt8
public func CFTimeZoneIsDaylightSavingTime(_ a: CFTimeZone!, _ b: CFAbsoluteTime) -> Bool { _CFTimeZoneIsDaylightSavingTime(native(a), b) != 0 }
@_silgen_name("CFTimeZoneResetSystem") private func _CFTimeZoneResetSystem()
public func CFTimeZoneResetSystem() { _CFTimeZoneResetSystem() }
@_silgen_name("CFTimeZoneSetAbbreviationDictionary") private func _CFTimeZoneSetAbbreviationDictionary(_ a: CFDictionary?)
public func CFTimeZoneSetAbbreviationDictionary(_ a: CFDictionary!) { _CFTimeZoneSetAbbreviationDictionary(a) }
@_silgen_name("CFTimeZoneSetDefault") private func _CFTimeZoneSetDefault(_ a: UnsafeRawPointer?)
public func CFTimeZoneSetDefault(_ a: CFTimeZone!) { _CFTimeZoneSetDefault(native(a)) }
@_silgen_name("CFTreeAppendChild") private func _CFTreeAppendChild(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutableRawPointer?)
public func CFTreeAppendChild(_ a: CFTree!, _ b: CFTree!) { _CFTreeAppendChild(a?.raw, b?.raw) }
@_silgen_name("CFTreeFindRoot") private func _CFTreeFindRoot(_ a: UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?
public func CFTreeFindRoot(_ a: CFTree!) -> CFTree! { _CFTreeFindRoot(a?.raw).map { CFTree($0, owned: false) } }
@_silgen_name("CFTreeGetChildAtIndex") private func _CFTreeGetChildAtIndex(_ a: UnsafeMutableRawPointer?, _ b: CFIndex) -> UnsafeMutableRawPointer?
public func CFTreeGetChildAtIndex(_ a: CFTree!, _ b: CFIndex) -> CFTree! { _CFTreeGetChildAtIndex(a?.raw, b).map { CFTree($0, owned: false) } }
@_silgen_name("CFTreeGetChildCount") private func _CFTreeGetChildCount(_ a: UnsafeMutableRawPointer?) -> CFIndex
public func CFTreeGetChildCount(_ a: CFTree!) -> CFIndex { _CFTreeGetChildCount(a?.raw) }
@_silgen_name("CFTreeGetFirstChild") private func _CFTreeGetFirstChild(_ a: UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?
public func CFTreeGetFirstChild(_ a: CFTree!) -> CFTree! { _CFTreeGetFirstChild(a?.raw).map { CFTree($0, owned: false) } }
@_silgen_name("CFTreeGetNextSibling") private func _CFTreeGetNextSibling(_ a: UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?
public func CFTreeGetNextSibling(_ a: CFTree!) -> CFTree! { _CFTreeGetNextSibling(a?.raw).map { CFTree($0, owned: false) } }
@_silgen_name("CFTreeGetParent") private func _CFTreeGetParent(_ a: UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?
public func CFTreeGetParent(_ a: CFTree!) -> CFTree! { _CFTreeGetParent(a?.raw).map { CFTree($0, owned: false) } }
@_silgen_name("CFTreeGetTypeID") private func _CFTreeGetTypeID() -> CFTypeID
public func CFTreeGetTypeID() -> CFTypeID { _CFTreeGetTypeID() }
@_silgen_name("CFTreeInsertSibling") private func _CFTreeInsertSibling(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutableRawPointer?)
public func CFTreeInsertSibling(_ a: CFTree!, _ b: CFTree!) { _CFTreeInsertSibling(a?.raw, b?.raw) }
@_silgen_name("CFTreePrependChild") private func _CFTreePrependChild(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutableRawPointer?)
public func CFTreePrependChild(_ a: CFTree!, _ b: CFTree!) { _CFTreePrependChild(a?.raw, b?.raw) }
@_silgen_name("CFTreeRemove") private func _CFTreeRemove(_ a: UnsafeMutableRawPointer?)
public func CFTreeRemove(_ a: CFTree!) { _CFTreeRemove(a?.raw) }
@_silgen_name("CFTreeRemoveAllChildren") private func _CFTreeRemoveAllChildren(_ a: UnsafeMutableRawPointer?)
public func CFTreeRemoveAllChildren(_ a: CFTree!) { _CFTreeRemoveAllChildren(a?.raw) }
@_silgen_name("CFURLCanBeDecomposed") private func _CFURLCanBeDecomposed(_ a: CFURL?) -> UInt8
public func CFURLCanBeDecomposed(_ a: CFURL!) -> Bool { _CFURLCanBeDecomposed(a) != 0 }
@_silgen_name("CFURLClearResourcePropertyCache") private func _CFURLClearResourcePropertyCache(_ a: CFURL?)
public func CFURLClearResourcePropertyCache(_ a: CFURL!) { _CFURLClearResourcePropertyCache(a) }
@_silgen_name("CFURLClearResourcePropertyCacheForKey") private func _CFURLClearResourcePropertyCacheForKey(_ a: CFURL?, _ b: CFString?)
public func CFURLClearResourcePropertyCacheForKey(_ a: CFURL!, _ b: CFString!) { _CFURLClearResourcePropertyCacheForKey(a, b) }
@_silgen_name("CFURLCopyAbsoluteURL") private func _CFURLCopyAbsoluteURL(_ a: CFURL?) -> UnsafeRawPointer?
public func CFURLCopyAbsoluteURL(_ a: CFURL!) -> CFURL! { taken(_CFURLCopyAbsoluteURL(a)) }
@_silgen_name("CFURLCopyFileSystemPath") private func _CFURLCopyFileSystemPath(_ a: CFURL?, _ b: Int) -> UnsafeRawPointer?
public func CFURLCopyFileSystemPath(_ a: CFURL!, _ b: CFURLPathStyle) -> CFString! { taken(_CFURLCopyFileSystemPath(a, b.rawValue)) }
@_silgen_name("CFURLCopyFragment") private func _CFURLCopyFragment(_ a: CFURL?, _ b: CFString?) -> UnsafeRawPointer?
public func CFURLCopyFragment(_ a: CFURL!, _ b: CFString!) -> CFString! { taken(_CFURLCopyFragment(a, b)) }
@_silgen_name("CFURLCopyHostName") private func _CFURLCopyHostName(_ a: CFURL?) -> UnsafeRawPointer?
public func CFURLCopyHostName(_ a: CFURL!) -> CFString! { taken(_CFURLCopyHostName(a)) }
@_silgen_name("CFURLCopyLastPathComponent") private func _CFURLCopyLastPathComponent(_ a: CFURL?) -> UnsafeRawPointer?
public func CFURLCopyLastPathComponent(_ a: CFURL!) -> CFString! { taken(_CFURLCopyLastPathComponent(a)) }
@_silgen_name("CFURLCopyNetLocation") private func _CFURLCopyNetLocation(_ a: CFURL?) -> UnsafeRawPointer?
public func CFURLCopyNetLocation(_ a: CFURL!) -> CFString! { taken(_CFURLCopyNetLocation(a)) }
@_silgen_name("CFURLCopyParameterString") private func _CFURLCopyParameterString(_ a: CFURL?, _ b: CFString?) -> UnsafeRawPointer?
public func CFURLCopyParameterString(_ a: CFURL!, _ b: CFString!) -> CFString! { taken(_CFURLCopyParameterString(a, b)) }
@_silgen_name("CFURLCopyPassword") private func _CFURLCopyPassword(_ a: CFURL?) -> UnsafeRawPointer?
public func CFURLCopyPassword(_ a: CFURL!) -> CFString! { taken(_CFURLCopyPassword(a)) }
@_silgen_name("CFURLCopyPath") private func _CFURLCopyPath(_ a: CFURL?) -> UnsafeRawPointer?
public func CFURLCopyPath(_ a: CFURL!) -> CFString! { taken(_CFURLCopyPath(a)) }
@_silgen_name("CFURLCopyPathExtension") private func _CFURLCopyPathExtension(_ a: CFURL?) -> UnsafeRawPointer?
public func CFURLCopyPathExtension(_ a: CFURL!) -> CFString! { taken(_CFURLCopyPathExtension(a)) }
@_silgen_name("CFURLCopyQueryString") private func _CFURLCopyQueryString(_ a: CFURL?, _ b: CFString?) -> UnsafeRawPointer?
public func CFURLCopyQueryString(_ a: CFURL!, _ b: CFString!) -> CFString! { taken(_CFURLCopyQueryString(a, b)) }
@_silgen_name("CFURLCopyResourcePropertiesForKeys") private func _CFURLCopyResourcePropertiesForKeys(_ a: CFURL?, _ b: CFArray?, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> UnsafeRawPointer?
public func CFURLCopyResourcePropertiesForKeys(_ a: CFURL!, _ b: CFArray!, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Unmanaged<CFDictionary>! { handed(_CFURLCopyResourcePropertiesForKeys(a, b, c)) }
@_silgen_name("CFURLCopyResourcePropertyForKey") private func _CFURLCopyResourcePropertyForKey(_ a: CFURL?, _ b: CFString?, _ c: UnsafeMutableRawPointer?, _ d: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> UInt8
public func CFURLCopyResourcePropertyForKey(_ a: CFURL!, _ b: CFString!, _ c: UnsafeMutableRawPointer!, _ d: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool { _CFURLCopyResourcePropertyForKey(a, b, c, d) != 0 }
@_silgen_name("CFURLCopyResourceSpecifier") private func _CFURLCopyResourceSpecifier(_ a: CFURL?) -> UnsafeRawPointer?
public func CFURLCopyResourceSpecifier(_ a: CFURL!) -> CFString! { taken(_CFURLCopyResourceSpecifier(a)) }
@_silgen_name("CFURLCopyScheme") private func _CFURLCopyScheme(_ a: CFURL?) -> UnsafeRawPointer?
public func CFURLCopyScheme(_ a: CFURL!) -> CFString! { taken(_CFURLCopyScheme(a)) }
@_silgen_name("CFURLCopyStrictPath") private func _CFURLCopyStrictPath(_ a: CFURL?, _ b: UnsafeMutablePointer<DarwinBoolean>?) -> UnsafeRawPointer?
public func CFURLCopyStrictPath(_ a: CFURL!, _ b: UnsafeMutablePointer<DarwinBoolean>!) -> CFString! { taken(_CFURLCopyStrictPath(a, b)) }
@_silgen_name("CFURLCopyUserName") private func _CFURLCopyUserName(_ a: CFURL?) -> UnsafeRawPointer?
public func CFURLCopyUserName(_ a: CFURL!) -> CFString! { taken(_CFURLCopyUserName(a)) }
@_silgen_name("CFURLCreateAbsoluteURLWithBytes") private func _CFURLCreateAbsoluteURLWithBytes(_ a: UnsafeRawPointer?, _ b: UnsafePointer<UInt8>?, _ c: CFIndex, _ d: CFStringEncoding, _ e: CFURL?, _ f: UInt8) -> UnsafeRawPointer?
public func CFURLCreateAbsoluteURLWithBytes(_ a: CFAllocator!, _ b: UnsafePointer<UInt8>!, _ c: CFIndex, _ d: CFStringEncoding, _ e: CFURL!, _ f: Bool) -> CFURL! { taken(_CFURLCreateAbsoluteURLWithBytes(plain(a), b, c, d, e, f ? 1 : 0)) }
@_silgen_name("CFURLCreateCopyAppendingPathComponent") private func _CFURLCreateCopyAppendingPathComponent(_ a: UnsafeRawPointer?, _ b: CFURL?, _ c: CFString?, _ d: UInt8) -> UnsafeRawPointer?
public func CFURLCreateCopyAppendingPathComponent(_ a: CFAllocator!, _ b: CFURL!, _ c: CFString!, _ d: Bool) -> CFURL! { taken(_CFURLCreateCopyAppendingPathComponent(plain(a), b, c, d ? 1 : 0)) }
@_silgen_name("CFURLCreateCopyAppendingPathExtension") private func _CFURLCreateCopyAppendingPathExtension(_ a: UnsafeRawPointer?, _ b: CFURL?, _ c: CFString?) -> UnsafeRawPointer?
public func CFURLCreateCopyAppendingPathExtension(_ a: CFAllocator!, _ b: CFURL!, _ c: CFString!) -> CFURL! { taken(_CFURLCreateCopyAppendingPathExtension(plain(a), b, c)) }
@_silgen_name("CFURLCreateCopyDeletingLastPathComponent") private func _CFURLCreateCopyDeletingLastPathComponent(_ a: UnsafeRawPointer?, _ b: CFURL?) -> UnsafeRawPointer?
public func CFURLCreateCopyDeletingLastPathComponent(_ a: CFAllocator!, _ b: CFURL!) -> CFURL! { taken(_CFURLCreateCopyDeletingLastPathComponent(plain(a), b)) }
@_silgen_name("CFURLCreateCopyDeletingPathExtension") private func _CFURLCreateCopyDeletingPathExtension(_ a: UnsafeRawPointer?, _ b: CFURL?) -> UnsafeRawPointer?
public func CFURLCreateCopyDeletingPathExtension(_ a: CFAllocator!, _ b: CFURL!) -> CFURL! { taken(_CFURLCreateCopyDeletingPathExtension(plain(a), b)) }
@_silgen_name("CFURLCreateData") private func _CFURLCreateData(_ a: UnsafeRawPointer?, _ b: CFURL?, _ c: CFStringEncoding, _ d: UInt8) -> UnsafeRawPointer?
public func CFURLCreateData(_ a: CFAllocator!, _ b: CFURL!, _ c: CFStringEncoding, _ d: Bool) -> CFData! { taken(_CFURLCreateData(plain(a), b, c, d ? 1 : 0)) }
@_silgen_name("CFURLCreateDataAndPropertiesFromResource") private func _CFURLCreateDataAndPropertiesFromResource(_ a: UnsafeRawPointer?, _ b: CFURL?, _ c: UnsafeMutablePointer<Unmanaged<CFData>?>?, _ d: UnsafeMutablePointer<Unmanaged<CFDictionary>?>?, _ e: CFArray?, _ f: UnsafeMutablePointer<Int32>?) -> UInt8
public func CFURLCreateDataAndPropertiesFromResource(_ a: CFAllocator!, _ b: CFURL!, _ c: UnsafeMutablePointer<Unmanaged<CFData>?>!, _ d: UnsafeMutablePointer<Unmanaged<CFDictionary>?>!, _ e: CFArray!, _ f: UnsafeMutablePointer<Int32>!) -> Bool { _CFURLCreateDataAndPropertiesFromResource(plain(a), b, c, d, e, f) != 0 }
@_silgen_name("CFURLCreateFileReferenceURL") private func _CFURLCreateFileReferenceURL(_ a: UnsafeRawPointer?, _ b: CFURL?, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> UnsafeRawPointer?
public func CFURLCreateFileReferenceURL(_ a: CFAllocator!, _ b: CFURL!, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Unmanaged<CFURL>! { handed(_CFURLCreateFileReferenceURL(plain(a), b, c)) }
@_silgen_name("CFURLCreateFromFileSystemRepresentation") private func _CFURLCreateFromFileSystemRepresentation(_ a: UnsafeRawPointer?, _ b: UnsafePointer<UInt8>?, _ c: CFIndex, _ d: UInt8) -> UnsafeRawPointer?
public func CFURLCreateFromFileSystemRepresentation(_ a: CFAllocator!, _ b: UnsafePointer<UInt8>!, _ c: CFIndex, _ d: Bool) -> CFURL! { taken(_CFURLCreateFromFileSystemRepresentation(plain(a), b, c, d ? 1 : 0)) }
@_silgen_name("CFURLCreateFromFileSystemRepresentationRelativeToBase") private func _CFURLCreateFromFileSystemRepresentationRelativeToBase(_ a: UnsafeRawPointer?, _ b: UnsafePointer<UInt8>?, _ c: CFIndex, _ d: UInt8, _ e: CFURL?) -> UnsafeRawPointer?
public func CFURLCreateFromFileSystemRepresentationRelativeToBase(_ a: CFAllocator!, _ b: UnsafePointer<UInt8>!, _ c: CFIndex, _ d: Bool, _ e: CFURL!) -> CFURL! { taken(_CFURLCreateFromFileSystemRepresentationRelativeToBase(plain(a), b, c, d ? 1 : 0, e)) }
@_silgen_name("CFURLCreatePropertyFromResource") private func _CFURLCreatePropertyFromResource(_ a: UnsafeRawPointer?, _ b: CFURL?, _ c: CFString?, _ d: UnsafeMutablePointer<Int32>?) -> UnsafeRawPointer?
public func CFURLCreatePropertyFromResource(_ a: CFAllocator!, _ b: CFURL!, _ c: CFString!, _ d: UnsafeMutablePointer<Int32>!) -> CFTypeRef! { taken(_CFURLCreatePropertyFromResource(plain(a), b, c, d)) }
@_silgen_name("CFURLCreateStringByAddingPercentEscapes") private func _CFURLCreateStringByAddingPercentEscapes(_ a: UnsafeRawPointer?, _ b: CFString?, _ c: CFString?, _ d: CFString?, _ e: CFStringEncoding) -> UnsafeRawPointer?
public func CFURLCreateStringByAddingPercentEscapes(_ a: CFAllocator!, _ b: CFString!, _ c: CFString!, _ d: CFString!, _ e: CFStringEncoding) -> CFString! { taken(_CFURLCreateStringByAddingPercentEscapes(plain(a), b, c, d, e)) }
@_silgen_name("CFURLCreateStringByReplacingPercentEscapes") private func _CFURLCreateStringByReplacingPercentEscapes(_ a: UnsafeRawPointer?, _ b: CFString?, _ c: CFString?) -> UnsafeRawPointer?
public func CFURLCreateStringByReplacingPercentEscapes(_ a: CFAllocator!, _ b: CFString!, _ c: CFString!) -> CFString! { taken(_CFURLCreateStringByReplacingPercentEscapes(plain(a), b, c)) }
@_silgen_name("CFURLCreateStringByReplacingPercentEscapesUsingEncoding") private func _CFURLCreateStringByReplacingPercentEscapesUsingEncoding(_ a: UnsafeRawPointer?, _ b: CFString?, _ c: CFString?, _ d: CFStringEncoding) -> UnsafeRawPointer?
public func CFURLCreateStringByReplacingPercentEscapesUsingEncoding(_ a: CFAllocator!, _ b: CFString!, _ c: CFString!, _ d: CFStringEncoding) -> CFString! { taken(_CFURLCreateStringByReplacingPercentEscapesUsingEncoding(plain(a), b, c, d)) }
@_silgen_name("CFURLCreateWithBytes") private func _CFURLCreateWithBytes(_ a: UnsafeRawPointer?, _ b: UnsafePointer<UInt8>?, _ c: CFIndex, _ d: CFStringEncoding, _ e: CFURL?) -> UnsafeRawPointer?
public func CFURLCreateWithBytes(_ a: CFAllocator!, _ b: UnsafePointer<UInt8>!, _ c: CFIndex, _ d: CFStringEncoding, _ e: CFURL!) -> CFURL! { taken(_CFURLCreateWithBytes(plain(a), b, c, d, e)) }
@_silgen_name("CFURLCreateWithFileSystemPath") private func _CFURLCreateWithFileSystemPath(_ a: UnsafeRawPointer?, _ b: CFString?, _ c: Int, _ d: UInt8) -> UnsafeRawPointer?
public func CFURLCreateWithFileSystemPath(_ a: CFAllocator!, _ b: CFString!, _ c: CFURLPathStyle, _ d: Bool) -> CFURL! { taken(_CFURLCreateWithFileSystemPath(plain(a), b, c.rawValue, d ? 1 : 0)) }
@_silgen_name("CFURLCreateWithFileSystemPathRelativeToBase") private func _CFURLCreateWithFileSystemPathRelativeToBase(_ a: UnsafeRawPointer?, _ b: CFString?, _ c: Int, _ d: UInt8, _ e: CFURL?) -> UnsafeRawPointer?
public func CFURLCreateWithFileSystemPathRelativeToBase(_ a: CFAllocator!, _ b: CFString!, _ c: CFURLPathStyle, _ d: Bool, _ e: CFURL!) -> CFURL! { taken(_CFURLCreateWithFileSystemPathRelativeToBase(plain(a), b, c.rawValue, d ? 1 : 0, e)) }
@_silgen_name("CFURLDestroyResource") private func _CFURLDestroyResource(_ a: CFURL?, _ b: UnsafeMutablePointer<Int32>?) -> UInt8
public func CFURLDestroyResource(_ a: CFURL!, _ b: UnsafeMutablePointer<Int32>!) -> Bool { _CFURLDestroyResource(a, b) != 0 }
@_silgen_name("CFURLGetBaseURL") private func _CFURLGetBaseURL(_ a: CFURL?) -> UnsafeRawPointer?
public func CFURLGetBaseURL(_ a: CFURL!) -> CFURL! { borrowed(_CFURLGetBaseURL(a)) }
@_silgen_name("CFURLGetByteRangeForComponent") private func _CFURLGetByteRangeForComponent(_ a: CFURL?, _ b: Int, _ c: UnsafeMutablePointer<CFRange>?) -> CFRange
public func CFURLGetByteRangeForComponent(_ a: CFURL!, _ b: CFURLComponentType, _ c: UnsafeMutablePointer<CFRange>!) -> CFRange { _CFURLGetByteRangeForComponent(a, b.rawValue, c) }
@_silgen_name("CFURLGetBytes") private func _CFURLGetBytes(_ a: CFURL?, _ b: UnsafeMutablePointer<UInt8>?, _ c: CFIndex) -> CFIndex
public func CFURLGetBytes(_ a: CFURL!, _ b: UnsafeMutablePointer<UInt8>!, _ c: CFIndex) -> CFIndex { _CFURLGetBytes(a, b, c) }
@_silgen_name("CFURLGetFileSystemRepresentation") private func _CFURLGetFileSystemRepresentation(_ a: CFURL?, _ b: UInt8, _ c: UnsafeMutablePointer<UInt8>?, _ d: CFIndex) -> UInt8
public func CFURLGetFileSystemRepresentation(_ a: CFURL!, _ b: Bool, _ c: UnsafeMutablePointer<UInt8>!, _ d: CFIndex) -> Bool { _CFURLGetFileSystemRepresentation(a, b ? 1 : 0, c, d) != 0 }
@_silgen_name("CFURLGetPortNumber") private func _CFURLGetPortNumber(_ a: CFURL?) -> Int32
public func CFURLGetPortNumber(_ a: CFURL!) -> Int32 { _CFURLGetPortNumber(a) }
@_silgen_name("CFURLGetString") private func _CFURLGetString(_ a: CFURL?) -> UnsafeRawPointer?
public func CFURLGetString(_ a: CFURL!) -> CFString! { borrowed(_CFURLGetString(a)) }
@_silgen_name("CFURLHasDirectoryPath") private func _CFURLHasDirectoryPath(_ a: CFURL?) -> UInt8
public func CFURLHasDirectoryPath(_ a: CFURL!) -> Bool { _CFURLHasDirectoryPath(a) != 0 }
@_silgen_name("CFURLSetResourcePropertiesForKeys") private func _CFURLSetResourcePropertiesForKeys(_ a: CFURL?, _ b: CFDictionary?, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> UInt8
@discardableResult public func CFURLSetResourcePropertiesForKeys(_ a: CFURL!, _ b: CFDictionary!, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool { _CFURLSetResourcePropertiesForKeys(a, b, c) != 0 }
@_silgen_name("CFURLSetResourcePropertyForKey") private func _CFURLSetResourcePropertyForKey(_ a: CFURL?, _ b: CFString?, _ c: UnsafeRawPointer?, _ d: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> UInt8
@discardableResult public func CFURLSetResourcePropertyForKey(_ a: CFURL!, _ b: CFString!, _ c: CFTypeRef!, _ d: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool { _CFURLSetResourcePropertyForKey(a, b, native(c), d) != 0 }
@_silgen_name("CFURLSetTemporaryResourcePropertyForKey") private func _CFURLSetTemporaryResourcePropertyForKey(_ a: CFURL?, _ b: CFString?, _ c: UnsafeRawPointer?)
public func CFURLSetTemporaryResourcePropertyForKey(_ a: CFURL!, _ b: CFString!, _ c: CFTypeRef!) { _CFURLSetTemporaryResourcePropertyForKey(a, b, native(c)) }
@_silgen_name("CFURLWriteDataAndPropertiesToResource") private func _CFURLWriteDataAndPropertiesToResource(_ a: CFURL?, _ b: CFData?, _ c: CFDictionary?, _ d: UnsafeMutablePointer<Int32>?) -> UInt8
@discardableResult public func CFURLWriteDataAndPropertiesToResource(_ a: CFURL!, _ b: CFData!, _ c: CFDictionary!, _ d: UnsafeMutablePointer<Int32>!) -> Bool { _CFURLWriteDataAndPropertiesToResource(a, b, c, d) != 0 }
@_silgen_name("CFUUIDCreate") private func _CFUUIDCreate(_ a: UnsafeRawPointer?) -> UnsafeMutableRawPointer?
public func CFUUIDCreate(_ a: CFAllocator!) -> CFUUID! { _CFUUIDCreate(plain(a)).map { CFUUID($0, owned: true) } }
@_silgen_name("CFUUIDCreateFromString") private func _CFUUIDCreateFromString(_ a: UnsafeRawPointer?, _ b: CFString?) -> UnsafeMutableRawPointer?
public func CFUUIDCreateFromString(_ a: CFAllocator!, _ b: CFString!) -> CFUUID! { _CFUUIDCreateFromString(plain(a), b).map { CFUUID($0, owned: true) } }
@_silgen_name("CFUUIDCreateString") private func _CFUUIDCreateString(_ a: UnsafeRawPointer?, _ b: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFUUIDCreateString(_ a: CFAllocator!, _ b: CFUUID!) -> CFString! { taken(_CFUUIDCreateString(plain(a), b?.raw)) }
@_silgen_name("CFUUIDCreateWithBytes") private func _CFUUIDCreateWithBytes(_ a: UnsafeRawPointer?, _ b: UInt8, _ c: UInt8, _ d: UInt8, _ e: UInt8, _ f: UInt8, _ g: UInt8, _ h: UInt8, _ i: UInt8, _ j: UInt8, _ k: UInt8, _ l: UInt8, _ m: UInt8, _ n: UInt8, _ o: UInt8, _ p: UInt8, _ q: UInt8) -> UnsafeMutableRawPointer?
public func CFUUIDCreateWithBytes(_ a: CFAllocator!, _ b: UInt8, _ c: UInt8, _ d: UInt8, _ e: UInt8, _ f: UInt8, _ g: UInt8, _ h: UInt8, _ i: UInt8, _ j: UInt8, _ k: UInt8, _ l: UInt8, _ m: UInt8, _ n: UInt8, _ o: UInt8, _ p: UInt8, _ q: UInt8) -> CFUUID! { _CFUUIDCreateWithBytes(plain(a), b, c, d, e, f, g, h, i, j, k, l, m, n, o, p, q).map { CFUUID($0, owned: true) } }
@_silgen_name("CFUUIDGetConstantUUIDWithBytes") private func _CFUUIDGetConstantUUIDWithBytes(_ a: UnsafeRawPointer?, _ b: UInt8, _ c: UInt8, _ d: UInt8, _ e: UInt8, _ f: UInt8, _ g: UInt8, _ h: UInt8, _ i: UInt8, _ j: UInt8, _ k: UInt8, _ l: UInt8, _ m: UInt8, _ n: UInt8, _ o: UInt8, _ p: UInt8, _ q: UInt8) -> UnsafeMutableRawPointer?
public func CFUUIDGetConstantUUIDWithBytes(_ a: CFAllocator!, _ b: UInt8, _ c: UInt8, _ d: UInt8, _ e: UInt8, _ f: UInt8, _ g: UInt8, _ h: UInt8, _ i: UInt8, _ j: UInt8, _ k: UInt8, _ l: UInt8, _ m: UInt8, _ n: UInt8, _ o: UInt8, _ p: UInt8, _ q: UInt8) -> CFUUID! { _CFUUIDGetConstantUUIDWithBytes(plain(a), b, c, d, e, f, g, h, i, j, k, l, m, n, o, p, q).map { CFUUID($0, owned: false) } }
@_silgen_name("CFUUIDGetTypeID") private func _CFUUIDGetTypeID() -> CFTypeID
public func CFUUIDGetTypeID() -> CFTypeID { _CFUUIDGetTypeID() }
@_silgen_name("CFWriteStreamCanAcceptBytes") private func _CFWriteStreamCanAcceptBytes(_ a: UnsafeMutableRawPointer?) -> UInt8
@discardableResult public func CFWriteStreamCanAcceptBytes(_ a: CFWriteStream!) -> Bool { _CFWriteStreamCanAcceptBytes(a?.raw) != 0 }
@_silgen_name("CFWriteStreamClose") private func _CFWriteStreamClose(_ a: UnsafeMutableRawPointer?)
public func CFWriteStreamClose(_ a: CFWriteStream!) { _CFWriteStreamClose(a?.raw) }
@_silgen_name("CFWriteStreamCopyError") private func _CFWriteStreamCopyError(_ a: UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public func CFWriteStreamCopyError(_ a: CFWriteStream!) -> CFError! { taken(_CFWriteStreamCopyError(a?.raw)) }
@_silgen_name("CFWriteStreamCopyProperty") private func _CFWriteStreamCopyProperty(_ a: UnsafeMutableRawPointer?, _ b: CFString?) -> UnsafeRawPointer?
public func CFWriteStreamCopyProperty(_ a: CFWriteStream!, _ b: CFStreamPropertyKey!) -> CFTypeRef! { taken(_CFWriteStreamCopyProperty(a?.raw, b?.rawValue)) }
@_silgen_name("CFWriteStreamCreateWithAllocatedBuffers") private func _CFWriteStreamCreateWithAllocatedBuffers(_ a: UnsafeRawPointer?, _ b: UnsafeRawPointer?) -> UnsafeMutableRawPointer?
public func CFWriteStreamCreateWithAllocatedBuffers(_ a: CFAllocator!, _ b: CFAllocator!) -> CFWriteStream! { _CFWriteStreamCreateWithAllocatedBuffers(plain(a), plain(b)).map { CFWriteStream($0, owned: true) } }
@_silgen_name("CFWriteStreamCreateWithBuffer") private func _CFWriteStreamCreateWithBuffer(_ a: UnsafeRawPointer?, _ b: UnsafeMutablePointer<UInt8>?, _ c: CFIndex) -> UnsafeMutableRawPointer?
public func CFWriteStreamCreateWithBuffer(_ a: CFAllocator!, _ b: UnsafeMutablePointer<UInt8>!, _ c: CFIndex) -> CFWriteStream! { _CFWriteStreamCreateWithBuffer(plain(a), b, c).map { CFWriteStream($0, owned: true) } }
@_silgen_name("CFWriteStreamCreateWithFile") private func _CFWriteStreamCreateWithFile(_ a: UnsafeRawPointer?, _ b: CFURL?) -> UnsafeMutableRawPointer?
public func CFWriteStreamCreateWithFile(_ a: CFAllocator!, _ b: CFURL!) -> CFWriteStream! { _CFWriteStreamCreateWithFile(plain(a), b).map { CFWriteStream($0, owned: true) } }
@_silgen_name("CFWriteStreamGetError") private func _CFWriteStreamGetError(_ a: UnsafeMutableRawPointer?) -> CFStreamError
public func CFWriteStreamGetError(_ a: CFWriteStream!) -> CFStreamError { _CFWriteStreamGetError(a?.raw) }
@_silgen_name("CFWriteStreamGetStatus") private func _CFWriteStreamGetStatus(_ a: UnsafeMutableRawPointer?) -> Int
public func CFWriteStreamGetStatus(_ a: CFWriteStream!) -> CFStreamStatus { CFStreamStatus(rawValue: _CFWriteStreamGetStatus(a?.raw))! }
@_silgen_name("CFWriteStreamGetTypeID") private func _CFWriteStreamGetTypeID() -> CFTypeID
public func CFWriteStreamGetTypeID() -> CFTypeID { _CFWriteStreamGetTypeID() }
@_silgen_name("CFWriteStreamOpen") private func _CFWriteStreamOpen(_ a: UnsafeMutableRawPointer?) -> UInt8
@discardableResult public func CFWriteStreamOpen(_ a: CFWriteStream!) -> Bool { _CFWriteStreamOpen(a?.raw) != 0 }
@_silgen_name("CFWriteStreamScheduleWithRunLoop") private func _CFWriteStreamScheduleWithRunLoop(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFString?)
public func CFWriteStreamScheduleWithRunLoop(_ a: CFWriteStream!, _ b: CFRunLoop!, _ c: CFRunLoopMode!) { _CFWriteStreamScheduleWithRunLoop(a?.raw, b?.raw, c?.rawValue) }
@_silgen_name("CFWriteStreamSetProperty") private func _CFWriteStreamSetProperty(_ a: UnsafeMutableRawPointer?, _ b: CFString?, _ c: UnsafeRawPointer?) -> UInt8
@discardableResult public func CFWriteStreamSetProperty(_ a: CFWriteStream!, _ b: CFStreamPropertyKey!, _ c: CFTypeRef!) -> Bool { _CFWriteStreamSetProperty(a?.raw, b?.rawValue, native(c)) != 0 }
@_silgen_name("CFWriteStreamUnscheduleFromRunLoop") private func _CFWriteStreamUnscheduleFromRunLoop(_ a: UnsafeMutableRawPointer?, _ b: UnsafeMutableRawPointer?, _ c: CFString?)
public func CFWriteStreamUnscheduleFromRunLoop(_ a: CFWriteStream!, _ b: CFRunLoop!, _ c: CFRunLoopMode!) { _CFWriteStreamUnscheduleFromRunLoop(a?.raw, b?.raw, c?.rawValue) }
@_silgen_name("CFWriteStreamWrite") private func _CFWriteStreamWrite(_ a: UnsafeMutableRawPointer?, _ b: UnsafePointer<UInt8>?, _ c: CFIndex) -> CFIndex
@discardableResult public func CFWriteStreamWrite(_ a: CFWriteStream!, _ b: UnsafePointer<UInt8>!, _ c: CFIndex) -> CFIndex { _CFWriteStreamWrite(a?.raw, b, c) }

// MARK: Constants

nonisolated(unsafe) public let kCFURLFileExists: CFString! = constant("kCFURLFileExists")
nonisolated(unsafe) public let kCFURLFileDirectoryContents: CFString! = constant("kCFURLFileDirectoryContents")
nonisolated(unsafe) public let kCFURLFileLength: CFString! = constant("kCFURLFileLength")
nonisolated(unsafe) public let kCFURLFileLastModificationTime: CFString! = constant("kCFURLFileLastModificationTime")
nonisolated(unsafe) public let kCFURLFilePOSIXMode: CFString! = constant("kCFURLFilePOSIXMode")
nonisolated(unsafe) public let kCFURLFileOwnerID: CFString! = constant("kCFURLFileOwnerID")
nonisolated(unsafe) public let kCFURLHTTPStatusCode: CFString! = constant("kCFURLHTTPStatusCode")
nonisolated(unsafe) public let kCFURLHTTPStatusLine: CFString! = constant("kCFURLHTTPStatusLine")
nonisolated(unsafe) public let kCFPreferencesAnyApplication: CFString = constant("kCFPreferencesAnyApplication")
nonisolated(unsafe) public let kCFPreferencesAnyHost: CFString = constant("kCFPreferencesAnyHost")
nonisolated(unsafe) public let kCFPreferencesAnyUser: CFString = constant("kCFPreferencesAnyUser")
nonisolated(unsafe) public let kCFPreferencesCurrentApplication: CFString = constant("kCFPreferencesCurrentApplication")
nonisolated(unsafe) public let kCFPreferencesCurrentHost: CFString = constant("kCFPreferencesCurrentHost")
nonisolated(unsafe) public let kCFPreferencesCurrentUser: CFString = constant("kCFPreferencesCurrentUser")
nonisolated(unsafe) public let kCFSocketCommandKey: CFString! = constant("kCFSocketCommandKey")
nonisolated(unsafe) public let kCFSocketNameKey: CFString! = constant("kCFSocketNameKey")
nonisolated(unsafe) public let kCFSocketValueKey: CFString! = constant("kCFSocketValueKey")
nonisolated(unsafe) public let kCFSocketResultKey: CFString! = constant("kCFSocketResultKey")
nonisolated(unsafe) public let kCFSocketErrorKey: CFString! = constant("kCFSocketErrorKey")
nonisolated(unsafe) public let kCFSocketRegisterCommand: CFString! = constant("kCFSocketRegisterCommand")
nonisolated(unsafe) public let kCFSocketRetrieveCommand: CFString! = constant("kCFSocketRetrieveCommand")
nonisolated(unsafe) public let kCFBundleInfoDictionaryVersionKey: CFString! = constant("kCFBundleInfoDictionaryVersionKey")
nonisolated(unsafe) public let kCFBundleDevelopmentRegionKey: CFString! = constant("kCFBundleDevelopmentRegionKey")
nonisolated(unsafe) public let kCFBundleLocalizationsKey: CFString! = constant("kCFBundleLocalizationsKey")
nonisolated(unsafe) public let kCFErrorLocalizedDescriptionKey: CFString! = constant("kCFErrorLocalizedDescriptionKey")
nonisolated(unsafe) public let kCFErrorLocalizedFailureReasonKey: CFString! = constant("kCFErrorLocalizedFailureReasonKey")
nonisolated(unsafe) public let kCFErrorLocalizedRecoverySuggestionKey: CFString! = constant("kCFErrorLocalizedRecoverySuggestionKey")
nonisolated(unsafe) public let kCFErrorDescriptionKey: CFString! = constant("kCFErrorDescriptionKey")
nonisolated(unsafe) public let kCFErrorUnderlyingErrorKey: CFString! = constant("kCFErrorUnderlyingErrorKey")
nonisolated(unsafe) public let kCFErrorURLKey: CFString! = constant("kCFErrorURLKey")
nonisolated(unsafe) public let kCFErrorFilePathKey: CFString! = constant("kCFErrorFilePathKey")
nonisolated(unsafe) public let kCFStringTransformStripCombiningMarks: CFString! = constant("kCFStringTransformStripCombiningMarks")
nonisolated(unsafe) public let kCFStringTransformToLatin: CFString! = constant("kCFStringTransformToLatin")
nonisolated(unsafe) public let kCFStringTransformFullwidthHalfwidth: CFString! = constant("kCFStringTransformFullwidthHalfwidth")
nonisolated(unsafe) public let kCFStringTransformLatinKatakana: CFString! = constant("kCFStringTransformLatinKatakana")
nonisolated(unsafe) public let kCFStringTransformLatinHiragana: CFString! = constant("kCFStringTransformLatinHiragana")
nonisolated(unsafe) public let kCFStringTransformHiraganaKatakana: CFString! = constant("kCFStringTransformHiraganaKatakana")
nonisolated(unsafe) public let kCFStringTransformMandarinLatin: CFString! = constant("kCFStringTransformMandarinLatin")
nonisolated(unsafe) public let kCFStringTransformLatinHangul: CFString! = constant("kCFStringTransformLatinHangul")
nonisolated(unsafe) public let kCFStringTransformLatinArabic: CFString! = constant("kCFStringTransformLatinArabic")
nonisolated(unsafe) public let kCFStringTransformLatinHebrew: CFString! = constant("kCFStringTransformLatinHebrew")
nonisolated(unsafe) public let kCFStringTransformLatinThai: CFString! = constant("kCFStringTransformLatinThai")
nonisolated(unsafe) public let kCFStringTransformLatinCyrillic: CFString! = constant("kCFStringTransformLatinCyrillic")
nonisolated(unsafe) public let kCFStringTransformLatinGreek: CFString! = constant("kCFStringTransformLatinGreek")
nonisolated(unsafe) public let kCFStringTransformToXMLHex: CFString! = constant("kCFStringTransformToXMLHex")
nonisolated(unsafe) public let kCFStringTransformToUnicodeName: CFString! = constant("kCFStringTransformToUnicodeName")
nonisolated(unsafe) public let kCFStringTransformStripDiacritics: CFString! = constant("kCFStringTransformStripDiacritics")
nonisolated(unsafe) public let kCFPlugInDynamicRegistrationKey: CFString! = constant("kCFPlugInDynamicRegistrationKey")
nonisolated(unsafe) public let kCFPlugInDynamicRegisterFunctionKey: CFString! = constant("kCFPlugInDynamicRegisterFunctionKey")
nonisolated(unsafe) public let kCFPlugInUnloadFunctionKey: CFString! = constant("kCFPlugInUnloadFunctionKey")
nonisolated(unsafe) public let kCFPlugInFactoriesKey: CFString! = constant("kCFPlugInFactoriesKey")
nonisolated(unsafe) public let kCFPlugInTypesKey: CFString! = constant("kCFPlugInTypesKey")
nonisolated(unsafe) public let kCFURLNameKey: CFString! = constant("kCFURLNameKey")
nonisolated(unsafe) public let kCFURLLocalizedNameKey: CFString! = constant("kCFURLLocalizedNameKey")
nonisolated(unsafe) public let kCFURLPathKey: CFString! = constant("kCFURLPathKey")
nonisolated(unsafe) public let kCFURLIsRegularFileKey: CFString! = constant("kCFURLIsRegularFileKey")
nonisolated(unsafe) public let kCFURLIsDirectoryKey: CFString! = constant("kCFURLIsDirectoryKey")
nonisolated(unsafe) public let kCFURLIsSymbolicLinkKey: CFString! = constant("kCFURLIsSymbolicLinkKey")
nonisolated(unsafe) public let kCFURLIsVolumeKey: CFString! = constant("kCFURLIsVolumeKey")
nonisolated(unsafe) public let kCFURLIsPackageKey: CFString! = constant("kCFURLIsPackageKey")
nonisolated(unsafe) public let kCFURLIsSystemImmutableKey: CFString! = constant("kCFURLIsSystemImmutableKey")
nonisolated(unsafe) public let kCFURLIsUserImmutableKey: CFString! = constant("kCFURLIsUserImmutableKey")
nonisolated(unsafe) public let kCFURLIsHiddenKey: CFString! = constant("kCFURLIsHiddenKey")
nonisolated(unsafe) public let kCFURLHasHiddenExtensionKey: CFString! = constant("kCFURLHasHiddenExtensionKey")
nonisolated(unsafe) public let kCFURLCreationDateKey: CFString! = constant("kCFURLCreationDateKey")
nonisolated(unsafe) public let kCFURLContentAccessDateKey: CFString! = constant("kCFURLContentAccessDateKey")
nonisolated(unsafe) public let kCFURLContentModificationDateKey: CFString! = constant("kCFURLContentModificationDateKey")
nonisolated(unsafe) public let kCFURLAttributeModificationDateKey: CFString! = constant("kCFURLAttributeModificationDateKey")
nonisolated(unsafe) public let kCFURLLinkCountKey: CFString! = constant("kCFURLLinkCountKey")
nonisolated(unsafe) public let kCFURLParentDirectoryURLKey: CFString! = constant("kCFURLParentDirectoryURLKey")
nonisolated(unsafe) public let kCFURLVolumeURLKey: CFString! = constant("kCFURLVolumeURLKey")
nonisolated(unsafe) public let kCFURLTypeIdentifierKey: CFString! = constant("kCFURLTypeIdentifierKey")
nonisolated(unsafe) public let kCFURLLocalizedTypeDescriptionKey: CFString! = constant("kCFURLLocalizedTypeDescriptionKey")
nonisolated(unsafe) public let kCFURLLabelNumberKey: CFString! = constant("kCFURLLabelNumberKey")
nonisolated(unsafe) public let kCFURLLabelColorKey: CFString! = constant("kCFURLLabelColorKey")
nonisolated(unsafe) public let kCFURLLocalizedLabelKey: CFString! = constant("kCFURLLocalizedLabelKey")
nonisolated(unsafe) public let kCFURLEffectiveIconKey: CFString! = constant("kCFURLEffectiveIconKey")
nonisolated(unsafe) public let kCFURLCustomIconKey: CFString! = constant("kCFURLCustomIconKey")
nonisolated(unsafe) public let kCFURLFileResourceIdentifierKey: CFString! = constant("kCFURLFileResourceIdentifierKey")
nonisolated(unsafe) public let kCFURLVolumeIdentifierKey: CFString! = constant("kCFURLVolumeIdentifierKey")
nonisolated(unsafe) public let kCFURLPreferredIOBlockSizeKey: CFString! = constant("kCFURLPreferredIOBlockSizeKey")
nonisolated(unsafe) public let kCFURLIsReadableKey: CFString! = constant("kCFURLIsReadableKey")
nonisolated(unsafe) public let kCFURLIsWritableKey: CFString! = constant("kCFURLIsWritableKey")
nonisolated(unsafe) public let kCFURLIsExecutableKey: CFString! = constant("kCFURLIsExecutableKey")
nonisolated(unsafe) public let kCFURLFileSecurityKey: CFString! = constant("kCFURLFileSecurityKey")
nonisolated(unsafe) public let kCFURLIsExcludedFromBackupKey: CFString! = constant("kCFURLIsExcludedFromBackupKey")
nonisolated(unsafe) public let kCFURLFileResourceTypeKey: CFString! = constant("kCFURLFileResourceTypeKey")
nonisolated(unsafe) public let kCFURLFileResourceTypeBlockSpecial: CFString! = constant("kCFURLFileResourceTypeBlockSpecial")
nonisolated(unsafe) public let kCFURLFileResourceTypeCharacterSpecial: CFString! = constant("kCFURLFileResourceTypeCharacterSpecial")
nonisolated(unsafe) public let kCFURLFileResourceTypeDirectory: CFString! = constant("kCFURLFileResourceTypeDirectory")
nonisolated(unsafe) public let kCFURLFileResourceTypeNamedPipe: CFString! = constant("kCFURLFileResourceTypeNamedPipe")
nonisolated(unsafe) public let kCFURLFileResourceTypeRegular: CFString! = constant("kCFURLFileResourceTypeRegular")
nonisolated(unsafe) public let kCFURLFileResourceTypeSocket: CFString! = constant("kCFURLFileResourceTypeSocket")
nonisolated(unsafe) public let kCFURLFileResourceTypeSymbolicLink: CFString! = constant("kCFURLFileResourceTypeSymbolicLink")
nonisolated(unsafe) public let kCFURLFileResourceTypeUnknown: CFString! = constant("kCFURLFileResourceTypeUnknown")
nonisolated(unsafe) public let kCFURLFileAllocatedSizeKey: CFString! = constant("kCFURLFileAllocatedSizeKey")
nonisolated(unsafe) public let kCFURLFileSizeKey: CFString! = constant("kCFURLFileSizeKey")
nonisolated(unsafe) public let kCFURLIsAliasFileKey: CFString! = constant("kCFURLIsAliasFileKey")
nonisolated(unsafe) public let kCFURLIsMountTriggerKey: CFString! = constant("kCFURLIsMountTriggerKey")
nonisolated(unsafe) public let kCFURLTotalFileAllocatedSizeKey: CFString! = constant("kCFURLTotalFileAllocatedSizeKey")
nonisolated(unsafe) public let kCFURLTotalFileSizeKey: CFString! = constant("kCFURLTotalFileSizeKey")
nonisolated(unsafe) public let kCFURLIsUbiquitousItemKey: CFString! = constant("kCFURLIsUbiquitousItemKey")
nonisolated(unsafe) public let kCFURLUbiquitousItemHasUnresolvedConflictsKey: CFString! = constant("kCFURLUbiquitousItemHasUnresolvedConflictsKey")
nonisolated(unsafe) public let kCFURLUbiquitousItemIsDownloadedKey: CFString! = constant("kCFURLUbiquitousItemIsDownloadedKey")
nonisolated(unsafe) public let kCFURLUbiquitousItemIsDownloadingKey: CFString! = constant("kCFURLUbiquitousItemIsDownloadingKey")
nonisolated(unsafe) public let kCFURLUbiquitousItemIsUploadedKey: CFString! = constant("kCFURLUbiquitousItemIsUploadedKey")
nonisolated(unsafe) public let kCFURLUbiquitousItemIsUploadingKey: CFString! = constant("kCFURLUbiquitousItemIsUploadingKey")
nonisolated(unsafe) public let kCFURLUbiquitousItemPercentDownloadedKey: CFString! = constant("kCFURLUbiquitousItemPercentDownloadedKey")
nonisolated(unsafe) public let kCFURLUbiquitousItemPercentUploadedKey: CFString! = constant("kCFURLUbiquitousItemPercentUploadedKey")
nonisolated(unsafe) public let kCFURLVolumeNameKey: CFString! = constant("kCFURLVolumeNameKey")
nonisolated(unsafe) public let kCFURLVolumeLocalizedNameKey: CFString! = constant("kCFURLVolumeLocalizedNameKey")
nonisolated(unsafe) public let kCFURLVolumeLocalizedFormatDescriptionKey: CFString! = constant("kCFURLVolumeLocalizedFormatDescriptionKey")
nonisolated(unsafe) public let kCFURLVolumeTotalCapacityKey: CFString! = constant("kCFURLVolumeTotalCapacityKey")
nonisolated(unsafe) public let kCFURLVolumeAvailableCapacityKey: CFString! = constant("kCFURLVolumeAvailableCapacityKey")
nonisolated(unsafe) public let kCFURLVolumeResourceCountKey: CFString! = constant("kCFURLVolumeResourceCountKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsPersistentIDsKey: CFString! = constant("kCFURLVolumeSupportsPersistentIDsKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsSymbolicLinksKey: CFString! = constant("kCFURLVolumeSupportsSymbolicLinksKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsHardLinksKey: CFString! = constant("kCFURLVolumeSupportsHardLinksKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsJournalingKey: CFString! = constant("kCFURLVolumeSupportsJournalingKey")
nonisolated(unsafe) public let kCFURLVolumeIsJournalingKey: CFString! = constant("kCFURLVolumeIsJournalingKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsSparseFilesKey: CFString! = constant("kCFURLVolumeSupportsSparseFilesKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsZeroRunsKey: CFString! = constant("kCFURLVolumeSupportsZeroRunsKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsCaseSensitiveNamesKey: CFString! = constant("kCFURLVolumeSupportsCaseSensitiveNamesKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsCasePreservedNamesKey: CFString! = constant("kCFURLVolumeSupportsCasePreservedNamesKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsRootDirectoryDatesKey: CFString! = constant("kCFURLVolumeSupportsRootDirectoryDatesKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsVolumeSizesKey: CFString! = constant("kCFURLVolumeSupportsVolumeSizesKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsRenamingKey: CFString! = constant("kCFURLVolumeSupportsRenamingKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsAdvisoryFileLockingKey: CFString! = constant("kCFURLVolumeSupportsAdvisoryFileLockingKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsExtendedSecurityKey: CFString! = constant("kCFURLVolumeSupportsExtendedSecurityKey")
nonisolated(unsafe) public let kCFURLVolumeIsBrowsableKey: CFString! = constant("kCFURLVolumeIsBrowsableKey")
nonisolated(unsafe) public let kCFURLVolumeMaximumFileSizeKey: CFString! = constant("kCFURLVolumeMaximumFileSizeKey")
nonisolated(unsafe) public let kCFURLVolumeIsEjectableKey: CFString! = constant("kCFURLVolumeIsEjectableKey")
nonisolated(unsafe) public let kCFURLVolumeIsRemovableKey: CFString! = constant("kCFURLVolumeIsRemovableKey")
nonisolated(unsafe) public let kCFURLVolumeIsInternalKey: CFString! = constant("kCFURLVolumeIsInternalKey")
nonisolated(unsafe) public let kCFURLVolumeIsAutomountedKey: CFString! = constant("kCFURLVolumeIsAutomountedKey")
nonisolated(unsafe) public let kCFURLVolumeIsLocalKey: CFString! = constant("kCFURLVolumeIsLocalKey")
nonisolated(unsafe) public let kCFURLVolumeIsReadOnlyKey: CFString! = constant("kCFURLVolumeIsReadOnlyKey")
nonisolated(unsafe) public let kCFURLVolumeCreationDateKey: CFString! = constant("kCFURLVolumeCreationDateKey")
nonisolated(unsafe) public let kCFURLVolumeURLForRemountingKey: CFString! = constant("kCFURLVolumeURLForRemountingKey")
nonisolated(unsafe) public let kCFURLVolumeUUIDStringKey: CFString! = constant("kCFURLVolumeUUIDStringKey")
nonisolated(unsafe) public let kCFURLKeysOfUnsetValuesKey: CFString! = constant("kCFURLKeysOfUnsetValuesKey")
nonisolated(unsafe) public let kCFUserNotificationIconURLKey: CFString! = "kCFUserNotificationIconURLKey"
nonisolated(unsafe) public let kCFUserNotificationSoundURLKey: CFString! = "kCFUserNotificationSoundURLKey"
nonisolated(unsafe) public let kCFUserNotificationLocalizationURLKey: CFString! = "kCFUserNotificationLocalizationURLKey"
nonisolated(unsafe) public let kCFUserNotificationAlertHeaderKey: CFString! = "kCFUserNotificationAlertHeaderKey"
nonisolated(unsafe) public let kCFUserNotificationAlertMessageKey: CFString! = "kCFUserNotificationAlertMessageKey"
nonisolated(unsafe) public let kCFUserNotificationDefaultButtonTitleKey: CFString! = "kCFUserNotificationDefaultButtonTitleKey"
nonisolated(unsafe) public let kCFUserNotificationAlternateButtonTitleKey: CFString! = "kCFUserNotificationAlternateButtonTitleKey"
nonisolated(unsafe) public let kCFUserNotificationOtherButtonTitleKey: CFString! = "kCFUserNotificationOtherButtonTitleKey"
nonisolated(unsafe) public let kCFUserNotificationProgressIndicatorValueKey: CFString! = "kCFUserNotificationProgressIndicatorValueKey"
nonisolated(unsafe) public let kCFUserNotificationPopUpTitlesKey: CFString! = "kCFUserNotificationPopUpTitlesKey"
nonisolated(unsafe) public let kCFUserNotificationTextFieldTitlesKey: CFString! = "kCFUserNotificationTextFieldTitlesKey"
nonisolated(unsafe) public let kCFUserNotificationCheckBoxTitlesKey: CFString! = "kCFUserNotificationCheckBoxTitlesKey"
nonisolated(unsafe) public let kCFUserNotificationTextFieldValuesKey: CFString! = "kCFUserNotificationTextFieldValuesKey"
nonisolated(unsafe) public let kCFUserNotificationPopUpSelectionKey: CFString! = "kCFUserNotificationPopUpSelectionKey"
nonisolated(unsafe) public let kCFXMLTreeErrorDescription: CFString! = "kCFXMLTreeErrorDescription"
nonisolated(unsafe) public let kCFXMLTreeErrorLineNumber: CFString! = "kCFXMLTreeErrorLineNumber"
nonisolated(unsafe) public let kCFXMLTreeErrorLocation: CFString! = "kCFXMLTreeErrorLocation"
nonisolated(unsafe) public let kCFXMLTreeErrorStatusCode: CFString! = "kCFXMLTreeErrorStatusCode"
nonisolated(unsafe) public let kCFStreamSocketSecurityLevelNone: CFString = "kCFStreamSocketSecurityLevelNone"
nonisolated(unsafe) public let kCFStreamSocketSecurityLevelSSLv2: CFString = "kCFStreamSocketSecurityLevelSSLv2"
nonisolated(unsafe) public let kCFStreamSocketSecurityLevelSSLv3: CFString = "kCFStreamSocketSecurityLevelSSLv3"
nonisolated(unsafe) public let kCFStreamSocketSecurityLevelTLSv1: CFString = "kCFStreamSocketSecurityLevelTLSv1"
nonisolated(unsafe) public let kCFStreamSocketSecurityLevelNegotiatedSSL: CFString = "kCFStreamSocketSecurityLevelNegotiatedSSL"
nonisolated(unsafe) public let kCFStreamPropertyShouldCloseNativeSocket: CFString = "kCFStreamPropertyShouldCloseNativeSocket"
nonisolated(unsafe) public let kCFStreamPropertySocketSecurityLevel: CFString = "kCFStreamPropertySocketSecurityLevel"
nonisolated(unsafe) public let kCFStreamPropertySSLPeerCertificates: CFString = "kCFStreamPropertySSLPeerCertificates"
nonisolated(unsafe) public let kCFStreamPropertySSLPeerTrust: CFString = "kCFStreamPropertySSLPeerTrust"
nonisolated(unsafe) public let kCFStreamPropertySSLSettings: CFString = "kCFStreamPropertySSLSettings"
nonisolated(unsafe) public let kCFStreamPropertySSLContext: CFString = "kCFStreamPropertySSLContext"
nonisolated(unsafe) public let kCFStreamPropertySOCKSProxy: CFString = "kCFStreamPropertySOCKSProxy"
nonisolated(unsafe) public let kCFStreamPropertyProxyLocalBypass: CFString = "kCFStreamPropertyProxyLocalBypass"
nonisolated(unsafe) public let kCFStreamPropertySocketRemoteHost: CFString = "kCFStreamPropertySocketRemoteHost"
nonisolated(unsafe) public let kCFStreamPropertySocketRemoteNetService: CFString = "kCFStreamPropertySocketRemoteNetService"
nonisolated(unsafe) public let kCFStreamNetworkServiceType: CFString = "kCFStreamNetworkServiceType"
nonisolated(unsafe) public let kCFStreamPropertyConnectionIsCellular: CFString = "kCFStreamPropertyConnectionIsCellular"
nonisolated(unsafe) public let kCFStreamPropertyNoCellular: CFString = "kCFStreamPropertyNoCellular"
nonisolated(unsafe) public let kCFStreamSSLLevel: CFString = "kCFStreamSSLLevel"
nonisolated(unsafe) public let kCFStreamSSLAllowsExpiredCertificates: CFString = "kCFStreamSSLAllowsExpiredCertificates"
nonisolated(unsafe) public let kCFStreamSSLAllowsExpiredRoots: CFString = "kCFStreamSSLAllowsExpiredRoots"
nonisolated(unsafe) public let kCFStreamSSLAllowsAnyRoot: CFString = "kCFStreamSSLAllowsAnyRoot"
nonisolated(unsafe) public let kCFStreamSSLValidatesCertificateChain: CFString = "kCFStreamSSLValidatesCertificateChain"
nonisolated(unsafe) public let kCFStreamSSLPeerName: CFString = "kCFStreamSSLPeerName"
nonisolated(unsafe) public let kCFStreamSSLCertificates: CFString = "kCFStreamSSLCertificates"
nonisolated(unsafe) public let kCFStreamSSLIsServer: CFString = "kCFStreamSSLIsServer"
nonisolated(unsafe) public let kCFStreamPropertySOCKSProxyHost: CFString = "kCFStreamPropertySOCKSProxyHost"
nonisolated(unsafe) public let kCFStreamPropertySOCKSProxyPort: CFString = "kCFStreamPropertySOCKSProxyPort"
nonisolated(unsafe) public let kCFStreamPropertySOCKSVersion: CFString = "kCFStreamPropertySOCKSVersion"
nonisolated(unsafe) public let kCFStreamSocketSOCKSVersion4: CFString = "kCFStreamSocketSOCKSVersion4"
nonisolated(unsafe) public let kCFStreamSocketSOCKSVersion5: CFString = "kCFStreamSocketSOCKSVersion5"
nonisolated(unsafe) public let kCFStreamPropertySOCKSUser: CFString = "kCFStreamPropertySOCKSUser"
nonisolated(unsafe) public let kCFStreamPropertySOCKSPassword: CFString = "kCFStreamPropertySOCKSPassword"
nonisolated(unsafe) public let kCFStreamNetworkServiceTypeVoIP: CFString = "kCFStreamNetworkServiceTypeVoIP"
nonisolated(unsafe) public let kCFStreamNetworkServiceTypeVideo: CFString = "kCFStreamNetworkServiceTypeVideo"
nonisolated(unsafe) public let kCFStreamNetworkServiceTypeBackground: CFString = "kCFStreamNetworkServiceTypeBackground"
nonisolated(unsafe) public let kCFStreamNetworkServiceTypeVoice: CFString = "kCFStreamNetworkServiceTypeVoice"
nonisolated(unsafe) public let kCFURLAddedToDirectoryDateKey: CFString! = constant("kCFURLAddedToDirectoryDateKey")
nonisolated(unsafe) public let kCFURLApplicationIsScriptableKey: CFString! = constant("kCFURLApplicationIsScriptableKey")
nonisolated(unsafe) public let kCFURLCanonicalPathKey: CFString! = constant("kCFURLCanonicalPathKey")
nonisolated(unsafe) public let kCFURLDocumentIdentifierKey: CFString! = constant("kCFURLDocumentIdentifierKey")
nonisolated(unsafe) public let kCFURLFileProtectionComplete: CFString! = constant("kCFURLFileProtectionComplete")
nonisolated(unsafe) public let kCFURLFileProtectionCompleteUnlessOpen: CFString! = constant("kCFURLFileProtectionCompleteUnlessOpen")
nonisolated(unsafe) public let kCFURLFileProtectionCompleteUntilFirstUserAuthentication: CFString! = constant("kCFURLFileProtectionCompleteUntilFirstUserAuthentication")
nonisolated(unsafe) public let kCFURLFileProtectionKey: CFString! = constant("kCFURLFileProtectionKey")
nonisolated(unsafe) public let kCFURLFileProtectionNone: CFString! = constant("kCFURLFileProtectionNone")
nonisolated(unsafe) public let kCFURLGenerationIdentifierKey: CFString! = constant("kCFURLGenerationIdentifierKey")
nonisolated(unsafe) public let kCFURLIsApplicationKey: CFString! = constant("kCFURLIsApplicationKey")
nonisolated(unsafe) public let kCFURLQuarantinePropertiesKey: CFString! = constant("kCFURLQuarantinePropertiesKey")
nonisolated(unsafe) public let kCFURLTagNamesKey: CFString! = constant("kCFURLTagNamesKey")
nonisolated(unsafe) public let kCFURLUbiquitousItemDownloadingErrorKey: CFString! = constant("kCFURLUbiquitousItemDownloadingErrorKey")
nonisolated(unsafe) public let kCFURLUbiquitousItemDownloadingStatusCurrent: CFString! = constant("kCFURLUbiquitousItemDownloadingStatusCurrent")
nonisolated(unsafe) public let kCFURLUbiquitousItemDownloadingStatusDownloaded: CFString! = constant("kCFURLUbiquitousItemDownloadingStatusDownloaded")
nonisolated(unsafe) public let kCFURLUbiquitousItemDownloadingStatusKey: CFString! = constant("kCFURLUbiquitousItemDownloadingStatusKey")
nonisolated(unsafe) public let kCFURLUbiquitousItemDownloadingStatusNotDownloaded: CFString! = constant("kCFURLUbiquitousItemDownloadingStatusNotDownloaded")
nonisolated(unsafe) public let kCFURLUbiquitousItemUploadingErrorKey: CFString! = constant("kCFURLUbiquitousItemUploadingErrorKey")
nonisolated(unsafe) public let kCFURLVolumeIsEncryptedKey: CFString! = constant("kCFURLVolumeIsEncryptedKey")
nonisolated(unsafe) public let kCFURLVolumeIsRootFileSystemKey: CFString! = constant("kCFURLVolumeIsRootFileSystemKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsCompressionKey: CFString! = constant("kCFURLVolumeSupportsCompressionKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsExclusiveRenamingKey: CFString! = constant("kCFURLVolumeSupportsExclusiveRenamingKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsFileCloningKey: CFString! = constant("kCFURLVolumeSupportsFileCloningKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsSwapRenamingKey: CFString! = constant("kCFURLVolumeSupportsSwapRenamingKey")
nonisolated(unsafe) public let kCFErrorLocalizedFailureKey: CFString! = constant("kCFErrorLocalizedFailureKey")
nonisolated(unsafe) public let kCFURLDirectoryEntryCountKey: CFString! = "kCFURLDirectoryEntryCountKey"
nonisolated(unsafe) public let kCFURLFileContentIdentifierKey: CFString! = "kCFURLFileContentIdentifierKey"
nonisolated(unsafe) public let kCFURLFileIdentifierKey: CFString! = "kCFURLFileIdentifierKey"
nonisolated(unsafe) public let kCFURLFileProtectionCompleteWhenUserInactive: CFString! = "kCFURLFileProtectionCompleteWhenUserInactive"
nonisolated(unsafe) public let kCFURLIsPurgeableKey: CFString! = "kCFURLIsPurgeableKey"
nonisolated(unsafe) public let kCFURLIsSparseKey: CFString! = "kCFURLIsSparseKey"
nonisolated(unsafe) public let kCFURLMayHaveExtendedAttributesKey: CFString! = "kCFURLMayHaveExtendedAttributesKey"
nonisolated(unsafe) public let kCFURLMayShareFileContentKey: CFString! = "kCFURLMayShareFileContentKey"
nonisolated(unsafe) public let kCFURLUbiquitousItemIsExcludedFromSyncKey: CFString! = constant("kCFURLUbiquitousItemIsExcludedFromSyncKey")
nonisolated(unsafe) public let kCFURLVolumeAvailableCapacityForImportantUsageKey: CFString! = constant("kCFURLVolumeAvailableCapacityForImportantUsageKey")
nonisolated(unsafe) public let kCFURLVolumeAvailableCapacityForOpportunisticUsageKey: CFString! = constant("kCFURLVolumeAvailableCapacityForOpportunisticUsageKey")
nonisolated(unsafe) public let kCFURLVolumeMountFromLocationKey: CFString! = "kCFURLVolumeMountFromLocationKey"
nonisolated(unsafe) public let kCFURLVolumeSubtypeKey: CFString! = "kCFURLVolumeSubtypeKey"
nonisolated(unsafe) public let kCFURLVolumeSupportsAccessPermissionsKey: CFString! = constant("kCFURLVolumeSupportsAccessPermissionsKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsFileProtectionKey: CFString! = constant("kCFURLVolumeSupportsFileProtectionKey")
nonisolated(unsafe) public let kCFURLVolumeSupportsImmutableFilesKey: CFString! = constant("kCFURLVolumeSupportsImmutableFilesKey")
nonisolated(unsafe) public let kCFURLVolumeTypeNameKey: CFString! = "kCFURLVolumeTypeNameKey"
nonisolated(unsafe) public let kCFUserNotificationAlertTopMostKey: CFString! = "kCFUserNotificationAlertTopMostKey"
nonisolated(unsafe) public let kCFUserNotificationKeyboardTypesKey: CFString! = "kCFUserNotificationKeyboardTypesKey"
nonisolated(unsafe) public let kCFURLUbiquitousItemIsSyncPausedKey: CFString! = "kCFURLUbiquitousItemIsSyncPausedKey"
nonisolated(unsafe) public let kCFURLUbiquitousItemSupportedSyncControlsKey: CFString! = "kCFURLUbiquitousItemSupportedSyncControlsKey"

// MARK: Keys

extension CFDateFormatterKey {
  public static var amSymbol: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterAMSymbol")) }
  public static var ambiguousYearStrategy: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterAmbiguousYearStrategyKey")) }
  public static var calendar: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterCalendar")) }
  public static var calendarIdentifier: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterCalendarIdentifier")) }
  public static var calendarName: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterCalendarName")) }
  public static var defaultDate: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterDefaultDate")) }
  public static var defaultFormat: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterDefaultFormat")) }
  public static var doesRelativeDateFormatting: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterDoesRelativeDateFormattingKey")) }
  public static var eraSymbols: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterEraSymbols")) }
  public static var formattingContext: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterFormattingContextKey")) }
  public static var gregorianStartDate: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterGregorianStartDate")) }
  public static var isLenient: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterIsLenient")) }
  public static var longEraSymbols: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterLongEraSymbols")) }
  public static var monthSymbols: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterMonthSymbols")) }
  public static var pmSymbol: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterPMSymbol")) }
  public static var patternCharacter: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterPatternCharacterKey")) }
  public static var patternLiteral: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterPatternLiteralKey")) }
  public static var patternRange: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterPatternRangeKey")) }
  public static var patternString: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterPatternStringKey")) }
  public static var quarterSymbols: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterQuarterSymbols")) }
  public static var shortMonthSymbols: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterShortMonthSymbols")) }
  public static var shortQuarterSymbols: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterShortQuarterSymbols")) }
  public static var shortStandaloneMonthSymbols: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterShortStandaloneMonthSymbols")) }
  public static var shortStandaloneQuarterSymbols: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterShortStandaloneQuarterSymbols")) }
  public static var shortStandaloneWeekdaySymbols: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterShortStandaloneWeekdaySymbols")) }
  public static var shortWeekdaySymbols: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterShortWeekdaySymbols")) }
  public static var standaloneMonthSymbols: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterStandaloneMonthSymbols")) }
  public static var standaloneQuarterSymbols: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterStandaloneQuarterSymbols")) }
  public static var standaloneWeekdaySymbols: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterStandaloneWeekdaySymbols")) }
  public static var timeZone: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterTimeZone")) }
  public static var twoDigitStartDate: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterTwoDigitStartDate")) }
  public static var usesCharacterDirection: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterUsesCharacterDirection")) }
  public static var veryShortMonthSymbols: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterVeryShortMonthSymbols")) }
  public static var veryShortStandaloneMonthSymbols: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterVeryShortStandaloneMonthSymbols")) }
  public static var veryShortStandaloneWeekdaySymbols: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterVeryShortStandaloneWeekdaySymbols")) }
  public static var veryShortWeekdaySymbols: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterVeryShortWeekdaySymbols")) }
  public static var weekdaySymbols: CFDateFormatterKey { CFDateFormatterKey(rawValue: constant("kCFDateFormatterWeekdaySymbols")) }
}
extension CFNumberFormatterKey {
  public static var alwaysShowDecimalSeparator: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterAlwaysShowDecimalSeparator")) }
  public static var currencyCode: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterCurrencyCode")) }
  public static var currencyDecimalSeparator: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterCurrencyDecimalSeparator")) }
  public static var currencyGroupingSeparator: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterCurrencyGroupingSeparator")) }
  public static var currencySymbol: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterCurrencySymbol")) }
  public static var decimalSeparator: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterDecimalSeparator")) }
  public static var defaultFormat: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterDefaultFormat")) }
  public static var exponentSymbol: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterExponentSymbol")) }
  public static var formatWidth: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterFormatWidth")) }
  public static var formattingContext: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterFormattingContextKey")) }
  public static var groupingSeparator: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterGroupingSeparator")) }
  public static var groupingSize: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterGroupingSize")) }
  public static var infinitySymbol: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterInfinitySymbol")) }
  public static var internationalCurrencySymbol: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterInternationalCurrencySymbol")) }
  public static var isLenient: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterIsLenient")) }
  public static var maxFractionDigits: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterMaxFractionDigits")) }
  public static var maxIntegerDigits: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterMaxIntegerDigits")) }
  public static var maxSignificantDigits: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterMaxSignificantDigits")) }
  public static var minFractionDigits: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterMinFractionDigits")) }
  public static var minIntegerDigits: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterMinIntegerDigits")) }
  public static var minSignificantDigits: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterMinSignificantDigits")) }
  public static var minusSign: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterMinusSign")) }
  public static var multiplier: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterMultiplier")) }
  public static var naNSymbol: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterNaNSymbol")) }
  public static var negativePrefix: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterNegativePrefix")) }
  public static var negativeSuffix: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterNegativeSuffix")) }
  public static var paddingCharacter: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterPaddingCharacter")) }
  public static var paddingPosition: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterPaddingPosition")) }
  public static var perMillSymbol: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterPerMillSymbol")) }
  public static var percentSymbol: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterPercentSymbol")) }
  public static var plusSign: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterPlusSign")) }
  public static var positivePrefix: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterPositivePrefix")) }
  public static var positiveSuffix: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterPositiveSuffix")) }
  public static var roundingIncrement: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterRoundingIncrement")) }
  public static var roundingMode: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterRoundingMode")) }
  public static var secondaryGroupingSize: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterSecondaryGroupingSize")) }
  public static var useGroupingSeparator: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterUseGroupingSeparator")) }
  public static var useSignificantDigits: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterUseSignificantDigits")) }
  public static var usesCharacterDirection: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterUsesCharacterDirection")) }
  public static var zeroSymbol: CFNumberFormatterKey { CFNumberFormatterKey(rawValue: constant("kCFNumberFormatterZeroSymbol")) }
}
extension CFStreamPropertyKey {
  public static var appendToFile: CFStreamPropertyKey { CFStreamPropertyKey(rawValue: constant("kCFStreamPropertyAppendToFile")) }
  public static var dataWritten: CFStreamPropertyKey { CFStreamPropertyKey(rawValue: constant("kCFStreamPropertyDataWritten")) }
  public static var fileCurrentOffset: CFStreamPropertyKey { CFStreamPropertyKey(rawValue: constant("kCFStreamPropertyFileCurrentOffset")) }
  public static var socketNativeHandle: CFStreamPropertyKey { CFStreamPropertyKey(rawValue: constant("kCFStreamPropertySocketNativeHandle")) }
  public static var socketRemoteHostName: CFStreamPropertyKey { CFStreamPropertyKey(rawValue: constant("kCFStreamPropertySocketRemoteHostName")) }
  public static var socketRemotePortNumber: CFStreamPropertyKey { CFStreamPropertyKey(rawValue: constant("kCFStreamPropertySocketRemotePortNumber")) }
  public static var socketSSLContext: CFStreamPropertyKey { CFStreamPropertyKey(rawValue: constant("kCFStreamPropertySocketSSLContext")) }
}
extension CFLocaleKey {
  public static var alternateQuotationBeginDelimiterKey: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleAlternateQuotationBeginDelimiterKey")) }
  public static var alternateQuotationEndDelimiterKey: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleAlternateQuotationEndDelimiterKey")) }
  public static var calendar: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleCalendar")) }
  public static var calendarIdentifier: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleCalendarIdentifier")) }
  public static var collationIdentifier: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleCollationIdentifier")) }
  public static var collatorIdentifier: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleCollatorIdentifier")) }
  public static var countryCode: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleCountryCode")) }
  public static var currencyCode: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleCurrencyCode")) }
  public static var currencySymbol: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleCurrencySymbol")) }
  public static var decimalSeparator: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleDecimalSeparator")) }
  public static var exemplarCharacterSet: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleExemplarCharacterSet")) }
  public static var groupingSeparator: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleGroupingSeparator")) }
  public static var identifier: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleIdentifier")) }
  public static var languageCode: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleLanguageCode")) }
  public static var measurementSystem: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleMeasurementSystem")) }
  public static var quotationBeginDelimiterKey: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleQuotationBeginDelimiterKey")) }
  public static var quotationEndDelimiterKey: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleQuotationEndDelimiterKey")) }
  public static var scriptCode: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleScriptCode")) }
  public static var temperatureUnit: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleTemperatureUnit")) }
  public static var usesMetricSystem: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleUsesMetricSystem")) }
  public static var variantCode: CFLocaleKey { CFLocaleKey(rawValue: constant("kCFLocaleVariantCode")) }
}
extension CFCalendarIdentifier {
  public static var buddhistCalendar: CFCalendarIdentifier { CFCalendarIdentifier(rawValue: constant("kCFCalendarIdentifierBuddhist")) }
  public static var chineseCalendar: CFCalendarIdentifier { CFCalendarIdentifier(rawValue: constant("kCFCalendarIdentifierChinese")) }
  public static var copticCalendar: CFCalendarIdentifier { CFCalendarIdentifier(rawValue: constant("kCFCalendarIdentifierCoptic")) }
  public static var ethiopicAmeteAlemCalendar: CFCalendarIdentifier { CFCalendarIdentifier(rawValue: constant("kCFCalendarIdentifierEthiopicAmeteAlem")) }
  public static var ethiopicAmeteMihretCalendar: CFCalendarIdentifier { CFCalendarIdentifier(rawValue: constant("kCFCalendarIdentifierEthiopicAmeteMihret")) }
  public static var gregorianCalendar: CFCalendarIdentifier { CFCalendarIdentifier(rawValue: constant("kCFCalendarIdentifierGregorian")) }
  public static var hebrewCalendar: CFCalendarIdentifier { CFCalendarIdentifier(rawValue: constant("kCFCalendarIdentifierHebrew")) }
  public static var cfiso8601Calendar: CFCalendarIdentifier { CFCalendarIdentifier(rawValue: constant("kCFCalendarIdentifierISO8601")) }
  public static var indianCalendar: CFCalendarIdentifier { CFCalendarIdentifier(rawValue: constant("kCFCalendarIdentifierIndian")) }
  public static var islamicCalendar: CFCalendarIdentifier { CFCalendarIdentifier(rawValue: constant("kCFCalendarIdentifierIslamic")) }
  public static var islamicCivilCalendar: CFCalendarIdentifier { CFCalendarIdentifier(rawValue: constant("kCFCalendarIdentifierIslamicCivil")) }
  public static var islamicTabularCalendar: CFCalendarIdentifier { CFCalendarIdentifier(rawValue: constant("kCFCalendarIdentifierIslamicTabular")) }
  public static var islamicUmmAlQuraCalendar: CFCalendarIdentifier { CFCalendarIdentifier(rawValue: constant("kCFCalendarIdentifierIslamicUmmAlQura")) }
  public static var japaneseCalendar: CFCalendarIdentifier { CFCalendarIdentifier(rawValue: constant("kCFCalendarIdentifierJapanese")) }
  public static var persianCalendar: CFCalendarIdentifier { CFCalendarIdentifier(rawValue: constant("kCFCalendarIdentifierPersian")) }
  public static var republicOfChinaCalendar: CFCalendarIdentifier { CFCalendarIdentifier(rawValue: constant("kCFCalendarIdentifierRepublicOfChina")) }
}
