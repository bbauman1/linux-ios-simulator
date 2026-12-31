import Foundation
import FoundationAdditions
import FoundationNetworking

// Apple's own model isn't here. Without SIM_LANGUAGE_MODEL, SystemLanguageModel says so, as on a device without Apple Intelligence. With it, something else answers:
//   sample         answers made from the request: every structure gets values that fit its schema
//   a .json file   answers that a test wrote down: {"answers": [{"when": "weather", "call": {"getWeather": {"city": "Rome"}}, "say": "Sunny"}], "otherwise": "Hello"}
//   http(s)://…    a server that speaks the chat completions protocol, as Ollama and llama.cpp do. SIM_LANGUAGE_MODEL_NAME names its model, SIM_LANGUAGE_MODEL_KEY is sent as its key.

@Observable public final class SystemLanguageModel: LanguageModel, @unchecked Sendable {
  public struct UseCase: Equatable, Sendable { let name: String; public static let general = Self(name: "general"), contentTagging = Self(name: "contentTagging") }
  public struct Guardrails: Sendable { let name: String; public static let `default` = Self(name: "default"), permissiveContentTransformations = Self(name: "permissiveContentTransformations") }
  public struct Adapter: Sendable { public init(name: String) throws { throw LanguageModelSession.GenerationError.assetsUnavailable(.init(debugDescription: "There are no adapters")) }; public init(fileURL: URL) throws { throw LanguageModelSession.GenerationError.assetsUnavailable(.init(debugDescription: "Adapters can't be loaded")) } }
  public struct Variant: Equatable, Sendable { public let displayName: String; public static var core3: Self { Self(displayName: "Core 3") }; public static var coreAdvanced3: Self { Self(displayName: "Core Advanced 3") } }
  @frozen public enum Availability: Equatable, Sendable {
    public enum UnavailableReason: Equatable, Sendable { case deviceNotEligible, appleIntelligenceNotEnabled, modelNotReady }
    case available, unavailable(UnavailableReason)
  }
  public enum Error: LocalizedError { public struct AssetsUnavailable: Sendable { public var debugDescription: String; public init(debugDescription: String) { self.debugDescription = debugDescription } }; case assetsUnavailable(AssetsUnavailable); public var errorDescription: String? { switch self { case .assetsUnavailable(let v): v.debugDescription } } }
  public struct Executor: LanguageModelExecutor {
    public typealias Model = SystemLanguageModel
    public struct Configuration: Hashable, Sendable {}
    public init(configuration: Configuration) throws {}
    public nonisolated(nonsending) func respond(to request: LanguageModelExecutorGenerationRequest, model: SystemLanguageModel, streamingInto channel: LanguageModelExecutorGenerationChannel) async throws { try await Source.current.respond(request, channel) }
  }
  public static let `default` = SystemLanguageModel()
  public convenience init(useCase: UseCase = .general, guardrails: Guardrails = .default) { self.init() }
  public convenience init(adapter: Adapter, guardrails: Guardrails = .default) { self.init() }
  private init() {}
  public var availability: Availability { Source.current.exists ? .available : .unavailable(.deviceNotEligible) }
  public var isAvailable: Bool { availability == .available }
  public var variant: Variant { .core3 }
  public var capabilities: LanguageModelCapabilities { .init([.guidedGeneration, .toolCalling, .vision]) }
  public var executorConfiguration: Executor.Configuration { .init() }
  public var supportedLanguages: Set<Locale.Language> { isAvailable ? Set(["da", "de", "en", "es", "fr", "it", "ja", "ko", "nb", "nl", "pt", "sv", "tr", "vi", "zh"].map { Locale.Language(identifier: $0) }) : [] }
  public func supportsLocale(_ locale: Locale = .current) -> Bool { supportedLanguages.contains { $0.languageCode == locale.language.languageCode } }
  public var contextSize: Int { 4096 }
  // Estimates: a token has about four letters.
  public nonisolated(nonsending) func tokenCount(for prompt: Prompt) async throws -> Int { tokens(plain(prompt.segments)) }
  public nonisolated(nonsending) func tokenCount(for prompt: some PromptRepresentable) async throws -> Int { tokens(plain(prompt.promptRepresentation.segments)) }
  public nonisolated(nonsending) func tokenCount(for instructions: Instructions) async throws -> Int { tokens(plain(instructions.segments)) }
  public nonisolated(nonsending) func tokenCount(for tools: [any Tool]) async throws -> Int { tools.reduce(0) { $0 + tokens($1.name + $1.description + $1.parameters.debugDescription) } }
  public nonisolated(nonsending) func tokenCount(for schema: GenerationSchema) async throws -> Int { tokens(schema.debugDescription) }
  public nonisolated(nonsending) func tokenCount(for entries: some Collection<Transcript.Entry>) async throws -> Int { entries.reduce(0) { $0 + tokens($1.description) } }
}
func tokens(_ text: String) -> Int { (text.utf8.count + 3) / 4 }

