import Contacts
@_spi(MapKit) import CoreLocation
import Foundation
import _MapData

// Searches. Sources/_MapData/Places.swift finds the places, on this machine and in the tiles of the map.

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
  public static let animalService = Self("AnimalService"), automotiveRepair = Self("AutomotiveRepair"), baseball = Self("Baseball"), basketball = Self("Basketball"), beauty = Self("Beauty")
  public static let bowling = Self("Bowling"), castle = Self("Castle"), conventionCenter = Self("ConventionCenter"), distillery = Self("Distillery"), fairground = Self("Fairground")
  public static let fishing = Self("Fishing"), fortress = Self("Fortress"), golf = Self("Golf"), goKart = Self("GoKart"), hiking = Self("Hiking"), kayaking = Self("Kayaking")
  public static let landmark = Self("Landmark"), mailbox = Self("Mailbox"), miniGolf = Self("MiniGolf"), musicVenue = Self("MusicVenue"), nationalMonument = Self("NationalMonument")
  public static let planetarium = Self("Planetarium"), rockClimbing = Self("RockClimbing"), rvPark = Self("RVPark"), skatePark = Self("SkatePark"), skating = Self("Skating"), skiing = Self("Skiing")
  public static let soccer = Self("Soccer"), spa = Self("Spa"), surfing = Self("Surfing"), swimming = Self("Swimming"), tennis = Self("Tennis"), volleyball = Self("Volleyball")
}
/*@objc(MKPointOfInterestFilter)*/ /*@objcMembers*/ public final class MKPointOfInterestFilter: NSObject, @unchecked Sendable {
  private let listed: Set<MKPointOfInterestCategory>, includes: Bool
  public init(including categories: [MKPointOfInterestCategory]) { listed = Set(categories); includes = true }
  public init(excluding categories: [MKPointOfInterestCategory]) { listed = Set(categories); includes = false }
  public func includes(_ category: MKPointOfInterestCategory) -> Bool { listed.contains(category) == includes }
  public func excludes(_ category: MKPointOfInterestCategory) -> Bool { !includes(category) }
  private var names: Set<String> { Set(listed.map { String($0.rawValue.dropFirst("MKPOICategory".count)) }) }
  /// Tells the drawing which places to show.
  func fill(_ scene: inout Scene) { if includes { scene.categories = names } else { scene.excluded = names } }
  func fill(_ question: inout Places.Question) { if includes { question.categories = names } else { question.excluded = names } }
  public static let includingAll = MKPointOfInterestFilter(excluding: []), excludingAll = MKPointOfInterestFilter(including: [])
}

/// Which parts of an address a search looks for: towns, but no streets, for example.
/*@objc(MKAddressFilter)*/ /*@objcMembers*/ public final class MKAddressFilter: NSObject, @unchecked Sendable {
  public struct Options: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let country = Options(rawValue: 1), administrativeArea = Options(rawValue: 2), subAdministrativeArea = Options(rawValue: 4)
    public static let locality = Options(rawValue: 8), subLocality = Options(rawValue: 16), postalCode = Options(rawValue: 32)
  }
  private static let every: Options = [.country, .administrativeArea, .subAdministrativeArea, .locality, .subLocality, .postalCode]
  private let listed: Options, isExcluding: Bool
  public init(including options: Options) { listed = options; isExcluding = false }
  public init(excluding options: Options) { listed = options; isExcluding = true }
  public func includes(_ options: Options) -> Bool { isExcluding ? listed.isDisjoint(with: options) : listed.isSuperset(of: options) }
  public func excludes(_ options: Options) -> Bool { !includes(options) }
  public static let includingAll = MKAddressFilter(excluding: []), excludingAll = MKAddressFilter(including: [])
  public override func isEqual(_ object: Any?) -> Bool { (object as? MKAddressFilter).map { $0.listed == listed && $0.isExcluding == isExcluding } ?? false }
  public override var hash: Int { listed.rawValue.hashValue ^ isExcluding.hashValue }
  /// Streets and houses have no option of their own, so only a filter that names what to leave out lets them through.
  func allows(_ place: Place) -> Bool {
    switch place.sort {
    case .point: true
    case .address: isExcluding && listed != Self.every
    case .area: includes(place.city.isEmpty ? place.region.isEmpty ? .country : .administrativeArea : .locality)
    }
  }
}

