// The names of Apple's CreateMLComponents, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import CoreGraphics
import CoreMedia
import AVFoundation
import UniformTypeIdentifiers
import CoreImage
import CoreML

func _missing<T>(_ what: String = #function) -> T { fatalError("CreateMLComponents: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct ImageReader: @unchecked Sendable {
  public init() {  }
  public static func read(url: URL) throws -> CIImage { throw _unavailable() }
}
public protocol ImageFeatureExtractor {
}
public struct ImageCropper: @unchecked Sendable, Codable {
  public var cropRectangle: CGRect = .zero
  public init(cropRectangle: CGRect) { self.cropRectangle = cropRectangle }
  init() {}
}
public struct ImageScaler: @unchecked Sendable, Codable {
  public var targetSize: CGSize = .zero
  public init(targetSize: CGSize) { self.targetSize = targetSize }
  public init(targetHeight: Double) {  }
  public init(targetWidth: Double) {  }
  init() {}
}
public struct ImageFeaturePrint: @unchecked Sendable, Codable {
  public var revision: Int = 0
  public static var latestRevision: Int { 0 }
  init() {}
}
public struct ImageBlur: @unchecked Sendable {
  public var radius: Double = 0
  public init(radius: Double) { self.radius = radius }
  init() {}
}
public struct ImageColorTransformer: @unchecked Sendable {
  public var brightness: Float? = nil
  public var contrast: Float? = nil
  public var hue: Float? = nil
  public var saturation: Float? = nil
  public init(brightness: Float? = nil, contrast: Float? = nil, hue: Float? = nil, saturation: Float? = nil) { self.brightness = brightness; self.contrast = contrast; self.hue = hue; self.saturation = saturation }
  init() {}
}
public struct ImageExposureAdjuster: @unchecked Sendable {
  public var amount: Double = 0
  public init(amount: Double) { self.amount = amount }
  init() {}
}
public struct ImageFlipper: @unchecked Sendable {
  public var orientation: ImageFlipper.Orientation = .horizontal
  public init(orientation: ImageFlipper.Orientation) { self.orientation = orientation }
  init() {}
}
extension ImageFlipper { public enum Orientation: Sendable {
  case horizontal
  case vertical
} }
public struct ImageRotator: @unchecked Sendable {
  public var angle: Double = 0
  public init(angle: Double) { self.angle = angle }
  init() {}
}
public struct RandomImageNoiseGenerator: @unchecked Sendable {
  public var intensity: Double = 0
  public init(intensity: Double) { self.intensity = intensity }
  init() {}
}
public struct MLModelImageFeatureExtractor: @unchecked Sendable {
  public var inputName: String = ""
  private var _model: MLModel?; public var model: MLModel { get { _model ?? _missing() } set { _model = newValue } }
  public var outputName: String = ""
  public init(model: MLModel, inputName: String, outputName: String, context: CIContext) throws { self.model = model; self.inputName = inputName; self.outputName = outputName }
  public init(contentsOf: URL, configuration: MLModelConfiguration, inputName: String, outputName: String, context: CIContext) async throws { self.inputName = inputName; self.outputName = outputName }
  init() {}
}
extension MLModelImageFeatureExtractor { public enum Error: Swift.Error, Sendable {
  case invalidInput(String)
  case invalidOutput(String)
} }
public struct Pose: Codable, @unchecked Sendable {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public var keypoints: [JointKey : JointPoint] = [:]
  public init(from: [JointKey : JointPoint]) {  }
  init() {}
  public func boundingBoxArea(confidenceThreshold: Float) -> Float { 0 }
}
public struct JointKey: RawRepresentable, Hashable, @unchecked Sendable {
  public var rawValue: String { _which }
  public init(rawValue: String) { _which = rawValue }
  private var _which = ""
  public static var leftElbow: JointKey { var it = JointKey(); it._which = "leftElbow"; return it }
  public static var rightElbow: JointKey { var it = JointKey(); it._which = "rightElbow"; return it }
  public static var leftEye: JointKey { var it = JointKey(); it._which = "leftEye"; return it }
  public static var rightEye: JointKey { var it = JointKey(); it._which = "rightEye"; return it }
  public static var leftEar: JointKey { var it = JointKey(); it._which = "leftEar"; return it }
  public static var rightEar: JointKey { var it = JointKey(); it._which = "rightEar"; return it }
  public static var nose: JointKey { var it = JointKey(); it._which = "nose"; return it }
  public static var indexDIP: JointKey { var it = JointKey(); it._which = "indexDIP"; return it }
  public static var indexMCP: JointKey { var it = JointKey(); it._which = "indexMCP"; return it }
  public static var indexPIP: JointKey { var it = JointKey(); it._which = "indexPIP"; return it }
  public static var indexTip: JointKey { var it = JointKey(); it._which = "indexTip"; return it }
  public static var littleDIP: JointKey { var it = JointKey(); it._which = "littleDIP"; return it }
  public static var littleMCP: JointKey { var it = JointKey(); it._which = "littleMCP"; return it }
  public static var littlePIP: JointKey { var it = JointKey(); it._which = "littlePIP"; return it }
  public static var littleTip: JointKey { var it = JointKey(); it._which = "littleTip"; return it }
  public static var middleDIP: JointKey { var it = JointKey(); it._which = "middleDIP"; return it }
  public static var middleMCP: JointKey { var it = JointKey(); it._which = "middleMCP"; return it }
  public static var middlePIP: JointKey { var it = JointKey(); it._which = "middlePIP"; return it }
  public static var middleTip: JointKey { var it = JointKey(); it._which = "middleTip"; return it }
  public static var ringDIP: JointKey { var it = JointKey(); it._which = "ringDIP"; return it }
  public static var ringMCP: JointKey { var it = JointKey(); it._which = "ringMCP"; return it }
  public static var ringPIP: JointKey { var it = JointKey(); it._which = "ringPIP"; return it }
  public static var ringTip: JointKey { var it = JointKey(); it._which = "ringTip"; return it }
  public static var thumbCMC: JointKey { var it = JointKey(); it._which = "thumbCMC"; return it }
  public static var thumbIP: JointKey { var it = JointKey(); it._which = "thumbIP"; return it }
  public static var thumbMP: JointKey { var it = JointKey(); it._which = "thumbMP"; return it }
  public static var thumbTip: JointKey { var it = JointKey(); it._which = "thumbTip"; return it }
  public static var leftWrist: JointKey { var it = JointKey(); it._which = "leftWrist"; return it }
  public static var rightWrist: JointKey { var it = JointKey(); it._which = "rightWrist"; return it }
  public static var wrist: JointKey { var it = JointKey(); it._which = "wrist"; return it }
  public static var neck: JointKey { var it = JointKey(); it._which = "neck"; return it }
  public static var leftShoulder: JointKey { var it = JointKey(); it._which = "leftShoulder"; return it }
  public static var rightShoulder: JointKey { var it = JointKey(); it._which = "rightShoulder"; return it }
  public static var leftHip: JointKey { var it = JointKey(); it._which = "leftHip"; return it }
  public static var leftKnee: JointKey { var it = JointKey(); it._which = "leftKnee"; return it }
  public static var rightHip: JointKey { var it = JointKey(); it._which = "rightHip"; return it }
  public static var rightKnee: JointKey { var it = JointKey(); it._which = "rightKnee"; return it }
  public static var leftAnkle: JointKey { var it = JointKey(); it._which = "leftAnkle"; return it }
  public static var rightAnkle: JointKey { var it = JointKey(); it._which = "rightAnkle"; return it }
  public static var root: JointKey { var it = JointKey(); it._which = "root"; return it }
  init() {}
}
public struct JointPoint: @unchecked Sendable {
  public var confidence: Float = 0
  private var _key: JointKey?; public var key: JointKey { get { _key ?? JointKey() } set { _key = newValue } }
  public var location: CGPoint = .zero
  public init(_ a: JointKey, location: CGPoint, confidence: Float) { self.location = location; self.confidence = confidence }
  init() {}
}
public struct PoseSelector: @unchecked Sendable {
  public var confidenceThreshold: Float = 0
  public var strategy: PoseSelectionStrategy = .maximumBoundingBoxArea
  public init() {  }
  public init(strategy: PoseSelectionStrategy) { self.strategy = strategy }
  public init(strategy: PoseSelectionStrategy, confidenceThreshold: Float) { self.strategy = strategy; self.confidenceThreshold = confidenceThreshold }
}
public enum PoseSelectionStrategy: Sendable {
  case maximumBoundingBoxArea
  case highestJointLocation
  case leftmostJointLocation
  case lowestJointLocation
  case rightmostJointLocation
}
public struct JointsSelector: @unchecked Sendable {
  public var ignoredJoints: [JointKey]? = nil
  public var selectedJoints: [JointKey]? = nil
  public init(ignoredJoints: [JointKey]) { self.ignoredJoints = ignoredJoints }
  public init(selectedJoints: [JointKey]) { self.selectedJoints = selectedJoints }
  init() {}
}
public struct HumanBodyPoseExtractor: @unchecked Sendable {
  public init() {  }
}
public struct HumanHandPoseExtractor: @unchecked Sendable {
  public init() {  }
}
public struct HumanBodyActionCounter: @unchecked Sendable {
  public init() {  }
}
extension HumanBodyActionCounter { public struct CumulativeSumSequence: @unchecked Sendable {
  public var count: Int? = nil
  init() {}
} }
public struct HumanBodyActionPeriodPredictor: @unchecked Sendable {
  public init() {  }
}
extension HumanBodyActionPeriodPredictor { public struct Prediction: @unchecked Sendable, Codable {
  public var period: Float = 0
  public var periodicity: Float = 0
  public init(period: Float, periodicity: Float) { self.period = period; self.periodicity = periodicity }
  init() {}
} }
public struct AudioReader: @unchecked Sendable {
  private var _configuration: AudioReader.Configuration?; public var configuration: AudioReader.Configuration { get { _configuration ?? AudioReader.Configuration() } set { _configuration = newValue } }
  public init(configuration: AudioReader.Configuration) { self.configuration = configuration }
  init() {}
  public static func read(contentsOf: URL, configuration: AudioReader.Configuration) throws -> AudioReader.AsyncBuffers { throw _unavailable() }
  public static func readMicrophone(configuration: AudioReader.Configuration) async throws -> AudioReader.MicrophoneAsyncBuffers { throw _unavailable() }
}
extension AudioReader { public struct AsyncBuffers: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  public var count: Int? = nil
  public var url: URL = URL(fileURLWithPath: "/")
  init() {}
} }
extension AudioReader { public struct Configuration: @unchecked Sendable {
  public var frameCount: Int = 0
  public init() {  }
  public init(frameCount: Int) { self.frameCount = frameCount }
} }
extension AudioReader { public struct MicrophoneAsyncBuffers: @unchecked Sendable {
  public var count: Int? = nil
  init() {}
} }
public struct AudioFeaturePrint: @unchecked Sendable {
  public var overlapFactor: Double = 0
  public var windowDuration: TimeInterval = 0
  public init(windowDuration: TimeInterval, overlapFactor: Double) { self.windowDuration = windowDuration; self.overlapFactor = overlapFactor }
  init() {}
}
extension AudioFeaturePrint { public struct FeatureSequence: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  public var count: Int? = nil
  init() {}
} }
public struct AudioConvertingTransformer: @unchecked Sendable {
  private var _targetFormat: AVAudioFormat?; public var targetFormat: AVAudioFormat { get { _targetFormat ?? _missing() } set { _targetFormat = newValue } }
  public init(targetFormat: AVAudioFormat) { self.targetFormat = targetFormat }
  init() {}
}
public struct DateFeatures: OptionSet, @unchecked Sendable, Codable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let day = DateFeatures(rawValue: 16)
  public static let dayOfYear = DateFeatures(rawValue: 32)
  public static let hour = DateFeatures(rawValue: 1 << 2)
  public static let minute = DateFeatures(rawValue: 2)
  public static let month = DateFeatures(rawValue: 256)
  public static let second = DateFeatures(rawValue: 1)
  public static let weekOfMonth = DateFeatures(rawValue: 1 << 6)
  public static let weekOfYear = DateFeatures(rawValue: 1 << 7)
  public static let weekday = DateFeatures(rawValue: 8)
}
public struct DateFeatureExtractor: @unchecked Sendable, Codable {
  public var calendar: Calendar = .current
  public var features: DateFeatures = []
  public init(features: DateFeatures, calendar: Calendar) { self.features = features; self.calendar = calendar }
  init() {}
}
public struct LinearTimeSeriesForecaster: @unchecked Sendable {
  public var forecastWindowSize: Int = 0
  public var inputWindowSize: Int = 0
  init() {}
}
extension LinearTimeSeriesForecaster { public struct Model: @unchecked Sendable {
  public var annotationSize: Int = 0
  public var featureSize: Int = 0
  public var forecastWindowSize: Int = 0
  public var inputWindowSize: Int = 0
  public var stride: Int = 0
  init() {}
  public func export(to: URL) throws { throw _unavailable() }
  public func export(to: URL, metadata: ModelMetadata) throws { throw _unavailable() }
} }
public struct LinearTimeSeriesForecasterConfiguration: @unchecked Sendable, Codable {
  public var batchSize: Int = 0
  public var earlyStoppingIterationCount: Int = 0
  public var earlyStoppingTolerance: Float = 0
  public var forecastWindowSize: Int = 0
  public var inputWindowSize: Int = 0
  public var learningRate: Float = 0
  public var maximumIterationCount: Int = 0
  public var randomSeed: Int? = nil
  public init(inputWindowSize: Int, forecastWindowSize: Int) { self.inputWindowSize = inputWindowSize; self.forecastWindowSize = forecastWindowSize }
  init() {}
}
public struct TimeSeriesForecasterBatches: @unchecked Sendable {
  public var batchSize: Int = 0
  public var forecastWindowSize: Int = 0
  public var inputWindowSize: Int = 0
  public var shufflesBatches: Bool = false
  init() {}
}
extension TimeSeriesForecasterBatches { public struct Iterator: @unchecked Sendable {
  init() {}
} }
public struct TimeSeriesForecasterAnnotatedWindows: @unchecked Sendable {
  public var forecastWindowSize: Int = 0
  public var inputWindowSize: Int = 0
  public var shufflesElements: Bool = false
  public var stride: Int = 0
  init() {}
}
extension TimeSeriesForecasterAnnotatedWindows { public struct Iterator: @unchecked Sendable {
  init() {}
} }
public struct TemporalFeature: @unchecked Sendable, Codable {
  private var _id: TemporalSegmentIdentifier?; public var id: TemporalSegmentIdentifier { get { _id ?? TemporalSegmentIdentifier() } set { _id = newValue } }
  init() {}
}
public protocol TemporalSequence {
  var count: Int? { get }
  associatedtype Feature
}
extension TemporalSequence {
  public var count: Int? { nil }
}
public struct TemporalSegmentIdentifier: @unchecked Sendable, Codable {
  public var durationInSeconds: TimeInterval = 0
  private var _range: Range<Int>?; public var range: Range<Int> { get { _range ?? _missing() } set { _range = newValue } }
  private var _rangeInSeconds: Range<TimeInterval>?; public var rangeInSeconds: Range<TimeInterval> { get { _rangeInSeconds ?? _missing() } set { _rangeInSeconds = newValue } }
  public var source: String = ""
  public var timescale: Int = 0
  public init(source: String, range: Range<Int>, timescale: Int) { self.source = source; self.range = range; self.timescale = timescale }
  init() {}
}
public struct SlidingWindows: @unchecked Sendable {
  public var endIndex: Int = 0
  public var length: Int = 0
  public var startIndex: Int = 0
  public var stride: Int = 0
  init() {}
  public func index(_ a: Int, offsetBy: Int) -> Int { 0 }
  public func index(after: Int) -> Int { 0 }
  public func index(before: Int) -> Int { 0 }
}
public struct SlidingWindowTransformer: @unchecked Sendable, Codable {
  public var length: Int = 0
  public var stride: Int = 0
  public init(stride: Int, length: Int) { self.stride = stride; self.length = length }
  init() {}
}
extension SlidingWindowTransformer { public struct WindowSequence: @unchecked Sendable {
  public var count: Int? = nil
  init() {}
} }
extension SlidingWindowTransformer.WindowSequence { public struct Iterator: @unchecked Sendable {
  init() {}
} }
public struct Downsampler: @unchecked Sendable, Codable {
  public var factor: Int = 0
  public init(factor: Int) { self.factor = factor }
  init() {}
}
extension Downsampler { public struct DownStreamSequence: @unchecked Sendable {
  public var count: Int? = nil
  init() {}
} }
extension Downsampler.DownStreamSequence { public struct Iterator: @unchecked Sendable {
  init() {}
} }
public struct VideoReader: @unchecked Sendable {
  public init() {  }
  public static func readCamera(configuration: VideoReader.CameraConfiguration) async throws -> VideoReader.CameraAsyncBuffers { throw _unavailable() }
  public static func read(contentsOf: URL) async throws -> VideoReader.AsyncFrames { throw _unavailable() }
}
extension VideoReader { public struct AsyncFrames: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  public var count: Int? = nil
  public var frameSize: CGSize = .zero
  public var nominalFrameRate: Float = 0
  private var _timescale: CMTimeScale?; public var timescale: CMTimeScale { get { _timescale ?? 0 } set { _timescale = newValue } }
  public var url: URL = URL(fileURLWithPath: "/")
  public var videoDuration: CMTime = .invalid
  init() {}
} }
extension VideoReader { public struct CameraAsyncBuffers: @unchecked Sendable {
  private var _captureSession: AVCaptureSession?; public var captureSession: AVCaptureSession { get { _captureSession ?? _missing() } set { _captureSession = newValue } }
  public var count: Int? = nil
  init() {}
} }
extension VideoReader { public struct CameraConfiguration: @unchecked Sendable {
  public var cameraPosition: VideoReader.CameraConfiguration.Position = .back
  public var frameRate: Double = 0
  public var pixelFormat: VideoReader.CameraConfiguration.PixelFormat = .bgra32
  public var position: VideoReader.CameraConfiguration.Position = .back
  public var resolution: VideoReader.CameraConfiguration.Resolution = .high
  public init() {  }
  public init(position: VideoReader.CameraConfiguration.Position, pixelFormat: VideoReader.CameraConfiguration.PixelFormat, resolution: VideoReader.CameraConfiguration.Resolution, frameRate: Double) { self.position = position; self.pixelFormat = pixelFormat; self.resolution = resolution; self.frameRate = frameRate }
} }
extension VideoReader.CameraConfiguration { public enum PixelFormat: Sendable {
  case bgra32
  case yCbCr8BiPlanarFullRange420
} }
extension VideoReader.CameraConfiguration { public enum Position: Sendable {
  case back
  case front
} }
extension VideoReader.CameraConfiguration { public enum Resolution: Sendable {
  case high
  case low
  case medium
} }
public struct TemporalFileSegment: @unchecked Sendable, Codable {
  private var _range: Range<TimeInterval>?; public var range: Range<TimeInterval> { get { _range ?? _missing() } set { _range = newValue } }
  public var url: URL = URL(fileURLWithPath: "/")
  public init(url: URL, range: Range<TimeInterval>) { self.url = url; self.range = range }
  init() {}
}
public struct AnyTemporalIterator: @unchecked Sendable {
  init() {}
}
public struct AnyTemporalSequence: @unchecked Sendable {
  public init<S>(_ a: S) {  }
  public init<S>(_ a: S, count: Int? = nil) {  }
  init() {}
}
public struct PreprocessedFeatureSequence: @unchecked Sendable {
  public var count: Int? = nil
  public init<S>(_ a: S) async throws {  }
  init() {}
}
public struct DetectedObject: @unchecked Sendable, Codable {
  public var boundingBox: CGRect = .zero
  public var confidence: Float = 0
  init() {}
}
public struct ObjectDetectionAnnotation: Identifiable, @unchecked Sendable {
  public var imageFileName: String = ""
  public var id: String = ""
  init() {}
}
extension ObjectDetectionAnnotation { public struct Annotation: @unchecked Sendable {
  public var boundingBox: CGRect = .zero
  init() {}
} }
extension ObjectDetectionAnnotation.Annotation { public enum CodingKeys: String, Sendable {
  case boundingBox
  case label
} }
extension ObjectDetectionAnnotation { public enum CodingKeys: String, Sendable {
  case imageFileName
  case objects
  case prominentObject
} }
public struct ObjectDetectionMetrics: @unchecked Sendable {
  public var defaultConfidenceThreshold: Float = 0
  public init() {  }
}
public protocol TabularTransformer {
  func export(to: URL) throws
  func export(to: URL, metadata: ModelMetadata) throws
}
extension TabularTransformer {
  public func export(to: URL) throws { throw _unavailable() }
  public func export(to: URL, metadata: ModelMetadata) throws { throw _unavailable() }
}
public protocol TabularEstimator {
  func read(from: URL) throws -> Self.Transformer
  func write(_ a: Self.Transformer, to: URL, overwrite: Bool) throws
  associatedtype Transformer
  func encode(_ a: Self.Transformer, to: inout any EstimatorEncoder) throws
  func decode(from: inout any EstimatorDecoder) throws -> Self.Transformer
}
extension TabularEstimator {
  public func read(from: URL) throws -> Self.Transformer { throw _unavailable() }
  public func write(_ a: Self.Transformer, to: URL, overwrite: Bool) throws { throw _unavailable() }
  public func encode(_ a: Self.Transformer, to: inout any EstimatorEncoder) throws { throw _unavailable() }
  public func decode(from: inout any EstimatorDecoder) throws -> Self.Transformer { throw _unavailable() }
}
public protocol SupervisedTabularEstimator {
  func read(from: URL) throws -> Self.Transformer
  func write(_ a: Self.Transformer, to: URL, overwrite: Bool) throws
  associatedtype Annotation
  associatedtype Transformer
  func encode(_ a: Self.Transformer, to: inout any EstimatorEncoder) throws
  func decode(from: inout any EstimatorDecoder) throws -> Self.Transformer
}
extension SupervisedTabularEstimator {
  public func read(from: URL) throws -> Self.Transformer { throw _unavailable() }
  public func write(_ a: Self.Transformer, to: URL, overwrite: Bool) throws { throw _unavailable() }
  public func encode(_ a: Self.Transformer, to: inout any EstimatorEncoder) throws { throw _unavailable() }
  public func decode(from: inout any EstimatorDecoder) throws -> Self.Transformer { throw _unavailable() }
}
public struct ColumnSelector: @unchecked Sendable {
  public var columnSelection: ColumnSelection = .all
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  public init(columns: [String], estimator: Estimator) { self.estimator = estimator }
  public init(_ a: ColumnSelection, estimator: Estimator) { self.estimator = estimator }
  public init<T>(_ a: ColumnSelection, transformer: T) {  }
  init() {}
}
public protocol Transformer {
  func adaptedAsTemporal()
  associatedtype Input
  associatedtype Output
  func export(to: URL) throws
  func export(to: URL, metadata: ModelMetadata) throws
}
extension Transformer {
  public func adaptedAsTemporal() {  }
  public func export(to: URL) throws { throw _unavailable() }
  public func export(to: URL, metadata: ModelMetadata) throws { throw _unavailable() }
}
public struct ColumnSelectorTransformer: @unchecked Sendable, Codable {
  public var columnMapping: [String : String] = [:]
  init() {}
}
public enum ColumnSelection: Sendable, Codable {
  case all
  case exclude(columnNames: [String])
  case include(columnNames: [String])
  case numeric
}
public struct ColumnConcatenator: @unchecked Sendable {
  public var columnSelection: ColumnSelection = .all
  public var concatenatedColumnName: String = ""
  public init(columnSelection: ColumnSelection, concatenatedColumnName: String) { self.columnSelection = columnSelection; self.concatenatedColumnName = concatenatedColumnName }
  init() {}
}
public struct PreprocessingSupervisedTabularEstimator: @unchecked Sendable {
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  init() {}
}
public struct PreprocessingTabularEstimator: @unchecked Sendable {
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  init() {}
}
public struct PreprocessingUpdatableSupervisedTabularEstimator: @unchecked Sendable {
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  init() {}
}
public struct PreprocessingUpdatableTabularEstimator: @unchecked Sendable {
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  init() {}
}
public protocol TemporalTransformer {
  associatedtype Input
  associatedtype Output
  associatedtype OutputSequence
  func export(to: URL) throws
  func export(to: URL, metadata: ModelMetadata) throws
}
extension TemporalTransformer {
  public func export(to: URL) throws { throw _unavailable() }
  public func export(to: URL, metadata: ModelMetadata) throws { throw _unavailable() }
}
public protocol RandomTransformer {
  associatedtype Input
  associatedtype Output
}
extension RandomTransformer {
}
public protocol Estimator {
  associatedtype Transformer
  func encode(_ a: Self.Transformer, to: inout any EstimatorEncoder) throws
  func decode(from: inout any EstimatorDecoder) throws -> Self.Transformer
  func read(from: URL) throws -> Self.Transformer
  func write(_ a: Self.Transformer, to: URL, overwrite: Bool) throws
  func fitted<S>(to: S) async throws -> Self.Transformer
}
extension Estimator {
  public func encode(_ a: Self.Transformer, to: inout any EstimatorEncoder) throws { throw _unavailable() }
  public func decode(from: inout any EstimatorDecoder) throws -> Self.Transformer { throw _unavailable() }
  public func read(from: URL) throws -> Self.Transformer { throw _unavailable() }
  public func write(_ a: Self.Transformer, to: URL, overwrite: Bool) throws { throw _unavailable() }
  public func fitted<S>(to: S) async throws -> Self.Transformer { throw _unavailable() }
}
public protocol TemporalEstimator {
  func read(from: URL) throws -> Self.Transformer
  func write(_ a: Self.Transformer, to: URL, overwrite: Bool) throws
  func fitted<InputSequence>(to: InputSequence) async throws -> Self.Transformer
  associatedtype Transformer
  func encode(_ a: Self.Transformer, to: inout any EstimatorEncoder) throws
  func decode(from: inout any EstimatorDecoder) throws -> Self.Transformer
}
extension TemporalEstimator {
  public func read(from: URL) throws -> Self.Transformer { throw _unavailable() }
  public func write(_ a: Self.Transformer, to: URL, overwrite: Bool) throws { throw _unavailable() }
  public func fitted<InputSequence>(to: InputSequence) async throws -> Self.Transformer { throw _unavailable() }
  public func encode(_ a: Self.Transformer, to: inout any EstimatorEncoder) throws { throw _unavailable() }
  public func decode(from: inout any EstimatorDecoder) throws -> Self.Transformer { throw _unavailable() }
}
public protocol SupervisedEstimator {
  func read(from: URL) throws -> Self.Transformer
  func write(_ a: Self.Transformer, to: URL, overwrite: Bool) throws
  associatedtype Annotation
  associatedtype Transformer
  func fitted<Input>(to: Input) async throws -> Self.Transformer
  func fitted<Input, Validation>(to: Input, validateOn: Validation) async throws -> Self.Transformer
  func encode(_ a: Self.Transformer, to: inout any EstimatorEncoder) throws
  func decode(from: inout any EstimatorDecoder) throws -> Self.Transformer
}
extension SupervisedEstimator {
  public func read(from: URL) throws -> Self.Transformer { throw _unavailable() }
  public func write(_ a: Self.Transformer, to: URL, overwrite: Bool) throws { throw _unavailable() }
  public func fitted<Input>(to: Input) async throws -> Self.Transformer { throw _unavailable() }
  public func fitted<Input, Validation>(to: Input, validateOn: Validation) async throws -> Self.Transformer { throw _unavailable() }
  public func encode(_ a: Self.Transformer, to: inout any EstimatorEncoder) throws { throw _unavailable() }
  public func decode(from: inout any EstimatorDecoder) throws -> Self.Transformer { throw _unavailable() }
}
public protocol SupervisedTemporalEstimator {
  func read(from: URL) throws -> Self.Transformer
  func write(_ a: Self.Transformer, to: URL, overwrite: Bool) throws
  associatedtype Annotation
  associatedtype Transformer
  func encode(_ a: Self.Transformer, to: inout any EstimatorEncoder) throws
  func decode(from: inout any EstimatorDecoder) throws -> Self.Transformer
}
extension SupervisedTemporalEstimator {
  public func read(from: URL) throws -> Self.Transformer { throw _unavailable() }
  public func write(_ a: Self.Transformer, to: URL, overwrite: Bool) throws { throw _unavailable() }
  public func encode(_ a: Self.Transformer, to: inout any EstimatorEncoder) throws { throw _unavailable() }
  public func decode(from: inout any EstimatorDecoder) throws -> Self.Transformer { throw _unavailable() }
}
public protocol UpdatableEstimator {
}
extension UpdatableEstimator {
}
public protocol UpdatableSupervisedEstimator {
}
extension UpdatableSupervisedEstimator {
}
public protocol UpdatableSupervisedTemporalEstimator {
}
extension UpdatableSupervisedTemporalEstimator {
}
public protocol UpdatableSupervisedTabularEstimator {
}
extension UpdatableSupervisedTabularEstimator {
}
public protocol UpdatableTemporalEstimator {
}
extension UpdatableTemporalEstimator {
}
public protocol UpdatableTabularEstimator {
}
extension UpdatableTabularEstimator {
}
public struct MLModelTransformerAdaptor: @unchecked Sendable {
  private var _model: MLModel?; public var model: MLModel { get { _model ?? _missing() } set { _model = newValue } }
  public init(model: MLModel) throws { self.model = model }
  public init(contentsOf: URL, configuration: MLModelConfiguration) throws {  }
  init() {}
}
public struct MLModelClassifierAdaptor: @unchecked Sendable {
  private var _model: MLModel?; public var model: MLModel { get { _model ?? _missing() } set { _model = newValue } }
  public init(model: MLModel) throws { self.model = model }
  public init(contentsOf: URL, configuration: MLModelConfiguration) throws {  }
  init() {}
}
extension MLModelClassifierAdaptor { public enum Label: Sendable {
  case int(Int)
  case string(String)
} }
public struct MLModelRegressorAdaptor: @unchecked Sendable {
  private var _model: MLModel?; public var model: MLModel { get { _model ?? _missing() } set { _model = newValue } }
  public init(model: MLModel) throws { self.model = model }
  public init(contentsOf: URL, configuration: MLModelConfiguration) throws {  }
  init() {}
}
public struct ModelMetadata: @unchecked Sendable {
  public var author: String = ""
  public var creatorDefined: [String : String] = [:]
  public var license: String = ""
  public var version: String = ""
  public init(description: String, version: String, author: String, license: String, creatorDefined: [String : String]) { self.version = version; self.author = author; self.license = license; self.creatorDefined = creatorDefined }
  init() {}
}
public struct AnnotatedFiles: @unchecked Sendable, Codable {
  public init(labeledBySubdirectoryNamesAt: URL, type: UTType, continueOnFailure: Bool) throws {  }
  public init(labeledByNamesAt: URL, separator: Character, index: Int, type: UTType, continueOnFailure: Bool) throws {  }
  init() {}
}
public struct AnnotatedBatch: @unchecked Sendable, Codable {
  public var count: Int = 0
  init() {}
}
public struct AnnotatedFeature: @unchecked Sendable, Codable {
  init() {}
}
public struct AnnotatedFeatureProvider: @unchecked Sendable {
  public var featuresColumnName: String = ""
  public var resultsColumnName: String = ""
  init() {}
}
public struct AnnotatedPrediction: @unchecked Sendable, Codable {
  init() {}
}
public struct DataFrameTemporalAnnotationParameters: @unchecked Sendable {
  public init() {  }
}
extension DataFrameTemporalAnnotationParameters { public enum FilePathType: Sendable {
  case absolute
  case relative(baseURL: URL)
} }
public struct ApplyEachRandomly: @unchecked Sendable {
  public var probability: Double = 0
  public init<RandomTransformer>(probability: Double, _ b: @escaping () -> RandomTransformer) { self.probability = probability }
  init() {}
}
public struct ApplyRandomly: @unchecked Sendable {
  public var probability: Double = 0
  init() {}
}
public struct AugmentationBuilder: @unchecked Sendable {
  init() {}
}
public struct AugmentationSequence: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  private var _transformer: RandomTransformer?; public var transformer: RandomTransformer { get { _transformer ?? _missing() } set { _transformer = newValue } }
  init() {}
}
extension AugmentationSequence { public struct BatchedSequence: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
public struct Augmenter: @unchecked Sendable {
  init() {}
}
public struct ChooseRandomly: @unchecked Sendable {
  public init<RandomTransformer>(_ a: @escaping () -> RandomTransformer) {  }
  init() {}
}
public struct RandomImageCropper: @unchecked Sendable {
  public init(scale: ClosedRange<Double>, aspectRatio: Double? = nil) {  }
  public init(targetSize: CGSize) {  }
  public init(targetWidth: Double, targetHeight: Double) {  }
  init() {}
}
public struct ShuffleRandomly: @unchecked Sendable {
  public init<RandomTransformer>(_ a: @escaping () -> RandomTransformer) {  }
  init() {}
}
public struct UniformRandomFloatingPointParameter: @unchecked Sendable {
  init() {}
}
open class UniformRandomIntegerParameter: NSObject, @unchecked Sendable {
}
public struct UpsampledAugmentationSequence: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  private var _transformer: RandomTransformer?; public var transformer: RandomTransformer { get { _transformer ?? _missing() } set { _transformer = newValue } }
  init() {}
}
public struct Event: @unchecked Sendable {
  public var itemCount: Int = 0
  public var metrics: [MetricsKey : any Sendable] = [:]
  public var origin: String = ""
  public var totalItemCount: Int? = nil
  public init(origin: String, itemCount: Int, totalItemCount: Int? = nil, metrics: [MetricsKey : any Sendable]) { self.origin = origin; self.itemCount = itemCount; self.totalItemCount = totalItemCount; self.metrics = metrics }
  init() {}
}
// typealias EventHandler
public struct MetricsKey: RawRepresentable, Hashable, @unchecked Sendable {
  public var rawValue: String { _which }
  public init(rawValue: String) { _which = rawValue }
  private var _which = ""
  public static var source: MetricsKey { var it = MetricsKey(); it._which = "source"; return it }
  public static var trainingAccuracy: MetricsKey { var it = MetricsKey(); it._which = "trainingAccuracy"; return it }
  public static var trainingError: MetricsKey { var it = MetricsKey(); it._which = "trainingError"; return it }
  public static var trainingLoss: MetricsKey { var it = MetricsKey(); it._which = "trainingLoss"; return it }
  public static var trainingMaximumError: MetricsKey { var it = MetricsKey(); it._which = "trainingMaximumError"; return it }
  public static var trainingMeanAveragePrecision: MetricsKey { var it = MetricsKey(); it._which = "trainingMeanAveragePrecision"; return it }
  public static var validationAccuracy: MetricsKey { var it = MetricsKey(); it._which = "validationAccuracy"; return it }
  public static var validationError: MetricsKey { var it = MetricsKey(); it._which = "validationError"; return it }
  public static var validationLoss: MetricsKey { var it = MetricsKey(); it._which = "validationLoss"; return it }
  public static var validationMaximumError: MetricsKey { var it = MetricsKey(); it._which = "validationMaximumError"; return it }
  public static var validationMeanAveragePrecision: MetricsKey { var it = MetricsKey(); it._which = "validationMeanAveragePrecision"; return it }
  init() {}
}
public struct StandardScaler: @unchecked Sendable {
  public init() {  }
}
extension StandardScaler { public struct Transformer: @unchecked Sendable {
  init() {}
} }
public struct MaxAbsScaler: @unchecked Sendable {
  public init() {  }
}
extension MaxAbsScaler { public struct Transformer: @unchecked Sendable {
  init() {}
} }
public struct MinMaxScaler: @unchecked Sendable {
  init() {}
}
extension MinMaxScaler { public struct Transformer: @unchecked Sendable {
  init() {}
} }
public struct NormalizationScaler: @unchecked Sendable {
  init() {}
}
extension NormalizationScaler { public enum NormalizationStrategy: Sendable {
  case l1
  case l2
} }
extension NormalizationScaler { public struct Transformer: @unchecked Sendable {
  init() {}
} }
public struct RobustScaler: @unchecked Sendable {
  init() {}
}
extension RobustScaler { public struct Transformer: @unchecked Sendable {
  init() {}
} }
public struct LinearTransformer: @unchecked Sendable, Codable {
  init() {}
}
public struct ImputeTransformer: @unchecked Sendable, Codable {
  init() {}
}
public struct OneHotEncoder: @unchecked Sendable {
  public init() {  }
}
extension OneHotEncoder { public struct Transformer: Codable, @unchecked Sendable {
  init() {}
} }
public struct OrdinalEncoder: @unchecked Sendable {
  public init() {  }
}
extension OrdinalEncoder { public struct Transformer: Codable, @unchecked Sendable {
  init() {}
} }
public struct NumericImputer: @unchecked Sendable {
  init() {}
}
extension NumericImputer { public enum Strategy: Sendable {
  case mean
  case median
} }
public struct Reshaper: @unchecked Sendable, Codable {
  public var shape: [Int] = []
  public init(shape: [Int]) { self.shape = shape }
  init() {}
}
public struct CategoricalImputer: @unchecked Sendable {
  init() {}
}
extension CategoricalImputer { public enum Strategy: Sendable {
  case mode
} }
public struct OptionalUnwrapper: @unchecked Sendable {
  public init() {  }
}
public protocol Regressor {
}
extension Regressor {
}
public struct LinearRegressor: @unchecked Sendable {
  init() {}
}
extension LinearRegressor { public struct Configuration: @unchecked Sendable, Codable {
  public var convergenceThreshold: Double = 0
  public var earlyStopIterationCount: Int = 0
  public var l1Penalty: Double = 0
  public var l2Penalty: Double = 0
  public var maximumIterations: Int = 0
  public var optimizationStrategy: OptimizationStrategy = .automatic
  public var scaleFeatures: Bool = false
  public var stepSize: Double = 0
  public init() {  }
} }
public struct LinearRegressorModel: @unchecked Sendable {
  public var featureCount: Int = 0
  init() {}
}
public struct MultivariateLinearRegressor: @unchecked Sendable {
  init() {}
}
extension MultivariateLinearRegressor { public struct Model: @unchecked Sendable {
  public var inputSize: Int = 0
  public var outputSize: Int = 0
  init() {}
} }
public struct MultivariateLinearRegressorConfiguration: @unchecked Sendable, Codable {
  public var batchSize: Int = 0
  public var maximumIterationCount: Int = 0
  public var earlyStoppingTolerance: Float = 0
  public var earlyStoppingIterationCount: Int = 0
  public var learningRate: Float = 0
  public var randomSeed: Int? = nil
  public init() {  }
}
public struct FullyConnectedNetworkRegressor: @unchecked Sendable {
  private var _configuration: FullyConnectedNetworkConfiguration?; public var configuration: FullyConnectedNetworkConfiguration { get { _configuration ?? FullyConnectedNetworkConfiguration() } set { _configuration = newValue } }
  public init(configuration: FullyConnectedNetworkConfiguration) { self.configuration = configuration }
  init() {}
}
public struct FullyConnectedNetworkRegressorModel: @unchecked Sendable, Codable {
  init() {}
}
public struct BoostedTreeRegressor: @unchecked Sendable {
  private var _configuration: BoostedTreeConfiguration?; public var configuration: BoostedTreeConfiguration { get { _configuration ?? BoostedTreeConfiguration() } set { _configuration = newValue } }
  public var featureColumnNames: [String] = []
  public init(annotationColumnName: String, featureColumnNames: [String], configuration: BoostedTreeConfiguration) { self.featureColumnNames = featureColumnNames; self.configuration = configuration }
  init() {}
  public func encodeWithOptimizer(_ a: TreeRegressorModel, to: inout any EstimatorEncoder) throws { throw _unavailable() }
  public func decodeWithOptimizer(from: inout any EstimatorDecoder) throws -> TreeRegressorModel { throw _unavailable() }
  public func makeTransformer() -> TreeRegressorModel { TreeRegressorModel() }
}
public struct TreeRegressorModel: @unchecked Sendable {
  public var featureColumnNames: [String] = []
  public var predictionColumnName: String = ""
  init() {}
}
public enum OptimizationStrategy: Sendable, Codable {
  case automatic
  case fast
  case lowMemory
  case nonSmooth
}
public protocol EstimatorDecoder {
  func decode<T>(_ a: T.Type) throws -> T
  func decodeOptimizer<T>(_ a: T.Type) throws -> T
}
extension EstimatorDecoder {
  public func decode<T>(_ a: T.Type) throws -> T { throw _unavailable() }
  public func decodeOptimizer<T>(_ a: T.Type) throws -> T { throw _unavailable() }
}
public protocol EstimatorEncoder {
  func encode<T>(_ a: T) throws
  func encodeOptimizer<T>(_ a: T) throws
}
extension EstimatorEncoder {
  public func encode<T>(_ a: T) throws { throw _unavailable() }
  public func encodeOptimizer<T>(_ a: T) throws { throw _unavailable() }
}
public protocol Classifier {
  associatedtype Label
}
public struct LogisticRegressionClassifier: @unchecked Sendable {
  init() {}
}
extension LogisticRegressionClassifier { public struct Configuration: @unchecked Sendable, Codable {
  public var convergenceThreshold: Double = 0
  public var earlyStopIterationCount: Int = 0
  public var l1Penalty: Double = 0
  public var l2Penalty: Double = 0
  public var maximumIterations: Int = 0
  public var optimizationStrategy: OptimizationStrategy = .automatic
  public var scaleFeatures: Bool = false
  public var stepSize: Double = 0
  public init() {  }
} }
public struct LogisticRegressionClassifierModel: @unchecked Sendable {
  public var featureCount: Int = 0
  init() {}
}
public struct BoostedTreeClassifier: @unchecked Sendable {
  public var featureColumnNames: [String] = []
  private var _configuration: BoostedTreeConfiguration?; public var configuration: BoostedTreeConfiguration { get { _configuration ?? BoostedTreeConfiguration() } set { _configuration = newValue } }
  init() {}
}
public struct BoostedTreeConfiguration: @unchecked Sendable, Codable {
  public var columnSubsample: Double = 0
  public var earlyStoppingIterationCount: Int? = nil
  public var learningRate: Double = 0
  public var maximumDepth: Int = 0
  public var maximumIterations: Int = 0
  public var minimumChildWeight: Double = 0
  public var minimumLossReduction: Double = 0
  public var parallelTreeCount: Int = 0
  public var randomSeed: Int = 0
  public var rowSubsample: Double = 0
  public var stepSize: Double = 0
  public init() {  }
}
public struct FullyConnectedNetworkClassifier: @unchecked Sendable {
  private var _configuration: FullyConnectedNetworkConfiguration?; public var configuration: FullyConnectedNetworkConfiguration { get { _configuration ?? FullyConnectedNetworkConfiguration() } set { _configuration = newValue } }
  init() {}
}
public struct FullyConnectedNetworkClassifierModel: @unchecked Sendable, Codable {
  init() {}
}
public struct FullyConnectedNetworkMultiLabelClassifier: @unchecked Sendable {
  private var _configuration: FullyConnectedNetworkConfiguration?; public var configuration: FullyConnectedNetworkConfiguration { get { _configuration ?? FullyConnectedNetworkConfiguration() } set { _configuration = newValue } }
  public static var defaultConfiguration: FullyConnectedNetworkConfiguration { FullyConnectedNetworkConfiguration() }
  init() {}
}
public struct FullyConnectedNetworkMultiLabelClassifierModel: @unchecked Sendable, Codable {
  init() {}
}
public struct FullyConnectedNetworkConfiguration: @unchecked Sendable, Codable {
  public var batchSize: Int = 0
  public var dropoutProbability: Float = 0
  public var earlyStopIterationCount: Int = 0
  public var earlyStoppingTolerance: Double = 0
  public var hiddenUnitCounts: [Int] = []
  public var learningRate: Float = 0
  public var maximumIterations: Int = 0
  public var randomSeed: Int = 0
  public init() {  }
}
public struct TreeClassifierModel: @unchecked Sendable {
  public var classCount: Int = 0
  public var featureColumnNames: [String] = []
  public var predictionColumnName: String = ""
  init() {}
}
public struct TimeSeriesClassifier: @unchecked Sendable {
  private var _configuration: TimeSeriesClassifierConfiguration?; public var configuration: TimeSeriesClassifierConfiguration { get { _configuration ?? TimeSeriesClassifierConfiguration() } set { _configuration = newValue } }
  init() {}
}
extension TimeSeriesClassifier { public struct Model: @unchecked Sendable, Codable {
  public var stride: Int = 0
  init() {}
  public func export(to: URL) throws { throw _unavailable() }
  public func export(to: URL, metadata: ModelMetadata) throws { throw _unavailable() }
} }
public struct TimeSeriesClassifierConfiguration: @unchecked Sendable, Codable {
  public var batchSize: Int = 0
  public var earlyStoppingIterationCount: Int = 0
  public var earlyStoppingTolerance: Float = 0
  public var learningRate: Float = 0
  public var maximumIterationCount: Int = 0
  public var maximumSequenceLength: Int = 0
  public var minimumSequenceLength: Int = 0
  public var randomSeed: Int? = nil
  public init() {  }
}
public struct Classification: @unchecked Sendable, Codable {
  public var probability: Float = 0
  init() {}
}
public struct ClassificationDistribution: @unchecked Sendable, Codable {
  public var endIndex: Int = 0
  public var startIndex: Int = 0
  public init<C>(_ a: C) {  }
  init() {}
  public func index(after: Int) -> Int { 0 }
  public func index(before: Int) -> Int { 0 }
}
public struct ClassificationMetrics: @unchecked Sendable {
  public var accuracy: Double = 0
  public var exampleCount: Int = 0
  public var restrictToKnownLabels: Bool = false
  public init<Predicted, Correct>(_ a: Predicted, _ b: Correct) {  }
  public init() {  }
}
public struct MultiLabelClassificationMetrics: @unchecked Sendable {
  public var exampleCount: Int = 0
  public var meanAveragePrecision: Float = 0
  init() {}
}
extension MultiLabelClassificationMetrics { public enum ThresholdSelectionStrategy: Sendable, Codable {
  case balancedPrecisionAndRecall
  case precision(Float, minimumRecall: Float)
  case recall(Float, minimumPrecision: Float)
} }
public struct TransformerToEstimatorAdaptor: @unchecked Sendable {
  private var _transformer: Transformer?; public var transformer: Transformer { get { _transformer ?? _missing() } set { _transformer = newValue } }
  public init(_ a: Transformer) {  }
  init() {}
  public func encode(_ a: Transformer, to: inout any EstimatorEncoder) throws { throw _unavailable() }
  public func decode(from: inout any EstimatorDecoder) throws -> Transformer { throw _unavailable() }
}
public struct TransformerToTemporalAdaptor: @unchecked Sendable {
  init() {}
}
public struct TransformerToUpdatableEstimatorAdaptor: @unchecked Sendable {
  private var _transformer: Transformer?; public var transformer: Transformer { get { _transformer ?? _missing() } set { _transformer = newValue } }
  public init(_ a: Transformer) {  }
  init() {}
  public func encode(_ a: Transformer, to: inout any EstimatorEncoder) throws { throw _unavailable() }
  public func decode(from: inout any EstimatorDecoder) throws -> Transformer { throw _unavailable() }
  public func encodeWithOptimizer(_ a: Transformer, to: inout any EstimatorEncoder) throws { throw _unavailable() }
  public func decodeWithOptimizer(from: inout any EstimatorDecoder) throws -> Transformer { throw _unavailable() }
  public func makeTransformer() -> Transformer { _missing("makeTransformer") }
}
public struct UpdatableEstimatorToTemporalAdaptor: @unchecked Sendable {
  init() {}
}
public struct UpdatableEstimatorToSupervisedAdaptor: @unchecked Sendable {
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  public init(_ a: Estimator) {  }
  init() {}
}
public struct UpdatableSupervisedEstimatorToTemporalAdaptor: @unchecked Sendable {
  init() {}
}
public struct UpdatableTemporalEstimatorToSupervisedAdaptor: @unchecked Sendable {
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  public init(_ a: Estimator) {  }
  init() {}
}
public struct EstimatorToSupervisedAdaptor: @unchecked Sendable {
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  public init(_ a: Estimator) {  }
  init() {}
}
public struct EstimatorToTemporalAdaptor: @unchecked Sendable {
  init() {}
}
public struct SupervisedEstimatorToTemporalAdaptor: @unchecked Sendable {
  init() {}
}
public struct TabularEstimatorToSupervisedAdaptor: @unchecked Sendable {
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  init() {}
}
public struct TabularTransformerToEstimatorAdaptor: @unchecked Sendable {
  private var _transformer: Transformer?; public var transformer: Transformer { get { _transformer ?? _missing() } set { _transformer = newValue } }
  public init(_ a: Transformer) {  }
  init() {}
  public func encode(_ a: Transformer, to: inout any EstimatorEncoder) throws { throw _unavailable() }
  public func decode(from: inout any EstimatorDecoder) throws -> Transformer { throw _unavailable() }
}
public struct TabularTransformerToUpdatableEstimatorAdaptor: @unchecked Sendable {
  private var _transformer: Transformer?; public var transformer: Transformer { get { _transformer ?? _missing() } set { _transformer = newValue } }
  public init(_ a: Transformer) {  }
  init() {}
  public func makeTransformer() -> Transformer { _missing("makeTransformer") }
  public func encode(_ a: Transformer, to: inout any EstimatorEncoder) throws { throw _unavailable() }
  public func decode(from: inout any EstimatorDecoder) throws -> Transformer { throw _unavailable() }
  public func encodeWithOptimizer(_ a: Transformer, to: inout any EstimatorEncoder) throws { throw _unavailable() }
  public func decodeWithOptimizer(from: inout any EstimatorDecoder) throws -> Transformer { throw _unavailable() }
}
public struct UpdatableTabularEstimatorToSupervisedAdaptor: @unchecked Sendable {
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  init() {}
}
public struct TemporalAdaptor: @unchecked Sendable {
  init() {}
}
public struct TemporalTransformerToEstimatorAdaptor: @unchecked Sendable {
  private var _transformer: Transformer?; public var transformer: Transformer { get { _transformer ?? _missing() } set { _transformer = newValue } }
  public init(_ a: Transformer) {  }
  init() {}
  public func encode(_ a: Transformer, to: inout any EstimatorEncoder) throws { throw _unavailable() }
  public func decode(from: inout any EstimatorDecoder) throws -> Transformer { throw _unavailable() }
}
public struct TemporalEstimatorToSupervisedAdaptor: @unchecked Sendable {
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  public init(_ a: Estimator) {  }
  init() {}
}
public struct TemporalTransformerToUpdatableEstimatorAdaptor: @unchecked Sendable {
  private var _transformer: Transformer?; public var transformer: Transformer { get { _transformer ?? _missing() } set { _transformer = newValue } }
  public init(_ a: Transformer) {  }
  init() {}
  public func encode(_ a: Transformer, to: inout any EstimatorEncoder) throws { throw _unavailable() }
  public func decode(from: inout any EstimatorDecoder) throws -> Transformer { throw _unavailable() }
  public func encodeWithOptimizer(_ a: Transformer, to: inout any EstimatorEncoder) throws { throw _unavailable() }
  public func decodeWithOptimizer(from: inout any EstimatorDecoder) throws -> Transformer { throw _unavailable() }
  public func makeTransformer() -> Transformer { _missing("makeTransformer") }
}
public struct PreprocessingEstimator: @unchecked Sendable {
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  init() {}
}
public struct PreprocessingTemporalEstimator: @unchecked Sendable {
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  init() {}
}
public struct PreprocessingSupervisedEstimator: @unchecked Sendable {
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  init() {}
}
public struct PreprocessingSupervisedTemporalEstimator: @unchecked Sendable {
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  init() {}
}
public struct PreprocessingUpdatableEstimator: @unchecked Sendable {
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  init() {}
}
public struct PreprocessingUpdatableTemporalEstimator: @unchecked Sendable {
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  init() {}
}
public struct PreprocessingUpdatableSupervisedEstimator: @unchecked Sendable {
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  init() {}
}
public struct PreprocessingUpdatableSupervisedTemporalEstimator: @unchecked Sendable {
  private var _estimator: Estimator?; public var estimator: Estimator { get { _estimator ?? _missing() } set { _estimator = newValue } }
  init() {}
}
public struct ComposedTransformer: @unchecked Sendable, Codable {
  init() {}
}
public struct ComposedTemporalTransformer: @unchecked Sendable, Codable {
  init() {}
}
public struct ComposedTabularTransformer: @unchecked Sendable, Codable {
  init() {}
}
public enum AudioPreprocessingError: Swift.Error, Sendable, LocalizedError {
  case incompatibleTargetFormatForConversion(inputFormat: AVAudioFormat, targetFormat: AVAudioFormat)
}
public enum AudioReaderError: Swift.Error, Sendable, LocalizedError {
  case microphoneAuthorizationDenied
  case microphoneAuthorizationRestricted
  case sourceDeviceNotAvailable
}
public enum CompatibilityError: Swift.Error, Sendable, LocalizedError {
  case unsupportedRevision(Int)
}
public enum ConcatenationError: Swift.Error, Sendable, LocalizedError {
  case mismatchedShapes
  case nonUniformShapes(columnName: String)
}
public enum DatasetError: Swift.Error, Sendable, LocalizedError {
  case incompatibleDataFormat(URL, debugDescription: String)
  case incorrectName(URL, debugDescription: String)
  case missingResource(URL)
  case unreadableResource(URL)
}
public enum EstimatorEncodingError: Swift.Error, Sendable, LocalizedError {
  case invalidState(debugDescription: String)
}
public enum ModelCompatibilityError: Swift.Error, Sendable, LocalizedError {
  case incompatibleInputCount(expected: Int, actual: Int)
  case incompatibleInputDataFormat(expected: MLFeatureType, actual: MLFeatureType)
  case incompatibleInputMultiArrayDataType(MLMultiArrayDataType)
  case incompatibleLabelType
  case incompatibleMetadataKey(name: String)
  case incompatibleOutputCount(expected: Int, actual: Int)
  case incompatibleOutputDataFormat(expected: MLFeatureType, actual: MLFeatureType)
  case missingInput(name: String)
  case missingLabel
  case missingLabelProbabilities
  case missingOutput(name: String)
  case missingPredictedFeature
}
public enum ModelUpdateError: Swift.Error, Sendable, LocalizedError {
  case invalidState(debugDescription: String)
}
public enum OptimizationError: Swift.Error, Sendable, LocalizedError {
  case numericOverflow
  case numericUnderflow
  case unsupportedPlatform
}
public enum PipelineDataError: Swift.Error, Sendable, LocalizedError {
  case emptyInput(operation: String)
  case incompatibleConfiguration(operation: String, debugDescription: String)
  case incompatibleDataFormat(operation: String, debugDescription: String)
  case incompatibleShape([Int], debugDescription: String)
  case missingAnnotation(operation: String)
  case missingValue(operation: String)
  case unrecognizedCategory(operation: String, category: String)
}
public enum SerializationError: Swift.Error, Sendable, LocalizedError {
  case notRepresentableAsCoreML(debugDescription: String)
  case packageAlreadyExists(URL)
  case packageNotFound(URL)
}
public enum TabularPipelineDataError: Swift.Error, Sendable, LocalizedError {
  case incorrectType(operation: String, columnName: String, actual: String, expected: String)
  case missingColumn(operation: String, columnName: String)
  case missingValues(operation: String, columnName: String)
}
public enum VideoReaderError: Swift.Error, Sendable, LocalizedError {
  case cameraAuthorizationDenied
  case cameraAuthorizationRestricted
  case frameRateNotSupported(Double)
  case missingVideoTrack(URL)
  case sourceCameraNotAvailable
  case captureSessionStopped
}
public func rootMeanSquaredError<T>(_ a: some Collection, _ b: some Collection) -> T { _missing("rootMeanSquaredError") }
public func maximumAbsoluteError<T>(_ a: some Collection, _ b: some Collection) -> T { _missing("maximumAbsoluteError") }
public func meanAbsoluteError<T>(_ a: some Collection, _ b: some Collection) -> T { _missing("meanAbsoluteError") }
public func meanSquaredError<T>(_ a: some Collection, _ b: some Collection) -> T { _missing("meanSquaredError") }
