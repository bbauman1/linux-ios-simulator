// Compiled with -default-isolation MainActor, as Xcode's new projects are. SwiftData's models stay usable on every actor there.
import Foundation
import SwiftData
import AppIntents

@Model class Stored { var name: String; var count = 0; init(name: String) { self.name = name } }
@Model class Coded: Codable, Equatable {
  @Attribute(.unique) var id: Int
  init(id: Int) { self.id = id }
  required init(from decoder: any Decoder) throws { id = try decoder.singleValueContainer().decode(Int.self) }
  func encode(to encoder: any Encoder) throws { var all = encoder.singleValueContainer(); try all.encode(id) }
  static func == (a: Coded, b: Coded) -> Bool { a.id == b.id }
}
nonisolated protocol Synced: PersistentModel { var key: String { get } }
nonisolated extension Stored: Synced { var key: String { name } }
nonisolated func total(_ all: [Stored]) -> Int { all.reduce(0) { $0 + $1.count } }
nonisolated func first<T: Synced>(_ type: T.Type, in context: ModelContext) throws -> String? { try context.fetch(FetchDescriptor<T>()).first?.key }

struct Box: AppEntity {
  static let typeDisplayRepresentation: TypeDisplayRepresentation = "Box", defaultQuery = BoxQuery()
  var id: String
  var displayRepresentation: DisplayRepresentation { "\(id)" }
  struct BoxQuery: EntityQuery { @MainActor func entities(for ids: [String]) async throws -> [Box] { ids.map(Box.init) } }
}
// A second kind of question for the same query, answered on the main actor.
extension Box.BoxQuery: IntentValueQuery { @MainActor func values(for text: String) async throws -> [Box] { [Box(id: text)] } }

actor Worker {
  let container: ModelContainer
  init(_ container: ModelContainer) { self.container = container }
  func work() throws -> (Int, String?, [Int]) {
    let context = ModelContext(container), one = Stored(name: "a"); one.count = 3
    context.insert(one); context.insert(Coded(id: 7)); try context.save()
    let busy = try context.fetch(FetchDescriptor<Stored>(predicate: #Predicate { $0.count > 2 }, sortBy: [SortDescriptor(\.name)]))
    return (total(busy), try first(Stored.self, in: context), try context.fetch(FetchDescriptor<Coded>()).map(\.id))
  }
}
@main struct MainActorModelTests {
  static func main() async throws {
    let container = try ModelContainer(for: Stored.self, Coded.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let (count, name, ids) = try await Worker(container).work()
    same(count, 3, "count"); same(name, "a", "name"); same(ids, [7], "ids")
    same(try container.mainContext.fetchCount(FetchDescriptor<Stored>()), 1, "on the main actor")
    same(try await Box.BoxQuery().values(for: "q").map(\.id), ["q"], "a query by value")
    finish("Models in a module of the main actor")
  }
}
