// The names of Apple's AccessoryNotifications, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import UniformTypeIdentifiers

func _missing<T>(_ what: String = #function) -> T { fatalError("AccessoryNotifications: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class AccessoryNotificationCenter: NSObject, @unchecked Sendable {
}
public enum ForwardingDecision: Sendable {
  case allow
  case deny
  case limited
  case undetermined
}
open class NotificationsForwarding: NSObject, @unchecked Sendable {
  public convenience init(_ a: @escaping () -> any NotificationsForwarding.AccessoryNotificationsHandler) { self.init() }
}
extension NotificationsForwarding { open class Session: NSObject, @unchecked Sendable {
} }
extension NotificationsForwarding { public protocol AccessoryNotificationsSession {
  func sendResponse(_ a: NotificationResponse) async throws
  func removeNotifications(identifiers: [AccessoryNotification.Identifier]) async throws
  func removeNotifications(withIdentifiers: [String], sourceIdentifier: String) async throws
} }
extension NotificationsForwarding.AccessoryNotificationsSession {
  public func sendResponse(_ a: NotificationResponse) async throws { throw _unavailable() }
  public func removeNotifications(identifiers: [AccessoryNotification.Identifier]) async throws { throw _unavailable() }
  public func removeNotifications(withIdentifiers: [String], sourceIdentifier: String) async throws { throw _unavailable() }
}
extension NotificationsForwarding { public protocol AccessoryNotificationsHandler {
  func didActivate(for a: NotificationsForwarding.Session)
  func didInvalidate()
  func addNotification(_ a: AccessoryNotification, alertingContext: AlertingContext) async throws -> Bool
  func updateNotification(_ a: AccessoryNotification)
  func removeNotification(identifier: AccessoryNotification.Identifier)
  func removeAllNotifications()
} }
extension NotificationsForwarding.AccessoryNotificationsHandler {
  public func didActivate(for a: NotificationsForwarding.Session) {  }
  public func didInvalidate() {  }
  public func addNotification(_ a: AccessoryNotification, alertingContext: AlertingContext) async throws -> Bool { throw _unavailable() }
  public func updateNotification(_ a: AccessoryNotification) {  }
  public func removeNotification(identifier: AccessoryNotification.Identifier) {  }
  public func removeAllNotifications() {  }
}
public struct AccessoryNotification: @unchecked Sendable {
  public var title: String? = nil
  public var subtitle: String? = nil
  public var body: NSAttributedString? = nil
  public var summary: NSAttributedString? = nil
  private var _attributes: AccessoryNotification.Attributes?; public var attributes: AccessoryNotification.Attributes { get { _attributes ?? AccessoryNotification.Attributes() } set { _attributes = newValue } }
  public var attachments: [AccessoryNotification.File] = []
  public var sourceIcon: AccessoryNotification.File? = nil
  public var contextIcon: AccessoryNotification.File? = nil
  private var _identifier: AccessoryNotification.Identifier?; public var identifier: AccessoryNotification.Identifier { get { _identifier ?? AccessoryNotification.Identifier() } set { _identifier = newValue } }
  public var threadIdentifier: String? = nil
  public var sourceName: String = ""
  public var deliveryDate: Date = Date(timeIntervalSince1970: 0)
  public var displayDate: AccessoryNotification.DisplayDate = .deliveryDate
  public var actions: [AccessoryNotification.Action] = []
  public init(identifier: AccessoryNotification.Identifier, sourceName: String, deliveryDate: Date, displayDate: AccessoryNotification.DisplayDate, title: String? = nil, subtitle: String? = nil, body: NSAttributedString? = nil, threadIdentifier: String? = nil, attributes: AccessoryNotification.Attributes, summary: NSAttributedString? = nil, actions: [AccessoryNotification.Action], sourceIcon: AccessoryNotification.File? = nil, contextIcon: AccessoryNotification.File? = nil, attachments: [AccessoryNotification.File]) { self.identifier = identifier; self.sourceName = sourceName; self.deliveryDate = deliveryDate; self.displayDate = displayDate; self.title = title; self.subtitle = subtitle; self.body = body; self.threadIdentifier = threadIdentifier; self.attributes = attributes; self.summary = summary; self.actions = actions; self.sourceIcon = sourceIcon; self.contextIcon = contextIcon; self.attachments = attachments }
  init() {}
}
extension AccessoryNotification { public struct Attributes: @unchecked Sendable {
  private var _which = ""
  public static var critical: AccessoryNotification.Attributes { var it = Attributes(); it._which = "critical"; return it }
  public static var priority: AccessoryNotification.Attributes { var it = Attributes(); it._which = "priority"; return it }
  public static var timeSensitive: AccessoryNotification.Attributes { var it = Attributes(); it._which = "timeSensitive"; return it }
  init() {}
} }
extension AccessoryNotification { public struct File: @unchecked Sendable {
  public var url: URL = URL(fileURLWithPath: "/")
  private var _type: UTType?; public var type: UTType { get { _type ?? .data } set { _type = newValue } }
  init() {}
} }
extension AccessoryNotification { public struct Identifier: @unchecked Sendable {
  public var notificationIdentifier: String = ""
  public var sourceIdentifier: String = ""
  public init(notificationIdentifier: String, sourceIdentifier: String) { self.notificationIdentifier = notificationIdentifier; self.sourceIdentifier = sourceIdentifier }
  init() {}
} }
extension AccessoryNotification { public enum DisplayDate: Sendable {
  case allDayDate(Date)
  case contentDate(Date)
  case deliveryDate
  case hideDate
} }
extension AccessoryNotification { public struct Action: @unchecked Sendable {
  public var identifier: String = ""
  public var title: String? = nil
  public var type: AccessoryNotification.Action.ActionType = .dismiss
  public var isDestructive: Bool = false
  public init(identifier: String, title: String? = nil, type: AccessoryNotification.Action.ActionType) { self.identifier = identifier; self.title = title; self.type = type }
  public init(identifier: String, title: String? = nil, type: AccessoryNotification.Action.ActionType, isDestructive: Bool) { self.identifier = identifier; self.title = title; self.type = type; self.isDestructive = isDestructive }
  init() {}
} }
extension AccessoryNotification.Action { public enum ActionType: Sendable {
  case dismiss
  case background
  case textInput(placeholder: String)
} }
public struct AlertingContext: @unchecked Sendable {
  public var shouldAlert: Bool = false
  public var notificationCanAlert: Bool = false
  public var isSuppressedByFocus: Bool = false
  public var kind: AlertingContext.Kind = .notification
  public var sound: AlertingContext.Sound? = nil
  public init(notificationCanAlert: Bool, suppressedByFocus: Bool, kind: AlertingContext.Kind, sound: AlertingContext.Sound? = nil) { self.notificationCanAlert = notificationCanAlert; self.kind = kind; self.sound = sound }
  init() {}
}
extension AlertingContext { public enum Kind: Sendable {
  case notification
  case incomingCall
  case alarm
  case timer
  case activeCall
} }
extension AlertingContext { public struct Sound: @unchecked Sendable {
  public var shouldIgnoreSilentMode: Bool = false
  init() {}
} }
public struct NotificationResponse: @unchecked Sendable {
  public var actionIdentifier: String = ""
  public var notificationIdentifier: String = ""
  public var sourceIdentifier: String = ""
  public var userText: String? = nil
  public init(sourceIdentifier: String, notificationIdentifier: String, actionIdentifier: String, userText: String? = nil) { self.sourceIdentifier = sourceIdentifier; self.notificationIdentifier = notificationIdentifier; self.actionIdentifier = actionIdentifier; self.userText = userText }
  init() {}
}
public enum AccessoryError: Swift.Error, Sendable {
  case unsupportedAccessory
  case unsupportedPlatform
  case accessoryNotificationsUnavailable
  case invalidNotificationResponse
  case coordinationTimeout
  case internalInconsistency
}
