// The names of Apple's UserNotificationsUI, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics
import UserNotifications

func _missing<T>(_ what: String = #function) -> T { fatalError("UserNotificationsUI: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol UNNotificationContentExtension {
  func didReceive(_ a: UNNotification)
  func didReceive(_ a: UNNotificationResponse, completionHandler: @escaping (UNNotificationContentExtensionResponseOption) -> Void)
  var mediaPlayPauseButtonType: UNNotificationContentExtensionMediaPlayPauseButtonType { get }
  var mediaPlayPauseButtonFrame: CGRect { get }
  var mediaPlayPauseButtonTintColor: UIColor { get }
  func mediaPlay()
  func mediaPause()
}
extension UNNotificationContentExtension {
  public func didReceive(_ a: UNNotification) {  }
  public func didReceive(_ a: UNNotificationResponse, completionHandler: @escaping (UNNotificationContentExtensionResponseOption) -> Void) { completionHandler(.doNotDismiss) }
  public var mediaPlayPauseButtonType: UNNotificationContentExtensionMediaPlayPauseButtonType { .none }
  public var mediaPlayPauseButtonFrame: CGRect { .zero }
  public var mediaPlayPauseButtonTintColor: UIColor { .clear }
  public func mediaPlay() {  }
  public func mediaPause() {  }
}
public enum UNNotificationContentExtensionResponseOption: UInt, Sendable {
  case doNotDismiss
  case dismiss
  case dismissAndForwardAction
}
public enum UNNotificationContentExtensionMediaPlayPauseButtonType: UInt, Sendable {
  case none
  case `default`
  case overlay
}
