import Foundation

// C's numbers that Swift can't read from Linux's headers. It knows the others.
public let UINT64_MAX = UInt64.max, INT64_MAX = Int64.max, INT64_MIN = Int64.min, INT32_MIN = Int32.min, INT16_MIN = Int16.min

/// From Apple's math.h, where it is the largest Float.
public var HUGE: Float { .greatestFiniteMagnitude }

#if !SIM_OBJC_RUNTIME
/// `NSMutableString()`. Linux hides the initializer without arguments, and an extension can't override it.
extension NSMutableString {
  public convenience init(_empty: Void = ()) { self.init(capacity: 0) }
  /// Apple's takes an NSString too.
  @_disfavoredOverload public convenience init(string: NSString) { self.init(string: string._simString) }
  public func appendFormat(_ format: String, _ arguments: CVarArg...) { append(String(format: format, arguments: arguments)) }
}
#endif
