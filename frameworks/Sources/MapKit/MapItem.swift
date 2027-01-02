import Contacts
@_spi(MapKit) import CoreLocation
import Foundation
import UIKit
import _MapData

// Places with their names and addresses.

/*@objc(MKPlacemark)*/ /*@objcMembers*/ open class MKPlacemark: CLPlacemark, MKAnnotation, @unchecked Sendable {
  public let coordinate: CLLocationCoordinate2D
  open var countryCode: String? { isoCountryCode }
  open var title: String? { name }
  open var subtitle: String? { nil }
  init(_ place: Place) { coordinate = .init(latitude: place.latitude, longitude: place.longitude); super.init(place: place) }
  private static func place(_ at: CLLocationCoordinate2D) -> Place { var place = Place(); place.latitude = at.latitude; place.longitude = at.longitude; return place }
  public init(coordinate: CLLocationCoordinate2D) { self.coordinate = coordinate; super.init(place: Self.place(coordinate)) }
  public convenience init(coordinate: CLLocationCoordinate2D, postalAddress address: CNPostalAddress) {
    self.init(coordinate: coordinate, addressDictionary: ["Street": address.street, "City": address.city, "State": address.state, "ZIP": address.postalCode, "Country": address.country, "CountryCode": address.isoCountryCode, "SubLocality": address.subLocality])
  }
  public init(coordinate: CLLocationCoordinate2D, addressDictionary: [String: Any]?) {
    self.coordinate = coordinate
    var place = Self.place(coordinate)
    func text(_ key: String) -> String { addressDictionary?[key] as? String ?? "" }
    place.street = text("Street"); place.city = text("City"); place.region = text("State"); place.postcode = text("ZIP"); place.neighborhood = text("SubLocality")
    place.country = text("CountryCode").uppercased(); place.name = text("Name").isEmpty ? place.street : text("Name")
    place.sort = place.street.isEmpty ? .point : .address
    super.init(place: place)
  }
  public override init(placemark: CLPlacemark) {
    coordinate = placemark.location?.coordinate ?? .init()
    super.init(placemark: placemark)
  }
}

public let MKLaunchOptionsDirectionsModeKey = "MKLaunchOptionsDirectionsMode", MKLaunchOptionsMapTypeKey = "MKLaunchOptionsMapType"
public let MKLaunchOptionsShowsTrafficKey = "MKLaunchOptionsShowsTraffic", MKLaunchOptionsMapCenterKey = "MKLaunchOptionsMapCenter"
public let MKLaunchOptionsMapSpanKey = "MKLaunchOptionsMapSpan", MKLaunchOptionsDirectionsModeDefault = "MKLaunchOptionsDirectionsModeDefault"
public let MKLaunchOptionsDirectionsModeDriving = "MKLaunchOptionsDirectionsModeDriving", MKLaunchOptionsCameraKey = "MKLaunchOptionsCameraKey"
public let MKLaunchOptionsDirectionsModeWalking = "MKLaunchOptionsDirectionsModeWalking", MKLaunchOptionsDirectionsModeCycling = "MKLaunchOptionsDirectionsModeCycling"
public let MKLaunchOptionsDirectionsModeTransit = "MKLaunchOptionsDirectionsModeTransit"
public let MKMapItemTypeIdentifier = "com.apple.mapkit.map-item"

