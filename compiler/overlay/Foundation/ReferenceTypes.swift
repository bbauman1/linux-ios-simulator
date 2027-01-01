import ObjectiveC
// Which class of Objective-C stands behind a Swift type, for generic code that asks.
public protocol ReferenceConvertible: _ObjectiveCBridgeable, CustomStringConvertible, CustomDebugStringConvertible, Hashable {
  associatedtype ReferenceType: NSObject, NSCopying
}
extension Data: ReferenceConvertible { public typealias ReferenceType = NSData }
extension Date: ReferenceConvertible { public typealias ReferenceType = NSDate }
extension URL: ReferenceConvertible { public typealias ReferenceType = NSURL }
extension UUID: ReferenceConvertible { public typealias ReferenceType = NSUUID }
extension IndexPath: ReferenceConvertible { public typealias ReferenceType = NSIndexPath }
extension IndexSet: ReferenceConvertible { public typealias ReferenceType = NSIndexSet }
extension DateComponents: ReferenceConvertible { public typealias ReferenceType = NSDateComponents }
extension Calendar: ReferenceConvertible { public typealias ReferenceType = NSCalendar }
extension TimeZone: ReferenceConvertible { public typealias ReferenceType = NSTimeZone }
extension Locale: ReferenceConvertible { public typealias ReferenceType = NSLocale }
extension DateInterval: ReferenceConvertible { public typealias ReferenceType = NSDateInterval }
extension URLRequest: ReferenceConvertible { public typealias ReferenceType = NSURLRequest }
extension URLComponents: ReferenceConvertible { public typealias ReferenceType = NSURLComponents }
extension URLQueryItem: ReferenceConvertible { public typealias ReferenceType = NSURLQueryItem }
extension CharacterSet: ReferenceConvertible { public typealias ReferenceType = NSCharacterSet }
extension Measurement: ReferenceConvertible { public typealias ReferenceType = NSMeasurement }
extension Notification: ReferenceConvertible, CustomDebugStringConvertible { public typealias ReferenceType = NSNotification; public var debugDescription: String { description } }
extension PersonNameComponents: ReferenceConvertible, CustomStringConvertible, CustomDebugStringConvertible {
  public typealias ReferenceType = NSPersonNameComponents
  public var description: String { PersonNameComponentsFormatter.localizedString(from: self, style: .default) }
  public var debugDescription: String { description }
}
extension Decimal: ReferenceConvertible, CustomDebugStringConvertible { public typealias ReferenceType = NSDecimalNumber; public var debugDescription: String { description } }
extension Locale {
  /// The parts of an identifier such as "zh-Hant_TW", by the names of NSLocale.Key
  public static func components(fromIdentifier identifier: String) -> [String: String] { NSLocale.components(fromLocaleIdentifier: identifier) }
  public static func identifier(fromComponents components: [String: String]) -> String { NSLocale.localeIdentifier(fromComponents: components) }
}
