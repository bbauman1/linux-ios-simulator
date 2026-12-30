// The names of Apple's SensitiveContentAnalysis, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import CoreGraphics
import CoreVideo
import AVFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("SensitiveContentAnalysis: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class SCSensitivityAnalyzer: NSObject, @unchecked Sendable {
  open var analysisPolicy: SCSensitivityAnalysisPolicy = .disabled
  open func analyzeImage(_ a: CGImage, completionHandler: @escaping (SCSensitivityAnalysis?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func analyzeImage(at: URL, completionHandler: @escaping (SCSensitivityAnalysis?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func videoAnalysis(forFileAt: URL) -> SCSensitivityAnalyzer.VideoAnalysisHandler { SCSensitivityAnalyzer.VideoAnalysisHandler() }
  open func analyzeImage(_ a: CGImage) async throws -> SCSensitivityAnalysis { try await withCheckedThrowingContinuation { (done: CheckedContinuation<SCSensitivityAnalysis, any Error>) in analyzeImage(a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func analyzeImage(at: URL) async throws -> SCSensitivityAnalysis { try await withCheckedThrowingContinuation { (done: CheckedContinuation<SCSensitivityAnalysis, any Error>) in analyzeImage(at: at, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
extension SCSensitivityAnalyzer { open class VideoAnalysisHandler: NSObject, @unchecked Sendable {
  private var _progress: Progress?; open var progress: Progress { get { if let it = _progress { return it }; let it: Progress = Progress(totalUnitCount: 0); _progress = it; return it } set { _progress = newValue } }
  open func hasSensitiveContent() async throws -> SCSensitivityAnalysis { throw _unavailable() }
} }
public enum SCSensitivityAnalysisPolicy: Int, Sendable {
  case disabled
  case simpleInterventions
  case descriptiveInterventions
}
open class SCVideoStreamAnalyzer: NSObject, @unchecked Sendable {
  public var analysisChanges: some AsyncSequence<SCSensitivityAnalysis, any Error> { AsyncThrowingStream<SCSensitivityAnalysis, any Error> { $0.finish() } }
  open var analysis: SCSensitivityAnalysis? = nil
  public convenience init(participantUUID: String, streamDirection: SCVideoStreamAnalyzer.StreamDirection) throws { self.init() }
  open func analyze(_ a: CVPixelBuffer) {  }
  open func beginAnalysis(of: AVCaptureDeviceInput) throws { throw _unavailable() }
  open func endAnalysis() {  }
  open func continueStream() {  }
}
extension SCVideoStreamAnalyzer { public enum StreamDirection: Int, Sendable {
  case incoming
  case outgoing
} }
open class SCSensitivityAnalysis: NSObject, @unchecked Sendable {
  open var isSensitive: Bool = false
  open var detectedTypes: Set<SCSensitivityAnalysis.ContentType> = []
  open var shouldIndicateSensitivity: Bool = false
  open var shouldInterruptVideo: Bool = false
  open var shouldMuteAudio: Bool = false
}
extension SCSensitivityAnalysis { public struct ContentType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let sexuallyExplicit = ContentType(rawValue: "sexuallyExplicit")
  public static let goreOrViolence = ContentType(rawValue: "goreOrViolence")
} }
