@_exported import Foundation
@_exported import Observation

/// Something in the app that a model can call
public protocol Tool<Arguments, Output>: Sendable {
  associatedtype Output: PromptRepresentable
  associatedtype Arguments: ConvertibleFromGeneratedContent
  var name: String { get }
  var description: String { get }
  var parameters: GenerationSchema { get }
  var includesSchemaInInstructions: Bool { get }
  nonisolated(nonsending) func call(arguments: Arguments) async throws -> Output
}
extension Tool {
  public var name: String { String(describing: Self.self) }
  public var includesSchemaInInstructions: Bool { true }
  fileprivate func run(_ arguments: GeneratedContent) async throws -> Prompt { try await call(arguments: Arguments(arguments)).promptRepresentation }
}
extension Tool where Arguments: Generable { public var parameters: GenerationSchema { Arguments.generationSchema } }

public struct TranscriptErrorHandlingPolicy: Equatable, Sendable { let name: String; public static let preserveTranscript = Self(name: "preserve"), revertTranscript = Self(name: "revert") }

@Observable public final class LanguageModelSession: @unchecked Sendable {
  public enum Error: LocalizedError {
    case concurrentRequests, transcriptMutationWhileResponding
    public var errorDescription: String? { self == .concurrentRequests ? "The session is still answering another request" : "The transcript was changed while the session was answering" }
  }
  public enum GenerationError: LocalizedError {
    public struct Context: Sendable { public let debugDescription: String; public init(debugDescription: String) { self.debugDescription = debugDescription } }
    public struct Refusal: Sendable {
      let entries: [Transcript.Entry]; public init(transcriptEntries: [Transcript.Entry]) { entries = transcriptEntries }
      private var text: String { entries.last?.description ?? "The model refused to answer" }
      public var explanation: Response<String> { get async throws { .said(text) } }
      public var explanationStream: ResponseStream<String> { .said(text) }
    }
    case exceededContextWindowSize(Context), assetsUnavailable(Context), guardrailViolation(Context), unsupportedGuide(Context), unsupportedLanguageOrLocale(Context), decodingFailure(Context), rateLimited(Context)
    case concurrentRequests(Context), refusal(Refusal, Context)
    private var context: Context {
      switch self {
      case .exceededContextWindowSize(let context), .assetsUnavailable(let context), .guardrailViolation(let context), .unsupportedGuide(let context), .unsupportedLanguageOrLocale(let context), .decodingFailure(let context),
        .rateLimited(let context), .concurrentRequests(let context), .refusal(_, let context): context
      }
    }
    public var errorDescription: String? { context.debugDescription }
    public var failureReason: String? { context.debugDescription }
    public var recoverySuggestion: String? { nil }
  }
  public struct ToolCallError: LocalizedError {
    public var tool: any Tool, underlyingError: any Swift.Error
    public init(tool: any Tool, underlyingError: any Swift.Error) { self.tool = tool; self.underlyingError = underlyingError }
    public var errorDescription: String? { underlyingError.localizedDescription }
  }
  public struct Usage: Sendable {
    public struct Input: Sendable { public var totalTokenCount, cachedTokenCount: Int; public init(totalTokenCount: Int, cachedTokenCount: Int) { self.totalTokenCount = totalTokenCount; self.cachedTokenCount = cachedTokenCount } }
    public struct Output: Sendable { public var totalTokenCount, reasoningTokenCount: Int; public init(totalTokenCount: Int, reasoningTokenCount: Int) { self.totalTokenCount = totalTokenCount; self.reasoningTokenCount = reasoningTokenCount } }
    public var input: Input, output: Output, metadata: [String: GeneratedContent]
    public init(input: Input, output: Output, metadata: [String: any ConvertibleToGeneratedContent] = [:]) { self.input = input; self.output = output; self.metadata = metadata.mapValues { $0.generatedContent } }
    public var totalTokenCount: Int { input.totalTokenCount + output.totalTokenCount }
    static let zero = Self(input: .init(totalTokenCount: 0, cachedTokenCount: 0), output: .init(totalTokenCount: 0, reasoningTokenCount: 0))
    mutating func add(_ v: LanguageModelExecutorGenerationChannel.Usage) {
      input.totalTokenCount += v.input.totalTokenCount; input.cachedTokenCount += v.input.cachedTokenCount; output.totalTokenCount += v.output.totalTokenCount; output.reasoningTokenCount += v.output.reasoningTokenCount; metadata.merge(v.metadata) { $1 }
    }
    mutating func add(_ v: Usage) { input.totalTokenCount += v.input.totalTokenCount; input.cachedTokenCount += v.input.cachedTokenCount; output.totalTokenCount += v.output.totalTokenCount; output.reasoningTokenCount += v.output.reasoningTokenCount; metadata.merge(v.metadata) { $1 } }
  }
  public struct Response<Content: Generable>: @unchecked Sendable { public let content: Content, rawContent: GeneratedContent, usage: Usage, transcriptEntries: ArraySlice<Transcript.Entry> }

