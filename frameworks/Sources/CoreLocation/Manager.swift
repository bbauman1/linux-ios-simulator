import Foundation

public enum CLAuthorizationStatus: Int32, Sendable { case notDetermined, restricted, denied, authorizedAlways, authorizedWhenInUse; public static var authorized: Self { .authorizedAlways } }
public enum CLAccuracyAuthorization: Int, Sendable { case fullAccuracy, reducedAccuracy }
public enum CLActivityType: Int, Sendable { case other = 1, automotiveNavigation, fitness, otherNavigation, airborne }
public enum CLDeviceOrientation: Int32, Sendable { case unknown, portrait, portraitUpsideDown, landscapeLeft, landscapeRight, faceUp, faceDown }
public enum CLRegionState: Int, Sendable { case unknown, inside, outside }

/// Where the device is: SIM_LOCATION=<latitude>,<longitude>, and then where `tapsim set_location` moves it. With a place, access is granted
/// when the app asks; without one, it is denied until there is a place.
enum Device {
  private static let lock = NSLock()
  nonisolated(unsafe) private static var place: CLLocationCoordinate2D? = {
    let parts = (ProcessInfo.processInfo.environment["SIM_LOCATION"] ?? "").split(separator: ",").map { Double($0.trimmingCharacters(in: .whitespaces)) }
    guard parts.count == 2, let latitude = parts[0], let longitude = parts[1] else { return nil }
    let coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    return CLLocationCoordinate2DIsValid(coordinate) ? coordinate : nil
  }()
  nonisolated(unsafe) private static var stored = CLAuthorizationStatus.notDetermined
  /// What the app asked for while there was no place.
  nonisolated(unsafe) private static var refused: CLAuthorizationStatus?
  nonisolated(unsafe) private static var managers: [Weak] = [], streams: [UUID: AsyncStream<CLLocationUpdate>.Continuation] = [:]
  private struct Weak { weak var manager: CLLocationManager? }

  static var coordinate: CLLocationCoordinate2D? { lock.withLock { place } }
  static var location: CLLocation? { coordinate.map { CLLocation(coordinate: $0, altitude: 0, horizontalAccuracy: 5, verticalAccuracy: -1, course: -1, courseAccuracy: -1, speed: -1, speedAccuracy: -1, timestamp: Date()) } }
  static var status: CLAuthorizationStatus { lock.withLock { stored } }
  static func add(_ manager: CLLocationManager) { lock.withLock { managers.removeAll { $0.manager == nil }; managers.append(Weak(manager: manager)) } }
  static func ask(_ wanted: CLAuthorizationStatus) {
    let changed: [CLLocationManager] = lock.withLock {
      let next = place == nil ? .denied : wanted
      guard stored == .notDetermined || (stored == .authorizedWhenInUse && next == .authorizedAlways) else { return [] }
      if place == nil { refused = wanted }
      stored = next; return managers.compactMap(\.manager)
    }
    for manager in changed { manager.tellStatus() }
  }
  static func move(to new: CLLocationCoordinate2D) {
    let (old, isAllowed, all) = lock.withLock { () -> (CLLocationCoordinate2D?, Bool, [CLLocationManager]) in
      let old = place, allowed = refused
      place = new; refused = nil
      if let allowed { stored = allowed }
      return (old, allowed != nil, managers.compactMap(\.manager))
    }
    for manager in all { if isAllowed { manager.tellStatus() } else { manager.moved(from: old, to: new) } }
    let update = CLLocationUpdate.now
    for stream in lock.withLock({ Array(streams.values) }) { stream.yield(update) }
  }
  /// Says where the device is, and then each time it moves.
  static func updates() -> AsyncStream<CLLocationUpdate> {
    AsyncStream { stream in
      let id = UUID()
      stream.yield(.now)
      lock.withLock { streams[id] = stream }
      stream.onTermination = { _ in lock.withLock { streams[id] = nil } }
    }
  }
}
/// For the program that runs the app: the viewer's requests come through here.
@_cdecl("tapsim_set_location") public func setDeviceLocation(_ latitude: Double, _ longitude: Double) {
  let new = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
  if CLLocationCoordinate2DIsValid(new) { Device.move(to: new) }
}

