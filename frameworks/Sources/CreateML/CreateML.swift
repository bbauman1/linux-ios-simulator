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

public struct MLImageClassifier: @unchecked Sendable {
  private var _trainingMetrics: [MLClassifierMetrics] = []; public var trainingMetrics: MLClassifierMetrics { get { _trainingMetrics.first ?? MLClassifierMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLClassifierMetrics] = []; public var validationMetrics: MLClassifierMetrics { get { _validationMetrics.first ?? MLClassifierMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  private var _modelParameters: [MLImageClassifier.ModelParameters] = []; public var modelParameters: MLImageClassifier.ModelParameters { get { _modelParameters.first ?? MLImageClassifier.ModelParameters() } set { _modelParameters = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(checkpoint: MLCheckpoint) throws {  }
  init() {}
  public static func makeTrainingSession(trainingData: MLImageClassifier.DataSource, parameters: MLImageClassifier.ModelParameters, sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLImageClassifier> { throw _unavailable() }
  public static func train(trainingData: MLImageClassifier.DataSource, parameters: MLImageClassifier.ModelParameters, sessionParameters: MLTrainingSessionParameters) throws -> MLJob<MLImageClassifier> { throw _unavailable() }
  public static func resume(_ a: MLTrainingSession<MLImageClassifier>) throws -> MLJob<MLImageClassifier> { throw _unavailable() }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLImageClassifier> { throw _unavailable() }
  public func predictions(from: [URL]) throws -> [String] { throw _unavailable() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLImageClassifier { public enum DataSource: Sendable {
  case labeledDirectories(at: URL)
  case labeledFiles(at: URL)
  case filesByLabel([String : [URL]])
  public func labeledImages() throws -> [String : [URL]] { throw _unavailable() }
  public func stratifiedSplit(proportions: [Double], seed: Int) throws -> [[String : [URL]]] { throw _unavailable() }
  public func stratifiedSplit<RNG>(proportions: [Double], generator: inout RNG) throws -> [[String : [URL]]] { throw _unavailable() }
} }
extension MLImageClassifier { public struct ModelParameters: @unchecked Sendable {
  private var _algorithm: [MLImageClassifier.ModelParameters.ModelAlgorithmType] = []; public var algorithm: MLImageClassifier.ModelParameters.ModelAlgorithmType { get { _algorithm.first ?? _missing() } set { _algorithm = [newValue] } }
  private var _featureExtractor: [MLImageClassifier.FeatureExtractorType] = []; public var featureExtractor: MLImageClassifier.FeatureExtractorType { get { _featureExtractor.first ?? _missing() } set { _featureExtractor = [newValue] } }
  public var validation: MLImageClassifier.ModelParameters.ValidationData = .none
  public var maxIterations: Int = 0
  public var augmentationOptions: MLImageClassifier.ImageAugmentationOptions = []
  public var validationData: [String : [URL]]? = nil
  public var playgroundDescription: Any = ()
  public init(validation: MLImageClassifier.ModelParameters.ValidationData, maxIterations: Int, augmentation: MLImageClassifier.ImageAugmentationOptions = [], algorithm: MLImageClassifier.ModelParameters.ModelAlgorithmType) { self.validation = validation; self.maxIterations = maxIterations; self.algorithm = algorithm }
  public init(featureExtractor: MLImageClassifier.FeatureExtractorType, validation: MLImageClassifier.ModelParameters.ValidationData, maxIterations: Int, augmentationOptions: MLImageClassifier.ImageAugmentationOptions = []) { self.featureExtractor = featureExtractor; self.validation = validation; self.maxIterations = maxIterations; self.augmentationOptions = augmentationOptions }
  init() {}
} }
extension MLImageClassifier.ModelParameters { public enum ClassifierType: Sendable {
  case logisticRegressor
  case multilayerPerceptron(layerSizes: [Int])
} }
extension MLImageClassifier.ModelParameters { public enum ModelAlgorithmType: Sendable {
  case transferLearning(featureExtractor: MLImageClassifier.FeatureExtractorType, classifier: MLImageClassifier.ModelParameters.ClassifierType)
} }
extension MLImageClassifier { public enum FeatureExtractorType: Sendable {
  case scenePrint(revision: Int?)
  case custom(MLImageClassifier.CustomFeatureExtractor)
  public var playgroundDescription: Any { () }
} }
extension MLImageClassifier { public struct CustomFeatureExtractor: @unchecked Sendable {
  public var modelPath: URL = URL(fileURLWithPath: "/")
  public var outputName: String? = nil
  public init(modelPath: URL, outputName: String? = nil) { self.modelPath = modelPath; self.outputName = outputName }
  init() {}
} }
extension MLImageClassifier.ModelParameters { public enum ValidationData: Sendable {
  case split(strategy: MLSplitStrategy)
  case dataSource(MLImageClassifier.DataSource)
  case dictionary([String : [URL]])
  case none
} }
extension MLImageClassifier { public struct ImageAugmentationOptions: OptionSet, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let crop = ImageAugmentationOptions(rawValue: 1 << 0)
  public static let rotation = ImageAugmentationOptions(rawValue: 1 << 1)
  public static let blur = ImageAugmentationOptions(rawValue: 1 << 2)
  public static let exposure = ImageAugmentationOptions(rawValue: 1 << 3)
  public static let noise = ImageAugmentationOptions(rawValue: 1 << 4)
  public static let flip = ImageAugmentationOptions(rawValue: 1 << 5)
} }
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
public struct MLTextClassifier: @unchecked Sendable {
  private var _modelParameters: [MLTextClassifier.ModelParameters] = []; public var modelParameters: MLTextClassifier.ModelParameters { get { _modelParameters.first ?? MLTextClassifier.ModelParameters() } set { _modelParameters = [newValue] } }
  private var _trainingMetrics: [MLClassifierMetrics] = []; public var trainingMetrics: MLClassifierMetrics { get { _trainingMetrics.first ?? MLClassifierMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLClassifierMetrics] = []; public var validationMetrics: MLClassifierMetrics { get { _validationMetrics.first ?? MLClassifierMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  public var playgroundDescription: Any = ()
  init() {}
  public func prediction(from: String) throws -> String { throw _unavailable() }
  public func predictionWithConfidence(from: String) throws -> [String : Double] { throw _unavailable() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLTextClassifier { public enum DataSource: Sendable {
  case labeledDirectories(at: URL)
  public func labeledTexts() throws -> [String : [String]] { throw _unavailable() }
  public func stratifiedSplit(proportions: [Double], seed: Int, labelColumn: String, textColumn: String) throws -> MLDataTable { throw _unavailable() }
} }
extension MLTextClassifier { public struct ModelParameters: @unchecked Sendable {
  private var _algorithm: [MLTextClassifier.ModelAlgorithmType] = []; public var algorithm: MLTextClassifier.ModelAlgorithmType { get { _algorithm.first ?? _missing() } set { _algorithm = [newValue] } }
  public var language: NLLanguage? = nil
  public var validation: MLTextClassifier.ModelParameters.ValidationData = .none
  public var maxIterations: Int? = nil
  public var playgroundDescription: Any = ()
  public var validationData: MLDataTable? = nil
  public var textColumnValidationData: String? = nil
  public var labelColumnValidationData: String? = nil
  public init(validation: MLTextClassifier.ModelParameters.ValidationData, algorithm: MLTextClassifier.ModelAlgorithmType, language: NLLanguage? = nil) { self.validation = validation; self.algorithm = algorithm; self.language = language }
  public init(validationData: MLDataTable? = nil, algorithm: MLTextClassifier.ModelAlgorithmType, language: NLLanguage? = nil, textColumnValidationData: String? = nil, labelColumnValidationData: String? = nil) { self.validationData = validationData; self.algorithm = algorithm; self.language = language; self.textColumnValidationData = textColumnValidationData; self.labelColumnValidationData = labelColumnValidationData }
  init() {}
} }
extension MLTextClassifier { public enum ModelAlgorithmType: Sendable {
  case crf(revision: Int?)
  case maxEnt(revision: Int?)
  case transferLearning(MLTextClassifier.FeatureExtractorType, revision: Int?)
  public var playgroundDescription: Any { () }
} }
extension MLTextClassifier { public enum FeatureExtractorType: Sendable {
  case customEmbedding(URL)
  case staticEmbedding
  case bertEmbedding
  case elmoEmbedding
  case dynamicEmbedding
  public var playgroundDescription: Any { () }
} }
extension MLTextClassifier.ModelParameters { public enum ValidationData: Sendable {
  case split(strategy: MLSplitStrategy)
  case table(MLDataTable, textColumn: String, labelColumn: String)
  case dataFrame(DataFrame, textColumn: String, labelColumn: String)
  case dataSource(MLTextClassifier.DataSource)
  case dictionary([String : [String]])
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
public struct MLSoundClassifier: @unchecked Sendable {
  private var _trainingMetrics: [MLClassifierMetrics] = []; public var trainingMetrics: MLClassifierMetrics { get { _trainingMetrics.first ?? MLClassifierMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLClassifierMetrics] = []; public var validationMetrics: MLClassifierMetrics { get { _validationMetrics.first ?? MLClassifierMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  private var _modelParameters: [MLSoundClassifier.ModelParameters] = []; public var modelParameters: MLSoundClassifier.ModelParameters { get { _modelParameters.first ?? MLSoundClassifier.ModelParameters() } set { _modelParameters = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(checkpoint: MLCheckpoint) throws {  }
  init() {}
  public static func makeTrainingSession(trainingData: MLSoundClassifier.DataSource, parameters: MLSoundClassifier.ModelParameters, sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLSoundClassifier> { throw _unavailable() }
  public static func resume(_ a: MLTrainingSession<MLSoundClassifier>) throws -> MLJob<MLSoundClassifier> { throw _unavailable() }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLSoundClassifier> { throw _unavailable() }
  public static func extractFeatures(trainingData: MLSoundClassifier.DataSource, parameters: MLSoundClassifier.FeatureExtractionParameters, sessionParameters: MLTrainingSessionParameters) throws -> MLJob<MLSoundClassifier.DataSource> { throw _unavailable() }
  public func predictions(from: [URL]) throws -> [String] { throw _unavailable() }
  public func predictions(from: [URL], overlapFactor: Double, predictionTimeWindowSize: TimeInterval) throws -> [String] { throw _unavailable() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLSoundClassifier { public struct FeatureExtractionParameters: @unchecked Sendable {
  public var overlapFactor: Double = 0
  private var _featureExtractor: [MLSoundClassifier.ModelParameters.FeatureExtractorType] = []; public var featureExtractor: MLSoundClassifier.ModelParameters.FeatureExtractorType { get { _featureExtractor.first ?? _missing() } set { _featureExtractor = [newValue] } }
  public var featureExtractionTimeWindowSize: TimeInterval = 0
  public init(overlapFactor: Double, featureExtractor: MLSoundClassifier.ModelParameters.FeatureExtractorType, featureExtractionTimeWindowSize: TimeInterval? = nil) { self.overlapFactor = overlapFactor; self.featureExtractor = featureExtractor }
  public init(overlapFactor: Double, featureExtractor: MLSoundClassifier.ModelParameters.FeatureExtractorType) { self.overlapFactor = overlapFactor; self.featureExtractor = featureExtractor }
  init() {}
} }
extension MLSoundClassifier { public enum DataSource: Sendable {
  case labeledDirectories(at: URL)
  case labeledFiles(at: URL)
  case filesByLabel([String : [URL]])
  case features(table: MLDataTable, featureColumn: String, labelColumn: String, parameters: MLSoundClassifier.FeatureExtractionParameters)
  case featuresDataFrame(DataFrame, featureColumn: String, labelColumn: String, parameters: MLSoundClassifier.FeatureExtractionParameters)
  public func labeledSounds() throws -> [String : [URL]] { throw _unavailable() }
  public func stratifiedSplit(proportions: [Double], seed: Int) throws -> [[String : [URL]]] { throw _unavailable() }
  public func stratifiedSplit<RNG>(proportions: [Double], generator: inout RNG) throws -> [[String : [URL]]] { throw _unavailable() }
} }
extension MLSoundClassifier { public struct ModelParameters: @unchecked Sendable {
  public var validation: MLSoundClassifier.ModelParameters.ValidationData = .none
  public var maxIterations: Int = 0
  public var overlapFactor: Double = 0
  private var _algorithm: [MLSoundClassifier.ModelParameters.ModelAlgorithmType] = []; public var algorithm: MLSoundClassifier.ModelParameters.ModelAlgorithmType { get { _algorithm.first ?? _missing() } set { _algorithm = [newValue] } }
  public var featureExtractionTimeWindowSize: TimeInterval = 0
  public var playgroundDescription: Any = ()
  public init(validation: MLSoundClassifier.ModelParameters.ValidationData, maxIterations: Int, overlapFactor: Double) { self.validation = validation; self.maxIterations = maxIterations; self.overlapFactor = overlapFactor }
  public init(validation: MLSoundClassifier.ModelParameters.ValidationData, maxIterations: Int, overlapFactor: Double, algorithm: MLSoundClassifier.ModelParameters.ModelAlgorithmType) { self.validation = validation; self.maxIterations = maxIterations; self.overlapFactor = overlapFactor; self.algorithm = algorithm }
  public init(validation: MLSoundClassifier.ModelParameters.ValidationData, maxIterations: Int, overlapFactor: Double, algorithm: MLSoundClassifier.ModelParameters.ModelAlgorithmType, featureExtractionTimeWindowSize: TimeInterval) { self.validation = validation; self.maxIterations = maxIterations; self.overlapFactor = overlapFactor; self.algorithm = algorithm; self.featureExtractionTimeWindowSize = featureExtractionTimeWindowSize }
  init() {}
} }
extension MLSoundClassifier.ModelParameters { public enum ValidationData: Sendable {
  case split(strategy: MLSplitStrategy)
  case dataSource(MLSoundClassifier.DataSource)
  case dictionary([String : [URL]])
  case none
} }
extension MLSoundClassifier.ModelParameters { public enum ModelAlgorithmType: Sendable {
  case transferLearning(featureExtractor: MLSoundClassifier.ModelParameters.FeatureExtractorType, classifier: MLSoundClassifier.ModelParameters.ClassifierType)
} }
extension MLSoundClassifier.ModelParameters { public enum FeatureExtractorType: Sendable {
  case audioFeaturePrint(type: MLSoundClassifier.ModelParameters.FeaturePrintType, revision: Int)
  case vggish(revision: Int)
} }
extension MLSoundClassifier.ModelParameters { public enum FeaturePrintType: Sendable {
  case sound
} }
extension MLSoundClassifier.ModelParameters { public enum ClassifierType: Sendable {
  case logisticRegressor
  case multilayerPerceptron(layerSizes: [Int])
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
public struct MLDecisionTreeClassifier: @unchecked Sendable {
  public var targetColumn: String = ""
  public var featureColumns: [String] = []
  private var _trainingMetrics: [MLClassifierMetrics] = []; public var trainingMetrics: MLClassifierMetrics { get { _trainingMetrics.first ?? MLClassifierMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLClassifierMetrics] = []; public var validationMetrics: MLClassifierMetrics { get { _validationMetrics.first ?? MLClassifierMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  private var _modelParameters: [MLDecisionTreeClassifier.ModelParameters] = []; public var modelParameters: MLDecisionTreeClassifier.ModelParameters { get { _modelParameters.first ?? MLDecisionTreeClassifier.ModelParameters() } set { _modelParameters = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(checkpoint: MLCheckpoint) throws {  }
  init() {}
  public static func resume(_ a: MLTrainingSession<MLDecisionTreeClassifier>) throws -> MLJob<MLDecisionTreeClassifier> { throw _unavailable() }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLDecisionTreeClassifier> { throw _unavailable() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLDecisionTreeClassifier { public struct ModelParameters: @unchecked Sendable {
  public var validationData: MLDataTable? = nil
  public var maxDepth: Int = 0
  public var minLossReduction: Double = 0
  public var minChildWeight: Double = 0
  public var randomSeed: Int = 0
  public var validation: MLDecisionTreeClassifier.ModelParameters.ValidationData = .none
  public var playgroundDescription: Any = ()
  public init(validation: MLDecisionTreeClassifier.ModelParameters.ValidationData, maxDepth: Int, minLossReduction: Double, minChildWeight: Double, randomSeed: Int) { self.validation = validation; self.maxDepth = maxDepth; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed }
  public init(validationData: MLDataTable? = nil, maxDepth: Int, minLossReduction: Double, minChildWeight: Double, randomSeed: Int) { self.validationData = validationData; self.maxDepth = maxDepth; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed }
  init() {}
} }
extension MLDecisionTreeClassifier.ModelParameters { public enum ValidationData: Sendable {
  case split(strategy: MLSplitStrategy)
  case table(MLDataTable)
  case dataFrame(DataFrame)
  case none
} }
public struct MLRandomForestClassifier: @unchecked Sendable {
  public var targetColumn: String = ""
  public var featureColumns: [String] = []
  private var _trainingMetrics: [MLClassifierMetrics] = []; public var trainingMetrics: MLClassifierMetrics { get { _trainingMetrics.first ?? MLClassifierMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLClassifierMetrics] = []; public var validationMetrics: MLClassifierMetrics { get { _validationMetrics.first ?? MLClassifierMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  private var _modelParameters: [MLRandomForestClassifier.ModelParameters] = []; public var modelParameters: MLRandomForestClassifier.ModelParameters { get { _modelParameters.first ?? MLRandomForestClassifier.ModelParameters() } set { _modelParameters = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(checkpoint: MLCheckpoint) throws {  }
  init() {}
  public static func resume(_ a: MLTrainingSession<MLRandomForestClassifier>) throws -> MLJob<MLRandomForestClassifier> { throw _unavailable() }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLRandomForestClassifier> { throw _unavailable() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLRandomForestClassifier { public struct ModelParameters: @unchecked Sendable {
  public var columnSubsample: Double = 0
  public var maxDepth: Int = 0
  public var maxIterations: Int = 0
  public var minChildWeight: Double = 0
  public var minLossReduction: Double = 0
  public var randomSeed: Int = 0
  public var rowSubsample: Double = 0
  public var validationData: MLDataTable? = nil
  public var validation: MLRandomForestClassifier.ModelParameters.ValidationData = .none
  public var playgroundDescription: Any = ()
  public init(validation: MLRandomForestClassifier.ModelParameters.ValidationData, maxDepth: Int, maxIterations: Int, minLossReduction: Double, minChildWeight: Double, randomSeed: Int, rowSubsample: Double, columnSubsample: Double) { self.validation = validation; self.maxDepth = maxDepth; self.maxIterations = maxIterations; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed; self.rowSubsample = rowSubsample; self.columnSubsample = columnSubsample }
  public init(validationData: MLDataTable? = nil, maxDepth: Int, maxIterations: Int, minLossReduction: Double, minChildWeight: Double, randomSeed: Int, rowSubsample: Double, columnSubsample: Double) { self.validationData = validationData; self.maxDepth = maxDepth; self.maxIterations = maxIterations; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed; self.rowSubsample = rowSubsample; self.columnSubsample = columnSubsample }
  init() {}
} }
extension MLRandomForestClassifier.ModelParameters { public enum ValidationData: Sendable {
  case split(strategy: MLSplitStrategy)
  case table(MLDataTable)
  case dataFrame(DataFrame)
  case none
} }
public struct MLBoostedTreeClassifier: @unchecked Sendable {
  public var targetColumn: String = ""
  public var featureColumns: [String] = []
  private var _trainingMetrics: [MLClassifierMetrics] = []; public var trainingMetrics: MLClassifierMetrics { get { _trainingMetrics.first ?? MLClassifierMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLClassifierMetrics] = []; public var validationMetrics: MLClassifierMetrics { get { _validationMetrics.first ?? MLClassifierMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  private var _modelParameters: [MLBoostedTreeClassifier.ModelParameters] = []; public var modelParameters: MLBoostedTreeClassifier.ModelParameters { get { _modelParameters.first ?? MLBoostedTreeClassifier.ModelParameters() } set { _modelParameters = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(checkpoint: MLCheckpoint) throws {  }
  init() {}
  public static func resume(_ a: MLTrainingSession<MLBoostedTreeClassifier>) throws -> MLJob<MLBoostedTreeClassifier> { throw _unavailable() }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLBoostedTreeClassifier> { throw _unavailable() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLBoostedTreeClassifier { public struct ModelParameters: @unchecked Sendable {
  public var validationData: MLDataTable? = nil
  public var maxDepth: Int = 0
  public var maxIterations: Int = 0
  public var minLossReduction: Double = 0
  public var minChildWeight: Double = 0
  public var randomSeed: Int = 0
  public var stepSize: Double = 0
  public var earlyStoppingRounds: Int? = nil
  public var rowSubsample: Double = 0
  public var columnSubsample: Double = 0
  public var validation: MLBoostedTreeClassifier.ModelParameters.ValidationData = .none
  public var playgroundDescription: Any = ()
  public init(validation: MLBoostedTreeClassifier.ModelParameters.ValidationData, maxDepth: Int, maxIterations: Int, minLossReduction: Double, minChildWeight: Double, randomSeed: Int, stepSize: Double, earlyStoppingRounds: Int? = nil, rowSubsample: Double, columnSubsample: Double) { self.validation = validation; self.maxDepth = maxDepth; self.maxIterations = maxIterations; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed; self.stepSize = stepSize; self.earlyStoppingRounds = earlyStoppingRounds; self.rowSubsample = rowSubsample; self.columnSubsample = columnSubsample }
  public init(validationData: MLDataTable? = nil, maxDepth: Int, maxIterations: Int, minLossReduction: Double, minChildWeight: Double, randomSeed: Int, stepSize: Double, earlyStoppingRounds: Int? = nil, rowSubsample: Double, columnSubsample: Double) { self.validationData = validationData; self.maxDepth = maxDepth; self.maxIterations = maxIterations; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed; self.stepSize = stepSize; self.earlyStoppingRounds = earlyStoppingRounds; self.rowSubsample = rowSubsample; self.columnSubsample = columnSubsample }
  init() {}
} }
extension MLBoostedTreeClassifier.ModelParameters { public enum ValidationData: Sendable {
  case split(strategy: MLSplitStrategy)
  case table(MLDataTable)
  case dataFrame(DataFrame)
  case none
} }
public struct MLLogisticRegressionClassifier: @unchecked Sendable {
  public var targetColumn: String = ""
  public var featureColumns: [String] = []
  private var _trainingMetrics: [MLClassifierMetrics] = []; public var trainingMetrics: MLClassifierMetrics { get { _trainingMetrics.first ?? MLClassifierMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLClassifierMetrics] = []; public var validationMetrics: MLClassifierMetrics { get { _validationMetrics.first ?? MLClassifierMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  private var _modelParameters: [MLLogisticRegressionClassifier.ModelParameters] = []; public var modelParameters: MLLogisticRegressionClassifier.ModelParameters { get { _modelParameters.first ?? MLLogisticRegressionClassifier.ModelParameters() } set { _modelParameters = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(checkpoint: MLCheckpoint) throws {  }
  init() {}
  public static func resume(_ a: MLTrainingSession<MLLogisticRegressionClassifier>) throws -> MLJob<MLLogisticRegressionClassifier> { throw _unavailable() }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLLogisticRegressionClassifier> { throw _unavailable() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLLogisticRegressionClassifier { public struct ModelParameters: @unchecked Sendable {
  public var convergenceThreshold: Double = 0
  public var featureRescaling: Bool = false
  public var l1Penalty: Double = 0
  public var l2Penalty: Double = 0
  public var maxIterations: Int = 0
  public var stepSize: Double = 0
  public var validationData: MLDataTable? = nil
  public var validation: MLLogisticRegressionClassifier.ModelParameters.ValidationData = .none
  public var playgroundDescription: Any = ()
  public init(validation: MLLogisticRegressionClassifier.ModelParameters.ValidationData, maxIterations: Int, l1Penalty: Double, l2Penalty: Double, stepSize: Double, convergenceThreshold: Double, featureRescaling: Bool) { self.validation = validation; self.maxIterations = maxIterations; self.l1Penalty = l1Penalty; self.l2Penalty = l2Penalty; self.stepSize = stepSize; self.convergenceThreshold = convergenceThreshold; self.featureRescaling = featureRescaling }
  public init(validationData: MLDataTable? = nil, maxIterations: Int, l1Penalty: Double, l2Penalty: Double, stepSize: Double, convergenceThreshold: Double, featureRescaling: Bool) { self.validationData = validationData; self.maxIterations = maxIterations; self.l1Penalty = l1Penalty; self.l2Penalty = l2Penalty; self.stepSize = stepSize; self.convergenceThreshold = convergenceThreshold; self.featureRescaling = featureRescaling }
  init() {}
} }
extension MLLogisticRegressionClassifier.ModelParameters { public enum ValidationData: Sendable {
  case split(strategy: MLSplitStrategy)
  case table(MLDataTable)
  case dataFrame(DataFrame)
  case none
} }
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
public struct MLLinearRegressor: @unchecked Sendable {
  public var targetColumn: String = ""
  public var featureColumns: [String] = []
  private var _trainingMetrics: [MLRegressorMetrics] = []; public var trainingMetrics: MLRegressorMetrics { get { _trainingMetrics.first ?? MLRegressorMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLRegressorMetrics] = []; public var validationMetrics: MLRegressorMetrics { get { _validationMetrics.first ?? MLRegressorMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  private var _modelParameters: [MLLinearRegressor.ModelParameters] = []; public var modelParameters: MLLinearRegressor.ModelParameters { get { _modelParameters.first ?? MLLinearRegressor.ModelParameters() } set { _modelParameters = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(checkpoint: MLCheckpoint) throws {  }
  init() {}
  public static func resume(_ a: MLTrainingSession<MLLinearRegressor>) throws -> MLJob<MLLinearRegressor> { throw _unavailable() }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLLinearRegressor> { throw _unavailable() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLLinearRegressor { public struct ModelParameters: @unchecked Sendable {
  public var validationData: MLDataTable? = nil
  public var maxIterations: Int = 0
  public var l1Penalty: Double = 0
  public var l2Penalty: Double = 0
  public var stepSize: Double = 0
  public var convergenceThreshold: Double = 0
  public var featureRescaling: Bool = false
  public var validation: MLLinearRegressor.ModelParameters.ValidationData = .none
  public var playgroundDescription: Any = ()
  public init(validation: MLLinearRegressor.ModelParameters.ValidationData, maxIterations: Int, l1Penalty: Double, l2Penalty: Double, stepSize: Double, convergenceThreshold: Double, featureRescaling: Bool) { self.validation = validation; self.maxIterations = maxIterations; self.l1Penalty = l1Penalty; self.l2Penalty = l2Penalty; self.stepSize = stepSize; self.convergenceThreshold = convergenceThreshold; self.featureRescaling = featureRescaling }
  public init(validationData: MLDataTable? = nil, maxIterations: Int, l1Penalty: Double, l2Penalty: Double, stepSize: Double, convergenceThreshold: Double, featureRescaling: Bool) { self.validationData = validationData; self.maxIterations = maxIterations; self.l1Penalty = l1Penalty; self.l2Penalty = l2Penalty; self.stepSize = stepSize; self.convergenceThreshold = convergenceThreshold; self.featureRescaling = featureRescaling }
  init() {}
} }
extension MLLinearRegressor.ModelParameters { public enum ValidationData: Sendable {
  case split(strategy: MLSplitStrategy)
  case table(MLDataTable)
  case dataFrame(DataFrame)
  case none
} }
public struct MLDecisionTreeRegressor: @unchecked Sendable {
  public var targetColumn: String = ""
  public var featureColumns: [String] = []
  private var _trainingMetrics: [MLRegressorMetrics] = []; public var trainingMetrics: MLRegressorMetrics { get { _trainingMetrics.first ?? MLRegressorMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLRegressorMetrics] = []; public var validationMetrics: MLRegressorMetrics { get { _validationMetrics.first ?? MLRegressorMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  private var _modelParameters: [MLDecisionTreeRegressor.ModelParameters] = []; public var modelParameters: MLDecisionTreeRegressor.ModelParameters { get { _modelParameters.first ?? MLDecisionTreeRegressor.ModelParameters() } set { _modelParameters = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(checkpoint: MLCheckpoint) throws {  }
  init() {}
  public static func resume(_ a: MLTrainingSession<MLDecisionTreeRegressor>) throws -> MLJob<MLDecisionTreeRegressor> { throw _unavailable() }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLDecisionTreeRegressor> { throw _unavailable() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLDecisionTreeRegressor { public struct ModelParameters: @unchecked Sendable {
  public var maxDepth: Int = 0
  public var minChildWeight: Double = 0
  public var minLossReduction: Double = 0
  public var randomSeed: Int = 0
  public var validationData: MLDataTable? = nil
  public var validation: MLDecisionTreeRegressor.ModelParameters.ValidationData = .none
  public var playgroundDescription: Any = ()
  public init(validation: MLDecisionTreeRegressor.ModelParameters.ValidationData, maxDepth: Int, minLossReduction: Double, minChildWeight: Double, randomSeed: Int) { self.validation = validation; self.maxDepth = maxDepth; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed }
  public init(validationData: MLDataTable? = nil, maxDepth: Int, minLossReduction: Double, minChildWeight: Double, randomSeed: Int) { self.validationData = validationData; self.maxDepth = maxDepth; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed }
  init() {}
} }
extension MLDecisionTreeRegressor.ModelParameters { public enum ValidationData: Sendable {
  case split(strategy: MLSplitStrategy)
  case table(MLDataTable)
  case dataFrame(DataFrame)
  case none
} }
public struct MLRandomForestRegressor: @unchecked Sendable {
  public var targetColumn: String = ""
  public var featureColumns: [String] = []
  private var _trainingMetrics: [MLRegressorMetrics] = []; public var trainingMetrics: MLRegressorMetrics { get { _trainingMetrics.first ?? MLRegressorMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLRegressorMetrics] = []; public var validationMetrics: MLRegressorMetrics { get { _validationMetrics.first ?? MLRegressorMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  private var _modelParameters: [MLRandomForestRegressor.ModelParameters] = []; public var modelParameters: MLRandomForestRegressor.ModelParameters { get { _modelParameters.first ?? MLRandomForestRegressor.ModelParameters() } set { _modelParameters = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(checkpoint: MLCheckpoint) throws {  }
  init() {}
  public static func resume(_ a: MLTrainingSession<MLRandomForestRegressor>) throws -> MLJob<MLRandomForestRegressor> { throw _unavailable() }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLRandomForestRegressor> { throw _unavailable() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLRandomForestRegressor { public struct ModelParameters: @unchecked Sendable {
  public var columnSubsample: Double = 0
  public var maxDepth: Int = 0
  public var maxIterations: Int = 0
  public var minChildWeight: Double = 0
  public var minLossReduction: Double = 0
  public var randomSeed: Int = 0
  public var rowSubsample: Double = 0
  public var validationData: MLDataTable? = nil
  public var validation: MLRandomForestRegressor.ModelParameters.ValidationData = .none
  public var playgroundDescription: Any = ()
  public init(validation: MLRandomForestRegressor.ModelParameters.ValidationData, maxDepth: Int, maxIterations: Int, minLossReduction: Double, minChildWeight: Double, randomSeed: Int, rowSubsample: Double, columnSubsample: Double) { self.validation = validation; self.maxDepth = maxDepth; self.maxIterations = maxIterations; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed; self.rowSubsample = rowSubsample; self.columnSubsample = columnSubsample }
  public init(validationData: MLDataTable? = nil, maxDepth: Int, maxIterations: Int, minLossReduction: Double, minChildWeight: Double, randomSeed: Int, rowSubsample: Double, columnSubsample: Double) { self.validationData = validationData; self.maxDepth = maxDepth; self.maxIterations = maxIterations; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed; self.rowSubsample = rowSubsample; self.columnSubsample = columnSubsample }
  init() {}
} }
extension MLRandomForestRegressor.ModelParameters { public enum ValidationData: Sendable {
  case split(strategy: MLSplitStrategy)
  case table(MLDataTable)
  case dataFrame(DataFrame)
  case none
} }
public struct MLBoostedTreeRegressor: @unchecked Sendable {
  public var targetColumn: String = ""
  public var featureColumns: [String] = []
  private var _trainingMetrics: [MLRegressorMetrics] = []; public var trainingMetrics: MLRegressorMetrics { get { _trainingMetrics.first ?? MLRegressorMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLRegressorMetrics] = []; public var validationMetrics: MLRegressorMetrics { get { _validationMetrics.first ?? MLRegressorMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  private var _modelParameters: [MLBoostedTreeRegressor.ModelParameters] = []; public var modelParameters: MLBoostedTreeRegressor.ModelParameters { get { _modelParameters.first ?? MLBoostedTreeRegressor.ModelParameters() } set { _modelParameters = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(checkpoint: MLCheckpoint) throws {  }
  init() {}
  public static func resume(_ a: MLTrainingSession<MLBoostedTreeRegressor>) throws -> MLJob<MLBoostedTreeRegressor> { throw _unavailable() }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<MLBoostedTreeRegressor> { throw _unavailable() }
  public func write(to: URL, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
  public func write(toFile: String, metadata: MLModelMetadata? = nil) throws { throw _unavailable() }
}
extension MLBoostedTreeRegressor { public struct ModelParameters: @unchecked Sendable {
  public var columnSubsample: Double = 0
  public var earlyStoppingRounds: Int? = nil
  public var maxDepth: Int = 0
  public var maxIterations: Int = 0
  public var minChildWeight: Double = 0
  public var minLossReduction: Double = 0
  public var randomSeed: Int = 0
  public var rowSubsample: Double = 0
  public var stepSize: Double = 0
  public var validationData: MLDataTable? = nil
  public var validation: MLBoostedTreeRegressor.ModelParameters.ValidationData = .none
  public var playgroundDescription: Any = ()
  public init(validation: MLBoostedTreeRegressor.ModelParameters.ValidationData, maxDepth: Int, maxIterations: Int, minLossReduction: Double, minChildWeight: Double, randomSeed: Int, stepSize: Double, earlyStoppingRounds: Int? = nil, rowSubsample: Double, columnSubsample: Double) { self.validation = validation; self.maxDepth = maxDepth; self.maxIterations = maxIterations; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed; self.stepSize = stepSize; self.earlyStoppingRounds = earlyStoppingRounds; self.rowSubsample = rowSubsample; self.columnSubsample = columnSubsample }
  public init(validationData: MLDataTable? = nil, maxDepth: Int, maxIterations: Int, minLossReduction: Double, minChildWeight: Double, randomSeed: Int, stepSize: Double, earlyStoppingRounds: Int? = nil, rowSubsample: Double, columnSubsample: Double) { self.validationData = validationData; self.maxDepth = maxDepth; self.maxIterations = maxIterations; self.minLossReduction = minLossReduction; self.minChildWeight = minChildWeight; self.randomSeed = randomSeed; self.stepSize = stepSize; self.earlyStoppingRounds = earlyStoppingRounds; self.rowSubsample = rowSubsample; self.columnSubsample = columnSubsample }
  init() {}
} }
extension MLBoostedTreeRegressor.ModelParameters { public enum ValidationData: Sendable {
  case split(strategy: MLSplitStrategy)
  case table(MLDataTable)
  case dataFrame(DataFrame)
  case none
} }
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
public struct MLDataTable: @unchecked Sendable {
  private var _size: [(rows: Int, columns: Int)] = []; public var size: (rows: Int, columns: Int) { get { _size.first ?? _missing() } set { _size = [newValue] } }
  private var _rows: [MLDataTable.Rows] = []; public var rows: MLDataTable.Rows { get { _rows.first ?? MLDataTable.Rows() } set { _rows = [newValue] } }
  private var _columnNames: [MLDataTable.ColumnNames] = []; public var columnNames: MLDataTable.ColumnNames { get { _columnNames.first ?? MLDataTable.ColumnNames() } set { _columnNames = [newValue] } }
  public var columnTypes: [String : MLDataValue.ValueType] = [:]
  public var playgroundDescription: Any = ()
  public var isValid: Bool = false
  public var error: (any Error)? = nil
  public init(contentsOf: URL, options: MLDataTable.ParsingOptions) throws {  }
  public init(dictionary: [String : any MLDataValueConvertible]) throws {  }
  public init(namedColumns: [String : MLUntypedColumn]) throws {  }
  public init() {  }
  public func renameColumn(named: String, to: String) {  }
  public func removeColumn(named: String) {  }
  public func append(contentsOf: MLDataTable) {  }
  public func group<S>(columnsNamed: String..., aggregators: S) -> MLDataTable { MLDataTable() }
  public func sort(columnNamed: String, byIncreasingOrder: Bool) -> MLDataTable { MLDataTable() }
  public func randomSplit(by: Double, seed: Int) -> (MLDataTable, MLDataTable) { _missing("randomSplit") }
  public func join(with: MLDataTable, on: String..., type: MLDataTable.JoinType) -> MLDataTable { MLDataTable() }
  public func fillMissing(columnNamed: String, with: MLDataValue) -> MLDataTable { MLDataTable() }
  public func dropMissing() -> MLDataTable { MLDataTable() }
  public func dropDuplicates() -> MLDataTable { MLDataTable() }
  public func exclude<T>(_ a: T..., of: String) -> MLDataTable { MLDataTable() }
  public func randomSample(by: Double, seed: Int) -> MLDataTable { MLDataTable() }
  public func prefix(_ a: Int) -> MLDataTable { MLDataTable() }
  public func suffix(_ a: Int) -> MLDataTable { MLDataTable() }
  public func intersect<T>(_ a: T..., of: String) -> MLDataTable { MLDataTable() }
  public func condense(columnNamed: String, to: String) -> MLDataTable { MLDataTable() }
  public func expand(columnNamed: String, to: String) -> MLDataTable { MLDataTable() }
  public func pack(columnsNamed: String..., to: String, type: MLDataTable.PackType, filling: MLDataValue) -> MLDataTable { MLDataTable() }
  public func unpack(columnNamed: String, valueTypes: [MLDataValue.ValueType]? = nil, indexSubset: [Int]? = nil, keySubset: [String]? = nil) -> MLDataTable { MLDataTable() }
  public func randomSplitBySequence(proportion: Double, by: String, on: String, seed: Int) -> (MLDataTable, remaining: MLDataTable) { _missing("randomSplitBySequence") }
  public func stratifiedSplit<RNG>(proportions: [Double], on: String, generator: inout RNG) throws -> MLDataTable { throw _unavailable() }
  public func stratifiedSplit(proportions: [Double], on: String, seed: Int) throws -> MLDataTable { throw _unavailable() }
  public func stratifiedSplitBySequence<RNG>(proportions: [Double], by: String, on: String, generator: inout RNG) throws -> MLDataTable { throw _unavailable() }
  public func stratifiedSplitBySequence(proportions: [Double], by: String, on: String, seed: Int) throws -> MLDataTable { throw _unavailable() }
  public func write(to: URL) throws { throw _unavailable() }
  public func write(toDirectory: String) throws { throw _unavailable() }
  public func writeCSV(to: URL) throws { throw _unavailable() }
  public func writeCSV(toFile: String) throws { throw _unavailable() }
  public func show() -> any MLStreamingVisualizable { _missing("show") }
}
extension MLDataTable { public struct ParsingOptions: @unchecked Sendable {
  public var containsHeader: Bool = false
  public var delimiter: String = ""
  public var lineTerminator: String = ""
  public var escape: String = ""
  public var quote: String = ""
  public var doubleQuote: Bool = false
  public var skipRows: Int = 0
  public var skipInitialSpaces: Bool = false
  public var comment: String = ""
  public var maxRows: Int? = nil
  public var selectColumns: [String]? = nil
  public var missingValues: [String] = []
  public init(containsHeader: Bool, delimiter: String, comment: String, escape: String, doubleQuote: Bool, quote: String, skipInitialSpaces: Bool, missingValues: [String], lineTerminator: String, selectColumns: [String]? = nil, maxRows: Int? = nil, skipRows: Int) { self.containsHeader = containsHeader; self.delimiter = delimiter; self.comment = comment; self.escape = escape; self.doubleQuote = doubleQuote; self.quote = quote; self.skipInitialSpaces = skipInitialSpaces; self.missingValues = missingValues; self.lineTerminator = lineTerminator; self.selectColumns = selectColumns; self.maxRows = maxRows; self.skipRows = skipRows }
  init() {}
} }
public struct MLDataColumn<Element: MLDataValueConvertible>: Equatable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
  public var count: Int = 0
  public var isEmpty: Bool = false
  public var playgroundDescription: Any = ()
  public var isValid: Bool = false
  public var error: (any Error)? = nil
  public init<S>(_ a: S) {  }
  public init() {  }
  public init<T>(column: MLDataColumn<T>) {  }
  public func map<T>(to: T.Type) -> MLDataColumn<T> { _missing("map") }
  public func element(at: Int) -> Element? { nil }
  public func append(contentsOf: MLDataColumn<Element>) {  }
  public func copy() -> MLDataColumn<Element> { _missing("copy") }
  public func sort(byIncreasingOrder: Bool) -> MLDataColumn<Element> { _missing("sort") }
  @discardableResult public func mapMissing<T>(_ a: @escaping (Element?) -> T?) -> MLDataColumn<T> { _missing("mapMissing") }
  public func dropMissing() -> MLDataColumn<Element> { _missing("dropMissing") }
  public func dropDuplicates() -> MLDataColumn<Element> { _missing("dropDuplicates") }
  public func prefix(_ a: Int) -> MLDataColumn<Element> { _missing("prefix") }
  public func suffix(_ a: Int) -> MLDataColumn<Element> { _missing("suffix") }
  public func fillMissing(with: Element) -> MLDataColumn<Element> { _missing("fillMissing") }
  public func materialize() throws -> MLDataColumn<Element> { throw _unavailable() }
  public func min() {  }
  public func max() {  }
  public func sum() {  }
  public func mean() {  }
  public func std() {  }
  public func stdev() {  }
  public func show() -> any MLStreamingVisualizable { _missing("show") }
}
public struct MLUntypedColumn: Equatable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
  public var count: Int = 0
  public var isEmpty: Bool = false
  public var type: MLDataValue.ValueType = .int
  public var ints: MLDataColumn<Int>? = nil
  public var doubles: MLDataColumn<Double>? = nil
  public var strings: MLDataColumn<String>? = nil
  public var sequences: MLDataColumn<MLDataValue.SequenceType>? = nil
  public var dictionaries: MLDataColumn<MLDataValue.DictionaryType>? = nil
  public var multiArrays: MLDataColumn<MLDataValue.MultiArrayType>? = nil
  public var playgroundDescription: Any = ()
  private var _customMirror: [Mirror] = []; public var customMirror: Mirror { get { _customMirror.first ?? _missing() } set { _customMirror = [newValue] } }
  public var isValid: Bool = false
  public var error: (any Error)? = nil
  public init<T>(repeating: T, count: Int) { self.count = count }
  public init(repeating: MLDataValue, count: Int) { self.count = count }
  public init(_ a: Range<Int>) {  }
  public init(_ a: ClosedRange<Int>) {  }
  public init<S>(_ a: S) {  }
  public init() {  }
  public init(ints: MLUntypedColumn) {  }
  public init(doubles: MLUntypedColumn) {  }
  public init(strings: MLUntypedColumn) {  }
  public init(sequences: MLUntypedColumn) {  }
  public init(dictionaries: MLUntypedColumn) {  }
  public init(multiArrays: MLUntypedColumn) {  }
  public func append(contentsOf: MLUntypedColumn) {  }
  public func copy() -> MLUntypedColumn { MLUntypedColumn() }
  public func sort(byIncreasingOrder: Bool) -> MLUntypedColumn { MLUntypedColumn() }
  public func map<T>(to: T.Type) -> MLDataColumn<T> { _missing("map") }
  public func column<T>(type: T.Type) -> MLDataColumn<T>? { nil }
  @discardableResult public func map<T>(_ a: @escaping (MLDataValue) -> T) -> MLDataColumn<T> { _missing("map") }
  @discardableResult public func map<T>(_ a: @escaping (MLDataValue) -> T?) -> MLDataColumn<T> { _missing("map") }
  @discardableResult public func mapMissing<T>(_ a: @escaping (MLDataValue) -> T?) -> MLDataColumn<T> { _missing("mapMissing") }
  public func dropMissing() -> MLUntypedColumn { MLUntypedColumn() }
  public func dropDuplicates() -> MLUntypedColumn { MLUntypedColumn() }
  public func prefix(_ a: Int) -> MLUntypedColumn { MLUntypedColumn() }
  public func suffix(_ a: Int) -> MLUntypedColumn { MLUntypedColumn() }
  public func fillMissing(with: MLDataValue) -> MLUntypedColumn { MLUntypedColumn() }
  public func materialize() throws -> MLUntypedColumn { throw _unavailable() }
  public func show() -> any MLStreamingVisualizable { _missing("show") }
}
extension MLDataTable { public struct Aggregator: @unchecked Sendable {
  public var columnName: String = ""
  public var operations: [MLDataTable.Aggregator.Operations] = []
  public init(operations: MLDataTable.Aggregator.Operations..., of: String) {  }
  init() {}
} }
extension MLDataTable.Aggregator { public enum Operations: Sendable {
  case min
  case max
  case sum
  case mean
  case stdev
  case variance
  case count
  case distinctCount
  case randomlySelectOne
  case sequenceMerge
  case dictionaryMerge(valueColumn: String)
  case argmin(outputColumn: String)
  case argmax(outputColumn: String)
} }
extension MLDataTable { public enum JoinType: Sendable {
  case inner
  case left
  case right
  case outer
} }
extension MLDataTable { public enum PackType: Sendable {
  case sequence
  case dictionary
} }
extension MLDataTable { public struct Row: @unchecked Sendable {
  private var _values: [MLDataTable.Row.Values] = []; public var values: MLDataTable.Row.Values { get { _values.first ?? MLDataTable.Row.Values() } set { _values = [newValue] } }
  init() {}
} }
extension MLDataTable.Row { public struct Values: @unchecked Sendable {
  init() {}
} }
extension MLDataTable { public struct Rows: @unchecked Sendable {
  public var startIndex: Int = 0
  public var endIndex: Int = 0
  init() {}
} }
extension MLDataTable { public struct ColumnNames: @unchecked Sendable {
  init() {}
} }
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
public struct MLClassifierMetrics: @unchecked Sendable {
  public var classificationError: Double = 0
  private var _precisionRecall: [MLDataTable] = []; public var precisionRecall: MLDataTable { get { _precisionRecall.first ?? MLDataTable() } set { _precisionRecall = [newValue] } }
  private var _confusion: [MLDataTable] = []; public var confusion: MLDataTable { get { _confusion.first ?? MLDataTable() } set { _confusion = [newValue] } }
  private var _confusionDataFrame: [DataFrame] = []; public var confusionDataFrame: DataFrame { get { _confusionDataFrame.first ?? _missing() } set { _confusionDataFrame = [newValue] } }
  private var _precisionRecallDataFrame: [DataFrame] = []; public var precisionRecallDataFrame: DataFrame { get { _precisionRecallDataFrame.first ?? _missing() } set { _precisionRecallDataFrame = [newValue] } }
  public var isValid: Bool = false
  public var error: (any Error)? = nil
  public var playgroundDescription: Any = ()
  public init(classificationError: Double, confusion: MLDataTable, precisionRecall: MLDataTable) { self.classificationError = classificationError; self.confusion = confusion; self.precisionRecall = precisionRecall }
  init() {}
}
public struct MLRegressorMetrics: @unchecked Sendable {
  public var maximumError: Double = 0
  public var rootMeanSquaredError: Double = 0
  public var isValid: Bool = false
  public var error: (any Error)? = nil
  public var playgroundDescription: Any = ()
  public init(maximumError: Double, rootMeanSquaredError: Double) { self.maximumError = maximumError; self.rootMeanSquaredError = rootMeanSquaredError }
  init() {}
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
open class MLJob<Result>: NSObject, @unchecked Sendable {
  private var _checkpoints: [AnyPublisher<MLCheckpoint, Never>] = []; open var checkpoints: AnyPublisher<MLCheckpoint, Never> { get { _checkpoints.first ?? _missing() } set { _checkpoints = [newValue] } }
  private var _result: [AnyPublisher<Result, any Error>] = []; open var result: AnyPublisher<Result, any Error> { get { _result.first ?? _missing() } set { _result = [newValue] } }
  private var _phase: [AnyPublisher<MLPhase, Never>] = []; open var phase: AnyPublisher<MLPhase, Never> { get { _phase.first ?? _missing() } set { _phase = [newValue] } }
  open var isCanceled: Bool = false
  open var startDate: Date = Date(timeIntervalSince1970: 0)
  private var _progress: [Progress] = []; open var progress: Progress { get { if let it = _progress.first { return it }; let it: Progress = Progress(totalUnitCount: 0); _progress = [it]; return it } set { _progress = [newValue] } }
  open func cancel() {  }
}
public struct MLProgress: @unchecked Sendable {
  public var elapsedTime: TimeInterval = 0
  public var phase: MLPhase = .initialized
  public var itemCount: Int = 0
  public var totalItemCount: Int? = nil
  public var metrics: [MLProgress.Metric : Any] = [:]
  public static var elapsedTimeKey: ProgressUserInfoKey { _missing() }
  public static var phaseKey: ProgressUserInfoKey { _missing() }
  public static var itemCountKey: ProgressUserInfoKey { _missing() }
  public static var totalItemCountKey: ProgressUserInfoKey { _missing() }
  public static var accuracyKey: ProgressUserInfoKey { _missing() }
  public static var lossKey: ProgressUserInfoKey { _missing() }
  public static var validationAccuracyKey: ProgressUserInfoKey { _missing() }
  public static var validationLossKey: ProgressUserInfoKey { _missing() }
  public static var contentLossKey: ProgressUserInfoKey { _missing() }
  public static var styleLossKey: ProgressUserInfoKey { _missing() }
  public static var stylizedImageKey: ProgressUserInfoKey { _missing() }
  public static var maximumErrorKey: ProgressUserInfoKey { _missing() }
  public static var rootMeanSquaredErrorKey: ProgressUserInfoKey { _missing() }
  public static var validationMaximumErrorKey: ProgressUserInfoKey { _missing() }
  public static var validationRootMeanSquaredErrorKey: ProgressUserInfoKey { _missing() }
  public init(phase: MLPhase) { self.phase = phase }
  public init?(progress: Progress) {  }
  init() {}
}
extension MLProgress { public enum Metric: String, Sendable, CaseIterable, Codable {
  case accuracy
  case contentLoss
  case loss
  case maximumError
  case rootMeanSquaredError
  case styleLoss
  case stylizedImageURL
  case validationAccuracy
  case validationLoss
  case validationMaximumError
  case validationRootMeanSquaredError
} }
open class MLTrainingSession<Task>: NSObject, @unchecked Sendable {
  open var phase: MLPhase = .initialized
  open var iteration: Int = 0
  open var checkpoints: [MLCheckpoint] = []
  open var date: Date = Date(timeIntervalSince1970: 0)
  private var _parameters: [MLTrainingSessionParameters] = []; open var parameters: MLTrainingSessionParameters { get { if let it = _parameters.first { return it }; let it: MLTrainingSessionParameters = MLTrainingSessionParameters(); _parameters = [it]; return it } set { _parameters = [newValue] } }
  open func removeCheckpoints(_ a: @escaping (MLCheckpoint) -> Bool) throws { throw _unavailable() }
  open func reuseExtractedFeatures(from: MLTrainingSession<Task>) throws { throw _unavailable() }
}
public enum MLPhase: String, Sendable, Codable {
  case initialized
  case extractingFeatures
  case training
  case evaluating
  case inferencing
}
public struct MLTrainingSessionParameters: @unchecked Sendable {
  public var sessionDirectory: URL? = nil
  public var reportInterval: Int = 0
  public var checkpointInterval: Int = 0
  public var iterations: Int = 0
  public init(sessionDirectory: URL? = nil, reportInterval: Int, checkpointInterval: Int, iterations: Int) { self.sessionDirectory = sessionDirectory; self.reportInterval = reportInterval; self.checkpointInterval = checkpointInterval; self.iterations = iterations }
  init() {}
}
public struct MLCheckpoint: Sendable, Hashable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }; public func hash(into h: inout Hasher) { h.combine(String(describing: self)) }
  public var phase: MLPhase = .initialized
  public var iteration: Int = 0
  public var date: Date = Date(timeIntervalSince1970: 0)
  public var url: URL = URL(fileURLWithPath: "/")
  public var metrics: [MLProgress.Metric : Any] = [:]
  init() {}
}
public enum MLCreateError: Swift.Error, Sendable, LocalizedError {
  case cancelled
  case incompatibleParameters(parameter: String, originalValue: String, newValue: String)
  case modifiedTrainingData
  case io(reason: String)
  case type(reason: String)
  case generic(reason: String)
  public var errorCode: Int { 0 }
  public var errorUserInfo: [String : Any] { [:] }
  public var errorDescription: String? { nil }
  public var failureReason: String? { nil }
}
public struct MLModelMetadata: @unchecked Sendable {
  public var author: String = ""
  public var shortDescription: String = ""
  public var license: String? = nil
  public var version: String = ""
  public var additional: [String : String]? = nil
  public init(author: String, shortDescription: String, license: String? = nil, version: String, additional: [String : String]? = nil) { self.author = author; self.shortDescription = shortDescription; self.license = license; self.version = version; self.additional = additional }
  init() {}
}
public enum MLSplitStrategy: Sendable {
  case automatic
  case fixed(ratio: Double, seed: Int?)
  public func resolve(count: Int) -> (ratio: Double, seed: Int) { _missing("resolve") }
}
public func show(_ a: MLDataTable) -> any MLStreamingVisualizable { _missing("show") }
public func show<Element>(_ a: MLDataColumn<Element>) -> any MLStreamingVisualizable { _missing("show") }
public func show(_ a: MLUntypedColumn) -> any MLStreamingVisualizable { _missing("show") }
public func show<ElementX, ElementY>(_ a: MLDataColumn<ElementX>, _ b: MLDataColumn<ElementY>) -> any MLStreamingVisualizable { _missing("show") }
public func show(_ a: MLUntypedColumn, _ b: MLUntypedColumn) -> any MLStreamingVisualizable { _missing("show") }
public let MLCreateErrorDomain: String = "MLCreateErrorDomain"
public func timestampSeed() -> Int { 0 }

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
