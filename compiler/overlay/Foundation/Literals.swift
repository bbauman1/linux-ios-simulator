// Values Swift can write where an NSNumber or NSDictionary is wanted, and CGFloat's trip through NSNumber.
import CoreFoundation

extension NSNumber: @retroactive ExpressibleByIntegerLiteral, @retroactive ExpressibleByFloatLiteral, @retroactive ExpressibleByBooleanLiteral {
  public required convenience init(integerLiteral value: Int) { self.init(value: value) }
  public required convenience init(floatLiteral value: Double) { self.init(value: value) }
  public required convenience init(booleanLiteral value: Bool) { self.init(value: value) }
}
extension CGFloat: @retroactive _ObjectiveCBridgeable {
  public init(truncating number: NSNumber) { self = CGFloat(number.doubleValue) }
  public init?(exactly number: NSNumber) { guard let value = Double(exactly: number) else { return nil }; self = CGFloat(value) }
  public typealias _ObjectiveCType = NSNumber
  public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: native) }
  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout CGFloat?) { result = CGFloat(source.doubleValue) }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSNumber, result: inout CGFloat?) -> Bool {
    var value: Double?
    guard Double._conditionallyBridgeFromObjectiveC(source, result: &value), let value else { return false }
    result = CGFloat(value)
    return true
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> CGFloat { CGFloat(source?.doubleValue ?? 0) }
}
