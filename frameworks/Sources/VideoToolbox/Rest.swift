// Names of VideoToolbox that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreVideo
import CoreMedia
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("VideoToolbox: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("VideoToolbox: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class VTFrameProcessor: NSObject, @unchecked Sendable {
  open func startSession(configuration: any VTFrameProcessorConfiguration) throws { throw _unavailable() }
  open func process(parameters: any VTFrameProcessorParameters) -> some AsyncSequence<VTFrameProcessorFrame.ReadOnlyFrame, any Error> { AsyncThrowingStream<VTFrameProcessorFrame.ReadOnlyFrame, any Error> { _idle(); return $0.finish() } }
  open func process(parameters: any VTFrameProcessorParameters, completionHandler: @escaping (any VTFrameProcessorParameters, (any Error)?) -> Void) { _idle(); completionHandler(parameters, _unavailable()) }
  open func endSession() { _idle() }
  open func process(parameters: any VTFrameProcessorParameters) async throws -> any VTFrameProcessorParameters { try await withCheckedThrowingContinuation { (done: CheckedContinuation<any VTFrameProcessorParameters, any Error>) in process(parameters: parameters, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
}
public protocol VTFrameProcessorConfiguration: NSObjectProtocol, Sendable {
  static var isSupported: Bool { get }
  static var maximumDimensions: CMVideoDimensions? { get }
  static var minimumDimensions: CMVideoDimensions? { get }
  var sourcePixelBufferAttributes: [String : any Sendable] { get }
  var destinationPixelBufferAttributes: [String : any Sendable] { get }
  var nextFrameCount: Int? { get }
  var previousFrameCount: Int? { get }
}
extension VTFrameProcessorConfiguration {
  public static var isSupported: Bool { false }
  public static var maximumDimensions: CMVideoDimensions? { nil }
  public static var minimumDimensions: CMVideoDimensions? { nil }
  public var sourcePixelBufferAttributes: [String : any Sendable] { [:] }
  public var destinationPixelBufferAttributes: [String : any Sendable] { [:] }
  public var nextFrameCount: Int? { nil }
  public var previousFrameCount: Int? { nil }
}
open class VTFrameProcessorFrame: NSObject, @unchecked Sendable {
  private var _buffer: CVPixelBuffer?; open var buffer: CVPixelBuffer { get { _buffer ?? _missing() } set { _buffer = newValue } }
  open var presentationTimeStamp: CMTime = .invalid
  public convenience init?(buffer: CVPixelBuffer, presentationTimeStamp: CMTime) { self.init(); self.buffer = buffer; self.presentationTimeStamp = presentationTimeStamp }
}
extension VTFrameProcessorFrame { public struct ReadOnlyFrame: @unchecked Sendable {
  public var timeStamp: CMTime = .invalid
  init() {}
} }
public protocol VTFrameProcessorParameters: NSObjectProtocol {
  var sourceFrame: VTFrameProcessorFrame { get }
  var destinationFrame: VTFrameProcessorFrame? { get }
  var destinationFrames: [VTFrameProcessorFrame]? { get }
}
extension VTFrameProcessorParameters {
  public var destinationFrame: VTFrameProcessorFrame? { nil }
  public var destinationFrames: [VTFrameProcessorFrame]? { nil }
}
open class VTFrameRateConversionConfiguration: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  open var frameWidth: Int = 0
  open var frameHeight: Int = 0
  open var usePrecomputedFlow: Bool = false
  open var sourcePixelBufferAttributes: [String : any Sendable] = [:]
  open var destinationPixelBufferAttributes: [String : any Sendable] = [:]
  open var supportedPixelFormats: [OSType] = []
  open var qualityPrioritization: VTFrameRateConversionConfiguration.QualityPrioritization = .normal
  open var revision: VTFrameRateConversionConfiguration.Revision = .revision1
  public static var defaultRevision: VTFrameRateConversionConfiguration.Revision { .revision1 }
  public static var supportedRevisions: IndexSet { IndexSet() }
  public static var processorSupported: Bool { false }
  open var frameSupportedPixelFormats: [NSNumber] = []
  public convenience init?(frameWidth: Int, frameHeight: Int, usePrecomputedFlow: Bool, qualityPrioritization: VTFrameRateConversionConfiguration.QualityPrioritization, revision: VTFrameRateConversionConfiguration.Revision) { self.init(); self.frameWidth = frameWidth; self.frameHeight = frameHeight; self.usePrecomputedFlow = usePrecomputedFlow; self.qualityPrioritization = qualityPrioritization; self.revision = revision }
}
extension VTFrameRateConversionConfiguration { public enum QualityPrioritization: Int, Sendable {
  case normal
  case quality
} }
extension VTFrameRateConversionConfiguration { public enum Revision: Int, Sendable {
  case revision1
} }
open class VTFrameRateConversionParameters: NSObject, @unchecked Sendable {
  private var _sourceFrame: VTFrameProcessorFrame?; open var sourceFrame: VTFrameProcessorFrame { get { if let it = _sourceFrame { return it }; let it: VTFrameProcessorFrame = VTFrameProcessorFrame(); _sourceFrame = it; return it } set { _sourceFrame = newValue } }
  open var nextFrame: VTFrameProcessorFrame? = nil
  open var opticalFlow: VTFrameProcessorOpticalFlow? = nil
  open var interpolationPhase: [Float] = []
  open var submissionMode: VTFrameRateConversionParameters.SubmissionMode = .random
  public convenience init?(sourceFrame: VTFrameProcessorFrame, nextFrame: VTFrameProcessorFrame, opticalFlow: VTFrameProcessorOpticalFlow? = nil, interpolationPhase: [Float], submissionMode: VTFrameRateConversionParameters.SubmissionMode, destinationFrames: [VTFrameProcessorFrame]) { self.init(); self.sourceFrame = sourceFrame; self.nextFrame = nextFrame; self.opticalFlow = opticalFlow; self.interpolationPhase = interpolationPhase; self.submissionMode = submissionMode }
}
extension VTFrameRateConversionParameters { public enum SubmissionMode: Int, Sendable {
  case random
  case sequential
  case sequentialReferencesUnchanged
} }
open class VTLowLatencyFrameInterpolationConfiguration: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  open var frameWidth: Int = 0
  open var frameHeight: Int = 0
  open var numberOfInterpolatedFrames: Int = 0
  open var spatialScaleFactor: Int = 0
  open var sourcePixelBufferAttributes: [String : any Sendable] = [:]
  open var destinationPixelBufferAttributes: [String : any Sendable] = [:]
  open var supportedPixelFormats: [OSType] = []
  public convenience init?(frameWidth: Int, frameHeight: Int, numberOfInterpolatedFrames: Int) { self.init(); self.frameWidth = frameWidth; self.frameHeight = frameHeight; self.numberOfInterpolatedFrames = numberOfInterpolatedFrames }
  public convenience init?(frameWidth: Int, frameHeight: Int, spatialScaleFactor: Int) { self.init(); self.frameWidth = frameWidth; self.frameHeight = frameHeight; self.spatialScaleFactor = spatialScaleFactor }
  public static func maximumDimension(forSpatialScaleFactor: Int) -> Int? { _idle(); return nil }
  public static func maximumPixelCount(forSpatialScaleFactor: Int) -> Int? { _idle(); return nil }
}
open class VTLowLatencyFrameInterpolationParameters: NSObject, @unchecked Sendable {
  private var _sourceFrame: VTFrameProcessorFrame?; open var sourceFrame: VTFrameProcessorFrame { get { if let it = _sourceFrame { return it }; let it: VTFrameProcessorFrame = VTFrameProcessorFrame(); _sourceFrame = it; return it } set { _sourceFrame = newValue } }
  private var _previousFrame: VTFrameProcessorFrame?; open var previousFrame: VTFrameProcessorFrame { get { if let it = _previousFrame { return it }; let it: VTFrameProcessorFrame = VTFrameProcessorFrame(); _previousFrame = it; return it } set { _previousFrame = newValue } }
  open var interpolationPhase: [Float] = []
  public convenience init?(sourceFrame: VTFrameProcessorFrame, previousFrame: VTFrameProcessorFrame, interpolationPhase: [Float], destinationFrames: [VTFrameProcessorFrame]) { self.init(); self.sourceFrame = sourceFrame; self.previousFrame = previousFrame; self.interpolationPhase = interpolationPhase }
}
open class VTLowLatencySuperResolutionScalerConfiguration: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  open var frameWidth: Int = 0
  open var frameHeight: Int = 0
  open var scaleFactor: Float = 0
  open var sourcePixelBufferAttributes: [String : any Sendable] = [:]
  open var destinationPixelBufferAttributes: [String : any Sendable] = [:]
  open var supportedPixelFormats: [OSType] = []
  public static var supportedScaleFactors: [Float] { [] }
  public convenience init(frameWidth: Int, frameHeight: Int, scaleFactor: Float) { self.init(); self.frameWidth = frameWidth; self.frameHeight = frameHeight; self.scaleFactor = scaleFactor }
  public static func supportedScaleFactors(frameWidth: Int, frameHeight: Int) -> [Float] { _idle(); return [] }
  public static func maximumDimension(forSpatialScaleFactor: Float) -> Int? { _idle(); return nil }
  public static func maximumPixelCount(forSpatialScaleFactor: Float) -> Int? { _idle(); return nil }
}
open class VTLowLatencySuperResolutionScalerParameters: NSObject, @unchecked Sendable {
  private var _sourceFrame: VTFrameProcessorFrame?; open var sourceFrame: VTFrameProcessorFrame { get { if let it = _sourceFrame { return it }; let it: VTFrameProcessorFrame = VTFrameProcessorFrame(); _sourceFrame = it; return it } set { _sourceFrame = newValue } }
  public convenience init(sourceFrame: VTFrameProcessorFrame, destinationFrame: VTFrameProcessorFrame) { self.init(); self.sourceFrame = sourceFrame }
}
open class VTMotionBlurConfiguration: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  open var frameWidth: Int = 0
  open var frameHeight: Int = 0
  open var usePrecomputedFlow: Bool = false
  open var sourcePixelBufferAttributes: [String : any Sendable] = [:]
  open var destinationPixelBufferAttributes: [String : any Sendable] = [:]
  open var supportedPixelFormats: [OSType] = []
  open var qualityPrioritization: VTMotionBlurConfiguration.QualityPrioritization = .normal
  open var revision: VTMotionBlurConfiguration.Revision = .revision1
  public static var defaultRevision: VTMotionBlurConfiguration.Revision { .revision1 }
  public static var supportedRevisions: IndexSet { IndexSet() }
  public static var processorSupported: Bool { false }
  open var frameSupportedPixelFormats: [NSNumber] = []
  public convenience init?(frameWidth: Int, frameHeight: Int, usePrecomputedFlow: Bool, qualityPrioritization: VTMotionBlurConfiguration.QualityPrioritization, revision: VTMotionBlurConfiguration.Revision) { self.init(); self.frameWidth = frameWidth; self.frameHeight = frameHeight; self.usePrecomputedFlow = usePrecomputedFlow; self.qualityPrioritization = qualityPrioritization; self.revision = revision }
}
extension VTMotionBlurConfiguration { public enum QualityPrioritization: Int, Sendable {
  case normal
  case quality
} }
extension VTMotionBlurConfiguration { public enum Revision: Int, Sendable {
  case revision1
} }
open class VTMotionBlurParameters: NSObject, @unchecked Sendable {
  private var _sourceFrame: VTFrameProcessorFrame?; open var sourceFrame: VTFrameProcessorFrame { get { if let it = _sourceFrame { return it }; let it: VTFrameProcessorFrame = VTFrameProcessorFrame(); _sourceFrame = it; return it } set { _sourceFrame = newValue } }
  open var nextFrame: VTFrameProcessorFrame? = nil
  open var previousFrame: VTFrameProcessorFrame? = nil
  open var motionBlurStrength: Int = 0
  open var nextOpticalFlow: VTFrameProcessorOpticalFlow? = nil
  open var previousOpticalFlow: VTFrameProcessorOpticalFlow? = nil
  open var submissionMode: VTMotionBlurParameters.SubmissionMode = .random
  public convenience init?(sourceFrame: VTFrameProcessorFrame, nextFrame: VTFrameProcessorFrame? = nil, previousFrame: VTFrameProcessorFrame? = nil, nextOpticalFlow: VTFrameProcessorOpticalFlow? = nil, previousOpticalFlow: VTFrameProcessorOpticalFlow? = nil, motionBlurStrength: Int, submissionMode: VTMotionBlurParameters.SubmissionMode, destinationFrame: VTFrameProcessorFrame) { self.init(); self.sourceFrame = sourceFrame; self.nextFrame = nextFrame; self.previousFrame = previousFrame; self.nextOpticalFlow = nextOpticalFlow; self.previousOpticalFlow = previousOpticalFlow; self.motionBlurStrength = motionBlurStrength; self.submissionMode = submissionMode }
}
extension VTMotionBlurParameters { public enum SubmissionMode: Int, Sendable {
  case random
  case sequential
} }
open class VTFrameProcessorOpticalFlow: NSObject, @unchecked Sendable {
  private var _backwardFlow: CVPixelBuffer?; open var backwardFlow: CVPixelBuffer { get { _backwardFlow ?? _missing() } set { _backwardFlow = newValue } }
  private var _forwardFlow: CVPixelBuffer?; open var forwardFlow: CVPixelBuffer { get { _forwardFlow ?? _missing() } set { _forwardFlow = newValue } }
  public convenience init?(forwardFlow: CVPixelBuffer, backwardFlow: CVPixelBuffer) { self.init(); self.forwardFlow = forwardFlow; self.backwardFlow = backwardFlow }
}
open class VTOpticalFlowConfiguration: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  open var frameWidth: Int = 0
  open var frameHeight: Int = 0
  open var sourcePixelBufferAttributes: [String : any Sendable] = [:]
  open var destinationPixelBufferAttributes: [String : any Sendable] = [:]
  open var supportedPixelFormats: [OSType] = []
  open var qualityPrioritization: VTOpticalFlowConfiguration.QualityPrioritization = .normal
  open var revision: VTOpticalFlowConfiguration.Revision = .revision1
  public static var defaultRevision: VTOpticalFlowConfiguration.Revision { .revision1 }
  public static var supportedRevisions: IndexSet { IndexSet() }
  public static var processorSupported: Bool { false }
  open var frameSupportedPixelFormats: [NSNumber] = []
  public convenience init?(frameWidth: Int, frameHeight: Int, qualityPrioritization: VTOpticalFlowConfiguration.QualityPrioritization, revision: VTOpticalFlowConfiguration.Revision) { self.init(); self.frameWidth = frameWidth; self.frameHeight = frameHeight; self.qualityPrioritization = qualityPrioritization; self.revision = revision }
}
extension VTOpticalFlowConfiguration { public enum QualityPrioritization: Int, Sendable {
  case normal
  case quality
} }
extension VTOpticalFlowConfiguration { public enum Revision: Int, Sendable {
  case revision1
} }
open class VTOpticalFlowParameters: NSObject, @unchecked Sendable {
  private var _sourceFrame: VTFrameProcessorFrame?; open var sourceFrame: VTFrameProcessorFrame { get { if let it = _sourceFrame { return it }; let it: VTFrameProcessorFrame = VTFrameProcessorFrame(); _sourceFrame = it; return it } set { _sourceFrame = newValue } }
  private var _nextFrame: VTFrameProcessorFrame?; open var nextFrame: VTFrameProcessorFrame { get { if let it = _nextFrame { return it }; let it: VTFrameProcessorFrame = VTFrameProcessorFrame(); _nextFrame = it; return it } set { _nextFrame = newValue } }
  private var _destinationOpticalFlow: VTFrameProcessorOpticalFlow?; open var destinationOpticalFlow: VTFrameProcessorOpticalFlow { get { if let it = _destinationOpticalFlow { return it }; let it: VTFrameProcessorOpticalFlow = VTFrameProcessorOpticalFlow(); _destinationOpticalFlow = it; return it } set { _destinationOpticalFlow = newValue } }
  open var submissionMode: VTOpticalFlowParameters.SubmissionMode = .random
  public convenience init?(sourceFrame: VTFrameProcessorFrame, nextFrame: VTFrameProcessorFrame, submissionMode: VTOpticalFlowParameters.SubmissionMode, destinationOpticalFlow: VTFrameProcessorOpticalFlow) { self.init(); self.sourceFrame = sourceFrame; self.nextFrame = nextFrame; self.submissionMode = submissionMode; self.destinationOpticalFlow = destinationOpticalFlow }
}
extension VTOpticalFlowParameters { public enum SubmissionMode: Int, Sendable {
  case random
  case sequential
} }
open class VTSuperResolutionScalerConfiguration: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  public static var supportedScaleFactors: [Int] { [] }
  open var frameWidth: Int = 0
  open var frameHeight: Int = 0
  open var scaleFactor: Int = 0
  open var inputType: VTSuperResolutionScalerConfiguration.InputType = .image
  open var usesPrecomputedFlow: Bool = false
  open var sourcePixelBufferAttributes: [String : any Sendable] = [:]
  open var destinationPixelBufferAttributes: [String : any Sendable] = [:]
  open var supportedPixelFormats: [OSType] = []
  open var qualityPrioritization: VTSuperResolutionScalerConfiguration.QualityPrioritization = .normal
  open var configurationModelStatus: VTSuperResolutionScalerConfiguration.ModelStatus = .downloadRequired
  open var configurationModelPercentageAvailable: Float = 0
  open var revision: VTSuperResolutionScalerConfiguration.Revision = .revision1
  public static var defaultRevision: VTSuperResolutionScalerConfiguration.Revision { .revision1 }
  public static var supportedRevisions: IndexSet { IndexSet() }
  public convenience init?(frameWidth: Int, frameHeight: Int, scaleFactor: Int, inputType: VTSuperResolutionScalerConfiguration.InputType, usePrecomputedFlow: Bool, qualityPrioritization: VTSuperResolutionScalerConfiguration.QualityPrioritization, revision: VTSuperResolutionScalerConfiguration.Revision) { self.init(); self.frameWidth = frameWidth; self.frameHeight = frameHeight; self.scaleFactor = scaleFactor; self.inputType = inputType; self.qualityPrioritization = qualityPrioritization; self.revision = revision }
  open func downloadConfigurationModel(completionHandler: @escaping ((any Error)?) -> Void) { _idle(); return completionHandler(_unavailable()) }
  open func downloadConfigurationModel() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in downloadConfigurationModel(completionHandler: { error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: ()) } }) } }
}
extension VTSuperResolutionScalerConfiguration { public enum InputType: Int, Sendable {
  case image
  case video
} }
extension VTSuperResolutionScalerConfiguration { public enum QualityPrioritization: Int, Sendable {
  case normal
} }
extension VTSuperResolutionScalerConfiguration { public enum ModelStatus: Int, Sendable {
  case downloadRequired
  case downloading
  case ready
} }
extension VTSuperResolutionScalerConfiguration { public enum Revision: Int, Sendable {
  case revision1
} }
open class VTSuperResolutionScalerParameters: NSObject, @unchecked Sendable {
  private var _sourceFrame: VTFrameProcessorFrame?; open var sourceFrame: VTFrameProcessorFrame { get { if let it = _sourceFrame { return it }; let it: VTFrameProcessorFrame = VTFrameProcessorFrame(); _sourceFrame = it; return it } set { _sourceFrame = newValue } }
  open var previousFrame: VTFrameProcessorFrame? = nil
  open var previousOutputFrame: VTFrameProcessorFrame? = nil
  open var opticalFlow: VTFrameProcessorOpticalFlow? = nil
  open var submissionMode: VTSuperResolutionScalerParameters.SubmissionMode = .random
  public convenience init?(sourceFrame: VTFrameProcessorFrame, previousFrame: VTFrameProcessorFrame? = nil, previousOutputFrame: VTFrameProcessorFrame? = nil, opticalFlow: VTFrameProcessorOpticalFlow? = nil, submissionMode: VTSuperResolutionScalerParameters.SubmissionMode, destinationFrame: VTFrameProcessorFrame) { self.init(); self.sourceFrame = sourceFrame; self.previousFrame = previousFrame; self.previousOutputFrame = previousOutputFrame; self.opticalFlow = opticalFlow; self.submissionMode = submissionMode }
}
extension VTSuperResolutionScalerParameters { public enum SubmissionMode: Int, Sendable {
  case random
  case sequential
} }
open class VTTemporalNoiseFilterConfiguration: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  open var frameWidth: Int = 0
  open var frameHeight: Int = 0
  open var sourcePixelBufferAttributes: [String : any Sendable] = [:]
  open var destinationPixelBufferAttributes: [String : any Sendable] = [:]
  open var supportedPixelFormats: [OSType] = []
  public static var supportedSourcePixelFormats: [OSType] { [] }
  public convenience init?(frameWidth: Int, frameHeight: Int, sourcePixelFormat: OSType) { self.init(); self.frameWidth = frameWidth; self.frameHeight = frameHeight }
}
open class VTTemporalNoiseFilterParameters: NSObject, @unchecked Sendable {
  private var _sourceFrame: VTFrameProcessorFrame?; open var sourceFrame: VTFrameProcessorFrame { get { if let it = _sourceFrame { return it }; let it: VTFrameProcessorFrame = VTFrameProcessorFrame(); _sourceFrame = it; return it } set { _sourceFrame = newValue } }
  open var nextFrames: [VTFrameProcessorFrame] = []
  open var previousFrames: [VTFrameProcessorFrame] = []
  open var filterStrength: Float = 0
  open var hasDiscontinuity: Bool = false
  public convenience init?(sourceFrame: VTFrameProcessorFrame, nextFrames: [VTFrameProcessorFrame], previousFrames: [VTFrameProcessorFrame], destinationFrame: VTFrameProcessorFrame, filterStrength: Float, hasDiscontinuity: Bool) { self.init(); self.sourceFrame = sourceFrame; self.nextFrames = nextFrames; self.previousFrames = previousFrames; self.filterStrength = filterStrength; self.hasDiscontinuity = hasDiscontinuity }
}
public struct VTFrameProcessorError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "VTFrameProcessorErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var assetDownloadFailed: VTFrameProcessorError.Code { .assetDownloadFailed }
  public static var fatalError: VTFrameProcessorError.Code { .fatalError }
  public static var initializationFailed: VTFrameProcessorError.Code { .initializationFailed }
  public static var invalidFrameTiming: VTFrameProcessorError.Code { .invalidFrameTiming }
  public static var invalidParameterError: VTFrameProcessorError.Code { .invalidParameterError }
  public static var memoryAllocationFailure: VTFrameProcessorError.Code { .memoryAllocationFailure }
  public static var processingError: VTFrameProcessorError.Code { .processingError }
  public static var revisionNotSupported: VTFrameProcessorError.Code { .revisionNotSupported }
  public static var sessionAlreadyActive: VTFrameProcessorError.Code { .sessionAlreadyActive }
  public static var sessionLevelError: VTFrameProcessorError.Code { .sessionLevelError }
  public static var sessionNotStarted: VTFrameProcessorError.Code { .sessionNotStarted }
  public static var unknownError: VTFrameProcessorError.Code { .unknownError }
  public static var unsupportedInput: VTFrameProcessorError.Code { .unsupportedInput }
  public static var unsupportedResolution: VTFrameProcessorError.Code { .unsupportedResolution }
}
extension VTFrameProcessorError { public enum Code: Int, Sendable {
  /// `catch VTFrameProcessorError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? VTFrameProcessorError)?.code == code }
  case fatalError = -19734
  case initializationFailed = -19736
  case invalidFrameTiming = -19742
  case invalidParameterError = -19741
  case memoryAllocationFailure = -19738
  case processingError = -19740
  case revisionNotSupported = -19739
  case sessionAlreadyActive = -19733
  case sessionLevelError = -19735
  case sessionNotStarted = -19732
  case unknownError = -19730
  case unsupportedInput = -19737
  case unsupportedResolution = -19731
  case assetDownloadFailed = -19743
} }
open class VTMotionEstimationSession: NSObject, @unchecked Sendable {
  open var label: String? = nil
  open var motionVectorSize: VTMotionEstimationSession.BlockSize = .blockSize16x16
  open var sourcePixelBufferAttributes: [String : any Sendable] = [:]
  open var useMultiPassSearch: Bool = false
  public convenience init(width: UInt32, height: UInt32, motionVectorSize: VTMotionEstimationSession.BlockSize, useMultiPassSearch: Bool, label: String? = nil) throws { self.init(); self.motionVectorSize = motionVectorSize; self.useMultiPassSearch = useMultiPassSearch; self.label = label }
}
extension VTMotionEstimationSession { public struct FrameFlags: @unchecked Sendable {
  private var _which = ""
  public static var currentBufferWillBeNextReferenceBuffer: VTMotionEstimationSession.FrameFlags { var it = FrameFlags(); it._which = "currentBufferWillBeNextReferenceBuffer"; return it }
  init() {}
} }
extension VTMotionEstimationSession { public struct Motion: @unchecked Sendable {
  init() {}
} }
extension VTMotionEstimationSession { public enum BlockSize: Sendable {
  case blockSize16x16
  case blockSize4x4
} }
public struct VTCompressionSessionOptionFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let beginFinalPass = VTCompressionSessionOptionFlags(rawValue: 1 << 0)
}
extension VTDecompressionOutputCallbackRecord {
  public init() {  }
}
open class VTFrameSilo: NSObject, @unchecked Sendable {
}
open class VTMultiPassStorage: NSObject, @unchecked Sendable {
}
open class VTRAWProcessingSession: NSObject, @unchecked Sendable {
  open var processingParameters: [VTRAWProcessingSession.Parameter] = []
  public convenience init(referencing: VTRAWProcessingSession) { self.init() }
  open func parameters() -> any AsyncSequence<[VTRAWProcessingSession.Parameter], Never> { _missing("parameters") }
  open func updateParameter(values: [String : Any]) throws { throw _unavailable() }
  open func process(frame: CVPixelBuffer) async throws -> CVPixelBuffer { throw _unavailable() }
}
extension VTRAWProcessingSession { public enum Parameter: Sendable {
  case bool(VTRAWProcessingSession.Parameter.BooleanParameter)
  case float(VTRAWProcessingSession.Parameter.FloatParameter)
  case int(VTRAWProcessingSession.Parameter.IntegerParameter)
  case list(VTRAWProcessingSession.Parameter.ListParameter)
  case subgroup(details: VTRAWProcessingSession.Parameter.Details, elements: [VTRAWProcessingSession.Parameter])
} }
extension VTRAWProcessingSession.Parameter { public struct BooleanParameter: @unchecked Sendable {
  private var _details: VTRAWProcessingSession.Parameter.Details?; public var details: VTRAWProcessingSession.Parameter.Details { get { _details ?? VTRAWProcessingSession.Parameter.Details() } set { _details = newValue } }
  public var key: String = ""
  init() {}
} }
extension VTRAWProcessingSession.Parameter { public struct Details: @unchecked Sendable {
  public var isEnabled: Bool = false
  public var name: String = ""
  init() {}
} }
extension VTRAWProcessingSession.Parameter { public struct FloatParameter: @unchecked Sendable {
  private var _details: VTRAWProcessingSession.Parameter.Details?; public var details: VTRAWProcessingSession.Parameter.Details { get { _details ?? VTRAWProcessingSession.Parameter.Details() } set { _details = newValue } }
  public var key: String = ""
  init() {}
} }
extension VTRAWProcessingSession.Parameter { public struct IntegerParameter: @unchecked Sendable {
  private var _details: VTRAWProcessingSession.Parameter.Details?; public var details: VTRAWProcessingSession.Parameter.Details { get { _details ?? VTRAWProcessingSession.Parameter.Details() } set { _details = newValue } }
  public var key: String = ""
  init() {}
} }
extension VTRAWProcessingSession.Parameter { public struct ListParameter: @unchecked Sendable {
  private var _details: VTRAWProcessingSession.Parameter.Details?; public var details: VTRAWProcessingSession.Parameter.Details { get { _details ?? VTRAWProcessingSession.Parameter.Details() } set { _details = newValue } }
  public var elements: [VTRAWProcessingSession.Parameter.ListParameter.Element] = []
  public var key: String = ""
  init() {}
} }
extension VTRAWProcessingSession.Parameter.ListParameter { public struct Element: Identifiable, @unchecked Sendable {
  private var _details: VTRAWProcessingSession.Parameter.Details?; public var details: VTRAWProcessingSession.Parameter.Details { get { _details ?? VTRAWProcessingSession.Parameter.Details() } set { _details = newValue } }
  public var id: Int = 0
  init() {}
} }
extension VTRAWProcessingSession.Parameter { public struct Values: @unchecked Sendable {
  init() {}
} }
public struct VTExtensionPropertiesKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: CFString
  public init(rawValue: CFString) { self.rawValue = rawValue }
}
open class VTHDRPerFrameMetadataGenerationSession: NSObject, @unchecked Sendable {
  public convenience init(framesPerSecond: Float, hdrFormats: [VTHDRPerFrameMetadataGenerationSession.HDRFormat]? = nil) throws { self.init() }
  open func attachMetadata(to: CVPixelBuffer, sceneChange: Bool) throws { throw _unavailable() }
}
extension VTHDRPerFrameMetadataGenerationSession { public enum HDRFormat: Sendable {
  case dolbyVision
} }
public struct VTInt32Point: @unchecked Sendable {
  public var x: Int32 = 0
  public var y: Int32 = 0
  public init() {  }
  public init(x: Int32, y: Int32) { self.x = x; self.y = y }
}
public struct VTInt32Size: @unchecked Sendable {
  public var width: Int32 = 0
  public var height: Int32 = 0
  public init() {  }
  public init(width: Int32, height: Int32) { self.width = width; self.height = height }
}
public let VTFrameProcessorErrorDomain: String = "VTFrameProcessorErrorDomain"
nonisolated(unsafe) public let kVTCompressionPropertyKey_Depth: CFString = "kVTCompressionPropertyKey_Depth"
nonisolated(unsafe) public let kVTCompressionPropertyKey_HDRMetadataInsertionMode: CFString = "kVTCompressionPropertyKey_HDRMetadataInsertionMode"
nonisolated(unsafe) public let kVTHDRMetadataInsertionMode_Auto: CFString = "kVTHDRMetadataInsertionMode_Auto"
nonisolated(unsafe) public let kVTHDRMetadataInsertionMode_None: CFString = "kVTHDRMetadataInsertionMode_None"
nonisolated(unsafe) public let kVTHDRMetadataInsertionMode_RequestSDRRangePreservation: CFString = "kVTHDRMetadataInsertionMode_RequestSDRRangePreservation"
nonisolated(unsafe) public let kVTCompressionPropertyKey_OutputBitDepth: CFString = "kVTCompressionPropertyKey_OutputBitDepth"
nonisolated(unsafe) public let kVTCompressionPropertyKey_PreserveAlphaChannel: CFString = "kVTCompressionPropertyKey_PreserveAlphaChannel"
nonisolated(unsafe) public let kVTCompressionPropertyKey_PreserveDynamicHDRMetadata: CFString = "kVTCompressionPropertyKey_PreserveDynamicHDRMetadata"
nonisolated(unsafe) public let kVTProfileLevel_HEVC_Main42210_AutoLevel: CFString = "kVTProfileLevel_HEVC_Main42210_AutoLevel"
nonisolated(unsafe) public let kVTProfileLevel_HEVC_Monochrome10_AutoLevel: CFString = "kVTProfileLevel_HEVC_Monochrome10_AutoLevel"
nonisolated(unsafe) public let kVTProfileLevel_HEVC_Monochrome_AutoLevel: CFString = "kVTProfileLevel_HEVC_Monochrome_AutoLevel"
nonisolated(unsafe) public let kVTProfileLevel_H264_Baseline_1_3: CFString = "kVTProfileLevel_H264_Baseline_1_3"
nonisolated(unsafe) public let kVTProfileLevel_H264_Baseline_3_0: CFString = "kVTProfileLevel_H264_Baseline_3_0"
nonisolated(unsafe) public let kVTProfileLevel_H264_Baseline_3_2: CFString = "kVTProfileLevel_H264_Baseline_3_2"
nonisolated(unsafe) public let kVTProfileLevel_H264_Baseline_4_0: CFString = "kVTProfileLevel_H264_Baseline_4_0"
nonisolated(unsafe) public let kVTProfileLevel_H264_Baseline_4_1: CFString = "kVTProfileLevel_H264_Baseline_4_1"
nonisolated(unsafe) public let kVTProfileLevel_H264_Baseline_4_2: CFString = "kVTProfileLevel_H264_Baseline_4_2"
nonisolated(unsafe) public let kVTProfileLevel_H264_Baseline_5_0: CFString = "kVTProfileLevel_H264_Baseline_5_0"
nonisolated(unsafe) public let kVTProfileLevel_H264_Baseline_5_1: CFString = "kVTProfileLevel_H264_Baseline_5_1"
nonisolated(unsafe) public let kVTProfileLevel_H264_Baseline_5_2: CFString = "kVTProfileLevel_H264_Baseline_5_2"
nonisolated(unsafe) public let kVTProfileLevel_H264_ConstrainedBaseline_AutoLevel: CFString = "kVTProfileLevel_H264_ConstrainedBaseline_AutoLevel"
nonisolated(unsafe) public let kVTProfileLevel_H264_ConstrainedHigh_AutoLevel: CFString = "kVTProfileLevel_H264_ConstrainedHigh_AutoLevel"
nonisolated(unsafe) public let kVTProfileLevel_H264_Extended_5_0: CFString = "kVTProfileLevel_H264_Extended_5_0"
nonisolated(unsafe) public let kVTProfileLevel_H264_Extended_AutoLevel: CFString = "kVTProfileLevel_H264_Extended_AutoLevel"
nonisolated(unsafe) public let kVTProfileLevel_H264_High_3_0: CFString = "kVTProfileLevel_H264_High_3_0"
nonisolated(unsafe) public let kVTProfileLevel_H264_High_3_1: CFString = "kVTProfileLevel_H264_High_3_1"
nonisolated(unsafe) public let kVTProfileLevel_H264_High_3_2: CFString = "kVTProfileLevel_H264_High_3_2"
nonisolated(unsafe) public let kVTProfileLevel_H264_High_4_0: CFString = "kVTProfileLevel_H264_High_4_0"
nonisolated(unsafe) public let kVTProfileLevel_H264_High_4_2: CFString = "kVTProfileLevel_H264_High_4_2"
nonisolated(unsafe) public let kVTProfileLevel_H264_High_5_0: CFString = "kVTProfileLevel_H264_High_5_0"
nonisolated(unsafe) public let kVTProfileLevel_H264_High_5_1: CFString = "kVTProfileLevel_H264_High_5_1"
nonisolated(unsafe) public let kVTProfileLevel_H264_High_5_2: CFString = "kVTProfileLevel_H264_High_5_2"
nonisolated(unsafe) public let kVTProfileLevel_H264_Main_3_0: CFString = "kVTProfileLevel_H264_Main_3_0"
nonisolated(unsafe) public let kVTProfileLevel_H264_Main_3_1: CFString = "kVTProfileLevel_H264_Main_3_1"
nonisolated(unsafe) public let kVTProfileLevel_H264_Main_3_2: CFString = "kVTProfileLevel_H264_Main_3_2"
nonisolated(unsafe) public let kVTProfileLevel_H264_Main_4_1: CFString = "kVTProfileLevel_H264_Main_4_1"
nonisolated(unsafe) public let kVTProfileLevel_H264_Main_4_2: CFString = "kVTProfileLevel_H264_Main_4_2"
nonisolated(unsafe) public let kVTProfileLevel_H264_Main_5_0: CFString = "kVTProfileLevel_H264_Main_5_0"
nonisolated(unsafe) public let kVTProfileLevel_H264_Main_5_1: CFString = "kVTProfileLevel_H264_Main_5_1"
nonisolated(unsafe) public let kVTProfileLevel_H264_Main_5_2: CFString = "kVTProfileLevel_H264_Main_5_2"
nonisolated(unsafe) public let kVTProfileLevel_MP4V_Simple_L0: CFString = "kVTProfileLevel_MP4V_Simple_L0"
nonisolated(unsafe) public let kVTProfileLevel_MP4V_Simple_L1: CFString = "kVTProfileLevel_MP4V_Simple_L1"
nonisolated(unsafe) public let kVTProfileLevel_MP4V_Simple_L2: CFString = "kVTProfileLevel_MP4V_Simple_L2"
nonisolated(unsafe) public let kVTProfileLevel_MP4V_Simple_L3: CFString = "kVTProfileLevel_MP4V_Simple_L3"
nonisolated(unsafe) public let kVTProfileLevel_MP4V_AdvancedSimple_L0: CFString = "kVTProfileLevel_MP4V_AdvancedSimple_L0"
nonisolated(unsafe) public let kVTProfileLevel_MP4V_AdvancedSimple_L1: CFString = "kVTProfileLevel_MP4V_AdvancedSimple_L1"
nonisolated(unsafe) public let kVTProfileLevel_MP4V_AdvancedSimple_L2: CFString = "kVTProfileLevel_MP4V_AdvancedSimple_L2"
nonisolated(unsafe) public let kVTProfileLevel_MP4V_AdvancedSimple_L3: CFString = "kVTProfileLevel_MP4V_AdvancedSimple_L3"
nonisolated(unsafe) public let kVTProfileLevel_MP4V_AdvancedSimple_L4: CFString = "kVTProfileLevel_MP4V_AdvancedSimple_L4"
nonisolated(unsafe) public let kVTProfileLevel_MP4V_Main_L2: CFString = "kVTProfileLevel_MP4V_Main_L2"
nonisolated(unsafe) public let kVTProfileLevel_MP4V_Main_L3: CFString = "kVTProfileLevel_MP4V_Main_L3"
nonisolated(unsafe) public let kVTProfileLevel_MP4V_Main_L4: CFString = "kVTProfileLevel_MP4V_Main_L4"
nonisolated(unsafe) public let kVTProfileLevel_H263_Profile0_Level10: CFString = "kVTProfileLevel_H263_Profile0_Level10"
nonisolated(unsafe) public let kVTProfileLevel_H263_Profile0_Level45: CFString = "kVTProfileLevel_H263_Profile0_Level45"
nonisolated(unsafe) public let kVTProfileLevel_H263_Profile3_Level45: CFString = "kVTProfileLevel_H263_Profile3_Level45"
nonisolated(unsafe) public let kVTCompressionPropertyKey_NumberOfPendingFrames: CFString = "kVTCompressionPropertyKey_NumberOfPendingFrames"
nonisolated(unsafe) public let kVTCompressionPropertyKey_PixelBufferPoolIsShared: CFString = "kVTCompressionPropertyKey_PixelBufferPoolIsShared"
nonisolated(unsafe) public let kVTCompressionPropertyKey_VideoEncoderPixelBufferAttributes: CFString = "kVTCompressionPropertyKey_VideoEncoderPixelBufferAttributes"
nonisolated(unsafe) public let kVTCompressionPropertyKey_CameraCalibrationDataLensCollection: CFString = "kVTCompressionPropertyKey_CameraCalibrationDataLensCollection"
nonisolated(unsafe) public let kVTCompressionPropertyCameraCalibrationKey_ExtrinsicOrientationQuaternion: CFString = "kVTCompressionPropertyCameraCalibrationKey_ExtrinsicOrientationQuaternion"
nonisolated(unsafe) public let kVTCompressionPropertyCameraCalibrationKey_ExtrinsicOriginSource: CFString = "kVTCompressionPropertyCameraCalibrationKey_ExtrinsicOriginSource"
nonisolated(unsafe) public let kVTCameraCalibrationExtrinsicOriginSource_StereoCameraSystemBaseline: CFString = "kVTCameraCalibrationExtrinsicOriginSource_StereoCameraSystemBaseline"
nonisolated(unsafe) public let kVTCompressionPropertyCameraCalibrationKey_IntrinsicMatrix: CFString = "kVTCompressionPropertyCameraCalibrationKey_IntrinsicMatrix"
nonisolated(unsafe) public let kVTCompressionPropertyCameraCalibrationKey_IntrinsicMatrixProjectionOffset: CFString = "kVTCompressionPropertyCameraCalibrationKey_IntrinsicMatrixProjectionOffset"
nonisolated(unsafe) public let kVTCompressionPropertyCameraCalibrationKey_IntrinsicMatrixReferenceDimensions: CFString = "kVTCompressionPropertyCameraCalibrationKey_IntrinsicMatrixReferenceDimensions"
nonisolated(unsafe) public let kVTCompressionPropertyCameraCalibrationKey_LensAlgorithmKind: CFString = "kVTCompressionPropertyCameraCalibrationKey_LensAlgorithmKind"
nonisolated(unsafe) public let kVTCameraCalibrationLensAlgorithmKind_ParametricLens: CFString = "kVTCameraCalibrationLensAlgorithmKind_ParametricLens"
nonisolated(unsafe) public let kVTCompressionPropertyCameraCalibrationKey_LensDistortions: CFString = "kVTCompressionPropertyCameraCalibrationKey_LensDistortions"
nonisolated(unsafe) public let kVTCompressionPropertyCameraCalibrationKey_LensDomain: CFString = "kVTCompressionPropertyCameraCalibrationKey_LensDomain"
nonisolated(unsafe) public let kVTCameraCalibrationLensDomain_Color: CFString = "kVTCameraCalibrationLensDomain_Color"
nonisolated(unsafe) public let kVTCompressionPropertyCameraCalibrationKey_LensFrameAdjustmentsPolynomialX: CFString = "kVTCompressionPropertyCameraCalibrationKey_LensFrameAdjustmentsPolynomialX"
nonisolated(unsafe) public let kVTCompressionPropertyCameraCalibrationKey_LensFrameAdjustmentsPolynomialY: CFString = "kVTCompressionPropertyCameraCalibrationKey_LensFrameAdjustmentsPolynomialY"
nonisolated(unsafe) public let kVTCompressionPropertyCameraCalibrationKey_LensIdentifier: CFString = "kVTCompressionPropertyCameraCalibrationKey_LensIdentifier"
nonisolated(unsafe) public let kVTCompressionPropertyCameraCalibrationKey_LensRole: CFString = "kVTCompressionPropertyCameraCalibrationKey_LensRole"
nonisolated(unsafe) public let kVTCameraCalibrationLensRole_Left: CFString = "kVTCameraCalibrationLensRole_Left"
nonisolated(unsafe) public let kVTCameraCalibrationLensRole_Mono: CFString = "kVTCameraCalibrationLensRole_Mono"
nonisolated(unsafe) public let kVTCameraCalibrationLensRole_Right: CFString = "kVTCameraCalibrationLensRole_Right"
nonisolated(unsafe) public let kVTCompressionPropertyCameraCalibrationKey_RadialAngleLimit: CFString = "kVTCompressionPropertyCameraCalibrationKey_RadialAngleLimit"
nonisolated(unsafe) public let kVTCompressionPropertyKey_AspectRatio16x9: CFString = "kVTCompressionPropertyKey_AspectRatio16x9"
nonisolated(unsafe) public let kVTCompressionPropertyKey_CleanAperture: CFString = "kVTCompressionPropertyKey_CleanAperture"
nonisolated(unsafe) public let kVTCompressionPropertyKey_FieldCount: CFString = "kVTCompressionPropertyKey_FieldCount"
nonisolated(unsafe) public let kVTCompressionPropertyKey_FieldDetail: CFString = "kVTCompressionPropertyKey_FieldDetail"
nonisolated(unsafe) public let kVTCompressionPropertyKey_PixelAspectRatio: CFString = "kVTCompressionPropertyKey_PixelAspectRatio"
nonisolated(unsafe) public let kVTCompressionPropertyKey_ProgressiveScan: CFString = "kVTCompressionPropertyKey_ProgressiveScan"
nonisolated(unsafe) public let kVTCompressionPropertyKey_AlphaChannelMode: CFString = "kVTCompressionPropertyKey_AlphaChannelMode"
nonisolated(unsafe) public let kVTAlphaChannelMode_StraightAlpha: CFString = "kVTAlphaChannelMode_StraightAlpha"
nonisolated(unsafe) public let kVTAlphaChannelMode_PremultipliedAlpha: CFString = "kVTAlphaChannelMode_PremultipliedAlpha"
nonisolated(unsafe) public let kVTCompressionPropertyKey_ContentLightLevelInfo: CFString = "kVTCompressionPropertyKey_ContentLightLevelInfo"
nonisolated(unsafe) public let kVTCompressionPropertyKey_GammaLevel: CFString = "kVTCompressionPropertyKey_GammaLevel"
nonisolated(unsafe) public let kVTCompressionPropertyKey_ICCProfile: CFString = "kVTCompressionPropertyKey_ICCProfile"
nonisolated(unsafe) public let kVTCompressionPropertyKey_MasteringDisplayColorVolume: CFString = "kVTCompressionPropertyKey_MasteringDisplayColorVolume"
nonisolated(unsafe) public let kVTCompressionPreset_Balanced: CFString = "kVTCompressionPreset_Balanced"
nonisolated(unsafe) public let kVTCompressionPreset_HighQuality: CFString = "kVTCompressionPreset_HighQuality"
nonisolated(unsafe) public let kVTCompressionPreset_HighSpeed: CFString = "kVTCompressionPreset_HighSpeed"
nonisolated(unsafe) public let kVTCompressionPreset_VideoConferencing: CFString = "kVTCompressionPreset_VideoConferencing"
nonisolated(unsafe) public let kVTCompressionPropertyKey_SupportedPresetDictionaries: CFString = "kVTCompressionPropertyKey_SupportedPresetDictionaries"
nonisolated(unsafe) public let kVTCompressionPropertyKey_EncoderID: CFString = "kVTCompressionPropertyKey_EncoderID"
nonisolated(unsafe) public let kVTVideoEncoderSpecification_EnableHardwareAcceleratedVideoEncoder: CFString = "kVTVideoEncoderSpecification_EnableHardwareAcceleratedVideoEncoder"
nonisolated(unsafe) public let kVTVideoEncoderSpecification_EnableLowLatencyRateControl: CFString = "kVTVideoEncoderSpecification_EnableLowLatencyRateControl"
nonisolated(unsafe) public let kVTVideoEncoderSpecification_EncoderID: CFString = "kVTVideoEncoderSpecification_EncoderID"
nonisolated(unsafe) public let kVTVideoEncoderSpecification_PreferredEncoderGPURegistryID: CFString = "kVTVideoEncoderSpecification_PreferredEncoderGPURegistryID"
nonisolated(unsafe) public let kVTVideoEncoderSpecification_RequiredEncoderGPURegistryID: CFString = "kVTVideoEncoderSpecification_RequiredEncoderGPURegistryID"
nonisolated(unsafe) public let kVTVideoEncoderSpecification_RequireHardwareAcceleratedVideoEncoder: CFString = "kVTVideoEncoderSpecification_RequireHardwareAcceleratedVideoEncoder"
nonisolated(unsafe) public let kVTCompressionPropertyKey_ExpectedDuration: CFString = "kVTCompressionPropertyKey_ExpectedDuration"
nonisolated(unsafe) public let kVTCompressionPropertyKey_MaximumRealTimeFrameRate: CFString = "kVTCompressionPropertyKey_MaximumRealTimeFrameRate"
nonisolated(unsafe) public let kVTCompressionPropertyKey_PrioritizeEncodingSpeedOverQuality: CFString = "kVTCompressionPropertyKey_PrioritizeEncodingSpeedOverQuality"
nonisolated(unsafe) public let kVTCompressionPropertyKey_ReferenceBufferCount: CFString = "kVTCompressionPropertyKey_ReferenceBufferCount"
nonisolated(unsafe) public let kVTCompressionPropertyKey_SourceFrameCount: CFString = "kVTCompressionPropertyKey_SourceFrameCount"
nonisolated(unsafe) public let kVTCompressionPropertyKey_SuggestedLookAheadFrameCount: CFString = "kVTCompressionPropertyKey_SuggestedLookAheadFrameCount"
nonisolated(unsafe) public let kVTCompressionPropertyKey_AllowOpenGOP: CFString = "kVTCompressionPropertyKey_AllowOpenGOP"
nonisolated(unsafe) public let kVTCompressionPropertyKey_UsingGPURegistryID: CFString = "kVTCompressionPropertyKey_UsingGPURegistryID"
nonisolated(unsafe) public let kVTCompressionPropertyKey_UsingHardwareAcceleratedVideoEncoder: CFString = "kVTCompressionPropertyKey_UsingHardwareAcceleratedVideoEncoder"
nonisolated(unsafe) public let kVTCompressionPropertyKey_EnableLTR: CFString = "kVTCompressionPropertyKey_EnableLTR"
nonisolated(unsafe) public let kVTEncodeFrameOptionKey_AcknowledgedLTRTokens: CFString = "kVTEncodeFrameOptionKey_AcknowledgedLTRTokens"
nonisolated(unsafe) public let kVTEncodeFrameOptionKey_ForceLTRRefresh: CFString = "kVTEncodeFrameOptionKey_ForceLTRRefresh"
nonisolated(unsafe) public let kVTSampleAttachmentKey_RequireLTRAcknowledgementToken: CFString = "kVTSampleAttachmentKey_RequireLTRAcknowledgementToken"
nonisolated(unsafe) public let kVTCompressionPropertyKey_MultiPassStorage: CFString = "kVTCompressionPropertyKey_MultiPassStorage"
nonisolated(unsafe) public let kVTCompressionPropertyKey_MVHEVCLeftAndRightViewIDs: CFString = "kVTCompressionPropertyKey_MVHEVCLeftAndRightViewIDs"
nonisolated(unsafe) public let kVTCompressionPropertyKey_MVHEVCVideoLayerIDs: CFString = "kVTCompressionPropertyKey_MVHEVCVideoLayerIDs"
nonisolated(unsafe) public let kVTCompressionPropertyKey_MVHEVCViewIDs: CFString = "kVTCompressionPropertyKey_MVHEVCViewIDs"
nonisolated(unsafe) public let kVTCompressionPropertyKey_RecommendedParallelizationLimit: CFString = "kVTCompressionPropertyKey_RecommendedParallelizationLimit"
nonisolated(unsafe) public let kVTCompressionPropertyKey_RecommendedParallelizedSubdivisionMinimumDuration: CFString = "kVTCompressionPropertyKey_RecommendedParallelizedSubdivisionMinimumDuration"
nonisolated(unsafe) public let kVTCompressionPropertyKey_RecommendedParallelizedSubdivisionMinimumFrameCount: CFString = "kVTCompressionPropertyKey_RecommendedParallelizedSubdivisionMinimumFrameCount"
nonisolated(unsafe) public let kVTEncodeFrameOptionKey_BaseFrameQP: CFString = "kVTEncodeFrameOptionKey_BaseFrameQP"
nonisolated(unsafe) public let kVTCompressionPropertyKey_PixelTransferProperties: CFString = "kVTCompressionPropertyKey_PixelTransferProperties"
nonisolated(unsafe) public let kVTCompressionPropertyKey_CalculateMeanSquaredError: CFString = "kVTCompressionPropertyKey_CalculateMeanSquaredError"
nonisolated(unsafe) public let kVTSampleAttachmentKey_QualityMetrics: CFString = "kVTSampleAttachmentKey_QualityMetrics"
nonisolated(unsafe) public let kVTSampleAttachmentQualityMetricsKey_ChromaBlueMeanSquaredError: CFString = "kVTSampleAttachmentQualityMetricsKey_ChromaBlueMeanSquaredError"
nonisolated(unsafe) public let kVTSampleAttachmentQualityMetricsKey_ChromaRedMeanSquaredError: CFString = "kVTSampleAttachmentQualityMetricsKey_ChromaRedMeanSquaredError"
nonisolated(unsafe) public let kVTSampleAttachmentQualityMetricsKey_LumaMeanSquaredError: CFString = "kVTSampleAttachmentQualityMetricsKey_LumaMeanSquaredError"
nonisolated(unsafe) public let kVTCompressionPropertyKey_MaxAllowedFrameQP: CFString = "kVTCompressionPropertyKey_MaxAllowedFrameQP"
nonisolated(unsafe) public let kVTCompressionPropertyKey_MinAllowedFrameQP: CFString = "kVTCompressionPropertyKey_MinAllowedFrameQP"
nonisolated(unsafe) public let kVTCompressionPropertyKey_SpatialAdaptiveQPLevel: CFString = "kVTCompressionPropertyKey_SpatialAdaptiveQPLevel"
public let kVTQPModulationLevel_Default: Int = -1
public let kVTQPModulationLevel_Disable: Int = 0
nonisolated(unsafe) public let kVTCompressionPropertyKey_SupportsBaseFrameQP: CFString = "kVTCompressionPropertyKey_SupportsBaseFrameQP"
nonisolated(unsafe) public let kVTCompressionPropertyKey_EstimatedAverageBytesPerFrame: CFString = "kVTCompressionPropertyKey_EstimatedAverageBytesPerFrame"
nonisolated(unsafe) public let kVTCompressionPropertyKey_MoreFramesAfterEnd: CFString = "kVTCompressionPropertyKey_MoreFramesAfterEnd"
nonisolated(unsafe) public let kVTCompressionPropertyKey_MoreFramesBeforeStart: CFString = "kVTCompressionPropertyKey_MoreFramesBeforeStart"
nonisolated(unsafe) public let kVTCompressionPropertyKey_TargetQualityForAlpha: CFString = "kVTCompressionPropertyKey_TargetQualityForAlpha"
nonisolated(unsafe) public let kVTCompressionPropertyKey_VariableBitRate: CFString = "kVTCompressionPropertyKey_VariableBitRate"
nonisolated(unsafe) public let kVTCompressionPropertyKey_VBVBufferDuration: CFString = "kVTCompressionPropertyKey_VBVBufferDuration"
nonisolated(unsafe) public let kVTCompressionPropertyKey_VBVInitialDelayPercentage: CFString = "kVTCompressionPropertyKey_VBVInitialDelayPercentage"
nonisolated(unsafe) public let kVTCompressionPropertyKey_VBVMaxBitRate: CFString = "kVTCompressionPropertyKey_VBVMaxBitRate"
public let kVTUnlimitedFrameDelayCount: Int = -1
nonisolated(unsafe) public let kVTCompressionPropertyKey_MaxH264SliceBytes: CFString = "kVTCompressionPropertyKey_MaxH264SliceBytes"
nonisolated(unsafe) public let kVTCompressionPropertyKey_MaximizePowerEfficiency: CFString = "kVTCompressionPropertyKey_MaximizePowerEfficiency"
nonisolated(unsafe) public let kVTCompressionPropertyKey_BaseLayerBitRateFraction: CFString = "kVTCompressionPropertyKey_BaseLayerBitRateFraction"
nonisolated(unsafe) public let kVTCompressionPropertyKey_BaseLayerFrameRate: CFString = "kVTCompressionPropertyKey_BaseLayerFrameRate"
nonisolated(unsafe) public let kVTCompressionPropertyKey_BaseLayerFrameRateFraction: CFString = "kVTCompressionPropertyKey_BaseLayerFrameRateFraction"
nonisolated(unsafe) public let kVTCompressionPropertyKey_HasLeftStereoEyeView: CFString = "kVTCompressionPropertyKey_HasLeftStereoEyeView"
nonisolated(unsafe) public let kVTCompressionPropertyKey_HasRightStereoEyeView: CFString = "kVTCompressionPropertyKey_HasRightStereoEyeView"
nonisolated(unsafe) public let kVTCompressionPropertyKey_HeroEye: CFString = "kVTCompressionPropertyKey_HeroEye"
nonisolated(unsafe) public let kVTHeroEye_Left: CFString = "kVTHeroEye_Left"
nonisolated(unsafe) public let kVTHeroEye_Right: CFString = "kVTHeroEye_Right"
nonisolated(unsafe) public let kVTCompressionPropertyKey_HorizontalDisparityAdjustment: CFString = "kVTCompressionPropertyKey_HorizontalDisparityAdjustment"
nonisolated(unsafe) public let kVTCompressionPropertyKey_HorizontalFieldOfView: CFString = "kVTCompressionPropertyKey_HorizontalFieldOfView"
nonisolated(unsafe) public let kVTCompressionPropertyKey_ProjectionKind: CFString = "kVTCompressionPropertyKey_ProjectionKind"
nonisolated(unsafe) public let kVTProjectionKind_Rectilinear: CFString = "kVTProjectionKind_Rectilinear"
nonisolated(unsafe) public let kVTProjectionKind_Equirectangular: CFString = "kVTProjectionKind_Equirectangular"
nonisolated(unsafe) public let kVTProjectionKind_HalfEquirectangular: CFString = "kVTProjectionKind_HalfEquirectangular"
nonisolated(unsafe) public let kVTProjectionKind_ParametricImmersive: CFString = "kVTProjectionKind_ParametricImmersive"
nonisolated(unsafe) public let kVTCompressionPropertyKey_StereoCameraBaseline: CFString = "kVTCompressionPropertyKey_StereoCameraBaseline"
nonisolated(unsafe) public let kVTCompressionPropertyKey_ViewPackingKind: CFString = "kVTCompressionPropertyKey_ViewPackingKind"
nonisolated(unsafe) public let kVTViewPackingKind_SideBySide: CFString = "kVTViewPackingKind_SideBySide"
nonisolated(unsafe) public let kVTViewPackingKind_OverUnder: CFString = "kVTViewPackingKind_OverUnder"
public func VTCompressionSessionGetPixelBufferPool(_ a: VTCompressionSession) -> CVPixelBufferPool? { _idle(); return nil }
public func VTIsStereoMVHEVCEncodeSupported() -> Bool { _idle(); return false }
@discardableResult public func VTCompressionSessionBeginPass(_ a: VTCompressionSession, flags: VTCompressionSessionOptionFlags, _ c: UnsafeMutablePointer<UInt32>?) -> OSStatus { _idle(); return -4 }
public func VTCompressionSessionEndPass(_ a: VTCompressionSession, furtherPassesRequestedOut: UnsafeMutablePointer<DarwinBoolean>? = nil, _ c: UnsafeMutablePointer<UInt32>?) -> OSStatus { _idle(); return -4 }
@discardableResult public func VTCompressionSessionGetTimeRangesForNextPass(_ a: VTCompressionSession, timeRangeCountOut: UnsafeMutablePointer<CMItemCount>, timeRangeArrayOut: UnsafeMutablePointer<UnsafePointer<CMTimeRange>?>) -> OSStatus { _idle(); return -4 }
public func VTCompressionSessionGetTypeID() -> CFTypeID { _missing("VTCompressionSessionGetTypeID") }
@discardableResult public func VTDecompressionSessionCreate(allocator: CFAllocator? = nil, formatDescription: CMVideoFormatDescription, decoderSpecification: CFDictionary? = nil, imageBufferAttributes: CFDictionary? = nil, decompressionSessionOut: UnsafeMutablePointer<VTDecompressionSession?>) -> OSStatus { _idle(); return -4 }
nonisolated(unsafe) public let kVTDecompressionPropertyKey_MaxOutputPresentationTimeStampOfFramesBeingDecoded: CFString = "kVTDecompressionPropertyKey_MaxOutputPresentationTimeStampOfFramesBeingDecoded"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_MinOutputPresentationTimeStampOfFramesBeingDecoded: CFString = "kVTDecompressionPropertyKey_MinOutputPresentationTimeStampOfFramesBeingDecoded"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_NumberOfFramesBeingDecoded: CFString = "kVTDecompressionPropertyKey_NumberOfFramesBeingDecoded"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_ContentHasInterframeDependencies: CFString = "kVTDecompressionPropertyKey_ContentHasInterframeDependencies"
nonisolated(unsafe) public let kVTDecompressionProperty_TemporalLevelLimit: CFString = "kVTDecompressionProperty_TemporalLevelLimit"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_AllowBitstreamToChangeFrameDimensions: CFString = "kVTDecompressionPropertyKey_AllowBitstreamToChangeFrameDimensions"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_DeinterlaceMode: CFString = "kVTDecompressionPropertyKey_DeinterlaceMode"
nonisolated(unsafe) public let kVTDecompressionProperty_DeinterlaceMode_VerticalFilter: CFString = "kVTDecompressionProperty_DeinterlaceMode_VerticalFilter"
nonisolated(unsafe) public let kVTDecompressionProperty_DeinterlaceMode_Temporal: CFString = "kVTDecompressionProperty_DeinterlaceMode_Temporal"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_FieldMode: CFString = "kVTDecompressionPropertyKey_FieldMode"
nonisolated(unsafe) public let kVTDecompressionProperty_FieldMode_BothFields: CFString = "kVTDecompressionProperty_FieldMode_BothFields"
nonisolated(unsafe) public let kVTDecompressionProperty_FieldMode_BottomFieldOnly: CFString = "kVTDecompressionProperty_FieldMode_BottomFieldOnly"
nonisolated(unsafe) public let kVTDecompressionProperty_FieldMode_DeinterlaceFields: CFString = "kVTDecompressionProperty_FieldMode_DeinterlaceFields"
nonisolated(unsafe) public let kVTDecompressionProperty_FieldMode_SingleField: CFString = "kVTDecompressionProperty_FieldMode_SingleField"
nonisolated(unsafe) public let kVTDecompressionProperty_FieldMode_TopFieldOnly: CFString = "kVTDecompressionProperty_FieldMode_TopFieldOnly"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_MaximizePowerEfficiency: CFString = "kVTDecompressionPropertyKey_MaximizePowerEfficiency"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_OnlyTheseFrames: CFString = "kVTDecompressionPropertyKey_OnlyTheseFrames"
nonisolated(unsafe) public let kVTDecompressionProperty_OnlyTheseFrames_AllFrames: CFString = "kVTDecompressionProperty_OnlyTheseFrames_AllFrames"
nonisolated(unsafe) public let kVTDecompressionProperty_OnlyTheseFrames_IFrames: CFString = "kVTDecompressionProperty_OnlyTheseFrames_IFrames"
nonisolated(unsafe) public let kVTDecompressionProperty_OnlyTheseFrames_KeyFrames: CFString = "kVTDecompressionProperty_OnlyTheseFrames_KeyFrames"
nonisolated(unsafe) public let kVTDecompressionProperty_OnlyTheseFrames_NonDroppableFrames: CFString = "kVTDecompressionProperty_OnlyTheseFrames_NonDroppableFrames"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_PixelFormatsWithReducedResolutionSupport: CFString = "kVTDecompressionPropertyKey_PixelFormatsWithReducedResolutionSupport"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_RealTime: CFString = "kVTDecompressionPropertyKey_RealTime"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_ReducedCoefficientDecode: CFString = "kVTDecompressionPropertyKey_ReducedCoefficientDecode"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_ReducedFrameDelivery: CFString = "kVTDecompressionPropertyKey_ReducedFrameDelivery"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_ReducedResolutionDecode: CFString = "kVTDecompressionPropertyKey_ReducedResolutionDecode"
nonisolated(unsafe) public let kVTDecompressionResolutionKey_Width: CFString = "kVTDecompressionResolutionKey_Width"
nonisolated(unsafe) public let kVTDecompressionResolutionKey_Height: CFString = "kVTDecompressionResolutionKey_Height"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_SuggestedQualityOfServiceTiers: CFString = "kVTDecompressionPropertyKey_SuggestedQualityOfServiceTiers"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_SupportedPixelFormatsOrderedByPerformance: CFString = "kVTDecompressionPropertyKey_SupportedPixelFormatsOrderedByPerformance"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_SupportedPixelFormatsOrderedByQuality: CFString = "kVTDecompressionPropertyKey_SupportedPixelFormatsOrderedByQuality"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_ThreadCount: CFString = "kVTDecompressionPropertyKey_ThreadCount"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_UsingHardwareAcceleratedVideoDecoder: CFString = "kVTDecompressionPropertyKey_UsingHardwareAcceleratedVideoDecoder"
nonisolated(unsafe) public let kVTVideoDecoderSpecification_EnableHardwareAcceleratedVideoDecoder: CFString = "kVTVideoDecoderSpecification_EnableHardwareAcceleratedVideoDecoder"
nonisolated(unsafe) public let kVTVideoDecoderSpecification_RequireHardwareAcceleratedVideoDecoder: CFString = "kVTVideoDecoderSpecification_RequireHardwareAcceleratedVideoDecoder"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_RequestedMVHEVCVideoLayerIDs: CFString = "kVTDecompressionPropertyKey_RequestedMVHEVCVideoLayerIDs"
nonisolated(unsafe) public let kVTDecodeFrameOptionKey_ContentAnalyzerCropRectangle: CFString = "kVTDecodeFrameOptionKey_ContentAnalyzerCropRectangle"
nonisolated(unsafe) public let kVTDecodeFrameOptionKey_ContentAnalyzerRotation: CFString = "kVTDecodeFrameOptionKey_ContentAnalyzerRotation"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_OutputPoolRequestedMinimumBufferCount: CFString = "kVTDecompressionPropertyKey_OutputPoolRequestedMinimumBufferCount"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_PixelBufferPool: CFString = "kVTDecompressionPropertyKey_PixelBufferPool"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_PixelBufferPoolIsShared: CFString = "kVTDecompressionPropertyKey_PixelBufferPoolIsShared"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_DecoderProducesRAWOutput: CFString = "kVTDecompressionPropertyKey_DecoderProducesRAWOutput"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_GeneratePerFrameHDRDisplayMetadata: CFString = "kVTDecompressionPropertyKey_GeneratePerFrameHDRDisplayMetadata"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_PixelTransferProperties: CFString = "kVTDecompressionPropertyKey_PixelTransferProperties"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_PropagatePerFrameHDRDisplayMetadata: CFString = "kVTDecompressionPropertyKey_PropagatePerFrameHDRDisplayMetadata"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_RequestRAWOutput: CFString = "kVTDecompressionPropertyKey_RequestRAWOutput"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_UsingGPURegistryID: CFString = "kVTDecompressionPropertyKey_UsingGPURegistryID"
nonisolated(unsafe) public let kVTVideoDecoderSpecification_PreferredDecoderGPURegistryID: CFString = "kVTVideoDecoderSpecification_PreferredDecoderGPURegistryID"
nonisolated(unsafe) public let kVTVideoDecoderSpecification_RequiredDecoderGPURegistryID: CFString = "kVTVideoDecoderSpecification_RequiredDecoderGPURegistryID"
public func VTVideoDecoderExtensionProperties(_ a: CMFormatDescription) throws -> [VTExtensionPropertiesKey : Any] { throw _unavailable() }
@discardableResult public func VTDecompressionSessionDecodeFrame(_ a: VTDecompressionSession, sampleBuffer: CMSampleBuffer, flags: VTDecodeFrameFlags, frameOptions: CFDictionary? = nil, frameRefcon: UnsafeMutableRawPointer? = nil, infoFlagsOut: UnsafeMutablePointer<VTDecodeInfoFlags>? = nil) -> OSStatus { _idle(); return -4 }
public func VTDecompressionSessionCopyBlackPixelBuffer(_ a: VTDecompressionSession, pixelBufferOut: UnsafeMutablePointer<CVPixelBuffer?>) -> OSStatus { _idle(); return -4 }
public func VTIsStereoMVHEVCDecodeSupported() -> Bool { _idle(); return false }
public func VTDecompressionSessionGetTypeID() -> CFTypeID { _missing("VTDecompressionSessionGetTypeID") }
@discardableResult public func VTFrameSiloCreate(allocator: CFAllocator? = nil, fileURL: CFURL? = nil, timeRange: CMTimeRange, options: CFDictionary? = nil, frameSiloOut: UnsafeMutablePointer<VTFrameSilo?>) -> OSStatus { _idle(); return -4 }
public func VTFrameSiloAddSampleBuffer(_ a: VTFrameSilo, sampleBuffer: CMSampleBuffer) -> OSStatus { _idle(); return -4 }
@discardableResult public func VTFrameSiloSetTimeRangesForNextPass(_ a: VTFrameSilo, timeRangeCount: CMItemCount, timeRangeArray: UnsafePointer<CMTimeRange>) -> OSStatus { _idle(); return -4 }
@discardableResult public func VTFrameSiloCallBlockForEachSampleBuffer(_ a: VTFrameSilo, in b: CMTimeRange, handler: @escaping (CMSampleBuffer) -> OSStatus) -> OSStatus { _idle(); return -4 }
@discardableResult public func VTFrameSiloCallFunctionForEachSampleBuffer(_ a: VTFrameSilo, in b: CMTimeRange, refcon: UnsafeMutableRawPointer? = nil, callback: @escaping (UnsafeMutableRawPointer?, CMSampleBuffer) -> OSStatus) -> OSStatus { _idle(); return -4 }
public func VTFrameSiloGetProgressOfCurrentPass(_ a: VTFrameSilo, progressOut: UnsafeMutablePointer<Float32>) -> OSStatus { _idle(); return -4 }
public func VTFrameSiloGetTypeID() -> CFTypeID { _missing("VTFrameSiloGetTypeID") }
@discardableResult public func VTMultiPassStorageCreate(allocator: CFAllocator? = nil, fileURL: CFURL? = nil, timeRange: CMTimeRange, options: CFDictionary? = nil, multiPassStorageOut: UnsafeMutablePointer<VTMultiPassStorage?>) -> OSStatus { _idle(); return -4 }
public func VTMultiPassStorageClose(_ a: VTMultiPassStorage) -> OSStatus { _idle(); return -4 }
public func VTMultiPassStorageGetTypeID() -> CFTypeID { _missing("VTMultiPassStorageGetTypeID") }
nonisolated(unsafe) public let kVTMultiPassStorageCreationOption_DoNotDelete: CFString = "kVTMultiPassStorageCreationOption_DoNotDelete"
nonisolated(unsafe) public let kVTPixelTransferPropertyKey_DestinationCleanAperture: CFString = "kVTPixelTransferPropertyKey_DestinationCleanAperture"
nonisolated(unsafe) public let kVTPixelTransferPropertyKey_DestinationPixelAspectRatio: CFString = "kVTPixelTransferPropertyKey_DestinationPixelAspectRatio"
nonisolated(unsafe) public let kVTDownsamplingMode_Average: CFString = "kVTDownsamplingMode_Average"
nonisolated(unsafe) public let kVTDownsamplingMode_Decimate: CFString = "kVTDownsamplingMode_Decimate"
nonisolated(unsafe) public let kVTPixelTransferPropertyKey_DestinationColorPrimaries: CFString = "kVTPixelTransferPropertyKey_DestinationColorPrimaries"
nonisolated(unsafe) public let kVTPixelTransferPropertyKey_DestinationTransferFunction: CFString = "kVTPixelTransferPropertyKey_DestinationTransferFunction"
nonisolated(unsafe) public let kVTPixelTransferPropertyKey_DestinationICCProfile: CFString = "kVTPixelTransferPropertyKey_DestinationICCProfile"
nonisolated(unsafe) public let kVTPixelTransferPropertyKey_DestinationYCbCrMatrix: CFString = "kVTPixelTransferPropertyKey_DestinationYCbCrMatrix"
public func VTPixelTransferSessionGetTypeID() -> CFTypeID { _missing("VTPixelTransferSessionGetTypeID") }
nonisolated(unsafe) public let kVTPixelRotationPropertyKey_FlipVerticalOrientation: CFString = "kVTPixelRotationPropertyKey_FlipVerticalOrientation"
nonisolated(unsafe) public let kVTPixelRotationPropertyKey_FlipHorizontalOrientation: CFString = "kVTPixelRotationPropertyKey_FlipHorizontalOrientation"
public func VTPixelRotationSessionGetTypeID() -> CFTypeID { _missing("VTPixelRotationSessionGetTypeID") }
public func VTRegisterProfessionalVideoWorkflowVideoEncoders() { _idle() }
public func VTRegisterProfessionalVideoWorkflowVideoDecoders() { _idle() }
public func VTRegisterSupplementalVideoDecoderIfAvailable(_ a: CMVideoCodecType) { _idle() }
@discardableResult public func VTCopySupportedPropertyDictionaryForEncoder(width: Int32, height: Int32, codecType: CMVideoCodecType, encoderSpecification: CFDictionary? = nil, encoderIDOut: UnsafeMutablePointer<CFString?>? = nil, supportedPropertiesOut: UnsafeMutablePointer<CFDictionary?>? = nil) -> OSStatus { _idle(); return -4 }
nonisolated(unsafe) public let kVTVideoEncoderList_EncoderID: CFString = "kVTVideoEncoderList_EncoderID"
nonisolated(unsafe) public let kVTVideoEncoderList_EncoderName: CFString = "kVTVideoEncoderList_EncoderName"
nonisolated(unsafe) public let kVTVideoEncoderList_DisplayName: CFString = "kVTVideoEncoderList_DisplayName"
nonisolated(unsafe) public let kVTVideoEncoderList_CodecType: CFString = "kVTVideoEncoderList_CodecType"
nonisolated(unsafe) public let kVTVideoEncoderList_CodecName: CFString = "kVTVideoEncoderList_CodecName"
nonisolated(unsafe) public let kVTVideoEncoderList_GPURegistryID: CFString = "kVTVideoEncoderList_GPURegistryID"
nonisolated(unsafe) public let kVTVideoEncoderList_InstanceLimit: CFString = "kVTVideoEncoderList_InstanceLimit"
nonisolated(unsafe) public let kVTVideoEncoderList_IsHardwareAccelerated: CFString = "kVTVideoEncoderList_IsHardwareAccelerated"
nonisolated(unsafe) public let kVTVideoEncoderList_PerformanceRating: CFString = "kVTVideoEncoderList_PerformanceRating"
nonisolated(unsafe) public let kVTVideoEncoderList_QualityRating: CFString = "kVTVideoEncoderList_QualityRating"
nonisolated(unsafe) public let kVTVideoEncoderList_SupportedSelectionProperties: CFString = "kVTVideoEncoderList_SupportedSelectionProperties"
nonisolated(unsafe) public let kVTVideoEncoderList_SupportsFrameReordering: CFString = "kVTVideoEncoderList_SupportsFrameReordering"
nonisolated(unsafe) public let kVTVideoEncoderListOption_IncludeStandardDefinitionDVEncoders: CFString = "kVTVideoEncoderListOption_IncludeStandardDefinitionDVEncoders"
nonisolated(unsafe) public let kVTPropertyTypeKey: CFString = "kVTPropertyTypeKey"
nonisolated(unsafe) public let kVTPropertyType_Boolean: CFString = "kVTPropertyType_Boolean"
nonisolated(unsafe) public let kVTPropertyType_Enumeration: CFString = "kVTPropertyType_Enumeration"
nonisolated(unsafe) public let kVTPropertyType_Number: CFString = "kVTPropertyType_Number"
nonisolated(unsafe) public let kVTPropertyReadWriteStatusKey: CFString = "kVTPropertyReadWriteStatusKey"
nonisolated(unsafe) public let kVTPropertyReadWriteStatus_ReadOnly: CFString = "kVTPropertyReadWriteStatus_ReadOnly"
nonisolated(unsafe) public let kVTPropertyReadWriteStatus_ReadWrite: CFString = "kVTPropertyReadWriteStatus_ReadWrite"
nonisolated(unsafe) public let kVTPropertyShouldBeSerializedKey: CFString = "kVTPropertyShouldBeSerializedKey"
nonisolated(unsafe) public let kVTPropertySupportedValueListKey: CFString = "kVTPropertySupportedValueListKey"
nonisolated(unsafe) public let kVTPropertySupportedValueMaximumKey: CFString = "kVTPropertySupportedValueMaximumKey"
nonisolated(unsafe) public let kVTPropertySupportedValueMinimumKey: CFString = "kVTPropertySupportedValueMinimumKey"
nonisolated(unsafe) public let kVTPropertyDocumentationKey: CFString = "kVTPropertyDocumentationKey"
public let kVTColorCorrectionImageRotationFailedErr: OSStatus = -12219
public let kVTColorCorrectionPixelTransferFailedErr: OSStatus = -12212
public let kVTColorSyncTransformConvertFailedErr: OSStatus = -12919
public let kVTCouldNotCreateColorCorrectionDataErr: OSStatus = -12918
public let kVTCouldNotFindExtensionErr: OSStatus = -19510
public let kVTCouldNotFindTemporalFilterErr: OSStatus = -12217
public let kVTCouldNotOutputTaggedBufferGroupErr: OSStatus = -17699
public let kVTExtensionConflictErr: OSStatus = -19511
public let kVTExtensionDisabledErr: OSStatus = -17697
public let kVTFrameSiloInvalidTimeRangeErr: OSStatus = -12216
public let kVTFrameSiloInvalidTimeStampErr: OSStatus = -12215
public let kVTImageRotationNotSupportedErr: OSStatus = -12914
public let kVTMultiPassStorageIdentifierMismatchErr: OSStatus = -12213
public let kVTMultiPassStorageInvalidErr: OSStatus = -12214
public let kVTPixelTransferNotPermittedErr: OSStatus = -12218
public let kVTSessionMalfunctionErr: OSStatus = -17691
public let kVTVideoDecoderAuthorizationErr: OSStatus = -12210
public let kVTVideoDecoderCallbackMessagingErr: OSStatus = -17695
public let kVTVideoDecoderNeedsRosettaErr: OSStatus = -17692
public let kVTVideoDecoderReferenceMissingErr: OSStatus = -17694
public let kVTVideoDecoderRemovedErr: OSStatus = -17690
public let kVTVideoDecoderUnknownErr: OSStatus = -17696
public let kVTVideoEncoderAuthorizationErr: OSStatus = -12211
public let kVTVideoEncoderAutoWhiteBalanceNotLockedErr: OSStatus = -19512
public let kVTVideoEncoderMVHEVCVideoLayerIDsMismatchErr: OSStatus = -17698
public let kVTVideoEncoderNeedsRosettaErr: OSStatus = -17693
public let VT_SUPPORT_COLORSYNC_PIXEL_TRANSFER: Bool = false
nonisolated(unsafe) public let kVTCompressionPreset_ConsistentQuality: CFString = "kVTCompressionPreset_ConsistentQuality"
nonisolated(unsafe) public let kVTCompressionPropertyKey_ConstantQualityFactor: CFString = "kVTCompressionPropertyKey_ConstantQualityFactor"
nonisolated(unsafe) public let kVTCompressionPropertyKey_LogTransferFunction: CFString = "kVTCompressionPropertyKey_LogTransferFunction"
nonisolated(unsafe) public let kVTDecompressionPropertyKey_EnableStrictBitstreamValidation: CFString = "kVTDecompressionPropertyKey_EnableStrictBitstreamValidation"
public let kVTLogTransferFunctionMismatchErr: OSStatus = -19513
nonisolated(unsafe) public let kVTProjectionKind_AppleImmersiveVideo: CFString = "kVTProjectionKind_AppleImmersiveVideo"
