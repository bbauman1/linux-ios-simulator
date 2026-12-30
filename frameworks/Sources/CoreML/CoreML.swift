@_exported import CoreVideo
@_exported import Foundation
import ImageIO
import VideoToolbox

// The names of Core ML. Nothing here can run a model: loading one throws, as it does for a broken file. Feature values and arrays work.

public let MLModelErrorDomain = "com.apple.CoreML"
public struct MLModelError: CustomNSError, LocalizedError, Hashable, Sendable {
    public enum Code: Int, Sendable { case generic = 0, featureType = 1, io = 3, customLayer = 4, customModel = 5, update = 6, parameters = 7, modelDecryptionKeyFetch = 8, modelDecryption = 9, modelCollection = 10, predictionCancelled = 11 }
    public let code: Code
    let text: String
    public init(_ code: Code) { self.init(code, "Error \(code.rawValue)") }
    init(_ code: Code, _ text: String) { self.code = code; self.text = text }
    public static var errorDomain: String { MLModelErrorDomain }
    public var errorCode: Int { code.rawValue }
    public var errorDescription: String? { text }
    public static var generic: Code { .generic }
    public static var featureType: Code { .featureType }
    public static var io: Code { .io }
}

public enum MLComputeUnits: Int, Sendable { case cpuOnly, cpuAndGPU, all, cpuAndNeuralEngine }
open class MLModelConfiguration: NSObject, NSCopying, @unchecked Sendable {
    open var computeUnits = MLComputeUnits.all, allowLowPrecisionAccumulationOnGPU = false, modelDisplayName: String?, functionName: String?
    open func copy(with zone: NSZone? = nil) -> Any {
        let new = MLModelConfiguration()
        new.computeUnits = computeUnits; new.allowLowPrecisionAccumulationOnGPU = allowLowPrecisionAccumulationOnGPU; new.modelDisplayName = modelDisplayName; new.functionName = functionName
        return new
    }
}
open class MLPredictionOptions: NSObject, @unchecked Sendable { open var usesCPUOnly = false }

// MARK: Values
public enum MLFeatureType: Int, Sendable { case invalid, int64, double, string, image, multiArray, dictionary, sequence, state }
public enum MLMultiArrayDataType: Int, Sendable {
    case double = 65600, float32 = 65568, float16 = 65552, int32 = 131104, int8 = 131080
    public static var float: Self { .float32 }
    public static var float64: Self { .double }
    var size: Int { switch self { case .double: 8; case .float32, .int32: 4; case .float16: 2; case .int8: 1 } }
}

/// Numbers in rows, columns and more. The last dimension is the one whose numbers stand side by side.
open class MLMultiArray: NSObject, @unchecked Sendable {
    public let dataPointer: UnsafeMutableRawPointer, dataType: MLMultiArrayDataType, shape: [NSNumber], strides: [NSNumber]
    private let steps: [Int], free: () -> Void
    public var count: Int { shape.reduce(1) { $0 * $1.intValue } }

    public init(shape: [NSNumber], dataType: MLMultiArrayDataType) throws {
        guard !shape.isEmpty, shape.allSatisfy({ $0.intValue > 0 }) else { throw MLModelError(.generic, "The dimensions \(shape) are not valid") }
        self.shape = shape; self.dataType = dataType
        var step = 1; steps = shape.reversed().map { size in defer { step *= size.intValue }; return step }.reversed()
        strides = steps.map { NSNumber(value: $0) }
        let pointer = UnsafeMutableRawPointer.allocate(byteCount: step * dataType.size, alignment: 16)
        pointer.initializeMemory(as: UInt8.self, repeating: 0, count: step * dataType.size)
        dataPointer = pointer; free = { pointer.deallocate() }
    }
    public init(dataPointer: UnsafeMutableRawPointer, shape: [NSNumber], dataType: MLMultiArrayDataType, strides: [NSNumber], deallocator: ((UnsafeMutableRawPointer) -> Void)? = nil) throws {
        guard !shape.isEmpty, shape.count == strides.count else { throw MLModelError(.generic, "There are \(shape.count) dimensions and \(strides.count) strides") }
        self.dataPointer = dataPointer; self.shape = shape; self.dataType = dataType; self.strides = strides; steps = strides.map(\.intValue)
        free = { deallocator?(dataPointer) }
    }
    public convenience init<C: Collection>(_ data: C) throws where C.Element == Double { try self.init(shape: [NSNumber(value: data.count)], dataType: .double); for (i, x) in data.enumerated() { put(x, i) } }
    public convenience init<C: Collection>(_ data: C) throws where C.Element == Float { try self.init(shape: [NSNumber(value: data.count)], dataType: .float32); for (i, x) in data.enumerated() { put(Double(x), i) } }
    public convenience init<C: Collection>(_ data: C) throws where C.Element == Int { try self.init(shape: [NSNumber(value: data.count)], dataType: .int32); for (i, x) in data.enumerated() { put(Double(x), i) } }
    public convenience init<C: Collection>(_ data: C) throws where C.Element == Int32 { try self.init(shape: [NSNumber(value: data.count)], dataType: .int32); for (i, x) in data.enumerated() { put(Double(x), i) } }
    deinit { free() }

