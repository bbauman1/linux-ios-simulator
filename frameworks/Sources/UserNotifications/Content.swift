import CoreLocation
import Foundation

public let UNNotificationDefaultActionIdentifier = "com.apple.UNNotificationDefaultActionIdentifier"
public let UNNotificationDismissActionIdentifier = "com.apple.UNNotificationDismissActionIdentifier"
public let UNErrorDomain = "UNErrorDomain"
public struct UNError: CustomNSError, Error, Sendable {
  public enum Code: Int, Sendable { case notificationsNotAllowed = 1, attachmentInvalidURL = 100, attachmentUnrecognizedType, attachmentInvalidFileSize, attachmentNotInDataStore, attachmentMoveIntoDataStoreFailed, attachmentCorrupt, notificationInvalidNoDate = 1400, notificationInvalidNoContent, badgeInputInvalid = 1600 }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { UNErrorDomain }
  public var errorCode: Int { code.rawValue }
}
#if !SIM_OBJC_RUNTIME  // compiler/overlay/objc has these.
public struct UNAuthorizationOptions: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let badge = Self(rawValue: 1), sound = Self(rawValue: 2), alert = Self(rawValue: 4), carPlay = Self(rawValue: 8), criticalAlert = Self(rawValue: 16)
  public static let providesAppNotificationSettings = Self(rawValue: 32), provisional = Self(rawValue: 64), announcement = Self(rawValue: 128), timeSensitive = Self(rawValue: 256)
}
#endif
#if !SIM_OBJC_RUNTIME  // compiler/overlay/objc has these.
public struct UNNotificationPresentationOptions: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let badge = Self(rawValue: 1), sound = Self(rawValue: 2), alert = Self(rawValue: 4), list = Self(rawValue: 8), banner = Self(rawValue: 16)
}
#endif
/*@objc(UNAuthorizationStatus)*/ public enum UNAuthorizationStatus: Int, Sendable { case notDetermined, denied, authorized, provisional, ephemeral }
/*@objc(UNNotificationSetting)*/ public enum UNNotificationSetting: Int, Sendable { case notSupported, disabled, enabled }
/*@objc(UNAlertStyle)*/ public enum UNAlertStyle: Int, Sendable { case none, banner, alert }
/*@objc(UNShowPreviewsSetting)*/ public enum UNShowPreviewsSetting: Int, Sendable { case always, whenAuthenticated, never }
/*@objc(UNNotificationInterruptionLevel)*/ public enum UNNotificationInterruptionLevel: UInt, Sendable { case passive, active, timeSensitive, critical }

public struct UNNotificationSoundName: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ rawValue: String) { self.rawValue = rawValue } }
/*@objc(UNNotificationSound)*/ /*@objcMembers*/ open class UNNotificationSound: NSObject, @unchecked Sendable {
  let name: String?
  init(_ name: String?) { self.name = name }
  public convenience init(named name: UNNotificationSoundName) { self.init(name.rawValue) }
  /*@objc(defaultSound)*/ open class var `default`: UNNotificationSound { UNNotificationSound(nil) }
  /*@objc(defaultCriticalSound)*/ open class var defaultCritical: UNNotificationSound { UNNotificationSound(nil) }
  open class func criticalSoundNamed(_ name: UNNotificationSoundName, withAudioVolume volume: Float = 1) -> UNNotificationSound { UNNotificationSound(name.rawValue) }
  open override func isEqual(_ object: Any?) -> Bool { (object as? UNNotificationSound)?.name == name }
  open override var hash: Int { name.hashValue }
}
/*@objc(UNNotificationAttachment)*/ /*@objcMembers*/ open class UNNotificationAttachment: NSObject, @unchecked Sendable {
  public let identifier: String, url: URL, type: String
  public init(identifier: String, url: URL, options: [AnyHashable: Any]? = nil) throws {
    guard url.isFileURL, FileManager.default.fileExists(atPath: url.path) else { throw UNError(.attachmentInvalidURL) }
    self.identifier = identifier.isEmpty ? UUID().uuidString : identifier; self.url = url
    type = options?["UNNotificationAttachmentOptionsTypeHintKey"] as? String ?? url.pathExtension
  }
}

