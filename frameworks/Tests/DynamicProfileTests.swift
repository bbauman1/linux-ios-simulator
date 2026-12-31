import Foundation
import FoundationAdditions
import FoundationModels
import Synchronization

// Profiles and instructions that are worked out before each request
final class Seen: Sendable {
  struct One: Sendable { let instructions: String, history: [String], tools: [String], options: GenerationOptions, level: ContextOptions.ReasoningLevel?, model: String }
  private let list = Mutex<[One]>([]), script = Mutex<[String]>([]), notes = Mutex<[String]>([])
  func add(_ one: One) { list.withLock { $0.append(one) } }
  var all: [One] { list.withLock { $0 } }
  var last: One { all.last! }
  func plan(_ calls: String...) { script.withLock { $0 = calls } }
  func next() -> String? { script.withLock { $0.isEmpty ? nil : $0.removeFirst() } }
  func note(_ text: String) { notes.withLock { $0.append(text) } }
  func takeNotes() -> [String] { notes.withLock { all in defer { all = [] }; return all } }
}
let seen = Seen()
struct Fake: LanguageModel {
  struct Executor: LanguageModelExecutor {
    let configuration: String
    init(configuration: String) { self.configuration = configuration; seen.note("made \(configuration)") }
    nonisolated(nonsending) func respond(to request: LanguageModelExecutorGenerationRequest, model: Fake, streamingInto channel: LanguageModelExecutorGenerationChannel) async throws {
      let text = request.transcript.compactMap { if case .instructions(let v) = $0 { v.segments.map(\.description).joined(separator: "|") } else { nil } }.joined()
      let history = request.transcript.compactMap { entry -> String? in switch entry { case .instructions: nil; case .prompt(let v): v.segments.map(\.description).joined(); case .response(let v): v.segments.map(\.description).joined(); default: "tool" } }
      seen.add(.init(instructions: text, history: history, tools: request.enabledToolDefinitions.map(\.name), options: request.generationOptions, level: request.contextOptions.reasoningLevel, model: configuration))
      if let call = seen.next() {
        if call == "fail" { throw URLError(.badServerResponse) }
        await channel.send(.toolCalls(action: .toolCall(id: UUID().uuidString, name: call, action: .appendArguments("{}", tokenCount: 1))))
      } else { await channel.send(.response(action: .appendText("answer \(seen.all.count)", tokenCount: 1))) }
    }
  }
  var name = "a"
  var capabilities: LanguageModelCapabilities { .init([.toolCalling]) }
  var executorConfiguration: String { name }
}
extension SessionPropertyValues {
  @SessionPropertyEntry var visits = 0
  @SessionPropertyEntry var topic: String?
}
@Generable struct Nothing {}
struct Switch: Tool {
  let name: String, description = "Turns something on"
  @SessionProperty(\.visits) var visits
  @SessionState var uses = 0
  func call(arguments: Nothing) async throws -> String { visits += 1; uses += 1; return "uses \(uses)" }
}
struct Greeting: DynamicInstructions {
  @SessionProperty(\.topic) var topic
  @SessionState var rounds = 0
  var body: some DynamicInstructions {
    let _ = rounds += 1
    Instructions { "Be kind." }
    if let topic { Instructions("Talk about \(topic).") }
    "Round \(rounds)"
  }
}
struct Main: LanguageModelSession.DynamicProfile {
  @SessionProperty(\.visits) var visits
  @SessionProperty(\.history) var history
  var body: some DynamicProfile {
    if visits < 2 {
      Profile {
        Greeting()
        Switch(name: "switch")
        DynamicInstructions.ForEach(["x", "y"], id: \.self) { Instructions("Item \($0)") }
      }
      .temperature(visits == 0 ? 0.2 : 0.9).reasoningLevel(.light).model(Fake(name: "a"))
      .onActivate { seen.note("first on") }.onDeactivate { seen.note("first off") }
      .onPrompt { seen.note("prompt") }.onResponse { seen.note("response") }.onToolCall { seen.note("call") }.onToolOutput { seen.note("output") }
    } else {
      Profile { DynamicInstructions.Group { "Second" } }.model(Fake(name: "b")).onActivate { seen.note("second on") }
        .onResponse { if history.count > 2 { history = [] } }
    }
  }
}
struct Short: LanguageModelSession.DynamicProfileModifier {
  let count: Int
  func body(content: Content) -> some DynamicProfile { content.historyTransform { Array($0.suffix(count)) } }
}
struct Counter: LanguageModelSession.DynamicProfile {
  @SessionState var count = 0
  struct Part: DynamicInstructions { @SessionBinding var count: Int; var body: some DynamicInstructions { let _ = count += 1; Instructions("count \(count)") } }
  var body: some DynamicProfile { Profile { Part(count: $count) }.modifier(Short(count: 1)).model(Fake()) }
}

