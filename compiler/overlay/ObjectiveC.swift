// The Swift half of the ObjectiveC module for GNUstep's libobjc2.
// The compiler looks these types up by name in this module.
@_exported import ObjectiveC

/// Objective-C's BOOL. libobjc2 uses `unsigned char` here on Linux.
@frozen public struct ObjCBool: ExpressibleByBooleanLiteral, CustomStringConvertible, @unchecked Sendable {
  @usableFromInline var _value: UInt8
  @_transparent public init(_ value: Bool) { _value = value ? 1 : 0 }
  @_transparent public init(booleanLiteral value: Bool) { self.init(value) }
  @_transparent public var boolValue: Bool { _value != 0 }
  public var description: String { boolValue.description }
}

public func _convertBoolToObjCBool(_ x: Bool) -> ObjCBool { ObjCBool(x) }
public func _convertObjCBoolToBool(_ x: ObjCBool) -> Bool { x.boolValue }

/// An Objective-C selector: `#selector(...)` produces one of these.
@frozen public struct Selector: ExpressibleByStringLiteral, Hashable, CustomStringConvertible, @unchecked Sendable {
  @usableFromInline var ptr: OpaquePointer
  public init(_ name: String) { self = sel_registerName(name)! }
  public init(stringLiteral value: String) { self.init(value) }
  public var description: String { String(cString: sel_getName(self)) }
  // libobjc2 may hold several records for one selector, so compare by name.
  public static func == (a: Selector, b: Selector) -> Bool { sel_isEqual(a, b) }
  public func hash(into hasher: inout Hasher) { hasher.combine(description) }
}

@frozen public struct NSZone { @usableFromInline var pointer: OpaquePointer }

extension NSObject: Equatable, Hashable {
  public static func == (a: NSObject, b: NSObject) -> Bool { a.isEqual(b) }
  public func hash(into hasher: inout Hasher) { hasher.combine(self.hash) }
}

// Objects can be passed to C functions with variable arguments, such as String(format: "%@", object).
extension NSObject: CVarArg {
  public var _cVarArgEncoding: [Int] { _encodeBitsAsWords(Unmanaged.passRetained(self).autorelease().toOpaque()) }
}

// MARK: Autorelease pools

@_silgen_name("objc_autoreleasePoolPush") private func poolPush() -> OpaquePointer?
@_silgen_name("objc_autoreleasePoolPop") private func poolPop(_ pool: OpaquePointer?)

/// Runs `body`, then releases every object autoreleased by it.
public func autoreleasepool<E: Error, Result: ~Copyable>(invoking body: () throws(E) -> Result) throws(E) -> Result {
  let pool = poolPush()
  defer { poolPop(pool) }
  return try body()
}
