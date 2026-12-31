import Foundation

/// What Objective-C can loop over. Apple's collections have it, and an array gets it by `as`.
public protocol NSFastEnumeration { var _items: [Any] { get } }
extension NSArray: NSFastEnumeration { public var _items: [Any] { map { $0 } } }
extension NSSet: NSFastEnumeration { public var _items: [Any] { map { $0 } } }
extension Array: NSFastEnumeration { public var _items: [Any] { self } }
extension Set: NSFastEnumeration { public var _items: [Any] { Array(self) } }
#if !SIM_OBJC_RUNTIME
/// Through a protocol, because an initializer of the class would be required in subclasses, which can't be added here.
public protocol _SetFromLiteral: ExpressibleByArrayLiteral where ArrayLiteralElement == Any { static func _set(of all: [Any]) -> Self }
extension _SetFromLiteral { public init(arrayLiteral elements: Any...) { self = Self._set(of: elements) } }
extension NSSet: @retroactive ExpressibleByArrayLiteral, _SetFromLiteral {
  public static func _set(of all: [Any]) -> Self { unsafeDowncast(NSMutableSet(array: all) as NSSet, to: Self.self) }
}
#endif
