import AppIntents
import FoundationAdditions

enum Drink: String, AppEnum {
  case water, tea
  static let typeDisplayRepresentation: TypeDisplayRepresentation = "Drink"
  static let caseDisplayRepresentations: [Drink: DisplayRepresentation] = [.water: "Water", .tea: DisplayRepresentation(title: "Green tea", synonyms: ["Matcha"])]
}
struct Book: AppEntity {
  let id: Int; let name: String
  static let typeDisplayRepresentation: TypeDisplayRepresentation = "Book"
  static let defaultQuery = Books()
  var displayRepresentation: DisplayRepresentation { "\(name)" }
}
struct Books: EntityStringQuery {
  static let all = [Book(id: 1, name: "Emma"), Book(id: 2, name: "Middlemarch")]
  func entities(for ids: [Int]) async throws -> [Book] { Self.all.filter { ids.contains($0.id) } }
  func entities(matching text: String) async throws -> [Book] { Self.all.filter { $0.name.lowercased().hasPrefix(text.lowercased()) } }
  func suggestedEntities() async throws -> [Book] { Self.all }
}
struct Cups: DynamicOptionsProvider { func results() async throws -> [Int] { [1, 2, 3] } }

struct Brew: LongRunningIntent, CancellableIntent {
  static let title: LocalizedStringResource = "Brew"
  static let ended = Ended()
  @Parameter(title: "Forever", default: false) var forever: Bool
  func perform() async throws -> some IntentResult & ReturnsValue<Int> {
    progress.totalUnitCount = 10
    let done = try await performBackgroundTask {
      progress.completedUnitCount = 5
      if forever { try await Task.sleep(for: .seconds(20)) }
      return Int(progress.fractionCompleted * 100)
    } onCancel: { Self.ended.add($0) }
    return .result(value: done)
  }
}
final class Ended: @unchecked Sendable { private let lock = NSLock(); private var all: [IntentCancellationReason] = []; func add(_ one: IntentCancellationReason) { lock.withLock { all.append(one) } }; var now: [IntentCancellationReason] { lock.withLock { all } } }
struct LogDrink: AppIntent {
  static let title: LocalizedStringResource = "Log a drink"
  static let description = IntentDescription("Adds a drink.")
  @Parameter(title: "Drink") var drink: Drink
  @Parameter(title: "Cups", default: 1, optionsProvider: Cups()) var cups: Int
  @Parameter(title: "Note") var note: String?
  func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog { .result(value: cups * 2, dialog: "Logged \(cups) \(drink.rawValue)\(note ?? "")") }
}
struct OpenBook: AppIntent {
  static let title: LocalizedStringResource = "Open book"
  @Parameter(title: "Book") var book: Book
  @Parameter(title: "Pages") var pages: [Int]?
  func perform() async throws -> some IntentResult & ReturnsValue<Book> { .result(value: book) }
}
struct Next: AppIntent {
  static let title: LocalizedStringResource = "Next"
  func perform() async throws -> some IntentResult & OpensIntent { let log = LogDrink(); log.drink = .tea; return .result(opensIntent: log) }
}
struct Broken: AppIntent {
  struct Problem: LocalizedError { var errorDescription: String? { "The kettle is off." } }
  static let title: LocalizedStringResource = "Broken"
  func perform() async throws -> some IntentResult { throw Problem(); return .result() }
}
struct Hidden: AppIntent { static let title: LocalizedStringResource = "Hidden"; static let isDiscoverable = false; func perform() async throws -> some IntentResult { .result() } }
struct Shortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(intent: LogDrink(), phrases: ["Log a \(\.$drink) in \(.applicationName) now", "Drink \(\.$drink)"], shortTitle: "Drink up", systemImageName: "drop")
    AppShortcut(intent: OpenBook(), phrases: ["Read \(\.$book)"], shortTitle: "Read", systemImageName: "book")
  }
}

func problem(_ name: String, _ values: [String: String] = [:]) async -> String { do { let r = try await _runShortcut(name, values: values); return "ran \(r)" } catch { return "\(error)" } }

