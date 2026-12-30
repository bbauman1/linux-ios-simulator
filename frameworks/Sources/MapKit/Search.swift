import Contacts
@_spi(MapKit) import CoreLocation
import Foundation

// Searches and directions need Apple's servers. Here they answer as they do without a network.

public let MKErrorDomain = "MKErrorDomain"
public struct MKError: CustomNSError, Hashable, Sendable {
  public enum Code: UInt, Sendable { case unknown = 1, serverFailure, loadingThrottled, placemarkNotFound, directionsNotFound, decodingFailed }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { MKErrorDomain }
  public var errorCode: Int { Int(code.rawValue) }
  public static let unknown = Code.unknown, serverFailure = Code.serverFailure, loadingThrottled = Code.loadingThrottled
  public static let placemarkNotFound = Code.placemarkNotFound, directionsNotFound = Code.directionsNotFound, decodingFailed = Code.decodingFailed
}

public struct MKPointOfInterestCategory: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  private init(_ name: String) { rawValue = "MKPOICategory" + name }
  public static let airport = Self("Airport"), amusementPark = Self("AmusementPark"), aquarium = Self("Aquarium"), atm = Self("ATM"), bakery = Self("Bakery")
  public static let bank = Self("Bank"), beach = Self("Beach"), brewery = Self("Brewery"), cafe = Self("Cafe"), campground = Self("Campground")
  public static let carRental = Self("CarRental"), evCharger = Self("EVCharger"), fireStation = Self("FireStation"), fitnessCenter = Self("FitnessCenter")
  public static let foodMarket = Self("FoodMarket"), gasStation = Self("GasStation"), hospital = Self("Hospital"), hotel = Self("Hotel"), laundry = Self("Laundry")
  public static let library = Self("Library"), marina = Self("Marina"), movieTheater = Self("MovieTheater"), museum = Self("Museum"), nationalPark = Self("NationalPark")
  public static let nightlife = Self("Nightlife"), park = Self("Park"), parking = Self("Parking"), pharmacy = Self("Pharmacy"), police = Self("Police")
  public static let postOffice = Self("PostOffice"), publicTransport = Self("PublicTransport"), restaurant = Self("Restaurant"), restroom = Self("Restroom")
  public static let school = Self("School"), stadium = Self("Stadium"), store = Self("Store"), theater = Self("Theater"), university = Self("University")
  public static let winery = Self("Winery"), zoo = Self("Zoo")
}
public final class MKPointOfInterestFilter: NSObject, @unchecked Sendable {
  private let listed: Set<MKPointOfInterestCategory>, includes: Bool
  public init(including categories: [MKPointOfInterestCategory]) { listed = Set(categories); includes = true }
  public init(excluding categories: [MKPointOfInterestCategory]) { listed = Set(categories); includes = false }
  public func includes(_ category: MKPointOfInterestCategory) -> Bool { listed.contains(category) == includes }
  public func excludes(_ category: MKPointOfInterestCategory) -> Bool { !includes(category) }
  /// Tells the drawing which places to show.
  func fill(_ scene: inout Scene) {
    let names = Set(listed.map { String($0.rawValue.dropFirst("MKPOICategory".count)) })
    if includes { scene.categories = names } else { scene.excluded = names }
  }
  public static let includingAll = MKPointOfInterestFilter(excluding: []), excludingAll = MKPointOfInterestFilter(including: [])
}

open class MKPlacemark: CLPlacemark, MKAnnotation, @unchecked Sendable {
  public let coordinate: CLLocationCoordinate2D
  open var countryCode: String? { isoCountryCode }
  open var title: String? { name }
  public init(coordinate: CLLocationCoordinate2D) {
    self.coordinate = coordinate
    super.init(location: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude))
  }
  public convenience init(coordinate: CLLocationCoordinate2D, addressDictionary: [String: Any]?) { self.init(coordinate: coordinate) }
  public override init(placemark: CLPlacemark) {
    coordinate = placemark.location?.coordinate ?? .init()
    super.init(placemark: placemark)
  }
}

