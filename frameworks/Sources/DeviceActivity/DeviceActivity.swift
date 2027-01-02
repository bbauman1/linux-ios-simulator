// Apple's DeviceActivity. Activities, their schedules and events are kept (Center.swift). Nobody measures how long apps are
// used here: reports stay empty, and an app's monitor extension isn't called.
@_exported import Foundation
@_exported import SwiftUI
@_exported import ManagedSettings


open class DeviceActivityMonitor: NSObject, @unchecked Sendable {
  open func intervalDidEnd(for a: DeviceActivityName) {  }
  open func intervalDidStart(for a: DeviceActivityName) {  }
  open func intervalWillEndWarning(for a: DeviceActivityName) {  }
  open func intervalWillStartWarning(for a: DeviceActivityName) {  }
  open func eventDidReachThreshold(_ a: DeviceActivityEvent.Name, activity: DeviceActivityName) {  }
  open func eventWillReachThresholdWarning(_ a: DeviceActivityEvent.Name, activity: DeviceActivityName) {  }
}
public struct DeviceActivityReport: View, @unchecked Sendable {
  // An app's report extension draws this, from use that nobody measures here.
  @MainActor public var body: some View { Color.clear }
  public init(_ context: Context, filter: DeviceActivityFilter = DeviceActivityFilter()) {}
}
extension DeviceActivityReport { public struct Context: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
} }
public protocol DeviceActivityReportExtension {
  associatedtype Body: DeviceActivityReportScene
  @DeviceActivityReportBuilder var body: Self.Body { get }
}
public protocol DeviceActivityReportScene {
  associatedtype Configuration
  associatedtype Content: View
  var content: (Self.Configuration) -> Self.Content { get }
  var context: DeviceActivityReport.Context { get }
  func makeConfiguration(representing: DeviceActivityResults<DeviceActivityData>) async -> Self.Configuration
}
@resultBuilder public struct DeviceActivityReportBuilder {
  public static func buildBlock<Scene: DeviceActivityReportScene>(_ scene: Scene) -> Scene { scene }
  @_disfavoredOverload public static func buildBlock<each S: DeviceActivityReportScene>(_ scenes: repeat each S) -> DeviceActivityReportScenes<repeat each S> { .init(scenes: (repeat each scenes)) }
}
/// Several reports of one extension.
public struct DeviceActivityReportScenes<each S: DeviceActivityReportScene>: DeviceActivityReportScene {
  let scenes: (repeat each S)
  public var context: DeviceActivityReport.Context { .init("") }
  public var content: (Never) -> Never { { $0 } }
  public func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> Never { fatalError("several reports have no configuration of their own") }
}
public struct DeviceActivityFilter: Equatable, @unchecked Sendable {
  public var segmentInterval: SegmentInterval, users: Users?, devices: Devices?
  public var applications: Set<ApplicationToken>, categories: Set<ActivityCategoryToken>, webDomains: Set<WebDomainToken>
  public init(segment segmentInterval: SegmentInterval = .hourly(), devices: Devices? = nil, applications: Set<ApplicationToken> = [], categories: Set<ActivityCategoryToken> = [], webDomains: Set<WebDomainToken> = []) {
    self.segmentInterval = segmentInterval; users = nil; self.devices = devices
    self.applications = applications; self.categories = categories; self.webDomains = webDomains
  }
  public init(segment segmentInterval: SegmentInterval = .hourly(), users: Users, devices: Devices, applications: Set<ApplicationToken> = [], categories: Set<ActivityCategoryToken> = [], webDomains: Set<WebDomainToken> = []) {
    self.init(segment: segmentInterval, devices: devices, applications: applications, categories: categories, webDomains: webDomains)
    self.users = users
  }
  public struct Devices: Equatable, Sendable {
    let models: Set<DeviceActivityData.Device.Model>?
    public static var all: Devices { Devices(models: nil) }
    public init(_ models: Set<DeviceActivityData.Device.Model>) { self.models = models }
    private init(models: Set<DeviceActivityData.Device.Model>?) { self.models = models }
  }
  public struct Users: Equatable, Sendable {
    let children: Bool
    public static var all: Users { Users(children: false) }
    public static var children: Users { Users(children: true) }
  }
  public enum SegmentInterval: Equatable, Sendable {
    case hourly(during: DateInterval = Self.today), daily(during: DateInterval = Self.today), weekly(during: DateInterval = Self.today)
    public static var today: DateInterval { Calendar.current.dateInterval(of: .day, for: Date()) ?? DateInterval(start: Date(), duration: 86400) }
  }
}
public struct DeviceActivityData: @unchecked Sendable {
  private var _user: DeviceActivityData.User?; public var user: DeviceActivityData.User { get { _user ?? DeviceActivityData.User() } set { _user = newValue } }
  private var _device: DeviceActivityData.Device?; public var device: DeviceActivityData.Device { get { _device ?? DeviceActivityData.Device() } set { _device = newValue } }
  public var activitySegments = DeviceActivityResults<DeviceActivityData.ActivitySegment>()
  public var segmentInterval = DeviceActivityFilter.SegmentInterval.hourly()
  public var lastUpdatedDate: Date = Date(timeIntervalSince1970: 0)
  init() {}
}
extension DeviceActivityData { public struct User: @unchecked Sendable {
  public var appleID: String? = nil
  public var nameComponents: PersonNameComponents? = nil
  public var role: DeviceActivityData.User.FamilyRole = .individual
  init() {}
} }
extension DeviceActivityData.User { public enum FamilyRole: String, Sendable {
  case individual
  case child
} }
extension DeviceActivityData { public struct Device: @unchecked Sendable {
  public var name: String? = nil
  public var model: DeviceActivityData.Device.Model = .iPhone
  init() {}
} }
extension DeviceActivityData.Device { public enum Model: String, Sendable {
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
  public var categories = DeviceActivityResults<DeviceActivityData.CategoryActivity>()
  init() {}
} }
extension DeviceActivityData { public struct ApplicationActivity: @unchecked Sendable {
  public var application = Application(bundleIdentifier: "")
  public var totalActivityDuration: TimeInterval = 0
  public var numberOfPickups: Int = 0
  public var numberOfNotifications: Int = 0
  init() {}
} }
extension DeviceActivityData { public struct CategoryActivity: @unchecked Sendable {
  public var category = ActivityCategory(token: Token(_sim: ""))
  public var totalActivityDuration: TimeInterval = 0
  public var applications = DeviceActivityResults<DeviceActivityData.ApplicationActivity>()
  public var webDomains = DeviceActivityResults<DeviceActivityData.WebDomainActivity>()
  init() {}
} }
extension DeviceActivityData { public struct WebDomainActivity: @unchecked Sendable {
  public var webDomain = WebDomain(domain: "")
  public var totalActivityDuration: TimeInterval = 0
  init() {}
} }
extension DeviceActivityData { public enum Policy: Sendable {
  case cached
  case live
} }
extension DeviceActivityData { public enum Error: Swift.Error, Sendable, LocalizedError {
  case unavailable
  case unauthorized
  case missingData
  public var errorDescription: String? { nil }
} }
public struct DeviceActivityResults<Element>: AsyncSequence, @unchecked Sendable {
  let elements: [Element]
  init(_ elements: [Element] = []) { self.elements = elements }
  public func makeAsyncIterator() -> Iterator<Element> { Iterator(elements) }
  public final class Iterator<Value>: AsyncIteratorProtocol {
    private var left: ArraySlice<Value>
    init(_ all: [Value]) { left = all[...] }
    public func next() async -> Value? { left.popFirst() }
  }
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