/// What a notification can be about, such as a message that somebody sent. Only the system's intents are meant to say so.
public protocol UNNotificationContentProviding: NSObjectProtocol {}
/*@objc(UNNotificationContent)*/ /*@objcMembers*/ open class UNNotificationContent: NSObject, NSCopying, NSMutableCopying, @unchecked Sendable {
  struct Values {
    var title = "", subtitle = "", body = "", badge: NSNumber?, sound: UNNotificationSound?, category = "", thread = "", userInfo: [AnyHashable: Any] = [:], attachments: [UNNotificationAttachment] = []
    var launchImage = "", target: String?, level = UNNotificationInterruptionLevel.active, relevance = 0.0, filter: String?, summary = "", summaryCount = 0
    var entities: [any Sendable] = []
  }
  /// The identifiers of App Intents, which this module doesn't know. _UserNotifications_AppIntents gives them their type.
  public var _entities: [any Sendable] { get { values.entities } set { values.entities = newValue } }
  var values = Values()
  public override init() { super.init() }
  init(_ values: Values) { self.values = values }
  open var title: String { values.title }
  open var subtitle: String { values.subtitle }
  open var body: String { values.body }
  open var badge: NSNumber? { values.badge }
  open var sound: UNNotificationSound? { values.sound }
  open var categoryIdentifier: String { values.category }
  open var threadIdentifier: String { values.thread }
  open var userInfo: [AnyHashable: Any] { values.userInfo }
  open var attachments: [UNNotificationAttachment] { values.attachments }
  open var launchImageName: String { values.launchImage }
  open var targetContentIdentifier: String? { values.target }
  open var interruptionLevel: UNNotificationInterruptionLevel { values.level }
  open var relevanceScore: Double { values.relevance }
  open var filterCriteria: String? { values.filter }
  open func copy(with zone: NSZone? = nil) -> Any { UNNotificationContent(values) }
  open func mutableCopy(with zone: NSZone? = nil) -> Any { let copy = UNMutableNotificationContent(); copy.values = values; return copy }
  /// The same content. Apple's adds the sender's name and picture, which banners here don't show.
  open func updating(from provider: any UNNotificationContentProviding) throws -> UNNotificationContent { UNNotificationContent(values) }
}
/*@objc(UNMutableNotificationContent)*/ /*@objcMembers*/ open class UNMutableNotificationContent: UNNotificationContent, @unchecked Sendable {
  open override var title: String { get { values.title } set { values.title = newValue } }
  open override var subtitle: String { get { values.subtitle } set { values.subtitle = newValue } }
  open override var body: String { get { values.body } set { values.body = newValue } }
  open override var badge: NSNumber? { get { values.badge } set { values.badge = newValue } }
  open override var sound: UNNotificationSound? { get { values.sound } set { values.sound = newValue } }
  open override var categoryIdentifier: String { get { values.category } set { values.category = newValue } }
  open override var threadIdentifier: String { get { values.thread } set { values.thread = newValue } }
  open override var userInfo: [AnyHashable: Any] { get { values.userInfo } set { values.userInfo = newValue } }
  open override var attachments: [UNNotificationAttachment] { get { values.attachments } set { values.attachments = newValue } }
  open override var launchImageName: String { get { values.launchImage } set { values.launchImage = newValue } }
  open override var targetContentIdentifier: String? { get { values.target } set { values.target = newValue } }
  open override var interruptionLevel: UNNotificationInterruptionLevel { get { values.level } set { values.level = newValue } }
  open override var relevanceScore: Double { get { values.relevance } set { values.relevance = newValue } }
  open override var filterCriteria: String? { get { values.filter } set { values.filter = newValue } }
}
extension NSString {
  /// Looks the text up in the app's Localizable.strings.
  public class func localizedUserNotificationString(forKey key: String, arguments: [Any]?) -> String {
    let format = Bundle.main.localizedString(forKey: key, value: nil, table: nil)
    return String(format: format, arguments: (arguments ?? []).map { $0 as? any CVarArg ?? NSString(string: "\($0)") })
  }
}

