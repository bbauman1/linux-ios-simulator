// Hand poses, hand actions and styles can't be learned here yet: their training says that it is not available. Tables, texts, pictures and sounds are in the other files.
// What Create ML has only on the Mac is left out.
@_exported import Foundation
import TabularData
import Vision
@_exported import CoreGraphics
import Combine
import CoreML
import NaturalLanguage

func _missing<T>(_ what: String = #function) -> T { fatalError("CreateML: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct MLHandPoseClassifier: @unchecked Sendable {
  private var _trainingMetrics: [MLClassifierMetrics] = []; public var trainingMetrics: MLClassifierMetrics { get { _trainingMetrics.first ?? MLClassifierMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLClassifierMetrics] = []; public var validationMetrics: MLClassifierMetrics { get { _validationMetrics.first ?? MLClassifierMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  private var _modelParameters: [MLHandPoseClassifier.ModelParameters] = []; public var modelParameters: MLHandPoseClassifier.ModelParameters { get { _modelParameters.first ?? MLHandPoseClassifier.ModelParameters() } set { _modelParameters = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(checkpoint: MLCheckpoint) throws { throw _unavailable() }
  public init(trainingData: MLHandPoseClassifier.DataSource, parameters: MLHandPoseClassifier.ModelParameters) throws { throw _unavailable() }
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
public struct MLHandActionClassifier: @unchecked Sendable {
  private var _trainingMetrics: [MLClassifierMetrics] = []; public var trainingMetrics: MLClassifierMetrics { get { _trainingMetrics.first ?? MLClassifierMetrics() } set { _trainingMetrics = [newValue] } }
  private var _validationMetrics: [MLClassifierMetrics] = []; public var validationMetrics: MLClassifierMetrics { get { _validationMetrics.first ?? MLClassifierMetrics() } set { _validationMetrics = [newValue] } }
  private var _model: [MLModel] = []; public var model: MLModel { get { _model.first ?? _missing() } set { _model = [newValue] } }
  private var _modelParameters: [MLHandActionClassifier.ModelParameters] = []; public var modelParameters: MLHandActionClassifier.ModelParameters { get { _modelParameters.first ?? MLHandActionClassifier.ModelParameters() } set { _modelParameters = [newValue] } }
  public var playgroundDescription: Any = ()
  public init(checkpoint: MLCheckpoint) throws { throw _unavailable() }
  public init(trainingData: MLHandActionClassifier.DataSource, parameters: MLHandActionClassifier.ModelParameters) throws { throw _unavailable() }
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
  public init(checkpoint: MLCheckpoint) throws { throw _unavailable() }
  public init(trainingData: MLStyleTransfer.DataSource, parameters: MLStyleTransfer.ModelParameters) throws { throw _unavailable() }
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
extension Array: MLDataValueConvertible where Element: MLDataValueConvertible {
  public static var dataValueType: MLDataValue.ValueType { .sequence }
  public init?(from dataValue: MLDataValue) { guard let all = dataValue.sequenceValue?.values.map({ Element(from: $0) }), !all.contains(where: { $0 == nil }) else { return nil }; self = all.compactMap { $0 } }
  public var dataValue: MLDataValue { .sequence(.init(map(\.dataValue))) }
}
extension Dictionary: MLDataValueConvertible where Key: MLDataValueConvertible, Value: MLDataValueConvertible {
  public static var dataValueType: MLDataValue.ValueType { .dictionary }
  public init?(from dataValue: MLDataValue) {
    guard let all = dataValue.dictionaryValue?.values else { return nil }; self = [:]
    for (key, value) in all { guard let key = Key(from: key), let value = Value(from: value) else { return nil }; self[key] = value }
  }
  public var dataValue: MLDataValue { .dictionary(.init(uniqueKeysWithValues: map { ($0.key.dataValue, $0.value.dataValue) })) }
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