  /// What the model has written so far
  struct State: Sendable { var raw: GeneratedContent, entries: ArraySlice<Transcript.Entry>, usage: Usage }
  /// One request
  struct Ask: Sendable {
    let prompt: Prompt, schema: GenerationSchema?, options: GenerationOptions, context: ContextOptions, metadata: [String: GeneratedContent]
    init(_ prompt: Prompt, _ schema: GenerationSchema?, _ options: GenerationOptions, _ context: ContextOptions, _ metadata: [String: any ConvertibleToGeneratedContent]) { self.prompt = prompt; self.schema = schema; self.options = options; self.context = context; self.metadata = metadata.mapValues { $0.generatedContent } }
    private init(_ old: Ask, _ options: GenerationOptions, _ context: ContextOptions) { prompt = old.prompt; schema = old.schema; metadata = old.metadata; self.options = options; self.context = context }
    /// What the request leaves open comes from the profile.
    func with(_ profile: _Resolved) -> Ask {
      var options = options, context = context
      options.temperature = options.temperature ?? profile.options.temperature; options.samplingMode = options.samplingMode ?? profile.options.samplingMode
      options.maximumResponseTokens = options.maximumResponseTokens ?? profile.options.maximumResponseTokens; options.toolCallingMode = options.toolCallingMode ?? profile.options.toolCallingMode
      context.reasoningLevel = context.reasoningLevel ?? profile.reasoningLevel
      return Ask(self, options, context)
    }
  }
  private struct Engine: Sendable { let capabilities: @Sendable () -> LanguageModelCapabilities, respond: @Sendable (LanguageModelExecutorGenerationRequest, LanguageModelExecutorGenerationChannel) async throws -> Void, prewarm: @Sendable (Transcript) -> Void }
  private static func engine<M: LanguageModel>(_ model: M) -> Engine { engine(model, Result { try M.Executor(configuration: model.executorConfiguration) }) }
  private static func engine<M: LanguageModel>(_ model: M, _ made: Result<M.Executor, any Swift.Error>) -> Engine {
    return Engine(capabilities: { model.capabilities }, respond: { try await made.get().respond(to: $0, model: model, streamingInto: $1) }, prewarm: { transcript in (try? made.get())?.prewarm(model: model, transcript: transcript) })
  }

  @ObservationIgnored private let lock = NSRecursiveLock()
  /// What the model is asked with, worked out before each request
  @ObservationIgnored private let source: Source
  @ObservationIgnored private let states = _StateStore()
  @ObservationIgnored private var executors: [AnyHashable: any Sendable] = [:]
  @ObservationIgnored private var active: [String: _Resolved.Action?] = [:]
  @ObservationIgnored public let properties = SessionPropertyValues()
  @ObservationIgnored private var changed = false
  private var entries: Transcript
  /// Changing it while the session answers makes that answer fail.
  public var transcript: Transcript { get { lock.withLock { entries } } set { lock.withLock { if isResponding { changed = true }; entries = newValue } } }
  public private(set) var isResponding = false
  public private(set) var usage = Usage.zero
  /// What happens to the transcript when an answer fails. Without a policy it goes back to what it was, so that the next prompt doesn't follow one without an answer.
  @ObservationIgnored public var transcriptErrorHandlingPolicy: TranscriptErrorHandlingPolicy?

  private struct Key: Hashable { let model: ObjectIdentifier, settings: AnyHashable }
  private enum Source: @unchecked Sendable { case fixed(Engine, [any Tool]), dynamic((inout _Resolved) -> Void) }
  private init(_ engine: Engine, _ tools: [any Tool], _ transcript: Transcript) { source = .fixed(engine, tools); entries = transcript; properties.session = self }
  private init(_ resolve: @escaping (inout _Resolved) -> Void, _ history: some Collection<Transcript.Entry>) { source = .dynamic(resolve); entries = Transcript(entries: history); properties.session = self }
  public convenience init(profile: sending some DynamicProfile, history: some Collection<Transcript.Entry> = []) { self.init({ profile._resolve(&$0) }, history) }
  public convenience init(model: some LanguageModel = SystemLanguageModel.default, dynamicInstructions: sending some DynamicInstructions, history: some Collection<Transcript.Entry> = []) { self.init({ dynamicInstructions._gather(&$0); $0.model = model }, history) }

