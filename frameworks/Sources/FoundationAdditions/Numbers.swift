import Dispatch
import Foundation

/// Lets `as?` turn a number from a dictionary, a property list or JSON into a CGFloat and back, as it does for Int and Double.
/// Linux Foundation leaves CGFloat out.
extension CGFloat: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber
  public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: Double(self)) }
  public static func _forceBridgeFromObjectiveC(_ x: NSNumber, result: inout CGFloat?) { result = CGFloat(x.doubleValue) }
  public static func _conditionallyBridgeFromObjectiveC(_ x: NSNumber, result: inout CGFloat?) -> Bool { result = CGFloat(x.doubleValue); return true }
  public static func _unconditionallyBridgeFromObjectiveC(_ x: NSNumber?) -> CGFloat { CGFloat(x!.doubleValue) }
}

extension DispatchTime {
  public func distance(to other: DispatchTime) -> DispatchTimeInterval {
    .nanoseconds(Int(clamping: Int64(bitPattern: other.uptimeNanoseconds &- uptimeNanoseconds)))
  }
  public func advanced(by n: DispatchTimeInterval) -> DispatchTime { self + n }
}

/// From Apple's math.h, where it is the largest Float.
public var HUGE: Float { .greatestFiniteMagnitude }

extension CGFloat {
  public init(truncating number: NSNumber) { self.init(number.doubleValue) }
  public init?(exactly number: NSNumber) { guard let v = Double(exactly: number) else { return nil }; self.init(v) }
}
