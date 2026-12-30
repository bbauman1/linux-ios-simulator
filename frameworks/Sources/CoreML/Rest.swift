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
  public static func load(contentsOf: URL, configuration: MLModelConfiguration, completionHandler: @escaping (Result<MLModel, any Error>) -> Void) { _idle(); return completionHandler(.failure(_unavailable())) }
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
  case range
  case enumerated
  case unspecified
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
  case enumerated
  case range
  case unspecified
}
open class MLSequenceConstraint: NSObject, @unchecked Sendable {
  open var countRange: NSRange = NSRange()
}
extension MLModelMetadataKey {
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
  case running
  case suspended
  case cancelling
  case completed
  case failed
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
extension MLBatchProvider {
  public var count: Int { 0 }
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
  public static let miniBatchEnd = MLUpdateProgressEvent(rawValue: 1 << 1)
  public static let epochEnd = MLUpdateProgressEvent(rawValue: 1 << 2)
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
extension MLFeatureValue {
}
extension MLFeatureValue.ImageOption {
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
public struct MLShapedArray: Codable, @unchecked Sendable {
  public init<S>(scalars: S, shape: [Int]) {  }
  public init(mutating: CVPixelBuffer, shape: [Int]) {  }
  public init(_ a: MLMultiArray) {  }
  public init<S>(concatenating: S, alongAxis: Int) {  }
  public init(data: Data, shape: [Int]) {  }
  public init(data: Data, shape: [Int], strides: [Int]) {  }
  init() {}
  @discardableResult public func withMutablePixelBufferIfAvailable<R>(_ a: @escaping (CVPixelBuffer) throws -> R) rethrows -> R? { _idle(); return nil }
  @discardableResult public func withPixelBufferIfAvailable<R>(_ a: @escaping (CVPixelBuffer) throws -> R) rethrows -> R? { _idle(); return nil }
}
public protocol MLShapedArrayProtocol {
  var shape: [Int] { get }
  var strides: [Int] { get }
  var count: Int { get }
  var isScalar: Bool { get }
  var scalarCount: Int { get }
  var scalar: Self.Scalar? { get }
  var scalars: [Self.Scalar] { get }
  @discardableResult func withUnsafeShapedBufferPointer<R>(_ a: @escaping (UnsafeBufferPointer<Self.Scalar>, [Int], [Int]) throws -> R) rethrows -> R
  @discardableResult func withUnsafeMutableShapedBufferPointer<R>(_ a: @escaping (inout UnsafeMutableBufferPointer<Self.Scalar>, [Int], [Int]) throws -> R) rethrows -> R
  associatedtype Scalar
}
extension MLShapedArrayProtocol {
  public var shape: [Int] { [] }
  public var strides: [Int] { [] }
  public var count: Int { 0 }
  public var isScalar: Bool { false }
  public var scalarCount: Int { 0 }
  public var scalar: Self.Scalar? { nil }
  public var scalars: [Self.Scalar] { [] }
}
public struct MLShapedArraySlice: Codable, @unchecked Sendable {
  public init<S>(scalars: S, shape: [Int]) {  }
  public init(mutating: CVPixelBuffer, shape: [Int]) {  }
  public init(_ a: MLMultiArray) {  }
  public init<S>(concatenating: S, alongAxis: Int) {  }
  public init(data: Data, shape: [Int]) {  }
  public init(data: Data, shape: [Int], strides: [Int]) {  }
  init() {}
}
public protocol MLShapedArrayScalar {
  static var multiArrayDataType: MLMultiArrayDataType { get }
}
extension MLShapedArrayScalar {
  public static var multiArrayDataType: MLMultiArrayDataType { .int8 }
}
public protocol MLShapedArrayRangeExpression {
  func relative(toShapedArrayAxis: Range<Int>) -> Range<Int>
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
extension MLFeatureProvider {
  public func featureValue(for a: String) -> MLFeatureValue? { nil }
  public var featureNames: Set<String> { [] }
}
extension MLDictionaryFeatureProvider {
}
extension MLArrayBatchProvider {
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
public struct MLTensor: @unchecked Sendable {
  public var isScalar: Bool = false
  public var rank: Int = 0
  public var scalarCount: Int = 0
  private var _scalarType: (any MLTensorScalar.Type)?; public var scalarType: any MLTensorScalar.Type { get { _scalarType ?? _missing() } set { _scalarType = newValue } }
  public var shape: [Int] = []
  private var _customMirror: Mirror?; public var customMirror: Mirror { get { _customMirror ?? _missing() } set { _customMirror = newValue } }
  public init(_ a: some Collection<MLTensor>, alongAxis: Int) {  }
  public init(bytesNoCopy: UnsafeRawBufferPointer, shape: [Int], scalarType: any MLTensorScalar.Type, deallocator: Data.Deallocator) { self.shape = shape; self.scalarType = scalarType }
  public init(concatenating: some Collection<MLTensor>, alongAxis: Int) {  }
  public init(linearSpaceFrom: Float, through: Float, count: Int) {  }
  public init<Scalar>(linearSpaceFrom: Scalar, through: Scalar, count: Int, scalarType: Scalar.Type) {  }
  public init<Scalar>(randomNormal: [Int], mean: Scalar, standardDeviation: Scalar, seed: UInt64? = nil, scalarType: Scalar.Type) {  }
  public init(rangeFrom: Float, to: Float, by: Float.Stride) {  }
  public init(repeating: Float, shape: [Int]) { self.shape = shape }
  public init<Scalar>(repeating: Scalar, shape: [Int], scalarType: Scalar.Type) { self.shape = shape }
  public init(shape: [Int], data: Data, scalarType: any MLTensorScalar.Type) { self.shape = shape; self.scalarType = scalarType }
  public init(shape: [Int], scalars: some Collection<Float>) { self.shape = shape }
  public init<Scalar>(shape: [Int], scalars: some Collection, scalarType: Scalar.Type) { self.shape = shape }
  public init(stacking: some Collection<MLTensor>, alongAxis: Int) {  }
  public init(unsafeUninitializedShape: [Int], scalarType: any MLTensorScalar.Type, initializingWith: @escaping (UnsafeMutableRawBufferPointer) throws -> Void) rethrows { self.scalarType = scalarType }
  init() {}
  public func sum(keepRank: Bool) -> MLTensor { _idle(); return MLTensor() }
  public func all(keepRank: Bool) -> MLTensor { _idle(); return MLTensor() }
  public func `any`(keepRank: Bool) -> MLTensor { _idle(); return MLTensor() }
  public func argmax() -> MLTensor { _idle(); return MLTensor() }
  public func argmax(alongAxis: Int, keepRank: Bool) -> MLTensor { _idle(); return MLTensor() }
  public func argmin() -> MLTensor { _idle(); return MLTensor() }
  public func argmin(alongAxis: Int, keepRank: Bool) -> MLTensor { _idle(); return MLTensor() }
  public func argsort(alongAxis: Int, descendingOrder: Bool) -> MLTensor { _idle(); return MLTensor() }
  public func cast(like: MLTensor) -> MLTensor { _idle(); return MLTensor() }
  public func cast<Scalar>(to: Scalar.Type) -> MLTensor { _idle(); return MLTensor() }
  public func abs() -> MLTensor { _idle(); return MLTensor() }
  public func ceil() -> MLTensor { _idle(); return MLTensor() }
  public func floor() -> MLTensor { _idle(); return MLTensor() }
  public func cos() -> MLTensor { _idle(); return MLTensor() }
  public func cosh() -> MLTensor { _idle(); return MLTensor() }
  public func acos() -> MLTensor { _idle(); return MLTensor() }
  public func acosh() -> MLTensor { _idle(); return MLTensor() }
  public func sin() -> MLTensor { _idle(); return MLTensor() }
  public func sinh() -> MLTensor { _idle(); return MLTensor() }
  public func asin() -> MLTensor { _idle(); return MLTensor() }
  public func asinh() -> MLTensor { _idle(); return MLTensor() }
  public func tan() -> MLTensor { _idle(); return MLTensor() }
  public func tanh() -> MLTensor { _idle(); return MLTensor() }
  public func atan() -> MLTensor { _idle(); return MLTensor() }
  public func atanh() -> MLTensor { _idle(); return MLTensor() }
  public func min(keepRank: Bool) -> MLTensor { _idle(); return MLTensor() }
  public func max(keepRank: Bool) -> MLTensor { _idle(); return MLTensor() }
  public func mean(keepRank: Bool) -> MLTensor { _idle(); return MLTensor() }
  public func split(count: Int, alongAxis: Int) -> [MLTensor] { _idle(); return [] }
  public func split(sizes: [Int], alongAxis: Int) -> [MLTensor] { _idle(); return [] }
  public func resized(to: (newHeight: Int, newWidth: Int), method: MLTensor.ResizeMethod) -> MLTensor { _idle(); return MLTensor() }
  public func padded(forSizes: [(before: Int, after: Int)], mode: MLTensor.PaddingMode) -> MLTensor { _idle(); return MLTensor() }
  public func padded(forSizes: [(before: Int, after: Int)], with: Float) -> MLTensor { _idle(); return MLTensor() }
  public func replacing(atIndices: MLTensor, with: some MLTensorScalar, alongAxis: Int) -> MLTensor { _idle(); return MLTensor() }
  public func replacing(with: MLTensor, atIndices: MLTensor, alongAxis: Int) -> MLTensor { _idle(); return MLTensor() }
  public func gathering(atIndices: MLTensor) -> MLTensor { _idle(); return MLTensor() }
  public func gathering(atIndices: MLTensor, alongAxis: Int) -> MLTensor { _idle(); return MLTensor() }
  public func transposed() -> MLTensor { _idle(); return MLTensor() }
  public func unstacked(alongAxis: Int) -> [MLTensor] { _idle(); return [] }
  public func squeezingShape() -> MLTensor { _idle(); return MLTensor() }
  public func product(keepRank: Bool) -> MLTensor { _idle(); return MLTensor() }
  public func topK(_ a: Int) -> (values: MLTensor, indices: MLTensor) { _missing("topK") }
  public func concatenated(with: MLTensor, alongAxis: Int) -> MLTensor { _idle(); return MLTensor() }
  public func cumulativeProduct(alongAxis: Int) -> MLTensor { _idle(); return MLTensor() }
  public func cumulativeSum(alongAxis: Int) -> MLTensor { _idle(); return MLTensor() }
  public func exp() -> MLTensor { _idle(); return MLTensor() }
  public func exp2() -> MLTensor { _idle(); return MLTensor() }
  public func rsqrt() -> MLTensor { _idle(); return MLTensor() }
  public func squared() -> MLTensor { _idle(); return MLTensor() }
  public func squareRoot() -> MLTensor { _idle(); return MLTensor() }
  public func log() -> MLTensor { _idle(); return MLTensor() }
  public func round() -> MLTensor { _idle(); return MLTensor() }
  public func matmul(_ a: MLTensor) -> MLTensor { _idle(); return MLTensor() }
  public func bandPart(lowerBandCount: Int, upperBandCount: Int) -> MLTensor { _idle(); return MLTensor() }
  public func tiled(multiples: [Int]) -> MLTensor { _idle(); return MLTensor() }
  public func sign() -> MLTensor { _idle(); return MLTensor() }
  public func reciprocal() -> MLTensor { _idle(); return MLTensor() }
  public func flattened() -> MLTensor { _idle(); return MLTensor() }
  public func reshaped(to: [Int]) -> MLTensor { _idle(); return MLTensor() }
  public func softmax(alongAxis: Int) -> MLTensor { _idle(); return MLTensor() }
}
extension MLTensor { public enum ResizeMethod: Sendable {
  case bilinear(alignCorners: Bool)
  case nearestNeighbor
} }
extension MLTensor { public enum PaddingMode: Sendable {
  case constant(Float)
  case reflection
  case symmetric
} }
public protocol MLTensorScalar {
}
public protocol MLTensorRangeExpression {
  static var newAxis: any MLTensorRangeExpression { get }
  static var squeezeAxis: any MLTensorRangeExpression { get }
  static var fillAll: any MLTensorRangeExpression { get }
  static func closedRange(_ a: ClosedRange<Int>, stride: Int) -> any MLTensorRangeExpression
  static func index(_ a: Int) -> any MLTensorRangeExpression
  static func partialRangeFrom(_ a: PartialRangeFrom<Int>, stride: Int) -> any MLTensorRangeExpression
  static func range(_ a: Range<Int>, stride: Int) -> any MLTensorRangeExpression
}
extension MLModelError {
  public static var parameters: MLModelError.Code { .parameters }
  public static var modelCollection: MLModelError.Code { .modelCollection }
  public static var modelDecryptionKeyFetch: MLModelError.Code { .modelDecryptionKeyFetch }
  public static var modelDecryption: MLModelError.Code { .modelDecryption }
  public static var update: MLModelError.Code { .update }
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
@discardableResult public func withMLTensorComputePolicy<R>(_ a: MLComputePolicy, _ b: @escaping () async throws -> R) async rethrows -> R { _missing("withMLTensorComputePolicy") }
@discardableResult public func withMLTensorComputePolicy<Result>(_ a: MLComputePolicy, _ b: @escaping () throws -> Result) rethrows -> Result { _missing("withMLTensorComputePolicy") }
