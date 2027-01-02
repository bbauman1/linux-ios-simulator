// The names of Apple's CreateML, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import TabularData
import Vision
@_exported import CoreGraphics
import Combine
import CoreML
import NaturalLanguage

func _missing<T>(_ what: String = #function) -> T { fatalError("CreateML: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct MLObjectDetector: @unchecked Sendable {
  private var _trainingMetrics: [MLObjectDetectorMetrics] = []; public var trainingMetrics: MLObjectDetectorMetrics { get { _trainingMetrics.first ?? MLObjectDetectorMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLObjectDetectorMetrics] = []; public var validationMetrics: MLObjectDetectorMetrics { get { _validationMetrics.first ?? MLObjectDetectorMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  private var _modelParameters: [MLObjectDetector.ModelParameters] = []; public var modelParameters: MLObjectDetector.ModelParameters { get { _modelParameters.first ?? MLObjectDetector.ModelParameters() } set { _modelParameters = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(checkpoint: MLCheckpoint) throws {  }
  public init(trainingData: MLObjectDetector.DataSource, parameters: MLObjectDetector.ModelParameters, annotationType: MLObjectDetector.AnnotationType) throws {  }
  public init(trainingData: MLDataTable, imageColumn: String, annotationColumn: String, annotationType: MLObjectDetector.AnnotationType, parameters: MLObjectDetector.ModelParameters) throws {  }
  init() {}
  public static func train(trainingData: MLObjectDetector.DataSource, annotationType: MLObjectDetector.AnnotationType, parameters: MLObjectDetector.ModelParameters, sessionParameters: MLTrainingSessionParameters) throws -> MLJob<MLObjectDetector> { throw _unavailable() }
  public static func makeTrainingSession(trainingData: MLObjectDetector.DataSource, annotationType: MLObjectDetector.AnnotationType, parameters: MLObjectDetector.ModelParameters, sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLObjectDetector> { throw _unavailable() }
  public static func resume(_ a: MLTrainingSession<MLObjectDetector>) throws -> MLJob<MLObjectDetector> { throw _unavailable() }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLObjectDetector> { throw _unavailable() }
  public func evaluation(on: MLObjectDetector.DataSource) -> MLObjectDetectorMetrics { MLObjectDetectorMetrics() }
  public func evaluation(on: MLDataTable, imageColumn: String, annotationColumn: String) -> MLObjectDetectorMetrics { MLObjectDetectorMetrics() }
  public func prediction(from: URL) throws -> [String: Any] { throw _unavailable() }
  public func predictions(from: [URL]) throws -> [[String: Any]] { throw _unavailable() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLObjectDetector { public struct ObjectAnnotation: @unchecked Sendable {
  public var label: String = ""
  public var boundingBox: CGRect = .zero
  public var confidence: Double = 0
  public var playgroundDescription: Any = ()
  public init(label: String, boundingBox: CGRect, confidence: Double) { self.label = label; self.boundingBox = boundingBox; self.confidence = confidence }
  init() {}
} }
extension MLObjectDetector { public enum DataSource: Sendable {
  case directoryWithImagesAndJsonAnnotation(at: URL)
  case directoryWithImages(at: URL, annotationFile: URL)
  case table(MLDataTable, imageColumn: String, annotationColumn: String)
  case frame(DataFrame, imageColumn: String, annotationColumn: String)
  public func gatherAnnotatedFileNames() throws -> DataFrame { throw _unavailable() }
  public func imagesWithObjectAnnotations() throws -> MLDataTable { throw _unavailable() }
  public func stratifiedSplit(proportions: [Double], seed: Int, annotationColumn: String) throws -> MLDataTable { throw _unavailable() }
} }
extension MLObjectDetector { public enum AnnotationType: Sendable {
  case boundingBox(units: MLBoundingBoxUnits, origin: MLBoundingBoxCoordinatesOrigin, anchor: MLBoundingBoxAnchor)
} }
public enum MLBoundingBoxUnits: Sendable {
  case pixel
  case normalized
}
public enum MLBoundingBoxAnchor: Sendable {
  case center
  case topLeft
  case bottomLeft
}
public enum MLBoundingBoxCoordinatesOrigin: Sendable {
  case topLeft
  case bottomLeft
}
extension MLObjectDetector { public struct ModelParameters: @unchecked Sendable {
  public var validation: MLObjectDetector.ModelParameters.ValidationData = .none
  public var batchSize: Int? = nil
  public var maxIterations: Int? = nil
  public var algorithm: MLObjectDetector.ModelParameters.ModelAlgorithmType = .darknetYolo
  public var gridSize: CGSize = .zero
  public var playgroundDescription: Any = ()
  public init(validation: MLObjectDetector.ModelParameters.ValidationData, batchSize: Int? = nil, maxIterations: Int? = nil) { self.validation = validation; self.batchSize = batchSize; self.maxIterations = maxIterations }
  public init(validation: MLObjectDetector.ModelParameters.ValidationData, batchSize: Int? = nil, maxIterations: Int? = nil, gridSize: CGSize, algorithm: MLObjectDetector.ModelParameters.ModelAlgorithmType) { self.validation = validation; self.batchSize = batchSize; self.maxIterations = maxIterations; self.gridSize = gridSize; self.algorithm = algorithm }
  public init(validationData: MLObjectDetector.DataSource, batchSize: Int? = nil, maxIterations: Int? = nil) throws { self.batchSize = batchSize; self.maxIterations = maxIterations }
  init() {}
} }
extension MLObjectDetector.ModelParameters { public enum ValidationData: Sendable {
  case split(strategy: MLSplitStrategy)
  case dataFrame(DataFrame, imageColumn: String, annotationColumn: String)
  case dataSource(MLObjectDetector.DataSource)
  case table(MLDataTable, imageColumn: String, annotationColumn: String)
  case none
} }
extension MLObjectDetector.ModelParameters { public enum ModelAlgorithmType: Sendable, Equatable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
  case darknetYolo
  case transferLearning(MLObjectDetector.ModelParameters.FeatureExtractorType)
} }
extension MLObjectDetector.ModelParameters { public enum FeatureExtractorType: Sendable {
  case objectPrint(revision: Int)
} }
public struct MLHandPoseClassifier: @unchecked Sendable {
  private var _trainingMetrics: [MLClassifierMetrics] = []; public var trainingMetrics: MLClassifierMetrics { get { _trainingMetrics.first ?? MLClassifierMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLClassifierMetrics] = []; public var validationMetrics: MLClassifierMetrics { get { _validationMetrics.first ?? MLClassifierMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  private var _modelParameters: [MLHandPoseClassifier.ModelParameters] = []; public var modelParameters: MLHandPoseClassifier.ModelParameters { get { _modelParameters.first ?? MLHandPoseClassifier.ModelParameters() } set { _modelParameters = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(checkpoint: MLCheckpoint) throws {  }
  public init(trainingData: MLHandPoseClassifier.DataSource, parameters: MLHandPoseClassifier.ModelParameters) throws {  }
  init() {}
  public static func train(trainingData: MLHandPoseClassifier.DataSource, parameters: MLHandPoseClassifier.ModelParameters, sessionParameters: MLTrainingSessionParameters) throws -> MLJob<MLHandPoseClassifier> { throw _unavailable() }
  public static func makeTrainingSession(trainingData: MLHandPoseClassifier.DataSource, parameters: MLHandPoseClassifier.ModelParameters, sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLHandPoseClassifier> { throw _unavailable() }
  public static func resume(_ a: MLTrainingSession<MLHandPoseClassifier>) throws -> MLJob<MLHandPoseClassifier> { throw _unavailable() }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLHandPoseClassifier> { throw _unavailable() }
  public func evaluation(on: MLHandPoseClassifier.DataSource) throws -> MLClassifierMetrics { throw _unavailable() }
  public func prediction(from: URL) throws -> [(label: String, confidence: Double)] { throw _unavailable() }
  public func predictions(from: [URL]) throws -> [[(label: String, confidence: Double)]] { throw _unavailable() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLHandPoseClassifier { public enum DataSource: Sendable {
  case labeledDirectories(at: URL)
  case labeledFiles(at: URL)
  case directoryWithImagesAndAnnotation(at: URL, annotationFile: URL, imageColumn: String, labelColumn: String)
  case labeledImageDataFrame(DataFrame, imageColumn: String, labelColumn: String)
  case labeledKeypointsDataFrame(DataFrame, sessionIdColumn: String, labelColumn: String, featureColumn: String)
  case labeledImageData(table: MLDataTable, imageColumn: String, labelColumn: String)
  case labeledKeypointsData(table: MLDataTable, sessionIdColumn: String, labelColumn: String, featureColumn: String)
  public func extractKeypoints() throws -> DataFrame { throw _unavailable() }
  public func gatherAnnotatedFileNames() throws -> DataFrame? { throw _unavailable() }
  public func labeledMedia() throws -> [String : [URL]] { throw _unavailable() }
  public func imagesWithAnnotations() throws -> MLDataTable { throw _unavailable() }
  public func keypointsWithAnnotations() throws -> MLDataTable { throw _unavailable() }
  public func stratifiedSplit(proportions: [Double], seed: Int, labelColumn: String) throws -> MLDataTable { throw _unavailable() }
} }
extension MLHandPoseClassifier { public struct ModelParameters: @unchecked Sendable {
  public var maximumIterations: Int = 0
  public var batchSize: Int = 0
  public var algorithm: MLHandPoseClassifier.ModelParameters.ModelAlgorithmType = .gcn
  public var augmentationOptions: MLHandPoseClassifier.ImageAugmentationOptions = []
  public var validation: MLHandPoseClassifier.ModelParameters.ValidationData = .none
  public var playgroundDescription: Any = ()
  public init(validation: MLHandPoseClassifier.ModelParameters.ValidationData, batchSize: Int, maximumIterations: Int, augmentationOptions: MLHandPoseClassifier.ImageAugmentationOptions = [], algorithm: MLHandPoseClassifier.ModelParameters.ModelAlgorithmType) { self.validation = validation; self.batchSize = batchSize; self.maximumIterations = maximumIterations; self.augmentationOptions = augmentationOptions; self.algorithm = algorithm }
  init() {}
} }
extension MLHandPoseClassifier { public struct ImageAugmentationOptions: OptionSet, @unchecked Sendable, Codable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let horizontallyFlip = ImageAugmentationOptions(rawValue: 1 << 0)
  public static let rotate = ImageAugmentationOptions(rawValue: 1 << 1)
  public static let scale = ImageAugmentationOptions(rawValue: 1 << 2)
  public static let translate = ImageAugmentationOptions(rawValue: 1 << 3)
} }
extension MLHandPoseClassifier.ModelParameters { public enum ValidationData: Sendable {
  case dataSource(MLHandPoseClassifier.DataSource)
  case split(strategy: MLSplitStrategy)
  case none
} }
extension MLHandPoseClassifier.ModelParameters { public enum ModelAlgorithmType: Sendable {
  case gcn
} }
public struct MLActionClassifier: @unchecked Sendable {
  private var _trainingMetrics: [MLClassifierMetrics] = []; public var trainingMetrics: MLClassifierMetrics { get { _trainingMetrics.first ?? MLClassifierMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLClassifierMetrics] = []; public var validationMetrics: MLClassifierMetrics { get { _validationMetrics.first ?? MLClassifierMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  private var _modelParameters: [MLActionClassifier.ModelParameters] = []; public var modelParameters: MLActionClassifier.ModelParameters { get { _modelParameters.first ?? MLActionClassifier.ModelParameters() } set { _modelParameters = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(checkpoint: MLCheckpoint) throws {  }
  public init(trainingData: MLActionClassifier.DataSource, parameters: MLActionClassifier.ModelParameters) throws {  }
  init() {}
  public static func train(trainingData: MLActionClassifier.DataSource, parameters: MLActionClassifier.ModelParameters, sessionParameters: MLTrainingSessionParameters) throws -> MLJob<MLActionClassifier> { throw _unavailable() }
  public static func makeTrainingSession(trainingData: MLActionClassifier.DataSource, parameters: MLActionClassifier.ModelParameters, sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLActionClassifier> { throw _unavailable() }
  public static func resume(_ a: MLTrainingSession<MLActionClassifier>) throws -> MLJob<MLActionClassifier> { throw _unavailable() }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLActionClassifier> { throw _unavailable() }
  public func evaluation(on: MLActionClassifier.DataSource) throws -> MLClassifierMetrics { throw _unavailable() }
  public func prediction(from: URL) throws -> [MLActionClassifier.Prediction] { throw _unavailable() }
  public func predictions(from: [URL]) throws -> [[MLActionClassifier.Prediction]] { throw _unavailable() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLActionClassifier { public struct Prediction: @unchecked Sendable {
  public var results: [(label: String, confidence: Double)] = []
  private var _frameRange: [Range<Int>] = []; public var frameRange: Range<Int> { get { _frameRange.first ?? _missing() } set { _frameRange = [newValue] } }
  init() {}
} }
extension MLActionClassifier { public enum DataSource: Sendable {
  case labeledDirectories(at: URL)
  case labeledFiles(at: URL)
  case directoryWithVideosAndAnnotation(at: URL, annotationFile: URL, videoColumn: String, labelColumn: String, startTimeColumn: String?, endTimeColumn: String?)
  case labeledVideoData(table: MLDataTable, videoColumn: String, labelColumn: String, startTimeColumn: String?, endTimeColumn: String?)
  case labeledKeypointsDataFrame(DataFrame, sessionIdColumn: String, labelColumn: String, featureColumn: String)
  case labeledKeypointsData(table: MLDataTable, sessionIdColumn: String, labelColumn: String, featureColumn: String)
  case labeledVideoDataFrame(DataFrame, videoColumn: String, labelColumn: String, startTimeColumn: String?, endTimeColumn: String?)
  public func extractKeypoints(targetFrameRate: Double) throws -> DataFrame { throw _unavailable() }
  public func gatherAnnotatedFileNames() throws -> DataFrame? { throw _unavailable() }
  public func videosWithAnnotations() throws -> MLDataTable { throw _unavailable() }
  public func keypointsWithAnnotations(targetFrameRate: Double) throws -> MLDataTable { throw _unavailable() }
  public func stratifiedSplit(proportions: [Double], seed: Int, labelColumn: String) throws -> MLDataTable { throw _unavailable() }
} }
extension MLActionClassifier { public struct ModelParameters: @unchecked Sendable {
  public var maximumIterations: Int = 0
  public var batchSize: Int = 0
  public var targetFrameRate: Double = 0
  public var predictionWindowSize: Int = 0
  public var algorithm: MLActionClassifier.ModelParameters.ModelAlgorithmType = .stgcn
  public var augmentationOptions: MLActionClassifier.VideoAugmentationOptions = []
  public var validation: MLActionClassifier.ModelParameters.ValidationData = .none
  public var playgroundDescription: Any = ()
  public init(validation: MLActionClassifier.ModelParameters.ValidationData, batchSize: Int, maximumIterations: Int, predictionWindowSize: Int, augmentationOptions: MLActionClassifier.VideoAugmentationOptions = [], algorithm: MLActionClassifier.ModelParameters.ModelAlgorithmType, targetFrameRate: Double) { self.validation = validation; self.batchSize = batchSize; self.maximumIterations = maximumIterations; self.predictionWindowSize = predictionWindowSize; self.augmentationOptions = augmentationOptions; self.algorithm = algorithm; self.targetFrameRate = targetFrameRate }
  init() {}
} }
extension MLActionClassifier.ModelParameters { public enum ValidationData: Sendable {
  case dataSource(MLActionClassifier.DataSource)
  case split(strategy: MLSplitStrategy)
  case none
} }
extension MLActionClassifier { public struct VideoAugmentationOptions: OptionSet, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let horizontalFlip = VideoAugmentationOptions(rawValue: 1 << 0)
} }
extension MLActionClassifier.ModelParameters { public enum ModelAlgorithmType: Sendable {
  case stgcn
} }
public struct MLHandActionClassifier: @unchecked Sendable {
  private var _trainingMetrics: [MLClassifierMetrics] = []; public var trainingMetrics: MLClassifierMetrics { get { _trainingMetrics.first ?? MLClassifierMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLClassifierMetrics] = []; public var validationMetrics: MLClassifierMetrics { get { _validationMetrics.first ?? MLClassifierMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  private var _modelParameters: [MLHandActionClassifier.ModelParameters] = []; public var modelParameters: MLHandActionClassifier.ModelParameters { get { _modelParameters.first ?? MLHandActionClassifier.ModelParameters() } set { _modelParameters = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(checkpoint: MLCheckpoint) throws {  }
  public init(trainingData: MLHandActionClassifier.DataSource, parameters: MLHandActionClassifier.ModelParameters) throws {  }
  init() {}
  public static func train(trainingData: MLHandActionClassifier.DataSource, parameters: MLHandActionClassifier.ModelParameters, sessionParameters: MLTrainingSessionParameters) throws -> MLJob<MLHandActionClassifier> { throw _unavailable() }
  public static func makeTrainingSession(trainingData: MLHandActionClassifier.DataSource, parameters: MLHandActionClassifier.ModelParameters, sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLHandActionClassifier> { throw _unavailable() }
  public static func resume(_ a: MLTrainingSession<MLHandActionClassifier>) throws -> MLJob<MLHandActionClassifier> { throw _unavailable() }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLHandActionClassifier> { throw _unavailable() }
  public func evaluation(on: MLHandActionClassifier.DataSource) throws -> MLClassifierMetrics { throw _unavailable() }
  public func prediction(from: URL) throws -> [MLHandActionClassifier.Prediction] { throw _unavailable() }
  public func predictions(from: [URL]) throws -> [[MLHandActionClassifier.Prediction]] { throw _unavailable() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLHandActionClassifier { public struct Prediction: @unchecked Sendable {
  public var results: [(label: String, confidence: Double)] = []
  private var _frameRange: [Range<Int>] = []; public var frameRange: Range<Int> { get { _frameRange.first ?? _missing() } set { _frameRange = [newValue] } }
  init() {}
} }
extension MLHandActionClassifier { public enum DataSource: Sendable {
  case labeledDirectories(at: URL)
  case labeledFiles(at: URL)
  case directoryWithVideosAndAnnotation(at: URL, annotationFile: URL, videoColumn: String, labelColumn: String, startTimeColumn: String?, endTimeColumn: String?)
  case labeledVideoDataFrame(DataFrame, videoColumn: String, labelColumn: String, startTimeColumn: String?, endTimeColumn: String?)
  case labeledVideoData(table: MLDataTable, videoColumn: String, labelColumn: String, startTimeColumn: String?, endTimeColumn: String?)
  case labeledKeypointsDataFrame(DataFrame, sessionIdColumn: String, labelColumn: String, featureColumn: String)
  case labeledKeypointsData(table: MLDataTable, sessionIdColumn: String, labelColumn: String, featureColumn: String)
  public func labeledMedia() throws -> [String : [URL]] { throw _unavailable() }
  public func videosWithAnnotations() throws -> MLDataTable { throw _unavailable() }
  public func keypointsWithAnnotations(targetFrameRate: Double) throws -> MLDataTable { throw _unavailable() }
  public func stratifiedSplit(proportions: [Double], seed: Int, labelColumn: String) throws -> MLDataTable { throw _unavailable() }
  public func extractKeypoints(targetFrameRate: Double) throws -> DataFrame { throw _unavailable() }
  public func gatherAnnotatedFileNames() throws -> DataFrame? { throw _unavailable() }
} }
extension MLHandActionClassifier { public struct ModelParameters: @unchecked Sendable {
  public var maximumIterations: Int = 0
  public var batchSize: Int = 0
  public var targetFrameRate: Double = 0
  public var predictionWindowSize: Int = 0
  public var algorithm: MLHandActionClassifier.ModelParameters.ModelAlgorithmType = .gcn
  public var augmentationOptions: MLHandActionClassifier.VideoAugmentationOptions = []
  public var validation: MLHandActionClassifier.ModelParameters.ValidationData = .none
  public var playgroundDescription: Any = ()
  public init(validation: MLHandActionClassifier.ModelParameters.ValidationData, batchSize: Int, maximumIterations: Int, predictionWindowSize: Int, augmentationOptions: MLHandActionClassifier.VideoAugmentationOptions = [], algorithm: MLHandActionClassifier.ModelParameters.ModelAlgorithmType, targetFrameRate: Double) { self.validation = validation; self.batchSize = batchSize; self.maximumIterations = maximumIterations; self.predictionWindowSize = predictionWindowSize; self.augmentationOptions = augmentationOptions; self.algorithm = algorithm; self.targetFrameRate = targetFrameRate }
  init() {}
} }
extension MLHandActionClassifier { public struct VideoAugmentationOptions: OptionSet, @unchecked Sendable, Codable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let dropFrames = VideoAugmentationOptions(rawValue: 1 << 0)
  public static let horizontallyFlip = VideoAugmentationOptions(rawValue: 1 << 1)
  public static let interpolateFrames = VideoAugmentationOptions(rawValue: 1 << 2)
  public static let rotate = VideoAugmentationOptions(rawValue: 1 << 3)
  public static let scale = VideoAugmentationOptions(rawValue: 1 << 4)
  public static let translate = VideoAugmentationOptions(rawValue: 1 << 5)
} }
extension MLHandActionClassifier.ModelParameters { public enum ValidationData: Sendable {
  case dataSource(MLHandActionClassifier.DataSource)
  case split(strategy: MLSplitStrategy)
  case none
} }
extension MLHandActionClassifier.ModelParameters { public enum ModelAlgorithmType: Sendable {
  case gcn
} }
public struct MLStyleTransfer: @unchecked Sendable {
  public var playgroundDescription: Any = ()
  public init(checkpoint: MLCheckpoint) throws {  }
  public init(trainingData: MLStyleTransfer.DataSource, parameters: MLStyleTransfer.ModelParameters) throws {  }
  init() {}
  public static func train(trainingData: MLStyleTransfer.DataSource, parameters: MLStyleTransfer.ModelParameters, sessionParameters: MLTrainingSessionParameters) throws -> MLJob<MLStyleTransfer> { throw _unavailable() }
  public static func makeTrainingSession(trainingData: MLStyleTransfer.DataSource, parameters: MLStyleTransfer.ModelParameters, sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLStyleTransfer> { throw _unavailable() }
  public static func resume(_ a: MLTrainingSession<MLStyleTransfer>) throws -> MLJob<MLStyleTransfer> { throw _unavailable() }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLStyleTransfer> { throw _unavailable() }
  public func stylize(image: CGImage) throws -> CGImage? { throw _unavailable() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public static func downloadAssets() throws { throw _unavailable() }
}
extension MLStyleTransfer { public enum DataSource: Sendable {
  case images(styleImage: URL, contentDirectory: URL, processingOption: VNImageCropAndScaleOption?)
  public func processImages(textelDensity: Int, styleImageDestination: URL? = nil, contentImagesDestination: URL? = nil) throws -> (processedStyleImage: URL, processedContentImages: URL) { throw _unavailable() }
} }
extension MLStyleTransfer { public struct ModelParameters: @unchecked Sendable {
  public var algorithm: MLStyleTransfer.ModelParameters.ModelAlgorithmType = .cnn
  public var maxIterations: Int = 0
  public var playgroundDescription: Any = ()
  public var styleStrength: Int = 0
  public var textelDensity: Int = 0
  public var validation: MLStyleTransfer.ModelParameters.ValidationData = .none
  public init(algorithm: MLStyleTransfer.ModelParameters.ModelAlgorithmType, validation: MLStyleTransfer.ModelParameters.ValidationData, maxIterations: Int, textelDensity: Int, styleStrength: Int) { self.algorithm = algorithm; self.validation = validation; self.maxIterations = maxIterations; self.textelDensity = textelDensity; self.styleStrength = styleStrength }
  init() {}
} }
extension MLStyleTransfer.ModelParameters { public enum ModelAlgorithmType: String, Sendable {
  case cnn
  case cnnLite
  public var playgroundDescription: Any { () }
} }
extension MLStyleTransfer.ModelParameters { public enum ValidationData: Sendable {
  case content(URL)
  case none
} }
public struct MLWordTagger: @unchecked Sendable {
  private var _modelParameters: [MLWordTagger.ModelParameters] = []; public var modelParameters: MLWordTagger.ModelParameters { get { _modelParameters.first ?? MLWordTagger.ModelParameters() } set { _modelParameters = [newValue] } }
  private var _trainingMetrics: [MLWordTaggerMetrics] = []; public var trainingMetrics: MLWordTaggerMetrics { get { _trainingMetrics.first ?? MLWordTaggerMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLWordTaggerMetrics] = []; public var validationMetrics: MLWordTaggerMetrics { get { _validationMetrics.first ?? MLWordTaggerMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(trainingData: [(tokens: [String], labels: [String])], parameters: MLWordTagger.ModelParameters) throws {  }
  init() {}
  public func evaluation(on: [(tokens: [String], labels: [String])]) -> MLWordTaggerMetrics { MLWordTaggerMetrics() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLWordTagger { public struct ModelParameters: @unchecked Sendable {
  private var _algorithm: [MLWordTagger.ModelAlgorithmType] = []; public var algorithm: MLWordTagger.ModelAlgorithmType { get { _algorithm.first ?? _missing() } set { _algorithm = [newValue] } }
  public var language: NLLanguage? = nil
  public var validation: MLWordTagger.ModelParameters.ValidationData = .none
  public var maxIterations: Int? = nil
  public var playgroundDescription: Any = ()
  public var validationData: MLDataTable? = nil
  public var tokenColumnValidationData: String? = nil
  public var labelColumnValidationData: String? = nil
  public init(validation: MLWordTagger.ModelParameters.ValidationData, algorithm: MLWordTagger.ModelAlgorithmType, language: NLLanguage? = nil) { self.validation = validation; self.algorithm = algorithm; self.language = language }
  public init(validationData: MLDataTable? = nil, algorithm: MLWordTagger.ModelAlgorithmType, language: NLLanguage? = nil, tokenColumnValidationData: String? = nil, labelColumnValidationData: String? = nil) { self.validationData = validationData; self.algorithm = algorithm; self.language = language; self.tokenColumnValidationData = tokenColumnValidationData; self.labelColumnValidationData = labelColumnValidationData }
  public init(validationData: [(tokens: [String], labels: [String])], algorithm: MLWordTagger.ModelAlgorithmType, language: NLLanguage? = nil) { self.algorithm = algorithm; self.language = language }
  init() {}
} }
extension MLWordTagger { public enum ModelAlgorithmType: Sendable {
  case crf(revision: Int?)
  case transferLearning(MLWordTagger.FeatureExtractorType, revision: Int)
  public var playgroundDescription: Any { () }
} }
extension MLWordTagger { public enum FeatureExtractorType: Sendable {
  case bertEmbedding
  case elmoEmbedding
  case dynamicEmbedding
  public var playgroundDescription: Any { () }
} }
extension MLWordTagger.ModelParameters { public enum ValidationData: Sendable {
  case split(strategy: MLSplitStrategy)
  case table(MLDataTable, tokenColumn: String, labelColumn: String)
  case dataFrame(DataFrame, tokenColumn: String, labelColumn: String)
  case tuples([(tokens: [String], labels: [String])])
  case none
} }
public struct MLWordTaggerMetrics: @unchecked Sendable {
  public var taggingError: Double = 0
  private var _precisionRecall: [MLDataTable] = []; public var precisionRecall: MLDataTable { get { _precisionRecall.first ?? MLDataTable() } set { _precisionRecall = [newValue] } }
  private var _confusion: [MLDataTable] = []; public var confusion: MLDataTable { get { _confusion.first ?? MLDataTable() } set { _confusion = [newValue] } }
  public var isValid: Bool = false
  public var error: (any Error)? = nil
  public var playgroundDescription: Any = ()
  private var _confusionDataFrame: [DataFrame] = []; public var confusionDataFrame: DataFrame { get { _confusionDataFrame.first ?? _missing() } set { _confusionDataFrame = [newValue] } }
  private var _precisionRecallDataFrame: [DataFrame] = []; public var precisionRecallDataFrame: DataFrame { get { _precisionRecallDataFrame.first ?? _missing() } set { _precisionRecallDataFrame = [newValue] } }
  init() {}
}
public struct MLGazetteer: @unchecked Sendable {
  private var _modelParameters: [MLGazetteer.ModelParameters] = []; public var modelParameters: MLGazetteer.ModelParameters { get { _modelParameters.first ?? MLGazetteer.ModelParameters() } set { _modelParameters = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(dictionary: [String : [String]], parameters: MLGazetteer.ModelParameters) throws {  }
  public init(labeledData: MLDataTable, textColumn: String, labelColumn: String, parameters: MLGazetteer.ModelParameters) throws {  }
  init() {}
  public func prediction(from: String) throws -> String { throw _unavailable() }
  public func predictions(from: [String]) throws -> [String] { throw _unavailable() }
  public func predictions(from: MLDataColumn<String>) throws -> MLDataColumn<String> { throw _unavailable() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLGazetteer { public struct ModelParameters: @unchecked Sendable {
  public var language: NLLanguage? = nil
  public var playgroundDescription: Any = ()
  public init(language: NLLanguage? = nil) { self.language = language }
  init() {}
} }
public struct MLWordEmbedding: @unchecked Sendable {
  private var _modelParameters: [MLWordEmbedding.ModelParameters] = []; public var modelParameters: MLWordEmbedding.ModelParameters { get { _modelParameters.first ?? MLWordEmbedding.ModelParameters() } set { _modelParameters = [newValue] } }
  public var dimension: Int = 0
  public var vocabularySize: Int = 0
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(dictionary: [String : [Double]], parameters: MLWordEmbedding.ModelParameters) throws {  }
  init() {}
  public func prediction(from: String, maxCount: Int, maxDistance: Double, distanceType: Double) throws -> [(text: String, distance: Double)] { throw _unavailable() }
  public func distance(between: String, and: String, distanceType: Double) -> Double { 0 }
  public func contains(_ a: String) -> Bool { false }
  public func vector(for a: String) -> [Double]? { nil }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLWordEmbedding { public struct ModelParameters: @unchecked Sendable {
  public var revision: Int = 0
  public var language: NLLanguage? = nil
  public var playgroundDescription: Any = ()
  public init(language: NLLanguage? = nil, revision: Int) { self.language = language; self.revision = revision }
  init() {}
} }
public struct MLActivityClassifier: @unchecked Sendable {
  private var _trainingMetrics: [MLClassifierMetrics] = []; public var trainingMetrics: MLClassifierMetrics { get { _trainingMetrics.first ?? MLClassifierMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLClassifierMetrics] = []; public var validationMetrics: MLClassifierMetrics { get { _validationMetrics.first ?? MLClassifierMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  private var _modelParameters: [MLActivityClassifier.ModelParameters] = []; public var modelParameters: MLActivityClassifier.ModelParameters { get { _modelParameters.first ?? MLActivityClassifier.ModelParameters() } set { _modelParameters = [newValue] } }
  public var featureColumns: [String] = []
  public var labelColumn: String = ""
  public var recordingFileColumn: String = ""
  public var playgroundDescription: Any = ()
  public init(checkpoint: MLCheckpoint) throws {  }
  init() {}
  public static func resume(_ a: MLTrainingSession<MLActivityClassifier>) throws -> MLJob<MLActivityClassifier> { throw _unavailable() }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLActivityClassifier> { throw _unavailable() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLActivityClassifier { public enum DataSource: Sendable {
  case labeledDirectories(at: URL)
  case directoryWithDataAndAnnotation(at: URL, annotationFileName: String, timeStampColumn: String, labelStartTimeColumn: String, labelEndTimeColumn: String)
  case dataFrame(DataFrame)
  public func labeledSensorData(featureColumns: [String], labelColumn: String? = nil, recordingFileColumn: String? = nil) throws -> MLDataTable { throw _unavailable() }
  public func stratifiedSplit(proportions: [Double], seed: Int, featureColumns: [String], labelColumn: String, recordingFileColumn: String) throws -> MLDataTable { throw _unavailable() }
  public func gatherAnnotatedFeatures(featureColumns: [String], labelColumn: String, recordingFileColumn: String? = nil) throws -> DataFrame { throw _unavailable() }
} }
extension MLActivityClassifier { public struct ModelParameters: @unchecked Sendable {
  public var validationData: MLDataTable? = nil
  public var batchSize: Int? = nil
  public var maximumIterations: Int? = nil
  public var predictionWindowSize: Int? = nil
  public var validation: MLActivityClassifier.ModelParameters.Validation = .none
  public var playgroundDescription: Any = ()
  public init(validation: MLActivityClassifier.ModelParameters.Validation, batchSize: Int? = nil, maximumIterations: Int? = nil, predictionWindowSize: Int? = nil) { self.validation = validation; self.batchSize = batchSize; self.maximumIterations = maximumIterations; self.predictionWindowSize = predictionWindowSize }
  init() {}
} }
extension MLActivityClassifier.ModelParameters { public enum Validation: Sendable {
  case split(strategy: MLSplitStrategy)
  case dataSource(MLActivityClassifier.DataSource)
  case none
} }
public enum MLClassifier: Sendable {
  case decisionTree(MLDecisionTreeClassifier)
  case randomForest(MLRandomForestClassifier)
  case boostedTree(MLBoostedTreeClassifier)
  case logisticRegression(MLLogisticRegressionClassifier)
  case supportVector(MLSupportVectorClassifier)
  public var targetColumn: String { "" }
  public var featureColumns: [String] { [] }
  public var trainingMetrics: MLClassifierMetrics { _missing() }
  public var validationMetrics: MLClassifierMetrics { _missing() }
  public var model: MLModel { _missing() }
  public var playgroundDescription: Any { () }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
public struct MLSupportVectorClassifier: @unchecked Sendable {
  private var _modelParameters: [MLSupportVectorClassifier.ModelParameters] = []; public var modelParameters: MLSupportVectorClassifier.ModelParameters { get { _modelParameters.first ?? MLSupportVectorClassifier.ModelParameters() } set { _modelParameters = [newValue] } }
  public var targetColumn: String = ""
  public var featureColumns: [String] = []
  private var _trainingMetrics: [MLClassifierMetrics] = []; public var trainingMetrics: MLClassifierMetrics { get { _trainingMetrics.first ?? MLClassifierMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLClassifierMetrics] = []; public var validationMetrics: MLClassifierMetrics { get { _validationMetrics.first ?? MLClassifierMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  public var playgroundDescription: Any = ()
  init() {}
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLSupportVectorClassifier { public struct ModelParameters: @unchecked Sendable {
  public var convergenceThreshold: Double = 0
  public var featureRescaling: Bool = false
  public var maxIterations: Int = 0
  public var penalty: Double = 0
  public var validationData: MLDataTable? = nil
  public var validation: MLSupportVectorClassifier.ModelParameters.ValidationData = .none
  public var playgroundDescription: Any = ()
  public init(validation: MLSupportVectorClassifier.ModelParameters.ValidationData, maxIterations: Int, penalty: Double, convergenceThreshold: Double, featureRescaling: Bool) { self.validation = validation; self.maxIterations = maxIterations; self.penalty = penalty; self.convergenceThreshold = convergenceThreshold; self.featureRescaling = featureRescaling }
  public init(validationData: MLDataTable? = nil, maxIterations: Int, penalty: Double, convergenceThreshold: Double, featureRescaling: Bool) { self.validationData = validationData; self.maxIterations = maxIterations; self.penalty = penalty; self.convergenceThreshold = convergenceThreshold; self.featureRescaling = featureRescaling }
  init() {}
} }
extension MLSupportVectorClassifier.ModelParameters { public enum ValidationData: Sendable {
  case split(strategy: MLSplitStrategy)
  case table(MLDataTable)
  case dataFrame(DataFrame)
  case none
} }
public enum MLRegressor: Sendable {
  case linear(MLLinearRegressor)
  case decisionTree(MLDecisionTreeRegressor)
  case boostedTree(MLBoostedTreeRegressor)
  case randomForest(MLRandomForestRegressor)
  public var targetColumn: String { "" }
  public var featureColumns: [String] { [] }
  public var trainingMetrics: MLRegressorMetrics { _missing() }
  public var validationMetrics: MLRegressorMetrics { _missing() }
  public var model: MLModel { _missing() }
  public var playgroundDescription: Any { () }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
public struct MLRecommender: @unchecked Sendable {
  private var _modelParameters: [MLRecommender.ModelParameters] = []; public var modelParameters: MLRecommender.ModelParameters { get { _modelParameters.first ?? MLRecommender.ModelParameters() } set { _modelParameters = [newValue] } }
  public var userIdentifierColumn: String = ""
  public var itemIdentifierColumn: String = ""
  public var ratingColumn: String? = nil
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  init() {}
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLRecommender { public struct ModelParameters: @unchecked Sendable {
  private var _algorithm: [MLRecommender.ModelAlgorithmType] = []; public var algorithm: MLRecommender.ModelAlgorithmType { get { _algorithm.first ?? _missing() } set { _algorithm = [newValue] } }
  public var maxCount: Int = 0
  public var maxSimilarityIterations: Int = 0
  public var threshold: Double = 0
  public var nearestItems: MLDataTable? = nil
  public var nearestItemsDataFrame: DataFrame? = nil
  public init(algorithm: MLRecommender.ModelAlgorithmType, threshold: Double, maxCount: Int, nearestItemsDataFrame: DataFrame? = nil, maxSimilarityIterations: Int) { self.algorithm = algorithm; self.threshold = threshold; self.maxCount = maxCount; self.nearestItemsDataFrame = nearestItemsDataFrame; self.maxSimilarityIterations = maxSimilarityIterations }
  public init(algorithm: MLRecommender.ModelAlgorithmType, threshold: Double, maxCount: Int, nearestItems: MLDataTable? = nil, maxSimilarityIterations: Int) { self.algorithm = algorithm; self.threshold = threshold; self.maxCount = maxCount; self.nearestItems = nearestItems; self.maxSimilarityIterations = maxSimilarityIterations }
  init() {}
} }
extension MLRecommender { public enum ModelAlgorithmType: Sendable {
  case itemSimilarity(MLRecommender.SimilarityType)
  public var playgroundDescription: Any { () }
} }
extension MLRecommender { public enum SimilarityType: Sendable {
  case jaccard
  case cosine
  case pearson
  public var playgroundDescription: Any { () }
} }
public struct MLRecommenderMetrics: @unchecked Sendable {
  public var excludingObserved: Bool = false
  private var _precisionRecall: [MLDataTable] = []; public var precisionRecall: MLDataTable { get { _precisionRecall.first ?? MLDataTable() } set { _precisionRecall = [newValue] } }
  private var _precisionRecallDataFrame: [DataFrame] = []; public var precisionRecallDataFrame: DataFrame { get { _precisionRecallDataFrame.first ?? _missing() } set { _precisionRecallDataFrame = [newValue] } }
  public var isValid: Bool = false
  public var error: (any Error)? = nil
  public init(precisionRecall: MLDataTable, excludingObserved: Bool) { self.precisionRecall = precisionRecall; self.excludingObserved = excludingObserved }
  init() {}
}
public protocol MLIdentifier {
  var identifierValue: MLDataValue { get }
}
extension MLIdentifier {
  public var identifierValue: MLDataValue { .invalid }
}
public protocol MLVisualizable {
  var cgImage: CGImage? { get }
}
extension MLVisualizable {
  public var cgImage: CGImage? { nil }
}
public protocol MLStreamingVisualizable {
  var hasFinishedStreaming: Bool { get }
  func nextIteration()
}
extension MLStreamingVisualizable {
  public var hasFinishedStreaming: Bool { false }
  public func nextIteration() {  }
}
public struct MLObjectDetectorMetrics: @unchecked Sendable {
  private var _averagePrecision: [(variedIoU: [String : Double], IoU50: [String : Double])] = []; public var averagePrecision: (variedIoU: [String : Double], IoU50: [String : Double]) { get { _averagePrecision.first ?? _missing() } set { _averagePrecision = [newValue] } }
  private var _meanAveragePrecision: [(variedIoU: Double, IoU50: Double)] = []; public var meanAveragePrecision: (variedIoU: Double, IoU50: Double) { get { _meanAveragePrecision.first ?? _missing() } set { _meanAveragePrecision = [newValue] } }
  public var isValid: Bool = false
  public var error: (any Error)? = nil
  public var playgroundDescription: Any = ()
  public init(averagePrecision: (variedIoU: [String : Double], IoU50: [String : Double]), meanAveragePrecision: (variedIoU: Double, IoU50: Double)) { self.averagePrecision = averagePrecision; self.meanAveragePrecision = meanAveragePrecision }
  init() {}
}
public func show(_ a: MLDataTable) -> any MLStreamingVisualizable { _missing("show") }
public func show<Element>(_ a: MLDataColumn<Element>) -> any MLStreamingVisualizable { _missing("show") }
public func show(_ a: MLUntypedColumn) -> any MLStreamingVisualizable { _missing("show") }
public func show<ElementX, ElementY>(_ a: MLDataColumn<ElementX>, _ b: MLDataColumn<ElementY>) -> any MLStreamingVisualizable { _missing("show") }
public func show(_ a: MLUntypedColumn, _ b: MLUntypedColumn) -> any MLStreamingVisualizable { _missing("show") }

extension Int: MLDataValueConvertible {
  public static var dataValueType: MLDataValue.ValueType { .int }
  public init?(from dataValue: MLDataValue) { guard case .int(let it) = dataValue else { return nil }; self = it }
  public var dataValue: MLDataValue { .int(self) }
}
extension Double: MLDataValueConvertible {
  public static var dataValueType: MLDataValue.ValueType { .double }
  public init?(from dataValue: MLDataValue) { switch dataValue { case .double(let it): self = it; case .int(let it): self = Double(it); default: return nil } }
  public var dataValue: MLDataValue { .double(self) }
}
extension String: MLDataValueConvertible {
  public static var dataValueType: MLDataValue.ValueType { .string }
  public init?(from dataValue: MLDataValue) { guard case .string(let it) = dataValue else { return nil }; self = it }
  public var dataValue: MLDataValue { .string(self) }
}

public protocol MLDataValueConvertible {
  init()
  init?(from dataValue: MLDataValue)
  var dataValue: MLDataValue { get }
  static var dataValueType: MLDataValue.ValueType { get }
}
public indirect enum MLDataValue: Hashable, @unchecked Sendable, CustomStringConvertible, CustomDebugStringConvertible {
  case int(Int), double(Double), string(String), sequence(SequenceType), dictionary(DictionaryType), multiArray(MultiArrayType), invalid
  public enum ValueType: Hashable, Sendable { case int, double, string, sequence, dictionary, multiArray, invalid }
  public var type: ValueType {
    switch self { case .int: .int; case .double: .double; case .string: .string; case .sequence: .sequence; case .dictionary: .dictionary; case .multiArray: .multiArray; case .invalid: .invalid }
  }
  public var intValue: Int? { if case .int(let it) = self { it } else { nil } }
  public var doubleValue: Double? { if case .double(let it) = self { it } else { nil } }
  public var stringValue: String? { if case .string(let it) = self { it } else { nil } }
  public var sequenceValue: SequenceType? { if case .sequence(let it) = self { it } else { nil } }
  public var dictionaryValue: DictionaryType? { if case .dictionary(let it) = self { it } else { nil } }
  public var multiArrayValue: MultiArrayType? { if case .multiArray(let it) = self { it } else { nil } }
  public var description: String {
    switch self {
    case .int(let it): "\(it)"; case .double(let it): "\(it)"; case .string(let it): it; case .invalid: "invalid"
    case .sequence(let it): "\(it.values)"; case .dictionary(let it): "\(it.values)"; case .multiArray(let it): "\(it.mlMultiArray)"
    }
  }
  public var debugDescription: String { description }
  public struct SequenceType: Hashable, MLDataValueConvertible, RandomAccessCollection {
    var values: [MLDataValue] = []
    public init() {}
    public init<S: Sequence>(_ values: S) where S.Element == MLDataValue { self.values = Array(values) }
    public init?(from dataValue: MLDataValue) { guard case .sequence(let it) = dataValue else { return nil }; self = it }
    public var dataValue: MLDataValue { .sequence(self) }
    public static var dataValueType: ValueType { .sequence }
    public var startIndex: Int { 0 }
    public var endIndex: Int { values.count }
    public subscript(index: Int) -> MLDataValue { values[index] }
  }
  public struct DictionaryType: Hashable, MLDataValueConvertible, Collection {
    public typealias Key = MLDataValue
    public typealias Value = MLDataValue
    public typealias Index = Dictionary<MLDataValue, MLDataValue>.Index
    var values: [MLDataValue: MLDataValue] = [:]
    public init() {}
    public init(_ values: [MLDataValue: MLDataValue]) { self.values = values }
    public init<S: Sequence>(uniqueKeysWithValues pairs: S) where S.Element == (Key, Value) { values = Dictionary(uniqueKeysWithValues: pairs) }
    public init?(from dataValue: MLDataValue) { guard case .dictionary(let it) = dataValue else { return nil }; self = it }
    public var dataValue: MLDataValue { .dictionary(self) }
    public static var dataValueType: ValueType { .dictionary }
    public var startIndex: Index { values.startIndex }
    public var endIndex: Index { values.endIndex }
    public func index(after i: Index) -> Index { values.index(after: i) }
    public subscript(index: Index) -> (key: Key, value: Value) { values[index] }
    public subscript(key: Key) -> Value? { values[key] }
  }
  public struct MultiArrayType: Hashable, MLDataValueConvertible {
    public var mlMultiArray: MLMultiArray
    public init() { mlMultiArray = try! MLMultiArray(shape: [0], dataType: .double) }
    public init(_ array: MLMultiArray) { mlMultiArray = array }
    public init(shape: [Int]) { mlMultiArray = try! MLMultiArray(shape: shape.map { NSNumber(value: $0) }, dataType: .double) }
    public init?(from dataValue: MLDataValue) { guard case .multiArray(let it) = dataValue else { return nil }; self = it }
    public var dataValue: MLDataValue { .multiArray(self) }
    public static var dataValueType: ValueType { .multiArray }
  }
}
