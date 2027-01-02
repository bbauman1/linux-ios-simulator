import Foundation

// Translating between languages on the device. There are no language models here, so every pair of languages is
// unsupported and sessions throw. Apps then take the path that they have for that.

public struct TranslationError: LocalizedError, Sendable {
  private enum Cause { case unsupportedSource, unsupportedTarget, unsupportedPair, notInstalled, alreadyCancelled, unknownLanguage, nothing, inside }
  private let cause: Cause
  public static let unsupportedSourceLanguage = Self(cause: .unsupportedSource), unsupportedTargetLanguage = Self(cause: .unsupportedTarget), unsupportedLanguagePairing = Self(cause: .unsupportedPair)
  public static let notInstalled = Self(cause: .notInstalled), alreadyCancelled = Self(cause: .alreadyCancelled), unableToIdentifyLanguage = Self(cause: .unknownLanguage), nothingToTranslate = Self(cause: .nothing), internalError = Self(cause: .inside)
  public static func ~= (pattern: Self, error: any Error) -> Bool { (error as? Self)?.cause == pattern.cause }
  public var errorDescription: String? {
    switch cause {
    case .unsupportedSource: "The source language isn't supported."
    case .unsupportedTarget: "The target language isn't supported."
    case .unsupportedPair: "Translation between these languages isn't supported."
    case .notInstalled: "The languages aren't installed."
    case .alreadyCancelled: "The session was cancelled."
    case .unknownLanguage: "The language of the text couldn't be identified."
    case .nothing: "There is no text to translate."
    case .inside: "Translation failed."
    }
  }
  public var failureReason: String? { errorDescription }
}

public final class LanguageAvailability: Sendable {
  public enum Status: Hashable, Sendable { case installed, supported, unsupported }
  public init() {}
  public var supportedLanguages: [Locale.Language] { get async { [] } }
  public func status(from source: Locale.Language, to target: Locale.Language?) async -> Status { .unsupported }
  public func status(for text: String, to target: Locale.Language?) async throws -> Status {
    guard text.contains(where: \.isLetter) else { throw TranslationError.unableToIdentifyLanguage }
    return .unsupported
  }
}

public final class TranslationSession: @unchecked Sendable {
  public struct Configuration: Equatable, Sendable {
    public var source: Locale.Language?, target: Locale.Language?
    /// Counts up so that the same languages are translated again.
    public private(set) var version = 0
    public init(source: Locale.Language? = nil, target: Locale.Language? = nil) { (self.source, self.target) = (source, target) }
    public mutating func invalidate() { version += 1 }
  }
  public struct Request: Equatable, Sendable {
    public var sourceText: String, clientIdentifier: String?
    public init(sourceText: String, clientIdentifier: String? = nil) { (self.sourceText, self.clientIdentifier) = (sourceText, clientIdentifier) }
  }
  public struct Response: Equatable, Sendable {
    public let sourceLanguage: Locale.Language, targetLanguage: Locale.Language, sourceText: String, targetText: String, clientIdentifier: String?
  }
  /// Comes in as the answers are ready.
  public struct BatchResponse: AsyncSequence, Sendable {
    public typealias Element = Response
    let error: TranslationError
    public struct AsyncIterator: AsyncIteratorProtocol {
      let error: TranslationError
      public mutating func next() async throws -> Response? { throw error }
    }
    public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(error: error) }
  }
  public let sourceLanguage: Locale.Language?, targetLanguage: Locale.Language?
  private let lock = NSLock()
  private var isCancelled = false
  public init(installedSource: Locale.Language, target: Locale.Language?) { (sourceLanguage, targetLanguage) = (installedSource, target) }
  /// For `translationTask`.
  public init(_configuration: Configuration) { (sourceLanguage, targetLanguage) = (_configuration.source, _configuration.target) }
  public var isReady: Bool { get async { false } }
  public var canRequestDownloads: Bool { false }
  public func cancel() { lock.withLock { isCancelled = true } }
  private func failure(_ texts: [String]) -> TranslationError {
    if lock.withLock({ isCancelled }) { return .alreadyCancelled }
    return texts.contains { $0.contains { !$0.isWhitespace } } ? .unsupportedLanguagePairing : .nothingToTranslate
  }
  public func prepareTranslation() async throws { throw failure(["text"]) }
  public func translate(_ string: String) async throws -> Response { throw failure([string]) }
  public func translations(from batch: [Request]) async throws -> [Response] { throw failure(batch.map(\.sourceText)) }
  public func translate(batch: [Request]) -> BatchResponse { BatchResponse(error: failure(batch.map(\.sourceText))) }
}
extension TranslationSession {
  /// Which model an app would rather have. There is none here.
  public struct Strategy: Equatable, Sendable { let name: String; public static let highFidelity = Self(name: "highFidelity"), lowLatency = Self(name: "lowLatency") }
}
