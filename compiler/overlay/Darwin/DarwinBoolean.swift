/// What C functions with a `Boolean *` take.
@frozen public struct DarwinBoolean: ExpressibleByBooleanLiteral, Equatable, Sendable, CustomStringConvertible {
  var value: UInt8
  public init(_ value: Bool) { self.value = value ? 1 : 0 }
  public init(booleanLiteral value: Bool) { self.init(value) }
  public var boolValue: Bool { value != 0 }
  public var description: String { boolValue.description }
  public static func == (a: Self, b: Self) -> Bool { a.boolValue == b.boolValue }
}

/// RUSAGE_SELF is an enumeration in Linux's headers, but not what the function there takes.
@discardableResult @_alwaysEmitIntoClient public func getrusage(_ who: __rusage_who, _ usage: UnsafeMutablePointer<rusage>!) -> Int32 { getrusage(__rusage_who_t(who.rawValue), usage) }
