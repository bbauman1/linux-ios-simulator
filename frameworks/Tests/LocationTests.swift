import CoreLocation
import Foundation

@MainActor final class Listener: NSObject, @preconcurrency CLLocationManagerDelegate {
  var heard: [String] = []
  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) { heard.append("status \(manager.authorizationStatus.rawValue)") }
  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) { heard.append("at \(locations.last!.coordinate.latitude)") }
  func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) { heard.append("error \((error as? CLError)?.code == .denied)") }
}
@main struct LocationTests {
  @MainActor static func main() async throws {
    let berlin = CLLocation(latitude: 52.5163, longitude: 13.3777), paris = CLLocation(latitude: 48.8584, longitude: 2.2945)
    check(abs(berlin.distance(from: paris) - 879_088) < 879_088 * 0.005,  // on a sphere
      "Berlin to Paris: \(berlin.distance(from: paris))")
    let degree = CLLocation(latitude: 0, longitude: 0).distance(from: CLLocation(latitude: 0, longitude: 1)); check(abs(degree - 111_319.491) < 0.01, "one degree of the equator: \(degree)")
    same(berlin.distance(from: berlin), 0, "no way at all"); check(CLLocation(latitude: 0, longitude: 0).distance(from: CLLocation(latitude: 0.1, longitude: 179.9)) > 19_900_000, "the other side")
    same(CLLocationCoordinate2DIsValid(kCLLocationCoordinate2DInvalid), false, "invalid"); check(CLCircularRegion(center: berlin.coordinate, radius: 10, identifier: "b").contains(berlin.coordinate), "region")
    let data = try NSKeyedArchiver.archivedData(withRootObject: berlin, requiringSecureCoding: true); same(try NSKeyedUnarchiver.unarchivedObject(ofClass: CLLocation.self, from: data)?.coordinate.longitude, 13.3777, "archive")
    let manager = CLLocationManager(), listener = Listener(); manager.delegate = listener
    manager.startUpdatingLocation(); try await Task.sleep(nanoseconds: 50_000_000); same(listener.heard, ["status 0"], "before the question")
    manager.requestWhenInUseAuthorization(); try await Task.sleep(nanoseconds: 50_000_000)
    let place = ProcessInfo.processInfo.environment["SIM_LOCATION"] != nil
    same(listener.heard, place ? ["status 0", "status 4", "at 52.5"] : ["status 0", "status 2", "error true"], "after the answer")
    for try await update in CLLocationUpdate.liveUpdates() { same(update.location?.coordinate.latitude, place ? 52.5 : nil, "live"); break }
    do { _ = try await CLGeocoder().reverseGeocodeLocation(berlin); check(false, "geocoder") } catch CLError.network {} 
    finish("CoreLocation")
  }
}