  /// Works out the profile and puts its instructions in front of the transcript.
  private func resolve() -> (engine: Engine, tools: [any Tool], profile: _Resolved) {
    switch source {
    case .fixed(let engine, let tools): return (engine, tools, _Resolved())
    case .dynamic(let resolve):
      var all = _Resolved(); all.store = states
      SessionPropertyValues.$current.withValue(properties) { resolve(&all) }
      let new = all.instructions
      lock.withLock {
        let old: Transcript.Instructions? = if case .instructions(let v)? = entries.entries.first { v } else { nil }
        if old != new { if old != nil { entries.entries.removeFirst() }; if let new { entries.entries.insert(.instructions(new), at: 0) } }
      }
      let model: any LanguageModel = all.model ?? SystemLanguageModel.default; return (engine(model), all.tools, all)
    }
  }
  /// A profile names its model each time. The one that does its work stays the same as long as its settings do.
  private func engine<M: LanguageModel>(_ model: M) -> Engine {
    let key = AnyHashable(Key(model: ObjectIdentifier(M.self), settings: AnyHashable(model.executorConfiguration)))
    let made = lock.withLock { () -> Result<M.Executor, any Swift.Error> in
      if let old = executors[key] as? M.Executor { return .success(old) }
      return Result { try M.Executor(configuration: model.executorConfiguration) }.map { executors[key] = $0; return $0 }
    }
    return Self.engine(model, made)
  }
  /// For an action that changes the history, also while the session answers
  func rewrite(_ history: Transcript.HistoryView) { lock.withLock { entries.history = history } }
  nonisolated(nonsending) private func tell(_ moment: _Resolved.Moment, _ profile: _Resolved) async throws { for (when, action) in profile.hooks where when == moment { try await action() } }
  nonisolated(nonsending) private func activate(_ profile: _Resolved) async {
    let old = lock.withLock { () -> [String: _Resolved.Action?] in defer { active = Dictionary(profile.active.map { ($0.id, $0.ends) }) { $1 } }; return active }
    let now = Set(profile.active.map(\.id))
    for (id, ends) in old where !now.contains(id) { await ends?() }
    for (id, starts, _) in profile.active where old[id] == nil { await starts?() }
  }
  private static func start(_ instructions: Instructions?, _ tools: [any Tool]) -> Transcript {
    instructions == nil && tools.isEmpty ? Transcript() : Transcript(entries: [.instructions(.init(segments: instructions?.segments ?? [], toolDefinitions: tools.filter(\.includesSchemaInInstructions).map { Transcript.ToolDefinition(tool: $0) }))])
  }
  public convenience init(model: SystemLanguageModel = .default, tools: [any Tool] = [], @InstructionsBuilder instructions: () throws -> Instructions) rethrows { self.init(Self.engine(model), tools, Self.start(try instructions(), tools)) }
  public convenience init(model: SystemLanguageModel = .default, tools: [any Tool] = [], instructions: String) { self.init(Self.engine(model), tools, Self.start(Instructions(instructions), tools)) }
  public convenience init(model: SystemLanguageModel = .default, tools: [any Tool] = [], instructions: Instructions? = nil) { self.init(Self.engine(model), tools, Self.start(instructions, tools)) }
  public convenience init(model: SystemLanguageModel = .default, tools: [any Tool] = [], transcript: Transcript) { self.init(Self.engine(model), tools, transcript) }
  public convenience init(model: some LanguageModel, tools: [any Tool] = [], @InstructionsBuilder instructions: () throws -> Instructions) rethrows { self.init(Self.engine(model), tools, Self.start(try instructions(), tools)) }
  public convenience init(model: some LanguageModel, tools: [any Tool] = [], instructions: String) { self.init(Self.engine(model), tools, Self.start(Instructions(instructions), tools)) }
  public convenience init(model: some LanguageModel, tools: [any Tool] = [], instructions: Instructions? = nil) { self.init(Self.engine(model), tools, Self.start(instructions, tools)) }
  public convenience init(model: some LanguageModel, tools: [any Tool] = [], transcript: Transcript) { self.init(Self.engine(model), tools, transcript) }
  public func prewarm(promptPrefix: Prompt? = nil) { let engine = resolve().engine; var all = transcript; if let promptPrefix { all.entries.append(.prompt(.init(segments: promptPrefix.segments))) }; engine.prewarm(all) }

  nonisolated(nonsending) private func answer<Content: Generable>(_ ask: Ask) async throws -> Response<Content> { try Self.response(await perform(ask) { _ in }) }
  static func response<Content: Generable>(_ state: State) throws -> Response<Content> { .init(content: try Content(state.raw), rawContent: state.raw, usage: state.usage, transcriptEntries: state.entries) }

