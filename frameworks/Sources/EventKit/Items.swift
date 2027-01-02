@_exported import CoreGraphics
@_exported import CoreLocation
@_exported import Foundation

public let EKErrorDomain = "EKErrorDomain"
public struct EKError: CustomNSError, LocalizedError, Hashable, Sendable {
  public enum Code: Int, Sendable {
    case eventNotMutable, noCalendar, noStartDate, noEndDate, datesInverted, internalFailure, calendarReadOnly, durationGreaterThanRecurrence, alarmGreaterThanRecurrence, startDateTooFarInFuture, startDateCollidesWithOtherOccurrence
    case objectBelongsToDifferentStore, invitesCannotBeMoved, invalidSpan, calendarHasNoSource, calendarSourceCannotBeModified, calendarIsImmutable, sourceDoesNotAllowCalendarAddDelete, recurringReminderRequiresDueDate
    case structuredLocationsNotSupported, reminderLocationsNotSupported, alarmProximityNotSupported, calendarDoesNotAllowEvents, calendarDoesNotAllowReminders, sourceDoesNotAllowReminders, sourceDoesNotAllowEvents, priorityIsInvalid
    case invalidEntityType, procedureAlarmsNotMutable, eventStoreNotAuthorized, osNotSupported, invalidInviteReplyCalendar, notificationsCollectionFlagNotSet, sourceMismatch, notificationCollectionMismatch, notificationSavedWithoutCollection
  }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { EKErrorDomain }
  public var errorCode: Int { code.rawValue }
  public var errorUserInfo: [String: Any] { errorDescription.map { [NSLocalizedDescriptionKey: $0] } ?? [:] }
  public var errorDescription: String? { "EventKit: \(code)" }
}
public enum EKAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, fullAccess, writeOnly; public static var authorized: Self { .fullAccess } }
public enum EKEntityType: UInt, Sendable { case event, reminder }
public struct EKEntityMask: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let event = Self(rawValue: 1), reminder = Self(rawValue: 2) }
public enum EKSpan: Int, Sendable { case thisEvent, futureEvents }
public enum EKCalendarType: Int, Sendable { case local, calDAV, exchange, subscription, birthday }
public enum EKSourceType: Int, Sendable { case local, exchange, calDAV, mobileMe, subscribed, birthdays }
public enum EKEventAvailability: Int, Codable, Sendable { case notSupported = -1, busy, free, tentative, unavailable }
public enum EKEventStatus: Int, Codable, Sendable { case none, confirmed, tentative, canceled }
public enum EKReminderPriority: UInt, Sendable { case none = 0, high = 1, medium = 5, low = 9 }
public enum EKAlarmProximity: Int, Codable, Sendable { case none, enter, leave }
public enum EKRecurrenceFrequency: Int, Codable, Sendable { case daily, weekly, monthly, yearly }
public enum EKWeekday: Int, Codable, Sendable { case sunday = 1, monday, tuesday, wednesday, thursday, friday, saturday }

