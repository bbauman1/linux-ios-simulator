// The names of Apple's DeviceActivity, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import SwiftUI
import ManagedSettings
import ManagedSettings

func _missing<T>(_ what: String = #function) -> T { fatalError("DeviceActivity: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct DeviceActivityEvent: @unchecked Sendable {
  public var includesAllActivity: Bool = false
  public var applications: Set<ApplicationToken> = []
  public var categories: Set<ActivityCategoryToken> = []
  public var webDomains: Set<WebDomainToken> = []
  public var threshold: DateComponents = DateComponents()
  public var includesPastActivity: Bool = false
  public init(applications: Set<ApplicationToken>, categories: Set<ActivityCategoryToken>, webDomains: Set<WebDomainToken>, threshold: DateComponents) { self.applications = applications; self.categories = categories; self.webDomains = webDomains; self.threshold = threshold }
  public init(applications: Set<ApplicationToken>, categories: Set<ActivityCategoryToken>, webDomains: Set<WebDomainToken>, threshold: DateComponents, includesPastActivity: Bool) { self.applications = applications; self.categories = categories; self.webDomains = webDomains; self.threshold = threshold; self.includesPastActivity = includesPastActivity }
  init() {}
}
extension DeviceActivityEvent { public struct Name: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
} }
public struct DeviceActivityName: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
public struct DeviceActivitySchedule: @unchecked Sendable {
  public var intervalEnd: DateComponents = DateComponents()
  public var intervalStart: DateComponents = DateComponents()
  public var nextInterval: DateInterval? = nil
  public var repeats: Bool = false
  public var warningTime: DateComponents? = nil
  public init(intervalStart: DateComponents, intervalEnd: DateComponents, repeats: Bool, warningTime: DateComponents? = nil) { self.intervalStart = intervalStart; self.intervalEnd = intervalEnd; self.repeats = repeats; self.warningTime = warningTime }
  init() {}
}
public struct DeviceActivityCenter: @unchecked Sendable {
  public var activities: [DeviceActivityName] = []
  public init() {  }
  public func startMonitoring(_ a: DeviceActivityName, during: DeviceActivitySchedule, events: [DeviceActivityEvent.Name : DeviceActivityEvent] = [:]) throws { throw _unavailable() }
  public func stopMonitoring(_ a: [DeviceActivityName]) {  }
  public func events(for a: DeviceActivityName) -> [DeviceActivityEvent.Name : DeviceActivityEvent] { [:] }
  public func schedule(for a: DeviceActivityName) -> DeviceActivitySchedule? { nil }
}
extension DeviceActivityCenter { public enum MonitoringError: Swift.Error, Sendable {
  case excessiveActivities
  case intervalTooLong
  case intervalTooShort
  case invalidDateComponents
  case unauthorized
  public var errorDescription: String? { nil }
  public var recoverySuggestion: String? { nil }
} }
open class DeviceActivityMonitor: NSObject, @unchecked Sendable {
  open func intervalDidEnd(for a: DeviceActivityName) {  }
  open func intervalDidStart(for a: DeviceActivityName) {  }
  open func intervalWillEndWarning(for a: DeviceActivityName) {  }
  open func intervalWillStartWarning(for a: DeviceActivityName) {  }
  open func eventDidReachThreshold(_ a: DeviceActivityEvent.Name, activity: DeviceActivityName) {  }
  open func eventWillReachThresholdWarning(_ a: DeviceActivityEvent.Name, activity: DeviceActivityName) {  }
}
public struct DeviceActivityReport: View, @unchecked Sendable {
  @MainActor public var body: some View { EmptyView() }
  public init(_ a: DeviceActivityReport.Context, filter: DeviceActivityFilter) {  }
  init() {}
}
extension DeviceActivityReport { public struct Context: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
} }
public protocol DeviceActivityReportExtension {
  associatedtype Body
  var body: Self.Body { get }
}
public protocol DeviceActivityReportScene {
  associatedtype Configuration
  associatedtype Content
  var content: (Self.Configuration) -> Self.Content { get }
  var context: DeviceActivityReport.Context { get }
  func makeConfiguration(representing: DeviceActivityResults<DeviceActivityData>) async -> Self.Configuration
}
public struct DeviceActivityReportBuilder: @unchecked Sendable {
  init() {}
}
public struct DeviceActivityFilter: @unchecked Sendable {
  public var applications: Set<ApplicationToken> = []
  public var categories: Set<ActivityCategoryToken> = []
  public var devices: DeviceActivityFilter.Devices? = nil
  private var _segmentInterval: DeviceActivityFilter.SegmentInterval?; public var segmentInterval: DeviceActivityFilter.SegmentInterval { get { _segmentInterval ?? _missing() } set { _segmentInterval = newValue } }
  public var users: DeviceActivityFilter.Users? = nil
  public var webDomains: Set<WebDomainToken> = []
  public init(segment: DeviceActivityFilter.SegmentInterval, devices: DeviceActivityFilter.Devices? = nil, applications: Set<ApplicationToken>, categories: Set<ActivityCategoryToken>, webDomains: Set<WebDomainToken>) { self.devices = devices; self.applications = applications; self.categories = categories; self.webDomains = webDomains }
  public init(segment: DeviceActivityFilter.SegmentInterval, users: DeviceActivityFilter.Users, devices: DeviceActivityFilter.Devices, applications: Set<ApplicationToken>, categories: Set<ActivityCategoryToken>, webDomains: Set<WebDomainToken>) { self.users = users; self.devices = devices; self.applications = applications; self.categories = categories; self.webDomains = webDomains }
  init() {}
}
extension DeviceActivityFilter { public struct Devices: @unchecked Sendable {
  private var _which = ""
  public static var all: DeviceActivityFilter.Devices { var it = Devices(); it._which = "all"; return it }
  public init(_ a: Set<DeviceActivityData.Device.Model>) {  }
  init() {}
} }
extension DeviceActivityFilter { public struct Users: @unchecked Sendable {
  private var _which = ""
  public static var all: DeviceActivityFilter.Users { var it = Users(); it._which = "all"; return it }
  public static var children: DeviceActivityFilter.Users { var it = Users(); it._which = "children"; return it }
  init() {}
} }
extension DeviceActivityFilter { public enum SegmentInterval: Sendable {
  case daily(during: DateInterval)
  case hourly(during: DateInterval)
  case weekly(during: DateInterval)
} }
public struct DeviceActivityData: @unchecked Sendable {
  private var _user: DeviceActivityData.User?; public var user: DeviceActivityData.User { get { _user ?? DeviceActivityData.User() } set { _user = newValue } }
  private var _device: DeviceActivityData.Device?; public var device: DeviceActivityData.Device { get { _device ?? DeviceActivityData.Device() } set { _device = newValue } }
  private var _activitySegments: DeviceActivityResults<DeviceActivityData.ActivitySegment>?; public var activitySegments: DeviceActivityResults<DeviceActivityData.ActivitySegment> { get { _activitySegments ?? _missing() } set { _activitySegments = newValue } }
  private var _segmentInterval: DeviceActivityFilter.SegmentInterval?; public var segmentInterval: DeviceActivityFilter.SegmentInterval { get { _segmentInterval ?? _missing() } set { _segmentInterval = newValue } }
  public var lastUpdatedDate: Date = Date(timeIntervalSince1970: 0)
  init() {}
}
extension DeviceActivityData { public struct User: @unchecked Sendable {
  public var appleID: String? = nil
  public var nameComponents: PersonNameComponents? = nil
  public var role: DeviceActivityData.User.FamilyRole = .individual
  init() {}
} }
extension DeviceActivityData.User { public enum FamilyRole: Sendable {
  case individual
  case child
} }
extension DeviceActivityData { public struct Device: @unchecked Sendable {
  public var name: String? = nil
  public var model: DeviceActivityData.Device.Model = .iPhone
  init() {}
} }
extension DeviceActivityData.Device { public enum Model: Sendable {
  case iPhone
  case iPad
  case iPod
  case mac
} }
extension DeviceActivityData { public struct ActivitySegment: @unchecked Sendable {
  private var _dateInterval: DateInterval?; public var dateInterval: DateInterval { get { _dateInterval ?? DateInterval() } set { _dateInterval = newValue } }
  public var totalActivityDuration: TimeInterval = 0
  public var longestActivity: DateInterval? = nil
  public var firstPickup: Date? = nil
  public var totalPickupsWithoutApplicationActivity: Int = 0
  private var _categories: DeviceActivityResults<DeviceActivityData.CategoryActivity>?; public var categories: DeviceActivityResults<DeviceActivityData.CategoryActivity> { get { _categories ?? _missing() } set { _categories = newValue } }
  init() {}
} }
extension DeviceActivityData { public struct ApplicationActivity: @unchecked Sendable {
  private var _application: Application?; public var application: Application { get { _application ?? _missing() } set { _application = newValue } }
  public var totalActivityDuration: TimeInterval = 0
  public var numberOfPickups: Int = 0
  public var numberOfNotifications: Int = 0
  init() {}
} }
extension DeviceActivityData { public struct CategoryActivity: @unchecked Sendable {
  private var _category: ActivityCategory?; public var category: ActivityCategory { get { _category ?? _missing() } set { _category = newValue } }
  public var totalActivityDuration: TimeInterval = 0
  private var _applications: DeviceActivityResults<DeviceActivityData.ApplicationActivity>?; public var applications: DeviceActivityResults<DeviceActivityData.ApplicationActivity> { get { _applications ?? _missing() } set { _applications = newValue } }
  private var _webDomains: DeviceActivityResults<DeviceActivityData.WebDomainActivity>?; public var webDomains: DeviceActivityResults<DeviceActivityData.WebDomainActivity> { get { _webDomains ?? _missing() } set { _webDomains = newValue } }
  init() {}
} }
extension DeviceActivityData { public struct WebDomainActivity: @unchecked Sendable {
  private var _webDomain: WebDomain?; public var webDomain: WebDomain { get { _webDomain ?? _missing() } set { _webDomain = newValue } }
  public var totalActivityDuration: TimeInterval = 0
  init() {}
} }
extension DeviceActivityData { public enum Policy: Sendable {
  case cached
  case live
} }
extension DeviceActivityData { public enum Error: Swift.Error, Sendable {
  case unavailable
  case unauthorized
  case missingData
  public var errorDescription: String? { nil }
} }
public struct DeviceActivityResults<Element>: @unchecked Sendable {
  init() {}
}
open class DeviceActivityAuthorization: NSObject, @unchecked Sendable {
  public static var authorizedClientIdentifiers: [String] { [] }
  public static var isOverridden: Bool { false }
  public static var sharingEnabled: Bool { false }
}
public protocol DeviceActivityAuthorizing {
  static var isAuthorized: Bool { get }
  static func isAuthorized(_ a: String) -> Bool
}
extension DeviceActivityAuthorizing {
  public static var isAuthorized: Bool { false }
  public static func isAuthorized(_ a: String) -> Bool { false }
}