enum Source: Sendable {
  struct Rule: Decodable, Sendable { var when: String?, call: [String: GeneratedContent]?, say: GeneratedContent?, error: String? }
  struct Script: Decodable, Sendable { var answers: [Rule]?, otherwise: GeneratedContent? }
  case none, sample, script(URL), server(URL)
  var exists: Bool { if case .none = self { false } else { true } }
  static var current: Source {
    guard let setting = ProcessInfo.processInfo.environment["SIM_LANGUAGE_MODEL"], !setting.isEmpty else { simulatorHint("SIM_LANGUAGE_MODEL", "The language model is not available. Start the app with SIM_LANGUAGE_MODEL=sample for made-up answers, or with a file or the address of a server."); return .none }; if setting == "sample" { return .sample }
    if setting.hasPrefix("http://") || setting.hasPrefix("https://"), let url = URL(string: setting) { return .server(url) }; return .script(URL(fileURLWithPath: setting))
  }
  nonisolated(nonsending) func respond(_ request: LanguageModelExecutorGenerationRequest, _ channel: LanguageModelExecutorGenerationChannel) async throws {
    let asked = request.transcript.entries.last { if case .prompt = $0 { true } else { false } }?.description ?? "", answered = if case .toolOutput? = request.transcript.last { true } else { false }
    func say(_ text: String, _ input: Int? = nil, _ output: Int? = nil) async throws {
      let entry = UUID().uuidString, input = input ?? request.transcript.entries.reduce(0) { $0 + tokens($1.description) }; var rest = text[...]
      while !rest.isEmpty { try Task.checkCancellation(); let end = rest.dropFirst().firstIndex { $0 == " " || $0 == "\n" } ?? rest.endIndex, piece = String(rest[..<end]); rest = rest[end...]; await channel.send(.response(entryID: entry, action: .appendText(piece, tokenCount: tokens(piece)))); try await Task.sleep(nanoseconds: 5_000_000) }
      await channel.send(.response(entryID: entry, action: .updateUsage(input: .init(totalTokenCount: input, cachedTokenCount: 0), output: .init(totalTokenCount: output ?? tokens(text), reasoningTokenCount: 0))))
    }
    func call(_ name: String, _ arguments: String, _ id: String = UUID().uuidString) async { await channel.send(.toolCalls(action: .toolCall(id: id, name: name, action: .appendArguments(arguments, tokenCount: tokens(arguments))))) }
    func sample() -> String { request.schema.map { Sample($0.json).make().jsonString } ?? "This is a sample answer to “\(asked.prefix(80))”." }
    switch self {
    case .none: throw LanguageModelSession.GenerationError.assetsUnavailable(.init(debugDescription: "There is no language model on this device"))
    case .sample: try await say(sample())
    case .script(let url):
      let script: Script; do { script = try JSONDecoder().decode(Script.self, from: Data(contentsOf: url)) } catch { throw SystemLanguageModel.Error.assetsUnavailable(.init(debugDescription: "SIM_LANGUAGE_MODEL: \(url.path) can't be read: \(error)")) }
      let rule = script.answers?.first { $0.when.map { asked.localizedCaseInsensitiveContains($0) } ?? true }
      if let error = rule?.error {
        switch error {
        case "guardrail": throw LanguageModelError.guardrailViolation(.init(debugDescription: "The answer may contain sensitive content"))
        case "context": throw LanguageModelError.contextSizeExceeded(.init(contextSize: 4096, tokenCount: 4097, debugDescription: "The transcript is longer than the model can read"))
        case "rate": throw LanguageModelError.rateLimited(.init(debugDescription: "There were too many requests"))
        default: throw LanguageModelError.refusal(.init(explanation: error, debugDescription: "The model refused to answer"))
        }
      }
      if let calls = rule?.call, !answered { for (name, arguments) in calls.sorted(by: { $0.key < $1.key }) { await call(name, arguments.jsonString) }; return }
      try await say((rule?.say ?? script.otherwise)?.plain ?? sample())
    case .server(let url): try await Server(url: url).respond(request, say: { try await say($0, $1, $2) }, call: call)
    }
  }
}