open class EKObject: NSObject, @unchecked Sendable {
  open var hasChanges: Bool { false }
  open var isNew: Bool { false }
  open func reset() {}
  open func rollback() {}
  @discardableResult open func refresh() -> Bool { true }
}
open class EKSource: EKObject, @unchecked Sendable {
  static let local = EKSource()
  open var sourceIdentifier: String { "local" }
  open var sourceType: EKSourceType { .local }
  open var title: String { "Default" }
  open func calendars(for entityType: EKEntityType) -> Set<EKCalendar> { [] }
}
open class EKCalendar: EKObject, @unchecked Sendable {
  struct Saved: Codable { var id: String, title: String, kind: UInt, color: [Double] }
  var saved: Saved
  init(_ saved: Saved) { self.saved = saved }
  public convenience init(for entityType: EKEntityType, eventStore: EKEventStore) { self.init(Saved(id: UUID().uuidString, title: "", kind: entityType.rawValue, color: [0.1, 0.6, 0.97, 1])) }
  open var source: EKSource! = .local
  open var calendarIdentifier: String { saved.id }
  open var title: String { get { saved.title } set { saved.title = newValue } }
  open var type: EKCalendarType { .local }
  open var allowsContentModifications: Bool { true }
  open var isSubscribed: Bool { false }
  open var isImmutable: Bool { false }
  open var cgColor: CGColor! {
    get { CGColor(red: saved.color[0], green: saved.color[1], blue: saved.color[2], alpha: saved.color[3]) }
    set { if let parts = newValue?.components { saved.color = parts.count >= 4 ? parts.prefix(4).map { Double($0) } : [Double(parts[0]), Double(parts[0]), Double(parts[0]), Double(parts.last!)] } }
  }
  open var supportedEventAvailabilities: Int { 0 }
  open var allowedEntityTypes: EKEntityMask { EKEntityMask(rawValue: 1 << saved.kind) }
  open override func isEqual(_ object: Any?) -> Bool { (object as? EKCalendar)?.calendarIdentifier == calendarIdentifier }
  open override var hash: Int { calendarIdentifier.hashValue }
}
open class EKAlarm: EKObject, NSCopying, @unchecked Sendable {
  struct Saved: Codable, Equatable { var date: Date?, offset: TimeInterval = 0, proximity = EKAlarmProximity.none }
  var saved = Saved()
  public convenience init(absoluteDate date: Date) { self.init(); saved.date = date }
  public convenience init(relativeOffset offset: TimeInterval) { self.init(); saved.offset = offset }
  open var relativeOffset: TimeInterval { get { saved.offset } set { saved.offset = newValue; saved.date = nil } }
  open var absoluteDate: Date? { get { saved.date } set { saved.date = newValue; saved.offset = 0 } }
  open var proximity: EKAlarmProximity { get { saved.proximity } set { saved.proximity = newValue } }
  open func copy(with zone: NSZone? = nil) -> Any { let new = EKAlarm(); new.saved = saved; return new }
  open override func isEqual(_ object: Any?) -> Bool { (object as? EKAlarm)?.saved == saved }
  open override var hash: Int { saved.offset.hashValue }
}
open class EKRecurrenceDayOfWeek: NSObject, @unchecked Sendable {
  public let dayOfTheWeek: EKWeekday, weekNumber: Int
  public init(dayOfTheWeek: EKWeekday, weekNumber: Int) { self.dayOfTheWeek = dayOfTheWeek; self.weekNumber = weekNumber }
  public convenience init(_ dayOfTheWeek: EKWeekday) { self.init(dayOfTheWeek: dayOfTheWeek, weekNumber: 0) }
  public convenience init(_ dayOfTheWeek: EKWeekday, weekNumber: Int) { self.init(dayOfTheWeek: dayOfTheWeek, weekNumber: weekNumber) }
}
open class EKRecurrenceEnd: NSObject, @unchecked Sendable {
  public let endDate: Date?, occurrenceCount: Int
  public init(end endDate: Date) { self.endDate = endDate; occurrenceCount = 0 }
  public init(occurrenceCount: Int) { endDate = nil; self.occurrenceCount = occurrenceCount }
}
open class EKRecurrenceRule: EKObject, @unchecked Sendable {
  struct Saved: Codable, Equatable {
    var frequency: EKRecurrenceFrequency, interval: Int, end: Date?, count = 0
    var weekdays: [[Int]] = [], monthDays: [Int] = [], months: [Int] = [], positions: [Int] = []
  }
  let saved: Saved
  init(_ saved: Saved) { self.saved = saved }
  public convenience init(recurrenceWith type: EKRecurrenceFrequency, interval: Int, end: EKRecurrenceEnd?) { self.init(recurrenceWith: type, interval: interval, daysOfTheWeek: nil, daysOfTheMonth: nil, monthsOfTheYear: nil, weeksOfTheYear: nil, daysOfTheYear: nil, setPositions: nil, end: end) }
  /// Weeks and days of the year are left out.
  public convenience init(recurrenceWith type: EKRecurrenceFrequency, interval: Int, daysOfTheWeek days: [EKRecurrenceDayOfWeek]?, daysOfTheMonth monthDays: [NSNumber]?, monthsOfTheYear months: [NSNumber]?, weeksOfTheYear: [NSNumber]?,
                          daysOfTheYear: [NSNumber]?, setPositions: [NSNumber]?, end: EKRecurrenceEnd?) {
    self.init(Saved(frequency: type, interval: max(1, interval), end: end?.endDate, count: end?.occurrenceCount ?? 0, weekdays: (days ?? []).map { [$0.dayOfTheWeek.rawValue, $0.weekNumber] }, monthDays: (monthDays ?? []).map(\.intValue),
                    months: (months ?? []).map(\.intValue), positions: (setPositions ?? []).map(\.intValue)))
  }
  open var frequency: EKRecurrenceFrequency { saved.frequency }
  open var interval: Int { saved.interval }
  open var recurrenceEnd: EKRecurrenceEnd? { saved.end.map { EKRecurrenceEnd(end: $0) } ?? (saved.count > 0 ? EKRecurrenceEnd(occurrenceCount: saved.count) : nil) }
  open var firstDayOfTheWeek: Int { 0 }
  open var daysOfTheWeek: [EKRecurrenceDayOfWeek]? { saved.weekdays.isEmpty ? nil : saved.weekdays.map { EKRecurrenceDayOfWeek(dayOfTheWeek: EKWeekday(rawValue: $0[0])!, weekNumber: $0[1]) } }
  open var daysOfTheMonth: [NSNumber]? { saved.monthDays.isEmpty ? nil : saved.monthDays.map { NSNumber(value: $0) } }
  open var monthsOfTheYear: [NSNumber]? { saved.months.isEmpty ? nil : saved.months.map { NSNumber(value: $0) } }
  open var setPositions: [NSNumber]? { saved.positions.isEmpty ? nil : saved.positions.map { NSNumber(value: $0) } }

