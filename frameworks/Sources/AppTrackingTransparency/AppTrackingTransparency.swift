@_exported import Foundation

/// Asking is answered with yes, or with no if SIM_TRACKING is "deny".
open class ATTrackingManager: NSObject, @unchecked Sendable {
  public enum AuthorizationStatus: UInt, Sendable { case notDetermined, restricted, denied, authorized }
  private static let key = "simulator.ATTrackingAsked"
  open class var trackingAuthorizationStatus: AuthorizationStatus {
    guard UserDefaults.standard.bool(forKey: key) else { return .notDetermined }
    return ProcessInfo.processInfo.environment["SIM_TRACKING"] == "deny" ? .denied : .authorized
  }
  open class func requestTrackingAuthorization(completionHandler completion: @escaping @Sendable (AuthorizationStatus) -> Void) {
    UserDefaults.standard.set(true, forKey: key)
    DispatchQueue.global().async { completion(trackingAuthorizationStatus) }
  }
  @discardableResult open class func requestTrackingAuthorization() async -> AuthorizationStatus {
    UserDefaults.standard.set(true, forKey: key)
    return trackingAuthorizationStatus
  }
}