extension MKError {
  /// What went wrong with a question about the map.
  init(_ error: any Error, missing: Code) { self = error as? MKError ?? MKError(error as? MapFailure == .notFound ? missing : .serverFailure) }
}
extension Places.Question {
  init(_ text: String, _ region: MKCoordinateRegion, _ filter: MKPointOfInterestFilter?) {
    self.init()
    self.text = text
    filter?.fill(&self)
    // Without a region, the search is around the person.
    if region.span.longitudeDelta > 300 { look(around: CLLocationManager().location.map { ($0.coordinate.latitude, $0.coordinate.longitude) }, meters: 0) }
    else { look(around: (region.center.latitude, region.center.longitude), meters: max(region.span.latitudeDelta * 111_000, region.span.longitudeDelta * 111_000 * cos(region.center.latitude * .pi / 180)) / 2) }
  }
}

/*@objc(MKLocalPointsOfInterestRequest)*/ /*@objcMembers*/ public final class MKLocalPointsOfInterestRequest: NSObject, NSCopying, @unchecked Sendable {
  public static let maxRadius: CLLocationDistance = 25_000
  public let coordinate: CLLocationCoordinate2D, radius: CLLocationDistance, region: MKCoordinateRegion
  public var pointOfInterestFilter: MKPointOfInterestFilter?
  public init(center: CLLocationCoordinate2D, radius: CLLocationDistance) { coordinate = center; self.radius = min(radius, Self.maxRadius); region = MKCoordinateRegion(center: center, latitudinalMeters: self.radius * 2, longitudinalMeters: self.radius * 2) }
  public init(coordinateRegion: MKCoordinateRegion) { coordinate = coordinateRegion.center; radius = min(coordinateRegion.span.latitudeDelta * 111_000 / 2, Self.maxRadius); region = coordinateRegion }
  public func copy(with zone: NSZone? = nil) -> Any { let copy = MKLocalPointsOfInterestRequest(coordinateRegion: region); copy.pointOfInterestFilter = pointOfInterestFilter; return copy }
}
/*@objc*/ public enum MKLocalSearchRegionPriority: Int, Sendable { case `default`, required }

