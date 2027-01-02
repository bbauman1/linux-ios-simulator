import AppIntents
import FoundationAdditions

@AppEntity(schema: .photos.album) struct AlbumEntity {
  static let defaultQuery = AlbumQuery()
  let id: String
  var name: String
  var creationDate: Date?
  var displayRepresentation: DisplayRepresentation { "\(name)" }
}
struct AlbumQuery: EntityQuery {
  static let all: [AlbumEntity] = ["Summer", "Winter"].map { let album = AlbumEntity(id: $0.lowercased()); album.name = $0; return album }
  func entities(for ids: [String]) async throws -> [AlbumEntity] { Self.all.filter { ids.contains($0.id) } }
  func suggestedEntities() async throws -> [AlbumEntity] { Self.all }
}
@AppEntity(schema: .audio.warmupAudioQueueResult) struct WarmUpResult: TransientAppEntity { var displayRepresentation: DisplayRepresentation { "Ready" } }
@AppEnum(schema: .photos.filterType) enum FilterType: String {
  case vivid, noir
  static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [.vivid: "Vivid", .noir: "Noir"]
}
@AppEntity(.generable) struct FlightSearch: TransientAppEntity {
  static let typeDisplayRepresentation: TypeDisplayRepresentation = "Flight Search"
  @Property(title: "Origin", description: "Code of the airport") var origin: String
  init() {}
  var displayRepresentation: DisplayRepresentation { "\(origin)" }
}
@AppIntent(.tool) struct FindFlights: AppIntent {
  static let title: LocalizedStringResource = "Find Flights"
  @Parameter(title: "Search", description: "The route") var search: FlightSearch
  func perform() async throws -> some IntentResult { .result() }
}
@AppIntent([.tool], schema: .photos.openAlbum) struct OpenTripIntent: OpenIntent { var target: AlbumEntity; func perform() async throws -> some IntentResult { .result() } }
@AppIntent(schema: .photos.openAlbum) struct OpenAlbumIntent: OpenIntent {
  var target: AlbumEntity
  @MainActor static var opened = ""
  @MainActor func perform() async throws -> some IntentResult { Self.opened = target.name; return .result() }
}
struct ShelfIntent: AppIntent {
  struct Names: DynamicOptionsProvider { func results() async throws -> [String] { ["A", "B"] } }
  static let title: LocalizedStringResource = "Shelf"
  @Parameter(optionsProvider: Names()) var name: String
  func perform() async throws -> some IntentResult { .result() }
}
@AssistantIntent(schema: .photos.setFilter) struct SetFilterIntent {
  static let title: LocalizedStringResource = "Filter it"
  var filter: FilterType
  func perform() async throws -> some IntentResult & ReturnsValue<String> { .result(value: filter.rawValue) }
}
/// Its parameter has the name of what an intent is called.
@AppIntent(.tool, schema: .journal.createEntry) struct LogMealIntent { var title: String?; var entryDate: Date?; func perform() async throws -> some IntentResult { .result() } }
@AppEntity(.generable) struct Draft {
  @Property(title: "Name", description: "Such as eggs") var name: String
  @Property(title: "Amount") var amount: Double?
  var displayRepresentation: DisplayRepresentation { "\(name)" }
  init() {}
}
@AppIntent(.tool) struct AddDraftIntent {
  static let title: LocalizedStringResource = "Add"
  @Parameter(title: "Draft", description: "What to add") var draft: Draft
  func perform() async throws -> some ReturnsValue<String> { .result(value: draft.name) }
}
/// Its parameter has the name of what every intent has.
@AppIntent(.tool, schema: .photos.openAlbum) struct RenameIntent {
  var title: String?
  func perform() async throws -> some ReturnsValue<String> { .result(value: title ?? "") }
}
@UnionValue enum Found { case album(AlbumEntity), text(String) }

struct Recipe: IndexedEntity {
  static let typeDisplayRepresentation: TypeDisplayRepresentation = "Recipe"
  static let defaultQuery = Recipes()
  let id: Int
  @Property(title: "Name") var name: String
  @Property(title: "Author", indexingKey: \.creator) var author: String
  @Property(indexingKey: \.keywords) var tags: [String]?
  @ComputedProperty(title: "Short name", indexingKey: \.subject) var short: String { String(name.prefix(3)) }
  @DeferredProperty(title: "Reviews") var reviews: [String] { get async throws { ["good", name] } }
  var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)", subtitle: "by \(author)") }
  init(_ id: Int, _ name: String, _ author: String, _ tags: [String]) { self.id = id; self.name = name; self.author = author; self.tags = tags }
}
struct Recipes: EntityQuery { func entities(for ids: [Int]) async throws -> [Recipe] { [] } }

