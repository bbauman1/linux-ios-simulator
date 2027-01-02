// Names of CoreLocation that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreLocation: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("CoreLocation: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension CLLocationManager {
  public func stopMonitoringLocationPushes() { _idle() }
  public static func regionMonitoringAvailable() -> Bool { _idle(); return false }
  public static func regionMonitoringEnabled() -> Bool { _idle(); return false }
  public static func deferredLocationUpdatesAvailable() -> Bool { _idle(); return false }
  public func disallowDeferredLocationUpdates() { _idle() }
  public func requestHistoricalLocations(purposeKey: String, sampleCount: Int, completionHandler: @escaping ([CLLocation], (any Error)?) -> Void) { _idle(); return completionHandler([], _unavailable()) }
  public func requestHistoricalLocations(purposeKey: String, sampleCount: Int) async throws -> [CLLocation] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[CLLocation], any Error>) in requestHistoricalLocations(purposeKey: purposeKey, sampleCount: sampleCount, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
}
#if !SIM_OBJC_RUNTIME
extension CLLocationManagerDelegate {
  public func locationManager(_ a: CLLocationManager, didUpdateTo: CLLocation, from: CLLocation) {  }
  public func locationManager(_ a: CLLocationManager, didFinishDeferredUpdatesWithError: (any Error)?) {  }
  public func locationManager(_ a: CLLocationManager, didFailRangingFor: CLBeaconIdentityConstraint, error: any Error) {  }
  public func locationManager(_ a: CLLocationManager, didRangeBeacons: [CLBeacon], in c: CLBeaconRegion) {  }
  public func locationManager(_ a: CLLocationManager, rangingBeaconsDidFailFor: CLBeaconRegion, withError: any Error) {  }
}
#endif
public protocol CLBodyIdentifiable: NSObjectProtocol {
}
extension CLLocationUpdate.Updates { public struct Iterator: @unchecked Sendable {
  init() {}
} }
extension CLGeocoder {
  public func geocodeAddressDictionary(_ a: [AnyHashable : Any], completionHandler: @escaping ([CLPlacemark]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func reverseGeocodeLocation(_ a: CLLocation) async throws -> [CLPlacemark] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[CLPlacemark], any Error>) in reverseGeocodeLocation(a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public func geocodeAddressString(_ a: String) async throws -> [CLPlacemark] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[CLPlacemark], any Error>) in geocodeAddressString(a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public func geocodeAddressString(_ a: String, in b: CLRegion? = nil) async throws -> [CLPlacemark] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[CLPlacemark], any Error>) in geocodeAddressString(a, in: b, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public func geocodeAddressDictionary(_ a: [AnyHashable : Any]) async throws -> [CLPlacemark] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[CLPlacemark], any Error>) in geocodeAddressDictionary(a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
public protocol CLLocationPushServiceExtension: NSObjectProtocol {
  func didReceiveLocationPushPayload(_ a: [String : Any], completion: @escaping () -> Void)
  func serviceExtensionWillTerminate()
}
extension CLLocationPushServiceExtension {
  public func didReceiveLocationPushPayload(_ a: [String : Any], completion: @escaping () -> Void) { completion() }
  public func serviceExtensionWillTerminate() {  }
}
public struct CLLocationPushServiceError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "CLLocationPushServiceErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var unknown: CLLocationPushServiceError.Code { .unknown }
  public static var missingPushExtension: CLLocationPushServiceError.Code { .missingPushExtension }
  public static var missingPushServerEnvironment: CLLocationPushServiceError.Code { .missingPushServerEnvironment }
  public static var missingEntitlement: CLLocationPushServiceError.Code { .missingEntitlement }
  public static var unsupportedPlatform: CLLocationPushServiceError.Code { .unsupportedPlatform }
}
extension CLLocationPushServiceError { public enum Code: Int, Sendable {
  /// `catch CLLocationPushServiceError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? CLLocationPushServiceError)?.code == code }
  case unknown = 0
  case missingPushExtension = 1
  case missingPushServerEnvironment = 2
  case missingEntitlement = 3
  case unsupportedPlatform = 4
} }
extension CLError {
  public static var rangingUnavailable: CLError.Code { .rangingUnavailable }
  public static var rangingFailure: CLError.Code { .rangingFailure }
  public static var regionMonitoringSetupDelayed: CLError.Code { .regionMonitoringSetupDelayed }
  public static var regionMonitoringResponseDelayed: CLError.Code { .regionMonitoringResponseDelayed }
  public static var geocodeFoundPartialResult: CLError.Code { .geocodeFoundPartialResult }
  public static var deferredFailed: CLError.Code { .deferredFailed }
  public static var deferredCanceled: CLError.Code { .deferredCanceled }
  public static var deferredAccuracyTooLow: CLError.Code { .deferredAccuracyTooLow }
  public static var deferredDistanceFiltered: CLError.Code { .deferredDistanceFiltered }
  public static var deferredNotUpdatingLocation: CLError.Code { .deferredNotUpdatingLocation }
  public static var historicalLocationError: CLError.Code { .historicalLocationError }
}
extension CLBeaconRegion {
  /// What a device that is a beacon itself advertises: the region's three numbers and how strong its signal is at one metre
  public func peripheralData(withMeasuredPower power: NSNumber? = nil) -> NSMutableDictionary {
    var data = withUnsafeBytes(of: uuid.uuid) { Data($0) }
    for part in [major, minor] { let n = part?.uint16Value ?? 0; data.append(contentsOf: [UInt8(n >> 8), UInt8(n & 255)]) }
    data.append(UInt8(bitPattern: power?.int8Value ?? -59))
    return NSMutableDictionary(dictionary: ["kCBAdvDataAppleBeaconKey": data])
  }
}
// let CLLocationDistanceMax: CLLocationDistance
// let kCLDistanceFilterNone: CLLocationDistance
// let kCLLocationAccuracyBestForNavigation: CLLocationAccuracy
// let kCLLocationAccuracyBest: CLLocationAccuracy
// let kCLLocationAccuracyNearestTenMeters: CLLocationAccuracy
// let kCLLocationAccuracyHundredMeters: CLLocationAccuracy
// let kCLLocationAccuracyKilometer: CLLocationAccuracy
// let kCLLocationAccuracyThreeKilometers: CLLocationAccuracy
// let kCLLocationAccuracyReduced: CLLocationAccuracy
// let kCLHeadingFilterNone: CLLocationDegrees
// let kCLLocationCoordinate2DInvalid: CLLocationCoordinate2D
public let CLLocationPushServiceErrorDomain: String = "CLLocationPushServiceErrorDomain"
public let kCLErrorUserInfoAlternateRegionKey: String = "kCLErrorUserInfoAlternateRegionKey"
public let CL_TARGET_SUPPORTS_CONDITIONS: Int32 = 1