  /// The starts from `first` on, as long as they are before `limit`.
  func starts(from first: Date, before limit: Date, _ calendar: Calendar) -> [Date] {
    var found: [Date] = [], step = 0, empty = 0
    let unit: Calendar.Component = [.daily: .day, .weekly: .weekOfYear, .monthly: .month, .yearly: .year][saved.frequency]!
    let time = calendar.dateComponents([.hour, .minute, .second], from: first), day = calendar.component(.day, from: first)
    let rest = first.timeIntervalSinceReferenceDate - first.timeIntervalSinceReferenceDate.rounded(.down)   // Dates such as now have parts of a second.
    func at(_ date: Date) -> Date? { calendar.date(bySettingHour: time.hour!, minute: time.minute!, second: time.second!, of: date)?.addingTimeInterval(rest) }
    // Periods without a day, such as February 30, pass; a rule that never has one ends.
    while found.count < 5000, empty < 500 {
      defer { step += 1 }
      let period: Date
      if unit == .month || unit == .year {
        var start = calendar.dateComponents(unit == .month ? [.year, .month] : [.year, .month], from: first); start.day = 1
        guard let base = calendar.date(from: start), let next = calendar.date(byAdding: unit, value: step * saved.interval, to: base) else { break }
        period = next
      } else { guard let next = calendar.date(byAdding: unit, value: step * saved.interval, to: first) else { break }; period = next }
      var days: [Date] = []
      switch saved.frequency {
      case .daily: days = [period]
      case .weekly:
        guard !saved.weekdays.isEmpty else { days = [period]; break }
        let week = calendar.dateInterval(of: .weekOfYear, for: period)!.start
        days = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: week) }.filter { one in saved.weekdays.contains { $0[0] == calendar.component(.weekday, from: one) } }
      case .monthly, .yearly:
        let months = saved.frequency == .yearly && !saved.months.isEmpty ? saved.months.sorted().compactMap { calendar.date(bySetting: .month, value: $0, of: calendar.dateInterval(of: .year, for: period)!.start) } : [period]
        for month in months { days += monthDays(month, day, calendar) }
      }
      if saved.frequency != .yearly, !saved.months.isEmpty { days = days.filter { saved.months.contains(calendar.component(.month, from: $0)) } }
      days.sort()
      if !saved.positions.isEmpty { days = saved.positions.compactMap { $0 > 0 ? days.dropFirst($0 - 1).first : days.dropLast(-$0 - 1).last }.sorted() }
      let starts = days.compactMap(at).filter { $0 >= first }
      empty = starts.isEmpty ? empty + 1 : 0
      for start in starts {
        if start >= limit || saved.end.map({ start > $0 }) == true || saved.count > 0 && found.count >= saved.count { return found }
        found.append(start)
      }
      if period >= limit, unit != .month, unit != .year { return found }
    }
    return found
  }
  private func monthDays(_ month: Date, _ day: Int, _ calendar: Calendar) -> [Date] {
    let start = calendar.dateInterval(of: .month, for: month)!.start, count = calendar.range(of: .day, in: .month, for: start)!.count
    let all = (0..<count).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    if !saved.monthDays.isEmpty { return saved.monthDays.map { $0 > 0 ? $0 : count + 1 + $0 }.filter { (1...count).contains($0) }.map { all[$0 - 1] } }
    if !saved.weekdays.isEmpty {
      return saved.weekdays.flatMap { rule -> [Date] in
        let same = all.filter { calendar.component(.weekday, from: $0) == rule[0] }
        if rule[1] == 0 { return same }
        return (rule[1] > 0 ? same.dropFirst(rule[1] - 1).first : same.dropLast(-rule[1] - 1).last).map { [$0] } ?? []
      }
    }
    return day <= count ? [all[day - 1]] : []
  }
}
open class EKParticipant: EKObject, @unchecked Sendable {}
open class EKStructuredLocation: EKObject, @unchecked Sendable {
  open var title: String?, geoLocation: CLLocation?, radius = 0.0
  public convenience init(title: String) { self.init(); self.title = title }
  struct Place: Codable { var latitude, longitude, radius: Double }
}

