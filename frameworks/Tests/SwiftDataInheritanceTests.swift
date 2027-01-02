import Foundation
import FoundationAdditions
import SwiftData

@Model class Trip {
  var name: String
  var start: Date
  var cost = 10
  @Relationship(deleteRule: .cascade, inverse: \Stay.trip) var stays: [Stay] = []
  init(name: String, start: Date) { self.name = name; self.start = start; self.cost += 1 }
  var title: String { name }
}
@Model class BusinessTrip: Trip {
  var perdiem: Double
  var reason: String?
  init(name: String, start: Date, perdiem: Double) { self.perdiem = perdiem; super.init(name: name, start: start); self.cost += 1; self.reason = "talk" }
  override var title: String { "\(name) (\(perdiem))" }
}
@Model final class Fair: BusinessTrip { var hall = "A"; init(name: String) { super.init(name: name, start: Date(timeIntervalSinceReferenceDate: 3), perdiem: 1) } }
@Model final class PersonalTrip: Trip { var reason: Int = 4; override init(name: String, start: Date) { super.init(name: name, start: start) } }
@Model final class Stay { var place: String; var trip: Trip?; init(place: String) { self.place = place } }

@main struct SwiftDataInheritanceTests {
  static func main() throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("inherit-\(getpid()).store"); defer { try? FileManager.default.removeItem(at: url) }
    let schema = Schema([Fair.self, PersonalTrip.self]); same(Set(schema.entities.map(\.name)), ["Trip", "BusinessTrip", "Fair", "PersonalTrip", "Stay"], "those above come along"); same(schema.entity(for: Fair.self)?.superentityName, "BusinessTrip", "the parent")
    let context = ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(url: url)))
    let plain = Trip(name: "Rome", start: Date(timeIntervalSinceReferenceDate: 1)), work = BusinessTrip(name: "Oslo", start: Date(timeIntervalSinceReferenceDate: 2), perdiem: 50), fair = Fair(name: "Expo"), own = PersonalTrip(name: "Home", start: Date(timeIntervalSinceReferenceDate: 4))
    same(work.name, "Oslo", "a value of the parent"); same(work.cost, 12, "changed by both inits"); same(work.reason, "talk", "one of its own"); same(fair.perdiem, 1, "two levels up"); same(fair.name, "Expo", "three levels"); same(fair.title, "Expo (1.0)", "overridden")
    let stay = Stay(place: "Hotel"); work.stays.append(stay); for trip in [plain, work, fair, own] { context.insert(trip) }; same(stay.trip === work, true, "the other side"); try context.save()

    let fresh = ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(url: url))), order = [SortDescriptor(\Trip.start)]
    let all = try fresh.fetch(FetchDescriptor<Trip>(sortBy: order)); same(all.map(\.name), ["Rome", "Oslo", "Expo", "Home"], "all kinds"); same(all.map { String(describing: type(of: $0)) }, ["Trip", "BusinessTrip", "Fair", "PersonalTrip"], "each of its class")
    same((all[1] as? BusinessTrip)?.perdiem, 50, "with its own values"); same((all[3] as? PersonalTrip)?.reason, 4, "the same name with another type"); same(all[1].stays.first?.place, "Hotel", "a relationship of the parent"); same(all[1].persistentModelID.entityName, "BusinessTrip", "its name")
    same(try fresh.fetch(FetchDescriptor<BusinessTrip>()).count, 2, "a kind and those below it"); same(try fresh.fetchCount(FetchDescriptor<Fair>()), 1, "only the last")
    same(try fresh.fetch(FetchDescriptor<Trip>(predicate: #Predicate { $0 is BusinessTrip }, sortBy: order)).map(\.name), ["Oslo", "Expo"], "by its class"); same(try fresh.fetch(FetchDescriptor<Trip>(predicate: #Predicate { trip in if let work = trip as? BusinessTrip { work.perdiem > 10 } else { false } })).map(\.name), ["Oslo"], "by a value of its class")
    let found = try fresh.fetch(FetchDescriptor<Stay>()).first!; same(found.trip === all[1], true, "a reference to the parent's type"); same((found.trip as? BusinessTrip)?.perdiem, 50, "finds the real one")

    let old = try ModelContext(ModelContainer(for: schema, configurations: ModelConfiguration(url: url))); same(try old.fetch(FetchDescriptor<Stay>()).first?.trip?.name, "Oslo", "also when it was not loaded")
    let trip = all[2] as! Fair; trip.name = "Expo 2"; trip.perdiem = 9; trip.hall = "B"; try fresh.save(); let again = try old.fetch(FetchDescriptor<Fair>()).first; same(again?.name, "Expo 2", "changes of all levels"); same(again?.perdiem, 9, "the middle"); same(again?.hall, "B", "the last")
    let last = try fresh.fetchHistory(HistoryDescriptor<DefaultHistoryTransaction>()).last?.changes.first; if case .update(let c as DefaultHistoryUpdate<Fair>)? = last { same(c.updatedAttributes.count, 1, "in the history, with the paths of its own class") } else { check(false, "in the history") }
    fresh.delete(all[1]); try fresh.save(); same(try old.fetchCount(FetchDescriptor<Stay>()), 0, "what belongs to it goes too"); try fresh.delete(model: Trip.self, includeSubclasses: false); try fresh.save(); same(try old.fetch(FetchDescriptor<Trip>(sortBy: order)).map(\.name), ["Expo 2", "Home"], "only the plain ones"); try fresh.delete(model: Trip.self); try fresh.save(); same(try old.fetchCount(FetchDescriptor<Trip>()), 0, "all")

    let undo = UndoManager(); undo.groupsByEvent = false; let more = Fair(name: "Undo"); fresh.insert(more); fresh.undoManager = undo; undo.beginUndoGrouping(); more.name = "Done"; more.hall = "C"; undo.endUndoGrouping(); undo.undo(); same(more.name, "Undo", "undone above"); same(more.hall, "A", "and below")
    finish("SwiftData inheritance")
  }
}
