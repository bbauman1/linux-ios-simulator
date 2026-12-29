// A Foundation object used as a dictionary key or set member equals the Swift value it stands for, as on Apple's systems.
// So userInfo["name"] finds a key that Objective-C stored as an NSString.
import FoundationEssentials

extension NSString: @retroactive _HasCustomAnyHashableRepresentation {
  public func _toCustomAnyHashable() -> AnyHashable? { AnyHashable(self as String) }
}
extension NSNumber: @retroactive _HasCustomAnyHashableRepresentation {
  public func _toCustomAnyHashable() -> AnyHashable? {
    if self === NSNumber(value: true) { return AnyHashable(true) }  // GNUstep has one object for each
    if self === NSNumber(value: false) { return AnyHashable(false) }
    switch UInt8(bitPattern: objCType.pointee) {
    case UInt8(ascii: "d"), UInt8(ascii: "f"): return AnyHashable(doubleValue)
    case UInt8(ascii: "Q"), UInt8(ascii: "L"): return AnyHashable(uint64Value)
    default: return AnyHashable(int64Value)
    }
  }
}
extension NSData: @retroactive _HasCustomAnyHashableRepresentation {
  public func _toCustomAnyHashable() -> AnyHashable? { AnyHashable(self as Data) }
}
extension NSDate: @retroactive _HasCustomAnyHashableRepresentation {
  public func _toCustomAnyHashable() -> AnyHashable? { AnyHashable(self as Date) }
}
extension NSURL: @retroactive _HasCustomAnyHashableRepresentation {
  public func _toCustomAnyHashable() -> AnyHashable? { AnyHashable(self as URL) }
}
extension NSUUID: @retroactive _HasCustomAnyHashableRepresentation {
  public func _toCustomAnyHashable() -> AnyHashable? { AnyHashable(self as UUID) }
}
extension NSIndexPath: @retroactive _HasCustomAnyHashableRepresentation {
  public func _toCustomAnyHashable() -> AnyHashable? { AnyHashable(self as IndexPath) }
}
extension NSLocale: @retroactive _HasCustomAnyHashableRepresentation {
  public func _toCustomAnyHashable() -> AnyHashable? { AnyHashable(self as Locale) }
}
extension NSTimeZone: @retroactive _HasCustomAnyHashableRepresentation {
  public func _toCustomAnyHashable() -> AnyHashable? { AnyHashable(self as TimeZone) }
}
extension NSCalendar: @retroactive _HasCustomAnyHashableRepresentation {
  public func _toCustomAnyHashable() -> AnyHashable? { AnyHashable(self as Calendar) }
}
extension NSDateComponents: @retroactive _HasCustomAnyHashableRepresentation {
  public func _toCustomAnyHashable() -> AnyHashable? { AnyHashable(self as DateComponents) }
}
extension NSDateInterval: @retroactive _HasCustomAnyHashableRepresentation {
  public func _toCustomAnyHashable() -> AnyHashable? { AnyHashable(self as DateInterval) }
}
extension NSURLQueryItem: @retroactive _HasCustomAnyHashableRepresentation {
  public func _toCustomAnyHashable() -> AnyHashable? { AnyHashable(self as URLQueryItem) }
}
extension NSURLComponents: @retroactive _HasCustomAnyHashableRepresentation {
  public func _toCustomAnyHashable() -> AnyHashable? { AnyHashable(self as URLComponents) }
}