open class EKCalendarItem: EKObject, @unchecked Sendable {
  struct Saved: Codable {
    var id = UUID().uuidString, calendar: String?, title: String?, location: String?, notes: String?, url: URL?, made: Date?, changed: Date?, alarms: [EKAlarm.Saved] = [], rules: [EKRecurrenceRule.Saved] = []
    // Events
    var start: Date?, end: Date?, allDay = false, availability = EKEventAvailability.busy, dropped: [Date] = []
    // Reminders
    var place: EKStructuredLocation.Place?
    var from: DateComponents?, due: DateComponents?, done: Date?, priority = 0, isReminder = false
  }
  var saved = Saved(), kept: Data?, book: EKEventStore?
  init(_ store: EKEventStore) { book = store }
  func data() -> Data { let encoder = JSONEncoder(); encoder.outputFormatting = .sortedKeys; return (try? encoder.encode(saved)) ?? Data() }
  open override var hasChanges: Bool { kept != data() }
  open override var isNew: Bool { kept == nil }
  open override func reset() { if let kept, let old = try? JSONDecoder().decode(Saved.self, from: kept) { saved = old } }
  open override func rollback() { reset() }
  open override func refresh() -> Bool { guard let now = Book.shared.item(saved.id) else { return false }; saved = now; kept = data(); return true }
  open var calendarItemIdentifier: String { saved.id }
  open var calendarItemExternalIdentifier: String! { saved.id }
  open var calendar: EKCalendar! { get { saved.calendar.flatMap { Book.shared.calendar($0) } } set { saved.calendar = newValue?.calendarIdentifier } }
  open var title: String! { get { saved.title } set { saved.title = newValue } }
  open var location: String? { get { saved.location } set { saved.location = newValue } }
  open var notes: String? { get { saved.notes } set { saved.notes = newValue } }
  open var url: URL? { get { saved.url } set { saved.url = newValue } }
  open var creationDate: Date? { saved.made }
  open var lastModifiedDate: Date? { saved.changed }
  open var timeZone: TimeZone?
  open var hasNotes: Bool { !(saved.notes ?? "").isEmpty }
  open var hasAlarms: Bool { !saved.alarms.isEmpty }
  open var hasAttendees: Bool { false }
  open var attendees: [EKParticipant]? { nil }
  open var hasRecurrenceRules: Bool { !saved.rules.isEmpty }
  open var alarms: [EKAlarm]? { get { saved.alarms.isEmpty ? nil : saved.alarms.map { let new = EKAlarm(); new.saved = $0; return new } } set { saved.alarms = (newValue ?? []).map(\.saved) } }
  open func addAlarm(_ alarm: EKAlarm) { saved.alarms.append(alarm.saved) }
  open func removeAlarm(_ alarm: EKAlarm) { if let index = saved.alarms.firstIndex(of: alarm.saved) { saved.alarms.remove(at: index) } }
  open var recurrenceRules: [EKRecurrenceRule]? { get { saved.rules.isEmpty ? nil : saved.rules.map(EKRecurrenceRule.init) } set { saved.rules = (newValue ?? []).map(\.saved) } }
  open func addRecurrenceRule(_ rule: EKRecurrenceRule) { saved.rules.append(rule.saved) }
  open func removeRecurrenceRule(_ rule: EKRecurrenceRule) { saved.rules.removeAll { $0 == rule.saved } }
}
open class EKEvent: EKCalendarItem, @unchecked Sendable {
  public convenience init(eventStore: EKEventStore) { self.init(eventStore) }
  /// Apps make these for previews. It belongs to no store that anybody else has.
  public convenience init() { self.init(EKEventStore()) }
  /// Which one of a repeating event this is.
  var occurrence: Date?
  open var eventIdentifier: String! { kept == nil ? nil : saved.id }
  open var startDate: Date! { get { saved.start } set { saved.start = newValue } }
  open var endDate: Date! { get { saved.end } set { saved.end = newValue } }
  open var isAllDay: Bool { get { saved.allDay } set { saved.allDay = newValue } }
  open var occurrenceDate: Date! { occurrence ?? saved.start }
  open var isDetached: Bool { false }
  open var availability: EKEventAvailability { get { saved.availability } set { saved.availability = newValue } }
  open var status: EKEventStatus { .none }
  open var organizer: EKParticipant? { nil }
  open var birthdayContactIdentifier: String? { nil }
  open var structuredLocation: EKStructuredLocation? {
    get {
      guard let title = saved.location else { return nil }
      let location = EKStructuredLocation(title: title)
      if let place = saved.place { location.geoLocation = CLLocation(latitude: place.latitude, longitude: place.longitude); location.radius = place.radius }
      return location
    }
    set {
      saved.location = newValue?.title
      saved.place = newValue?.geoLocation.map { .init(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude, radius: newValue?.radius ?? 0) }
    }
  }
  open func compareStartDate(with other: EKEvent) -> ComparisonResult { (startDate ?? .distantPast).compare(other.startDate ?? .distantPast) }
}
open class EKReminder: EKCalendarItem, @unchecked Sendable {
  public convenience init(eventStore: EKEventStore) { self.init(eventStore); saved.isReminder = true }
  open var startDateComponents: DateComponents? { get { saved.from } set { saved.from = newValue } }
  open var dueDateComponents: DateComponents? { get { saved.due } set { saved.due = newValue } }
  open var isCompleted: Bool { get { saved.done != nil } set { saved.done = newValue ? saved.done ?? Date() : nil } }
  open var completionDate: Date? { get { saved.done } set { saved.done = newValue } }
  open var priority: Int { get { saved.priority } set { saved.priority = newValue } }
}