@main struct Tests {
  static func main() async throws {
    same(OpenAlbumIntent.title.key, "Open album", "a title from the type"); same(SetFilterIntent.title.key, "Filter it", "its own title")
    same(AlbumEntity.typeDisplayRepresentation.name.key, "Album", "an entity's name"); same(FilterType.typeDisplayRepresentation.name.key, "Filter type", "an enum's name")
    _ = try await _runShortcut("OpenAlbumIntent", values: ["target": "winter"]); same(await OpenAlbumIntent.opened, "Winter", "the plain variable is a parameter")
    same(try await _runShortcut("filter it", values: ["filter": "Noir"]).value, "noir", "an older schema")
    same(try await ShelfIntent().$name._offered() as? [String], ["A", "B"], "options without a title")
    same(Found.text("a")._case, .text, "a union"); same(Found.Cases.allCases.count, 2, "its cases")

    let soup = Recipe(1, "Leek soup", "Ada", ["warm", "green"])
    same(soup.$short.wrappedValue, "Lee", "computed"); same(soup.$short.title?.key, "Short name", "its title")
    same(try await soup.$reviews._value(), ["good", "Leek soup"], "deferred")
    let set = soup.attributeSet
    same(set.displayName, "Leek soup", "name"); same(set.contentDescription, "by Ada", "subtitle"); same(set.creator, "Ada", "a property's key"); same(set.keywords, ["warm", "green"], "an optional one")
    let index = CSSearchableIndex.default()
    try await index.indexAppEntities([soup, Recipe(2, "Rye bread", "Bo", ["dark"])])
    func find(_ text: String) async throws -> [String] {
      let query = CSSearchQuery(queryString: text, queryContext: nil); var ids: [String] = []
      for try await item in query.results { ids.append(item.item.uniqueIdentifier) }
      return ids
    }
    same(try await find("creator == 'Ada'"), ["1"], "found")
    let item = CSSearchableItem(uniqueIdentifier: "memo", domainIdentifier: nil, attributeSet: CSSearchableItemAttributeSet(contentType: .text))
    check(item.relatedAppEntityIdentifier == nil, "no entity yet"); item.associateAppEntity(soup)
    same(item.relatedAppEntityIdentifier, EntityIdentifier(for: soup), "an item's entity"); same(item.uniqueIdentifier, "memo", "its own name stays")
    let made = CSSearchableItem(appEntity: soup); same(made.attributeSet.creator, "Ada", "an item from an entity"); same(made.relatedAppEntityIdentifier?.identifier, "1", "and which one")
    func type(_ text: String) async throws -> [String] {
      let context = CSUserQueryContext(); context.maxSuggestionCount = 1; var all: [String] = []
      for try await one in CSUserQuery(userQueryString: text, userQueryContext: context).responses { switch one { case .item(let item): all.append("item " + item.id); case .suggestion(let s): all.append("goes on to " + s.id) } }
      return all
    }
    same(try await type("le so"), ["item 1"], "words that begin"); same(try await type("rye"), ["goes on to Rye bread", "item 2"], "a suggestion"); same(try await type("milk"), [], "nothing"); same(try await type("ada"), ["item 1"], "by the author")
    try await index.deleteAppEntities(identifiedBy: [1], ofType: Recipe.self); same(try await find("creator == 'Ada'"), [], "deleted")
    same(try await find("creator == 'Bo'"), ["2"], "the other stays"); try await index.deleteAppEntities(ofType: Recipe.self); same(try await find("creator == 'Bo'"), [], "all deleted")
    let draft = Draft(); draft.name = "Eggs"; let add = AddDraftIntent(); add.draft = draft
    same(try await add.perform().value, "Eggs", "a tool takes a value that Siri writes")
    let rename = RenameIntent(); rename.title = "A"; same(try await rename.perform().value, "A", "a parameter called title"); same(RenameIntent.title.key, "Rename", "and the intent's own title")
    same(AppSchema(.photos.openAlbum as _AppSchemaIntent)._schema, "photos.openAlbum", "a schema knows its name")
    check(FindFlights() as Any is any ToolIntent && OpenTripIntent.self as Any is any ToolIntent.Type && FlightSearch() as Any is any GenerableEntity && !(OpenAlbumIntent.self as Any is any ToolIntent.Type), "tools for Siri"); same(String(localized: LogMealIntent.title), "Log meal", "a parameter called title")
    finish("Schemas")
  }
}

/// An answer made on the spot has properties too, and no identity.
private struct Playing: TransientAppEntity {
  static let typeDisplayRepresentation: TypeDisplayRepresentation = "Playing"
  @Property(title: "Title") var title: String
  @Property(title: "Author") var author: String?
  var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(title)") }
}