/*@objc(MKMapItem)*/ /*@objcMembers*/ public final class MKMapItem: NSObject, @unchecked Sendable {
  public struct Identifier: RawRepresentable, Hashable, Codable, Sendable {
    public let rawValue: String
    public init?(rawValue: String) { guard Self.read(rawValue) != nil else { return nil }; self.rawValue = rawValue }
    /// There is no list of all places to look in, so the place itself is in the text.
    init(_ place: Place) {
      let text = [String(place.latitude), String(place.longitude), place.name, place.category].joined(separator: "\t")
      rawValue = "I" + Data(text.utf8).base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }
    static func read(_ text: String) -> Place? {
      var code = text.dropFirst().replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
      code += String(repeating: "=", count: (4 - code.count % 4) % 4)
      let parts = Data(base64Encoded: code).map { String(decoding: $0, as: UTF8.self).components(separatedBy: "\t") } ?? []
      guard parts.count == 4, let latitude = Double(parts[0]), let longitude = Double(parts[1]) else { return nil }
      var place = Place(); place.latitude = latitude; place.longitude = longitude; place.name = parts[2]; place.category = parts[3]
      return place
    }
  }
  public let placemark: MKPlacemark, isCurrentLocation: Bool
  public var name: String?, phoneNumber: String?, url: URL?, timeZone: TimeZone?, pointOfInterestCategory: MKPointOfInterestCategory?
  public private(set) var address: MKAddress?
  public var identifier: Identifier? { placemark.place.name.isEmpty || isCurrentLocation ? nil : Identifier(placemark.place) }
  public var alternateIdentifiers: Set<Identifier> { [] }
  public var location: CLLocation { placemark.location ?? CLLocation(latitude: placemark.coordinate.latitude, longitude: placemark.coordinate.longitude) }
  public var addressRepresentations: MKAddressRepresentations? { placemark.place.city.isEmpty && placemark.place.country.isEmpty ? nil : MKAddressRepresentations(placemark.place) }

  public init(placemark: MKPlacemark) { self.placemark = placemark; isCurrentLocation = false; name = placemark.name; timeZone = placemark.timeZone; address = MKAddress(placemark.place) }
  public init(location: CLLocation, address: MKAddress?) { placemark = MKPlacemark(coordinate: location.coordinate); isCurrentLocation = false; self.address = address; name = address?.shortAddress ?? address?.fullAddress }
  convenience init(place: Place) {
    self.init(placemark: MKPlacemark(place))
    phoneNumber = place.phone.isEmpty ? nil : place.phone; url = place.web.isEmpty ? nil : URL(string: place.web)
    pointOfInterestCategory = place.category.isEmpty ? nil : MKPointOfInterestCategory(rawValue: "MKPOICategory" + place.category)
  }
  private init(current: MKPlacemark) { placemark = current; isCurrentLocation = true; name = "Current Location" }
  public static func forCurrentLocation() -> MKMapItem { MKMapItem(current: MKPlacemark(coordinate: CLLocationManager().location?.coordinate ?? kCLLocationCoordinate2DInvalid)) }
  /// There is no Maps app to open.
  @discardableResult public func openInMaps(launchOptions: [String: Any]? = nil) -> Bool { false }
  @discardableResult public static func openMaps(with items: [MKMapItem], launchOptions: [String: Any]? = nil) -> Bool { false }
  public override var description: String { "<MKMapItem: \(name ?? "") \(placemark.description)>" }
}

/// Finds a place again from its kept identifier.
/*@objc(MKMapItemRequest)*/ /*@objcMembers*/ public final class MKMapItemRequest: NSObject, @unchecked Sendable {
  public let mapItemIdentifier: MKMapItem.Identifier?
  private let lookup = Lookup()
  public var isLoading: Bool { lookup.isRunning }
  public private(set) var isCancelled = false
  public init(mapItemIdentifier identifier: MKMapItem.Identifier) { mapItemIdentifier = identifier; mapFeatureAnnotation = nil }
  public let mapFeatureAnnotation: MKMapFeatureAnnotation?
  @preconcurrency @MainActor public init(mapFeatureAnnotation annotation: MKMapFeatureAnnotation) { mapItemIdentifier = annotation.spot.identifier; mapFeatureAnnotation = annotation }
  @_spi(SwiftUI) public init(spot: Spot) { mapItemIdentifier = spot.identifier; mapFeatureAnnotation = nil }
  public func getMapItem(completionHandler: @escaping (MKMapItem?, (any Error)?) -> Void) {
    let known = mapItemIdentifier.flatMap { MKMapItem.Identifier.read($0.rawValue) }
    lookup.run { () -> Place in
      guard let known else { throw MapFailure.notFound }
      var question = Places.Question()
      question.text = known.name; question.look(around: (known.latitude, known.longitude), meters: 100)
      return (try? Places.search(question))?.first { $0.name == known.name && World.distance($0.at, known.at) < 100 } ?? known
    } _: { result in
      switch result {
      case .success(let place)?: completionHandler(MKMapItem(place: place), nil)
      case .failure(let error)?: completionHandler(nil, MKError(error, missing: .placemarkNotFound))
      case nil: completionHandler(nil, MKError(.unknown))
      }
    }
  }
  public var mapItem: MKMapItem { get async throws { try await withCheckedThrowingContinuation { next in getMapItem { next.resume(with: $0.map { .success($0) } ?? .failure($1 ?? MKError(.unknown))) } } } }
  public func cancel() { isCancelled = true; lookup.cancel() }
}

