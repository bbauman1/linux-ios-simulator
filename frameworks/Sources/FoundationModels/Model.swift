import Foundation
import UniformTypeIdentifiers

// A language model that an app brings itself: a server's, or one that runs in the app.
public protocol LanguageModel: Sendable {
  associatedtype Executor: LanguageModelExecutor where Executor.Model == Self
  var capabilities: LanguageModelCapabilities { get }
  var executorConfiguration: Executor.Configuration { get }
  func supportsDataAttachmentType(_ type: UTType) async throws -> Bool
  func supportsDataEntryType(_ type: UTType) async throws -> Bool
}
extension LanguageModel {
  public func supportsDataAttachmentType(_ type: UTType) async throws -> Bool { false }
  public func supportsDataEntryType(_ type: UTType) async throws -> Bool { false }
}
public protocol LanguageModelExecutor: Sendable {
  associatedtype Configuration: Hashable, Sendable
  associatedtype Model: LanguageModel
  init(configuration: Configuration) throws
  func prewarm(model: Model, transcript: Transcript)
  nonisolated(nonsending) func respond(to request: LanguageModelExecutorGenerationRequest, model: Model, streamingInto channel: LanguageModelExecutorGenerationChannel) async throws
}
extension LanguageModelExecutor { public func prewarm(model: Model, transcript: Transcript) {} }
public struct LanguageModelCapabilities: Sendable {
  public struct Capability: Hashable, Sendable { let name: String; public static var guidedGeneration: Self { .init(name: "guided generation") }; public static var reasoning: Self { .init(name: "reasoning") }; public static var toolCalling: Self { .init(name: "tool calling") }; public static var vision: Self { .init(name: "vision") } }
  let all: Set<Capability>
  public init(_ capabilities: [Capability]) { all = Set(capabilities) }
  public func contains(_ capability: Capability) -> Bool { all.contains(capability) }
}
public protocol DataAttachmentRepresentable { init(_ attachment: Transcript.DataAttachment) throws; var transcriptRepresentation: Transcript.DataAttachment { get } }
public protocol DataEntryRepresentable { init(_ entry: Transcript.DataEntry) throws; var transcriptRepresentation: Transcript.DataEntry { get } }

public struct GenerationOptions: Equatable, Sendable {
  public struct SamplingMode: Equatable, Sendable {
    public enum Kind: Equatable, Sendable { case greedy, randomTopK(Int, seed: UInt64?), randomProbabilityThreshold(Double, seed: UInt64?) }
    public let kind: Kind
    public static var greedy: Self { Self(kind: .greedy) }
    public static func random(top k: Int, seed: UInt64? = nil) -> Self { Self(kind: .randomTopK(k, seed: seed)) }
    public static func random(probabilityThreshold: Double, seed: UInt64? = nil) -> Self { Self(kind: .randomProbabilityThreshold(probabilityThreshold, seed: seed)) }
  }
  public struct ToolCallingMode: Equatable, Sendable { public enum Kind: Equatable, Sendable { case allowed, disallowed, required }; public var kind: Kind; public static let allowed = Self(kind: .allowed), disallowed = Self(kind: .disallowed), required = Self(kind: .required) }
  public var samplingMode: SamplingMode?, temperature: Double?, maximumResponseTokens: Int?, toolCallingMode: ToolCallingMode?
  public var sampling: SamplingMode? { get { samplingMode } set { samplingMode = newValue } }
  public init(samplingMode: SamplingMode? = nil, temperature: Double? = nil, maximumResponseTokens: Int? = nil, toolCallingMode: ToolCallingMode? = nil) { self.samplingMode = samplingMode; self.temperature = temperature; self.maximumResponseTokens = maximumResponseTokens; self.toolCallingMode = toolCallingMode }
  @_disfavoredOverload public init(sampling: SamplingMode? = nil, temperature: Double? = nil, maximumResponseTokens: Int? = nil) { self.init(samplingMode: sampling, temperature: temperature, maximumResponseTokens: maximumResponseTokens) }
}
public struct ContextOptions: Equatable, Sendable {
  public enum ReasoningLevel: Equatable, Sendable { case light, moderate, deep, custom(String) }
  public var includeSchemaInPrompt: Bool?, reasoningLevel: ReasoningLevel?
  public init(includeSchemaInPrompt: Bool? = nil, reasoningLevel: ReasoningLevel? = nil) { self.includeSchemaInPrompt = includeSchemaInPrompt; self.reasoningLevel = reasoningLevel }
}

