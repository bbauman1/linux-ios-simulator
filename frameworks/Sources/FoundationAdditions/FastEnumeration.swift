import Foundation

/// What Objective-C can loop over. Apple's collections have it, and an array gets it by `as`.
public protocol NSFastEnumeration { var _items: [Any] { get } }
extension NSArray: NSFastEnumeration { public var _items: [Any] { map { $0 } } }
extension NSSet: NSFastEnumeration { public var _items: [Any] { map { $0 } } }
extension Array: NSFastEnumeration { public var _items: [Any] { self } }
extension Set: NSFastEnumeration { public var _items: [Any] { Array(self) } }
