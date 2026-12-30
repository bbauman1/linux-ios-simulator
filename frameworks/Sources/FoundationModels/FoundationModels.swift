@_exported import Foundation
@_exported import Observation

// There is no language model here. SystemLanguageModel says so, as on a device without Apple Intelligence, and a session throws when it is asked something.

@Observable public final class SystemLanguageModel: @unchecked Sendable {
  public struct UseCase: Equatable, Sendable { let name: String; public static let general = Self(name: "general"), contentTagging = Self(name: "contentTagging") }
  public struct Guardrails: Sendable { let name: String; public static let `default` = Self(name: "default"), permissiveContentTransformations = Self(name: "permissiveContentTransformations") }
  public struct Adapter: Sendable { public init(name: String) throws { throw LanguageModelSession.GenerationError.assetsUnavailable(.init(debugDescription: "There are no adapters")) } }
  @frozen public enum Availability: Equatable, Sendable {
    public enum UnavailableReason: Equatable, Sendable { case deviceNotEligible, appleIntelligenceNotEnabled, modelNotReady }
    case available, unavailable(UnavailableReason)
  }
  public static let `default` = SystemLanguageModel()
  public convenience init(useCase: UseCase = .general, guardrails: Guardrails = .default) { self.init() }
  public convenience init(adapter: Adapter, guardrails: Guardrails = .default) { self.init() }
  private init() {}
  public var availability: Availability { .unavailable(.deviceNotEligible) }
  public var isAvailable: Bool { false }
  public var supportedLanguages: Set<Locale.Language> { [] }
  public func supportsLocale(_ locale: Locale = .current) -> Bool { false }
  public var contextSize: Int { 4096 }
}

public protocol PromptRepresentable { @PromptBuilder var promptRepresentation: Prompt { get } }
public protocol InstructionsRepresentable { @InstructionsBuilder var instructionsRepresentation: Instructions { get } }
public struct Prompt: PromptRepresentable, Sendable {
  let text: String
  public init(_ content: some PromptRepresentable) { self = content.promptRepresentation }
  public init(@PromptBuilder _ content: () throws -> Prompt) rethrows { self = try content() }
  init(text: String) { self.text = text }
  public var promptRepresentation: Prompt { return self }  // `return` keeps the builder out
}
public struct Instructions: InstructionsRepresentable, Sendable {
  let text: String
  public init(_ content: some InstructionsRepresentable) { self = content.instructionsRepresentation }
  public init(@InstructionsBuilder _ content: () throws -> Instructions) rethrows { self = try content() }
  init(text: String) { self.text = text }
  public var instructionsRepresentation: Instructions { return self }
}
extension String: PromptRepresentable, InstructionsRepresentable {
  public var promptRepresentation: Prompt { return Prompt(text: self) }
  public var instructionsRepresentation: Instructions { return Instructions(text: self) }
}
extension Array: PromptRepresentable where Element: PromptRepresentable { public var promptRepresentation: Prompt { return Prompt(text: map(\.promptRepresentation.text).joined(separator: "\n")) } }
extension Array: InstructionsRepresentable where Element: InstructionsRepresentable { public var instructionsRepresentation: Instructions { return Instructions(text: map(\.instructionsRepresentation.text).joined(separator: "\n")) } }
@resultBuilder public struct PromptBuilder {
  public static func buildExpression(_ one: some PromptRepresentable) -> Prompt { one.promptRepresentation }
  public static func buildBlock(_ parts: Prompt...) -> Prompt { buildArray(parts) }
  public static func buildArray(_ parts: [Prompt]) -> Prompt { Prompt(text: parts.map(\.text).filter { !$0.isEmpty }.joined(separator: "\n")) }
  public static func buildOptional(_ part: Prompt?) -> Prompt { part ?? Prompt(text: "") }
  public static func buildEither(first: Prompt) -> Prompt { first }
  public static func buildEither(second: Prompt) -> Prompt { second }
}
@resultBuilder public struct InstructionsBuilder {
  public static func buildExpression(_ one: some InstructionsRepresentable) -> Instructions { one.instructionsRepresentation }
  public static func buildBlock(_ parts: Instructions...) -> Instructions { buildArray(parts) }
  public static func buildArray(_ parts: [Instructions]) -> Instructions { Instructions(text: parts.map(\.text).filter { !$0.isEmpty }.joined(separator: "\n")) }
  public static func buildOptional(_ part: Instructions?) -> Instructions { part ?? Instructions(text: "") }
  public static func buildEither(first: Instructions) -> Instructions { first }
  public static func buildEither(second: Instructions) -> Instructions { second }
}

/// What a model could write.
public protocol Generable: Sendable { associatedtype PartiallyGenerated: Sendable = Self }
extension Optional: Generable where Wrapped: Generable { public typealias PartiallyGenerated = Wrapped.PartiallyGenerated }
extension String: Generable {}
extension Bool: Generable {}
extension Int: Generable {}
extension Double: Generable {}
extension Float: Generable {}
extension Decimal: Generable {}
extension Array: Generable where Element: Generable { public typealias PartiallyGenerated = [Element.PartiallyGenerated] }

