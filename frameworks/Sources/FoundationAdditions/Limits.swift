import Foundation

// C's numbers that Swift can't read from Linux's headers. It knows the others.
public let UINT64_MAX = UInt64.max, INT64_MAX = Int64.max, INT64_MIN = Int64.min, INT32_MIN = Int32.min, INT16_MIN = Int16.min

/// Darwin's sine, cosine and tangent of a part of π, exact at the quarters
public func __sinpi(_ x: Double) -> Double {
  let x = x.truncatingRemainder(dividingBy: 2), half = x * 2
  return half == half.rounded() ? [0, 1, 0, -1][(Int(half) + 4) % 4] : sin(x * .pi)
}
public func __cospi(_ x: Double) -> Double {
  let x = x.truncatingRemainder(dividingBy: 2), half = x * 2
  return half == half.rounded() ? [1, 0, -1, 0][(Int(half) + 4) % 4] : cos(x * .pi)
}
public func __tanpi(_ x: Double) -> Double { __sinpi(x) / __cospi(x) }

#if !SIM_OBJC_RUNTIME
public let NSURLErrorFileOutsideSafeArea = -1104
/// `NSMutableString()`. Linux hides the initializer without arguments, and an extension can't override it.
extension NSMutableString {
  public convenience init(_empty: Void = ()) { self.init(capacity: 0) }
  /// Linux has it only for NSString, and without the last argument this would count as an override.
  public convenience init?(data: Data, encoding: UInt, _own: Void = ()) {
    guard let text = String(data: data, encoding: String.Encoding(rawValue: encoding)) else { return nil }
    self.init(string: text)
  }
  /// Apple's takes an NSString too.
  @_disfavoredOverload public convenience init(string: NSString) { self.init(string: string._simString) }
  public func appendFormat(_ format: String, _ arguments: CVarArg...) { append(String(format: format, arguments: arguments)) }
}
#endif