  /// Asks the model, runs the tools that it calls, and asks again until it answers.
  nonisolated(nonsending) func perform(_ ask: Ask, _ show: @escaping @Sendable (State) -> Void) async throws -> State {
    try await SessionPropertyValues.$current.withValue(properties) { try await answer(ask, show) }
  }
  nonisolated(nonsending) private func answer(_ first: Ask, _ show: @escaping @Sendable (State) -> Void) async throws -> State {
    var policy = transcriptErrorHandlingPolicy
    let before = try lock.withLock { () -> Transcript in if isResponding { throw Error.concurrentRequests }; isResponding = true; changed = false; return entries }
    do {
      var (engine, tools, profile) = resolve(), ask = first.with(profile)
      policy = profile.policy ?? policy
      await activate(profile)
      if ask.options.toolCallingMode == .disallowed { tools = [] }
      let able = engine.capabilities()
      func need(_ capability: LanguageModelCapabilities.Capability, _ wanted: Bool) throws { if wanted, !able.contains(capability) { throw LanguageModelError.unsupportedCapability(.init(capability: capability, debugDescription: "The model doesn't support \(capability.name)")) } }
      try need(.toolCalling, !tools.isEmpty); try need(.guidedGeneration, ask.schema != nil); try need(.vision, ask.prompt.segments.contains { if case .attachment(let v) = $0, case .image = v.content { true } else { false } })
      append([.prompt(.init(metadata: ask.metadata, segments: ask.prompt.segments, options: ask.options, responseFormat: ask.schema.map { .init(schema: $0) }, contextOptions: ask.context))])
      try await tell(.prompt, profile)
      let start = lock.withLock { entries.count }; var state = State(raw: .init(.string(""), isComplete: false), entries: [], usage: .zero)
      while true {
        var seen = transcript
        if !profile.transforms.isEmpty { seen = Transcript(entries: profile.transforms.reduce(Array(seen)) { $1($0) }) }  // the instructions too, as Apple's own package expects
        let request = LanguageModelExecutorGenerationRequest(transcript: seen, enabledTools: tools.map { Transcript.ToolDefinition(tool: $0) }, schema: ask.schema, generationOptions: ask.options, contextOptions: ask.context, metadata: ask.metadata)
        let round = try await listen(engine, request, state, start, show)
        try lock.withLock { if changed { throw Error.transcriptMutationWhileResponding } }; try Task.checkCancellation()
        append(round.entries(ask.schema, done: true)); state.usage = round.usage(after: state.usage); state.entries = answers(from: start)
        if round.drafts.contains(where: { $0.kind == .reasoning }) { try await tell(.reasoning, profile) }
        if round.drafts.contains(where: { $0.kind == .data }) { try await tell(.dataEntry, profile) }
        let calls = round.drafts.flatMap { $0.kind == .calls ? $0.calls : [] }
        if calls.isEmpty {
          state.raw = try round.content(ask.schema, done: true); try await tell(.response, profile); let used = state.usage; lock.withLock { usage.add(used); isResponding = false }; return state
        }
        for _ in calls { try await tell(.toolCall, profile) }
        append(try await run(calls, tools)); for _ in calls { try await tell(.toolOutput, profile) }
        if case .dynamic = source { (engine, tools, profile) = resolve(); ask = first.with(profile); if ask.options.toolCallingMode == .disallowed { tools = [] }; await activate(profile) }
        try lock.withLock { if changed { throw Error.transcriptMutationWhileResponding } }; state.entries = answers(from: start); show(state)
      }
    } catch {
      lock.withLock { if policy != .preserveTranscript, !changed { entries = before }; isResponding = false }; throw error
    }
  }
  /// An action may have shortened the history.
  private func answers(from start: Int) -> ArraySlice<Transcript.Entry> { let all = transcript.entries; return all[min(start, all.count)...] }
  private func append(_ new: [Transcript.Entry]) { lock.withLock { entries.entries += new } }

  nonisolated(nonsending) private func listen(_ engine: Engine, _ request: LanguageModelExecutorGenerationRequest, _ state: State, _ start: Int, _ show: @Sendable (State) -> Void) async throws -> Round {
    let channel = LanguageModelExecutorGenerationChannel(), work = Task { defer { channel.finish() }; try await engine.respond(request, channel) }
    return try await withTaskCancellationHandler {
      var round = Round()
      for await event in channel {
        round.take(event); guard event.kind != .calls, let raw = try? round.content(request.schema, done: false) else { continue }
        show(State(raw: raw, entries: { let all = transcript.entries + round.entries(request.schema, done: false); return all[min(start, all.count)...] }(), usage: round.usage(after: state.usage)))
      }
      try await work.value; return round
    } onCancel: { work.cancel() }
  }
  /// All tools that the model called run at the same time.
  nonisolated(nonsending) private func run(_ calls: [Round.Call], _ tools: [any Tool]) async throws -> [Transcript.Entry] {
    try await withThrowingTaskGroup(of: (Int, Transcript.Entry).self) { group in
      for (i, call) in calls.enumerated() {
        guard let tool = tools.first(where: { $0.name == call.name }) else { throw GenerationError.decodingFailure(.init(debugDescription: "The model called \(call.name), and there is no such tool")) }
        group.addTask {
          do { return (i, .toolOutput(.init(id: call.id, toolName: call.name, segments: try await tool.run(GeneratedContent(json: call.arguments.isEmpty ? "{}" : call.arguments)).segments))) } catch { throw ToolCallError(tool: tool, underlyingError: error) }
        }
      }
      var out: [(Int, Transcript.Entry)] = []; for try await one in group { out.append(one) }; return out.sorted { $0.0 < $1.0 }.map(\.1)
    }
  }

