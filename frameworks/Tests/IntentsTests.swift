import AppIntents
import CoreFoundation
import CoreSpotlight
import DeviceCheck
import FoundationAdditions
import libxml2

enum Tab: String, AppEnum, Sendable {
  case home, search
  static let typeDisplayRepresentation: TypeDisplayRepresentation = "Tab"
  nonisolated static var caseDisplayRepresentations: [Tab: DisplayRepresentation] { [.home: .init(title: "Home Timeline"), .search: .init(title: "Search", image: .init(systemName: "magnifyingglass"))] }
}
struct City: Identifiable, AppEntity {
  let id: Int, name: String
  static let defaultQuery = CityQuery()
  static let typeDisplayRepresentation: TypeDisplayRepresentation = "City"
  var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
  static let all = [City(id: 1, name: "Rome"), City(id: 2, name: "Oslo")]
}
/// Schemas, by which Siri knows what an intent is
@AppIntent(schema: .system.search)
public struct SearchIntent: ShowInAppSearchResultsIntent {
  public static let searchScopes: [StringSearchScope] = [.general]
  public init() {}
  @Parameter(title: "Text", requestValueDialog: "What?") public var criteria: StringSearchCriteria
  public func perform() async throws -> some IntentResult { .result() }
}
@AppEntity(schema: .photos.asset) struct Photo: IndexedEntity {
  struct Q: IndexedEntityQuery {
    func entities(for ids: [String]) async throws -> [Photo] { [] }
    func reindexEntities(for identifiers: [String], indexDescription: CSSearchableIndexDescription) async throws {}
    func reindexAllEntities(indexDescription: CSSearchableIndexDescription) async throws {}
  }
  static let defaultQuery = Q()
  let id: String
  var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "Photo \(id)", subtitle: "x") }
}
@AppEnum(schema: .photos.filterType) enum Look: String { case warm; static let caseDisplayRepresentations: [Look: DisplayRepresentation] = [.warm: "Warm"] }
/// A query that Shortcuts can filter and sort
struct Stop: AppEntity {
  static var typeDisplayRepresentation: TypeDisplayRepresentation { "Stop" }
  static var defaultQuery: StopQuery { StopQuery() }
  let id: UUID
  @Property(title: "Name") var name: String
  @Property(title: "Route") var route: String?
  @Property(title: "Favorite") var favorite: Bool
  var displayRepresentation: DisplayRepresentation { "x" }
}
enum StopFilter: Sendable { case name(String), route(String?), favorite(Bool), has(String) }
struct StopQuery: EntityStringQuery, EntityPropertyQuery {
  static var properties: QueryProperties { QueryProperties {
    Property(\Stop.$name) { EqualToComparator { .name($0) }; ContainsComparator { .has($0) } }
    Property(\Stop.$route) { EqualToComparator { .route($0) }; HasPrefixComparator { .has($0) } }
    Property(\.$favorite) { EqualToComparator { .favorite($0) } }
  } }
  static var sortingOptions: SortingOptions { SortingOptions { SortableBy(\.$name); SortableBy(\.$favorite) } }
  func entities(for identifiers: [UUID]) async throws -> [Stop] { [] }
  func entities(matching string: String) async throws -> [Stop] { [] }
  func entities(matching comparators: [StopFilter], mode: ComparatorMode, sortedBy: [EntityQuerySort<Stop>], limit: Int?) async throws -> [Stop] { [] }
}
struct CityQuery: EntityQuery {
  @IntentParameterDependency<AddCity>(\.$tab) var intent
  func entities(for ids: [City.ID]) async throws -> [City] { City.all.filter { ids.contains($0.id) } }
  func suggestedEntities() async throws -> [City] { intent?.tab == .home ? [] : City.all }
  func defaultResult() async -> City? { City.all[0] }
}
struct Names: DynamicOptionsProvider { func results() async throws -> [String] { ["a", "b"] } }
struct AddCity: AppIntent {
  static let title: LocalizedStringResource = "Add City"
  static let description = IntentDescription("Adds a city.")
  static let openAppWhenRun = false
  @Parameter(title: "City", requestValueDialog: IntentDialog("Which one?")) var city: City
  @Parameter(title: LocalizedStringResource("Name", comment: "x"), optionsProvider: Names()) var name: String?
  @Parameter(title: "Tab", default: .search) var tab: Tab
  @Parameter(title: "Files", supportedContentTypes: [.image], inputConnectionBehavior: .connectToPreviousIntentResult) var files: [IntentFile]
  @Dependency var store: Store
  static var parameterSummary: some ParameterSummary { Summary("Add \(\.$city) to \(\.$tab)") { \.$name; \.$files } }
  @MainActor func perform() async throws -> some IntentResult & ProvidesDialog & ReturnsValue<Int> { store.names.append(city.name); return .result(value: city.id, dialog: "Added \(city.name)") }
}
struct Plain: AppIntent {
  static let title: LocalizedStringResource = "Plain"
  static var parameterSummary: some ParameterSummary { When(\.$on, .equalTo, true) { Summary("On") } otherwise: { Summary("Off \(\.$on)") } }
  @Parameter(title: "On") var on: Bool
  func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView { if on { return .result(dialog: "on") }; return .result(dialog: "off") }
}
struct Config: WidgetConfigurationIntent { static let title: LocalizedStringResource = "Config"; @Parameter(title: "City") var city: City? }
struct Shortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(intent: AddCity(), phrases: ["Add with \(.applicationName)", "Add \(\.$tab)"], shortTitle: "Add", systemImageName: "plus")
    AppShortcut(intent: Plain(), phrases: ["Plain"], shortTitle: "Plain", systemImageName: "minus")
  }
}
final class Store: @unchecked Sendable { var names: [String] = [] }