    private func number(_ offset: Int) -> NSNumber {
        switch dataType {
        case .double: NSNumber(value: dataPointer.load(fromByteOffset: offset * 8, as: Double.self))
        case .float32: NSNumber(value: dataPointer.load(fromByteOffset: offset * 4, as: Float.self))
        case .int32: NSNumber(value: dataPointer.load(fromByteOffset: offset * 4, as: Int32.self))
        case .int8: NSNumber(value: dataPointer.load(fromByteOffset: offset, as: Int8.self))
        case .float16: NSNumber(value: Self.wide(dataPointer.load(fromByteOffset: offset * 2, as: UInt16.self)))
        }
    }
    private func put(_ value: Double, _ offset: Int) {
        switch dataType {
        case .double: dataPointer.storeBytes(of: value, toByteOffset: offset * 8, as: Double.self)
        case .float32: dataPointer.storeBytes(of: Float(value), toByteOffset: offset * 4, as: Float.self)
        case .int32: dataPointer.storeBytes(of: Int32(value), toByteOffset: offset * 4, as: Int32.self)
        case .int8: dataPointer.storeBytes(of: Int8(value), toByteOffset: offset, as: Int8.self)
        case .float16: dataPointer.storeBytes(of: Self.narrow(Float(value)), toByteOffset: offset * 2, as: UInt16.self)
        }
    }
    private static func wide(_ bits: UInt16) -> Float { Float(Float16(bitPattern: bits)) }
    private static func narrow(_ value: Float) -> UInt16 { Float16(value).bitPattern }
    /// Where the number with this place in reading order is.
    private func offset(_ index: Int) -> Int {
        precondition((0..<count).contains(index), "\(index) is outside the array of \(count)")
        var left = index, sum = 0
        for (size, step) in zip(shape, steps).reversed() { sum += left % size.intValue * step; left /= size.intValue }
        return sum
    }
    private func offset(_ key: [NSNumber]) -> Int {
        precondition(key.count == shape.count && zip(key, shape).allSatisfy { (0..<$1.intValue).contains($0.intValue) }, "\(key) is outside the array of \(shape)")
        return zip(key, steps).reduce(0) { $0 + $1.0.intValue * $1.1 }
    }
    open subscript(index: Int) -> NSNumber { get { number(offset(index)) } set { put(newValue.doubleValue, offset(index)) } }
    open subscript(key: [NSNumber]) -> NSNumber { get { number(offset(key)) } set { put(newValue.doubleValue, offset(key)) } }
    open func withUnsafeBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { try body(UnsafeRawBufferPointer(start: dataPointer, count: extent)) }
    open func withUnsafeMutableBytes<R>(_ body: (UnsafeMutableRawBufferPointer, [Int]) throws -> R) rethrows -> R { try body(UnsafeMutableRawBufferPointer(start: dataPointer, count: extent), steps) }
    private var extent: Int { (zip(shape, steps).reduce(1) { $0 + ($1.0.intValue - 1) * $1.1 }) * dataType.size }
    open override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? MLMultiArray, other.dataType == dataType, other.shape == shape else { return false }
        return (0..<count).allSatisfy { self[$0] == other[$0] }
    }
    open override var hash: Int { count }
    open override var description: String { "\(dataType) \(shape.map { "\($0)" }.joined(separator: " × ")) array" }
}

