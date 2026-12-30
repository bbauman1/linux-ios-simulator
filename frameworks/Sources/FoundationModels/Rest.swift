// Names of FoundationModels that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("FoundationModels: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("FoundationModels: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension SystemLanguageModel {
  public convenience init(useCase: SystemLanguageModel.UseCase, guardrails: SystemLanguageModel.Guardrails) { self.init() }
  public func supportsLocale(_ a: Locale) -> Bool { _idle(); return false }
}
extension SystemLanguageModel.UseCase {
  public static var general: SystemLanguageModel.UseCase { var it = UseCase(); it._which = "general"; return it }
  public static var contentTagging: SystemLanguageModel.UseCase { var it = UseCase(); it._which = "contentTagging"; return it }
}
extension SystemLanguageModel.Guardrails {
  public static var `default`: SystemLanguageModel.Guardrails { var it = Guardrails(); it._which = "default"; return it }
  public static var permissiveContentTransformations: SystemLanguageModel.Guardrails { var it = Guardrails(); it._which = "permissiveContentTransformations"; return it }
}
extension SystemLanguageModel { public struct Variant: @unchecked Sendable {
  private var _which = ""
  public static var core3: SystemLanguageModel.Variant { var it = Variant(); it._which = "core3"; return it }
  public static var coreAdvanced3: SystemLanguageModel.Variant { var it = Variant(); it._which = "coreAdvanced3"; return it }
  public var displayName: String = ""
  init() {}
} }
extension SystemLanguageModel { public enum Error: Swift.Error, Sendable {
  case assetsUnavailable(SystemLanguageModel.Error.AssetsUnavailable)
} }
extension SystemLanguageModel.Error { public struct AssetsUnavailable: @unchecked Sendable {
  public init(debugDescription: String) {  }
  init() {}
} }
extension SystemLanguageModel { public struct Executor: @unchecked Sendable {
  init() {}
} }
extension SystemLanguageModel.Executor { public struct Configuration: @unchecked Sendable {
  init() {}
} }
open class PrivateCloudComputeLanguageModel: NSObject, @unchecked Sendable {
  open var isAvailable: Bool = false
  open var availability: PrivateCloudComputeLanguageModel.Availability = .available
  private var _quotaUsage: PrivateCloudComputeLanguageModel.QuotaUsage?; open var quotaUsage: PrivateCloudComputeLanguageModel.QuotaUsage { get { if let it = _quotaUsage { return it }; let it: PrivateCloudComputeLanguageModel.QuotaUsage = PrivateCloudComputeLanguageModel.QuotaUsage(); _quotaUsage = it; return it } set { _quotaUsage = newValue } }
  open var contextSize: Int = 0
  open var supportedLanguages: Set<Locale.Language> = []
  open func supportsLocale(_ a: Locale) async throws -> Bool { throw _unavailable() }
}
extension PrivateCloudComputeLanguageModel { public enum Availability: Sendable {
  case available
  case unavailable(PrivateCloudComputeLanguageModel.Availability.UnavailableReason)
} }
extension PrivateCloudComputeLanguageModel.Availability { public enum UnavailableReason: Sendable {
  case deviceNotEligible
  case systemNotReady
} }
extension PrivateCloudComputeLanguageModel { public struct QuotaUsage: @unchecked Sendable {
  public var isLimitReached: Bool = false
  public var limitIncreaseSuggestion: PrivateCloudComputeLanguageModel.QuotaUsage.LimitIncreaseSuggestion? = nil
  private var _status: PrivateCloudComputeLanguageModel.QuotaUsage.Status?; public var status: PrivateCloudComputeLanguageModel.QuotaUsage.Status { get { _status ?? _missing() } set { _status = newValue } }
  public var resetDate: Date? = nil
  init() {}
} }
extension PrivateCloudComputeLanguageModel.QuotaUsage { public struct LimitIncreaseSuggestion: @unchecked Sendable {
  init() {}
  public func show() { _idle() }
} }
extension PrivateCloudComputeLanguageModel.QuotaUsage { public enum Status: Sendable {
  case belowLimit(PrivateCloudComputeLanguageModel.QuotaUsage.Status.BelowLimit)
  case limitReached(PrivateCloudComputeLanguageModel.QuotaUsage.Status.LimitReached)
} }
extension PrivateCloudComputeLanguageModel.QuotaUsage.Status { public struct BelowLimit: @unchecked Sendable {
  public var isApproachingLimit: Bool = false
  init() {}
} }
extension PrivateCloudComputeLanguageModel.QuotaUsage.Status { public struct LimitReached: @unchecked Sendable {
  init() {}
} }
extension PrivateCloudComputeLanguageModel { public enum Error: Swift.Error, Sendable {
  case quotaLimitReached(PrivateCloudComputeLanguageModel.Error.QuotaLimitReached)
  case networkFailure(PrivateCloudComputeLanguageModel.Error.NetworkFailure)
  case serviceUnavailable(PrivateCloudComputeLanguageModel.Error.ServiceUnavailable)
} }
extension PrivateCloudComputeLanguageModel.Error { public struct QuotaLimitReached: @unchecked Sendable {
  public var limitIncreaseSuggestion: PrivateCloudComputeLanguageModel.QuotaUsage.LimitIncreaseSuggestion? = nil
  public var resetDate: Date? = nil
  public init(limitIncreaseSuggestion: PrivateCloudComputeLanguageModel.QuotaUsage.LimitIncreaseSuggestion? = nil, resetDate: Date? = nil, debugDescription: String) { self.limitIncreaseSuggestion = limitIncreaseSuggestion; self.resetDate = resetDate }
  init() {}
} }
extension PrivateCloudComputeLanguageModel.Error { public struct NetworkFailure: @unchecked Sendable {
  public init(debugDescription: String) {  }
  init() {}
} }
extension PrivateCloudComputeLanguageModel.Error { public struct ServiceUnavailable: @unchecked Sendable {
  public init(debugDescription: String) {  }
  init() {}
} }
extension PrivateCloudComputeLanguageModel { public struct Executor: @unchecked Sendable {
  init() {}
} }
extension PrivateCloudComputeLanguageModel.Executor { public struct Configuration: @unchecked Sendable {
  init() {}
} }
extension LanguageModelSession {
  public convenience init(profile: some LanguageModelSession.DynamicProfile, history: some Collection<Transcript.Entry>) { self.init() }
  public convenience init(model: some LanguageModel, dynamicInstructions: some DynamicInstructions, history: some Collection<Transcript.Entry>) { self.init() }
  public func prewarm(promptPrefix: Prompt? = nil) { _idle() }
  public func logFeedbackAttachment(sentiment: LanguageModelFeedback.Sentiment? = nil, issues: [LanguageModelFeedback.Issue], desiredOutput: Transcript.Entry? = nil) -> Data { _idle(); return Data() }
  public func logFeedbackAttachment(sentiment: LanguageModelFeedback.Sentiment? = nil, issues: [LanguageModelFeedback.Issue], desiredResponseContent: (any ConvertibleToGeneratedContent)? = nil) -> Data { _idle(); return Data() }
  public func logFeedbackAttachment(sentiment: LanguageModelFeedback.Sentiment? = nil, issues: [LanguageModelFeedback.Issue], desiredResponseText: String? = nil) -> Data { _idle(); return Data() }
}
extension LanguageModelSession { public protocol DynamicProfile {
  var body: Self.Body { get }
  associatedtype Body
} }
extension LanguageModelSession.DynamicProfile {
}
extension LanguageModelSession { public struct DynamicProfileBuilder: @unchecked Sendable {
  init() {}
  public static func buildBlock<T>(_ a: T) -> T { _missing("buildBlock") }
  public static func buildLimitedAvailability(_ a: some LanguageModelSession.DynamicProfile) -> LanguageModelSession.AnyDynamicProfile { _idle(); return LanguageModelSession.AnyDynamicProfile() }
} }
public struct DynamicInstructionsBuilder: @unchecked Sendable {
  init() {}
  public static func buildOptional<Content>(_ a: Content?) -> Content? { _idle(); return nil }
  public static func buildLimitedAvailability(_ a: some DynamicInstructions) -> AnyDynamicInstructions { _idle(); return AnyDynamicInstructions() }
  public static func buildBlock() -> EmptyDynamicInstructions { _idle(); return EmptyDynamicInstructions() }
}
public struct AnyDynamicInstructions: @unchecked Sendable {
  public init(_ a: any DynamicInstructions) {  }
  public init(erasing: some DynamicInstructions) {  }
  init() {}
}
public struct ConditionalDynamicInstructions: @unchecked Sendable {
  init() {}
}
extension ConditionalDynamicInstructions { public enum Branch: Sendable {
} }
public struct DynamicInstructionsForEach: @unchecked Sendable {
  init() {}
}
public struct DynamicInstructionsGroup: @unchecked Sendable {
  init() {}
}
public struct TupleDynamicInstructions: @unchecked Sendable {
  init() {}
}
public struct EmptyDynamicInstructions: @unchecked Sendable {
  public init() {  }
}
public protocol DynamicInstructions {
  var body: Self.Body { get }
  associatedtype Body
}
extension LanguageModelSession { public protocol DynamicProfileModifier {
  associatedtype Body
} }
extension LanguageModelSession { public struct Usage: @unchecked Sendable {
  private var _input: LanguageModelSession.Usage.Input?; public var input: LanguageModelSession.Usage.Input { get { _input ?? LanguageModelSession.Usage.Input() } set { _input = newValue } }
  private var _output: LanguageModelSession.Usage.Output?; public var output: LanguageModelSession.Usage.Output { get { _output ?? LanguageModelSession.Usage.Output() } set { _output = newValue } }
  public var metadata: [String : GeneratedContent] = [:]
  public var totalTokenCount: Int = 0
  public init(input: LanguageModelSession.Usage.Input, output: LanguageModelSession.Usage.Output, metadata: [String : any ConvertibleToGeneratedContent]) { self.input = input; self.output = output }
  init() {}
} }
extension LanguageModelSession.Usage { public struct Input: @unchecked Sendable {
  public var cachedTokenCount: Int = 0
  public var totalTokenCount: Int = 0
  public init(totalTokenCount: Int, cachedTokenCount: Int) { self.totalTokenCount = totalTokenCount; self.cachedTokenCount = cachedTokenCount }
  init() {}
} }
extension LanguageModelSession.Usage { public struct Output: @unchecked Sendable {
  public var reasoningTokenCount: Int = 0
  public var totalTokenCount: Int = 0
  public init(totalTokenCount: Int, reasoningTokenCount: Int) { self.totalTokenCount = totalTokenCount; self.reasoningTokenCount = reasoningTokenCount }
  init() {}
} }
public struct TranscriptErrorHandlingPolicy: @unchecked Sendable {
  private var _which = ""
  public static var preserveTranscript: TranscriptErrorHandlingPolicy { var it = TranscriptErrorHandlingPolicy(); it._which = "preserveTranscript"; return it }
  public static var revertTranscript: TranscriptErrorHandlingPolicy { var it = TranscriptErrorHandlingPolicy(); it._which = "revertTranscript"; return it }
  init() {}
}
public struct LanguageModelFeedback: @unchecked Sendable {
  init() {}
}
extension LanguageModelFeedback { public struct Issue: @unchecked Sendable {
  public init(category: LanguageModelFeedback.Issue.Category, explanation: String? = nil) {  }
  init() {}
} }
extension LanguageModelFeedback.Issue { public enum Category: Sendable {
  case didNotFollowInstructions
  case incorrect
  case stereotypeOrBias
  case suggestiveOrSexual
  case tooVerbose
  case triggeredGuardrailUnexpectedly
  case unhelpful
  case vulgarOrOffensive
} }
extension LanguageModelFeedback { public enum Sentiment: Sendable {
  case negative
  case neutral
  case positive
} }
extension LanguageModelSession { public struct SessionState: @unchecked Sendable {
  init() {}
} }
extension LanguageModelSession { public struct SessionProperty: @unchecked Sendable {
  init() {}
} }
public protocol SessionPropertyKey {
  static var defaultValue: Self.Value { get }
  associatedtype Value
}
open class SessionPropertyValues: NSObject, @unchecked Sendable {
  private var _history: Transcript.HistoryView?; open var history: Transcript.HistoryView { get { if let it = _history { return it }; let it: Transcript.HistoryView = Transcript.HistoryView(); _history = it; return it } set { _history = newValue } }
}
extension LanguageModelSession { public struct SessionBinding: @unchecked Sendable {
  init() {}
} }
extension LanguageModelSession { public enum Error: Swift.Error, Sendable {
  case concurrentRequests
  case transcriptMutationWhileResponding
} }
extension LanguageModelSession.GenerationError.Context {
  public init(debugDescription: String) { self.debugDescription = debugDescription }
}
extension LanguageModelSession.GenerationError.Refusal {
  public init(transcriptEntries: [Transcript.Entry]) {  }
}
extension LanguageModelSession { public struct AnyDynamicProfile: @unchecked Sendable {
  public init(_ a: any LanguageModelSession.DynamicProfile) {  }
  public init(erasing: some LanguageModelSession.DynamicProfile) {  }
  init() {}
} }
extension LanguageModelSession { public struct ConditionalDynamicProfile: @unchecked Sendable {
  init() {}
} }
extension LanguageModelSession { public struct DynamicProfileModifierContent: @unchecked Sendable {
  init() {}
} }
extension LanguageModelSession { public struct ModifiedDynamicProfile: @unchecked Sendable {
  init() {}
} }
extension LanguageModelSession { public struct Profile: @unchecked Sendable {
  public init(_ a: @escaping () -> some DynamicInstructions) {  }
  init() {}
} }
extension InstructionsBuilder {
  public static func buildArray(_ a: [some InstructionsRepresentable]) -> Instructions { _idle(); return Instructions() }
  public static func buildBlock<each I>(_ a: repeat each I) -> Instructions { _idle(); return Instructions() }
  public static func buildEither(first: some InstructionsRepresentable) -> Instructions { _idle(); return Instructions() }
  public static func buildEither(second: some InstructionsRepresentable) -> Instructions { _idle(); return Instructions() }
  public static func buildLimitedAvailability(_ a: some InstructionsRepresentable) -> Instructions { _idle(); return Instructions() }
  public static func buildOptional(_ a: Instructions?) -> Instructions { _idle(); return Instructions() }
}
extension GenerationOptions {
  public init(samplingMode: GenerationOptions.SamplingMode? = nil, temperature: Double? = nil, maximumResponseTokens: Int? = nil) { self.samplingMode = samplingMode; self.temperature = temperature; self.maximumResponseTokens = maximumResponseTokens }
  public init(samplingMode: GenerationOptions.SamplingMode? = nil, temperature: Double? = nil, maximumResponseTokens: Int? = nil, toolCallingMode: GenerationOptions.ToolCallingMode? = nil) { self.samplingMode = samplingMode; self.temperature = temperature; self.maximumResponseTokens = maximumResponseTokens; self.toolCallingMode = toolCallingMode }
  public init(sampling: GenerationOptions.SamplingMode? = nil, temperature: Double? = nil, maximumResponseTokens: Int? = nil) { self.sampling = sampling; self.temperature = temperature; self.maximumResponseTokens = maximumResponseTokens }
}
extension GenerationOptions.SamplingMode {
  public static var greedy: GenerationOptions.SamplingMode { var it = SamplingMode(); it._which = "greedy"; return it }
  public static func random(probabilityThreshold: Double, seed: UInt64? = nil) -> GenerationOptions.SamplingMode { _idle(); return GenerationOptions.SamplingMode() }
  public static func random(top: Int, seed: UInt64? = nil) -> GenerationOptions.SamplingMode { _idle(); return GenerationOptions.SamplingMode() }
}
extension GenerationOptions.SamplingMode { public enum Kind: Sendable {
  case greedy
  case randomProbabilityThreshold(Double, seed: UInt64?)
  case randomTopK(Int, seed: UInt64?)
} }
extension GenerationOptions { public struct ToolCallingMode: @unchecked Sendable {
  private var _which = ""
  public static var allowed: GenerationOptions.ToolCallingMode { var it = ToolCallingMode(); it._which = "allowed"; return it }
  public static var disallowed: GenerationOptions.ToolCallingMode { var it = ToolCallingMode(); it._which = "disallowed"; return it }
  public static var required: GenerationOptions.ToolCallingMode { var it = ToolCallingMode(); it._which = "required"; return it }
  public var kind: GenerationOptions.ToolCallingMode.Kind = .allowed
  init() {}
} }
extension GenerationOptions.ToolCallingMode { public enum Kind: Sendable {
  case allowed
  case disallowed
  case required
} }
public struct ContextOptions: @unchecked Sendable {
  public var reasoningLevel: ContextOptions.ReasoningLevel? = nil
  public var includeSchemaInPrompt: Bool? = nil
  public init(includeSchemaInPrompt: Bool? = nil, reasoningLevel: ContextOptions.ReasoningLevel? = nil) { self.includeSchemaInPrompt = includeSchemaInPrompt; self.reasoningLevel = reasoningLevel }
  init() {}
}
extension ContextOptions { public enum ReasoningLevel: Sendable {
  case deep
  case light
  case moderate
  case custom(String)
} }
extension PromptBuilder {
  public static func buildArray(_ a: [some PromptRepresentable]) -> Prompt { _idle(); return Prompt() }
  public static func buildBlock<each P>(_ a: repeat each P) -> Prompt { _idle(); return Prompt() }
  public static func buildEither(first: some PromptRepresentable) -> Prompt { _idle(); return Prompt() }
  public static func buildEither(second: some PromptRepresentable) -> Prompt { _idle(); return Prompt() }
  public static func buildLimitedAvailability(_ a: some PromptRepresentable) -> Prompt { _idle(); return Prompt() }
  public static func buildOptional(_ a: Prompt?) -> Prompt { _idle(); return Prompt() }
}
public struct GenerationSchema: @unchecked Sendable {
  public var name: String = ""
  public init(type: any Generable.Type, description: String? = nil, properties: [GenerationSchema.Property]) {  }
  public init(type: any Generable.Type, description: String? = nil, representNilExplicitlyInGeneratedContent: Bool, properties: [GenerationSchema.Property]) {  }
  public init(root: DynamicGenerationSchema, dependencies: [DynamicGenerationSchema]) throws {  }
  init() {}
}
extension GenerationSchema { public struct Property: @unchecked Sendable {
  init() {}
} }
extension GenerationSchema { public enum SchemaError: Swift.Error, Sendable {
  case duplicateProperty(schema: String, property: String, context: GenerationSchema.SchemaError.Context)
  case duplicateType(schema: String?, type: String, context: GenerationSchema.SchemaError.Context)
  case emptyTypeChoices(schema: String, context: GenerationSchema.SchemaError.Context)
  case undefinedReferences(schema: String?, references: [String], context: GenerationSchema.SchemaError.Context)
  public var errorDescription: String? { nil }
  public var recoverySuggestion: String? { nil }
} }
extension GenerationSchema.SchemaError { public struct Context: @unchecked Sendable {
  public var debugDescription: String = ""
  public init(debugDescription: String) { self.debugDescription = debugDescription }
  init() {}
} }
public struct DynamicGenerationSchema: @unchecked Sendable {
  private var _which = ""
  public static var null: DynamicGenerationSchema { var it = DynamicGenerationSchema(); it._which = "null"; return it }
  public init(arrayOf: DynamicGenerationSchema, minimumElements: Int? = nil, maximumElements: Int? = nil) {  }
  public init(name: String, description: String? = nil, properties: [DynamicGenerationSchema.Property]) {  }
  public init(name: String, description: String? = nil, representNilExplicitlyInGeneratedContent: Bool, properties: [DynamicGenerationSchema.Property]) {  }
  public init(referenceTo: String) {  }
  init() {}
}
extension DynamicGenerationSchema { public struct Property: @unchecked Sendable {
  public init(name: String, description: String? = nil, schema: DynamicGenerationSchema, isOptional: Bool) {  }
  init() {}
} }
public struct GeneratedContent: @unchecked Sendable {
  public var kind: GeneratedContent.Kind = .null
  public var jsonString: String = ""
  public var isComplete: Bool = false
  public var id: GenerationID? = nil
  public init(_ a: some ConvertibleToGeneratedContent, id: GenerationID) { self.id = id }
  public init<S>(elements: S, id: GenerationID? = nil) { self.id = id }
  public init(properties: KeyValuePairs<String, any ConvertibleToGeneratedContent>, id: GenerationID? = nil) { self.id = id }
  public init<S>(properties: S, id: GenerationID? = nil, uniquingKeysWith: @escaping (GeneratedContent, GeneratedContent) throws -> some ConvertibleToGeneratedContent) rethrows { self.id = id }
  public init(json: String) throws {  }
  public init(kind: GeneratedContent.Kind, id: GenerationID? = nil) { self.kind = kind; self.id = id }
  public init(_ a: GeneratedContent) throws {  }
  init() {}
  public func value<Value>(_ a: Value.Type) throws -> Value { throw _unavailable() }
}
extension GeneratedContent { public enum Kind: Sendable {
  case array([GeneratedContent])
  case bool(Bool)
  case null
  case number(Double)
  case string(String)
  case structure(properties: [String : GeneratedContent], orderedKeys: [String])
} }
extension GenerationID {
  public init() {  }
}
public protocol ConvertibleToGeneratedContent {
  var generatedContent: GeneratedContent { get }
}
public protocol ConvertibleFromGeneratedContent {
}
extension GeneratedContent { public struct ParsingError: Swift.Error, @unchecked Sendable {
  public var rawContent: String = ""
  public var underlyingError: (any Error)? = nil
  public init(rawContent: String, underlyingError: (any Error)? = nil, debugDescription: String) { self.rawContent = rawContent; self.underlyingError = underlyingError }
  init() {}
} }
public struct Attachment: @unchecked Sendable {
  public init(imageURL: URL, orientation: CGImagePropertyOrientation? = nil) {  }
  init() {}
}
public struct ImageAttachmentContent: @unchecked Sendable {
  init() {}
}
public struct ImageReference: @unchecked Sendable {
  public var attachmentLabel: String = ""
  init() {}
  public func resolved(in a: some Sequence<Transcript.Entry>) -> Transcript.ImageAttachment? { _idle(); return nil }
}
extension ImageReference { public struct PartiallyGenerated: @unchecked Sendable {
  init() {}
} }
extension Tool {
  public func call(arguments: Self.Arguments) async throws -> Self.Output { throw _unavailable() }
  public var name: String { "" }
  public var includesSchemaInInstructions: Bool { false }
}
extension Transcript {
  public init(entries: some Sequence<Transcript.Entry>) {  }
}
extension Transcript { public struct HistoryView: @unchecked Sendable {
  init() {}
  public func append(_ a: Transcript.Entry) { _idle() }
  public func append(contentsOf: some Sequence<Transcript.Entry>) { _idle() }
} }
extension Transcript.HistoryView { public struct Index: @unchecked Sendable {
  init() {}
} }
extension Transcript { public struct Response: @unchecked Sendable {
  public var segments: [Transcript.Segment] = []
  public var assetIDs: [String] = []
  public var metadata: [String : GeneratedContent] = [:]
  public init(id: String, assetIDs: [String], segments: [Transcript.Segment]) { self.assetIDs = assetIDs; self.segments = segments }
  public init(id: String, metadata: [String : any ConvertibleToGeneratedContent], segments: [Transcript.Segment]) { self.segments = segments }
  init() {}
} }
extension Transcript { public struct ToolCalls: @unchecked Sendable {
  public init<S>(id: String, _ b: S) {  }
  init() {}
} }
extension Transcript { public struct ToolOutput: Identifiable, @unchecked Sendable {
  public var id: String = ""
  public var segments: [Transcript.Segment] = []
  public var toolName: String = ""
  public init(id: String, toolName: String, segments: [Transcript.Segment]) { self.id = id; self.toolName = toolName; self.segments = segments }
  init() {}
} }
extension Transcript { public struct Instructions: @unchecked Sendable {
  public var segments: [Transcript.Segment] = []
  public var toolDefinitions: [Transcript.ToolDefinition] = []
  public init(id: String, segments: [Transcript.Segment], toolDefinitions: [Transcript.ToolDefinition]) { self.segments = segments; self.toolDefinitions = toolDefinitions }
  init() {}
} }
extension Transcript { public struct Prompt: Identifiable, @unchecked Sendable {
  public var id: String = ""
  public var responseFormat: Transcript.ResponseFormat? = nil
  public var segments: [Transcript.Segment] = []
  private var _options: GenerationOptions?; public var options: GenerationOptions { get { _options ?? GenerationOptions() } set { _options = newValue } }
  private var _contextOptions: ContextOptions?; public var contextOptions: ContextOptions { get { _contextOptions ?? ContextOptions() } set { _contextOptions = newValue } }
  public var metadata: [String : GeneratedContent] = [:]
  public init(id: String, segments: [Transcript.Segment], options: GenerationOptions, responseFormat: Transcript.ResponseFormat? = nil) { self.id = id; self.segments = segments; self.options = options; self.responseFormat = responseFormat }
  public init(id: String, metadata: [String : any ConvertibleToGeneratedContent], segments: [Transcript.Segment], options: GenerationOptions, responseFormat: Transcript.ResponseFormat? = nil, contextOptions: ContextOptions) { self.id = id; self.segments = segments; self.options = options; self.responseFormat = responseFormat; self.contextOptions = contextOptions }
  init() {}
} }
extension Transcript { public enum Attachment: Sendable {
  case image(Transcript.ImageAttachment)
} }
extension Transcript { public struct ImageAttachment: @unchecked Sendable {
  private var _cgImage: CGImage?; public var cgImage: CGImage { get { _cgImage ?? _missing() } set { _cgImage = newValue } }
  private var _ciImage: CIImage?; public var ciImage: CIImage { get { _ciImage ?? _missing() } set { _ciImage = newValue } }
  private var _orientation: CGImagePropertyOrientation?; public var orientation: CGImagePropertyOrientation { get { _orientation ?? _missing() } set { _orientation = newValue } }
  public var url: URL? = nil
  public init(imageURL: URL, orientation: CGImagePropertyOrientation? = nil) {  }
  init() {}
} }
extension Transcript { public struct ToolDefinition: @unchecked Sendable {
  public var name: String = ""
  private var _parameters: GenerationSchema?; public var parameters: GenerationSchema { get { _parameters ?? GenerationSchema() } set { _parameters = newValue } }
  public init(name: String, description: String, parameters: GenerationSchema) { self.name = name; self.parameters = parameters }
  public init(tool: some Tool) {  }
  init() {}
} }
extension Transcript { public struct Reasoning: @unchecked Sendable {
  public var metadata: [String : GeneratedContent] = [:]
  public var segments: [Transcript.Segment] = []
  public var signature: Data? = nil
  public init(id: String, metadata: [String : any ConvertibleToGeneratedContent], segments: [Transcript.Segment], signature: Data? = nil) { self.segments = segments; self.signature = signature }
  init() {}
} }
extension Transcript { public struct ResponseFormat: @unchecked Sendable {
  public var name: String = ""
  private var _kind: Transcript.ResponseFormat.Kind?; public var kind: Transcript.ResponseFormat.Kind { get { _kind ?? _missing() } set { _kind = newValue } }
  public init(schema: GenerationSchema) {  }
  public init<Content>(type: Content.Type) {  }
  init() {}
} }
extension Transcript.ResponseFormat { public enum Kind: Sendable {
  case schema(GenerationSchema)
} }
extension Transcript { public enum Segment: Sendable {
  case text(Transcript.TextSegment)
  case attachment(Transcript.AttachmentSegment)
} }
extension Transcript { public struct TextSegment: @unchecked Sendable {
  public var content: String = ""
  public init(id: String, content: String) { self.content = content }
  init() {}
} }
extension Transcript { public struct AttachmentSegment: @unchecked Sendable {
  private var _content: Transcript.Attachment?; public var content: Transcript.Attachment { get { _content ?? _missing() } set { _content = newValue } }
  public var label: String? = nil
  public init(id: String, content: Transcript.Attachment, label: String? = nil) { self.content = content; self.label = label }
  init() {}
} }
public protocol LanguageModel {
  var capabilities: LanguageModelCapabilities { get }
  func supportsDataAttachmentType(_ a: UTType) async throws -> Bool
  func supportsDataEntryType(_ a: UTType) async throws -> Bool
  associatedtype Executor
}
extension LanguageModel {
  public func supportsDataAttachmentType(_ a: UTType) async throws -> Bool { throw _unavailable() }
  public func supportsDataEntryType(_ a: UTType) async throws -> Bool { throw _unavailable() }
}
public struct LanguageModelCapabilities: @unchecked Sendable {
  public init(_ a: [LanguageModelCapabilities.Capability]) {  }
  init() {}
  public func contains(_ a: LanguageModelCapabilities.Capability) -> Bool { _idle(); return false }
}
extension LanguageModelCapabilities { public struct Capability: @unchecked Sendable {
  private var _which = ""
  public static var guidedGeneration: LanguageModelCapabilities.Capability { var it = Capability(); it._which = "guidedGeneration"; return it }
  public static var reasoning: LanguageModelCapabilities.Capability { var it = Capability(); it._which = "reasoning"; return it }
  public static var toolCalling: LanguageModelCapabilities.Capability { var it = Capability(); it._which = "toolCalling"; return it }
  public static var vision: LanguageModelCapabilities.Capability { var it = Capability(); it._which = "vision"; return it }
  init() {}
} }
public protocol DataAttachmentRepresentable {
}
public protocol DataEntryRepresentable {
}
public protocol LanguageModelExecutor {
  associatedtype Configuration
  func prewarm(model: Self.Model, transcript: Transcript)
  associatedtype Model
  func respond(to: LanguageModelExecutorGenerationRequest, model: Self.Model, streamingInto: LanguageModelExecutorGenerationChannel) async throws
}
extension LanguageModelExecutor {
  public func prewarm(model: Self.Model, transcript: Transcript) {  }
  public func respond(to: LanguageModelExecutorGenerationRequest, model: Self.Model, streamingInto: LanguageModelExecutorGenerationChannel) async throws { throw _unavailable() }
}
public struct LanguageModelExecutorGenerationRequest: Identifiable, @unchecked Sendable {
  public var id: UUID = UUID()
  public var metadata: [String : GeneratedContent] = [:]
  private var _contextOptions: ContextOptions?; public var contextOptions: ContextOptions { get { _contextOptions ?? ContextOptions() } set { _contextOptions = newValue } }
  public var enabledToolDefinitions: [Transcript.ToolDefinition] = []
  private var _generationOptions: GenerationOptions?; public var generationOptions: GenerationOptions { get { _generationOptions ?? GenerationOptions() } set { _generationOptions = newValue } }
  public var schema: GenerationSchema? = nil
  private var _transcript: Transcript?; public var transcript: Transcript { get { _transcript ?? Transcript() } set { _transcript = newValue } }
  public init(id: UUID, transcript: Transcript, enabledTools: [Transcript.ToolDefinition], schema: GenerationSchema? = nil, generationOptions: GenerationOptions, contextOptions: ContextOptions, metadata: [String : any ConvertibleToGeneratedContent]) { self.id = id; self.transcript = transcript; self.schema = schema; self.generationOptions = generationOptions; self.contextOptions = contextOptions }
  init() {}
}
public struct LanguageModelExecutorGenerationChannel: @unchecked Sendable {
  public init() {  }
  public func send(_ a: LanguageModelExecutorGenerationChannel.Event) async { _idle() }
}
extension LanguageModelExecutorGenerationChannel { public struct Event: @unchecked Sendable {
  init() {}
  public static func response(entryID: String? = nil, action: LanguageModelExecutorGenerationChannel.Response.Action) -> LanguageModelExecutorGenerationChannel.Event { _idle(); return LanguageModelExecutorGenerationChannel.Event() }
  public static func toolCalls(entryID: String? = nil, action: LanguageModelExecutorGenerationChannel.ToolCalls.Action) -> LanguageModelExecutorGenerationChannel.Event { _idle(); return LanguageModelExecutorGenerationChannel.Event() }
  public static func reasoning(entryID: String? = nil, action: LanguageModelExecutorGenerationChannel.Reasoning.Action) -> LanguageModelExecutorGenerationChannel.Event { _idle(); return LanguageModelExecutorGenerationChannel.Event() }
  public static func data(entryID: String? = nil, action: LanguageModelExecutorGenerationChannel.DataEntry.Action) -> LanguageModelExecutorGenerationChannel.Event { _idle(); return LanguageModelExecutorGenerationChannel.Event() }
} }
extension LanguageModelExecutorGenerationChannel { public struct Metadata: @unchecked Sendable {
  public var values: [String : GeneratedContent] = [:]
  init() {}
} }
extension LanguageModelExecutorGenerationChannel { public struct Reasoning: @unchecked Sendable {
  private var _action: LanguageModelExecutorGenerationChannel.Reasoning.Action?; public var action: LanguageModelExecutorGenerationChannel.Reasoning.Action { get { _action ?? LanguageModelExecutorGenerationChannel.Reasoning.Action() } set { _action = newValue } }
  public var entryID: String? = nil
  init() {}
} }
extension LanguageModelExecutorGenerationChannel.Reasoning { public struct Action: @unchecked Sendable {
  init() {}
  public static func appendText(_ a: String, segmentID: String? = nil, tokenCount: Int) -> LanguageModelExecutorGenerationChannel.Reasoning.Action { _idle(); return LanguageModelExecutorGenerationChannel.Reasoning.Action() }
  public static func replaceTextSegment(_ a: String, segmentID: String? = nil, tokenCount: Int) -> LanguageModelExecutorGenerationChannel.Reasoning.Action { _idle(); return LanguageModelExecutorGenerationChannel.Reasoning.Action() }
  public static func updateMetadata(_ a: [String : any ConvertibleToGeneratedContent]) -> LanguageModelExecutorGenerationChannel.Reasoning.Action { _idle(); return LanguageModelExecutorGenerationChannel.Reasoning.Action() }
  public static func updateSignature(_ a: Data, tokenCount: Int) -> LanguageModelExecutorGenerationChannel.Reasoning.Action { _idle(); return LanguageModelExecutorGenerationChannel.Reasoning.Action() }
  public static func updateUsage(input: LanguageModelExecutorGenerationChannel.Usage.Input, output: LanguageModelExecutorGenerationChannel.Usage.Output, metadata: [String : any ConvertibleToGeneratedContent]) -> LanguageModelExecutorGenerationChannel.Reasoning.Action { _idle(); return LanguageModelExecutorGenerationChannel.Reasoning.Action() }
} }
extension LanguageModelExecutorGenerationChannel { public struct ReasoningSignature: @unchecked Sendable {
  public var signature: Data = Data()
  public var tokenCount: Int = 0
  init() {}
} }
extension LanguageModelExecutorGenerationChannel { public struct TextFragment: @unchecked Sendable {
  public var content: String = ""
  public var tokenCount: Int = 0
  public var segmentID: String? = nil
  init() {}
} }
extension LanguageModelExecutorGenerationChannel { public struct TextSegmentReplacement: @unchecked Sendable {
  public var content: String = ""
  public var tokenCount: Int = 0
  public var segmentID: String? = nil
  init() {}
} }
extension LanguageModelExecutorGenerationChannel { public struct Response: @unchecked Sendable {
  private var _action: LanguageModelExecutorGenerationChannel.Response.Action?; public var action: LanguageModelExecutorGenerationChannel.Response.Action { get { _action ?? LanguageModelExecutorGenerationChannel.Response.Action() } set { _action = newValue } }
  public var entryID: String? = nil
  init() {}
} }
extension LanguageModelExecutorGenerationChannel.Response { public struct Action: @unchecked Sendable {
  init() {}
  public static func addAttachmentSegment(_ a: Transcript.AttachmentSegment) -> LanguageModelExecutorGenerationChannel.Response.Action { _idle(); return LanguageModelExecutorGenerationChannel.Response.Action() }
  public static func appendText(_ a: String, segmentID: String? = nil, tokenCount: Int) -> LanguageModelExecutorGenerationChannel.Response.Action { _idle(); return LanguageModelExecutorGenerationChannel.Response.Action() }
  public static func removeAttachmentSegment(id: String) -> LanguageModelExecutorGenerationChannel.Response.Action { _idle(); return LanguageModelExecutorGenerationChannel.Response.Action() }
  public static func replaceTextSegment(_ a: String, segmentID: String? = nil, tokenCount: Int) -> LanguageModelExecutorGenerationChannel.Response.Action { _idle(); return LanguageModelExecutorGenerationChannel.Response.Action() }
  public static func updateMetadata(_ a: [String : any ConvertibleToGeneratedContent]) -> LanguageModelExecutorGenerationChannel.Response.Action { _idle(); return LanguageModelExecutorGenerationChannel.Response.Action() }
  public static func updateUsage(input: LanguageModelExecutorGenerationChannel.Usage.Input, output: LanguageModelExecutorGenerationChannel.Usage.Output, metadata: [String : any ConvertibleToGeneratedContent]) -> LanguageModelExecutorGenerationChannel.Response.Action { _idle(); return LanguageModelExecutorGenerationChannel.Response.Action() }
} }
extension LanguageModelExecutorGenerationChannel { public struct ToolCalls: @unchecked Sendable {
  private var _action: LanguageModelExecutorGenerationChannel.ToolCalls.Action?; public var action: LanguageModelExecutorGenerationChannel.ToolCalls.Action { get { _action ?? LanguageModelExecutorGenerationChannel.ToolCalls.Action() } set { _action = newValue } }
  public var entryID: String? = nil
  init() {}
} }
extension LanguageModelExecutorGenerationChannel.ToolCalls { public struct Action: @unchecked Sendable {
  init() {}
  public static func toolCall(id: String, name: String, action: LanguageModelExecutorGenerationChannel.ToolCalls.ToolCall.Action) -> LanguageModelExecutorGenerationChannel.ToolCalls.Action { _idle(); return LanguageModelExecutorGenerationChannel.ToolCalls.Action() }
  public static func removeToolCall(id: String) -> LanguageModelExecutorGenerationChannel.ToolCalls.Action { _idle(); return LanguageModelExecutorGenerationChannel.ToolCalls.Action() }
  public static func updateMetadata(_ a: [String : any ConvertibleToGeneratedContent]) -> LanguageModelExecutorGenerationChannel.ToolCalls.Action { _idle(); return LanguageModelExecutorGenerationChannel.ToolCalls.Action() }
  public static func updateUsage(input: LanguageModelExecutorGenerationChannel.Usage.Input, output: LanguageModelExecutorGenerationChannel.Usage.Output, metadata: [String : any ConvertibleToGeneratedContent]) -> LanguageModelExecutorGenerationChannel.ToolCalls.Action { _idle(); return LanguageModelExecutorGenerationChannel.ToolCalls.Action() }
} }
extension LanguageModelExecutorGenerationChannel.ToolCalls { public struct ToolCall: Identifiable, @unchecked Sendable {
  private var _action: LanguageModelExecutorGenerationChannel.ToolCalls.ToolCall.Action?; public var action: LanguageModelExecutorGenerationChannel.ToolCalls.ToolCall.Action { get { _action ?? LanguageModelExecutorGenerationChannel.ToolCalls.ToolCall.Action() } set { _action = newValue } }
  public var id: String = ""
  public var name: String = ""
  init() {}
} }
extension LanguageModelExecutorGenerationChannel.ToolCalls.ToolCall { public struct Action: @unchecked Sendable {
  init() {}
  public static func appendArguments(_ a: String, tokenCount: Int) -> LanguageModelExecutorGenerationChannel.ToolCalls.ToolCall.Action { _idle(); return LanguageModelExecutorGenerationChannel.ToolCalls.ToolCall.Action() }
  public static func updateMetadata(_ a: [String : any ConvertibleToGeneratedContent]) -> LanguageModelExecutorGenerationChannel.ToolCalls.ToolCall.Action { _idle(); return LanguageModelExecutorGenerationChannel.ToolCalls.ToolCall.Action() }
} }
extension LanguageModelExecutorGenerationChannel.ToolCalls.ToolCall { public struct ArgumentsFragment: @unchecked Sendable {
  public var content: String = ""
  public var tokenCount: Int = 0
  init() {}
} }
extension LanguageModelExecutorGenerationChannel { public struct Usage: @unchecked Sendable {
  private var _input: LanguageModelExecutorGenerationChannel.Usage.Input?; public var input: LanguageModelExecutorGenerationChannel.Usage.Input { get { _input ?? LanguageModelExecutorGenerationChannel.Usage.Input() } set { _input = newValue } }
  private var _output: LanguageModelExecutorGenerationChannel.Usage.Output?; public var output: LanguageModelExecutorGenerationChannel.Usage.Output { get { _output ?? LanguageModelExecutorGenerationChannel.Usage.Output() } set { _output = newValue } }
  public var metadata: [String : GeneratedContent] = [:]
  public init(input: LanguageModelExecutorGenerationChannel.Usage.Input, output: LanguageModelExecutorGenerationChannel.Usage.Output, metadata: [String : any ConvertibleToGeneratedContent]) { self.input = input; self.output = output }
  init() {}
} }
extension LanguageModelExecutorGenerationChannel.Usage { public struct Input: @unchecked Sendable {
  public var totalTokenCount: Int = 0
  public var cachedTokenCount: Int = 0
  public init(totalTokenCount: Int, cachedTokenCount: Int) { self.totalTokenCount = totalTokenCount; self.cachedTokenCount = cachedTokenCount }
  init() {}
} }
extension LanguageModelExecutorGenerationChannel.Usage { public struct Output: @unchecked Sendable {
  public var totalTokenCount: Int = 0
  public var reasoningTokenCount: Int = 0
  public init(totalTokenCount: Int, reasoningTokenCount: Int) { self.totalTokenCount = totalTokenCount; self.reasoningTokenCount = reasoningTokenCount }
  init() {}
} }
extension LanguageModelExecutorGenerationChannel { public struct DataEntry: @unchecked Sendable {
  private var _action: LanguageModelExecutorGenerationChannel.DataEntry.Action?; public var action: LanguageModelExecutorGenerationChannel.DataEntry.Action { get { _action ?? LanguageModelExecutorGenerationChannel.DataEntry.Action() } set { _action = newValue } }
  public var entryID: String? = nil
  init() {}
} }
extension LanguageModelExecutorGenerationChannel.DataEntry { public struct Action: @unchecked Sendable {
  init() {}
  public static func update(contentType: UTType, content: Data, metadata: GeneratedContent) -> LanguageModelExecutorGenerationChannel.DataEntry.Action { _idle(); return LanguageModelExecutorGenerationChannel.DataEntry.Action() }
} }
extension LanguageModelExecutorGenerationChannel { public struct AsyncIterator: @unchecked Sendable {
  init() {}
} }
public enum LanguageModelError: Swift.Error, Sendable {
  case guardrailViolation(LanguageModelError.GuardrailViolation)
  case contextSizeExceeded(LanguageModelError.ContextSizeExceeded)
  case rateLimited(LanguageModelError.RateLimited)
  case refusal(LanguageModelError.Refusal)
  case timeout(LanguageModelError.Timeout)
  case unsupportedCapability(LanguageModelError.UnsupportedCapability)
  case unsupportedTranscriptContent(LanguageModelError.UnsupportedTranscriptContent)
  case unsupportedGenerationGuide(LanguageModelError.UnsupportedGenerationGuide)
  case unsupportedLanguageOrLocale(LanguageModelError.UnsupportedLanguageOrLocale)
}
extension LanguageModelError { public struct ContextSizeExceeded: @unchecked Sendable {
  public var metadata: [String : any Sendable] = [:]
  public var tokenCount: Int = 0
  public var contextSize: Int = 0
  public init(contextSize: Int, tokenCount: Int, debugDescription: String, metadata: [String : any Sendable]) { self.contextSize = contextSize; self.tokenCount = tokenCount; self.metadata = metadata }
  init() {}
} }
extension LanguageModelError { public struct RateLimited: @unchecked Sendable {
  public var metadata: [String : any Sendable] = [:]
  public var resetDate: Date? = nil
  public init(resetDate: Date? = nil, debugDescription: String, metadata: [String : any Sendable]) { self.resetDate = resetDate; self.metadata = metadata }
  init() {}
} }
extension LanguageModelError { public struct Refusal: @unchecked Sendable {
  public var metadata: [String : any Sendable] = [:]
  public init(explanation: String, debugDescription: String, metadata: [String : any Sendable]) { self.metadata = metadata }
  init() {}
} }
extension LanguageModelError { public struct Timeout: @unchecked Sendable {
  public var metadata: [String : any Sendable] = [:]
  public init(debugDescription: String, metadata: [String : any Sendable]) { self.metadata = metadata }
  init() {}
} }
extension LanguageModelError { public struct GuardrailViolation: @unchecked Sendable {
  public var metadata: [String : any Sendable] = [:]
  public init(debugDescription: String, metadata: [String : any Sendable]) { self.metadata = metadata }
  init() {}
} }
extension LanguageModelError { public struct UnsupportedCapability: @unchecked Sendable {
  public var metadata: [String : any Sendable] = [:]
  private var _capability: LanguageModelCapabilities.Capability?; public var capability: LanguageModelCapabilities.Capability { get { _capability ?? LanguageModelCapabilities.Capability() } set { _capability = newValue } }
  public init(capability: LanguageModelCapabilities.Capability, debugDescription: String, metadata: [String : any Sendable]) { self.capability = capability; self.metadata = metadata }
  init() {}
} }
extension LanguageModelError { public struct UnsupportedTranscriptContent: @unchecked Sendable {
  public var metadata: [String : any Sendable] = [:]
  public var unsupportedContent: [Transcript.Entry] = []
  public init(unsupportedContent: [Transcript.Entry], debugDescription: String, metadata: [String : any Sendable]) { self.unsupportedContent = unsupportedContent; self.metadata = metadata }
  init() {}
} }
extension LanguageModelError { public struct UnsupportedGenerationGuide: @unchecked Sendable {
  public var metadata: [String : any Sendable] = [:]
  public var schemaName: String? = nil
  public init(schemaName: String? = nil, debugDescription: String, metadata: [String : any Sendable]) { self.schemaName = schemaName; self.metadata = metadata }
  init() {}
} }
extension LanguageModelError { public struct UnsupportedLanguageOrLocale: @unchecked Sendable {
  public var metadata: [String : any Sendable] = [:]
  private var _languageCode: Locale.LanguageCode?; public var languageCode: Locale.LanguageCode { get { _languageCode ?? _missing() } set { _languageCode = newValue } }
  public init(languageCode: Locale.LanguageCode, debugDescription: String, metadata: [String : any Sendable]) { self.languageCode = languageCode; self.metadata = metadata }
  init() {}
} }
