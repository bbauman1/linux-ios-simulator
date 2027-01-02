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

open class PrivateCloudComputeLanguageModel: NSObject, @unchecked Sendable {
  open var isAvailable: Bool { Source.current.exists }
  open var availability: PrivateCloudComputeLanguageModel.Availability { isAvailable ? .available : .unavailable(.deviceNotEligible) }
  private var _quotaUsage: PrivateCloudComputeLanguageModel.QuotaUsage?; open var quotaUsage: PrivateCloudComputeLanguageModel.QuotaUsage { get { if let it = _quotaUsage { return it }; let it: PrivateCloudComputeLanguageModel.QuotaUsage = PrivateCloudComputeLanguageModel.QuotaUsage(); _quotaUsage = it; return it } set { _quotaUsage = newValue } }
  open var contextSize: Int { 32768 }
  open var supportedLanguages: Set<Locale.Language> { SystemLanguageModel.default.supportedLanguages }
  open func supportsLocale(_ a: Locale) async throws -> Bool { SystemLanguageModel.default.supportsLocale(a) }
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
  private var _status: PrivateCloudComputeLanguageModel.QuotaUsage.Status?; public var status: PrivateCloudComputeLanguageModel.QuotaUsage.Status { get { _status ?? .belowLimit(.init()) } set { _status = newValue } }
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
public struct ImageReference: @unchecked Sendable {
  public var attachmentLabel: String = ""
  init() {}
  public func resolved(in a: some Sequence<Transcript.Entry>) -> Transcript.ImageAttachment? { _idle(); return nil }
}
extension ImageReference { public struct PartiallyGenerated: @unchecked Sendable {
  init() {}
} }
