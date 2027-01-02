// The names of Apple's WirelessInsights, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("WirelessInsights: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class ServicePredictionProvider: NSObject, @unchecked Sendable {
  private var _servicePredictions: (any AsyncSequence<[ServicePrediction], any Error>)?; open var servicePredictions: any AsyncSequence<[ServicePrediction], any Error> { get { _servicePredictions ?? _missing() } set { _servicePredictions = newValue } }
}
public struct ServicePrediction: @unchecked Sendable, Codable {
  public var impact: ServicePrediction.Impact = .high
  public var predictedStartTime: Date = Date(timeIntervalSince1970: 0)
  public var predictedInterval: TimeInterval = 0
  private var _confidenceScore: ServicePrediction.ConfidenceScore?; public var confidenceScore: ServicePrediction.ConfidenceScore { get { _confidenceScore ?? ServicePrediction.ConfidenceScore() } set { _confidenceScore = newValue } }
  init() {}
}
extension ServicePrediction { public enum Impact: Sendable, Codable {
  case high
  case medium
  case low
} }
extension ServicePrediction { public struct QuantizedInterval: @unchecked Sendable {
  public static var long: Double { 0 }
  public static var medium: Double { 0 }
  public static var short: Double { 0 }
  public static var minimal: Double { 0 }
  init() {}
} }
extension ServicePrediction { public struct ConfidenceScore: @unchecked Sendable, Codable {
  public var prediction: ServicePrediction.Confidence = .high
  public var startTime: ServicePrediction.Confidence = .high
  public var duration: ServicePrediction.Confidence = .high
  init() {}
} }
extension ServicePrediction { public enum Confidence: Sendable, Codable {
  case high
  case medium
  case low
} }
public enum ServicePredictionError: Swift.Error, Sendable {
  case unsupportedDevice
  case connectionError
}
