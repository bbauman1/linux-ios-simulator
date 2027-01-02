// The names of Apple's CoreAI, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import CoreVideo
import Metal

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreAI: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct AIModel: @unchecked Sendable {
  public var functionNames: [String] = []
  public var bookmarkData: Data = Data()
  public static var deviceArchitectureName: String { "" }
  public init(contentsOf: URL, options: SpecializationOptions) async throws {  }
  public init?(resolvingBookmark: Data) throws {  }
  init() {}
  public func loadFunction(named: String) throws -> InferenceFunction? { throw _unavailable() }
  public func functionDescriptor(for a: String) -> InferenceFunctionDescriptor? { nil }
  public static func specialize(contentsOf: URL, options: SpecializationOptions, cache: AIModelCache, cachePolicy: AIModelCache.Policy) async throws -> AIModel { throw _unavailable() }
}
public struct AIModelAsset: @unchecked Sendable {
  private var _metadata: AIModelAsset.Metadata?; public var metadata: AIModelAsset.Metadata { get { _metadata ?? AIModelAsset.Metadata() } set { _metadata = newValue } }
  public var url: URL = URL(fileURLWithPath: "/")
  public init(contentsOf: URL) throws {  }
  init() {}
  public static func isValid(at: URL) -> Bool { false }
  public func summary(includingStatistics: Bool) throws -> AIModelAsset.Summary? { throw _unavailable() }
  public func updateMetadata(_ a: @escaping (inout AIModelAsset.Metadata) throws -> Void) throws { throw _unavailable() }
  public func removeDerivedArtifacts() throws { throw _unavailable() }
}
extension AIModelAsset { public struct FunctionDescriptor: @unchecked Sendable {
  public var name: String = ""
  public var inputs: [AIModelAsset.ValueDescriptor] = []
  public var outputs: [AIModelAsset.ValueDescriptor] = []
  public var states: [AIModelAsset.ValueDescriptor] = []
  init() {}
} }
extension AIModelAsset { public struct Metadata: @unchecked Sendable {
  public var author: String = ""
  public var license: String = ""
  public var creationDate: Date? = nil
  public var creatorDefinedMetadata: [String : AIModelAsset.Metadata.CreatorDefinedValue] = [:]
  public init() {  }
} }
extension AIModelAsset.Metadata { public enum CreatorDefinedValue: Sendable {
  case string(String)
  case integer(Int)
  case number(Double)
  case bool(Bool)
  case array([AIModelAsset.Metadata.CreatorDefinedValue])
  case dictionary([String : AIModelAsset.Metadata.CreatorDefinedValue])
} }
extension AIModelAsset { public struct Summary: @unchecked Sendable {
  public var computeTypes: [String] = []
  public var storageTypes: [AIModelAsset.Summary.StorageType] = []
  public var operationDistribution: [AIModelAsset.Summary.OperationCount] = []
  public var functions: [AIModelAsset.FunctionDescriptor] = []
  init() {}
} }
extension AIModelAsset.Summary { public struct OperationCount: @unchecked Sendable {
  public var operationName: String = ""
  public var count: Int = 0
  init() {}
} }
extension AIModelAsset.Summary { public struct StorageType: @unchecked Sendable {
  public var typeName: String = ""
  public var count: Int = 0
  init() {}
} }
extension AIModelAsset { public struct ValueDescriptor: @unchecked Sendable {
  public var name: String = ""
  public var typeName: String = ""
  init() {}
} }
public struct InferenceFunction: @unchecked Sendable {
  private var _descriptor: InferenceFunctionDescriptor?; public var descriptor: InferenceFunctionDescriptor { get { _descriptor ?? InferenceFunctionDescriptor() } set { _descriptor = newValue } }
  init() {}
  public func run(inputs: [String : NDArray], states: InferenceFunction.MutableViews = InferenceFunction.MutableViews(), outputViews: InferenceFunction.MutableViews = InferenceFunction.MutableViews()) async throws -> InferenceFunction.Outputs { throw _unavailable() }
  public func run(inputs: InferenceFunction.Inputs, states: InferenceFunction.MutableViews = InferenceFunction.MutableViews(), outputViews: InferenceFunction.MutableViews = InferenceFunction.MutableViews()) async throws -> InferenceFunction.Outputs { throw _unavailable() }
  public func encode(inputs: [String : InferenceFunction.AsyncValue], states: InferenceFunction.AsyncMutableViews, outputViews: InferenceFunction.AsyncMutableViews, to: ComputeStream) throws -> [String : InferenceFunction.AsyncValue] { throw _unavailable() }
}
extension InferenceFunction { public struct Inputs: @unchecked Sendable {
  public init() {  }
  public func insert(_ a: NDArray.RawView, for b: String) {  }
} }
extension InferenceFunction { public struct Outputs: @unchecked Sendable {
  public var count: Int = 0
  init() {}
  public func remove(_ a: String) -> InferenceValue? { nil }
} }
extension InferenceFunction { public struct MutableViews: @unchecked Sendable {
  public init() {  }
  public func insert(_ a: NDArray.MutableRawView, for b: String) {  }
} }
extension InferenceFunction { open class AsyncValue: NSObject, @unchecked Sendable {
  open var kind: InferenceValue.Kind = .image
  open var ndArray: NDArray? = nil
  public convenience init(_ a: InferenceFunction.AsyncMutableValue) { self.init() }
  public convenience init(_ a: NDArray) { self.init() }
  public convenience init(unsafeBuffer: any MTLBuffer, byteOffset: Int, scalarType: NDArray.ScalarType, shape: [Int], strides: [Int], interleaveLayout: NDArray.InterleaveLayout? = nil) { self.init() }
} }
extension InferenceFunction { public struct AsyncMutableValue: @unchecked Sendable {
  public var ndArray: NDArray? = nil
  public init(_ a: NDArray) {  }
  public init(descriptor: InferenceValue.Descriptor) {  }
  public init(unsafeBuffer: any MTLBuffer, byteOffset: Int, scalarType: NDArray.ScalarType, shape: [Int], strides: [Int], interleaveLayout: NDArray.InterleaveLayout? = nil) {  }
  init() {}
} }
extension InferenceFunction { public struct AsyncMutableViews: @unchecked Sendable {
  public init() {  }
  public func insert(_ a: inout InferenceFunction.AsyncMutableValue, for b: String) {  }
} }
public struct InferenceFunctionDescriptor: @unchecked Sendable {
  public var name: String = ""
  public var inputCount: Int = 0
  public var inputNames: [String] = []
  public var outputCount: Int = 0
  public var outputNames: [String] = []
  public var stateNames: [String] = []
  init() {}
  public func inputDescriptor(of: String) -> InferenceValue.Descriptor? { nil }
  public func outputDescriptor(of: String) -> InferenceValue.Descriptor? { nil }
  public func stateDescriptor(of: String) -> InferenceValue.Descriptor? { nil }
}
public struct InferenceValue: @unchecked Sendable {
  public var kind: InferenceValue.Kind = .image
  public var ndArray: NDArray? = nil
  init() {}
}
extension InferenceValue { public enum Descriptor: Sendable {
  case image(ImageDescriptor)
  case ndArray(NDArrayDescriptor)
} }
extension InferenceValue { public enum Kind: Sendable {
  case image
  case ndArray
} }
extension InferenceValue { public struct View: @unchecked Sendable {
  init() {}
} }
extension InferenceValue { public struct MutableView: @unchecked Sendable {
  init() {}
} }
extension InferenceValue { public struct NamedMutableViews: @unchecked Sendable {
  init() {}
  public func take(_ a: String) -> InferenceValue.MutableView? { nil }
} }
extension InferenceValue { public protocol ViewRepresentable {
  func view() -> InferenceValue.View
} }
extension InferenceValue.ViewRepresentable {
  public func view() -> InferenceValue.View { InferenceValue.View() }
}
extension InferenceValue { public protocol MutableViewRepresentable {
  func mutableView() -> InferenceValue.MutableView
} }
extension InferenceValue.MutableViewRepresentable {
  public func mutableView() -> InferenceValue.MutableView { InferenceValue.MutableView() }
}
public struct ImageDescriptor: @unchecked Sendable {
  private var _pixelFormatType: OSType?; public var pixelFormatType: OSType { get { _pixelFormatType ?? 0 } set { _pixelFormatType = newValue } }
  public var width: Int = 0
  public var height: Int = 0
  init() {}
}
open class ComputeStream: NSObject, @unchecked Sendable {
  public convenience init(commandQueue: any MTLCommandQueue) { self.init() }
  open func currentWorkCompleted() async {  }
}
public struct NDArray: @unchecked Sendable {
  public var shape: [Int] = []
  public var scalarType: NDArray.ScalarType = .float16
  public var strides: [Int] = []
  public var interleaveLayout: NDArray.InterleaveLayout? = nil
  public init(shape: [Int], scalarType: NDArray.ScalarType) { self.shape = shape; self.scalarType = scalarType }
  public init(shape: [Int], scalarType: NDArray.ScalarType, strides: [Int]) { self.shape = shape; self.scalarType = scalarType; self.strides = strides }
  public init(shape: [Int], scalarType: NDArray.ScalarType, strides: [Int], interleaveLayout: NDArray.InterleaveLayout) { self.shape = shape; self.scalarType = scalarType; self.strides = strides; self.interleaveLayout = interleaveLayout }
  public init(descriptor: NDArrayDescriptor) { shape = descriptor.shape; scalarType = descriptor.scalarType }
  public init<Scalar: BitwiseCopyable>(scalars: some Sequence<Scalar>, shape: [Int]) {
    self.shape = shape
    scalarType = switch Scalar.self { case is Float.Type: .float32; case is Int32.Type: .int32; case is Float64.Type: .float64; case is Int8.Type: .int8; case is Int16.Type: .int16; case is Int64.Type: .int64; default: .float16 }
  }
  init() {}
  public func rawView() -> NDArray.RawView { NDArray.RawView() }
  public func mutableRawView() -> NDArray.MutableRawView { NDArray.MutableRawView() }
}
extension NDArray { public struct View: @unchecked Sendable {
  public var isContiguous: Bool = false
  public var rank: Int = 0
  public var interleaveLayout: NDArray.InterleaveLayout? = nil
  private var _rawView: NDArray.RawView?; public var rawView: NDArray.RawView { get { _rawView ?? NDArray.RawView() } set { _rawView = newValue } }
  init() {}
} }
extension NDArray { public struct MutableView: @unchecked Sendable {
  public var isContiguous: Bool = false
  public var rank: Int = 0
  public var interleaveLayout: NDArray.InterleaveLayout? = nil
  private var _mutableRawView: NDArray.MutableRawView?; public var mutableRawView: NDArray.MutableRawView { get { _mutableRawView ?? NDArray.MutableRawView() } set { _mutableRawView = newValue } }
  init() {}
} }
extension NDArray { public struct RawView: @unchecked Sendable {
  public var scalarType: NDArray.ScalarType = .float16
  public var interleaveLayout: NDArray.InterleaveLayout? = nil
  public init(metalBuffer: any MTLBuffer, byteOffset: Int, scalarType: NDArray.ScalarType, shape: [Int], strides: [Int], interleaveLayout: NDArray.InterleaveLayout? = nil) { self.scalarType = scalarType; self.interleaveLayout = interleaveLayout }
  init() {}
  public func slice<let indexRank : Int>(at: [indexRank of any NDArray.RangeExpression]) -> NDArray.RawView { NDArray.RawView() }
  public func slice(at: [any NDArray.RangeExpression]) -> NDArray.RawView { NDArray.RawView() }
  public func withUnsafeBytes<R, E>(_ a: (UnsafeRawPointer, Span<Int>, Span<Int>) throws(E) -> R) throws(E) -> R { _missing("withUnsafeBytes") }
} }
extension NDArray { public struct MutableRawView: @unchecked Sendable {
  public var scalarType: NDArray.ScalarType = .float16
  public var interleaveLayout: NDArray.InterleaveLayout? = nil
  private var _rawView: NDArray.RawView?; public var rawView: NDArray.RawView { get { _rawView ?? NDArray.RawView() } set { _rawView = newValue } }
  public init(metalBuffer: any MTLBuffer, byteOffset: Int, scalarType: NDArray.ScalarType, shape: [Int], strides: [Int], interleaveLayout: NDArray.InterleaveLayout? = nil) { self.scalarType = scalarType; self.interleaveLayout = interleaveLayout }
  init() {}
  public func slice<let indexRank : Int>(at: [indexRank of any NDArray.RangeExpression]) -> NDArray.MutableRawView { NDArray.MutableRawView() }
  public func slice(at: [any NDArray.RangeExpression]) -> NDArray.MutableRawView { NDArray.MutableRawView() }
  public func mutatingSlice<let indexRank : Int>(at: [indexRank of any NDArray.RangeExpression]) -> NDArray.MutableRawView { NDArray.MutableRawView() }
  public func mutatingSlice(at: [any NDArray.RangeExpression]) -> NDArray.MutableRawView { NDArray.MutableRawView() }
  public func withUnsafeMutableBytes<R, E>(_ a: (UnsafeMutableRawPointer, Span<Int>, Span<Int>) throws(E) -> R) throws(E) -> R { _missing("withUnsafeMutableBytes") }
} }
extension NDArray { public enum ScalarType: Sendable, CaseIterable {
  case float16
  case float32
  case float64
  case bfloat16
  case float8e4m3fn
  case float8e5m2
  case float4e2m1fn
  case float8e8m0fn
  case cfloat16
  case cfloat32
  case cfloat64
  case int8
  case int16
  case int32
  case int64
  case int128
  case uint8
  case uint16
  case uint32
  case uint64
  case uint128
  case int2
  case int3
  case int4
  case int5
  case int6
  case int7
  case uint1
  case uint2
  case uint3
  case uint4
  case uint5
  case uint6
  case uint7
  case bool
} }
extension NDArray { public struct InterleaveLayout: @unchecked Sendable {
  public var dimension: Int = 0
  public var factor: Int = 0
  public init(dimension: Int, factor: Int) { self.dimension = dimension; self.factor = factor }
  init() {}
} }
extension NDArray { public protocol RangeExpression {
  func relative(to: Range<Int>) -> Range<Int>
} }
public struct NDArrayDescriptor: @unchecked Sendable {
  public var shape: [Int] = []
  public var scalarType: NDArray.ScalarType = .float16
  public var rank: Int = 0
  public var hasDynamicShape: Bool = false
  public var interleaveLayout: NDArray.InterleaveLayout? = nil
  public var minimumByteCount: Int = 0
  public var preferredStrides: [Int] = []
  init() {}
  public func resolvingDynamicDimensions(_ a: [Int]) -> NDArrayDescriptor { NDArrayDescriptor() }
}
open class AIModelCache: NSObject, @unchecked Sendable {
  public static let `default`: AIModelCache = AIModelCache()
  public convenience init?(appGroup: String) { self.init() }
  open func model(for a: URL, options: SpecializationOptions) throws -> AIModel? { throw _unavailable() }
  open func deleteEntry(for a: URL, options: SpecializationOptions) throws { throw _unavailable() }
  open func deleteEntries(for a: URL) throws { throw _unavailable() }
  open func deleteAll() throws { throw _unavailable() }
  public static func deleteEntry(referencedBy: Data) throws { throw _unavailable() }
}
extension AIModelCache { public struct Policy: @unchecked Sendable, Codable {
  private var _which = ""
  public static var `default`: AIModelCache.Policy { var it = Policy(); it._which = "default"; return it }
  public static var persistent: AIModelCache.Policy { var it = Policy(); it._which = "persistent"; return it }
  private var _purgeConditions: AIModelCache.Policy.PurgeConditions?; public var purgeConditions: AIModelCache.Policy.PurgeConditions { get { _purgeConditions ?? AIModelCache.Policy.PurgeConditions() } set { _purgeConditions = newValue } }
  public init(purgeConditions: AIModelCache.Policy.PurgeConditions) { self.purgeConditions = purgeConditions }
  init() {}
} }
extension AIModelCache.Policy { public struct PurgeConditions: OptionSet, Hashable, Codable, Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let sourceAssetChangedOrDeleted = Self(rawValue: 1 << 0)
  public static let storagePressure = Self(rawValue: 1 << 1)
} }
public enum ComputeUnitKind: Sendable {
  case cpu
  case gpu
  case neuralEngine
  public static var availableKinds: Set<ComputeUnitKind> { [] }
}
public struct SpecializationOptions: @unchecked Sendable {
  private var _which = ""
  public static var `default`: SpecializationOptions { var it = SpecializationOptions(); it._which = "default"; return it }
  public static var cpuOnly: SpecializationOptions { var it = SpecializationOptions(); it._which = "cpuOnly"; return it }
  public var allowedComputeUnitKinds: Set<ComputeUnitKind> = []
  public var preferredComputeUnitKind: ComputeUnitKind? = nil
  public var expectFrequentReshapes: Bool = false
  public init(preferredComputeUnitKind: ComputeUnitKind) { self.preferredComputeUnitKind = preferredComputeUnitKind }
  init() {}
}
public struct AssetError: Swift.Error, @unchecked Sendable, LocalizedError {
  public var kind: AssetError.Kind = .corruptedMetadata
  public var debugMessage: String? = nil
  public var errorDescription: String? = nil
  public init(kind: AssetError.Kind, debugMessage: String? = nil) { self.kind = kind; self.debugMessage = debugMessage }
  init() {}
}
extension AssetError { public enum Kind: Sendable {
  case corruptedMetadata
  case duplicateName
  case invalidFeatureType(String)
  case invalidName
  case unsupportedVersion(String)
} }
