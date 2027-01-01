import Foundation

// The names under which the notifications had their place in NSNotification.Name.
extension NSNotification.Name {
  public static let GCControllerUserCustomizationsDidChange = Self("GCControllerUserCustomizationsDidChangeNotification")
  public static let GCMouseDidBecomeCurrent = Self("GCMouseDidBecomeCurrentNotification")
  public static let GCMouseDidStopBeingCurrent = Self("GCMouseDidStopBeingCurrentNotification")
  public static let GCRacingWheelDidConnect = Self("GCRacingWheelDidConnectNotification")
  public static let GCRacingWheelDidDisconnect = Self("GCRacingWheelDidDisconnectNotification")
  public static let GCSpatialAccessoryDidConnect = Self("GCSpatialAccessoryDidConnectNotification")
  public static let GCSpatialAccessoryDidDisconnect = Self("GCSpatialAccessoryDidDisconnectNotification")
  public static let GCStylusDidConnect = Self("GCStylusDidConnectNotification")
  public static let GCStylusDidDisconnect = Self("GCStylusDidDisconnectNotification")
}
