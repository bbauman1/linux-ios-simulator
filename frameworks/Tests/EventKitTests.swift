import AdServices
import EventKit
import PushKit

final class Found: @unchecked Sendable { var reminders: [EKReminder] = [] }
@main struct Tests {
  static func fails(_ code: EKError.Code, _ what: String, _ body: () throws -> Void) { do { try body(); check(false, what) } catch { same((error as? EKError)?.code, code, what) } }
  static func fetch(_ store: EKEventStore, _ predicate: NSPredicate) async -> [String] { await withCheckedContinuation { done in store.fetchReminders(matching: predicate) { done.resume(returning: ($0 ?? []).map { $0.title }.sorted()) } } }

  static func main() async throws {
    let store = EKEventStore(), days = Calendar.current
    func date(_ month: Int, _ day: Int, _ hour: Int = 9) -> Date { days.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))! }
    func list(_ from: Date, _ to: Date) -> [EKEvent] { store.events(matching: store.predicateForEvents(withStart: from, end: to, calendars: nil)) }
    func dates(_ events: [EKEvent]) -> [String] { events.map { let parts = days.dateComponents([.month, .day], from: $0.startDate); return "\(parts.month!)/\(parts.day!)" } }
    same(EKEventStore.authorizationStatus(for: .event), .notDetermined, "not asked"); check(store.calendars(for: .event).isEmpty && store.defaultCalendarForNewEvents == nil, "nothing to see")
    same(try await store.requestWriteOnlyAccessToEvents(), true, "writing"); same(EKEventStore.authorizationStatus(for: .event), .writeOnly, "only"); check(list(date(1, 1), date(12, 31)).isEmpty, "can't read")
    same(try await store.requestFullAccessToEvents(), true, "all"); same(store.calendars(for: .event).map(\.title), ["Calendar"], "one calendar")

    check(EKEvent().eventIdentifier == nil, "an event for a preview")
    let lunch = EKEvent(eventStore: store); lunch.title = "Lunch"
    fails(.noCalendar, "no calendar") { try store.save(lunch, span: .thisEvent) }; lunch.calendar = store.defaultCalendarForNewEvents
    let place = EKStructuredLocation(title: "Cafe"); place.geoLocation = CLLocation(latitude: 1.5, longitude: 2.5); place.radius = 30; lunch.structuredLocation = place
    same([lunch.location, lunch.structuredLocation?.title], ["Cafe", "Cafe"], "place"); same([lunch.structuredLocation?.geoLocation?.coordinate.longitude, lunch.structuredLocation?.radius], [2.5, 30], "where it is")
    fails(.noStartDate, "no start") { try store.save(lunch, span: .thisEvent) }; lunch.startDate = date(3, 2, 12); lunch.endDate = date(3, 2, 11)
    fails(.datesInverted, "backwards") { try store.save(lunch, span: .thisEvent) }; lunch.endDate = date(3, 2, 13); lunch.addAlarm(EKAlarm(relativeOffset: -600)); check(lunch.eventIdentifier == nil && lunch.isNew, "new")
    try store.save(lunch, span: .thisEvent); same(list(date(3, 2, 0), date(3, 3, 0)).map(\.title), ["Lunch"], "found"); check(!lunch.hasChanges, "saved")
    check(list(date(3, 2, 13), date(3, 3, 0)).isEmpty, "over by then"); let again = store.event(withIdentifier: lunch.eventIdentifier)!; same(again.alarms?.first?.relativeOffset, -600, "its alarm")
    again.title = "Dinner"; check(again.hasChanges, "changed"); again.reset(); same(again.title, "Lunch", "as before")

    func repeating(_ title: String, _ start: Date, _ rule: EKRecurrenceRule) throws -> EKEvent {
      let one = EKEvent(eventStore: store); one.title = title; one.calendar = store.defaultCalendarForNewEvents; one.startDate = start; one.endDate = start.addingTimeInterval(3600); one.addRecurrenceRule(rule); try store.save(one, span: .futureEvents); return one
    }
    try store.remove(lunch, span: .thisEvent)
    let run = try repeating("Run", date(1, 5), EKRecurrenceRule(recurrenceWith: .weekly, interval: 1, daysOfTheWeek: [.init(.monday), .init(.wednesday)], daysOfTheMonth: nil, monthsOfTheYear: nil, weeksOfTheYear: nil, daysOfTheYear: nil, setPositions: nil, end: .init(occurrenceCount: 5)))
    same(dates(list(date(1, 1), date(12, 31))), ["1/5", "1/7", "1/12", "1/14", "1/19"], "Mondays and Wednesdays"); same(dates(list(date(1, 10), date(1, 13))), ["1/12"], "some of them")
    try store.remove(list(date(1, 7, 0), date(1, 8))[0], span: .thisEvent); same(dates(list(date(1, 1), date(12, 31))), ["1/5", "1/12", "1/14", "1/19"], "one less")
    let moved = list(date(1, 12, 0), date(1, 13))[0]; moved.title = "Swim"; try store.save(moved, span: .thisEvent); same(list(date(1, 1), date(12, 31)).map(\.title), ["Run", "Swim", "Run", "Run"], "one is another")
    try store.remove(list(date(1, 14, 0), date(1, 15))[0], span: .futureEvents); same(list(date(1, 1), date(12, 31)).map(\.title), ["Run", "Swim"], "the rest gone"); try store.remove(moved, span: .thisEvent); try store.remove(run, span: .futureEvents)
    let odd = date(1, 20).addingTimeInterval(0.6); _ = try repeating("Odd", odd, EKRecurrenceRule(recurrenceWith: .weekly, interval: 1, end: EKRecurrenceEnd(occurrenceCount: 1))); same(store.events(matching: store.predicateForEvents(withStart: odd, end: odd.addingTimeInterval(60), calendars: nil)).map(\.title), ["Odd"], "a first day with a part of a second"); try store.events(matching: store.predicateForEvents(withStart: odd, end: odd.addingTimeInterval(60), calendars: nil)).forEach { try store.remove($0, span: .futureEvents) }
    _ = try repeating("Rent", date(1, 31), EKRecurrenceRule(recurrenceWith: .monthly, interval: 1, end: nil)); same(dates(list(date(1, 1), date(6, 1))), ["1/31", "3/31", "5/31"], "months with 31 days")
    try store.remove(list(date(1, 1), date(2, 1))[0], span: .futureEvents); check(list(date(1, 1), date(12, 31)).isEmpty, "all of them")
    _ = try repeating("Pay", date(1, 30), EKRecurrenceRule(recurrenceWith: .monthly, interval: 1, daysOfTheWeek: [.init(.friday, weekNumber: -1)], daysOfTheMonth: nil, monthsOfTheYear: nil, weeksOfTheYear: nil, daysOfTheYear: nil, setPositions: nil, end: .init(end: date(4, 1))))
    same(dates(list(date(1, 1), date(12, 31))), ["1/30", "2/27", "3/27"], "last Fridays")
    _ = try repeating("Tax", date(4, 15), EKRecurrenceRule(recurrenceWith: .yearly, interval: 2, end: nil)); same(list(date(4, 1), date(4, 1).addingTimeInterval(3 * 366 * 86400)).map { days.component(.year, from: $0.startDate) }, [2026, 2028], "every other year")

    same(try await store.requestFullAccessToReminders(), true, "reminders"); let home = EKCalendar(for: .reminder, eventStore: store); home.title = "Home"; home.cgColor = CGColor(red: 1, green: 0, blue: 0, alpha: 1); try store.saveCalendar(home, commit: true)
    for (index, title) in ["Milk", "Bread"].enumerated() { let one = EKReminder(eventStore: store); one.title = title; one.calendar = home; one.dueDateComponents = DateComponents(year: 2026, month: 5, day: 1 + index); one.isCompleted = index == 1; try store.save(one, commit: false) }
    same(await fetch(store, store.predicateForReminders(in: nil)), [], "not yet"); try store.commit(); same(await fetch(store, store.predicateForReminders(in: [home])), ["Bread", "Milk"], "both")
    same(await fetch(store, store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: date(5, 3), calendars: nil)), ["Milk"], "open"); same(await fetch(store, store.predicateForCompletedReminders(withCompletionDateStarting: nil, ending: nil, calendars: nil)), ["Bread"], "done")
    same(store.calendars(for: .reminder).last?.cgColor.components, [1, 0, 0, 1], "red"); fails(.calendarDoesNotAllowEvents, "wrong list") { let one = EKEvent(eventStore: store); one.calendar = home; try store.save(one, span: .thisEvent) }
    try store.removeCalendar(home, commit: true); same(await fetch(store, store.predicateForReminders(in: nil)), [], "with its reminders")
    check((try? AAAttribution.attributionToken()) == nil && PKPushRegistry(queue: nil).pushToken(for: .voIP) == nil, "no tokens")
    finish("EventKit")
  }
}
