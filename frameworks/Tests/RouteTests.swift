// The device moves along a way by itself, and turns.
import CoreLocation
import Foundation
import UserNotifications

@MainActor final class Walker: NSObject, @preconcurrency CLLocationManagerDelegate {
  var places: [CLLocation] = [], headings: [CLHeading] = [], entered: [String] = []
  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) { places += locations }
  func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) { headings.append(newHeading) }
  func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) { entered.append(region.identifier) }
}
@main struct RouteTests {
  static func follow(_ points: [Double], altitudes: [Double]? = nil, times: [Double]? = nil, speed: Double = 0) -> String? {
    var all: [Double] = []
    for i in 0..<points.count / 2 { all += [points[2 * i], points[2 * i + 1]]; all.append(altitudes?[i] ?? .nan) }
    return followRoute(all, times, Int32(points.count / 2), speed).map { text in defer { free(text) }; return String(cString: text) }
  }
  @MainActor static func main() async throws {
    setenv("SIM_LOCATION", "0,0", 1); func rest(_ s: Double = 0.1) async { try? await Task.sleep(for: .seconds(s)) }
    let manager = CLLocationManager(), walker = Walker(); manager.delegate = walker; manager.requestWhenInUseAuthorization(); manager.startUpdatingLocation(); manager.startUpdatingHeading(); await rest()
    check(CLLocationManager.headingAvailable(), "a compass"); same(walker.headings.map(\.trueHeading), [0], "north at first"); same(walker.places.map(\.speed), [-1], "no speed is known")

    // Turned and moved by hand
    setDeviceHeading(-90); await rest(); same(walker.headings.last?.magneticHeading, 270, "turned west"); setDeviceHeading(270.4); await rest(); same(walker.headings.count, 2, "less than the filter")
    moveDevice(0, 0.001, 250, 3, 90); await rest(); same(walker.places.last?.altitude, 250, "altitude"); same(walker.places.last?.verticalAccuracy, 3, "a known altitude"); same(walker.places.last?.speed, 3, "speed"); same(walker.places.last?.course, 90, "course"); same(walker.headings.count, 2, "a turned device stays so")
    setDeviceHeading(.nan); await rest(); same(walker.headings.last?.trueHeading, 90, "looks where it goes"); setDeviceLocation(0, 0); await rest(); same(walker.places.last?.course, -1, "set down"); same(manager.heading?.trueHeading, 90, "still looks there")

    // Only large moves
    let rough = CLLocationManager(), rider = Walker(); rough.delegate = rider; check(CLLocationManager.significantLocationChangeMonitoringAvailable(), "large moves")
    rough.startMonitoringSignificantLocationChanges(); await rest(); same(rider.places.count, 1, "where it is"); for step in 1...9 { setDeviceLocation(Double(step) / 1000, 0) }; await rest(); same(rider.places.count, 2, "once in a kilometer")
    rough.startUpdatingLocation(); await rest(); setDeviceLocation(0.0091, 0); await rest(); same(rider.places.count, 4, "all moves too"); rough.stopMonitoringSignificantLocationChanges(); setDeviceLocation(0, 0); await rest(); same(rider.places.count, 5, "still all moves"); rough.stopUpdatingLocation()

    // What is no route
    check(follow([1, 1], speed: 1) != nil, "one point"); check(follow([1, 1, 100, 1], speed: 1) != nil, "no place"); check(follow([1, 1, 2, 1]) != nil, "no speed"); check(follow([1, 1, 2, 1], times: [5, 5]) != nil, "no time passes")

    // North and then east, about 111 m each, at 100 m/s
    let corner = CLCircularRegion(center: .init(latitude: 0.001, longitude: 0), radius: 30, identifier: "corner"); manager.startMonitoring(for: corner); walker.places = []
    same(follow([0, 0, 0.001, 0, 0.001, 0.001], speed: 100), nil, "a route"); await rest(3.3)
    same(walker.places.count, 4, "once a second until it arrives"); check(abs(walker.places[0].speed - 100) < 0.5, "speed on the way: \(walker.places[0].speed)")
    same(walker.places[0].course.rounded(), 0, "north"); same(walker.places[1].course.rounded(), 0, "still north"); same(walker.places[2].course.rounded(), 90, "then east"); check(abs(walker.places[1].coordinate.latitude - 0.0009) < 0.00003, "how far: \(walker.places[1].coordinate.latitude)")
    same(walker.places[3].coordinate.longitude, 0.001, "arrived"); same(walker.places[3].speed, 0, "and stands"); same(walker.entered, ["corner"], "came by"); same(manager.heading?.trueHeading.rounded(), 90, "looks east")

    // By a file's times, over the line where the day changes, and stopped by hand
    walker.places = []; same(follow([0, 179.999, 0, -179.999], altitudes: [100, 140], times: [10, 14]), nil, "times"); await rest(1.2)
    check(abs(walker.places.last!.altitude - 110) < 1, "climbs: \(walker.places.last!.altitude)")
    check(abs(abs(walker.places.last!.coordinate.longitude) - 179.9995) < 0.0001, "over the line: \(walker.places.last!.coordinate.longitude)"); setDeviceLocation(5, 5); await rest(1.2); same(walker.places.last?.coordinate.latitude, 5, "stopped"); same(walker.places.count, 3, "no more steps")
    finish("Routes")
  }
}
