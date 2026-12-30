import AppIntents
import FoundationAdditions

struct Film: AppEntity {
  let id: UUID
  @Property(title: "Title") var title: String
  @Property(title: "Year") var year: Int
  @Property(title: "Seen") var seen: Date?
  @Property(title: "Tags") var tags: [String]
  static let typeDisplayRepresentation: TypeDisplayRepresentation = "Film"
  static let defaultQuery = Films()
  var displayRepresentation: DisplayRepresentation { "\(title)" }
  init(_ title: String, _ year: Int, _ tags: [String]) { id = UUID(); self.title = title; self.year = year; self.tags = tags; seen = nil }
}
struct Films: EntityPropertyQuery {
  static let all = [Film("Alien", 1979, ["space", "dark"]), Film("Heat", 1995, ["city"]), Film("Dune", 2021, ["space"])]
  static let sortingOptions = SortingOptions {
    SortableBy(\.$title)
    SortableBy(\.$year)
  }
  static let properties = QueryProperties {
    Property(\.$title) {
      EqualToComparator { NSPredicate(format: "title = %@", $0) }
      ContainsComparator { NSPredicate(format: "title CONTAINS %@", $0) }
      HasPrefixComparator { NSPredicate(format: "title BEGINSWITH %@", $0) }
    }
    Property(\.$year) {
      LessThanComparator { NSPredicate(format: "year < %d", $0) }
      GreaterThanOrEqualToComparator { NSPredicate(format: "year >= %d", $0) }
      IsBetweenComparator { NSPredicate(format: "year BETWEEN {%d, %d}", $0, $1) }
    }
    Property(\.$seen) {
      LessThanComparator { NSPredicate(format: "seen < %@", $0 as NSDate) }
    }
    Property(\.$tags) {
      ContainsComparator { NSPredicate(format: "tags CONTAINS %@", $0) }
    }
  }
  func entities(for ids: [UUID]) async throws -> [Film] { Self.all.filter { ids.contains($0.id) } }
  func entities(matching comparators: [NSPredicate], mode: ComparatorMode, sortedBy: [Sort<Film>], limit: Int?) async throws -> [Film] {
    let rows = Self.all.map { film in (film, ["title": film.title, "year": film.year, "tags": film.tags] as NSDictionary) }
    var found = rows.filter { row in mode == .and ? comparators.allSatisfy { $0.evaluate(with: row.1) } : comparators.contains { $0.evaluate(with: row.1) } }.map(\.0)
    for sort in sortedBy where sort.by == \Film.$year { found.sort { sort.order == .ascending ? $0.year < $1.year : $0.year > $1.year } }
    return limit.map { Array(found.prefix($0)) } ?? found
  }
}
struct Authors: DynamicOptionsProvider {
  func results() async throws -> ItemCollection<String> {
    ItemCollection(promptLabel: "Who") {
      ItemSection("Italian") { "Dante"; "Manzoni" }
      ItemSection("Russian") { "Chekhov"; Item("Tolstoy", title: "Leo Tolstoy") }
    }
  }
}
struct WatchFilms: ForegroundContinuableIntent {
  static let title: LocalizedStringResource = "Watch"
  @Parameter(title: "Author", optionsProvider: Authors()) var author: String
  @Parameter(title: "Fail", default: false) var fail: Bool
  @MainActor static var opened = 0
  func perform() async throws -> some IntentResult & ReturnsValue<String> {
    if fail { throw needsToContinueInForegroundError("Open first") { Self.opened += 1 } }
    let more = try await requestToContinueInForeground { Self.opened += 10; return "!" }
    return .result(value: author + more)
  }
}

@main struct Tests {
  static func main() async throws {
    let query = Films()
    let space = try Films.properties._map(\Film.$tags, "contains", "space")!, late = try Films.properties._map(\Film.$year, ">=", 1990)!
    same(try await query.entities(matching: [space, late], mode: .and, sortedBy: [], limit: nil).map(\.title), ["Dune"], "both")
    same(try await query.entities(matching: [space, late], mode: .or, sortedBy: [.init(_by: \Film.$year, order: .descending)], limit: 2).map(\.title), ["Dune", "Heat"], "either, sorted, two")
    same(try await query.entities(matching: [Films.properties._map(\Film.$title, "prefix", "Al")!], mode: .and, sortedBy: [], limit: nil).map(\.title), ["Alien"], "prefix")
    check(try Films.properties._map(\Film.$title, "<", "a") == nil, "a comparison the app doesn't offer")
    check(Films.sortingOptions[\Film.$title] != nil && Films.sortingOptions[\Film.$tags] == nil, "sorting")

    let authors = try await Authors().results()
    same(authors.items, ["Dante", "Manzoni", "Chekhov", "Tolstoy"], "items"); same(authors.sections.map { $0.title!.key }, ["Italian", "Russian"], "sections")
    same(authors.sections[1].items[1].title?.key, "Leo Tolstoy", "an item's own name")

    var films = EntityCollection<Film>(identifiers: [Films.all[2].id, Films.all[0].id]); films.append(Films.all[1])
    same(try await films.resolvedEntities().map(\.title), ["Dune", "Alien", "Heat"], "looked up, in order")
    films.remove(Films.all[0]); same(films.count, 2, "removed"); check(!films.contains(Films.all[0]), "not there")
    same(EntityIdentifier(for: Films.all[0]), EntityIdentifier(for: Film.self, identifier: Films.all[0].id), "identifiers")
    same(EntityIdentifier(activityIdentifier: "Film/7")?.identifier, "7", "from an activity"); check(EntityIdentifier(activityIdentifier: "Song/7") == nil, "no such entity")
    let id = SyncableEntityIdentifier(local: "a:1", stable: 42)
    let back = SyncableEntityIdentifier<String, Int>.entityIdentifier(for: id.entityIdentifierString); same(back?.local, "a:1", "both identifiers"); same(back?.stable, 42, "kept")

    same(try await _runShortcut("WatchFilms", values: ["author": "dante"]).value, "Dante!", "goes on in front"); same(await WatchFilms.opened, 10, "ran")
    same(try await _runShortcut("WatchFilms", values: ["author": "Dante", "fail": "yes"]).dialog, "Open first", "the error leads to the app"); same(await WatchFilms.opened, 11, "ran too")
    let list = await _shortcutList(); check(list.contains(#""choices":["Dante","Manzoni","Chekhov","Tolstoy"]"#), "options are listed")
    finish("PropertyQuery")
  }
}
