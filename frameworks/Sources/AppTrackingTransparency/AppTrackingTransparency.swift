@_exported import Foundation
import FoundationAdditions

/// The user is asked once. With SIM_TRACKING "allow" or "deny" that is the answer, without a question.
open class ATTrackingManager: NSObject, @unchecked Sendable {
  public enum AuthorizationStatus: UInt, Sendable { case notDetermined, restricted, denied, authorized }
  private static let key = "simulator.ATTrackingAsked"
  private static let refusedKey = "simulator.ATTrackingRefused"
  private class var fixed: String? { ProcessInfo.processInfo.environment["SIM_TRACKING"] }
  open class var trackingAuthorizationStatus: AuthorizationStatus {
    guard UserDefaults.standard.bool(forKey: key) else { return .notDetermined }
    return fixed.map { $0 == "deny" } ?? UserDefaults.standard.bool(forKey: refusedKey) ? .denied : .authorized
  }
  @preconcurrency open class func requestTrackingAuthorization(completionHandler completion: @escaping @Sendable (AuthorizationStatus) -> Void) {
    let finish: @Sendable () -> Void = { UserDefaults.standard.set(true, forKey: key); DispatchQueue.global().async { completion(trackingAuthorizationStatus) } }
    if fixed != nil || UserDefaults.standard.bool(forKey: key) { return finish() }
    simulatorAsk(forAccessTo: "tracking", purposes: ["NSUserTrackingUsageDescription"], title: "Allow “\(simulatorAppName)” to track your activity across other companies’ apps and websites?", refuse: "Ask App Not to Track") { allowed in
      UserDefaults.standard.set(!allowed, forKey: refusedKey); finish()
    }
  }
  @discardableResult open class func requestTrackingAuthorization() async -> AuthorizationStatus {
    await withCheckedContinuation { done in requestTrackingAuthorization { done.resume(returning: $0) } }
  }
}
