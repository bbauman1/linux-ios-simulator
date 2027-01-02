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
extension UIOffset: @retroactive _ObjectiveCBridgeable {
  public func _bridgeToObjectiveC() -> NSValue { NSValue(uiOffset: self) }
  public static func _forceBridgeFromObjectiveC(_ v: NSValue, result: inout UIOffset?) { if !_conditionallyBridgeFromObjectiveC(v, result: &result) { fatalError("\(v) holds no UIOffset") } }
  public static func _conditionallyBridgeFromObjectiveC(_ v: NSValue, result: inout UIOffset?) -> Bool {
    result = holds(v, UIOffset.self, NSValue(uiOffset: UIOffset())) ? v.uiOffsetValue : nil
    return result != nil
  }
  public static func _unconditionallyBridgeFromObjectiveC(_ v: NSValue?) -> UIOffset { v?.uiOffsetValue ?? UIOffset() }
}
extension NSDirectionalEdgeInsets: @retroactive _ObjectiveCBridgeable {
  public func _bridgeToObjectiveC() -> NSValue { NSValue(directionalEdgeInsets: self) }
  public static func _forceBridgeFromObjectiveC(_ v: NSValue, result: inout NSDirectionalEdgeInsets?) { if !_conditionallyBridgeFromObjectiveC(v, result: &result) { fatalError("\(v) holds no NSDirectionalEdgeInsets") } }
  public static func _conditionallyBridgeFromObjectiveC(_ v: NSValue, result: inout NSDirectionalEdgeInsets?) -> Bool {
    result = holds(v, NSDirectionalEdgeInsets.self, NSValue(directionalEdgeInsets: NSDirectionalEdgeInsets())) ? v.directionalEdgeInsetsValue : nil
    return result != nil
  }
  public static func _unconditionallyBridgeFromObjectiveC(_ v: NSValue?) -> NSDirectionalEdgeInsets { v?.directionalEdgeInsetsValue ?? NSDirectionalEdgeInsets() }
}
extension CATransform3D: @retroactive _ObjectiveCBridgeable {
  public func _bridgeToObjectiveC() -> NSValue { NSValue(caTransform3D: self) }
  public static func _forceBridgeFromObjectiveC(_ v: NSValue, result: inout CATransform3D?) { if !_conditionallyBridgeFromObjectiveC(v, result: &result) { fatalError("\(v) holds no CATransform3D") } }
  public static func _conditionallyBridgeFromObjectiveC(_ v: NSValue, result: inout CATransform3D?) -> Bool {
    result = holds(v, CATransform3D.self, NSValue(caTransform3D: CATransform3D())) ? v.caTransform3DValue : nil
    return result != nil
  }
  public static func _unconditionallyBridgeFromObjectiveC(_ v: NSValue?) -> CATransform3D { v?.caTransform3DValue ?? CATransform3D() }
}

// Lists of numbers, as Apple writes them
extension UIEdgeInsets: @retroactive Codable {
  public init(from decoder: any Decoder) throws {
    var list = try decoder.unkeyedContainer()
    self.init(top: try list.decode(CGFloat.self), left: try list.decode(CGFloat.self), bottom: try list.decode(CGFloat.self), right: try list.decode(CGFloat.self))
  }
  public func encode(to encoder: any Encoder) throws { var list = encoder.unkeyedContainer(); try list.encode(top); try list.encode(left); try list.encode(bottom); try list.encode(right) }
}
extension NSDirectionalEdgeInsets: @retroactive Codable {
  public init(from decoder: any Decoder) throws {
    var list = try decoder.unkeyedContainer()
    self.init(top: try list.decode(CGFloat.self), leading: try list.decode(CGFloat.self), bottom: try list.decode(CGFloat.self), trailing: try list.decode(CGFloat.self))
  }
  public func encode(to encoder: any Encoder) throws { var list = encoder.unkeyedContainer(); try list.encode(top); try list.encode(leading); try list.encode(bottom); try list.encode(trailing) }
}
extension UIOffset: @retroactive Codable {
  public init(from decoder: any Decoder) throws {
    var list = try decoder.unkeyedContainer()
    self.init(horizontal: try list.decode(CGFloat.self), vertical: try list.decode(CGFloat.self))
  }
  public func encode(to encoder: any Encoder) throws { var list = encoder.unkeyedContainer(); try list.encode(horizontal); try list.encode(vertical) }
}
