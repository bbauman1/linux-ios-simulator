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
  public static var availableComputeDevices: [MLComputeDevice] { MLComputeDevice.allComputeDevices }
}
open class MLImageConstraint: NSObject, @unchecked Sendable {
  open var pixelsWide: Int = 0
  open var pixelsHigh: Int = 0
  private var _pixelFormatType: OSType?; open var pixelFormatType: OSType { get { _pixelFormatType ?? 0 } set { _pixelFormatType = newValue } }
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
  /// What each value of the sequence is like
  open var valueDescription = MLFeatureDescription(name: "", type: .invalid, isOptional: false)
  open var countRange: NSRange = NSRange()
}
open class MLParameterDescription: NSObject, @unchecked Sendable {
  open var defaultValue: Any = ()
  open var key = MLParameterKey("")
  open var numericConstraint: MLNumericConstraint? = nil
}
open class MLNumericConstraint: NSObject, @unchecked Sendable {
  open var minNumber: NSNumber = 0
  open var maxNumber: NSNumber = 0
  open var enumeratedNumbers: Set<NSNumber>? = nil
}
public struct MLOptimizationHints: @unchecked Sendable {
  public var reshapeFrequency: MLOptimizationHints.ReshapeFrequency = .frequent
  public var specializationStrategy: MLOptimizationHints.SpecializationStrategy = .`default`
  public init() {  }
}
extension MLOptimizationHints { public enum ReshapeFrequency: String, Sendable {
  case frequent
  case infrequent
} }
extension MLOptimizationHints { public enum SpecializationStrategy: String, Sendable {
  case `default`
  case fastPrediction
} }
extension MLFeatureValue.ImageOption {
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
extension MLMultiArray {
  /// Copies all numbers into an array of the same shape, whose numbers may be of another type.
  public func transfer(to other: MLMultiArray) { precondition(other.shape == shape, "MLMultiArray: the shapes differ"); for i in 0..<count { other[i] = self[i] } }
}
public enum MLComputeDevice: Sendable {
  case cpu(MLCPUComputeDevice)
  case gpu(MLGPUComputeDevice)
  case neuralEngine(MLNeuralEngineComputeDevice)
  public static let allComputeDevices: [MLComputeDevice] = [.cpu(MLCPUComputeDevice())]
}
extension MLComputeDevice: CustomStringConvertible {
  public var description: String { switch self { case .cpu(let d): d.description; case .gpu(let d): d.description; case .neuralEngine(let d): d.description } }
}
open class MLCPUComputeDevice: NSObject, @unchecked Sendable {
}
open class MLGPUComputeDevice: NSObject, @unchecked Sendable {
}
open class MLNeuralEngineComputeDevice: NSObject, @unchecked Sendable {
  open var totalCoreCount: Int = 0
}
public protocol MLComputeDeviceProtocol: NSObjectProtocol {
}
public struct MLComputePolicy: @unchecked Sendable {
  private var _which = ""
  public static var cpuAndGPU: MLComputePolicy { var it = MLComputePolicy(); it._which = "cpuAndGPU"; return it }
  public static var cpuOnly: MLComputePolicy { var it = MLComputePolicy(); it._which = "cpuOnly"; return it }
  private var _customMirror: Mirror?; public var customMirror: Mirror { get { _customMirror ?? _missing() } set { _customMirror = newValue } }
  public init(_ a: MLComputeUnits) {  }
  init() {}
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
