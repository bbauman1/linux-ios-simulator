// The delegate of a location manager for Objective-C, with optional members. frameworks/Sources/CoreLocation has the one for stock Swift, where they have defaults.
import Foundation

@objc(CLLocationManagerDelegate) public protocol CLLocationManagerDelegate: NSObjectProtocol {
  @objc optional func locationManagerDidChangeAuthorization(_ manager: CLLocationManager)
  @objc(locationManager:didChangeAuthorizationStatus:) optional func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus)
  @objc optional func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation])
  @objc optional func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error)
  @objc optional func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading)
  @objc optional func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool
  @objc(locationManager:didDetermineState:forRegion:) optional func locationManager(_ manager: CLLocationManager, didDetermineState state: CLRegionState, for region: CLRegion)
  @objc optional func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion)
  @objc optional func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion)
  @objc(locationManager:didStartMonitoringForRegion:) optional func locationManager(_ manager: CLLocationManager, didStartMonitoringFor region: CLRegion)
  @objc(locationManager:monitoringDidFailForRegion:withError:) optional func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: any Error)
  @objc(locationManager:didRangeBeacons:satisfyingConstraint:) optional func locationManager(_ manager: CLLocationManager, didRange beacons: [CLBeacon], satisfying beaconConstraint: CLBeaconIdentityConstraint)
  @objc optional func locationManager(_ manager: CLLocationManager, didVisit visit: CLVisit)
  @objc optional func locationManagerDidPauseLocationUpdates(_ manager: CLLocationManager)
  @objc optional func locationManagerDidResumeLocationUpdates(_ manager: CLLocationManager)
  @objc(locationManager:didUpdateToLocation:fromLocation:) optional func locationManager(_ manager: CLLocationManager, didUpdateTo newLocation: CLLocation, from oldLocation: CLLocation)
  @objc(locationManager:didRangeBeacons:inRegion:) optional func locationManager(_ manager: CLLocationManager, didRangeBeacons beacons: [CLBeacon], in region: CLBeaconRegion)
  @objc(locationManager:rangingBeaconsDidFailForRegion:withError:) optional func locationManager(_ manager: CLLocationManager, rangingBeaconsDidFailFor region: CLBeaconRegion, withError error: any Error)
  @objc(locationManager:didFailRangingBeaconsForConstraint:error:) optional func locationManager(_ manager: CLLocationManager, didFailRangingFor beaconConstraint: CLBeaconIdentityConstraint, error: any Error)
  @objc optional func locationManager(_ manager: CLLocationManager, didFinishDeferredUpdatesWithError error: (any Error)?)
}
// What the manager does where its delegate has no method.
extension CLLocationManagerDelegate {
  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) { locationManagerDidChangeAuthorization?(manager) }
  func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) { if !responds(to: #selector(CLLocationManagerDelegate.locationManagerDidChangeAuthorization)) { self.locationManager?(manager, didChangeAuthorization: status) } }
  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    self.locationManager?(manager, didUpdateLocations: locations)
    if !responds(to: #selector(CLLocationManagerDelegate.locationManager(_:didUpdateLocations:))), let last = locations.last { self.locationManager?(manager, didUpdateTo: last, from: last) }
  }
  func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) { self.locationManager?(manager, didFailWithError: error) }
  func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) { self.locationManager?(manager, didUpdateHeading: newHeading) }
  func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { locationManagerShouldDisplayHeadingCalibration?(manager) ?? false }
  func locationManager(_ manager: CLLocationManager, didDetermineState state: CLRegionState, for region: CLRegion) { self.locationManager?(manager, didDetermineState: state, for: region) }
  func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) { self.locationManager?(manager, didEnterRegion: region) }
  func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) { self.locationManager?(manager, didExitRegion: region) }
  func locationManager(_ manager: CLLocationManager, didStartMonitoringFor region: CLRegion) { self.locationManager?(manager, didStartMonitoringFor: region) }
  func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: any Error) { self.locationManager?(manager, monitoringDidFailFor: region, withError: error) }
  func locationManager(_ manager: CLLocationManager, didRange beacons: [CLBeacon], satisfying beaconConstraint: CLBeaconIdentityConstraint) { self.locationManager?(manager, didRange: beacons, satisfying: beaconConstraint) }
  func locationManager(_ manager: CLLocationManager, didVisit visit: CLVisit) { self.locationManager?(manager, didVisit: visit) }
  func locationManagerDidPauseLocationUpdates(_ manager: CLLocationManager) { locationManagerDidPauseLocationUpdates?(manager) }
  func locationManagerDidResumeLocationUpdates(_ manager: CLLocationManager) { locationManagerDidResumeLocationUpdates?(manager) }
}
