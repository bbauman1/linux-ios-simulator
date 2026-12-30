import Foundation

// Turning bytes round, by the names of NSByteOrder.h

#if !SIM_OBJC_RUNTIME
public let NS_UnknownByteOrder = 0, NS_LittleEndian = 1, NS_BigEndian = 2
public func NSHostByteOrder() -> Int { NS_LittleEndian }
public func NSSwapShort(_ x: UInt16) -> UInt16 { x.byteSwapped }
public func NSSwapBigShortToHost(_ x: UInt16) -> UInt16 { UInt16(bigEndian: x) }
public func NSSwapLittleShortToHost(_ x: UInt16) -> UInt16 { UInt16(littleEndian: x) }
public func NSSwapHostShortToBig(_ x: UInt16) -> UInt16 { x.bigEndian }
public func NSSwapHostShortToLittle(_ x: UInt16) -> UInt16 { x.littleEndian }
public func NSSwapInt(_ x: UInt32) -> UInt32 { x.byteSwapped }
public func NSSwapBigIntToHost(_ x: UInt32) -> UInt32 { UInt32(bigEndian: x) }
public func NSSwapLittleIntToHost(_ x: UInt32) -> UInt32 { UInt32(littleEndian: x) }
public func NSSwapHostIntToBig(_ x: UInt32) -> UInt32 { x.bigEndian }
public func NSSwapHostIntToLittle(_ x: UInt32) -> UInt32 { x.littleEndian }
public func NSSwapLong(_ x: UInt) -> UInt { x.byteSwapped }
public func NSSwapBigLongToHost(_ x: UInt) -> UInt { UInt(bigEndian: x) }
public func NSSwapLittleLongToHost(_ x: UInt) -> UInt { UInt(littleEndian: x) }
public func NSSwapHostLongToBig(_ x: UInt) -> UInt { x.bigEndian }
public func NSSwapHostLongToLittle(_ x: UInt) -> UInt { x.littleEndian }
public func NSSwapLongLong(_ x: UInt64) -> UInt64 { x.byteSwapped }
public func NSSwapBigLongLongToHost(_ x: UInt64) -> UInt64 { UInt64(bigEndian: x) }
public func NSSwapLittleLongLongToHost(_ x: UInt64) -> UInt64 { UInt64(littleEndian: x) }
public func NSSwapHostLongLongToBig(_ x: UInt64) -> UInt64 { x.bigEndian }
public func NSSwapHostLongLongToLittle(_ x: UInt64) -> UInt64 { x.littleEndian }
#endif