/// Every method has a default that does nothing, as they are optional on iOS.
public protocol CLLocationManagerDelegate: NSObjectProtocol {
  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager)
  func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus)
  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation])
  func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error)
  func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading)
  func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool
  func locationManager(_ manager: CLLocationManager, didDetermineState state: CLRegionState, for region: CLRegion)
  func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion)
  func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion)
  func locationManager(_ manager: CLLocationManager, didStartMonitoringFor region: CLRegion)
  func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: any Error)
  func locationManager(_ manager: CLLocationManager, didRange beacons: [CLBeacon], satisfying beaconConstraint: CLBeaconIdentityConstraint)
  func locationManager(_ manager: CLLocationManager, didVisit visit: CLVisit)
  func locationManagerDidPauseLocationUpdates(_ manager: CLLocationManager)
  func locationManagerDidResumeLocationUpdates(_ manager: CLLocationManager)
}
extension CLLocationManagerDelegate {
  public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {}
  public func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {}
  public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {}
  public func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {}
  public func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {}
  public func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { false }
  public func locationManager(_ manager: CLLocationManager, didDetermineState state: CLRegionState, for region: CLRegion) {}
  public func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {}
  public func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {}
  public func locationManager(_ manager: CLLocationManager, didStartMonitoringFor region: CLRegion) {}
  public func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: any Error) {}
  public func locationManager(_ manager: CLLocationManager, didRange beacons: [CLBeacon], satisfying beaconConstraint: CLBeaconIdentityConstraint) {}
  public func locationManager(_ manager: CLLocationManager, didVisit visit: CLVisit) {}
  public func locationManagerDidPauseLocationUpdates(_ manager: CLLocationManager) {}
  public func locationManagerDidResumeLocationUpdates(_ manager: CLLocationManager) {}
}

/// The delegate hears everything on the main thread. A manager reports a location when it starts and whenever the device moves.
open class CLLocationManager: NSObject, @unchecked Sendable {
  /// The first thing a delegate hears is the status, as on iOS.
  open weak var delegate: (any CLLocationManagerDelegate)? { didSet { if delegate != nil { tellStatus() } } }
  open var desiredAccuracy = kCLLocationAccuracyBest, distanceFilter = kCLDistanceFilterNone, headingFilter: CLLocationDegrees = 1
  open var activityType = CLActivityType.other, headingOrientation = CLDeviceOrientation.portrait
  open var pausesLocationUpdatesAutomatically = true, allowsBackgroundLocationUpdates = false, showsBackgroundLocationIndicator = false
  open private(set) var monitoredRegions: Set<CLRegion> = []
  open var rangedBeaconConstraints: Set<CLBeaconIdentityConstraint> { [] }
  open var maximumRegionMonitoringDistance: CLLocationDistance { 200_000 }
  open private(set) var location: CLLocation?
  open var heading: CLHeading? { nil }
  private var isUpdating = false
  public override init() { super.init(); Device.add(self) }

  open var authorizationStatus: CLAuthorizationStatus { Device.status }
  open var accuracyAuthorization: CLAccuracyAuthorization { .fullAccuracy }
  open var isAuthorizedForWidgetUpdates: Bool { false }
  open class func authorizationStatus() -> CLAuthorizationStatus { Device.status }
  open class func locationServicesEnabled() -> Bool { true }
  open class func headingAvailable() -> Bool { false }
  open class func significantLocationChangeMonitoringAvailable() -> Bool { false }
  open class func isMonitoringAvailable(for regionClass: AnyClass) -> Bool { regionClass is CLCircularRegion.Type }
  open class func isRangingAvailable() -> Bool { false }
  open func requestWhenInUseAuthorization() { Device.ask(.authorizedWhenInUse) }
  open func requestAlwaysAuthorization() { Device.ask(.authorizedAlways) }
  open func requestTemporaryFullAccuracyAuthorization(withPurposeKey purposeKey: String, completion: (((any Error)?) -> Void)? = nil) { completion?(nil) }
  open func requestTemporaryFullAccuracyAuthorization(withPurposeKey purposeKey: String) async throws {}

