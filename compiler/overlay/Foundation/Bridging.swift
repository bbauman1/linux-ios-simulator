// The Swift half of Foundation for GNUstep: conversions between Swift's value
// types and the Objective-C classes that headers use for them.
//
// The standard library copies on the way to Objective-C (_bridgeToObjectiveCImpl)
// and this file copies on the way back.
import FoundationEssentials
@_exported import Foundation
@_exported import CoreFoundation
@_exported import ObjectiveC

@inline(never)
private func bridgeFailure(_ source: AnyObject?, _ target: Any.Type) -> Never {
  fatalError("Could not convert \(source.map { String(describing: type(of: $0)) } ?? "nil") to \(target)")
}

// MARK: String

extension String: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSString

  public func _bridgeToObjectiveC() -> NSString {
    unsafeDowncast(_bridgeToObjectiveCImpl(), to: NSString.self)
  }

  /// Copies the characters, replacing unpaired surrogates as Swift strings must.
  fileprivate init(copying source: NSString) {
    let count = Int(source.length)
    let units = [UInt16](unsafeUninitializedCapacity: count) { buffer, used in
      if count > 0 {
        source.getCharacters(buffer.baseAddress!, range: NSRange(location: 0, length: source.length))
      }
      used = count
    }
    self = String(decoding: units, as: UTF16.self)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSString, result: inout String?) {
    result = String(copying: source)
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSString, result: inout String?) -> Bool {
    result = String(copying: source)
    return true
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSString?) -> String {
    source.map { String(copying: $0) } ?? ""
  }
}

extension Substring: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSString
  public func _bridgeToObjectiveC() -> NSString { String(self)._bridgeToObjectiveC() }
  public static func _forceBridgeFromObjectiveC(_ source: NSString, result: inout Substring?) {
    result = Substring(String(copying: source))
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSString, result: inout Substring?) -> Bool {
    result = Substring(String(copying: source))
    return true
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSString?) -> Substring {
    Substring(String._unconditionallyBridgeFromObjectiveC(source))
  }
}

// MARK: Array, Dictionary, Set

extension Array: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSArray

  public func _bridgeToObjectiveC() -> NSArray {
    unsafeDowncast(_bridgeToObjectiveCImpl(), to: NSArray.self)
  }
  private init?(converting source: NSArray) {
    let count = Int(source.count)
    var out: [Element] = []
    out.reserveCapacity(count)
    if Element.self == AnyClass.self {  // Classes are objects, but the runtime's casts don't take one as a metatype.
      for i in 0..<count {
        let one = source.object(at: .init(i)) as AnyObject
        guard object_getClass(one).map(class_isMetaClass) == true else { return nil }
        out.append(unsafeBitCast(one, to: AnyClass.self) as! Element)
      }
      self = out; return
    }
    for i in 0..<count {
      guard let element = Swift._conditionallyBridgeFromObjectiveC(source.object(at: .init(i)) as AnyObject, Element.self)
      else { return nil }
      out.append(element)
    }
    self = out
  }
  public static func _forceBridgeFromObjectiveC(_ source: NSArray, result: inout [Element]?) {
    result = Self(converting: source)
    if result == nil { bridgeFailure(source, Self.self) }
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSArray, result: inout [Element]?) -> Bool {
    result = Self(converting: source)
    return result != nil
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSArray?) -> [Element] {
    guard let source else { return [] }
    guard let value = Self(converting: source) else { bridgeFailure(source, Self.self) }
    return value
  }
}

extension Dictionary: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSDictionary

  public func _bridgeToObjectiveC() -> NSDictionary {
    unsafeDowncast(_bridgeToObjectiveCImpl(), to: NSDictionary.self)
  }
  private init?(converting source: NSDictionary) {
    self.init(minimumCapacity: Int(source.count))
    guard let keys = source.keyEnumerator() as NSEnumerator? else { return nil }
    while let key = keys.nextObject() {
      guard let object = source.object(forKey: key),
            let k = Swift._conditionallyBridgeFromObjectiveC(key as AnyObject, Key.self),
            let v = Swift._conditionallyBridgeFromObjectiveC(object as AnyObject, Value.self)
      else { return nil }
      self[k] = v
    }
  }
  public static func _forceBridgeFromObjectiveC(_ source: NSDictionary, result: inout [Key: Value]?) {
    result = Self(converting: source)
    if result == nil { bridgeFailure(source, Self.self) }
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSDictionary, result: inout [Key: Value]?) -> Bool {
    result = Self(converting: source)
    return result != nil
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSDictionary?) -> [Key: Value] {
    guard let source else { return [:] }
    guard let value = Self(converting: source) else { bridgeFailure(source, Self.self) }
    return value
  }
}

extension Set: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSSet

  public func _bridgeToObjectiveC() -> NSSet {
    unsafeDowncast(_bridgeToObjectiveCImpl(), to: NSSet.self)
  }
  private init?(converting source: NSSet) {
    self.init(minimumCapacity: Int(source.count))
    guard let objects = source.objectEnumerator() as NSEnumerator? else { return nil }
    while let object = objects.nextObject() {
      guard let element = Swift._conditionallyBridgeFromObjectiveC(object as AnyObject, Element.self) else { return nil }
      insert(element)
    }
  }
  public static func _forceBridgeFromObjectiveC(_ source: NSSet, result: inout Set<Element>?) {
    result = Self(converting: source)
    if result == nil { bridgeFailure(source, Self.self) }
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSSet, result: inout Set<Element>?) -> Bool {
    result = Self(converting: source)
    return result != nil
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSSet?) -> Set<Element> {
    guard let source else { return [] }
    guard let value = Self(converting: source) else { bridgeFailure(source, Self.self) }
    return value
  }
}

// Dictionaries and sets with mixed keys arrive as [AnyHashable: Any].
extension AnyHashable: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSObject

  public func _bridgeToObjectiveC() -> NSObject {
    unsafeBitCast(Swift._bridgeAnythingToObjectiveC(base), to: NSObject.self)
  }
  public static func _forceBridgeFromObjectiveC(_ source: NSObject, result: inout AnyHashable?) {
    result = _unconditionallyBridgeFromObjectiveC(source)
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSObject, result: inout AnyHashable?) -> Bool {
    result = _unconditionallyBridgeFromObjectiveC(source)
    return true
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSObject?) -> AnyHashable {
    guard let source else { fatalError("nil can't become an AnyHashable") }
    // A boxed Swift value compares equal to the original value.
    return (source as Any as? any Hashable).map { AnyHashable($0) } ?? AnyHashable(source)
  }
}

// Printing an object asks it, so `override var description` works.
extension NSObject: @retroactive CustomStringConvertible, @retroactive CustomDebugStringConvertible {
  // GNUstep has no debugDescription in its headers.
  public var debugDescription: String { description }
}

// The initializers that Objective-C has take Swift's Set and Dictionary, so Apple's Foundation adds these.
extension NSSet {
  @nonobjc public convenience init(set anSet: __shared NSSet) {
    self.init(set: anSet as! Set<AnyHashable>)
  }
}
extension NSDictionary {
  @nonobjc public convenience init(dictionary otherDictionary: __shared NSDictionary) {
    self.init(dictionary: otherDictionary as! [AnyHashable: Any])
  }
}
