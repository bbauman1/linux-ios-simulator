import Foundation

/// A name that is a struct around a string, such as AVMetadataKey. Code for Apple's systems writes `key as NSString`.
public protocol _StringName: RawRepresentable, _ObjectiveCBridgeable where RawValue == String, _ObjectiveCType == NSString {}
extension _StringName {
  public func _bridgeToObjectiveC() -> NSString { NSString(string: rawValue) }
  public static func _forceBridgeFromObjectiveC(_ x: NSString, result: inout Self?) { result = Self(rawValue: x._bridgeToSwift()) }
  public static func _conditionallyBridgeFromObjectiveC(_ x: NSString, result: inout Self?) -> Bool { result = Self(rawValue: x._bridgeToSwift()); return result != nil }
  public static func _unconditionallyBridgeFromObjectiveC(_ x: NSString?) -> Self { Self(rawValue: x!._bridgeToSwift())! }
}