  /// What came through a channel
  struct Round {
    struct Call { let id, name: String; var arguments = "", metadata: [String: GeneratedContent] = [:] }
    struct Draft { let kind: LanguageModelExecutorGenerationChannel.Event.Kind, id: String; var segments: [Transcript.Segment] = [], calls: [Call] = [], metadata: [String: GeneratedContent] = [:], usage: LanguageModelExecutorGenerationChannel.Usage?, signature: Data?, data: LanguageModelExecutorGenerationChannel.DataEntry.Update? }
    var drafts: [Draft] = []
    mutating func take(_ event: LanguageModelExecutorGenerationChannel.Event) {
      let i: Int
      if let id = event.entry, let old = drafts.firstIndex(where: { $0.id == id && $0.kind == event.kind }) { i = old } else if event.entry == nil, let old = drafts.lastIndex(where: { $0.kind == event.kind }) { i = old } else { drafts.append(Draft(kind: event.kind, id: event.entry ?? UUID().uuidString)); i = drafts.count - 1 }
      func text(_ id: String?) -> Int? { drafts[i].segments.lastIndex { if case .text(let v) = $0 { id == nil || v.id == id } else { false } } }
      switch event.change {
      case .append(let new):
        if let at = text(new.segmentID), case .text(var old) = drafts[i].segments[at] { old.content += new.content; drafts[i].segments[at] = .text(old) } else { drafts[i].segments.append(.text(.init(id: new.segmentID ?? UUID().uuidString, content: new.content))) }
      case .replace(let new):
        if let at = text(new.segmentID), case .text(var old) = drafts[i].segments[at] { old.content = new.content; drafts[i].segments[at] = .text(old) } else { drafts[i].segments.append(.text(.init(id: new.segmentID ?? UUID().uuidString, content: new.content))) }
      case .add(let segment): drafts[i].segments.append(.attachment(segment))
      case .remove(let id): drafts[i].segments.removeAll { $0.id == id }; drafts[i].calls.removeAll { $0.id == id }
      case .metadata(let new): drafts[i].metadata.merge(new.values) { $1 }
      case .usage(let new): drafts[i].usage = new
      case .sign(let new): drafts[i].signature = new.signature
      case .data(let new): drafts[i].data = new
      case .call(let new):
        let at = drafts[i].calls.firstIndex { $0.id == new.id } ?? { drafts[i].calls.append(Call(id: new.id, name: new.name)); return drafts[i].calls.count - 1 }()
        switch new.action.part { case .arguments(let v): drafts[i].calls[at].arguments += v.content; case .metadata(let v): drafts[i].calls[at].metadata.merge(v.values) { $1 } }
      }
    }
    func usage(after old: Usage) -> Usage { drafts.reduce(into: old) { all, draft in if let new = draft.usage { all.add(new) } } }
    private var said: String { drafts.filter { $0.kind == .response }.flatMap(\.segments).compactMap { if case .text(let v) = $0 { v.content } else { nil } }.joined() }
    func content(_ schema: GenerationSchema?, done: Bool) throws -> GeneratedContent {
      guard schema != nil else { return .init(.string(said), isComplete: done) }
      do { let raw = try GeneratedContent(json: said); if done, !raw.isComplete { throw raw.wrong("complete") }; return raw } catch let error as GeneratedContent.ParsingError { throw GenerationError.decodingFailure(.init(debugDescription: error.debugDescription)) }
    }
    func entries(_ schema: GenerationSchema?, done: Bool) -> [Transcript.Entry] {
      drafts.compactMap { draft in
        switch draft.kind {
        case .response:
          let segments = if let schema, let raw = try? content(schema, done: done) { [Transcript.Segment.structure(.init(id: draft.segments.first?.id ?? draft.id, source: schema.name, content: raw))] + draft.segments.filter { if case .attachment = $0 { true } else { false } } } else { draft.segments }
          return segments.isEmpty ? nil : .response(.init(id: draft.id, metadata: draft.metadata, segments: segments))
        case .calls: return draft.calls.isEmpty || !done ? nil : .toolCalls(.init(id: draft.id, draft.calls.map { .init(id: $0.id, metadata: $0.metadata, toolName: $0.name, arguments: (try? GeneratedContent(json: $0.arguments)) ?? .init(kind: .structure(properties: [:], orderedKeys: []))) }))
        case .reasoning: return .reasoning(.init(id: draft.id, metadata: draft.metadata, segments: draft.segments, signature: draft.signature))
        case .data: return draft.data.map { .data(.init(id: draft.id, contentType: $0.contentType, content: $0.content, metadata: $0.metadata)) }
        }
      }
    }
  }

