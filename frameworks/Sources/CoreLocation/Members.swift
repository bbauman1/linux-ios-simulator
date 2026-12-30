// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import Foundation
import FoundationAdditions

extension CLLocationManager {
  public var headingBody: (any CLBodyIdentifiable)? { get { _simKept(self, "headingBody") ?? nil } set { _simKeep(self, "headingBody", newValue) } }
  public var purpose: String? { get { _simKept(self, "purpose") ?? nil } set { _simKeep(self, "purpose", newValue) } }
  public var rangedRegions: Set<CLRegion> { get { _simKept(self, "rangedRegions") ?? [] } set { _simKeep(self, "rangedRegions", newValue) } }
  public func startMonitoringLocationPushes(completion: ((Data?, (any Error)?) -> Void)? = nil) { completion?(nil, _unavailable()) }
  public func startMonitoringLocationPushes() async throws -> Data { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Data, any Error>) in startMonitoringLocationPushes(completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
extension CLRegion {
}
extension CLBeacon {
  public var proximityUUID: UUID { get { _simKept(self, "proximityUUID") ?? UUID() } set { _simKeep(self, "proximityUUID", newValue) } }
  public var timestamp: Date { get { _simKept(self, "timestamp") ?? Date(timeIntervalSince1970: 0) } set { _simKeep(self, "timestamp", newValue) } }
}
extension CLPlacemark {
  public var addressDictionary: [AnyHashable : Any]? { get { _simKept(self, "addressDictionary") ?? nil } set { _simKeep(self, "addressDictionary", newValue) } }
}
extension CLError {
}
extension CLBeaconRegion {
  public var beaconIdentityConstraint: CLBeaconIdentityConstraint { get { _simKept(self, "beaconIdentityConstraint") ?? _missing() } set { _simKeep(self, "beaconIdentityConstraint", newValue) } }
  public var notifyEntryStateOnDisplay: Bool { get { _simKept(self, "notifyEntryStateOnDisplay") ?? false } set { _simKeep(self, "notifyEntryStateOnDisplay", newValue) } }
}
extension CLBeaconIdentityConstraint {
  public var major: UInt16? { get { _simKept(self, "major") ?? nil } set { _simKeep(self, "major", newValue) } }
  public var minor: UInt16? { get { _simKept(self, "minor") ?? nil } set { _simKeep(self, "minor", newValue) } }
}
