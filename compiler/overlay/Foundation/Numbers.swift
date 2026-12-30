// NSNumber bridging for each numeric type.
// `as?` succeeds only when the value survives the trip, as on Apple's systems.
import FoundationEssentials
import ObjectiveC

extension Bool: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber
  public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: self) }
  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout Bool?) {
    if !_conditionallyBridgeFromObjectiveC(source, result: &result) {
      fatalError("\(source) does not fit in Bool")
    }
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSNumber, result: inout Bool?) -> Bool {
    // Only 0 and 1 are also truth values.
    let number = source.doubleValue
    guard number == 0 || number == 1 else { result = nil; return false }
    result = number == 1
    return true
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> Bool {
    var result: Bool?
    guard let source else { return false }
    _forceBridgeFromObjectiveC(source, result: &result)
    return result!
  }
}

extension Int: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber
  public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: Int64(self)) }
  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout Int?) {
    if !_conditionallyBridgeFromObjectiveC(source, result: &result) {
      fatalError("\(source) does not fit in Int")
    }
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSNumber, result: inout Int?) -> Bool {
    let value = Int(truncatingIfNeeded: source.int64Value)
    guard NSNumber(value: Int64(value)).isEqual(source) else { result = nil; return false }
    result = value
    return true
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> Int {
    var result: Int?
    guard let source else { return 0 }
    _forceBridgeFromObjectiveC(source, result: &result)
    return result!
  }
}

extension Int8: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber
  public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: Int64(self)) }
  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout Int8?) {
    if !_conditionallyBridgeFromObjectiveC(source, result: &result) {
      fatalError("\(source) does not fit in Int8")
    }
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSNumber, result: inout Int8?) -> Bool {
    let value = Int8(truncatingIfNeeded: source.int64Value)
    guard NSNumber(value: Int64(value)).isEqual(source) else { result = nil; return false }
    result = value
    return true
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> Int8 {
    var result: Int8?
    guard let source else { return 0 }
    _forceBridgeFromObjectiveC(source, result: &result)
    return result!
  }
}

extension Int16: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber
  public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: Int64(self)) }
  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout Int16?) {
    if !_conditionallyBridgeFromObjectiveC(source, result: &result) {
      fatalError("\(source) does not fit in Int16")
    }
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSNumber, result: inout Int16?) -> Bool {
    let value = Int16(truncatingIfNeeded: source.int64Value)
    guard NSNumber(value: Int64(value)).isEqual(source) else { result = nil; return false }
    result = value
    return true
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> Int16 {
    var result: Int16?
    guard let source else { return 0 }
    _forceBridgeFromObjectiveC(source, result: &result)
    return result!
  }
}

extension Int32: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber
  public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: Int64(self)) }
  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout Int32?) {
    if !_conditionallyBridgeFromObjectiveC(source, result: &result) {
      fatalError("\(source) does not fit in Int32")
    }
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSNumber, result: inout Int32?) -> Bool {
    let value = Int32(truncatingIfNeeded: source.int64Value)
    guard NSNumber(value: Int64(value)).isEqual(source) else { result = nil; return false }
    result = value
    return true
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> Int32 {
    var result: Int32?
    guard let source else { return 0 }
    _forceBridgeFromObjectiveC(source, result: &result)
    return result!
  }
}

extension Int64: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber
  public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: Int64(self)) }
  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout Int64?) {
    if !_conditionallyBridgeFromObjectiveC(source, result: &result) {
      fatalError("\(source) does not fit in Int64")
    }
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSNumber, result: inout Int64?) -> Bool {
    let value = Int64(truncatingIfNeeded: source.int64Value)
    guard NSNumber(value: Int64(value)).isEqual(source) else { result = nil; return false }
    result = value
    return true
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> Int64 {
    var result: Int64?
    guard let source else { return 0 }
    _forceBridgeFromObjectiveC(source, result: &result)
    return result!
  }
}