public struct LanguageModelExecutorGenerationRequest: Identifiable, Sendable {
  public var id: UUID, transcript: Transcript, enabledToolDefinitions: [Transcript.ToolDefinition], schema: GenerationSchema?, generationOptions: GenerationOptions, contextOptions: ContextOptions, metadata: [String: GeneratedContent]
  public init(id: UUID = UUID(), transcript: Transcript, enabledTools: [Transcript.ToolDefinition], schema: GenerationSchema? = nil, generationOptions: GenerationOptions = .init(), contextOptions: ContextOptions = .init(), metadata: [String: any ConvertibleToGeneratedContent] = [:]) {
    self.id = id; self.transcript = transcript; enabledToolDefinitions = enabledTools; self.schema = schema; self.generationOptions = generationOptions; self.contextOptions = contextOptions; self.metadata = metadata.mapValues { $0.generatedContent }
  }
}

/// Where a model writes its answer, piece by piece
public struct LanguageModelExecutorGenerationChannel: Sendable, AsyncSequence {
  public typealias Values = [String: any ConvertibleToGeneratedContent]
  public struct Usage: Sendable {
    public struct Input: Sendable { public var totalTokenCount, cachedTokenCount: Int; public init(totalTokenCount: Int, cachedTokenCount: Int) { self.totalTokenCount = totalTokenCount; self.cachedTokenCount = cachedTokenCount } }
    public struct Output: Sendable { public var totalTokenCount, reasoningTokenCount: Int; public init(totalTokenCount: Int, reasoningTokenCount: Int) { self.totalTokenCount = totalTokenCount; self.reasoningTokenCount = reasoningTokenCount } }
    public var input: Input, output: Output, metadata: [String: GeneratedContent]
    public init(input: Input, output: Output, metadata: Values = [:]) { self.input = input; self.output = output; self.metadata = metadata.mapValues { $0.generatedContent } }
  }
  public struct Metadata: Sendable { public var values: [String: GeneratedContent] }
  public struct TextFragment: Sendable { public var content: String, tokenCount: Int, segmentID: String? }
  public struct TextSegmentReplacement: Sendable { public var content: String, tokenCount: Int, segmentID: String? }
  public struct ReasoningSignature: Sendable { public var signature: Data, tokenCount: Int }
  enum Change: Sendable { case append(TextFragment), replace(TextSegmentReplacement), metadata(Metadata), usage(Usage), sign(ReasoningSignature), add(Transcript.AttachmentSegment), remove(String), call(ToolCalls.ToolCall), data(DataEntry.Update) }
  public struct Response: Sendable {
    public struct Action: Sendable {
      let change: Change
      public static func appendText(_ text: String, segmentID: String? = nil, tokenCount: Int) -> Self { Self(change: .append(.init(content: text, tokenCount: tokenCount, segmentID: segmentID))) }
      public static func replaceTextSegment(_ text: String, segmentID: String? = nil, tokenCount: Int) -> Self { Self(change: .replace(.init(content: text, tokenCount: tokenCount, segmentID: segmentID))) }
      public static func addAttachmentSegment(_ segment: Transcript.AttachmentSegment) -> Self { Self(change: .add(segment)) }
      public static func removeAttachmentSegment(id: String) -> Self { Self(change: .remove(id)) }
      public static func updateMetadata(_ metadata: Values) -> Self { Self(change: .metadata(.init(values: metadata.mapValues { $0.generatedContent }))) }
      public static func updateUsage(input: Usage.Input, output: Usage.Output, metadata: Values = [:]) -> Self { Self(change: .usage(.init(input: input, output: output, metadata: metadata))) }
    }
    public var entryID: String?, action: Action
  }
  public struct Reasoning: Sendable {
    public struct Action: Sendable {
      let change: Change
      public static func appendText(_ text: String, segmentID: String? = nil, tokenCount: Int) -> Self { Self(change: .append(.init(content: text, tokenCount: tokenCount, segmentID: segmentID))) }
      public static func replaceTextSegment(_ text: String, segmentID: String? = nil, tokenCount: Int) -> Self { Self(change: .replace(.init(content: text, tokenCount: tokenCount, segmentID: segmentID))) }
      public static func updateSignature(_ signature: Data, tokenCount: Int) -> Self { Self(change: .sign(.init(signature: signature, tokenCount: tokenCount))) }
      public static func updateMetadata(_ metadata: Values) -> Self { Self(change: .metadata(.init(values: metadata.mapValues { $0.generatedContent }))) }
      public static func updateUsage(input: Usage.Input, output: Usage.Output, metadata: Values = [:]) -> Self { Self(change: .usage(.init(input: input, output: output, metadata: metadata))) }
    }
    public var entryID: String?, action: Action
  }
  public struct ToolCalls: Sendable {
    public struct ToolCall: Sendable, Identifiable {
      public struct ArgumentsFragment: Sendable { public var content: String, tokenCount: Int }
      public struct Action: Sendable {
        enum Part: Sendable { case arguments(ArgumentsFragment), metadata(Metadata) }; let part: Part
        public static func appendArguments(_ arguments: String, tokenCount: Int) -> Self { Self(part: .arguments(.init(content: arguments, tokenCount: tokenCount))) }
        public static func updateMetadata(_ metadata: Values) -> Self { Self(part: .metadata(.init(values: metadata.mapValues { $0.generatedContent }))) }
      }
      public var id, name: String, action: Action
    }
    public struct Action: Sendable {
      let change: Change
      public static func toolCall(id: String, name: String, action: ToolCall.Action) -> Self { Self(change: .call(.init(id: id, name: name, action: action))) }
      public static func removeToolCall(id: String) -> Self { Self(change: .remove(id)) }
      public static func updateMetadata(_ metadata: Values) -> Self { Self(change: .metadata(.init(values: metadata.mapValues { $0.generatedContent }))) }
      public static func updateUsage(input: Usage.Input, output: Usage.Output, metadata: Values = [:]) -> Self { Self(change: .usage(.init(input: input, output: output, metadata: metadata))) }
    }
    public var entryID: String?, action: Action
  }
  public struct DataEntry: Sendable {
    public struct Update: Sendable { public var contentType: UTType, content: Data, metadata: GeneratedContent }
    public struct Action: Sendable { let change: Change; public static func update(contentType: UTType, content: Data, metadata: GeneratedContent) -> Self { Self(change: .data(.init(contentType: contentType, content: content, metadata: metadata))) } }
    public var entryID: String?, action: Action
  }
  public struct Event: Sendable {
    enum Kind: Sendable { case response, calls, reasoning, data }
    let kind: Kind, entry: String?, change: Change
    public static func response(entryID: String? = nil, action: Response.Action) -> Self { Self(kind: .response, entry: entryID, change: action.change) }
    public static func toolCalls(entryID: String? = nil, action: ToolCalls.Action) -> Self { Self(kind: .calls, entry: entryID, change: action.change) }
    public static func reasoning(entryID: String? = nil, action: Reasoning.Action) -> Self { Self(kind: .reasoning, entry: entryID, change: action.change) }
    public static func data(entryID: String? = nil, action: DataEntry.Action) -> Self { Self(kind: .data, entry: entryID, change: action.change) }
  }
  private let stream: AsyncStream<Event>, sender: AsyncStream<Event>.Continuation
  public init() { (stream, sender) = AsyncStream.makeStream() }
  public func send(_ event: Event) async { sender.yield(event) }
  func finish() { sender.finish() }
  public typealias Element = Event
  public struct AsyncIterator: AsyncIteratorProtocol { var from: AsyncStream<Event>.AsyncIterator; public mutating func next() async -> Event? { await from.next() } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(from: stream.makeAsyncIterator()) }
}