struct Keeping: LanguageModelSession.DynamicProfile { var body: some DynamicProfile { Profile { "K" }.model(Fake()).transcriptErrorHandlingPolicy(.preserveTranscript) } }
@main struct Tests {
  static func main() async throws {
    let session = LanguageModelSession(profile: Main().temperature(0.5))
    try await session.respond(to: "hi")
    var one = seen.last
    same(one.instructions, "Be kind.\nRound 1\nItem x\nItem y", "instructions in their order"); same(one.tools, ["switch"], "tools")
    same(one.options.temperature, 0.2, "the inner temperature wins"); same(one.level, .light, "reasoning"); same(one.history, ["hi"], "history")
    same(seen.takeNotes(), ["made a", "first on", "prompt", "response"], "what happened")
    // A tool changes a property, and the next request in the same answer knows.
    session.properties.topic = "cats"; seen.plan("switch")
    try await session.respond(to: "more", options: .init(temperature: 0.1))
    one = seen.last
    same(one.instructions, "Be kind.\nTalk about cats.\nRound 3\nItem x\nItem y", "instructions are made anew, and state stays"); same(one.options.temperature, 0.1, "the request's own option wins")
    same(seen.takeNotes(), ["prompt", "call", "output", "response"], "the model's helper is made once"); same(session.properties.visits, 1, "a property")
    if case .toolOutput(let output)? = session.transcript.first(where: { if case .toolOutput = $0 { true } else { false } }) { same(output.segments.first?.description, "uses 1", "a tool's state") } else { check(false, "no output") }
    // To the other profile
    seen.plan("switch"); try await session.respond(to: "again"); one = seen.last
    same(one.model, "b", "another model"); same(one.instructions, "Second", "other instructions"); same(one.tools, [], "no tools"); same(one.options.temperature, 0.5, "the outer temperature")
    let notes = seen.takeNotes(); check(notes.contains("first off") && notes.contains("second on"), "\(notes)")
    check(session.transcript.history.isEmpty, "an action emptied the history"); same(session.transcript.count, 1, "the instructions stay")
    // A failed answer leaves nothing, or everything with that policy.
    seen.plan("fail"); do { try await session.respond(to: "no"); check(false, "should fail") } catch { check(session.transcript.history.isEmpty, "a failed prompt goes away") }
    let keeping = LanguageModelSession(profile: Keeping())
    seen.plan("fail"); do { try await keeping.respond(to: "no"); check(false, "should fail") } catch { same(keeping.transcript.history.count, 1, "a failed prompt stays") }
    // State in the profile, and a change that only the model sees
    let counting = LanguageModelSession(profile: Counter())
    try await counting.respond(to: "1"); try await counting.respond(to: "2")
    same(seen.last.instructions, "", "a shorter history can leave out the instructions"); same(seen.last.history, ["2"], "a shorter history"); same(counting.transcript.history.count, 4, "the session keeps all")
    if case .instructions(let v)? = counting.transcript.first { same(v.segments.map(\.description).joined(), "count 2", "a binding to the profile's state") } else { check(false, "instructions in the transcript") }
    // Without a profile, and with a history from before
    let plain = LanguageModelSession(model: Fake(name: "c"), dynamicInstructions: Greeting(), history: Array(counting.transcript.history))
    var text = ""; for try await part in plain.streamResponse(to: "3") { text = part.content }
    check(text.hasPrefix("answer") && seen.last.model == "c", "a stream"); same(seen.last.history.count, 5, "the old history")
    finish("DynamicProfileTests")
  }
}
