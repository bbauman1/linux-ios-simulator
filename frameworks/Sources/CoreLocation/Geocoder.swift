import Foundation
@_spi(MapKit) import _MapData

// What is where. The answers come from the map: see Sources/_MapData/Places.swift.

/*@objc(CLPlacemark)*/ /*@objcMembers*/ open class CLPlacemark: NSObject, @unchecked Sendable {
  @_spi(MapKit) public let place: Place
  public let location: CLLocation?
  public init(placemark: CLPlacemark) { place = placemark.place; location = placemark.location }
  @_spi(MapKit) public init(place: Place, location: CLLocation? = nil) {
    self.place = place
    self.location = location ?? CLLocation(latitude: place.latitude, longitude: place.longitude)
  }
  private func text(_ text: String) -> String? { text.isEmpty ? nil : text }
  open var region: CLRegion? {
    guard let center = location?.coordinate else { return nil }
    let radius = place.sort == .area ? 10_000.0 : 100
    return CLCircularRegion(center: center, radius: radius, identifier: String(format: "<%+.8f,%+.8f> radius %.2f", center.latitude, center.longitude, radius))
  }
  open var timeZone: TimeZone? { TimeZone(identifier: place.timeZone.isEmpty ? "-" : place.timeZone) }
  open var name: String? { text(place.name) }
  open var thoroughfare: String? { text(place.street) }
  open var subThoroughfare: String? { text(place.number) }
  open var locality: String? { text(place.city) }
  open var subLocality: String? { text(place.neighborhood) }
  open var administrativeArea: String? { text(place.region) }
  open var subAdministrativeArea: String? { nil }
  open var postalCode: String? { text(place.postcode) }
  /*@objc(ISOcountryCode)*/ open var isoCountryCode: String? { text(place.country) }
  open var country: String? { text(place.countryName) }
  open var inlandWater: String? { nil }
  open var ocean: String? { text(place.ocean) }
  open var areasOfInterest: [String]? { place.sort == .point ? text(place.name).map { [$0] } : nil }
  open override var description: String {
    let line = [place.name, place.address == place.name ? "" : place.address, place.city == place.name ? "" : place.city, [place.region, place.postcode].filter { !$0.isEmpty }.joined(separator: " "), place.countryName]
    let at = location.map { String(format: " @ <%+.8f,%+.8f> +/- %.2fm", $0.coordinate.latitude, $0.coordinate.longitude, place.sort == .area ? 10_000.0 : 100) } ?? ""
    return line.filter { !$0.isEmpty }.joined(separator: ", ") + at
  }
}

public typealias CLGeocodeCompletionHandler = ([CLPlacemark]?, (any Error)?) -> Void
/*@objc(CLGeocoder)*/ /*@objcMembers*/ open class CLGeocoder: NSObject, @unchecked Sendable {
  public typealias CompletionHandler = ([CLPlacemark]?, (any Error)?) -> Void
  private let lookup = Lookup()
  open var isGeocoding: Bool { lookup.isRunning }
  open func cancelGeocode() { lookup.cancel() }

  private func answer(_ done: @escaping CompletionHandler, _ work: @escaping () throws -> [CLPlacemark]) {
    lookup.run(work) { result in
      switch result {
      case .success(let found)?: found.isEmpty ? done(nil, CLError(.geocodeFoundNoResult)) : done(found, nil)
      case .failure(let error)?: done(nil, CLError(error as? MapFailure == .notFound ? .geocodeFoundNoResult : .network))
      case nil: done(nil, CLError(.geocodeCanceled))
      }
    }
  }
  open func reverseGeocodeLocation(_ location: CLLocation, completionHandler: @escaping CompletionHandler) { reverseGeocodeLocation(location, preferredLocale: nil, completionHandler: completionHandler) }
  open func reverseGeocodeLocation(_ location: CLLocation, preferredLocale: Locale?, completionHandler: @escaping CompletionHandler) {
    answer(completionHandler) {
      guard CLLocationCoordinate2DIsValid(location.coordinate) else { return [] }
      return try Places.at(location.coordinate.latitude, location.coordinate.longitude).map { [CLPlacemark(place: $0, location: location)] } ?? []
    }
  }
  /*@nonobjc*/ open func reverseGeocodeLocation(_ location: CLLocation, preferredLocale: Locale? = nil) async throws -> [CLPlacemark] {
    try await wait { self.reverseGeocodeLocation(location, preferredLocale: preferredLocale, completionHandler: $0) }
  }
  open func geocodeAddressString(_ addressString: String, completionHandler: @escaping CompletionHandler) { geocodeAddressString(addressString, in: nil, completionHandler: completionHandler) }
  /*@objc(geocodeAddressString:inRegion:completionHandler:)*/ open func geocodeAddressString(_ addressString: String, in region: CLRegion?, completionHandler: @escaping CompletionHandler) { geocodeAddressString(addressString, in: region, preferredLocale: nil, completionHandler: completionHandler) }
  /*@objc(geocodeAddressString:inRegion:preferredLocale:completionHandler:)*/ open func geocodeAddressString(_ addressString: String, in region: CLRegion?, preferredLocale: Locale?, completionHandler: @escaping CompletionHandler) {
    let area = region as? CLCircularRegion, center = area?.center ?? CLLocationManager().location?.coordinate
    answer(completionHandler) {
      guard !addressString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }
      var question = Places.Question()
      question.text = addressString; question.limit = 1
      question.look(around: center.map { ($0.latitude, $0.longitude) }, meters: area?.radius ?? 0)
      return try Places.search(question).map { CLPlacemark(place: $0) }
    }
  }
  /*@nonobjc*/ open func geocodeAddressString(_ addressString: String, in region: CLRegion? = nil, preferredLocale: Locale? = nil) async throws -> [CLPlacemark] {
    try await wait { self.geocodeAddressString(addressString, in: region, preferredLocale: preferredLocale, completionHandler: $0) }
  }
  private func wait(_ start: (@escaping CompletionHandler) -> Void) async throws -> [CLPlacemark] {
    try await withCheckedThrowingContinuation { next in
      start { found, error in nonisolated(unsafe) let found = found; next.resume(with: found.map { .success($0) } ?? .failure(error ?? CLError(.network))) }
    }
  }
}
