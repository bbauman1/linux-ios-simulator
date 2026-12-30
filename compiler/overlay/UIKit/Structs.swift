// CGRect and other C structs become NSValue in Objective-C, as in Apple's Foundation.
import Foundation
private func holds<T>(_ v: NSValue, _ t: T.Type, _ like: NSValue) -> Bool { strcmp(v.objCType, like.objCType) == 0 }
extension CGRect: @retroactive _ObjectiveCBridgeable {
  public func _bridgeToObjectiveC() -> NSValue { NSValue(cgRect: self) }
  public static func _forceBridgeFromObjectiveC(_ v: NSValue, result: inout CGRect?) { if !_conditionallyBridgeFromObjectiveC(v, result: &result) { fatalError("\(v) holds no CGRect") } }
  public static func _conditionallyBridgeFromObjectiveC(_ v: NSValue, result: inout CGRect?) -> Bool {
    result = holds(v, CGRect.self, NSValue(cgRect: CGRect())) ? v.cgRectValue : nil
    return result != nil
  }
  public static func _unconditionallyBridgeFromObjectiveC(_ v: NSValue?) -> CGRect { v?.cgRectValue ?? CGRect() }
}
extension CGPoint: @retroactive _ObjectiveCBridgeable {
  public func _bridgeToObjectiveC() -> NSValue { NSValue(cgPoint: self) }
  public static func _forceBridgeFromObjectiveC(_ v: NSValue, result: inout CGPoint?) { if !_conditionallyBridgeFromObjectiveC(v, result: &result) { fatalError("\(v) holds no CGPoint") } }
  public static func _conditionallyBridgeFromObjectiveC(_ v: NSValue, result: inout CGPoint?) -> Bool {
    result = holds(v, CGPoint.self, NSValue(cgPoint: CGPoint())) ? v.cgPointValue : nil
    return result != nil
  }
  public static func _unconditionallyBridgeFromObjectiveC(_ v: NSValue?) -> CGPoint { v?.cgPointValue ?? CGPoint() }
}
extension CGSize: @retroactive _ObjectiveCBridgeable {
  public func _bridgeToObjectiveC() -> NSValue { NSValue(cgSize: self) }
  public static func _forceBridgeFromObjectiveC(_ v: NSValue, result: inout CGSize?) { if !_conditionallyBridgeFromObjectiveC(v, result: &result) { fatalError("\(v) holds no CGSize") } }
  public static func _conditionallyBridgeFromObjectiveC(_ v: NSValue, result: inout CGSize?) -> Bool {
    result = holds(v, CGSize.self, NSValue(cgSize: CGSize())) ? v.cgSizeValue : nil
    return result != nil
  }
  public static func _unconditionallyBridgeFromObjectiveC(_ v: NSValue?) -> CGSize { v?.cgSizeValue ?? CGSize() }
}
extension CGVector: @retroactive _ObjectiveCBridgeable {
  public func _bridgeToObjectiveC() -> NSValue { NSValue(cgVector: self) }
  public static func _forceBridgeFromObjectiveC(_ v: NSValue, result: inout CGVector?) { if !_conditionallyBridgeFromObjectiveC(v, result: &result) { fatalError("\(v) holds no CGVector") } }
  public static func _conditionallyBridgeFromObjectiveC(_ v: NSValue, result: inout CGVector?) -> Bool {
    result = holds(v, CGVector.self, NSValue(cgVector: CGVector())) ? v.cgVectorValue : nil
    return result != nil
  }
  public static func _unconditionallyBridgeFromObjectiveC(_ v: NSValue?) -> CGVector { v?.cgVectorValue ?? CGVector() }
}
extension CGAffineTransform: @retroactive _ObjectiveCBridgeable {
  public func _bridgeToObjectiveC() -> NSValue { NSValue(cgAffineTransform: self) }
  public static func _forceBridgeFromObjectiveC(_ v: NSValue, result: inout CGAffineTransform?) { if !_conditionallyBridgeFromObjectiveC(v, result: &result) { fatalError("\(v) holds no CGAffineTransform") } }
  public static func _conditionallyBridgeFromObjectiveC(_ v: NSValue, result: inout CGAffineTransform?) -> Bool {
    result = holds(v, CGAffineTransform.self, NSValue(cgAffineTransform: CGAffineTransform())) ? v.cgAffineTransformValue : nil
    return result != nil
  }
  public static func _unconditionallyBridgeFromObjectiveC(_ v: NSValue?) -> CGAffineTransform { v?.cgAffineTransformValue ?? CGAffineTransform() }
}
extension UIEdgeInsets: @retroactive _ObjectiveCBridgeable {
  public func _bridgeToObjectiveC() -> NSValue { NSValue(uiEdgeInsets: self) }
  public static func _forceBridgeFromObjectiveC(_ v: NSValue, result: inout UIEdgeInsets?) { if !_conditionallyBridgeFromObjectiveC(v, result: &result) { fatalError("\(v) holds no UIEdgeInsets") } }
  public static func _conditionallyBridgeFromObjectiveC(_ v: NSValue, result: inout UIEdgeInsets?) -> Bool {
    result = holds(v, UIEdgeInsets.self, NSValue(uiEdgeInsets: UIEdgeInsets())) ? v.uiEdgeInsetsValue : nil
    return result != nil
  }
  public static func _unconditionallyBridgeFromObjectiveC(_ v: NSValue?) -> UIEdgeInsets { v?.uiEdgeInsetsValue ?? UIEdgeInsets() }
}