public let MKLaunchOptionsDirectionsModeKey = "MKLaunchOptionsDirectionsMode", MKLaunchOptionsMapTypeKey = "MKLaunchOptionsMapType"
public let MKLaunchOptionsShowsTrafficKey = "MKLaunchOptionsShowsTraffic", MKLaunchOptionsMapCenterKey = "MKLaunchOptionsMapCenter"
public let MKLaunchOptionsMapSpanKey = "MKLaunchOptionsMapSpan", MKLaunchOptionsDirectionsModeDefault = "MKLaunchOptionsDirectionsModeDefault"
public let MKLaunchOptionsDirectionsModeDriving = "MKLaunchOptionsDirectionsModeDriving"
public let MKLaunchOptionsDirectionsModeWalking = "MKLaunchOptionsDirectionsModeWalking"
public let MKLaunchOptionsDirectionsModeTransit = "MKLaunchOptionsDirectionsModeTransit"

public final class MKMapItem: NSObject, @unchecked Sendable {
  public let placemark: MKPlacemark, isCurrentLocation: Bool
  public var name: String?, phoneNumber: String?, url: URL?, timeZone: TimeZone?, pointOfInterestCategory: MKPointOfInterestCategory?
  public init(placemark: MKPlacemark) { self.placemark = placemark; isCurrentLocation = false; name = placemark.name }
  private init(current: MKPlacemark) { placemark = current; isCurrentLocation = true; name = "Current Location" }
  public static func forCurrentLocation() -> MKMapItem { MKMapItem(current: MKPlacemark(coordinate: CLLocationManager().location?.coordinate ?? kCLLocationCoordinate2DInvalid)) }
  /// There is no Maps app to open.
  @discardableResult public func openInMaps(launchOptions: [String: Any]? = nil) -> Bool { false }
  @discardableResult public static func openMaps(with items: [MKMapItem], launchOptions: [String: Any]? = nil) -> Bool { false }
}

public final class MKLocalSearch: NSObject, @unchecked Sendable {
  public struct ResultType: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let address = ResultType(rawValue: 1), pointOfInterest = ResultType(rawValue: 2), physicalFeature = ResultType(rawValue: 4)
  }
  public final class Request: NSObject, @unchecked Sendable {
    public var naturalLanguageQuery: String?, region = MKCoordinateRegion(MKMapRect.world), resultTypes: ResultType = [.address, .pointOfInterest]
    public var pointOfInterestFilter: MKPointOfInterestFilter?
    public override init() {}
    public init(naturalLanguageQuery: String) { self.naturalLanguageQuery = naturalLanguageQuery }
    public init(naturalLanguageQuery: String, region: MKCoordinateRegion) { self.naturalLanguageQuery = naturalLanguageQuery; self.region = region }
    public init(completion: MKLocalSearchCompletion) { naturalLanguageQuery = completion.title }
  }
  public final class Response: NSObject, @unchecked Sendable {
    public let mapItems: [MKMapItem] = [], boundingRegion = MKCoordinateRegion()
    override init() {}
  }
  public typealias CompletionHandler = (Response?, (any Error)?) -> Void
  public private(set) var isSearching = false
  public init(request: Request) {}
  public func start() async throws -> Response { throw MKError(.serverFailure) }
  public func start(completionHandler: @escaping CompletionHandler) {
    nonisolated(unsafe) let handler = completionHandler
    DispatchQueue.main.async { handler(nil, MKError(.serverFailure)) }
  }
  public func cancel() {}
}

public final class MKLocalSearchCompletion: NSObject, @unchecked Sendable {
  public let title: String, subtitle: String, titleHighlightRanges: [NSValue] = [], subtitleHighlightRanges: [NSValue] = []
  init(title: String, subtitle: String) { self.title = title; self.subtitle = subtitle }
  public func value(forKey key: String) -> Any? { nil }
}
public protocol MKLocalSearchCompleterDelegate: AnyObject {
  func completerDidUpdateResults(_ completer: MKLocalSearchCompleter)
  func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error)
}
extension MKLocalSearchCompleterDelegate {
  public func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {}
  public func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error) {}
}
public final class MKLocalSearchCompleter: NSObject, @unchecked Sendable {
  public struct ResultType: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let address = ResultType(rawValue: 1), pointOfInterest = ResultType(rawValue: 2), query = ResultType(rawValue: 4), physicalFeature = ResultType(rawValue: 8)
  }
  public weak var delegate: (any MKLocalSearchCompleterDelegate)?
  public var region = MKCoordinateRegion(MKMapRect.world), resultTypes: ResultType = [.address, .pointOfInterest, .query], pointOfInterestFilter: MKPointOfInterestFilter?
  public let results: [MKLocalSearchCompletion] = []
  public private(set) var isSearching = false
  public var queryFragment = "" {
    didSet {
      guard !queryFragment.isEmpty else { return }
      DispatchQueue.main.async { self.delegate?.completer(self, didFailWithError: MKError(.serverFailure)) }
    }
  }
  public override init() {}
  public func cancel() {}
}

