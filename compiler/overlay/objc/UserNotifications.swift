// Objective-C code makes these objects with class methods, which Swift has as initializers.
import CoreLocation
import Foundation

extension UNNotificationRequest {
  @objc(requestWithIdentifier:content:trigger:) public class func _request(_ identifier: String, content: UNNotificationContent, trigger: UNNotificationTrigger?) -> UNNotificationRequest {
    UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
  }
}
extension UNTimeIntervalNotificationTrigger {
  @objc(triggerWithTimeInterval:repeats:) public class func _trigger(_ interval: TimeInterval, repeats: Bool) -> UNTimeIntervalNotificationTrigger {
    UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: repeats)
  }
}
extension UNCalendarNotificationTrigger {
  @objc(triggerWithDateMatchingComponents:repeats:) public class func _trigger(_ components: DateComponents, repeats: Bool) -> UNCalendarNotificationTrigger {
    UNCalendarNotificationTrigger(dateMatching: components, repeats: repeats)
  }
}
extension UNNotificationSound {
  @objc(soundNamed:) public class func _sound(_ name: String) -> UNNotificationSound { UNNotificationSound(named: UNNotificationSoundName(name)) }
}
extension UNNotificationAttachment {
  @objc(attachmentWithIdentifier:URL:options:error:) public class func _attachment(_ identifier: String, url: URL, options: [AnyHashable: Any]?) throws -> UNNotificationAttachment {
    try UNNotificationAttachment(identifier: identifier, url: url, options: options)
  }
}
extension UNNotificationActionIcon {
  @objc(iconWithSystemImageName:) public class func _icon(system name: String) -> UNNotificationActionIcon { UNNotificationActionIcon(systemImageName: name) }
  @objc(iconWithTemplateImageName:) public class func _icon(template name: String) -> UNNotificationActionIcon { UNNotificationActionIcon(templateImageName: name) }
}
extension UNNotificationAction {
  @objc(actionWithIdentifier:title:options:) public class func _action(_ identifier: String, title: String, options: UNNotificationActionOptions) -> UNNotificationAction {
    UNNotificationAction(identifier: identifier, title: title, options: options)
  }
  @objc(actionWithIdentifier:title:options:icon:) public class func _action(_ identifier: String, title: String, options: UNNotificationActionOptions, icon: UNNotificationActionIcon?) -> UNNotificationAction {
    UNNotificationAction(identifier: identifier, title: title, options: options, icon: icon)
  }
}
extension UNTextInputNotificationAction {
  @objc(actionWithIdentifier:title:options:textInputButtonTitle:textInputPlaceholder:)
  public class func _action(_ identifier: String, title: String, options: UNNotificationActionOptions, button: String, placeholder: String) -> UNTextInputNotificationAction {
    UNTextInputNotificationAction(identifier: identifier, title: title, options: options, textInputButtonTitle: button, textInputPlaceholder: placeholder)
  }
}
extension UNNotificationCategory {
  @objc(categoryWithIdentifier:actions:intentIdentifiers:options:)
  public class func _category(_ identifier: String, actions: [UNNotificationAction], intents: [String], options: UNNotificationCategoryOptions) -> UNNotificationCategory {
    UNNotificationCategory(identifier: identifier, actions: actions, intentIdentifiers: intents, options: options)
  }
  @objc(categoryWithIdentifier:actions:intentIdentifiers:hiddenPreviewsBodyPlaceholder:options:)
  public class func _category(_ identifier: String, actions: [UNNotificationAction], intents: [String], hidden: String, options: UNNotificationCategoryOptions) -> UNNotificationCategory {
    UNNotificationCategory(identifier: identifier, actions: actions, intentIdentifiers: intents, hiddenPreviewsBodyPlaceholder: hidden, options: options)
  }
}
extension UNLocationNotificationTrigger {
  @objc(triggerWithRegion:repeats:) public class func _trigger(_ region: CLRegion, repeats: Bool) -> UNLocationNotificationTrigger { UNLocationNotificationTrigger(region: region, repeats: repeats) }
}

// Swift's delegate has async methods too, which a protocol of Objective-C can't have next to those with a completion handler. So code in Objective-C gets
// a protocol of its own, in UserNotifications.more.h, and a stand-in passes the calls on.
@objc private protocol DelegateCalls {
  @objc(userNotificationCenter:willPresentNotification:withCompletionHandler:) optional func present(_ center: UNUserNotificationCenter, _ notification: UNNotification, _ done: @escaping (UNNotificationPresentationOptions) -> Void)
  @objc(userNotificationCenter:didReceiveNotificationResponse:withCompletionHandler:) optional func receive(_ center: UNUserNotificationCenter, _ response: UNNotificationResponse, _ done: @escaping () -> Void)
  @objc(userNotificationCenter:openSettingsForNotification:) optional func settings(_ center: UNUserNotificationCenter, _ notification: UNNotification?)
}
private final class StandIn: NSObject, UNUserNotificationCenterDelegate {
  weak var object: AnyObject?
  private var calls: (any DelegateCalls)? { object.map { unsafeBitCast($0, to: (any DelegateCalls).self) } }
  init(_ object: AnyObject) { self.object = object }
  func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler done: @escaping @Sendable (UNNotificationPresentationOptions) -> Void) {
    if calls?.present?(center, notification, done) == nil { done([]) }
  }
  func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler done: @escaping @Sendable () -> Void) {
    if calls?.receive?(center, response, done) == nil { done() }
  }
  func userNotificationCenter(_ center: UNUserNotificationCenter, openSettingsFor notification: UNNotification?) { calls?.settings?(center, notification) }
}
private nonisolated(unsafe) var standIn: StandIn?
public extension UNUserNotificationCenter {
  @objc(delegate) var _delegate: AnyObject? {
    get { (delegate as? StandIn)?.object ?? delegate }
    set {
      if let swift = newValue as? any UNUserNotificationCenterDelegate { standIn = nil; delegate = swift } else { standIn = newValue.map(StandIn.init); delegate = standIn }
    }
  }
}