  func tellStatus() {
    tell { $0.locationManagerDidChangeAuthorization($1); $0.locationManager($1, didChangeAuthorization: Device.status) }
    if isUpdating { report() }
  }
  private func tell(_ body: @escaping (any CLLocationManagerDelegate, CLLocationManager) -> Void) {
    nonisolated(unsafe) let body = body
    DispatchQueue.main.async { [weak self] in if let self, let delegate = self.delegate { body(delegate, self) } }
  }
  func moved(from old: CLLocationCoordinate2D?, to new: CLLocationCoordinate2D) {
    if isUpdating, distanceFilter < 0 || location.map({ $0.distance(from: CLLocation(latitude: new.latitude, longitude: new.longitude)) >= distanceFilter }) ?? true { report() }
    guard Device.status == .authorizedAlways || Device.status == .authorizedWhenInUse else { return }
    for case let region as CLCircularRegion in monitoredRegions.sorted(by: { $0.identifier < $1.identifier }) {
      switch (old.map(region.contains) ?? false, region.contains(new)) {
      case (false, true): if region.notifyOnEntry { tell { $0.locationManager($1, didEnterRegion: region) } }
      case (true, false): if region.notifyOnExit { tell { $0.locationManager($1, didExitRegion: region) } }
      default: break
      }
    }
  }
  private func report() {
    switch Device.status {
    case .notDetermined: break  // iOS waits for the answer too
    case .authorizedAlways, .authorizedWhenInUse: location = Device.location; if let location { tell { $0.locationManager($1, didUpdateLocations: [location]) } }
    default: tell { $0.locationManager($1, didFailWithError: CLError(.denied)) }
    }
  }
  open func startUpdatingLocation() { guard !isUpdating else { return }; isUpdating = true; report() }
  open func stopUpdatingLocation() { isUpdating = false }
  open func requestLocation() { if Device.status == .notDetermined { tell { $0.locationManager($1, didFailWithError: CLError(.denied)) } } else { report() } }
  open func startUpdatingHeading() {}
  open func stopUpdatingHeading() {}
  open func dismissHeadingCalibrationDisplay() {}
  open func startMonitoringSignificantLocationChanges() { startUpdatingLocation() }
  open func stopMonitoringSignificantLocationChanges() { stopUpdatingLocation() }
  open func startMonitoringVisits() {}
  open func stopMonitoringVisits() {}
  open func startMonitoring(for region: CLRegion) { monitoredRegions.insert(region); tell { $0.locationManager($1, didStartMonitoringFor: region) } }
  open func stopMonitoring(for region: CLRegion) { monitoredRegions.remove(region) }
  open func requestState(for region: CLRegion) {
    let state: CLRegionState = Device.coordinate.flatMap { here in (region as? CLCircularRegion).map { $0.contains(here) ? .inside : .outside } } ?? .unknown
    tell { $0.locationManager($1, didDetermineState: state, for: region) }
  }
  open func startRangingBeacons(in region: CLBeaconRegion) {}
  open func stopRangingBeacons(in region: CLBeaconRegion) {}
  open func startRangingBeacons(satisfying constraint: CLBeaconIdentityConstraint) {}
  open func stopRangingBeacons(satisfying constraint: CLBeaconIdentityConstraint) {}
}

public struct CLLocationUpdate: Sendable {
  public enum LiveConfiguration: Int, Sendable { case `default`, automotiveNavigation, otherNavigation, fitness, airborne }
  public let location: CLLocation?, isStationary: Bool, authorizationDenied: Bool
  public var stationary: Bool { isStationary }
  static var now: Self { Self(location: Device.status == .denied ? nil : Device.location, isStationary: true, authorizationDenied: Device.coordinate == nil) }
  public static func liveUpdates(_ configuration: LiveConfiguration = .default) -> Updates { Updates() }
  public struct Updates: AsyncSequence, Sendable {
    public typealias Element = CLLocationUpdate
    public struct AsyncIterator: AsyncIteratorProtocol {
      private var base = Device.updates().makeAsyncIterator()
      public mutating func next() async throws -> CLLocationUpdate? { await base.next() }
    }
    public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  }
}

open class CLPlacemark: NSObject, @unchecked Sendable {
  public let location: CLLocation?
  public init(placemark: CLPlacemark) { location = placemark.location }
  @_spi(MapKit) public init(location: CLLocation?) { self.location = location }
  open var region: CLRegion? { nil }
  open var timeZone: TimeZone? { nil }
  open var name: String? { nil }
  open var thoroughfare: String? { nil }
  open var subThoroughfare: String? { nil }
  open var locality: String? { nil }
  open var subLocality: String? { nil }
  open var administrativeArea: String? { nil }
  open var subAdministrativeArea: String? { nil }
  open var postalCode: String? { nil }
  open var isoCountryCode: String? { nil }
  open var country: String? { nil }
  open var inlandWater: String? { nil }
  open var ocean: String? { nil }
  open var areasOfInterest: [String]? { nil }
}
/// Apple's servers know the names of places. Without them every question ends in CLError.network.
open class CLGeocoder: NSObject, @unchecked Sendable {
  public typealias CompletionHandler = ([CLPlacemark]?, (any Error)?) -> Void
  open var isGeocoding: Bool { false }
  private func fail(_ done: @escaping CompletionHandler) { nonisolated(unsafe) let done = done; DispatchQueue.main.async { done(nil, CLError(.network)) } }
  open func reverseGeocodeLocation(_ location: CLLocation, completionHandler: @escaping CompletionHandler) { fail(completionHandler) }
  open func reverseGeocodeLocation(_ location: CLLocation, preferredLocale: Locale?, completionHandler: @escaping CompletionHandler) { fail(completionHandler) }
  open func reverseGeocodeLocation(_ location: CLLocation, preferredLocale: Locale? = nil) async throws -> [CLPlacemark] { throw CLError(.network) }
  open func geocodeAddressString(_ addressString: String, completionHandler: @escaping CompletionHandler) { fail(completionHandler) }
  open func geocodeAddressString(_ addressString: String, in region: CLRegion?, completionHandler: @escaping CompletionHandler) { fail(completionHandler) }
  open func geocodeAddressString(_ addressString: String, in region: CLRegion? = nil, preferredLocale: Locale? = nil) async throws -> [CLPlacemark] { throw CLError(.network) }
  open func cancelGeocode() {}
}
