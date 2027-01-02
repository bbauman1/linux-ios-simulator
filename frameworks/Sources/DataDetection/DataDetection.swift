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
extension DataDetector.Match { public enum HighlightStyle: Sendable, Codable {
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
extension DataDetector.Match.SemanticDetails { public struct CalendarEvent: @unchecked Sendable, Codable {
  public var allDay: Bool = false
  public var startDate: Date? = nil
  public var endDate: Date? = nil
  public var startTimeZone: TimeZone? = nil
  public var endTimeZone: TimeZone? = nil
  init() {}
} }
extension DataDetector.Match.SemanticDetails { public struct EmailAddress: @unchecked Sendable, Codable {
  public var emailAddress: String = ""
  public var label: String? = nil
  init() {}
} }
extension DataDetector.Match.SemanticDetails { public struct FlightNumber: @unchecked Sendable, Codable {
  public var airlineCode: String = ""
  public var flightNumber: Int = 0
  init() {}
} }
extension DataDetector.Match.SemanticDetails { public struct Link: @unchecked Sendable, Codable {
  public var url: URL = URL(fileURLWithPath: "/")
  init() {}
} }
extension DataDetector.Match.SemanticDetails { public struct Measurement: @unchecked Sendable {
  public var possibleDimensions: [Dimension] = []
  public var value: Double = 0
  init() {}
} }
extension DataDetector.Match.SemanticDetails { public struct MoneyAmount: @unchecked Sendable, Codable {
  public var amount: Decimal = 0
  private var _currency: Locale.Currency?; public var currency: Locale.Currency { get { _currency ?? _missing() } set { _currency = newValue } }
  init() {}
} }
extension DataDetector.Match.SemanticDetails { public struct PaymentIdentifier: @unchecked Sendable, Codable {
  public var identifier: String = ""
  public var type: DataDetector.Match.SemanticDetails.PaymentIdentifier.PaymentSystem = .unifiedPaymentsInterface
  init() {}
} }
extension DataDetector.Match.SemanticDetails.PaymentIdentifier { public enum PaymentSystem: Sendable, Codable {
  case unifiedPaymentsInterface
} }
extension DataDetector.Match.SemanticDetails { public struct PhoneNumber: @unchecked Sendable, Codable {
  public var phoneNumber: String = ""
  public var label: String? = nil
  init() {}
} }
extension DataDetector.Match.SemanticDetails { public struct PostalAddress: @unchecked Sendable, Codable {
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
extension DataDetector.Match.SemanticDetails { public struct ShipmentTrackingNumber: @unchecked Sendable, Codable {
  public var carrier: String = ""
  public var trackingNumber: String = ""
  public var trackingURL: URL? = nil
  init() {}
} }
extension DataDetector { public struct MatchType: OptionSet, Hashable, Codable, Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let all = Self(rawValue: 1 << 0)
  public static let calendarEvent = Self(rawValue: 1 << 1)
  public static let emailAddress = Self(rawValue: 1 << 2)
  public static let flightNumber = Self(rawValue: 1 << 3)
  public static let link = Self(rawValue: 1 << 4)
  public static let measurement = Self(rawValue: 1 << 5)
  public static let moneyAmount = Self(rawValue: 1 << 6)
  public static let paymentIdentifier = Self(rawValue: 1 << 7)
  public static let phoneNumber = Self(rawValue: 1 << 8)
  public static let postalAddress = Self(rawValue: 1 << 9)
  public static let shipmentTrackingNumber = Self(rawValue: 1 << 10)
} }
extension DataDetector { public struct Options: @unchecked Sendable, Codable {
  public var documentDate: Date? = nil
  public var documentLanguageCode: Locale.LanguageCode? = nil
  public var documentRegion: Locale.Region? = nil
  public var documentTimeZone: TimeZone? = nil
  public init() {  }
} }
open class DDMatchCalendarEvent: DDMatch, @unchecked Sendable {
  open var isAllDay: Bool = false
  open var endDate: Date? = nil
  open var endTimeZone: TimeZone? = nil
  open var startDate: Date? = nil
  open var startTimeZone: TimeZone? = nil
}
open class DDMatchEmailAddress: DDMatch, @unchecked Sendable {
  open var emailAddress: String = ""
  open var label: String? = nil
}
open class DDMatchFlightNumber: DDMatch, @unchecked Sendable {
  open var airline: String = ""
  open var flightNumber: String = ""
}
open class DDMatchLink: DDMatch, @unchecked Sendable {
  open var url: URL = URL(fileURLWithPath: "/")
}
open class DDMatchMoneyAmount: DDMatch, @unchecked Sendable {
  open var amount: Double = 0
  open var currency: String = ""
}
open class DDMatchPhoneNumber: DDMatch, @unchecked Sendable {
  open var phoneNumber: String = ""
  open var label: String? = nil
}
open class DDMatchPostalAddress: DDMatch, @unchecked Sendable {
  open var street: String? = nil
  open var city: String? = nil
  open var state: String? = nil
  open var postalCode: String? = nil
  open var country: String? = nil
}
open class DDMatchShipmentTrackingNumber: DDMatch, @unchecked Sendable {
  open var carrier: String = ""
  open var trackingNumber: String = ""
}