@main struct Tests {
  static func main() async throws {
    same(_appIntents().map { "\($0)" }, ["Brew", "Broken", "LogDrink", "Next", "OpenBook"], "intents found, without the hidden one")
    same(_appShortcuts().count, 2, "shortcuts")
    var r = try await _runShortcut("LogDrink", values: ["drink": "tea", "cups": "3", "note": "!"])
    same(r.dialog, "Logged 3 tea!", "by name"); same(r.value, "6", "value")
    r = try await _runShortcut("log a drink", values: ["Drink": "matcha"]); same(r.dialog, "Logged 1 tea", "by title, a synonym, the default")
    r = try await _runShortcut("Drink green tea"); same(r.dialog, "Logged 1 tea", "a phrase with its parameter at the end")
    r = try await _runShortcut("log a WATER in now!"); same(r.dialog, "Logged 1 water", "a parameter in the middle")
    r = try await _runShortcut("Read middle"); same(r.value, "Middlemarch", "an entity by search")
    r = try await _runShortcut("OpenBook", values: ["book": "1", "pages": "4, 5"]); same(r.value, "Emma", "an entity by identifier")
    r = try await _runShortcut("Next"); same(r.dialog, "Logged 1 tea", "goes on to the next intent"); same(r.value, "2", "and its value")
    same(await problem("OpenBook"), "OpenBook needs a value for \"book\" (Book). Choices: Emma, Middlemarch", "missing")
    same(await problem("Fly"), "the app has no shortcut or intent called \"Fly\"", "unknown")
    same(await problem("LogDrink", ["size": "1"]), "LogDrink has no parameter called \"size\". It has: drink, cups, note", "unknown parameter")
    same(await problem("LogDrink", ["drink": "milk"]), "\"milk\" is not a value for Drink (Drink)", "not a case")
    let json: String = await withCheckedContinuation { go in
      let box = Unmanaged.passRetained(Box(go))
      _runShortcut(#"{"name": "Broken"}"#, box.toOpaque()) { @Sendable in Unmanaged<Box>.fromOpaque($0!).takeRetainedValue().go.resume(returning: String(cString: $1)) }
    }
    same(json, #"{"error":"The kettle is off."}"#, "an intent's own error, through C")
    let list = try JSONSerialization.jsonObject(with: Data(await _shortcutList().utf8)) as! [String: [[String: Any]]]
    same(list["shortcuts"]?.first?["title"] as? String, "Drink up", "listed shortcut")
    let fields = list["intents"]?.first { $0["name"] as? String == "LogDrink" }?["parameters"] as? [[String: Any]]
    same(fields?.map { $0["name"] as? String }, ["drink", "cups", "note"], "listed parameters"); same(fields?.map { $0["required"] as? Bool }, [true, false, false], "required")
    same(fields?.map { $0["choices"] as? [String] }, [["Water", "Green tea"], ["1", "2", "3"], []], "choices")
    let link = URL(string: "https://example.org")!
    nonisolated(unsafe) var opened: URL?
    OpenURLIntent._open = { opened = $0 }
    _ = try? await OpenURLIntent(link).perform()
    same(opened, link, "opening a link"); same(OpenURLIntent(link).url, link, "its link")
    same(try? await Brew().perform().value, 50, "a long task and its progress"); same(Brew().progress.totalUnitCount, 10, "one progress for an intent that the app runs itself")
    let slow = Brew(); slow.forever = true
    let task = Task { try await slow.perform() }; try? await Task.sleep(for: .milliseconds(100)); task.cancel(); let stopped = await task.result
    check((try? stopped.get()) == nil, "a cancelled task throws"); same(Brew.ended.now, [.userCancelled], "why it was cancelled")
    finish("Shortcuts")
  }
}
final class Box: Sendable { let go: CheckedContinuation<String, Never>; init(_ go: CheckedContinuation<String, Never>) { self.go = go } }
