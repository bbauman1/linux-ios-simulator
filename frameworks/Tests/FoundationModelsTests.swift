import CoreImage
import Foundation
import FoundationModels
import Playgrounds

#Playground { let trip = try await LanguageModelSession().respond(to: "A trip", generating: Trip.self); print(trip.content) }
#Playground("With a name") { _ = 1 }

@Generable(description: "A trip") struct Trip: Equatable {
  @Guide(description: "A short title") var title: String
  @Guide(description: "Days", .range(1...5)) var days: Int
  @Guide(.count(2)) var stops: [Stop]
  var mood: Mood
  var note: String?
}
@Generable struct Stop: Equatable { var name: String; var price: Double; var isOpen: Bool }
@Generable enum Mood: String, CaseIterable { case calm, wild = "very wild" }
@Generable enum Shape: Equatable { case circle(radius: Double), named(String), none }
@Generable struct Tagged: Equatable { var id: GenerationID; var text: String }
@Generable public struct Open { public let kind = "fixed"; public var `class`: String; var double: Int { 2 } }
@Generable indirect enum Tree: Equatable { case leaf(Int), pair(left: Tree, right: Tree) }

/// Types inside another one that name each other.
enum Advisor {
  @Generable struct Entity: Equatable { var text: String; var kind: Kind? }
  @Generable enum Kind { case name, place }
  @Generable struct Extraction: Equatable { @Guide(.maximumCount(limit)) var entities: [Entity]; static let limit = 3 }
  @Generable struct Coded: Equatable { @Guide(key: "post_code", description: "Five digits", /[0-9]{5}/) var code: String }
  @Generable enum Answer: Equatable { case found(Entity), nothing }
}

final class Log: @unchecked Sendable { private let lock = NSLock(); private var all: [String] = []; func add(_ s: String) { lock.withLock { all.append(s) } }; var lines: [String] { lock.withLock { all } } }
struct Weather: Tool {
  let log: Log; let description = "The weather in a city"
  @Generable struct Arguments { @Guide(description: "The city") var city: String }
  func call(arguments: Arguments) async throws -> String { log.add(arguments.city); if arguments.city == "Nowhere" { throw CocoaError(.fileNoSuchFile) }; return "Sunny in \(arguments.city)" }
}
func content(_ json: String) throws -> GeneratedContent { try GeneratedContent(json: json) }
func use(_ script: String) { let file = FileManager.default.temporaryDirectory.appendingPathComponent("script.json"); try! Data(script.utf8).write(to: file); setenv("SIM_LANGUAGE_MODEL", file.path, 1) }
nonisolated(nonsending) func thrown(_ work: () async throws -> Void) async -> (any Error)? { do { try await work(); return nil } catch { return error } }