public struct MKDirectionsTransportType: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let automobile = Self(rawValue: 1), walking = Self(rawValue: 2), transit = Self(rawValue: 4), cycling = Self(rawValue: 8), any = Self(rawValue: 0x0FFF_FFFF)
}
public final class MKRoute: NSObject, @unchecked Sendable {
  public final class Step: NSObject, @unchecked Sendable {
    public let instructions = "", notice: String? = nil, polyline = MKPolyline(), distance: CLLocationDistance = 0, transportType = MKDirectionsTransportType.automobile
    override init() {}
  }
  public let name = "", advisoryNotices: [String] = [], distance: CLLocationDistance = 0, expectedTravelTime: TimeInterval = 0
  public let transportType = MKDirectionsTransportType.automobile, polyline = MKPolyline(), steps: [Step] = []
  override init() {}
}
public final class MKDirections: NSObject, @unchecked Sendable {
  public final class Request: NSObject, @unchecked Sendable {
    public var source: MKMapItem?, destination: MKMapItem?, transportType = MKDirectionsTransportType.any
    public var requestsAlternateRoutes = false, departureDate: Date?, arrivalDate: Date?
    public override init() {}
  }
  public final class Response: NSObject, @unchecked Sendable {
    public let source: MKMapItem, destination: MKMapItem, routes: [MKRoute] = []
    init(source: MKMapItem, destination: MKMapItem) { self.source = source; self.destination = destination }
  }
  public final class ETAResponse: NSObject, @unchecked Sendable {
    public let expectedTravelTime: TimeInterval = 0, distance: CLLocationDistance = 0
    override init() {}
  }
  public let isCalculating = false
  public init(request: Request) {}
  public func calculate() async throws -> Response { throw MKError(.directionsNotFound) }
  public func calculateETA() async throws -> ETAResponse { throw MKError(.directionsNotFound) }
  public func calculate(completionHandler: @escaping (Response?, (any Error)?) -> Void) {
    nonisolated(unsafe) let handler = completionHandler
    DispatchQueue.main.async { handler(nil, MKError(.directionsNotFound)) }
  }
  public func cancel() {}
}

public final class MKLookAroundScene: NSObject, @unchecked Sendable { override init() {} }
/// There are no street pictures, so there is never a scene.
public final class MKLookAroundSceneRequest: NSObject, @unchecked Sendable {
  public let coordinate: CLLocationCoordinate2D?
  public init(coordinate: CLLocationCoordinate2D) { self.coordinate = coordinate }
  public init(mapItem: MKMapItem) { coordinate = mapItem.placemark.coordinate }
  public var scene: MKLookAroundScene? { get async throws { nil } }
  public func cancel() {}
}

open class MKDistanceFormatter: Formatter, @unchecked Sendable {
  public enum Units: UInt, Sendable { case `default`, metric, imperial, imperialWithYards }
  public enum DistanceUnitStyle: UInt, Sendable { case `default`, abbreviated, full }
  open var units = Units.default, unitStyle = DistanceUnitStyle.default, locale: Locale! = .current
  open func string(fromDistance distance: CLLocationDistance) -> String {
    let metric = units == .metric || (units == .default && locale.measurementSystem == .metric), full = unitStyle == .full
    func text(_ value: Double, _ short: String, _ long: String) -> String {
      let number = value.formatted(.number.precision(.fractionLength(0...(value < 10 ? 1 : 0))).locale(locale))
      return number + " " + (full ? long + (number == "1" ? "" : "s") : short)
    }
    if metric { return distance < 1000 ? text((distance / 10).rounded() * 10, "m", "meter") : text(distance / 1000, "km", "kilometer") }
    let feet = distance * 3.28084
    if feet >= 528 { return text(distance / 1609.344, "mi", "mile") }
    let round = (feet / 50).rounded() * 50
    return "\(Int(round)) " + (full ? "feet" : "ft")
  }
  open override func string(for object: Any?) -> String? { (object as? Double).map(string(fromDistance:)) }
}
public enum MKLookAroundBadgePosition: Int, Sendable { case topLeading, topTrailing, bottomTrailing }
