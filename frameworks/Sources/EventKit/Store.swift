import Foundation
import FoundationAdditions

extension Notification.Name { public static let EKEventStoreChanged = Notification.Name("EKEventStoreChangedNotification") }

/// The calendars, in the app's Library/Calendar/calendar.json.
final class Book: @unchecked Sendable {
  struct Saved: Codable { var calendars: [EKCalendar.Saved] = [], items: [EKCalendarItem.Saved] = [], access: [String: Int] = [:] }
  static let shared = Book()
  let lock = NSRecursiveLock()
  private let file = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Calendar/calendar.json")
  private var saved: Saved
  private init() {
    saved = (try? JSONDecoder().decode(Saved.self, from: Data(contentsOf: file))) ?? Saved()
    if saved.calendars.isEmpty {
      saved.calendars = [.init(id: UUID().uuidString, title: "Calendar", kind: EKEntityType.event.rawValue, color: [0.106, 0.678, 0.973, 1]), .init(id: UUID().uuidString, title: "Reminders", kind: EKEntityType.reminder.rawValue, color: [1, 0.584, 0, 1])]
    }
  }
  func read<T>(_ body: (Saved) throws -> T) rethrows -> T { try lock.withLock { try body(saved) } }
  func change(_ body: (inout Saved) throws -> Void) throws {
    try lock.withLock {
      var new = saved; try body(&new)
      try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true); try JSONEncoder().encode(new).write(to: file, options: .atomic)
      saved = new
    }
  }
  func calendar(_ id: String) -> EKCalendar? { read { $0.calendars.first { $0.id == id } }.map(EKCalendar.init) }
  func item(_ id: String) -> EKCalendarItem.Saved? { read { $0.items.first { $0.id == id } } }
}

/// The predicates that EKEventStore makes. They work only there.
private final class Query: NSPredicate, @unchecked Sendable {
  enum Kind { case events(Date, Date), reminders(done: Bool?, Date?, Date?) }
  let kind: Kind, calendars: Set<String>?
  init(_ kind: Kind, _ calendars: [EKCalendar]?) { self.kind = kind; self.calendars = calendars.map { Set($0.map(\.calendarIdentifier)) }; 
    #if SIM_OBJC_RUNTIME
    super.init()
    #else
    super.init(value: true)
    #endif
  }
  required init?(coder: NSCoder) { nil }
}

public typealias EKEventStoreRequestAccessCompletionHandler = @Sendable (Bool, (any Error)?) -> Void
open class EKEventStore: NSObject, @unchecked Sendable {
  public override init() {}
  public init(sources: [EKSource]) {}
  private let lock = NSLock()
  private var waiting: [() throws -> Void] = []
  open var eventStoreIdentifier: String { "local" }