/*@objc(MKLocalSearch)*/ /*@objcMembers*/ public final class MKLocalSearch: NSObject, @unchecked Sendable {
  public struct ResultType: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let address = ResultType(rawValue: 1), pointOfInterest = ResultType(rawValue: 2), physicalFeature = ResultType(rawValue: 4)
  }
  /*@objc(MKLocalSearchRequest)*/ /*@objcMembers*/ public final class Request: NSObject, NSCopying, @unchecked Sendable {
    public var naturalLanguageQuery: String?, region = MKCoordinateRegion(MKMapRect.world), resultTypes: ResultType = [.address, .pointOfInterest]
    public var pointOfInterestFilter: MKPointOfInterestFilter?, addressFilter: MKAddressFilter?, regionPriority = MKLocalSearchRegionPriority.default
    var known: Place?
    public override init() {}
    public init(naturalLanguageQuery: String) { self.naturalLanguageQuery = naturalLanguageQuery }
    public init(naturalLanguageQuery: String, region: MKCoordinateRegion) { self.naturalLanguageQuery = naturalLanguageQuery; self.region = region }
    public init(completion: MKLocalSearchCompletion) {
      known = completion.place
      naturalLanguageQuery = completion.place == nil ? completion.title : [completion.title, completion.subtitle].filter { !$0.isEmpty }.joined(separator: ", ")
      if let region = completion.region { self.region = region }
    }
    public func copy(with zone: NSZone? = nil) -> Any {
      let copy = Request()
      copy.naturalLanguageQuery = naturalLanguageQuery; copy.region = region; copy.resultTypes = resultTypes; copy.pointOfInterestFilter = pointOfInterestFilter; copy.addressFilter = addressFilter; copy.regionPriority = regionPriority; copy.known = known
      return copy
    }
  }
  /*@objc(MKLocalSearchResponse)*/ /*@objcMembers*/ public final class Response: NSObject, @unchecked Sendable {
    public let mapItems: [MKMapItem], boundingRegion: MKCoordinateRegion
    init(_ items: [MKMapItem]) {
      mapItems = items
      var box = MKMapRect.around(items.map(\.placemark.coordinate))
      // A single place is not a region.
      let least = 1000 * MKMapPointsPerMeterAtLatitude(items.first?.placemark.coordinate.latitude ?? 0)
      box = box.insetBy(dx: min(0, (box.size.width - least) / 2), dy: min(0, (box.size.height - least) / 2))
      boundingRegion = items.isEmpty ? MKCoordinateRegion() : MKCoordinateRegion(box)
    }
  }
  public typealias CompletionHandler = (Response?, (any Error)?) -> Void
  private let lookup = Lookup(), question: () throws -> [Place]
  public var isSearching: Bool { lookup.isRunning }
  public init(request: Request) {
    let request = request.copy() as! Request, text = request.naturalLanguageQuery ?? ""
    question = {
      if let known = request.known { return [known] }
      guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw MapFailure.notFound }
      var question = Places.Question(text, request.region, request.pointOfInterestFilter)
      question.wantsAddresses = request.resultTypes.contains(.address); question.wantsPlaces = request.resultTypes.contains(.pointOfInterest)
      return try Places.search(question).filter { (request.regionPriority != .required || request.region.contains($0)) && request.addressFilter?.allows($0) != false }
    }
  }
  /*@objc(initWithPointsOfInterestRequest:)*/ public init(request: MKLocalPointsOfInterestRequest) {
    let request = request.copy() as! MKLocalPointsOfInterestRequest
    question = {
      var question = Places.Question("", request.region, request.pointOfInterestFilter)
      question.wantsAddresses = false
      return try Places.search(question).filter(request.region.contains)
    }
  }
  public func start(completionHandler: @escaping CompletionHandler) {
    guard !isSearching else { return }
    lookup.run(question) { result in
      switch result {
      case .success(let places)? where !places.isEmpty: completionHandler(Response(places.map(MKMapItem.init(place:))), nil)
      case .success?: completionHandler(nil, MKError(.placemarkNotFound))
      case .failure(let error)?: completionHandler(nil, MKError(error, missing: .placemarkNotFound))
      case nil: completionHandler(nil, MKError(.unknown))
      }
    }
  }
  /*@nonobjc*/ public func start() async throws -> Response {
    try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { next in start { next.resume(with: $0.map { .success($0) } ?? .failure($1 ?? MKError(.unknown))) } }
    } onCancel: { cancel() }
  }
  public func cancel() { lookup.cancel() }
}
extension MKCoordinateRegion {
  func contains(_ p: Place) -> Bool { abs(p.latitude - center.latitude) <= span.latitudeDelta / 2 && abs(remainder(p.longitude - center.longitude, 360)) <= span.longitudeDelta / 2 }
}

