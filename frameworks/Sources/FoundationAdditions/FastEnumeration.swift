import Foundation

/// What Objective-C can loop over. Apple's collections have it, and an array gets it by `as`.
public protocol NSFastEnumeration { var _items: [Any] { get } }
extension NSArray: NSFastEnumeration { public var _items: [Any] { map { $0 } } }
extension NSSet: NSFastEnumeration { public var _items: [Any] { map { $0 } } }
extension NSOrderedSet: NSFastEnumeration { public var _items: [Any] { map { $0 } } }
extension NSDictionary: NSFastEnumeration { public var _items: [Any] { allKeys } }
extension NSEnumerator: NSFastEnumeration { public var _items: [Any] { allObjects } }
extension Array: NSFastEnumeration { public var _items: [Any] { self } }
extension Set: NSFastEnumeration { public var _items: [Any] { Array(self) } }
#if !SIM_OBJC_RUNTIME
extension Unmanaged {
  /// Lets go of the object once the main thread has nothing else to do. Threads have no pools of their own here.
  public func autorelease() -> Unmanaged<Instance> { nonisolated(unsafe) let kept = self; DispatchQueue.main.async { kept.release() }; return self }
}
extension NSData {
  /// For a pointer to the bytes of an object that nobody holds. The rewriter asks for this.
  public var _simKept: Self { _ = Unmanaged.passRetained(self).autorelease(); return self }
}
/// Through a protocol, because an initializer of the class would be required in subclasses, which can't be added here.
public protocol _SetFromLiteral: ExpressibleByArrayLiteral where ArrayLiteralElement == Any { static func _set(of all: [Any]) -> Self }
extension _SetFromLiteral { public init(arrayLiteral elements: Any...) { self = Self._set(of: elements) } }
extension NSSet: @retroactive ExpressibleByArrayLiteral, _SetFromLiteral {
  public static func _set(of all: [Any]) -> Self { unsafeDowncast(NSMutableSet(array: all) as NSSet, to: Self.self) }
}
#endif
