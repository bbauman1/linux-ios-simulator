// What UIKit says about how the app was started. Nothing here hands work over or taps a notification to start one.
extension UNNotificationResponse {
  /// The window that the tap belongs to. An app has one here.
  @MainActor @preconcurrency public var targetScene: UIScene? { UIApplication.shared.connectedScenes.first }
}
extension UIScene.ConnectionOptions {
  public var userActivities: Set<NSUserActivity> { [] }
  public var notificationResponse: UNNotificationResponse? { nil }
}