  @discardableResult public nonisolated(nonsending) func respond(to prompt: Prompt, options: GenerationOptions = .init()) async throws -> Response<String> { try await answer(Ask(prompt, nil, options, .init(), [:])) }
  @discardableResult public nonisolated(nonsending) func respond(to prompt: String, options: GenerationOptions = .init()) async throws -> Response<String> { try await answer(Ask(Prompt(prompt), nil, options, .init(), [:])) }
  @discardableResult public nonisolated(nonsending) func respond(options: GenerationOptions = .init(), @PromptBuilder prompt: () throws -> Prompt) async throws -> Response<String> { try await answer(Ask(try prompt(), nil, options, .init(), [:])) }
  @discardableResult @_disfavoredOverload public nonisolated(nonsending) func respond(to prompt: Prompt, options: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:]) async throws -> Response<String> { try await answer(Ask(prompt, nil, options, contextOptions, metadata)) }
  @discardableResult @_disfavoredOverload public nonisolated(nonsending) func respond(to prompt: String, options: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:]) async throws -> Response<String> { try await answer(Ask(Prompt(prompt), nil, options, contextOptions, metadata)) }
  @discardableResult @_disfavoredOverload public nonisolated(nonsending) func respond(options: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:], @PromptBuilder prompt: () throws -> Prompt) async throws -> Response<String> { try await answer(Ask(try prompt(), nil, options, contextOptions, metadata)) }
  @discardableResult public nonisolated(nonsending) func respond<Content: Generable>(to prompt: Prompt, generating type: Content.Type = Content.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) async throws -> Response<Content> { try await answer(Ask(prompt, type.generationSchema, options, .init(includeSchemaInPrompt: includeSchemaInPrompt), [:])) }
  @discardableResult public nonisolated(nonsending) func respond<Content: Generable>(to prompt: String, generating type: Content.Type = Content.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) async throws -> Response<Content> { try await answer(Ask(Prompt(prompt), type.generationSchema, options, .init(includeSchemaInPrompt: includeSchemaInPrompt), [:])) }
  @discardableResult public nonisolated(nonsending) func respond<Content: Generable>(generating type: Content.Type = Content.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init(), @PromptBuilder prompt: () throws -> Prompt) async throws -> Response<Content> { try await answer(Ask(try prompt(), type.generationSchema, options, .init(includeSchemaInPrompt: includeSchemaInPrompt), [:])) }
  @discardableResult @_disfavoredOverload public nonisolated(nonsending) func respond<Content: Generable>(to prompt: Prompt, generating type: Content.Type = Content.self, options: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:]) async throws -> Response<Content> { try await answer(Ask(prompt, type.generationSchema, options, contextOptions, metadata)) }
  @discardableResult @_disfavoredOverload public nonisolated(nonsending) func respond<Content: Generable>(to prompt: String, generating type: Content.Type = Content.self, options: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:]) async throws -> Response<Content> { try await answer(Ask(Prompt(prompt), type.generationSchema, options, contextOptions, metadata)) }
  @discardableResult @_disfavoredOverload public nonisolated(nonsending) func respond<Content: Generable>(generating type: Content.Type = Content.self, options: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:], @PromptBuilder prompt: () throws -> Prompt) async throws -> Response<Content> { try await answer(Ask(try prompt(), type.generationSchema, options, contextOptions, metadata)) }
  @discardableResult public nonisolated(nonsending) func respond(to prompt: Prompt, schema: GenerationSchema, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) async throws -> Response<GeneratedContent> { try await answer(Ask(prompt, schema, options, .init(includeSchemaInPrompt: includeSchemaInPrompt), [:])) }
  @discardableResult public nonisolated(nonsending) func respond(to prompt: String, schema: GenerationSchema, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) async throws -> Response<GeneratedContent> { try await answer(Ask(Prompt(prompt), schema, options, .init(includeSchemaInPrompt: includeSchemaInPrompt), [:])) }
  @discardableResult public nonisolated(nonsending) func respond(schema: GenerationSchema, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init(), @PromptBuilder prompt: () throws -> Prompt) async throws -> Response<GeneratedContent> { try await answer(Ask(try prompt(), schema, options, .init(includeSchemaInPrompt: includeSchemaInPrompt), [:])) }
  @discardableResult @_disfavoredOverload public nonisolated(nonsending) func respond(to prompt: Prompt, schema: GenerationSchema, options: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:]) async throws -> Response<GeneratedContent> { try await answer(Ask(prompt, schema, options, contextOptions, metadata)) }
  @discardableResult @_disfavoredOverload public nonisolated(nonsending) func respond(to prompt: String, schema: GenerationSchema, options: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:]) async throws -> Response<GeneratedContent> { try await answer(Ask(Prompt(prompt), schema, options, contextOptions, metadata)) }
  @discardableResult @_disfavoredOverload public nonisolated(nonsending) func respond(schema: GenerationSchema, options: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:], @PromptBuilder prompt: () throws -> Prompt) async throws -> Response<GeneratedContent> { try await answer(Ask(try prompt(), schema, options, contextOptions, metadata)) }
  public func streamResponse(to prompt: Prompt, options: GenerationOptions = .init()) -> ResponseStream<String> { .init(self, Ask(prompt, nil, options, .init(), [:])) }
  public func streamResponse(to prompt: String, options: GenerationOptions = .init()) -> ResponseStream<String> { .init(self, Ask(Prompt(prompt), nil, options, .init(), [:])) }
  public func streamResponse(options: GenerationOptions = .init(), @PromptBuilder prompt: () throws -> Prompt) rethrows -> ResponseStream<String> { .init(self, Ask(try prompt(), nil, options, .init(), [:])) }
  @_disfavoredOverload public func streamResponse(to prompt: Prompt, options: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:]) -> ResponseStream<String> { .init(self, Ask(prompt, nil, options, contextOptions, metadata)) }
  @_disfavoredOverload public func streamResponse(to prompt: String, options: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:]) -> ResponseStream<String> { .init(self, Ask(Prompt(prompt), nil, options, contextOptions, metadata)) }
  @_disfavoredOverload public func streamResponse(options: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:], @PromptBuilder prompt: () throws -> Prompt) rethrows -> ResponseStream<String> { .init(self, Ask(try prompt(), nil, options, contextOptions, metadata)) }
  public func streamResponse<Content: Generable>(to prompt: Prompt, generating type: Content.Type = Content.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) -> ResponseStream<Content> { .init(self, Ask(prompt, type.generationSchema, options, .init(includeSchemaInPrompt: includeSchemaInPrompt), [:])) }
  public func streamResponse<Content: Generable>(to prompt: String, generating type: Content.Type = Content.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) -> ResponseStream<Content> { .init(self, Ask(Prompt(prompt), type.generationSchema, options, .init(includeSchemaInPrompt: includeSchemaInPrompt), [:])) }
  public func streamResponse<Content: Generable>(generating type: Content.Type = Content.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init(), @PromptBuilder prompt: () throws -> Prompt) rethrows -> ResponseStream<Content> { .init(self, Ask(try prompt(), type.generationSchema, options, .init(includeSchemaInPrompt: includeSchemaInPrompt), [:])) }
  @_disfavoredOverload public func streamResponse<Content: Generable>(to prompt: Prompt, generating type: Content.Type = Content.self, options: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:]) -> ResponseStream<Content> { .init(self, Ask(prompt, type.generationSchema, options, contextOptions, metadata)) }
  @_disfavoredOverload public func streamResponse<Content: Generable>(to prompt: String, generating type: Content.Type = Content.self, options: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:]) -> ResponseStream<Content> { .init(self, Ask(Prompt(prompt), type.generationSchema, options, contextOptions, metadata)) }
  @_disfavoredOverload public func streamResponse<Content: Generable>(generating type: Content.Type = Content.self, options: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:], @PromptBuilder prompt: () throws -> Prompt) rethrows -> ResponseStream<Content> { .init(self, Ask(try prompt(), type.generationSchema, options, contextOptions, metadata)) }
  public func streamResponse(to prompt: Prompt, schema: GenerationSchema, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) -> ResponseStream<GeneratedContent> { .init(self, Ask(prompt, schema, options, .init(includeSchemaInPrompt: includeSchemaInPrompt), [:])) }
  public func streamResponse(to prompt: String, schema: GenerationSchema, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) -> ResponseStream<GeneratedContent> { .init(self, Ask(Prompt(prompt), schema, options, .init(includeSchemaInPrompt: includeSchemaInPrompt), [:])) }
  public func streamResponse(schema: GenerationSchema, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init(), @PromptBuilder prompt: () throws -> Prompt) rethrows -> ResponseStream<GeneratedContent> { .init(self, Ask(try prompt(), schema, options, .init(includeSchemaInPrompt: includeSchemaInPrompt), [:])) }
  @_disfavoredOverload public func streamResponse(to prompt: Prompt, schema: GenerationSchema, options: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:]) -> ResponseStream<GeneratedContent> { .init(self, Ask(prompt, schema, options, contextOptions, metadata)) }
  @_disfavoredOverload public func streamResponse(to prompt: String, schema: GenerationSchema, options: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:]) -> ResponseStream<GeneratedContent> { .init(self, Ask(Prompt(prompt), schema, options, contextOptions, metadata)) }
  @_disfavoredOverload public func streamResponse(schema: GenerationSchema, options: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:], @PromptBuilder prompt: () throws -> Prompt) rethrows -> ResponseStream<GeneratedContent> { .init(self, Ask(try prompt(), schema, options, contextOptions, metadata)) }

  /// Snapshots of an answer that grows. The model starts when somebody listens.
  public struct ResponseStream<Content: Generable>: AsyncSequence, Sendable {
    public struct Snapshot: @unchecked Sendable { public var content: Content.PartiallyGenerated, rawContent: GeneratedContent, usage: Usage, transcriptEntries: ArraySlice<Transcript.Entry> }
    public struct AsyncIterator: AsyncIteratorProtocol {
      var from: AsyncThrowingStream<Snapshot, any Swift.Error>.AsyncIterator
      public mutating func next(isolation actor: isolated (any Actor)?) async throws -> Snapshot? { try await from.next(isolation: actor) }
      public mutating func next() async throws -> Snapshot? { try await from.next() }
    }
    public typealias Element = Snapshot
    private final class Run: @unchecked Sendable {
      let lock = NSLock(), work: @Sendable (@escaping @Sendable (State) -> Void) async throws -> State
      var task: Task<State, any Swift.Error>?, listeners: [Int: AsyncThrowingStream<Snapshot, any Swift.Error>.Continuation] = [:], next = 0, last: Snapshot?, ended: Result<State, any Swift.Error>?, ids: [String: GenerationID] = [:]
      init(_ work: @escaping @Sendable (@escaping @Sendable (State) -> Void) async throws -> State) { self.work = work }
      func start() -> Task<State, any Swift.Error> {
        lock.withLock {
          if let task { return task }
          let new = Task { [self] in
            let result: Result<State, any Swift.Error>; do { result = .success(try await work { [self] in show($0) }) } catch { result = .failure(error) }
            if case .success(let state) = result { show(state) }
            let all = lock.withLock { ended = result; defer { listeners = [:] }; return Array(listeners.values) }
            for one in all { if case .failure(let error) = result { one.finish(throwing: error) } else { one.finish() } }; return try result.get()
          }
          task = new; return new
        }
      }
      /// States that can't be read as the type yet are left out.
      func show(_ state: State) {
        lock.withLock {
          let raw = state.raw.identified(&ids); guard let content = try? Content.PartiallyGenerated(raw) else { return }
          let new = Snapshot(content: content, rawContent: raw, usage: state.usage, transcriptEntries: state.entries); last = new; for one in listeners.values { one.yield(new) }
        }
      }
      func listen() -> AsyncThrowingStream<Snapshot, any Swift.Error> {
        let (stream, sender) = AsyncThrowingStream<Snapshot, any Swift.Error>.makeStream(); var id = 0
        let over = lock.withLock { () -> Result<State, any Swift.Error>? in if let last { sender.yield(last) }; if ended == nil { id = next; next += 1; listeners[id] = sender }; return ended }
        switch over { case .success: sender.finish(); case .failure(let error): sender.finish(throwing: error); case nil: _ = start() }
        // Whoever stops listening early stops the model, unless somebody else still listens.
        sender.onTermination = { [weak self, id] reason in guard let self, case .cancelled = reason else { return }; let stop = self.lock.withLock { self.listeners[id] = nil; return self.listeners.isEmpty }; if stop { self.task?.cancel() } }
        return stream
      }
    }
    private let run: Run
    init(_ session: LanguageModelSession, _ ask: Ask) { run = Run { try await session.perform(ask, $0) } }
    static func said(_ text: String) -> Self where Content == String { .init(Run { _ in State(raw: text.generatedContent, entries: [], usage: .zero) }) }
    private init(_ run: Run) { self.run = run }
    public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(from: run.listen().makeAsyncIterator()) }
    /// Waits for the whole answer.
    public nonisolated(nonsending) func collect() async throws -> Response<Content> { let task = run.start(); return try LanguageModelSession.response(try await withTaskCancellationHandler { try await task.value } onCancel: { task.cancel() }) }
  }
}
extension LanguageModelSession.Response where Content == String { static func said(_ text: String) -> Self { .init(content: text, rawContent: text.generatedContent, usage: .zero, transcriptEntries: []) } }