// MARK: Triggers
/*@objc(UNNotificationTrigger)*/ /*@objcMembers*/ open class UNNotificationTrigger: NSObject, @unchecked Sendable {
  public let repeats: Bool
  init(repeats: Bool) { self.repeats = repeats }
  func next(after date: Date) -> Date? { nil }
}
/*@objc(UNPushNotificationTrigger)*/ /*@objcMembers*/ open class UNPushNotificationTrigger: UNNotificationTrigger, @unchecked Sendable {}
/*@objc(UNTimeIntervalNotificationTrigger)*/ /*@objcMembers*/ open class UNTimeIntervalNotificationTrigger: UNNotificationTrigger, @unchecked Sendable {
  public let timeInterval: TimeInterval
  var made = Date(), isKept = false  // kept from the last time the app ran
  public init(timeInterval: TimeInterval, repeats: Bool) {
    precondition(timeInterval > 0, "time interval must be greater than 0")
    precondition(!repeats || timeInterval >= 60, "time interval must be at least 60 if repeating")
    self.timeInterval = timeInterval; super.init(repeats: repeats)
  }
  override func next(after date: Date) -> Date? { isKept ? nextTriggerDate() : date.addingTimeInterval(timeInterval) }
  open func nextTriggerDate() -> Date? {
    if !repeats { let date = made.addingTimeInterval(timeInterval); return date > Date() ? date : nil }
    return made.addingTimeInterval((floor(Date().timeIntervalSince(made) / timeInterval) + 1) * timeInterval)
  }
}
/*@objc(UNCalendarNotificationTrigger)*/ /*@objcMembers*/ open class UNCalendarNotificationTrigger: UNNotificationTrigger, @unchecked Sendable {
  public let dateComponents: DateComponents
  public init(dateMatching dateComponents: DateComponents, repeats: Bool) { self.dateComponents = dateComponents; super.init(repeats: repeats) }
  override func next(after date: Date) -> Date? {
    var calendar = dateComponents.calendar ?? .current
    if let zone = dateComponents.timeZone { calendar.timeZone = zone }
    var wanted = dateComponents; wanted.calendar = nil; wanted.timeZone = nil
    return calendar.nextDate(after: date, matching: wanted, matchingPolicy: .nextTime)
  }
  open func nextTriggerDate() -> Date? { next(after: Date()) }
}
/// Fires when the device enters or leaves a place, as the region's `notifyOnEntry` and `notifyOnExit` say. The app needs permission for the place too.
/*@objc(UNLocationNotificationTrigger)*/ /*@objcMembers*/ open class UNLocationNotificationTrigger: UNNotificationTrigger, @unchecked Sendable {
  /*@NSCopying*/ public let region: CLRegion
  public init(region: CLRegion, repeats: Bool) { self.region = region; super.init(repeats: repeats) }
}
/// Watches the place of one request for as long as it exists.
final class RegionWatch: NSObject, CLLocationManagerDelegate {
  private let manager = CLLocationManager(), fire: () -> Void
  init(_ region: CLRegion, _ fire: @escaping () -> Void) { self.fire = fire; super.init(); manager.delegate = self; manager.startMonitoring(for: region) }
  func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) { fire() }
  func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) { fire() }
}

// MARK: Requests, notifications and answers
/*@objc(UNNotificationRequest)*/ /*@objcMembers*/ open class UNNotificationRequest: NSObject, NSCopying, @unchecked Sendable {
  public let identifier: String, content: UNNotificationContent, trigger: UNNotificationTrigger?
  public init(identifier: String, content: UNNotificationContent, trigger: UNNotificationTrigger?) {
    self.identifier = identifier; self.content = content.copy() as! UNNotificationContent; self.trigger = trigger
  }
  open func copy(with zone: NSZone? = nil) -> Any { self }
}
/*@objc(UNNotification)*/ /*@objcMembers*/ open class UNNotification: NSObject, @unchecked Sendable {
  public let date: Date, request: UNNotificationRequest
  init(_ request: UNNotificationRequest, _ date: Date = Date()) { self.request = request; self.date = date }
}
/*@objc(UNNotificationResponse)*/ /*@objcMembers*/ open class UNNotificationResponse: NSObject, @unchecked Sendable {
  public let notification: UNNotification, actionIdentifier: String
  init(_ notification: UNNotification, _ action: String) { self.notification = notification; actionIdentifier = action }
}
/*@objc(UNTextInputNotificationResponse)*/ /*@objcMembers*/ open class UNTextInputNotificationResponse: UNNotificationResponse, @unchecked Sendable {
  public let userText: String
  init(_ notification: UNNotification, _ action: String, _ text: String) { userText = text; super.init(notification, action) }
}

