// The names of Apple's DataDetection, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("DataDetection: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class DDMatch: NSObject, @unchecked Sendable {
  open var matchedString: String = ""
}
public enum DataDetector: Sendable {
}
extension DataDetector { public struct Match: @unchecked Sendable {
  private var _details: DataDetector.Match.SemanticDetails?; public var details: DataDetector.Match.SemanticDetails { get { _details ?? _missing() } set { _details = newValue } }
  public var preferredHighlightStyle: DataDetector.Match.HighlightStyle = .hidden
  public var range: Range<String.Index>? = nil
  init() {}
} }
extension DataDetector.Match { public enum HighlightStyle: Sendable {
  case hidden
  case regular
  case url
} }
extension DataDetector.Match { public enum SemanticDetails: Sendable {
  case calendarEvent(DataDetector.Match.SemanticDetails.CalendarEvent)
  case emailAddress(DataDetector.Match.SemanticDetails.EmailAddress)
  case flightNumber(DataDetector.Match.SemanticDetails.FlightNumber)
  case link(DataDetector.Match.SemanticDetails.Link)
  case measurement(DataDetector.Match.SemanticDetails.Measurement)
  case moneyAmount(DataDetector.Match.SemanticDetails.MoneyAmount)
  case paymentIdentifier(DataDetector.Match.SemanticDetails.PaymentIdentifier)
  case phoneNumber(DataDetector.Match.SemanticDetails.PhoneNumber)
  case postalAddress(DataDetector.Match.SemanticDetails.PostalAddress)
  case shipmentTrackingNumber(DataDetector.Match.SemanticDetails.ShipmentTrackingNumber)
} }
extension DataDetector.Match.SemanticDetails { public struct CalendarEvent: @unchecked Sendable {
  public var allDay: Bool = false
  public var startDate: Date? = nil
  public var endDate: Date? = nil
  public var startTimeZone: TimeZone? = nil
  public var endTimeZone: TimeZone? = nil
  init() {}
} }
extension DataDetector.Match.SemanticDetails { public struct EmailAddress: @unchecked Sendable {
  public var emailAddress: String = ""
  public var label: String? = nil
  init() {}
} }
extension DataDetector.Match.SemanticDetails { public struct FlightNumber: @unchecked Sendable {
  public var airlineCode: String = ""
  public var flightNumber: Int = 0
  init() {}
} }
extension DataDetector.Match.SemanticDetails { public struct Link: @unchecked Sendable {
  public var url: URL = URL(fileURLWithPath: "/")
  init() {}
} }
extension DataDetector.Match.SemanticDetails { public struct Measurement: @unchecked Sendable {
  public var possibleDimensions: [Dimension] = []
  public var value: Double = 0
  init() {}
} }
extension DataDetector.Match.SemanticDetails { public struct MoneyAmount: @unchecked Sendable {
  public var amount: Decimal = 0
  private var _currency: Locale.Currency?; public var currency: Locale.Currency { get { _currency ?? _missing() } set { _currency = newValue } }
  init() {}
} }
extension DataDetector.Match.SemanticDetails { public struct PaymentIdentifier: @unchecked Sendable {
  public var identifier: String = ""
  public var type: DataDetector.Match.SemanticDetails.PaymentIdentifier.PaymentSystem = .unifiedPaymentsInterface
  init() {}
} }
extension DataDetector.Match.SemanticDetails.PaymentIdentifier { public enum PaymentSystem: Sendable {
  case unifiedPaymentsInterface
} }
extension DataDetector.Match.SemanticDetails { public struct PhoneNumber: @unchecked Sendable {
  public var phoneNumber: String = ""
  public var label: String? = nil
  init() {}
} }
extension DataDetector.Match.SemanticDetails { public struct PostalAddress: @unchecked Sendable {
  public var fullAddress: String = ""
  public var street: String? = nil
  public var city: String? = nil
  public var state: String? = nil
  public var postalCode: String? = nil
  public var region: String? = nil
  public var regionCode: Locale.Region? = nil
  public var label: String? = nil
  init() {}
} }
extension DataDetector.Match.SemanticDetails { public struct ShipmentTrackingNumber: @unchecked Sendable {
  public var carrier: String = ""
  public var trackingNumber: String = ""
  public var trackingURL: URL? = nil
  init() {}
} }
extension DataDetector { public struct MatchType: @unchecked Sendable {
  private var _which = ""
  public static var all: DataDetector.MatchType { var it = MatchType(); it._which = "all"; return it }
  public static var calendarEvent: DataDetector.MatchType { var it = MatchType(); it._which = "calendarEvent"; return it }
  public static var emailAddress: DataDetector.MatchType { var it = MatchType(); it._which = "emailAddress"; return it }
  public static var flightNumber: DataDetector.MatchType { var it = MatchType(); it._which = "flightNumber"; return it }
  public static var link: DataDetector.MatchType { var it = MatchType(); it._which = "link"; return it }
  public static var measurement: DataDetector.MatchType { var it = MatchType(); it._which = "measurement"; return it }
  public static var moneyAmount: DataDetector.MatchType { var it = MatchType(); it._which = "moneyAmount"; return it }
  public static var paymentIdentifier: DataDetector.MatchType { var it = MatchType(); it._which = "paymentIdentifier"; return it }
  public static var phoneNumber: DataDetector.MatchType { var it = MatchType(); it._which = "phoneNumber"; return it }
  public static var postalAddress: DataDetector.MatchType { var it = MatchType(); it._which = "postalAddress"; return it }
  public static var shipmentTrackingNumber: DataDetector.MatchType { var it = MatchType(); it._which = "shipmentTrackingNumber"; return it }
  init() {}
} }
extension DataDetector { public struct Options: @unchecked Sendable {
  public var documentDate: Date? = nil
  public var documentLanguageCode: Locale.LanguageCode? = nil
  public var documentRegion: Locale.Region? = nil
  public var documentTimeZone: TimeZone? = nil
  public init() {  }
} }
open class DDMatchCalendarEvent: NSObject, @unchecked Sendable {
  open var isAllDay: Bool = false
  open var endDate: Date? = nil
  open var endTimeZone: TimeZone? = nil
  open var startDate: Date? = nil
  open var startTimeZone: TimeZone? = nil
}
open class DDMatchEmailAddress: NSObject, @unchecked Sendable {
  open var emailAddress: String = ""
  open var label: String? = nil
}
open class DDMatchFlightNumber: NSObject, @unchecked Sendable {
  open var airline: String = ""
  open var flightNumber: String = ""
}
open class DDMatchLink: NSObject, @unchecked Sendable {
  open var url: URL = URL(fileURLWithPath: "/")
}
open class DDMatchMoneyAmount: NSObject, @unchecked Sendable {
  open var amount: Double = 0
  open var currency: String = ""
}
open class DDMatchPhoneNumber: NSObject, @unchecked Sendable {
  open var phoneNumber: String = ""
  open var label: String? = nil
}
open class DDMatchPostalAddress: NSObject, @unchecked Sendable {
  open var street: String? = nil
  open var city: String? = nil
  open var state: String? = nil
  open var postalCode: String? = nil
  open var country: String? = nil
}
open class DDMatchShipmentTrackingNumber: NSObject, @unchecked Sendable {
  open var carrier: String = ""
  open var trackingNumber: String = ""
}