/// What went wrong in a model
public enum LanguageModelError: LocalizedError {
  public typealias Details = [String: any Sendable]
  public struct ContextSizeExceeded: Sendable { public var contextSize, tokenCount: Int, debugDescription: String, metadata: Details; public init(contextSize: Int, tokenCount: Int, debugDescription: String, metadata: Details = [:]) { self.contextSize = contextSize; self.tokenCount = tokenCount; self.debugDescription = debugDescription; self.metadata = metadata } }
  public struct RateLimited: Sendable { public var resetDate: Date?, debugDescription: String, metadata: Details; public init(resetDate: Date? = nil, debugDescription: String, metadata: Details = [:]) { self.resetDate = resetDate; self.debugDescription = debugDescription; self.metadata = metadata } }
  public struct Refusal: Sendable {
    let text: String; public var debugDescription: String, metadata: Details
    public init(explanation: String, debugDescription: String, metadata: Details = [:]) { text = explanation; self.debugDescription = debugDescription; self.metadata = metadata }
    public var explanation: LanguageModelSession.Response<String> { get async throws { .said(text) } }
    public var explanationStream: LanguageModelSession.ResponseStream<String> { .said(text) }
  }
  public struct Timeout: Sendable { public var debugDescription: String, metadata: Details; public init(debugDescription: String, metadata: Details = [:]) { self.debugDescription = debugDescription; self.metadata = metadata } }
  public struct GuardrailViolation: Sendable { public var debugDescription: String, metadata: Details; public init(debugDescription: String, metadata: Details = [:]) { self.debugDescription = debugDescription; self.metadata = metadata } }
  public struct UnsupportedCapability: Sendable { public var capability: LanguageModelCapabilities.Capability, debugDescription: String, metadata: Details; public init(capability: LanguageModelCapabilities.Capability, debugDescription: String, metadata: Details = [:]) { self.capability = capability; self.debugDescription = debugDescription; self.metadata = metadata } }
  public struct UnsupportedTranscriptContent: Sendable { public var unsupportedContent: [Transcript.Entry], debugDescription: String, metadata: Details; public init(unsupportedContent: [Transcript.Entry], debugDescription: String, metadata: Details = [:]) { self.unsupportedContent = unsupportedContent; self.debugDescription = debugDescription; self.metadata = metadata } }
  public struct UnsupportedGenerationGuide: Sendable { public var schemaName: String?, debugDescription: String, metadata: Details; public init(schemaName: String? = nil, debugDescription: String, metadata: Details = [:]) { self.schemaName = schemaName; self.debugDescription = debugDescription; self.metadata = metadata } }
  public struct UnsupportedLanguageOrLocale: Sendable { public var languageCode: Locale.LanguageCode, debugDescription: String, metadata: Details; public init(languageCode: Locale.LanguageCode, debugDescription: String, metadata: Details = [:]) { self.languageCode = languageCode; self.debugDescription = debugDescription; self.metadata = metadata } }
  case contextSizeExceeded(ContextSizeExceeded), rateLimited(RateLimited), refusal(Refusal), timeout(Timeout), guardrailViolation(GuardrailViolation), unsupportedCapability(UnsupportedCapability), unsupportedTranscriptContent(UnsupportedTranscriptContent)
  case unsupportedGenerationGuide(UnsupportedGenerationGuide), unsupportedLanguageOrLocale(UnsupportedLanguageOrLocale)
  public var errorDescription: String? {
    switch self {
    case .contextSizeExceeded(let v): v.debugDescription; case .rateLimited(let v): v.debugDescription; case .refusal(let v): v.debugDescription; case .timeout(let v): v.debugDescription; case .guardrailViolation(let v): v.debugDescription
    case .unsupportedCapability(let v): v.debugDescription; case .unsupportedTranscriptContent(let v): v.debugDescription; case .unsupportedGenerationGuide(let v): v.debugDescription; case .unsupportedLanguageOrLocale(let v): v.debugDescription
    }
  }
}