// MARK: Actions and categories
#if !SIM_OBJC_RUNTIME  // compiler/overlay/objc has these.
public struct UNNotificationActionOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let authenticationRequired = Self(rawValue: 1), destructive = Self(rawValue: 2), foreground = Self(rawValue: 4) }
#endif
/*@objc(UNNotificationActionIcon)*/ /*@objcMembers*/ open class UNNotificationActionIcon: NSObject, @unchecked Sendable {
  let name: String, system: Bool
  init(_ name: String, _ system: Bool) { self.name = name; self.system = system }
  public convenience init(systemImageName name: String) { self.init(name, true) }
  public convenience init(templateImageName name: String) { self.init(name, false) }
}
/*@objc(UNNotificationAction)*/ /*@objcMembers*/ open class UNNotificationAction: NSObject, @unchecked Sendable {
  public let identifier: String, title: String, options: UNNotificationActionOptions, icon: UNNotificationActionIcon?
  public init(identifier: String, title: String, options: UNNotificationActionOptions = [], icon: UNNotificationActionIcon? = nil) { self.identifier = identifier; self.title = title; self.options = options; self.icon = icon }
}
/*@objc(UNTextInputNotificationAction)*/ /*@objcMembers*/ open class UNTextInputNotificationAction: UNNotificationAction, @unchecked Sendable {
  public let textInputButtonTitle: String, textInputPlaceholder: String
  public init(identifier: String, title: String, options: UNNotificationActionOptions = [], icon: UNNotificationActionIcon? = nil, textInputButtonTitle: String, textInputPlaceholder: String) {
    self.textInputButtonTitle = textInputButtonTitle; self.textInputPlaceholder = textInputPlaceholder
    super.init(identifier: identifier, title: title, options: options, icon: icon)
  }
}
#if !SIM_OBJC_RUNTIME  // compiler/overlay/objc has these.
public struct UNNotificationCategoryOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let customDismissAction = Self(rawValue: 1), allowInCarPlay = Self(rawValue: 2), hiddenPreviewsShowTitle = Self(rawValue: 4), hiddenPreviewsShowSubtitle = Self(rawValue: 8), allowAnnouncement = Self(rawValue: 16) }
#endif
/*@objc(UNNotificationCategory)*/ /*@objcMembers*/ open class UNNotificationCategory: NSObject, @unchecked Sendable {
  public let identifier: String, actions: [UNNotificationAction], intentIdentifiers: [String], options: UNNotificationCategoryOptions, hiddenPreviewsBodyPlaceholder: String, categorySummaryFormat: String
  public init(identifier: String, actions: [UNNotificationAction], intentIdentifiers: [String], hiddenPreviewsBodyPlaceholder: String? = nil, categorySummaryFormat: String? = nil, options: UNNotificationCategoryOptions = []) {
    self.identifier = identifier; self.actions = actions; self.intentIdentifiers = intentIdentifiers; self.options = options
    self.hiddenPreviewsBodyPlaceholder = hiddenPreviewsBodyPlaceholder ?? ""; self.categorySummaryFormat = categorySummaryFormat ?? ""
  }
  open override func isEqual(_ object: Any?) -> Bool { (object as? UNNotificationCategory)?.identifier == identifier }
  open override var hash: Int { identifier.hashValue }
}
/*@objc(UNNotificationServiceExtension)*/ /*@objcMembers*/ open class UNNotificationServiceExtension: NSObject {
  public override init() { super.init() }
  open func didReceive(_ request: UNNotificationRequest, withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void) { contentHandler(request.content) }
  open func serviceExtensionTimeWillExpire() {}
}
