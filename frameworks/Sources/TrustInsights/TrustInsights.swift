// The names of Apple's TrustInsights, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("TrustInsights: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension InsightEvaluator { public enum AuthorizationStatus: Sendable {
  case authorized
  case denied
  case deniedRequestable
  case notDetermined
  case unavailable
} }
open class InsightEvaluator: NSObject, @unchecked Sendable {
}
extension InsightEvaluator { public struct InsightContext: @unchecked Sendable {
  public var operationCategory: InsightEvaluator.OperationCategory = .account
  public var requestID: String? = nil
  init() {}
} }
extension InsightEvaluator { public struct InsightRequest: @unchecked Sendable {
  public var insightTypeIdentifier: String = ""
  public var modelVersion: InsightEvaluator.ModelVersion = .current
  public var schemaVersionNumber: Int = 0
  init() {}
} }
extension InsightEvaluator { public protocol InsightRequestProtocol {
  associatedtype InsightType
} }
extension InsightEvaluator { public enum EvaluationError: Swift.Error, Sendable, Codable, LocalizedError {
  case contextInvalid(String)
  case denied
  case localError
  case notAvailable
  case rateLimitExceeded
  case serverError
  case payloadSecurityError
} }
extension InsightEvaluator { public enum ModelVersion: Sendable, Codable {
  case current
  case specific(versionNumber: String)
} }
extension InsightEvaluator { public enum OperationCategory: Sendable, Codable {
  case account
  case communication
  case other
  case payment
  case resourceUse
} }
open class InsightEvaluation: NSObject, @unchecked Sendable {
  open var additionalInfo: [String : String] = [:]
  open var generationTimestamp: Date = Date(timeIntervalSince1970: 0)
  open var requestID: String? = nil
  open var serverTimestamp: Date = Date(timeIntervalSince1970: 0)
  open var signedPayload: Data = Data()
  open var eventID: String = ""
  open func reportConsumption(_ a: InsightEvaluationConsumptionStatus, insightIDsUsed: [String]) {  }
  open func reportConsumption(_ a: InsightEvaluationConsumptionStatus, insightsUsed: [any TrustInsight]) {  }
}
public protocol TrustInsight {
  associatedtype SchemaVersion
  associatedtype Value
  var insightID: String { get }
  var isUsingCurrentModel: Bool { get }
  var modelVersion: String? { get }
  var newestModelVersion: String? { get }
  var outcome: Result<Self.Value, InsightError> { get }
  static var typeIdentifier: String { get }
}
extension TrustInsight {
  public var insightID: String { "" }
  public var isUsingCurrentModel: Bool { false }
  public var modelVersion: String? { nil }
  public var newestModelVersion: String? { nil }
  public static var typeIdentifier: String { "" }
}
public struct IsLikelyBeingCoachedInsight: @unchecked Sendable {
  public var insightID: String = ""
  public var modelVersion: String? = nil
  public var newestModelVersion: String? = nil
  private var _outcome: Result<IsLikelyBeingCoachedInsight.Value, InsightError>?; public var outcome: Result<IsLikelyBeingCoachedInsight.Value, InsightError> { get { _outcome ?? _missing() } set { _outcome = newValue } }
  init() {}
}
extension IsLikelyBeingCoachedInsight { public enum SchemaVersion: Sendable {
  case version1
} }
extension IsLikelyBeingCoachedInsight { public enum Value: String, Sendable {
  case high
  case medium
  case unknown
} }
public enum InsightEvaluationConsumptionStatus: String, Sendable, Codable {
  case notUsedError
  case notUsedNotNeeded
  case usedEvaluationOnly
  case usedIncreasedFriction
  case usedReducedFriction
  case usedUnchangedFriction
}
public enum InsightError: Swift.Error, Sendable, LocalizedError {
  case insightEvaluationFailed
  case insightUnavailable
  case insightVersionIncompatible
  case insightVersionUnavailable
  case rateLimitError
}