@attached(extension, conformances: Generable) @attached(member, names: named(PartiallyGenerated)) public macro Generable(description: String? = nil) = #externalMacro(module: "FoundationModelsMacros", type: "GenerableMacro")
@attached(peer) public macro Guide(description: String) = #externalMacro(module: "FoundationModelsMacros", type: "GuideMacro")
@attached(peer) public macro Guide<T: Generable>(description: String? = nil, _ guides: GenerationGuide<T>...) = #externalMacro(module: "FoundationModelsMacros", type: "GuideMacro")
@attached(peer) public macro Guide<Output>(description: String? = nil, _ guides: Regex<Output>) = #externalMacro(module: "FoundationModelsMacros", type: "GuideMacro")
public struct GenerationID: Hashable, Sendable { private let id = UUID(); public init() {} }
/// A limit on what the model writes. Nothing reads it here.
public struct GenerationGuide<Value>: Sendable { init() {} }
extension GenerationGuide where Value == String {
  public static func constant(_ value: String) -> Self { Self() }
  public static func anyOf(_ values: [String]) -> Self { Self() }
  public static func pattern<Output>(_ regex: Regex<Output>) -> Self { Self() }
}
extension GenerationGuide where Value: Numeric & Comparable {
  public static func minimum(_ value: Value) -> Self { Self() }
  public static func maximum(_ value: Value) -> Self { Self() }
  public static func range(_ range: ClosedRange<Value>) -> Self { Self() }
}
extension Never: Generable {}
/// For `@Guide`, which doesn't say what the array holds.
extension GenerationGuide where Value == [Never] {
  public static func minimumCount(_ count: Int) -> Self { Self() }
  public static func maximumCount(_ count: Int) -> Self { Self() }
  public static func count(_ count: Int) -> Self { Self() }
  public static func count(_ range: ClosedRange<Int>) -> Self { Self() }
}
extension GenerationGuide {
  public static func minimumCount<Element>(_ count: Int) -> Self where Value == [Element] { Self() }
  public static func maximumCount<Element>(_ count: Int) -> Self where Value == [Element] { Self() }
  public static func count<Element>(_ count: Int) -> Self where Value == [Element] { Self() }
  public static func count<Element>(_ range: ClosedRange<Int>) -> Self where Value == [Element] { Self() }
  public static func element<Element>(_ guide: GenerationGuide<Element>) -> Self where Value == [Element] { Self() }
}

public struct GenerationOptions: Equatable, Sendable {
  public struct SamplingMode: Equatable, Sendable {
    let name: String, count: Int?, threshold: Double?, seed: UInt64?
    public static let greedy = Self(name: "greedy", count: nil, threshold: nil, seed: nil)
    public static func random(top k: Int, seed: UInt64? = nil) -> Self { Self(name: "random", count: k, threshold: nil, seed: seed) }
    public static func random(probabilityThreshold: Double, seed: UInt64? = nil) -> Self { Self(name: "random", count: nil, threshold: probabilityThreshold, seed: seed) }
  }
  public var sampling: SamplingMode?, temperature: Double?, maximumResponseTokens: Int?
  public init(sampling: SamplingMode? = nil, temperature: Double? = nil, maximumResponseTokens: Int? = nil) { self.sampling = sampling; self.temperature = temperature; self.maximumResponseTokens = maximumResponseTokens }
}

public protocol Tool<Arguments, Output>: Sendable {
  associatedtype Output: PromptRepresentable
  associatedtype Arguments
  var name: String { get }
  var description: String { get }
  var includesSchemaInInstructions: Bool { get }
  func call(arguments: Arguments) async throws -> Output
}
extension Tool {
  public var name: String { String(describing: Self.self) }
  public var includesSchemaInInstructions: Bool { true }
}

public struct Transcript: Sendable, Equatable, RandomAccessCollection {
  public enum Entry: Sendable, Identifiable, Equatable {
    case instructions(Text), prompt(Text), response(Text)
    public var id: String { switch self { case .instructions(let text), .prompt(let text), .response(let text): text.id } }
  }
  /// One piece of text in a transcript.
  public struct Text: Sendable, Identifiable, Equatable { public var id = UUID().uuidString, content: String }
  var entries: [Entry]
  public init(entries: some Sequence<Entry> = []) { self.entries = Array(entries) }
  public var startIndex: Int { 0 }
  public var endIndex: Int { entries.count }
  public subscript(index: Int) -> Entry { entries[index] }
}

