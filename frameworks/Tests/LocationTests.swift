import CoreLocation
import Foundation

@MainActor final class Listener: NSObject, @preconcurrency CLLocationManagerDelegate {
  var heard: [String] = []
  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) { heard.append("status \(manager.authorizationStatus.rawValue)") }
  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) { heard.append("at \(locations.last!.coordinate.latitude)") }
  func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) { heard.append("error \((error as? CLError)?.code == .denied)") }
}
extension Listener {
  func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) { heard.append("enter \(region.identifier)") }
  func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) { heard.append("exit \(region.identifier)") }
}
let move = unsafeBitCast(dlsym(nil, "tapsim_set_location"), to: (@convention(c) (Double, Double) -> Void).self)
@main struct LocationTests {
  @MainActor static func main() async throws {
    let berlin = CLLocation(latitude: 52.5163, longitude: 13.3777), paris = CLLocation(latitude: 48.8584, longitude: 2.2945)
    check(abs(berlin.distance(from: paris) - 879_088) < 879_088 * 0.005,  // on a sphere
      "Berlin to Paris: \(berlin.distance(from: paris))")
    let degree = CLLocation(latitude: 0, longitude: 0).distance(from: CLLocation(latitude: 0, longitude: 1)); check(abs(degree - 111_319.491) < 0.01, "one degree of the equator: \(degree)")
    same(berlin.distance(from: berlin), 0, "no way at all"); check(CLLocation(latitude: 0, longitude: 0).distance(from: CLLocation(latitude: 0.1, longitude: 179.9)) > 19_900_000, "the other side")
    same(CLLocationCoordinate2DIsValid(kCLLocationCoordinate2DInvalid), false, "invalid"); check(CLCircularRegion(center: berlin.coordinate, radius: 10, identifier: "b").contains(berlin.coordinate), "region")
    let data = try NSKeyedArchiver.archivedData(withRootObject: berlin, requiringSecureCoding: true); same(try NSKeyedUnarchiver.unarchivedObject(ofClass: CLLocation.self, from: data)?.coordinate.longitude, 13.3777, "archive")
    UserDefaults.standard.removeObject(forKey: "simulator.CLAuthorization")
    let manager = CLLocationManager(), listener = Listener(); manager.delegate = listener
    manager.startUpdatingLocation(); try await Task.sleep(nanoseconds: 50_000_000); same(listener.heard, ["status 0"], "before the question")
    manager.requestWhenInUseAuthorization(); try await Task.sleep(nanoseconds: 50_000_000)
    let place = ProcessInfo.processInfo.environment["SIM_LOCATION"] != nil
    same(listener.heard, place ? ["status 0", "status 4", "at 52.5"] : ["status 0", "status 4", "error false"], "after the answer")
    same(UserDefaults.standard.object(forKey: "simulator.CLAuthorization") as? Int, 4, "kept for the next start, also with SIM_LOCATION")
    for try await update in CLLocationUpdate.liveUpdates() { same(update.location?.coordinate.latitude, place ? 52.5 : nil, "live"); break }
    // Names of places, from the cities that are built in
    setenv("SIM_MAPS", "none", 1); let geocoder = CLGeocoder()
    let city = try await geocoder.reverseGeocodeLocation(berlin).first; same(city?.locality, "Berlin", "a city"); same(city?.isoCountryCode, "DE", "its country"); same(city?.timeZone?.identifier, "Europe/Berlin", "its time"); same(city?.location, berlin, "the place itself")
    let found = try await geocoder.geocodeAddressString("Paris, France").first; check((found?.location?.distance(from: paris) ?? .infinity) < 10_000, "where Paris is"); same((found?.region as? CLCircularRegion)?.contains(paris.coordinate), true, "its region")
    do { _ = try await geocoder.geocodeAddressString(""); check(false, "nothing asked") } catch CLError.geocodeFoundNoResult {}
    setenv("SIM_NETWORK", "none", 1); do { _ = try await CLGeocoder().reverseGeocodeLocation(berlin); check(false, "geocoder") } catch CLError.network {}; unsetenv("SIM_NETWORK")
    // Stopped at once. Its work goes on for a moment behind the scenes and reads the settings, so none may change after this.
    let stopped: Bool = await withCheckedContinuation { next in geocoder.reverseGeocodeLocation(paris) { _, error in next.resume(returning: (error as? CLError)?.code == .geocodeCanceled) }; check(geocoder.isGeocoding, "busy"); geocoder.cancelGeocode() }
    same(stopped, true, "stopped")
    // The viewer moves the device.
    let near = CLCircularRegion(center: paris.coordinate, radius: 500, identifier: "paris"), lazy = CLLocationManager(), other = Listener()
    lazy.delegate = other; lazy.distanceFilter = 1000; lazy.startUpdatingLocation(); manager.startMonitoring(for: near)
    try await Task.sleep(nanoseconds: 50_000_000); listener.heard = []; other.heard = []
    var live = CLLocationUpdate.liveUpdates().makeAsyncIterator(); _ = try await live.next()
    move(48.8584, 2.2945); try await Task.sleep(nanoseconds: 50_000_000)
    same(listener.heard, ["at 48.8584", "enter paris"], "moved to Paris"); same(manager.authorizationStatus, .authorizedWhenInUse, "a place allows")
    same(try await live.next()?.location?.coordinate.latitude, 48.8584, "live"); other.heard = []; listener.heard = []
    move(48.8590, 2.2945); move(200, 0); try await Task.sleep(nanoseconds: 50_000_000); same(listener.heard, ["at 48.859"], "a little further"); same(other.heard, [], "less than the filter")
    move(48.9, 2.2945); try await Task.sleep(nanoseconds: 50_000_000); same(listener.heard.last, "exit paris", "left"); same(other.heard, ["at 48.9"], "more than the filter")
    // Places to watch, which stay for the next launch
    UserDefaults.standard.removeObject(forKey: "simulator.CLMonitor.test"); let monitor = await CLMonitor("test"); var events = monitor.events.makeAsyncIterator()
    await monitor.add(CLMonitor.CircularGeographicCondition(center: berlin.coordinate, radius: 200), identifier: "gate"); let first = try await events.next()
    same(first?.identifier, "gate", "a watched place"); same(first?.state, .unsatisfied, "away from it")
    move(berlin.coordinate.latitude, berlin.coordinate.longitude); same(try await events.next()?.state, .satisfied, "arrived"); same(await monitor.record(for: "gate")?.lastEvent.state, .satisfied, "remembered")
    let again = await CLMonitor("test"); same(await again.identifiers, ["gate"], "after a launch"); same(await again.record(for: "gate")?.lastEvent.state, .satisfied, "as it was"); await again.remove("gate"); same(await again.identifiers, [], "removed")
    let session = CLServiceSession(authorization: .whenInUse); var how = session.diagnostics.makeAsyncIterator(); same(try await how.next()?.authorizationDenied, false, "a session")
    finish("CoreLocation")
  }
}
