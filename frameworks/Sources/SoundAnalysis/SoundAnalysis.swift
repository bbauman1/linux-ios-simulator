// The names of Apple's SoundAnalysis, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import CoreMedia
import AVFoundation
import CoreML

func _missing<T>(_ what: String = #function) -> T { fatalError("SoundAnalysis: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class SNAudioFileAnalyzer: NSObject, @unchecked Sendable {
  public convenience init(url: URL) throws { self.init() }
  public convenience init(URL: URL) throws { self.init() }
  open func add(_ a: any SNRequest, withObserver: any SNResultsObserving) throws { throw _unavailable() }
  open func remove(_ a: any SNRequest) {  }
  open func removeAllRequests() {  }
  open func analyze() {  }
  open func analyze(completionHandler: @escaping (Bool) -> Void) { completionHandler(false) }
  open func cancelAnalysis() {  }
  @discardableResult open func analyze() async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in analyze(completionHandler: { x in done.resume(returning: x) }) } }
}
public protocol SNRequest: NSObjectProtocol {
}
public protocol SNResultsObserving: NSObjectProtocol {
  func request(_ a: any SNRequest, didProduce: any SNResult)
  func request(_ a: any SNRequest, didFailWithError: any Error)
  func requestDidComplete(_ a: any SNRequest)
}
extension SNResultsObserving {
  public func request(_ a: any SNRequest, didProduce: any SNResult) {  }
  public func request(_ a: any SNRequest, didFailWithError: any Error) {  }
  public func requestDidComplete(_ a: any SNRequest) {  }
}
public protocol SNResult: NSObjectProtocol {
}
open class SNAudioStreamAnalyzer: NSObject, @unchecked Sendable {
  public convenience init(format: AVAudioFormat) { self.init() }
  open func add(_ a: any SNRequest, withObserver: any SNResultsObserving) throws { throw _unavailable() }
  open func remove(_ a: any SNRequest) {  }
  open func removeAllRequests() {  }
  open func analyze(_ a: AVAudioBuffer, atAudioFramePosition: AVAudioFramePosition) {  }
  open func completeAnalysis() {  }
}
open class SNClassifySoundRequest: NSObject, @unchecked Sendable {
  open var overlapFactor: Double = 0
  open var windowDuration: CMTime = .invalid
  open var knownClassifications: [String] = []
  private var _windowDurationConstraint: SNTimeDurationConstraint?; open var windowDurationConstraint: SNTimeDurationConstraint { get { _windowDurationConstraint ?? _missing() } set { _windowDurationConstraint = newValue } }
  public convenience init(mlModel: MLModel) throws { self.init() }
  public convenience init(classifierIdentifier: SNClassifierIdentifier) throws { self.init() }
  public convenience init(MLModel: MLModel) throws { self.init() }
}
public struct SNClassifierIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let version1 = SNClassifierIdentifier(rawValue: "com.apple.SoundAnalysis.classifier.v1")
}
public enum SNTimeDurationConstraint: Sendable {
  case durationRange(CMTimeRange)
  case enumeratedDurations([CMTime])
}
open class SNClassificationResult: NSObject, @unchecked Sendable {
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
  open var classifications: [SNClassification] = []
  open func classification(forIdentifier: String) -> SNClassification? { nil }
}
open class SNClassification: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var confidence: Double = 0
}
public struct SNError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "com.apple.SoundAnalysis" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var invalidModel: SNError.Code { .invalidModel }
  public static var invalidFormat: SNError.Code { .invalidFormat }
  public static var invalidFile: SNError.Code { .invalidFile }
  public static var operationFailed: SNError.Code { .operationFailed }
  public static var unknownError: SNError.Code { .unknownError }
}
extension SNError { public enum Code: Int, Sendable {
  case invalidModel
  case invalidFormat
  case invalidFile
  case operationFailed
  case unknownError
} }
public let SNErrorDomain: String = "com.apple.SoundAnalysis"