/// Values that fit a schema
private struct Sample {
  let root: GeneratedContent
  init(_ schema: GeneratedContent) { root = schema }
  private func part(_ from: GeneratedContent, _ name: String) -> GeneratedContent? { if case .structure(let all, _) = from.kind { all[name] } else { nil } }
  private func number(_ from: GeneratedContent, _ name: String) -> Double? { if case .number(let v)? = part(from, name)?.kind { v } else { nil } }
  func make() -> GeneratedContent { make(root, "Text", 0) }
  private func make(_ schema: GeneratedContent, _ name: String, _ depth: Int) -> GeneratedContent {
    if case .string(let to)? = part(schema, "$ref")?.kind { return make(to == "#" ? root : part(root, "$defs").flatMap { part($0, String(to.split(separator: "/").last ?? "")) } ?? .init(kind: .null), name, depth + 1) }
    if case .array(let all)? = part(schema, "enum")?.kind, let first = all.first { return first }
    if case .array(let all)? = part(schema, "anyOf")?.kind, let first = all.first { return make(first, name, depth) }
    guard case .string(let type)? = part(schema, "type")?.kind else { return .init(kind: .string(name)) }
    switch type {
    case "object":
      guard let properties = part(schema, "properties"), case .structure(let all, let order) = properties.kind else { return .init(kind: .structure(properties: [:], orderedKeys: [])) }
      let kept = depth < 6 ? order : order.filter { key in if case .array(let must)? = part(schema, "required")?.kind { must.contains(key.generatedContent) } else { false } }
      return .init(kind: .structure(properties: Dictionary(uniqueKeysWithValues: kept.map { ($0, make(all[$0]!, $0, depth)) }), orderedKeys: kept))
    case "array":
      let count = Int(max(number(schema, "minItems") ?? 0, min(2, number(schema, "maxItems") ?? 2))); return .init(kind: .array(depth > 5 ? [] : (0..<count).map { make(part(schema, "items") ?? schema, "\(name) \($0 + 1)", depth) }))
    case "integer", "number": let low = number(schema, "minimum") ?? 1; return .init(kind: .number(min(max(1, low), number(schema, "maximum") ?? .infinity)))
    case "boolean": return true.generatedContent
    case "null": return .init(kind: .null)
    default:
      // someValueHere becomes "Some value here"
      let words = name.reduce(into: "") { $0 += $1.isUppercase && $0.last?.isLowercase == true ? " " + $1.lowercased() : String($1) }; return .init(kind: .string(words.prefix(1).uppercased() + words.dropFirst()))
    }
  }
}