// MARK: The map's own places

public struct MKMapFeatureOptions: OptionSet, Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let pointsOfInterest = Self(rawValue: 1), territories = Self(rawValue: 2), physicalFeatures = Self(rawValue: 4)
}
/*@objc(MKIconStyle)*/ /*@objcMembers*/ @preconcurrency @MainActor public final class MKIconStyle: NSObject {
  public let backgroundColor: UIColor, image: UIImage
  init(_ spot: Spot) {
    let c = spot.color
    backgroundColor = UIColor(red: CGFloat(c >> 16 & 255) / 255, green: CGFloat(c >> 8 & 255) / 255, blue: CGFloat(c & 255) / 255, alpha: 1); image = UIImage(systemName: spot.symbol) ?? UIImage()
  }
}
/*@objc(MKMapFeatureAnnotation)*/ /*@objcMembers*/ @preconcurrency @MainActor public final class MKMapFeatureAnnotation: NSObject, @preconcurrency MKAnnotation {
  public enum FeatureType: Int, Sendable { case pointOfInterest, territory, physicalFeature }
  let spot: Spot
  init(_ spot: Spot) { self.spot = spot; iconStyle = spot.kind == .pointOfInterest ? MKIconStyle(spot) : nil }
  public let iconStyle: MKIconStyle?
  public var coordinate: CLLocationCoordinate2D { spot.coordinate }
  public var title: String? { spot.name }
  public var subtitle: String? { nil }
  public var featureType: FeatureType { .init(rawValue: spot.kind.rawValue)! }
  public var pointOfInterestCategory: MKPointOfInterestCategory? { spot.pointOfInterestCategory }
}
extension Spot {
  var identifier: MKMapItem.Identifier { var place = Place(); place.name = name; place.category = category; place.latitude = latitude; place.longitude = longitude; return .init(place) }
}

// MARK: Addresses, as of iOS 26