@Generable struct Picked { var image: ImageReference; var why: String }
@main struct Run {
  static func main() async throws {
    // Content
    let trip = Trip(title: "Alps", days: 3, stops: [.init(name: "Chur", price: 1.5, isOpen: true)], mood: .wild, note: nil), json = trip.generatedContent.jsonString
    check(json.contains("\"very wild\"") && !json.contains("note"), "written: \(json)")
    check(try Trip(content(json)) == trip, "read again")
    check(try Trip(trip.generatedContent) == trip, "read from content")
    check((try? Trip(content(#"{"title":"x"}"#))) == nil, "a missing property is an error")
    check((try? Mood(content(#""calm""#))) == .calm && (try? Mood(content(#""sad""#))) == nil, "enum")
    for one in [Shape.circle(radius: 2), .named("a"), .none] { check(try Shape(content(one.generatedContent.jsonString)) == one, "\(one): \(one.generatedContent.jsonString)") }
    let found = Advisor.Extraction(entities: [.init(text: "Chur", kind: .place), .init(text: "x", kind: nil)]); check(try Advisor.Extraction(content(found.generatedContent.jsonString)) == found, "types inside a type")
    check(try Advisor.Answer(content(Advisor.Answer.found(found.entities[0]).generatedContent.jsonString)) == .found(found.entities[0]), "a case with a type inside a type")
    let tree = Tree.pair(left: .leaf(1), right: .pair(left: .leaf(2), right: .leaf(3))); check(try Tree(content(tree.generatedContent.jsonString)) == tree, "a type inside itself")
    let open = try Open(content(#"{"kind":"other","class":"c"}"#)); check(open.kind == "fixed" && open.class == "c", "a constant keeps its value")
    check(try content(#"{"b":1,"a":"é\n\"","c":[true,null]}"#).jsonString.replacingOccurrences(of: " ", with: "") == #"{"b":1,"a":"é\n\"","c":[true,null]}"#, "order and escapes")
    // Unfinished
    let half = try content(#"{"title":"Al","days":3,"stops":[{"name":"Ch"#); check(!half.isComplete, "not complete"); let part = try Trip.PartiallyGenerated(half)
    check(part.title == "Al" && part.stops?.count == 1 && part.stops?.first?.name == "Ch" && part.stops?.first?.price == nil && part.mood == nil, "partly there")
    // Schemas
    let schema = String(decoding: try JSONEncoder().encode(Trip.generationSchema), as: UTF8.self)
    for word in ["A trip", "A short title", "\"maximum\":5", "\"minItems\":2", "very wild", "$defs", "Stop"] { check(schema.contains(word), "schema has \(word): \(schema)") }
    let again = try JSONDecoder().decode(GenerationSchema.self, from: Data(schema.utf8)).debugDescription; let body = again[again.range(of: "\"properties\": {\"title\"")!.upperBound...]
    let places = ["days", "stops", "mood", "note"].map { body.range(of: "\"\($0)\": {")?.lowerBound ?? body.startIndex }; check(places == places.sorted() && Set(places).count == 4, "schema read again keeps its order: \(again)")
    check(!Tagged.generationSchema.debugDescription.contains("\"id\""), "an id isn't asked for")
    _ = Tree.generationSchema.debugDescription
    let menu = DynamicGenerationSchema(name: "Menu", properties: [.init(name: "dish", schema: .init(name: "Dish", anyOf: ["Soup", "Stew"])), .init(name: "sides", schema: .init(arrayOf: .init(type: String.self), maximumElements: 1), isOptional: true)])
    let dynamic = try GenerationSchema(root: menu, dependencies: [])
    check((try? GenerationSchema(root: DynamicGenerationSchema(name: "A", properties: [.init(name: "b", schema: .init(referenceTo: "Gone"))]), dependencies: [])) == nil, "an unknown reference")
    // No model
    unsetenv("SIM_LANGUAGE_MODEL"); check(SystemLanguageModel.default.availability == .unavailable(.deviceNotEligible), "unavailable")
    let none = await thrown { _ = try await LanguageModelSession().respond(to: "Hi") }; check(none != nil, "no model, no answer")
    // Samples
    setenv("SIM_LANGUAGE_MODEL", "sample", 1); check(SystemLanguageModel.default.isAvailable, "available")
    var session = LanguageModelSession(instructions: "Be brief")
    let words = try await session.respond(to: "Hello there").content; check(!words.isEmpty, "text")
    let made = try await session.respond(to: "Plan", generating: Trip.self).content; check(made.stops.count == 2 && (1...5).contains(made.days), "fits its schema: \(made)")
    let dish = try await session.respond(to: "Cook", schema: dynamic).content; check(try dish.value(String.self, forProperty: "dish") == "Soup", "dynamic: \(dish.jsonString)")
    same(session.transcript.count, 7, "instructions and three pairs"); check(!session.isResponding, "done"); check(session.usage.totalTokenCount > 0, "usage")
    let saved = try JSONDecoder().decode(Transcript.self, from: JSONEncoder().encode(session.transcript)); check(saved == session.transcript, "transcript saved: \(zip(saved, session.transcript).filter { $0 != $1 }.map { "\($0)\n\($1)" })")
    same(LanguageModelSession(transcript: saved).transcript.count, 7, "carried on")
    let square = CIImage(color: .red).cropped(to: CGRect(x: 0, y: 0, width: 6, height: 4)), looking = LanguageModelSession()
    let labelled = Attachment(square).label("one"); _ = try? await looking.respond { "Look:"; labelled }
    let seen = looking.transcript.compactMap { entry -> [Transcript.Segment]? in if case .prompt(let it) = entry { it.segments } else { nil } }.flatMap { $0 }.compactMap { segment -> Transcript.ImageAttachment? in
      if case .attachment(let it) = segment, case .image(let image) = it.content, it.label == "one" { image } else { nil } }
    check(seen.first.map { $0.cgImage.width == 6 && $0.cgImage.height == 4 } ?? false, "a picture of Core Image in a prompt: \(looking.transcript.count)")
    let named = try ImageReference(GeneratedContent(json: #"{"attachmentLabel": "one"}"#)), other = try ImageReference(GeneratedContent(json: #"{"attachmentLabel": "two"}"#))
    check(named.resolved(in: looking.transcript)?.cgImage.width == 6 && other.resolved(in: looking.transcript) == nil, "a picture by its label")
    let picked = try await looking.respond(to: "Which one?", generating: Picked.self).content; check(!picked.why.isEmpty, "an answer with a picture's label")
    // Streams
    var counts: [Int] = [], ids = Set<GenerationID>(); let stream = session.streamResponse(to: "Plan", generating: Trip.self)
    for try await one in stream { counts.append(one.content.stops?.count ?? -1); ids.insert(one.content.id) }
    check(counts.count > 3 && counts.first! < 2 && counts.last == 2, "grows: \(counts)"); same(ids.count, 1, "one id throughout")
    let whole = try await session.streamResponse(to: "Plan", generating: Trip.self).collect().content; check(whole == made, "collected")
    // Tools
    let log = Log(); use(#"{"answers":[{"when":"rome","call":{"Weather":{"city":"Rome"}},"say":"It is sunny"},{"when":"nowhere","call":{"Weather":{"city":"Nowhere"}}},{"when":"bad","error":"guardrail"},{"when":"long","error":"context"},{"when":"no","error":"I won't"}],"otherwise":"Hello"}"#)
    session = LanguageModelSession(tools: [Weather(log: log)], instructions: "Help")
    let answer = try await session.respond(to: "How is Rome?"); same(answer.content, "It is sunny", "after the tool"); same(log.lines, ["Rome"], "called")
    same(session.transcript.map { switch $0 { case .instructions: "i"; case .prompt: "p"; case .toolCalls: "c"; case .toolOutput: "o"; case .response: "r"; default: "?" } }.joined(), "ipcor", "transcript")
    let before = session.transcript
    let failed = await thrown { _ = try await session.respond(to: "How is Nowhere?") }; check(failed is LanguageModelSession.ToolCallError, "a tool that fails"); check(session.transcript == before, "transcript goes back")
    for (word, name) in [("bad", "guardrail"), ("long", "context"), ("no", "refus")] { let e = await thrown { _ = try await session.respond(to: word) }; check(e.map { "\($0)".lowercased().contains(name) } == true, "\(word): \(String(describing: e))") }
    same(try await session.respond(to: "Hi").content, "Hello", "otherwise")
    // Two at once
    let busy = session; let two = (0..<2).map { _ in Task { try await busy.respond(to: "Hi").content } }; var fine = 0; for one in two { if case .success = await one.result { fine += 1 } }
    check(fine >= 1, "at least one answer"); check(!session.isResponding, "free again")
    // A server
    if let address = ProcessInfo.processInfo.environment["TEST_MODEL_SERVER"] {
      setenv("SIM_LANGUAGE_MODEL", address, 1); let session = LanguageModelSession(tools: [Weather(log: log)])
      same(try await session.respond(to: "How is Oslo?").content, "Sunny in Oslo", "server and tool"); same(log.lines.last, "Oslo", "called by the server")
    }
    finish("Foundation Models")
  }
}
