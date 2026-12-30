// NSRange becomes NSValue in Objective-C, as in Apple's Foundation.
extension NSRange: _ObjectiveCBridgeable {
  public func _bridgeToObjectiveC() -> NSValue { NSValue(range: self) }
  public static func _forceBridgeFromObjectiveC(_ v: NSValue, result: inout NSRange?) { if !_conditionallyBridgeFromObjectiveC(v, result: &result) { fatalError("\(v) holds no NSRange") } }
  public static func _conditionallyBridgeFromObjectiveC(_ v: NSValue, result: inout NSRange?) -> Bool {
    result = strcmp(v.objCType, NSValue(range: NSRange(location: 0, length: 0)).objCType) == 0 ? v.rangeValue : nil
    return result != nil
  }
  public static func _unconditionallyBridgeFromObjectiveC(_ v: NSValue?) -> NSRange { v?.rangeValue ?? NSRange(location: 0, length: 0) }
}
