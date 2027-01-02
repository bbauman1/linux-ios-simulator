import Contacts
import CoreLocation
import MapKit

@MainActor final class Typing: NSObject, @preconcurrency MKLocalSearchCompleterDelegate {
  var next: CheckedContinuation<[String], Never>?
  func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) { next?.resume(returning: completer.results.map(\.title)); next = nil }
  func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error) { next?.resume(returning: ["\((error as? MKError)?.code == .serverFailure)"]); next = nil }
}
func code<T>(_ work: () async throws -> T) async -> MKError.Code? { do { _ = try await work(); return nil } catch { return (error as? MKError)?.code } }

@main struct MapSearchKitTests {
  @MainActor static func main() async throws {
    let answers = FileManager.default.temporaryDirectory.appendingPathComponent("answers-\(getpid()).json"); defer { try? FileManager.default.removeItem(at: answers) }
    setenv("SIM_MAPS", "none", 1); setenv("SIM_MAP_ANSWERS", answers.path, 1)
    try Data(#"""
    {"search": {"tea": [{"name": "Tea House", "latitude": 40, "longitude": -90, "street": "5 Main St", "city": "Springfield", "region": "IL", "postcode": "62701", "country": "US", "category": "Cafe", "phone": "+1 555 0100", "url": "https://example.com"}, {"name": "Tea Two", "latitude": 40.1, "longitude": -90.1}], "nothing": []},
     "routes": [{"to": [40, -90], "transport": "driving", "name": "Main St", "distance": 1200, "time": 300, "points": [[39.9, -90], [40, -90]], "steps": [{"instructions": "Turn left", "distance": 1200, "points": [[39.9, -90], [40, -90]]}]},
                {"to": [40, -90], "transport": "driving", "name": "Side St", "time": 400}]}
    """#.utf8).write(to: answers)
    // Search
    let request = MKLocalSearch.Request(naturalLanguageQuery: "Tea"), search = MKLocalSearch(request: request), response = try await search.start(), item = response.mapItems[0]
    same(response.mapItems.map(\.name), ["Tea House", "Tea Two"], "names"); same(item.pointOfInterestCategory, .cafe, "a kind"); same(item.phoneNumber, "+1 555 0100", "a phone"); same(item.url?.host, "example.com", "a page"); check(response.boundingRegion.span.latitudeDelta >= 0.1, "a region around them")
    same(item.placemark.title, "Tea House", "a title"); same([item.placemark.subThoroughfare, item.placemark.thoroughfare, item.placemark.locality, item.placemark.administrativeArea], ["5", "Main St", "Springfield", "IL"], "an address")
    same(item.placemark.postalAddress?.street, "5 Main St", "for Contacts"); same(item.addressRepresentations?.fullAddress(includingRegion: true, singleLine: true), "5 Main St, Springfield, IL 62701, United States", "in one line"); same(item.address?.shortAddress, "5 Main St, Springfield", "short")
    same(await code { try await MKLocalSearch(request: .init(naturalLanguageQuery: "nothing")).start() }, .placemarkNotFound, "nothing found"); same(await code { try await MKLocalSearch(request: .init()).start() }, .placemarkNotFound, "nothing asked")
    let again = try await MKMapItemRequest(mapItemIdentifier: MKMapItem.Identifier(rawValue: item.identifier!.rawValue)!).mapItem; same(again.name, "Tea House", "found again"); check(MKMapItem.Identifier(rawValue: "x") == nil, "no identifier")
    let other = try await MKLocalSearch(request: .init(naturalLanguageQuery: "Rome")).start().mapItems[0]; same(other.placemark.countryCode, "IT", "a city that is built in"); same(other.timeZone?.identifier, "Europe/Rome", "its time")
    // While typing
    let completer = MKLocalSearchCompleter(), typing = Typing(); completer.delegate = typing; completer.region = .init(center: .init(latitude: 37.8, longitude: -122.4), span: .init(latitudeDelta: 1, longitudeDelta: 1))
    let titles = await withCheckedContinuation { typing.next = $0; completer.queryFragment = "S"; completer.queryFragment = "San Fr" }; same(titles.first, "San Francisco", "a near city first: \(titles)"); same(completer.results.first?.titleHighlightRanges.first?.rangeValue, NSRange(location: 0, length: 3), "what was typed")
    let chosen = try await MKLocalSearch(request: .init(completion: completer.results[0])).start().mapItems; same(chosen.map(\.name), ["San Francisco"], "the one that was tapped"); completer.queryFragment = ""; same(completer.results.count, 0, "nothing typed")
    let anywhere = await withCheckedContinuation { typing.next = $0; completer.queryFragment = "Paris" }; check(anywhere.contains("Paris"), "far away: \(anywhere)"); completer.queryFragment = ""; completer.regionPriority = .required
    let inside = await withCheckedContinuation { typing.next = $0; completer.queryFragment = "Paris" }; check(!inside.contains("Paris"), "only in the region: \(inside)"); completer.queryFragment = ""
    // Only some parts of addresses
    completer.region = .init(MKMapRect.world); completer.regionPriority = .default; completer.resultTypes = .address; completer.addressFilter = MKAddressFilter(including: .locality)
    let towns = await withCheckedContinuation { typing.next = $0; completer.queryFragment = "Paris" }; check(towns.contains("Paris"), "towns: \(towns)"); completer.queryFragment = ""; completer.addressFilter = MKAddressFilter(excluding: [.locality, .subLocality])
    let others = await withCheckedContinuation { typing.next = $0; completer.queryFragment = "Paris" }; check(!others.contains("Paris"), "no towns: \(others)"); completer.queryFragment = ""; completer.addressFilter = nil
    let onlyTowns = MKAddressFilter(including: [.locality, .postalCode]); check(onlyTowns.includes(.locality) && onlyTowns.excludes(.country) && MKAddressFilter.includingAll.includes([.country, .postalCode]) && MKAddressFilter.excludingAll.excludes(.country), "what a filter lets through")
    let filtered = MKLocalSearch.Request(naturalLanguageQuery: "Rome"); filtered.addressFilter = .excludingAll; same(await code { try await MKLocalSearch(request: filtered).start() }, .placemarkNotFound, "a search with a filter")
    // Directions
    let ask = MKDirections.Request(); ask.source = MKMapItem(placemark: MKPlacemark(coordinate: .init(latitude: 39.9, longitude: -90))); ask.destination = item; ask.requestsAlternateRoutes = true
    let routes = try await MKDirections(request: ask).calculate().routes, route = routes[0]; same(routes.map(\.name), ["Main St", "Side St"], "two ways"); same(route.distance, 1200, "how far"); same(route.expectedTravelTime, 300, "how long"); same(route.polyline.pointCount, 2, "a line")
    same(route.steps.map(\.instructions), ["Turn left"], "a step"); same(route.transportType, .automobile, "by car"); check(abs(route.polyline.coordinate.latitude - 39.95) < 0.01, "where it is: \(route.polyline.coordinate)")
    ask.departureDate = Date(timeIntervalSince1970: 1000); same(try await MKDirections(request: ask).calculateETA().expectedArrivalDate.timeIntervalSince1970, 1300, "when one arrives")
    ask.transportType = .transit; same(await code { try await MKDirections(request: ask).calculate() }, .directionsNotFound, "no timetables"); ask.transportType = .walking; same(await code { try await MKDirections(request: ask).calculate() }, .serverFailure, "no map to walk on")
    // Addresses, as of iOS 26
    let near = try await MKReverseGeocodingRequest(location: CLLocation(latitude: 48.8584, longitude: 2.2945))!.mapItems; same(near.first?.addressRepresentations?.cityName, "Paris", "a place's city"); same(near.first?.addressRepresentations?.regionName, "France", "its country")
    same(try await MKGeocodingRequest(addressString: "Tokyo")!.mapItems.first?.placemark.countryCode, "JP", "a city's place")
    let old = MKPlacemark(coordinate: .init(latitude: 1, longitude: 2), addressDictionary: ["Street": "1 A St", "City": "B", "CountryCode": "us"]); same(old.postalAddress?.city, "B", "from a dictionary"); same(old.country, "United States", "and its country")
    // Without a network
    setenv("SIM_NETWORK", "none", 1); unsetenv("SIM_MAP_ANSWERS"); same(await code { try await MKLocalSearch(request: request).start() }, .serverFailure, "no search"); same(await withCheckedContinuation { typing.next = $0; completer.queryFragment = "Lon" }, ["true"], "no completions")
    finish("Map search in MapKit")
  }
}
