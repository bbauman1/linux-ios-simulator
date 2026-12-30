import Foundation

public typealias __CFByteOrder = CFByteOrder
public struct CFByteOrder: RawRepresentable, Equatable, Sendable { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public init(_ rawValue: UInt32) { self.rawValue = rawValue } }
public let CFByteOrderUnknown = CFByteOrder(0), CFByteOrderLittleEndian = CFByteOrder(1), CFByteOrderBigEndian = CFByteOrder(2)
public func CFByteOrderGetCurrent() -> CFIndex { CFIndex(1.littleEndian == 1 ? CFByteOrderLittleEndian.rawValue : CFByteOrderBigEndian.rawValue) }
public struct CFSwappedFloat32: Sendable { public var v: UInt32; public init() { v = 0 }; public init(v: UInt32) { self.v = v } }
public struct CFSwappedFloat64: Sendable { public var v: UInt64; public init() { v = 0 }; public init(v: UInt64) { self.v = v } }
public func CFConvertFloat32HostToSwapped(_ value: Float32) -> CFSwappedFloat32 { .init(v: value.bitPattern.bigEndian) }
public func CFConvertFloat32SwappedToHost(_ value: CFSwappedFloat32) -> Float32 { .init(bitPattern: .init(bigEndian: value.v)) }
public func CFConvertFloat64HostToSwapped(_ value: Float64) -> CFSwappedFloat64 { .init(v: value.bitPattern.bigEndian) }
public func CFConvertFloat64SwappedToHost(_ value: CFSwappedFloat64) -> Float64 { .init(bitPattern: .init(bigEndian: value.v)) }
public func CFConvertFloatHostToSwapped(_ value: Float) -> CFSwappedFloat32 { CFConvertFloat32HostToSwapped(value) }
public func CFConvertFloatSwappedToHost(_ value: CFSwappedFloat32) -> Float { CFConvertFloat32SwappedToHost(value) }
public func CFConvertDoubleHostToSwapped(_ value: Double) -> CFSwappedFloat64 { CFConvertFloat64HostToSwapped(value) }
public func CFConvertDoubleSwappedToHost(_ value: CFSwappedFloat64) -> Double { CFConvertFloat64SwappedToHost(value) }
public func CFSwapInt16(_ value: UInt16) -> UInt16 { value.byteSwapped }
public func CFSwapInt16BigToHost(_ value: UInt16) -> UInt16 { .init(bigEndian: value) }
public func CFSwapInt16HostToBig(_ value: UInt16) -> UInt16 { value.bigEndian }
public func CFSwapInt16LittleToHost(_ value: UInt16) -> UInt16 { .init(littleEndian: value) }
public func CFSwapInt16HostToLittle(_ value: UInt16) -> UInt16 { value.littleEndian }
public func CFSwapInt32(_ value: UInt32) -> UInt32 { value.byteSwapped }
public func CFSwapInt32BigToHost(_ value: UInt32) -> UInt32 { .init(bigEndian: value) }
public func CFSwapInt32HostToBig(_ value: UInt32) -> UInt32 { value.bigEndian }
public func CFSwapInt32LittleToHost(_ value: UInt32) -> UInt32 { .init(littleEndian: value) }
public func CFSwapInt32HostToLittle(_ value: UInt32) -> UInt32 { value.littleEndian }
public func CFSwapInt64(_ value: UInt64) -> UInt64 { value.byteSwapped }
public func CFSwapInt64BigToHost(_ value: UInt64) -> UInt64 { .init(bigEndian: value) }
public func CFSwapInt64HostToBig(_ value: UInt64) -> UInt64 { value.bigEndian }
public func CFSwapInt64LittleToHost(_ value: UInt64) -> UInt64 { .init(littleEndian: value) }
public func CFSwapInt64HostToLittle(_ value: UInt64) -> UInt64 { value.littleEndian }
