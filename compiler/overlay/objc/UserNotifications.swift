// Objective-C code makes these objects with class methods, which Swift has as initializers.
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
