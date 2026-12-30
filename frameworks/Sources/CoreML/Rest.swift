// Names of CoreML that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreVideo
import ImageIO

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreML: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("CoreML: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension MLModel {
  public static var availableComputeDevices: [MLComputeDevice] { [] }
  public static func load(_ a: MLModelAsset, configuration: MLModelConfiguration, completionHandler: @escaping (MLModel?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public static func compileModel(at: URL, completionHandler: @escaping (Result<URL, any Error>) -> Void) { _idle(); return completionHandler(.failure(_unavailable())) }
  public func makeState() -> MLState { _idle(); return MLState() }
  public func parameterValue(for a: MLParameterKey) throws -> Any { throw _unavailable() }
  public static func load(_ a: MLModelAsset, configuration: MLModelConfiguration) async throws -> MLModel { try await withCheckedThrowingContinuation { (done: CheckedContinuation<MLModel, any Error>) in load(a, configuration: configuration, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
extension MLFeatureDescription {
  public func isAllowedValue(_ a: MLFeatureValue) -> Bool { _idle(); return false }
}
open class MLImageConstraint: NSObject, @unchecked Sendable {
  open var pixelsWide: Int = 0
  open var pixelsHigh: Int = 0
  private var _pixelFormatType: OSType?; open var pixelFormatType: OSType { get { _pixelFormatType ?? _missing() } set { _pixelFormatType = newValue } }
  private var _sizeConstraint: MLImageSizeConstraint?; open var sizeConstraint: MLImageSizeConstraint { get { if let it = _sizeConstraint { return it }; let it: MLImageSizeConstraint = MLImageSizeConstraint(); _sizeConstraint = it; return it } set { _sizeConstraint = newValue } }
}
open class MLImageSizeConstraint: NSObject, @unchecked Sendable {
  open var type: MLImageSizeConstraintType = .range
  open var pixelsWideRange: NSRange = NSRange()
  open var pixelsHighRange: NSRange = NSRange()
  open var enumeratedImageSizes: [MLImageSize] = []
}
public enum MLImageSizeConstraintType: Int, Sendable {
  case range = 3
  case enumerated = 2
  case unspecified = 0
}
open class MLImageSize: NSObject, @unchecked Sendable {
  open var pixelsHigh: Int = 0
  open var pixelsWide: Int = 0
}
open class MLDictionaryConstraint: NSObject, @unchecked Sendable {
  open var keyType: MLFeatureType = .int64
}
open class MLMultiArrayConstraint: NSObject, @unchecked Sendable {
  open var shape: [NSNumber] = []
  open var dataType: MLMultiArrayDataType = .int8
  private var _shapeConstraint: MLMultiArrayShapeConstraint?; open var shapeConstraint: MLMultiArrayShapeConstraint { get { if let it = _shapeConstraint { return it }; let it: MLMultiArrayShapeConstraint = MLMultiArrayShapeConstraint(); _shapeConstraint = it; return it } set { _shapeConstraint = newValue } }
}
open class MLMultiArrayShapeConstraint: NSObject, @unchecked Sendable {
  open var enumeratedShapes: [[NSNumber]] = []
  open var sizeRangeForDimension: [NSValue] = []
  open var type: MLMultiArrayShapeConstraintType = .enumerated
}
public enum MLMultiArrayShapeConstraintType: Int, Sendable {
  case enumerated = 2
  case range = 3
  case unspecified = 1
}
open class MLSequenceConstraint: NSObject, @unchecked Sendable {
  open var countRange: NSRange = NSRange()
}
open class MLParameterDescription: NSObject, @unchecked Sendable {
  open var defaultValue: Any = ()
  private var _key: MLParameterKey?; open var key: MLParameterKey { get { if let it = _key { return it }; let it: MLParameterKey = MLParameterKey(); _key = it; return it } set { _key = newValue } }
  open var numericConstraint: MLNumericConstraint? = nil
}
open class MLNumericConstraint: NSObject, @unchecked Sendable {
  open var minNumber: NSNumber = 0
  open var maxNumber: NSNumber = 0
  open var enumeratedNumbers: Set<NSNumber>? = nil
}
open class MLParameterKey: NSObject, @unchecked Sendable {
  public static let numberOfNeighbors: MLParameterKey = MLParameterKey()
  public static let linkedModelFileName: MLParameterKey = MLParameterKey()
  public static let linkedModelSearchPath: MLParameterKey = MLParameterKey()
  public static let weights: MLParameterKey = MLParameterKey()
  public static let biases: MLParameterKey = MLParameterKey()
  public static let learningRate: MLParameterKey = MLParameterKey()
  public static let momentum: MLParameterKey = MLParameterKey()
  public static let miniBatchSize: MLParameterKey = MLParameterKey()
  public static let beta1: MLParameterKey = MLParameterKey()
  public static let beta2: MLParameterKey = MLParameterKey()
  public static let eps: MLParameterKey = MLParameterKey()
  public static let epochs: MLParameterKey = MLParameterKey()
  public static let shuffle: MLParameterKey = MLParameterKey()
  public static let seed: MLParameterKey = MLParameterKey()
  open func scoped(to: String) -> MLParameterKey { _idle(); return MLParameterKey() }
}
public struct MLOptimizationHints: @unchecked Sendable {
  public var reshapeFrequency: MLOptimizationHints.ReshapeFrequency = .frequent
  public var specializationStrategy: MLOptimizationHints.SpecializationStrategy = .`default`
  public init() {  }
}
extension MLOptimizationHints { public enum ReshapeFrequency: Sendable {
  case frequent
  case infrequent
} }
extension MLOptimizationHints { public enum SpecializationStrategy: Sendable {
  case `default`
  case fastPrediction
} }
open class MLKey: NSObject, @unchecked Sendable {
  open var name: String = ""
  open var scope: String? = nil
}
public protocol MLCustomLayer {
  func setWeightData(_ a: [Data]) throws
  func outputShapes(forInputShapes: [[NSNumber]]) throws -> [[NSNumber]]
  func evaluate(inputs: [MLMultiArray], outputs: [MLMultiArray]) throws
}
extension MLCustomLayer {
  public func setWeightData(_ a: [Data]) throws { throw _unavailable() }
  public func outputShapes(forInputShapes: [[NSNumber]]) throws -> [[NSNumber]] { throw _unavailable() }
  public func evaluate(inputs: [MLMultiArray], outputs: [MLMultiArray]) throws { throw _unavailable() }
}
public protocol MLCustomModel {
  func prediction(from: any MLFeatureProvider, options: MLPredictionOptions) throws -> any MLFeatureProvider
  func predictions(from: any MLBatchProvider, options: MLPredictionOptions) throws -> any MLBatchProvider
}
extension MLCustomModel {
  public func prediction(from: any MLFeatureProvider, options: MLPredictionOptions) throws -> any MLFeatureProvider { throw _unavailable() }
  public func predictions(from: any MLBatchProvider, options: MLPredictionOptions) throws -> any MLBatchProvider { throw _unavailable() }
}
open class MLTask: NSObject, @unchecked Sendable {
  open var taskIdentifier: String = ""
  open var state: MLTaskState = .running
  open var error: (any Error)? = nil
  open func resume() { _idle() }
  open func cancel() { _idle() }
}
public enum MLTaskState: Int, Sendable {
  case running = 2
  case suspended = 1
  case cancelling = 3
  case completed = 4
  case failed = 5
}
open class MLUpdateTask: NSObject, @unchecked Sendable {
  public convenience init(forModelAt: URL, trainingData: any MLBatchProvider, completionHandler: @escaping (MLUpdateContext) -> Void) throws { self.init() }
  public convenience init(forModelAt: URL, trainingData: any MLBatchProvider, progressHandlers: MLUpdateProgressHandlers) throws { self.init() }
  public convenience init(forModelAt: URL, trainingData: any MLBatchProvider, configuration: MLModelConfiguration? = nil, completionHandler: @escaping (MLUpdateContext) -> Void) throws { self.init() }
  public convenience init(forModelAt: URL, trainingData: any MLBatchProvider, configuration: MLModelConfiguration? = nil, progressHandlers: MLUpdateProgressHandlers) throws { self.init() }
  public convenience init(forModelAtURL: URL, trainingData: any MLBatchProvider, completionHandler: @escaping (MLUpdateContext) -> Void) throws { self.init() }
  public convenience init(forModelAtURL: URL, trainingData: any MLBatchProvider, progressHandlers: MLUpdateProgressHandlers) throws { self.init() }
  public convenience init(forModelAtURL: URL, trainingData: any MLBatchProvider, configuration: MLModelConfiguration? = nil, completionHandler: @escaping (MLUpdateContext) -> Void) throws { self.init() }
  public convenience init(forModelAtURL: URL, trainingData: any MLBatchProvider, configuration: MLModelConfiguration? = nil, progressHandlers: MLUpdateProgressHandlers) throws { self.init() }
  open func resume(withParameters: [MLParameterKey : Any]) { _idle() }
}
open class MLUpdateContext: NSObject, @unchecked Sendable {
  open var event: MLUpdateProgressEvent = []
  private var _task: MLUpdateTask?; open var task: MLUpdateTask { get { if let it = _task { return it }; let it: MLUpdateTask = MLUpdateTask(); _task = it; return it } set { _task = newValue } }
  open var parameters: [MLParameterKey : Any] = [:]
  open var metrics: [MLMetricKey : Any] = [:]
  private var _model: (any MLModel & MLWritable)?; open var model: any MLModel & MLWritable { get { _model ?? _missing() } set { _model = newValue } }
}
public struct MLUpdateProgressEvent: OptionSet, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let trainingBegin = MLUpdateProgressEvent(rawValue: 1 << 0)
  public static let miniBatchEnd = MLUpdateProgressEvent(rawValue: 4)
  public static let epochEnd = MLUpdateProgressEvent(rawValue: 2)
}
open class MLMetricKey: NSObject, @unchecked Sendable {
  public static let lossValue: MLMetricKey = MLMetricKey()
  public static let epochIndex: MLMetricKey = MLMetricKey()
  public static let miniBatchIndex: MLMetricKey = MLMetricKey()
}
public protocol MLWritable {
  func write(to: URL) throws
}
extension MLWritable {
  public func write(to: URL) throws { throw _unavailable() }
}
open class MLUpdateProgressHandlers: NSObject, @unchecked Sendable {
  public convenience init(forEvents: MLUpdateProgressEvent, progressHandler: ((MLUpdateContext) -> Void)? = nil, completionHandler: @escaping (MLUpdateContext) -> Void) { self.init() }
}
extension MLFeatureValue.ImageOption {
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
extension MLMultiArray {
  public func transfer(to: MLMultiArray) { _idle() }
  @discardableResult public func withUnsafeBufferPointer<S, R>(ofType: S.Type, _ b: @escaping (UnsafeBufferPointer<S>) throws -> R) rethrows -> R { _missing("withUnsafeBufferPointer") }
  @discardableResult public func withUnsafeMutableBufferPointer<S, R>(ofType: S.Type, _ b: @escaping (UnsafeMutableBufferPointer<S>, [Int]) throws -> R) rethrows -> R { _missing("withUnsafeMutableBufferPointer") }
}
open class MLSequence: NSObject, @unchecked Sendable {
  open var type: MLFeatureType = .int64
  open var stringValues: [String] = []
  open var int64Values: [NSNumber] = []
  public convenience init(strings: [String]) { self.init() }
  public convenience init(int64s: [NSNumber]) { self.init() }
  public convenience init(empty: MLFeatureType) { self.init() }
  public convenience init(int64Array: [NSNumber]) { self.init() }
  public convenience init(stringArray: [String]) { self.init() }
}
public struct MLSendableFeatureValue: @unchecked Sendable {
  public var doubleValue: Double? = nil
  public var float16Value: Float16? = nil
  public var floatValue: Float? = nil
  public var integerDictionaryValue: [Int : Double]? = nil
  public var integerValue: Int? = nil
  public var isScalar: Bool = false
  public var isShapedArray: Bool = false
  public var isUndefined: Bool = false
  public var stringArrayValue: [String]? = nil
  public var stringDictionaryValue: [String : Double]? = nil
  public var stringValue: String? = nil
  public var type: MLFeatureType = .int64
  public init(undefined: MLFeatureType) {  }
  init() {}
}
open class MLModelAsset: NSObject, @unchecked Sendable {
  public convenience init(specification: Data) throws { self.init() }
  public convenience init(specification: Data, blobMapping: [URL : Data]) throws { self.init() }
  public convenience init(url: URL) throws { self.init() }
  public convenience init(URL: URL) throws { self.init() }
  open func functionNames(completionHandler: @escaping ([String]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func modelDescription(completionHandler: @escaping (MLModelDescription?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func modelDescription(ofFunctionNamed: String, completionHandler: @escaping (MLModelDescription?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func functionNames() async throws -> [String] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[String], any Error>) in functionNames(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func modelDescription() async throws -> MLModelDescription { try await withCheckedThrowingContinuation { (done: CheckedContinuation<MLModelDescription, any Error>) in modelDescription(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func modelDescription(ofFunctionNamed: String) async throws -> MLModelDescription { try await withCheckedThrowingContinuation { (done: CheckedContinuation<MLModelDescription, any Error>) in modelDescription(ofFunctionNamed: ofFunctionNamed, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
public enum MLComputeDevice: Sendable {
  case cpu(MLCPUComputeDevice)
  case gpu(MLGPUComputeDevice)
  case neuralEngine(MLNeuralEngineComputeDevice)
  public static var allComputeDevices: [MLComputeDevice] { [] }
}
open class MLCPUComputeDevice: NSObject, @unchecked Sendable {
}
open class MLGPUComputeDevice: NSObject, @unchecked Sendable {
}
open class MLNeuralEngineComputeDevice: NSObject, @unchecked Sendable {
  open var totalCoreCount: Int = 0
}
public protocol MLComputeDeviceProtocol {
}
open class MLComputePlan: NSObject, @unchecked Sendable {
  open var modelStructure: MLModelStructure = .unsupported
  public static func load(asset: MLModelAsset, configuration: MLModelConfiguration) async throws -> MLComputePlan { throw _unavailable() }
  public static func load(contentsOf: URL, configuration: MLModelConfiguration) async throws -> MLComputePlan { throw _unavailable() }
  open func deviceUsage(for a: MLModelStructure.NeuralNetwork.Layer) -> MLComputePlan.DeviceUsage? { _idle(); return nil }
  open func deviceUsage(for a: MLModelStructure.Program.Operation) -> MLComputePlan.DeviceUsage? { _idle(); return nil }
  open func estimatedCost(of: MLModelStructure.Program.Operation) -> MLComputePlan.Cost? { _idle(); return nil }
}
extension MLComputePlan { public struct DeviceUsage: @unchecked Sendable {
  private var _preferred: MLComputeDevice?; public var preferred: MLComputeDevice { get { _preferred ?? _missing() } set { _preferred = newValue } }
  public var supported: [MLComputeDevice] = []
  init() {}
} }
extension MLComputePlan { public struct Cost: @unchecked Sendable {
  public var weight: Double = 0
  init() {}
} }
public enum MLModelStructure: Sendable {
  case neuralNetwork(MLModelStructure.NeuralNetwork)
  case pipeline(MLModelStructure.Pipeline)
  case program(MLModelStructure.Program)
  case unsupported
  public static func load(asset: MLModelAsset) async throws -> MLModelStructure { throw _unavailable() }
  public static func load(contentsOf: URL) async throws -> MLModelStructure { throw _unavailable() }
}
extension MLModelStructure { public struct NeuralNetwork: @unchecked Sendable {
  public var layers: [MLModelStructure.NeuralNetwork.Layer] = []
  init() {}
} }
extension MLModelStructure.NeuralNetwork { public struct Layer: @unchecked Sendable {
  public var inputNames: [String] = []
  public var name: String = ""
  public var outputNames: [String] = []
  public var type: String = ""
  init() {}
} }
extension MLModelStructure { public struct Pipeline: @unchecked Sendable {
  public var subModelNames: [String] = []
  public var subModels: [MLModelStructure] = []
  init() {}
} }
extension MLModelStructure { public struct Program: @unchecked Sendable {
  public var functions: [String : MLModelStructure.Program.Function] = [:]
  init() {}
} }
extension MLModelStructure.Program { public struct Argument: @unchecked Sendable {
  public var bindings: [MLModelStructure.Program.Binding] = []
  init() {}
} }
extension MLModelStructure.Program { public struct Block: @unchecked Sendable {
  public var inputs: [MLModelStructure.Program.NamedValueType] = []
  public var operations: [MLModelStructure.Program.Operation] = []
  public var outputNames: [String] = []
  init() {}
} }
extension MLModelStructure.Program { public struct Function: @unchecked Sendable {
  private var _block: MLModelStructure.Program.Block?; public var block: MLModelStructure.Program.Block { get { _block ?? MLModelStructure.Program.Block() } set { _block = newValue } }
  public var inputs: [MLModelStructure.Program.NamedValueType] = []
  init() {}
} }
extension MLModelStructure.Program { public struct NamedValueType: @unchecked Sendable {
  public var name: String = ""
  private var _type: MLModelStructure.Program.ValueType?; public var type: MLModelStructure.Program.ValueType { get { _type ?? MLModelStructure.Program.ValueType() } set { _type = newValue } }
  init() {}
} }
extension MLModelStructure.Program { public struct Operation: @unchecked Sendable {
  public var blocks: [MLModelStructure.Program.Block] = []
  public var inputs: [String : MLModelStructure.Program.Argument] = [:]
  public var operatorName: String = ""
  public var outputs: [MLModelStructure.Program.NamedValueType] = []
  init() {}
} }
extension MLModelStructure.Program { public struct Value: @unchecked Sendable {
  init() {}
} }
extension MLModelStructure.Program { public struct ValueType: @unchecked Sendable {
  init() {}
} }
extension MLModelStructure.Program { public enum Binding: Sendable {
  case name(String)
  case value(MLModelStructure.Program.Value)
} }
public struct MLComputePolicy: @unchecked Sendable {
  private var _which = ""
  public static var cpuAndGPU: MLComputePolicy { var it = MLComputePolicy(); it._which = "cpuAndGPU"; return it }
  public static var cpuOnly: MLComputePolicy { var it = MLComputePolicy(); it._which = "cpuOnly"; return it }
  private var _customMirror: Mirror?; public var customMirror: Mirror { get { _customMirror ?? _missing() } set { _customMirror = newValue } }
  public init(_ a: MLComputeUnits) {  }
  init() {}
}
open class MLState: NSObject, @unchecked Sendable {
  @discardableResult open func withMultiArray<R>(for a: String, _ b: @escaping (MLMultiArray) throws -> R) rethrows -> R { _missing("withMultiArray") }
  @discardableResult open func withMultiArray<R>(_ a: @escaping (MLMultiArray) -> R) throws -> R { throw _unavailable() }
}
open class MLStateConstraint: NSObject, @unchecked Sendable {
  open var bufferShape: [Int] = []
  open var dataType: MLMultiArrayDataType = .int8
}
extension MLModelError {
  public static var parameters: MLModelError.Code { .parameters }
  public static var modelCollection: MLModelError.Code { .modelCollection }
  public static var modelDecryptionKeyFetch: MLModelError.Code { .modelDecryptionKeyFetch }
  public static var modelDecryption: MLModelError.Code { .modelDecryption }
  public static var customLayer: MLModelError.Code { .customLayer }
  public static var customModel: MLModelError.Code { .customModel }
  public static var predictionCancelled: MLModelError.Code { .predictionCancelled }
}
open class MLModelCollection: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var deploymentID: String = ""
  open var entries: [String : MLModelCollection.Entry] = [:]
  public static var didChangeNotification: NSNotification.Name { Notification.Name("didChangeNotification") }
  public static func endAccessing(identifier: String) async throws -> Bool { throw _unavailable() }
}
extension MLModelCollection { open class Entry: NSObject, @unchecked Sendable {
  open var modelIdentifier: String = ""
  open var modelURL: URL = URL(fileURLWithPath: "/")
} }
public enum MLShapedArrayBufferLayout: Sendable {
  case firstMajorContiguous
  case lastMajorContiguous
  case strides([Int])
}