private struct Server {
  let url: URL
  private func role(_ entry: Transcript.Entry) -> GeneratedContent? {
    switch entry {
    case .instructions(let v): v.segments.isEmpty ? nil : GeneratedContent(properties: ["role": "system", "content": plain(v.segments)])
    case .prompt(let v): GeneratedContent(properties: ["role": "user", "content": v.segments.contains { if case .attachment = $0 { true } else { false } } ? v.segments.map(content).generatedContent : plain(v.segments).generatedContent])
    case .response(let v): GeneratedContent(properties: ["role": "assistant", "content": plain(v.segments)])
    case .toolCalls(let v): GeneratedContent(properties: ["role": "assistant", "content": "", "tool_calls": v.map { GeneratedContent(properties: ["id": $0.id, "type": "function", "function": GeneratedContent(properties: ["name": $0.toolName, "arguments": $0.arguments.jsonString])]) }])
    case .toolOutput(let v): GeneratedContent(properties: ["role": "tool", "tool_call_id": v.id, "content": plain(v.segments)])
    case .reasoning, .data: nil
    }
  }
  private func content(_ segment: Transcript.Segment) -> GeneratedContent {
    if case .attachment(let v) = segment, case .image(let image) = v.content, let png = image.png { return GeneratedContent(properties: ["type": "image_url", "image_url": GeneratedContent(properties: ["url": "data:image/png;base64," + png.base64EncodedString()])]) }
    return GeneratedContent(properties: ["type": "text", "text": segment.description])
  }
  nonisolated(nonsending) func respond(_ request: LanguageModelExecutorGenerationRequest, say: (String, Int?, Int?) async throws -> Void, call: (String, String, String) async -> Void) async throws {
    let env = ProcessInfo.processInfo.environment, options = request.generationOptions; var body: [(String, any ConvertibleToGeneratedContent)] = [("model", env["SIM_LANGUAGE_MODEL_NAME"] ?? "default"), ("messages", request.transcript.compactMap(role)), ("stream", false)]
    if let v = options.samplingMode == .greedy ? 0 : options.temperature { body.append(("temperature", v)) }; if let v = options.maximumResponseTokens { body.append(("max_tokens", v)) }
    if case .randomProbabilityThreshold(let v, let seed)? = options.samplingMode?.kind { body.append(("top_p", v)); if let seed { body.append(("seed", Int(truncatingIfNeeded: seed & 0x7FFF_FFFF))) } }
    if !request.enabledToolDefinitions.isEmpty {
      body.append(("tools", request.enabledToolDefinitions.map { GeneratedContent(properties: ["type": "function", "function": GeneratedContent(properties: ["name": $0.name, "description": $0.description, "parameters": $0.parameters.json])]) }))
      if options.toolCallingMode == .required { if case .toolOutput? = request.transcript.last {} else { body.append(("tool_choice", "required")) } }
    }
    if let schema = request.schema { body.append(("response_format", GeneratedContent(properties: ["type": "json_schema", "json_schema": GeneratedContent(properties: ["name": schema.name.filter { $0.isLetter || $0.isNumber || $0 == "_" }, "schema": schema.json])]))) }
    var send = URLRequest(url: url.path.hasSuffix("/chat/completions") ? url : url.appendingPathComponent("chat/completions")); send.httpMethod = "POST"; send.timeoutInterval = 300; send.setValue("application/json", forHTTPHeaderField: "Content-Type"); if let key = env["SIM_LANGUAGE_MODEL_KEY"] { send.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization") }
    send.httpBody = Data(GeneratedContent(properties: body) { $1 }.jsonString.utf8)
    let (data, answer) = try await URLSession.shared.data(for: send), text = String(decoding: data, as: UTF8.self), code = (answer as? HTTPURLResponse)?.statusCode ?? 0
    if code == 429 { throw LanguageModelError.rateLimited(.init(debugDescription: "The model's server says that there were too many requests")) }
    guard code == 200 else { throw SystemLanguageModel.Error.assetsUnavailable(.init(debugDescription: "The model's server answered \(code): \(text.prefix(300))")) }
    let all = try GeneratedContent(json: text), usage = try all.value(GeneratedContent?.self, forProperty: "usage"); guard let message = try all.value([GeneratedContent].self, forProperty: "choices").first?.value(GeneratedContent.self, forProperty: "message") else { throw all.wrong("an answer") }
    let calls = try message.value([GeneratedContent]?.self, forProperty: "tool_calls") ?? []
    for one in calls {
      let f = try one.value(GeneratedContent.self, forProperty: "function"), arguments = try f.value(GeneratedContent.self, forProperty: "arguments"); await call(try f.value(forProperty: "name"), arguments.plain, try one.value(String?.self, forProperty: "id") ?? UUID().uuidString)
    }
    if calls.isEmpty {
      var said = try message.value(String?.self, forProperty: "content") ?? ""
      if request.schema != nil, let start = said.firstIndex(where: { "{[\"".contains($0) }), said.contains("```") { said = String(said[start...]); if let end = said.range(of: "```", options: .backwards) { said = String(said[..<end.lowerBound]) } }
      try await say(said, try usage?.value(Int?.self, forProperty: "prompt_tokens") ?? nil, try usage?.value(Int?.self, forProperty: "completion_tokens") ?? nil)
    }
  }
}
