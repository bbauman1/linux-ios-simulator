import Foundation
import SwiftData

@Model final class Trip {
  @Attribute(.unique) var name: String
  @Attribute(.preserveValueOnDeletion) var start: Date
  @Attribute(.preserveValueOnDeletion) var code: String?
  var cost = 0
  @Relationship(deleteRule: .cascade, inverse: \Stop.trip) var stops: [Stop] = []
  init(name: String, start: Date) { self.name = name; self.start = start }
}
@Model final class Stop { var place: String; var trip: Trip?; init(place: String) { self.place = place } }

@main struct SwiftDataHistoryTests {
  static func main() throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("history-\(getpid()).store"); defer { try? FileManager.default.removeItem(at: url) }
    var container = try ModelContainer(for: Trip.self, configurations: ModelConfiguration(url: url)); var context = ModelContext(container); context.author = "app"
    let observer = try HistoryObserver(observedModels: [Trip.self], modelContainer: container), widgets = try HistoryObserver(authors: ["widget"], modelContainer: container)
    nonisolated(unsafe) var remote = 0; let watcher = NotificationCenter.default.addObserver(forName: Notification.Name("NSPersistentStoreRemoteChangeNotification"), object: nil, queue: nil) { _ in remote += 1 }
    func all() throws -> [DefaultHistoryTransaction] { try context.fetchHistory(HistoryDescriptor<DefaultHistoryTransaction>()) }
    same(try all().count, 0, "nothing yet")

    let start = Date(timeIntervalSinceReferenceDate: 1000), trip = Trip(name: "Rome", start: start); context.insert(trip); try context.save()
    let first = try all(); same(first.count, 1, "one save"); same(first[0].author, "app", "by whom"); check(abs(first[0].timestamp.timeIntervalSinceNow) < 5, "when"); same(first[0].changes.count, 1, "one change"); same(first[0].changes[0].changedPersistentIdentifier, trip.persistentModelID, "of the trip")
    if case .insert(let c as DefaultHistoryInsert<Trip>) = first[0].changes[0] { same(c.transactionIdentifier, first[0].transactionIdentifier, "its save") } else { check(false, "an insert of a trip") }
    let token = first[0].token

    context.author = "widget"; trip.cost = 5; trip.code = "R1"; let stop = Stop(place: "Forum"); trip.stops.append(stop); try context.save()
    let news = try context.fetchHistory(HistoryDescriptor<DefaultHistoryTransaction>(predicate: #Predicate { $0.token > token })); same(news.count, 1, "after the token"); same(news.first?.changes.count, 2, "both")
    let updated = news[0].changes.compactMap { if case .update(let c as DefaultHistoryUpdate<Trip>) = $0 { c } else { nil } }.first; check(updated != nil, "an update"); check(updated!.updatedAttributes.contains { ($0 as PartialKeyPath<Trip>) == \Trip.cost }, "of the cost"); check(!updated!.updatedAttributes.contains { ($0 as PartialKeyPath<Trip>) == \Trip.name }, "not of the name")
    check(news[0].changes.contains { if case .insert(_ as DefaultHistoryInsert<Stop>) = $0 { true } else { false } }, "and a stop")
    same(try context.fetchHistory(HistoryDescriptor<DefaultHistoryTransaction>(predicate: #Predicate { $0.author == "widget" })).count, 1, "by author"); same(observer.eventCounter, 2, "observed"); same(widgets.eventCounter, 1, "only the widget's"); same(remote, 2, "announced as Core Data does")

    context.author = nil; context.delete(trip); try context.save(); let gone = try all().last!; same(gone.author, nil, "nobody"); same(gone.changes.count, 2, "with its stop")
    let tombstone = gone.changes.compactMap { if case .delete(let c as DefaultHistoryDelete<Trip>) = $0 { c.tombstone } else { nil } }.first
    same(tombstone?[\.start] as? Date, start, "what is left"); same(tombstone?[\.code] as? String, "R1", "of an optional"); check(tombstone?[\.name] == nil, "no more than that"); same(tombstone.map { Array($0).count }, 2, "all of it")

    // A unique value: the new model takes the place of the old one
    context.insert(Trip(name: "Oslo", start: start)); try context.save(); context.insert(Trip(name: "Oslo", start: Date())); try context.save(); if case .update? = try all().last?.changes.first {} else { check(false, "an update, not another insert") }

    // After a restart, with the same names
    let kept = try JSONDecoder().decode(DefaultHistoryToken.self, from: JSONEncoder().encode(token)); same(kept, token, "a token that was kept"); let count = try all().count
    context = ModelContext(try ModelContainer(for: Trip.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))); container = context.container; NotificationCenter.default.removeObserver(watcher)
    container = try ModelContainer(for: Trip.self, configurations: ModelConfiguration(url: url)); context = ModelContext(container); same(try all().count, count, "still there"); same(try context.fetchHistory(HistoryDescriptor<DefaultHistoryTransaction>(predicate: #Predicate { $0.token > kept })).count, count - 1, "and the token fits")
    var some = HistoryDescriptor<DefaultHistoryTransaction>(sortBy: [SortDescriptor(\.transactionIdentifier, order: .reverse)]); some.fetchLimit = 2; same(try context.fetchHistory(some).map(\.transactionIdentifier), [5, 4], "the last two")
    try context.deleteHistory(HistoryDescriptor<DefaultHistoryTransaction>(predicate: #Predicate { $0.token <= kept })); same(try all().count, count - 1, "cleared"); try context.deleteHistory(HistoryDescriptor<DefaultHistoryTransaction>()); same(try all().count, 0, "all of it")
    finish("SwiftData history")
  }
}