/// What a person thinks of an answer
public struct LanguageModelFeedback: Sendable {
  public enum Sentiment: String, Sendable, CaseIterable { case positive, negative, neutral }
  public struct Issue: Sendable {
    public enum Category: String, Sendable, CaseIterable { case unhelpful, tooVerbose, didNotFollowInstructions, incorrect, stereotypeOrBias, suggestiveOrSexual, vulgarOrOffensive, triggeredGuardrailUnexpectedly }
    let category: Category, explanation: String?
    public init(category: Category, explanation: String? = nil) { self.category = category; self.explanation = explanation }
  }
}
extension LanguageModelSession {
  /// The session as a file for a bug report. Nothing is sent.
  @discardableResult public func logFeedbackAttachment(sentiment: LanguageModelFeedback.Sentiment?, issues: [LanguageModelFeedback.Issue] = [], desiredOutput: Transcript.Entry? = nil) -> Data {
    Data(GeneratedContent(properties: ["sentiment": sentiment?.rawValue, "issues": issues.map { GeneratedContent(properties: ["category": $0.category.rawValue, "explanation": $0.explanation]) }, "desiredOutput": desiredOutput?.saved, "transcript": transcript.entries.map(\.saved)]).jsonString.utf8)
  }
  @discardableResult public func logFeedbackAttachment(sentiment: LanguageModelFeedback.Sentiment?, issues: [LanguageModelFeedback.Issue] = [], desiredResponseContent: (any ConvertibleToGeneratedContent)?) -> Data { logFeedbackAttachment(sentiment: sentiment, issues: issues, desiredOutput: desiredResponseContent.map { .response(.init(assetIDs: [], segments: [.structure(.init(source: "Desired", content: $0.generatedContent))])) }) }
  @discardableResult public func logFeedbackAttachment(sentiment: LanguageModelFeedback.Sentiment?, issues: [LanguageModelFeedback.Issue] = [], desiredResponseText: String?) -> Data { logFeedbackAttachment(sentiment: sentiment, issues: issues, desiredOutput: desiredResponseText.map { .response(.init(assetIDs: [], segments: [.text(.init(content: $0))])) }) }
}