/*@objc(MKAddress)*/ /*@objcMembers*/ public final class MKAddress: NSObject, @unchecked Sendable {
  public let fullAddress: String, shortAddress: String?
  public init?(fullAddress: String, shortAddress: String?) { guard !fullAddress.isEmpty else { return nil }; self.fullAddress = fullAddress; self.shortAddress = shortAddress }
  convenience init?(_ place: Place) { self.init(fullAddress: MKAddressRepresentations(place).fullAddress(includingRegion: true, singleLine: true) ?? "", shortAddress: [place.address, place.city].filter { !$0.isEmpty }.joined(separator: ", ")) }
}
/*@objc(MKAddressRepresentations)*/ /*@objcMembers*/ public final class MKAddressRepresentations: NSObject, @unchecked Sendable {
  public enum ContextStyle: Int, Sendable { case automatic, short, full }
  private let place: Place
  init(_ place: Place) { self.place = place }
  public var cityName: String? { place.city.isEmpty ? nil : place.city }
  public var regionName: String? { place.country.isEmpty ? nil : place.countryName }
  public var region: Locale.Region? { place.country.isEmpty ? nil : Locale.Region(place.country) }
  public var cityWithContext: String? { cityWithContext(.automatic) }
  public func cityWithContext(_ style: ContextStyle) -> String? {
    guard let cityName else { return nil }
    let isHome = place.country == Locale.current.region?.identifier
    return [cityName, place.region == cityName ? "" : place.region, style == .full || style == .automatic && !isHome ? place.countryName : ""].filter { !$0.isEmpty }.joined(separator: ", ")
  }
  public func fullAddress(includingRegion: Bool, singleLine: Bool) -> String? {
    let isNumberLast = ["US", "CA", "GB", "AU", "NZ", "IE", "IN"].contains(place.country), region = place.region == place.city ? "" : place.region
    let city = isNumberLast ? [place.city, [region, place.postcode].filter { !$0.isEmpty }.joined(separator: " ")].filter { !$0.isEmpty }.joined(separator: ", ") : [place.postcode, place.city].filter { !$0.isEmpty }.joined(separator: " ")
    let lines = [place.address, city, includingRegion ? place.countryName : ""].filter { !$0.isEmpty }
    return lines.isEmpty ? nil : lines.joined(separator: singleLine ? ", " : "\n")
  }
}

/// The two questions of CLGeocoder, with map items for answers.
/*@objc(MKGeocodingRequest)*/ /*@objcMembers*/ public final class MKGeocodingRequest: NSObject, @unchecked Sendable {
  public let addressString: String
  public var region: MKCoordinateRegion?, preferredLocale: Locale?
  private let geocoder = CLGeocoder()
  public private(set) var isCancelled = false
  public var isLoading: Bool { geocoder.isGeocoding }
  public init?(addressString: String) { guard !addressString.isEmpty else { return nil }; self.addressString = addressString }
  public func getMapItems(completionHandler: @escaping ([MKMapItem]?, (any Error)?) -> Void) {
    let area = region.map { CLCircularRegion(center: $0.center, radius: $0.span.latitudeDelta * 55_500, identifier: "") }
    geocoder.geocodeAddressString(addressString, in: area) { completionHandler($0?.map { MKMapItem(place: $0.place) }, $1.map(MKError.init(geocoding:))) }
  }
  public var mapItems: [MKMapItem] { get async throws { try await withCheckedThrowingContinuation { next in getMapItems { next.resume(with: $0.map { .success($0) } ?? .failure($1 ?? MKError(.unknown))) } } } }
  public func cancel() { isCancelled = true; geocoder.cancelGeocode() }
}
/*@objc(MKReverseGeocodingRequest)*/ /*@objcMembers*/ public final class MKReverseGeocodingRequest: NSObject, @unchecked Sendable {
  public let location: CLLocation
  public var preferredLocale: Locale?
  private let geocoder = CLGeocoder()
  public private(set) var isCancelled = false
  public var isLoading: Bool { geocoder.isGeocoding }
  public init?(location: CLLocation) { guard CLLocationCoordinate2DIsValid(location.coordinate) else { return nil }; self.location = location }
  public func getMapItems(completionHandler: @escaping ([MKMapItem]?, (any Error)?) -> Void) {
    geocoder.reverseGeocodeLocation(location) { completionHandler($0?.map { MKMapItem(place: $0.place) }, $1.map(MKError.init(geocoding:))) }
  }
  public var mapItems: [MKMapItem] { get async throws { try await withCheckedThrowingContinuation { next in getMapItems { next.resume(with: $0.map { .success($0) } ?? .failure($1 ?? MKError(.unknown))) } } } }
  public func cancel() { isCancelled = true; geocoder.cancelGeocode() }
}
extension MKError {
  init(geocoding error: any Error) { self.init((error as? CLError)?.code == .geocodeFoundNoResult ? .placemarkNotFound : (error as? CLError)?.code == .geocodeCanceled ? .unknown : .serverFailure) }
}