@Observable public final class LanguageModelSession: @unchecked Sendable {
  public enum GenerationError: LocalizedError {
    public struct Context: Sendable { public let debugDescription: String; public init(debugDescription: String) { self.debugDescription = debugDescription } }
    public struct Refusal: Sendable { public init(transcriptEntries: [Transcript.Entry]) {} }
    case exceededContextWindowSize(Context), assetsUnavailable(Context), guardrailViolation(Context), unsupportedGuide(Context), unsupportedLanguageOrLocale(Context), decodingFailure(Context), rateLimited(Context)
    case concurrentRequests(Context), refusal(Refusal, Context)
    private var context: Context {
      switch self {
      case .exceededContextWindowSize(let context), .assetsUnavailable(let context), .guardrailViolation(let context), .unsupportedGuide(let context), .unsupportedLanguageOrLocale(let context), .decodingFailure(let context),
        .rateLimited(let context), .concurrentRequests(let context), .refusal(_, let context): context
      }
    }
    public var errorDescription: String? { context.debugDescription }
  }
  public struct ToolCallError: LocalizedError {
    public var tool: any Tool, underlyingError: any Swift.Error
    public init(tool: any Tool, underlyingError: any Swift.Error) { self.tool = tool; self.underlyingError = underlyingError }
    public var errorDescription: String? { underlyingError.localizedDescription }
  }
  public struct Response<Content: Generable>: Sendable { public let content: Content, transcriptEntries: ArraySlice<Transcript.Entry> }
  public struct ResponseStream<Content: Generable>: AsyncSequence, Sendable {
    public struct Snapshot: Sendable { public var content: Content.PartiallyGenerated }
    public struct AsyncIterator: AsyncIteratorProtocol {
      public mutating func next(isolation actor: isolated (any Actor)?) async throws -> Snapshot? { throw missing }
      public mutating func next() async throws -> Snapshot? { throw missing }
    }
    public typealias Element = Snapshot
    public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
    public nonisolated(nonsending) func collect() async throws -> Response<Content> { throw missing }
  }
  fileprivate static var missing: GenerationError { .assetsUnavailable(.init(debugDescription: "There is no language model on this device")) }

  public private(set) var transcript = Transcript()
  public var isResponding: Bool { false }
  public convenience init(model: SystemLanguageModel = .default, tools: [any Tool] = [], @InstructionsBuilder instructions: () throws -> Instructions) rethrows { self.init(model: model, tools: tools, instructions: try instructions()) }
  public convenience init(model: SystemLanguageModel = .default, tools: [any Tool] = [], instructions: String) { self.init(model: model, tools: tools, instructions: Instructions(instructions)) }
  public init(model: SystemLanguageModel = .default, tools: [any Tool] = [], instructions: Instructions? = nil) { if let instructions { transcript = Transcript(entries: [.instructions(.init(content: instructions.text))]) } }
  public init(model: SystemLanguageModel = .default, tools: [any Tool] = [], transcript: Transcript) { self.transcript = transcript }
  public func prewarm(promptPrefix: Prompt? = nil) {}

  @discardableResult public nonisolated(nonsending) func respond(to prompt: Prompt, options: GenerationOptions = .init()) async throws -> Response<String> { throw Self.missing }
  @discardableResult public nonisolated(nonsending) func respond(to prompt: String, options: GenerationOptions = .init()) async throws -> Response<String> { throw Self.missing }
  @discardableResult public nonisolated(nonsending) func respond(options: GenerationOptions = .init(), @PromptBuilder prompt: () throws -> Prompt) async throws -> Response<String> { _ = try prompt(); throw Self.missing }
  @discardableResult public nonisolated(nonsending) func respond<Content: Generable>(to prompt: Prompt, generating type: Content.Type = Content.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) async throws -> Response<Content> { throw Self.missing }
  @discardableResult public nonisolated(nonsending) func respond<Content: Generable>(to prompt: String, generating type: Content.Type = Content.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) async throws -> Response<Content> { throw Self.missing }
  @discardableResult public nonisolated(nonsending) func respond<Content: Generable>(generating type: Content.Type = Content.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init(), @PromptBuilder prompt: () throws -> Prompt) async throws -> Response<Content> { _ = try prompt(); throw Self.missing }
  public func streamResponse<Content: Generable>(generating type: Content.Type = Content.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init(), @PromptBuilder prompt: () throws -> Prompt) rethrows -> ResponseStream<Content> { _ = try prompt(); return .init() }
  public func streamResponse(to prompt: Prompt, options: GenerationOptions = .init()) -> ResponseStream<String> { .init() }
  public func streamResponse(to prompt: String, options: GenerationOptions = .init()) -> ResponseStream<String> { .init() }
  public func streamResponse(options: GenerationOptions = .init(), @PromptBuilder prompt: () throws -> Prompt) rethrows -> ResponseStream<String> { _ = try prompt(); return .init() }
  public func streamResponse<Content: Generable>(to prompt: Prompt, generating type: Content.Type = Content.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) -> ResponseStream<Content> { .init() }
  public func streamResponse<Content: Generable>(to prompt: String, generating type: Content.Type = Content.self, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) -> ResponseStream<Content> { .init() }
}
private var missing: LanguageModelSession.GenerationError { LanguageModelSession.missing }