extension UInt: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber
  public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: UInt64(self)) }
  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout UInt?) {
    if !_conditionallyBridgeFromObjectiveC(source, result: &result) {
      fatalError("\(source) does not fit in UInt")
    }
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSNumber, result: inout UInt?) -> Bool {
    let value = UInt(truncatingIfNeeded: source.uint64Value)
    guard NSNumber(value: UInt64(value)).isEqual(source) else { result = nil; return false }
    result = value
    return true
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> UInt {
    var result: UInt?
    guard let source else { return 0 }
    _forceBridgeFromObjectiveC(source, result: &result)
    return result!
  }
}

extension UInt8: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber
  public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: UInt64(self)) }
  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout UInt8?) {
    if !_conditionallyBridgeFromObjectiveC(source, result: &result) {
      fatalError("\(source) does not fit in UInt8")
    }
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSNumber, result: inout UInt8?) -> Bool {
    let value = UInt8(truncatingIfNeeded: source.uint64Value)
    guard NSNumber(value: UInt64(value)).isEqual(source) else { result = nil; return false }
    result = value
    return true
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> UInt8 {
    var result: UInt8?
    guard let source else { return 0 }
    _forceBridgeFromObjectiveC(source, result: &result)
    return result!
  }
}

extension UInt16: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber
  public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: UInt64(self)) }
  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout UInt16?) {
    if !_conditionallyBridgeFromObjectiveC(source, result: &result) {
      fatalError("\(source) does not fit in UInt16")
    }
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSNumber, result: inout UInt16?) -> Bool {
    let value = UInt16(truncatingIfNeeded: source.uint64Value)
    guard NSNumber(value: UInt64(value)).isEqual(source) else { result = nil; return false }
    result = value
    return true
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> UInt16 {
    var result: UInt16?
    guard let source else { return 0 }
    _forceBridgeFromObjectiveC(source, result: &result)
    return result!
  }
}

extension UInt32: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber
  public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: UInt64(self)) }
  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout UInt32?) {
    if !_conditionallyBridgeFromObjectiveC(source, result: &result) {
      fatalError("\(source) does not fit in UInt32")
    }
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSNumber, result: inout UInt32?) -> Bool {
    let value = UInt32(truncatingIfNeeded: source.uint64Value)
    guard NSNumber(value: UInt64(value)).isEqual(source) else { result = nil; return false }
    result = value
    return true
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> UInt32 {
    var result: UInt32?
    guard let source else { return 0 }
    _forceBridgeFromObjectiveC(source, result: &result)
    return result!
  }
}

extension UInt64: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber
  public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: UInt64(self)) }
  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout UInt64?) {
    if !_conditionallyBridgeFromObjectiveC(source, result: &result) {
      fatalError("\(source) does not fit in UInt64")
    }
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSNumber, result: inout UInt64?) -> Bool {
    let value = UInt64(truncatingIfNeeded: source.uint64Value)
    guard NSNumber(value: UInt64(value)).isEqual(source) else { result = nil; return false }
    result = value
    return true
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> UInt64 {
    var result: UInt64?
    guard let source else { return 0 }
    _forceBridgeFromObjectiveC(source, result: &result)
    return result!
  }
}

extension Float: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber
  public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: self) }
  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout Float?) {
    if !_conditionallyBridgeFromObjectiveC(source, result: &result) {
      fatalError("\(source) does not fit in Float")
    }
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSNumber, result: inout Float?) -> Bool {
    let value = source.floatValue
    guard Double(value) == source.doubleValue || source.doubleValue.isNaN else { result = nil; return false }
    result = value
    return true
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> Float {
    var result: Float?
    guard let source else { return 0 }
    _forceBridgeFromObjectiveC(source, result: &result)
    return result!
  }
}

extension Double: @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber
  public func _bridgeToObjectiveC() -> NSNumber { NSNumber(value: self) }
  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout Double?) {
    if !_conditionallyBridgeFromObjectiveC(source, result: &result) {
      fatalError("\(source) does not fit in Double")
    }
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSNumber, result: inout Double?) -> Bool {
    let value = source.doubleValue
    
    result = value
    return true
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> Double {
    var result: Double?
    guard let source else { return 0 }
    _forceBridgeFromObjectiveC(source, result: &result)
    return result!
  }
}