  // MARK: Access. The user is asked once. With SIM_CALENDAR "allow", "deny" or "write-only" that is the answer, without a question.
  open class func authorizationStatus(for entityType: EKEntityType) -> EKAuthorizationStatus { Book.shared.read { $0.access["\(entityType.rawValue)"] }.flatMap(EKAuthorizationStatus.init) ?? .notDetermined }
  private func ask(_ type: EKEntityType, writing: Bool, _ done: @escaping @Sendable (Bool, (any Error)?) -> Void) {
    let before = Self.authorizationStatus(for: type)
    let finish: @Sendable (EKAuthorizationStatus?) -> Void = { answer in
      if let answer { try? Book.shared.change { $0.access["\(type.rawValue)"] = answer.rawValue } }
      let now = Self.authorizationStatus(for: type); DispatchQueue.global().async { done(now == .fullAccess || writing && now == .writeOnly, nil) }
    }
    guard before == .notDetermined || !writing && before == .writeOnly else { return finish(nil) }
    if let wish = ProcessInfo.processInfo.environment["SIM_CALENDAR"] { return finish(wish == "deny" ? .denied : writing || wish == "write-only" ? .writeOnly : .fullAccess) }
    let app = "“\(simulatorAppName)” Would Like "
    let (thing, purposes, title, allow) = type == .reminder
      ? ("reminders", ["NSRemindersFullAccessUsageDescription", "NSRemindersUsageDescription"], app + "to Access Your Reminders", "Allow Full Access")
      : writing ? ("calendar-writing", ["NSCalendarsWriteOnlyAccessUsageDescription", "NSCalendarsUsageDescription"], app + "to Add to Your Calendar", "Allow")
      : ("calendar", ["NSCalendarsFullAccessUsageDescription", "NSCalendarsUsageDescription"], app + "Full Access to Your Calendar", "Allow Full Access")
    // Who may already add events and is refused the rest keeps what it had.
    simulatorAsk(forAccessTo: thing, purposes: purposes, title: title, allow: allow) { finish($0 ? (writing ? .writeOnly : .fullAccess) : before == .writeOnly ? nil : .denied) }
  }
  @preconcurrency open func requestFullAccessToEvents(completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { ask(.event, writing: false, completion) }
  @preconcurrency open func requestWriteOnlyAccessToEvents(completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { ask(.event, writing: true, completion) }
  @preconcurrency open func requestFullAccessToReminders(completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { ask(.reminder, writing: false, completion) }
  @preconcurrency open func requestAccess(to entityType: EKEntityType, completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { ask(entityType, writing: false, completion) }
  @discardableResult open func requestFullAccessToEvents() async throws -> Bool { await withCheckedContinuation { done in ask(.event, writing: false) { yes, _ in done.resume(returning: yes) } } }
  @discardableResult open func requestWriteOnlyAccessToEvents() async throws -> Bool { await withCheckedContinuation { done in ask(.event, writing: true) { yes, _ in done.resume(returning: yes) } } }
  @discardableResult open func requestFullAccessToReminders() async throws -> Bool { await withCheckedContinuation { done in ask(.reminder, writing: false) { yes, _ in done.resume(returning: yes) } } }
  @discardableResult open func requestAccess(to entityType: EKEntityType) async throws -> Bool { await withCheckedContinuation { done in ask(entityType, writing: false) { yes, _ in done.resume(returning: yes) } } }
  private func reads(_ type: EKEntityType) -> Bool { Self.authorizationStatus(for: type) == .fullAccess }
  private func mayWrite(_ type: EKEntityType) throws { guard [.fullAccess, .writeOnly].contains(Self.authorizationStatus(for: type)) else { throw EKError(.eventStoreNotAuthorized) } }

  // MARK: Calendars
  open var sources: [EKSource] { [.local] }
  open var delegateSources: [EKSource] { [] }
  open func source(withIdentifier identifier: String) -> EKSource? { identifier == "local" ? .local : nil }
  open func calendars(for entityType: EKEntityType) -> [EKCalendar] { reads(entityType) ? Book.shared.read { $0.calendars.filter { $0.kind == entityType.rawValue } }.map(EKCalendar.init) : [] }
  open func calendar(withIdentifier identifier: String) -> EKCalendar? { Book.shared.calendar(identifier) }
  open var defaultCalendarForNewEvents: EKCalendar? { [.fullAccess, .writeOnly].contains(Self.authorizationStatus(for: .event)) ? Book.shared.read { $0.calendars.first { $0.kind == EKEntityType.event.rawValue } }.map(EKCalendar.init) : nil }
  open func defaultCalendarForNewReminders() -> EKCalendar? { calendars(for: .reminder).first }
  open func saveCalendar(_ calendar: EKCalendar, commit: Bool) throws {
    guard let type = EKEntityType(rawValue: calendar.saved.kind) else { return }
    try mayWrite(type); let new = calendar.saved
    try later(commit) { try Book.shared.change { if let index = $0.calendars.firstIndex(where: { $0.id == new.id }) { $0.calendars[index] = new } else { $0.calendars.append(new) } } }
  }
  open func removeCalendar(_ calendar: EKCalendar, commit: Bool) throws {
    let id = calendar.calendarIdentifier; if let type = EKEntityType(rawValue: calendar.saved.kind) { try mayWrite(type) }
    try later(commit) { try Book.shared.change { $0.calendars.removeAll { $0.id == id }; $0.items.removeAll { $0.calendar == id } } }
  }

  // MARK: Saving
  private func later(_ commit: Bool, _ change: @escaping () throws -> Void) throws { lock.withLock { waiting.append(change) }; if commit { try self.commit() } }
  open func commit() throws {
    let all = lock.withLock { defer { waiting = [] }; return waiting }
    for change in all { try change() }
    if !all.isEmpty { DispatchQueue.main.async { NotificationCenter.default.post(name: .EKEventStoreChanged, object: self) } }
  }
  open func reset() { lock.withLock { waiting = [] } }
  open func refreshSourcesIfNecessary() {}
  private func put(_ item: EKCalendarItem, _ commit: Bool) throws {
    item.saved.made = item.saved.made ?? Date(); item.saved.changed = Date(); item.kept = item.data(); let new = item.saved
    try later(commit) { try Book.shared.change { if let index = $0.items.firstIndex(where: { $0.id == new.id }) { $0.items[index] = new } else { $0.items.append(new) } } }
  }
  open func save(_ event: EKEvent, span: EKSpan, commit: Bool) throws {
    try mayWrite(.event)
    guard let calendar = event.calendar else { throw EKError(.noCalendar) }
    guard calendar.saved.kind == EKEntityType.event.rawValue else { throw EKError(.calendarDoesNotAllowEvents) }
    guard let start = event.startDate else { throw EKError(.noStartDate) }
    guard let end = event.endDate else { throw EKError(.noEndDate) }
    guard end >= start else { throw EKError(.datesInverted) }
    if let day = event.occurrence, !event.saved.rules.isEmpty, let old = Book.shared.item(event.saved.id), let first = old.start {
      // One of a repeating event: it leaves the row, alone or with all that follow.
      if day > first || span == .thisEvent {
        try cut(old, at: day, span, commit: false)
        event.saved.id = UUID().uuidString; event.saved.dropped = []
        if span == .thisEvent { event.saved.rules = [] }
      }
      event.occurrence = nil
    }
    try put(event, commit)
  }
  open func save(_ event: EKEvent, span: EKSpan) throws { try save(event, span: span, commit: true) }
  open func remove(_ event: EKEvent, span: EKSpan, commit: Bool) throws {
    try mayWrite(.event)
    guard let old = Book.shared.item(event.saved.id) else { throw EKError(.internalFailure) }
    if let day = event.occurrence, !old.rules.isEmpty, span == .thisEvent || day > old.start! { return try cut(old, at: day, span, commit: commit) }
    let id = old.id; try later(commit) { try Book.shared.change { $0.items.removeAll { $0.id == id } } }
  }
  open func remove(_ event: EKEvent, span: EKSpan) throws { try remove(event, span: span, commit: true) }
  private func cut(_ old: EKCalendarItem.Saved, at day: Date, _ span: EKSpan, commit: Bool) throws {
    try later(commit) { try Book.shared.change { all in
      guard let index = all.items.firstIndex(where: { $0.id == old.id }) else { return }
      if span == .thisEvent { all.items[index].dropped.append(day) } else {
        for rule in all.items[index].rules.indices { all.items[index].rules[rule].end = day.addingTimeInterval(-1); all.items[index].rules[rule].count = 0 }
      }
    } }
  }
  open func save(_ reminder: EKReminder, commit: Bool) throws {
    try mayWrite(.reminder)
    guard let calendar = reminder.calendar else { throw EKError(.noCalendar) }
    guard calendar.saved.kind == EKEntityType.reminder.rawValue else { throw EKError(.calendarDoesNotAllowReminders) }
    if !reminder.saved.rules.isEmpty, reminder.saved.due == nil { throw EKError(.recurringReminderRequiresDueDate) }
    try put(reminder, commit)
  }
  open func remove(_ reminder: EKReminder, commit: Bool) throws { try mayWrite(.reminder); let id = reminder.saved.id; try later(commit) { try Book.shared.change { $0.items.removeAll { $0.id == id } } } }

  // MARK: Reading
  private func event(_ saved: EKCalendarItem.Saved, at start: Date? = nil) -> EKEvent {
    let new = EKEvent(self); new.saved = saved
    if let start, let first = saved.start, let end = saved.end { new.saved.start = start; new.saved.end = start.addingTimeInterval(end.timeIntervalSince(first)); new.occurrence = start }
    new.kept = new.data(); return new
  }
  private func reminder(_ saved: EKCalendarItem.Saved) -> EKReminder { let new = EKReminder(self); new.saved = saved; new.kept = new.data(); return new }
  open func calendarItem(withIdentifier identifier: String) -> EKCalendarItem? {
    guard let one = Book.shared.item(identifier), reads(one.isReminder ? .reminder : .event) else { return nil }
    return one.isReminder ? reminder(one) : event(one, at: one.rules.isEmpty ? nil : one.start)
  }
  open func event(withIdentifier identifier: String) -> EKEvent? { calendarItem(withIdentifier: identifier) as? EKEvent }
  open func predicateForEvents(withStart startDate: Date, end endDate: Date, calendars: [EKCalendar]?) -> NSPredicate { Query(.events(startDate, endDate), calendars) }
  open func predicateForReminders(in calendars: [EKCalendar]?) -> NSPredicate { Query(.reminders(done: nil, nil, nil), calendars) }
  open func predicateForIncompleteReminders(withDueDateStarting startDate: Date?, ending endDate: Date?, calendars: [EKCalendar]?) -> NSPredicate { Query(.reminders(done: false, startDate, endDate), calendars) }
  open func predicateForCompletedReminders(withCompletionDateStarting startDate: Date?, ending endDate: Date?, calendars: [EKCalendar]?) -> NSPredicate { Query(.reminders(done: true, startDate, endDate), calendars) }
  /// At most four years, as on iOS.
  open func events(matching predicate: NSPredicate) -> [EKEvent] {
    guard let query = predicate as? Query, case .events(let from, let to) = query.kind, reads(.event) else { return [] }
    let last = min(to, from.addingTimeInterval(4 * 366 * 86400)), days = Calendar.current
    return Book.shared.read { $0.items }.filter { !$0.isReminder && query.calendars?.contains($0.calendar ?? "") ?? true }.flatMap { one -> [EKEvent] in
      guard let start = one.start, let end = one.end else { return [] }
      let long = end.timeIntervalSince(start)
      func inside(_ day: Date) -> Bool { day < last && (day.addingTimeInterval(long) > from || long == 0 && day >= from) }
      if one.rules.isEmpty { return inside(start) ? [event(one)] : [] }
      let starts = Set(one.rules.flatMap { EKRecurrenceRule($0).starts(from: start, before: last, days) }).subtracting(one.dropped)
      return starts.filter(inside).map { event(one, at: $0) }
    }.sorted { ($0.startDate, $0.saved.id) < ($1.startDate, $1.saved.id) }
  }
  open func enumerateEvents(matching predicate: NSPredicate, using block: (EKEvent, UnsafeMutablePointer<ObjCBool>) -> Void) { var stop = ObjCBool(false); for one in events(matching: predicate) { block(one, &stop); if stop.boolValue { return } } }
  @preconcurrency @discardableResult open func fetchReminders(matching predicate: NSPredicate, completion: @escaping @Sendable ([EKReminder]?) -> Void) -> Any {
    guard let query = predicate as? Query, case .reminders(let done, let from, let to) = query.kind, reads(.reminder) else { DispatchQueue.global().async { completion(nil) }; return 0 }
    let found = Book.shared.read { $0.items }.filter { one in
      guard one.isReminder, query.calendars?.contains(one.calendar ?? "") ?? true, done.map({ $0 == (one.done != nil) }) ?? true else { return false }
      guard from != nil || to != nil else { return true }
      guard let date = done == true ? one.done : one.due.flatMap({ Calendar.current.date(from: $0) }) else { return false }
      return date >= from ?? .distantPast && date <= to ?? .distantFuture
    }.map(reminder)
    DispatchQueue.global().async { completion(found) }; return 0
  }
  open func cancelFetchRequest(_ fetchIdentifier: Any) {}
}