/*@objc(MKLocalSearchCompletion)*/ /*@objcMembers*/ public final class MKLocalSearchCompletion: NSObject, @unchecked Sendable {
  public let title: String, subtitle: String, titleHighlightRanges: [NSValue], subtitleHighlightRanges: [NSValue]
  let place: Place?, region: MKCoordinateRegion?
  init(title: String, subtitle: String, place: Place? = nil, region: MKCoordinateRegion? = nil, typed: String = "") {
    self.title = title; self.subtitle = subtitle; self.place = place; self.region = region
    func marks(_ text: String) -> [NSValue] {
      typed.split(whereSeparator: \.isWhitespace).compactMap { word in
        text.range(of: word, options: [.caseInsensitive, .diacriticInsensitive]).map { NSValue(range: NSRange($0, in: text)) }
      }
    }
    titleHighlightRanges = marks(title); subtitleHighlightRanges = titleHighlightRanges.isEmpty ? marks(subtitle) : []
  }
  /*override*/ public func value(forKey key: String) -> Any? { nil }
  public override func isEqual(_ object: Any?) -> Bool { (object as? MKLocalSearchCompletion).map { $0.title == title && $0.subtitle == subtitle } ?? false }
  public override var hash: Int { title.hashValue ^ subtitle.hashValue }
}
#if !SIM_OBJC_RUNTIME
public protocol MKLocalSearchCompleterDelegate: AnyObject {
  func completerDidUpdateResults(_ completer: MKLocalSearchCompleter)
  func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error)
}
extension MKLocalSearchCompleterDelegate {
  public func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {}
  public func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error) {}
}
#endif
/*@objc(MKLocalSearchCompleter)*/ /*@objcMembers*/ public final class MKLocalSearchCompleter: NSObject, @unchecked Sendable {
  public struct ResultType: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let address = ResultType(rawValue: 1), pointOfInterest = ResultType(rawValue: 2), query = ResultType(rawValue: 4), physicalFeature = ResultType(rawValue: 8)
  }
  @available(*, deprecated) /*@objc(MKSearchCompletionFilterType)*/ public enum FilterType: Int, Sendable { case locationsAndQueries, locationsOnly }
  public weak var delegate: (any MKLocalSearchCompleterDelegate)?
  public var region = MKCoordinateRegion(MKMapRect.world), resultTypes: ResultType = [.address, .pointOfInterest, .query], pointOfInterestFilter: MKPointOfInterestFilter?, addressFilter: MKAddressFilter?, regionPriority = MKLocalSearchRegionPriority.default
  @available(*, deprecated) public var filterType: FilterType { get { resultTypes.contains(.query) ? .locationsAndQueries : .locationsOnly } set { resultTypes = newValue == .locationsOnly ? [.address, .pointOfInterest] : [.address, .pointOfInterest, .query] } }
  public private(set) var results: [MKLocalSearchCompletion] = []
  private let lookup = Lookup()
  public var isSearching: Bool { lookup.isRunning }
  private var turn = 0
  public var queryFragment = "" { didSet { if queryFragment != oldValue { ask() } } }
  public override init() {}
  public func cancel() { turn += 1; lookup.cancel() }
  private func ask() {
    cancel()
    let text = queryFragment.trimmingCharacters(in: .whitespacesAndNewlines), now = turn, types = resultTypes, region = region, filter = pointOfInterestFilter, addresses = addressFilter, isRequired = regionPriority == .required
    guard !text.isEmpty else { results = []; return }
    // A little later, because the next letter often follows at once.
    lookup.run(after: 0.12) {
      var question = Places.Question(text, region, filter)
      question.wantsAddresses = types.contains(.address); question.wantsPlaces = types.contains(.pointOfInterest)
      return try Places.suggestions(question, wantsQueries: types.contains(.query)).filter { $0.place.map { (!isRequired || region.contains($0)) && addresses?.allows($0) != false } ?? true }
    } _: { [weak self] result in
      guard let self, turn == now else { return }
      switch result {
      case .success(let list)?:
        results = list.map { MKLocalSearchCompletion(title: $0.title, subtitle: $0.subtitle, place: $0.place, region: region.span.longitudeDelta > 300 ? nil : region, typed: text) }
        delegate?.completerDidUpdateResults(self)
      case .failure(let error)?: delegate?.completer(self, didFailWithError: MKError(error, missing: .placemarkNotFound))
      case nil: break
      }
    }
  }
}

// Names from before Swift 4.2, for targets that still build as Swift 4
@available(swift, obsoleted: 4.2, renamed: "MKLocalSearch.Request") public typealias MKLocalSearchRequest = MKLocalSearch.Request
@available(swift, obsoleted: 4.2, renamed: "MKLocalSearch.Response") public typealias MKLocalSearchResponse = MKLocalSearch.Response
@available(swift, obsoleted: 4.2, renamed: "MKDirections.Request") public typealias MKDirectionsRequest = MKDirections.Request
@available(swift, obsoleted: 4.2, renamed: "MKDirections.Response") public typealias MKDirectionsResponse = MKDirections.Response