open class MLFeatureValue: NSObject, NSCopying, @unchecked Sendable {
    public let type: MLFeatureType
    private let value: Any?
    private init(_ type: MLFeatureType, _ value: Any?) { self.type = type; self.value = value }
    public convenience init(int64 value: Int64) { self.init(.int64, value) }
    public convenience init(double value: Double) { self.init(.double, value) }
    public convenience init(string value: String) { self.init(.string, value) }
    public convenience init(multiArray value: MLMultiArray) { self.init(.multiArray, value) }
    public convenience init(dictionary value: [AnyHashable: NSNumber]) throws { self.init(.dictionary, value) }
    public convenience init(undefined type: MLFeatureType) { self.init(type, nil) }
    open var isUndefined: Bool { value == nil }
    open var int64Value: Int64 { value as? Int64 ?? 0 }
    open var doubleValue: Double { value as? Double ?? 0 }
    open var stringValue: String { value as? String ?? "" }
    public convenience init(pixelBuffer value: CVPixelBuffer) { self.init(.image, value) }
    /// The picture stretched to the size that a model asks for
    public convenience init(cgImage: CGImage, pixelsWide w: Int, pixelsHigh h: Int, pixelFormatType: OSType, options: [ImageOption: Any]? = nil) throws {
        var b: CVPixelBuffer?, picture = cgImage
        guard CVPixelBufferCreate(nil, w, h, pixelFormatType, nil, &b) == 0, let b, b._simReadable else { throw MLModelError(.generic) }
        if let turn = options?[.cropAndScale] as? NSNumber, turn == 0 { let k = min(Double(cgImage.width) / Double(w), Double(cgImage.height) / Double(h)), size = CGSize(width: Double(w) * k, height: Double(h) * k); picture = cgImage.cropping(to: CGRect(x: (CGFloat(cgImage.width) - size.width) / 2, y: (CGFloat(cgImage.height) - size.height) / 2, width: size.width, height: size.height)) ?? cgImage }
        var bytes = [UInt8](repeating: 0, count: w * h * 4)
        bytes.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)?.draw(picture, in: CGRect(x: 0, y: 0, width: w, height: h)) }
        b._simFill(rgba: bytes, rowBytes: w * 4); self.init(.image, b)
    }
    public convenience init(imageAt url: URL, pixelsWide: Int, pixelsHigh: Int, pixelFormatType: OSType, options: [ImageOption: Any]? = nil) throws {
        guard let s = CGImageSourceCreateWithURL(url as NSURL, nil), let picture = CGImageSourceCreateImageAtIndex(s, 0, nil) else { throw MLModelError(.io) }
        try self.init(cgImage: picture, pixelsWide: pixelsWide, pixelsHigh: pixelsHigh, pixelFormatType: pixelFormatType, options: options)
    }
    public struct ImageOption: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let cropRect = Self(rawValue: "MLFeatureValueImageOptionCropRect"), cropAndScale = Self(rawValue: "MLFeatureValueImageOptionCropAndScale") }
    open var imageBufferValue: CVPixelBuffer? { value as? CVPixelBuffer }
    open var multiArrayValue: MLMultiArray? { value as? MLMultiArray }
    open var dictionaryValue: [AnyHashable: NSNumber] { value as? [AnyHashable: NSNumber] ?? [:] }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? MLFeatureValue, other.type == type, other.isUndefined == isUndefined else { return false }
        return other.int64Value == int64Value && other.doubleValue == doubleValue && other.stringValue == stringValue && other.multiArrayValue == multiArrayValue && other.imageBufferValue == imageBufferValue && other.dictionaryValue == dictionaryValue
    }
    open override var hash: Int { type.rawValue }
}

