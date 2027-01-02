import FoundationAdditions
import UserNotifications

/// What a notification's own view can tell the system about the notification. Nothing shows such views yet, so its buttons are kept and the rest does nothing.
extension NSExtensionContext {
  public var notificationActions: [UNNotificationAction] { get { _simKept(self, "notificationActions") ?? [] } set { _simKeep(self, "notificationActions", newValue) } }
  public func dismissNotificationContentExtension() {}
  public func performNotificationDefaultAction() {}
  public func mediaPlayingStarted() {}
  public func mediaPlayingPaused() {}
}
