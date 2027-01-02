// What an app wants to be told about: activities with a schedule and events. They are kept in the app's defaults.
import FamilyControls
import Foundation
import ManagedSettings

public struct DeviceActivityEvent: Equatable, Codable, @unchecked Sendable {
  public var applications: Set<ApplicationToken>, categories: Set<ActivityCategoryToken>, webDomains: Set<WebDomainToken>
  public var threshold: DateComponents
  public var includesPastActivity = false
  /// Nothing chosen means every app, category and website.
  public var includesAllActivity: Bool { applications.isEmpty && categories.isEmpty && webDomains.isEmpty }
  public init(applications: Set<ApplicationToken> = [], categories: Set<ActivityCategoryToken> = [], webDomains: Set<WebDomainToken> = [], threshold: DateComponents) {
    self.init(applications: applications, categories: categories, webDomains: webDomains, threshold: threshold, includesPastActivity: false)
  }
  public init(applications: Set<ApplicationToken> = [], categories: Set<ActivityCategoryToken> = [], webDomains: Set<WebDomainToken> = [], threshold: DateComponents, includesPastActivity: Bool) {
    self.applications = applications; self.categories = categories; self.webDomains = webDomains
    self.threshold = threshold; self.includesPastActivity = includesPastActivity
  }
  public struct Name: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(_ rawValue: String) { self.rawValue = rawValue }
  }
}

public struct DeviceActivityName: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
}

public struct DeviceActivitySchedule: Equatable, Codable, @unchecked Sendable {
  public var intervalStart: DateComponents, intervalEnd: DateComponents
  public var repeats: Bool
  public var warningTime: DateComponents?
  public init(intervalStart: DateComponents, intervalEnd: DateComponents, repeats: Bool, warningTime: DateComponents? = nil) {
    self.intervalStart = intervalStart; self.intervalEnd = intervalEnd; self.repeats = repeats; self.warningTime = warningTime
  }
  /// The interval that is going on, or the next one.
  public var nextInterval: DateInterval? { next(after: Date()) }
  func next(after now: Date) -> DateInterval? {
    let calendar = intervalStart.calendar ?? intervalEnd.calendar ?? Calendar.current
    guard let end = calendar.nextDate(after: now, matching: intervalEnd, matchingPolicy: .nextTime) else { return nil }
    // The last start before that end, which may already be over.
    guard let start = calendar.nextDate(after: end, matching: intervalStart, matchingPolicy: .nextTime, direction: .backward), start < end
    else { return nil }
    return DateInterval(start: start, end: end)
  }
}

public struct DeviceActivityCenter: @unchecked Sendable {
  public enum MonitoringError: LocalizedError, Hashable, Sendable {
    case excessiveActivities, intervalTooLong, intervalTooShort, invalidDateComponents, unauthorized
    public var errorDescription: String? {
      switch self {
      case .excessiveActivities: "The app monitors too many activities."
      case .intervalTooLong: "The activity's schedule is too long."
      case .intervalTooShort: "The activity's schedule is too short."
      case .invalidDateComponents: "The date components in the schedule don't match any date."
      case .unauthorized: "The app isn't authorized to monitor device activity."
      }
    }
    public var recoverySuggestion: String? {
      switch self {
      case .excessiveActivities: "Stop monitoring an activity first. There can be 20."
      case .intervalTooLong: "Use a schedule of a week at most."
      case .intervalTooShort: "Use a schedule of 15 minutes at least."
      case .invalidDateComponents: "Use a start and an end that come again."
      case .unauthorized: "Ask for authorization with AuthorizationCenter."
      }
    }
  }
  private struct Monitored: Codable {
    var name: String, schedule: DeviceActivitySchedule, events: [String: DeviceActivityEvent]
  }
  private static let key = "simulator.DeviceActivity", lock = NSLock()
  private static func all() -> [Monitored] {
    UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode([Monitored].self, from: $0) } ?? []
  }
  private static func keep(_ all: [Monitored]) { UserDefaults.standard.set(try? JSONEncoder().encode(all), forKey: key) }

  public init() {}
  public var activities: [DeviceActivityName] { Self.lock.withLock { Self.all().map { DeviceActivityName($0.name) } } }
  public func events(for activity: DeviceActivityName) -> [DeviceActivityEvent.Name: DeviceActivityEvent] {
    let found = Self.lock.withLock { Self.all().first { $0.name == activity.rawValue } }
    return Dictionary(uniqueKeysWithValues: (found?.events ?? [:]).map { (DeviceActivityEvent.Name($0.key), $0.value) })
  }
  public func schedule(for activity: DeviceActivityName) -> DeviceActivitySchedule? {
    Self.lock.withLock { Self.all().first { $0.name == activity.rawValue }?.schedule }
  }
  /// Monitoring an activity again replaces its schedule and events.
  public func startMonitoring(_ activity: DeviceActivityName, during schedule: DeviceActivitySchedule, events: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]) throws {
    switch AuthorizationCenter.shared.authorizationStatus {
    case .approved, .approvedWithDataAccess: break
    default: throw MonitoringError.unauthorized
    }
    guard let interval = schedule.nextInterval else { throw MonitoringError.invalidDateComponents }
    if interval.duration < 15 * 60 - 1 { throw MonitoringError.intervalTooShort }
    if interval.duration > 7 * 86400 + 3600 { throw MonitoringError.intervalTooLong }  // an hour for the change of clocks
    try Self.lock.withLock {
      var all = Self.all()
      all.removeAll { $0.name == activity.rawValue }
      if all.count >= 20 { throw MonitoringError.excessiveActivities }
      all.append(Monitored(name: activity.rawValue, schedule: schedule,
                           events: Dictionary(uniqueKeysWithValues: events.map { ($0.key.rawValue, $0.value) })))
      Self.keep(all)
    }
  }
  /// Stops the given activities, or all of them.
  public func stopMonitoring(_ activities: [DeviceActivityName] = []) {
    Self.lock.withLock {
      Self.keep(activities.isEmpty ? [] : Self.all().filter { !activities.contains(DeviceActivityName($0.name)) })
    }
  }
}