public protocol MLFeatureProvider {
    var featureNames: Set<String> { get }
    func featureValue(for featureName: String) -> MLFeatureValue?
}
open class MLDictionaryFeatureProvider: NSObject, MLFeatureProvider, @unchecked Sendable {
    public let dictionary: [String: MLFeatureValue]
    /// Takes feature values, and what one can be made of.
    public init(dictionary: [String: Any]) throws {
        self.dictionary = try dictionary.mapValues { value in
            switch value {
            case let value as MLFeatureValue: value
            case let value as String: MLFeatureValue(string: value)
            case let value as Double: MLFeatureValue(double: value)
            case let value as Float: MLFeatureValue(double: Double(value))
            case let value as any BinaryInteger: MLFeatureValue(int64: Int64(truncatingIfNeeded: value))
            case let value as NSNumber: ["f", "d"].contains(String(cString: value.objCType)) ? MLFeatureValue(double: value.doubleValue) : MLFeatureValue(int64: value.int64Value)
            case let value as MLMultiArray: MLFeatureValue(multiArray: value)
            case let value as CVPixelBuffer: MLFeatureValue(pixelBuffer: value)
            case let value as [AnyHashable: NSNumber]: try MLFeatureValue(dictionary: value)
            default: throw MLModelError(.featureType, "A \(Swift.type(of: value)) can't be a feature")
            }
        }
    }
    open var featureNames: Set<String> { Set(dictionary.keys) }
    open func featureValue(for featureName: String) -> MLFeatureValue? { dictionary[featureName] }
    open subscript(featureName: String) -> MLFeatureValue? { dictionary[featureName] }
}
public protocol MLBatchProvider {
    var count: Int { get }
    func features(at index: Int) -> any MLFeatureProvider
}
open class MLArrayBatchProvider: NSObject, MLBatchProvider, @unchecked Sendable {
    public let array: [any MLFeatureProvider]
    public init(array: [any MLFeatureProvider]) { self.array = array }
    open var count: Int { array.count }
    open func features(at index: Int) -> any MLFeatureProvider { array[index] }
}

// MARK: Models
open class MLFeatureDescription: NSObject, @unchecked Sendable {
    public let name: String, type: MLFeatureType, isOptional: Bool
    init(name: String, type: MLFeatureType, isOptional: Bool) { self.name = name; self.type = type; self.isOptional = isOptional }
}
open class MLModelDescription: NSObject, @unchecked Sendable {
    open var inputDescriptionsByName: [String: MLFeatureDescription] { [:] }
    open var outputDescriptionsByName: [String: MLFeatureDescription] { [:] }
    open var predictedFeatureName: String? { nil }
    open var predictedProbabilitiesName: String? { nil }
    open var classLabels: [Any]? { nil }
    open var metadata: [MLModelMetadataKey: Any] { [:] }
}
public struct MLModelMetadataKey: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let description = Self(rawValue: "MLModelDescriptionKey"), versionString = Self(rawValue: "MLModelVersionStringKey"), author = Self(rawValue: "MLModelAuthorKey")
    public static let license = Self(rawValue: "MLModelLicenseKey"), creatorDefinedKey = Self(rawValue: "MLModelCreatorDefinedKey")
}
open class MLModel: NSObject, @unchecked Sendable {
    public let configuration: MLModelConfiguration
    open var modelDescription: MLModelDescription { MLModelDescription() }
    private static func cannot(_ url: URL) -> MLModelError {
        FileManager.default.fileExists(atPath: url.path) ? MLModelError(.generic, "Core ML can't run \(url.lastPathComponent) on Linux") : MLModelError(.io, "There is no model at \(url.path)")
    }
    public init(contentsOf url: URL, configuration: MLModelConfiguration) throws { self.configuration = configuration; super.init(); throw Self.cannot(url) }
    public convenience init(contentsOf url: URL) throws { try self.init(contentsOf: url, configuration: MLModelConfiguration()) }
    open class func load(contentsOf url: URL, configuration: MLModelConfiguration = MLModelConfiguration()) async throws -> MLModel { try MLModel(contentsOf: url, configuration: configuration) }
    open class func load(contentsOf url: URL, configuration: MLModelConfiguration = MLModelConfiguration(), completionHandler handler: @escaping @Sendable (Result<MLModel, any Error>) -> Void) {
        DispatchQueue.global().async { handler(Result { try MLModel(contentsOf: url, configuration: configuration) }) }
    }
    open class func compileModel(at modelURL: URL) throws -> URL { throw cannot(modelURL) }
    open class func compileModel(at modelURL: URL) async throws -> URL { throw cannot(modelURL) }
    open func prediction(from input: any MLFeatureProvider) throws -> any MLFeatureProvider { throw MLModelError(.generic, "Core ML can't run on Linux") }
    open func prediction(from input: any MLFeatureProvider, options: MLPredictionOptions) throws -> any MLFeatureProvider { try prediction(from: input) }
    open func predictions(fromBatch batch: any MLBatchProvider) throws -> any MLBatchProvider { throw MLModelError(.generic, "Core ML can't run on Linux") }
}