@main struct Main {
  static func main() async throws {
    let store = Store(); AppDependencyManager.shared.add(dependency: store)
    let intent = AddCity(); same(intent.tab, .search, "default"); check(intent.name == nil, "optional"); intent.city = City.all[1]
    let result = try await intent.perform(); same(result.value, 2, "value"); same(result.dialog.map { String(localized: $0.full) }, "Added Oslo", "dialog"); same(store.names, ["Oslo"], "dependency")
    let config = Config(); config.city = City.all[0]; same(config.city?.name, "Rome", "a constant's parameter"); _ = try await config.perform()
    same(Tab.search.displayRepresentation.image, .init(systemName: "magnifyingglass"), "enum"); same(String(localized: City.all[0].displayRepresentation.title), "Rome", "entity")
    let all = try await City.defaultQuery.results(), first = await City.defaultQuery.defaultResult(), offered = try await intent.$name._offered() as? [String]; same(all.count, 2, "query"); same(first?.id, 1, "default entity"); same(offered, ["a", "b"], "options")
    same(Shortcuts.appShortcuts.count, 2, "shortcuts"); same(Shortcuts.appShortcuts[0]._shortTitle.map { String(localized: $0) }, "Add", "title")
    do { _ = try await DCAppAttestService.shared.generateKey(); check(false, "attest") } catch let error as DCError where error.code == .featureUnsupported { check(!DCDevice.current.isSupported, "device") }
    same(String(cString: __dispatch_queue_get_label(DispatchQueue(label: "mine"))), "mine", "label"); let inside = DispatchQueue(label: "inner").sync { String(cString: __dispatch_queue_get_label(nil)) }; same(inside, "inner", "current label")
    var count: Int32 = 1; OSAtomicDecrement32(&count); check(OSAtomicCompareAndSwap32(0, 5, &count) && count == 5 && Double(NSEC_PER_SEC) == 1e9, "atomic")
    same(CFStringConvertEncodingToNSStringEncoding(CFStringConvertIANACharSetNameToEncoding("ISO-8859-1" as CFString)), String.Encoding.isoLatin1.rawValue, "encoding by name"); same(CFStringConvertIANACharSetNameToEncoding("nope" as CFString), kCFStringEncodingInvalidId, "no such encoding")
    let text = "<a><b>hi</b></a>", document = xmlReadMemory(text, Int32(text.utf8.count), nil, nil, 0); same(String(cString: xmlNodeGetContent(xmlDocGetRootElement(document))), "hi", "libxml2"); xmlFreeDoc(document)
    let activity = NSUserActivity(activityType: "x"), id = UUID(); activity.appEntityIdentifier = EntityIdentifier(for: Stop.self, identifier: id)
    same(activity.appEntityIdentifier?.identifier, id.uuidString, "entity of an activity")
    same(String(localized: SearchIntent.title), "Search Intent", "a schema's title"); same(Photo(id: "7").attributeSet.title, "Photo 7", "what Spotlight shows")
    same(StopQuery.properties._all.map(\.comparators.count), [2, 2, 1], "filters"); same(StopQuery.sortingOptions._paths.count, 2, "sorting")
    finish("AppIntents, DeviceCheck, libxml2")
  }
}
