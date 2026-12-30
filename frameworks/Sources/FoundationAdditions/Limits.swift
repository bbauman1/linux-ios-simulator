import Foundation

// The largest and smallest numbers of C, which Swift can't read from Linux's headers.
public let UINT8_MAX = UInt8.max, UINT16_MAX = UInt16.max, UINT32_MAX = UInt32.max, UINT64_MAX = UInt64.max
public let INT8_MAX = Int8.max, INT16_MAX = Int16.max, INT32_MAX = Int32.max, INT64_MAX = Int64.max
public let INT8_MIN = Int8.min, INT16_MIN = Int16.min, INT32_MIN = Int32.min, INT64_MIN = Int64.min

/// `NSMutableString()`. Linux hides the initializer without arguments, and an extension can't override it.
extension NSMutableString { public convenience init(_empty: Void = ()) { self.init(capacity: 0) } }
