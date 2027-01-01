import Foundation

/// A way that the device follows by itself, for `tapsim follow_route`. It moves once a second, and with it go course, speed and heading.
final class Route: @unchecked Sendable {
  private let points: [CLLocationCoordinate2D]
  /// When the device is at each point, in seconds from the start.
  private let times: [Double]
  /// Meters above the sea at each point, NaN where that isn't known. Empty if it is nowhere.
  private let altitudes: [Double]
  private static let lock = NSLock(), queue = DispatchQueue(label: "CoreLocation.route")
  nonisolated(unsafe) private static var current: (timer: any DispatchSourceTimer, id: UUID)?

  /// Without times, one speed all the way.
  init(_ points: [CLLocationCoordinate2D], altitudes: [Double] = [], speed: Double) {
    self.points = points; self.altitudes = altitudes
    var time = 0.0; times = [0] + zip(points, points.dropFirst()).map { time += Self.way($0, $1) / speed; return time }
  }
  init(_ points: [CLLocationCoordinate2D], altitudes: [Double] = [], times: [Double]) { self.points = points; self.altitudes = altitudes; self.times = times.map { $0 - times[0] } }

  private static func way(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> Double { CLLocation(latitude: a.latitude, longitude: a.longitude).distance(from: CLLocation(latitude: b.latitude, longitude: b.longitude)) }
  static func course(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> Double {
    let from = a.latitude * .pi / 180, to = b.latitude * .pi / 180, turn = (b.longitude - a.longitude) * .pi / 180
    return Device.direction(atan2(sin(turn) * cos(to), cos(from) * sin(to) - sin(from) * cos(to) * cos(turn)) * 180 / .pi) ?? 0
  }
  /// Where the device is after some seconds, and whether it has arrived.
  func at(_ time: Double) -> (place: CLLocationCoordinate2D, altitude: Double?, pace: Device.Pace, isOver: Bool) {
    func known(_ altitude: Double?) -> Double? { altitude.flatMap { $0.isFinite ? $0 : nil } }
    guard let next = times.firstIndex(where: { $0 > time }), next > 0 else { return (points.last!, known(altitudes.last), .init(speed: 0, course: -1), true) }
    let a = points[next - 1], b = points[next], length = times[next] - times[next - 1], part = (time - times[next - 1]) / length, way = Self.way(a, b)
    var across = b.longitude - a.longitude; if across > 180 { across -= 360 } else if across < -180 { across += 360 }
    var longitude = a.longitude + across * part; if longitude > 180 { longitude -= 360 } else if longitude < -180 { longitude += 360 }
    let speed = way / length
    let altitude = altitudes.isEmpty ? nil : known(altitudes[next - 1] + (altitudes[next] - altitudes[next - 1]) * part)
    return (.init(latitude: a.latitude + (b.latitude - a.latitude) * part, longitude: longitude), altitude, .init(speed: speed, course: speed > 0 ? Self.course(a, b) : -1), false)
  }
  func start(every interval: Double = 1) {
    let timer = DispatchSource.makeTimerSource(queue: Self.queue), id = UUID(), begin = DispatchTime.now()
    timer.schedule(deadline: begin, repeating: interval)
    timer.setEventHandler { [self] in
      let now = at(Double(DispatchTime.now().uptimeNanoseconds - begin.uptimeNanoseconds) / 1e9)
      guard Self.lock.withLock({ Self.current?.id == id }) else { return }  // stopped in the meantime
      Device.move(to: now.place, altitude: now.altitude, now.pace)
      if now.isOver { Self.stop() }
    }
    Self.lock.withLock { Self.current?.timer.cancel(); Self.current = (timer, id) }
    timer.resume()
  }
  static func stop() { lock.withLock { current?.timer.cancel(); current = nil } }
}
/// Follows `count` points, each a latitude, a longitude and the meters above the sea, NaN where they aren't known. `times` are seconds, one for each point and growing, or nil to go at `speed` in meters
/// a second. Returns nil, or what is wrong with them for the caller to free.
@_cdecl("tapsim_follow_route") public func followRoute(_ points: UnsafePointer<Double>, _ times: UnsafePointer<Double>?, _ count: Int32, _ speed: Double) -> UnsafeMutablePointer<CChar>? {
  let all = (0..<max(0, Int(count))).map { CLLocationCoordinate2D(latitude: points[3 * $0], longitude: points[3 * $0 + 1]) }, altitudes = (0..<all.count).map { points[3 * $0 + 2] }
  guard all.count > 1 else { return strdup("a route needs at least two points") }
  guard all.allSatisfy(CLLocationCoordinate2DIsValid) else { return strdup("a point of the route is no place on earth") }
  if let times {
    let times = Array(UnsafeBufferPointer(start: times, count: all.count))
    guard times.allSatisfy(\.isFinite), zip(times, times.dropFirst()).allSatisfy({ $0 < $1 }) else { return strdup("the times of the route don't grow from point to point") }
    Route(all, altitudes: altitudes, times: times).start()
  } else {
    guard speed > 0, speed.isFinite else { return strdup("the speed must be more than 0") }
    Route(all, altitudes: altitudes, speed: speed).start()
  }
  return nil
}
