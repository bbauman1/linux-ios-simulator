@_exported import CoreVideo
@_exported import Foundation
import ImageIO
import VideoToolbox

// The names of Core ML. Regressions, trees and pipelines of them run (Spec.swift), and neural networks (Networks.swift).

public let MLModelErrorDomain = "com.apple.CoreML"
public struct MLModelError: CustomNSError, LocalizedError, Hashable, Sendable {
    public enum Code: Int, Sendable { case generic = 0, featureType = 1, io = 3, customLayer = 4, customModel = 5, update = 6, parameters = 7, modelDecryptionKeyFetch = 8, modelDecryption = 9, modelCollection = 10, predictionCancelled = 11 }
    public let code: Code
    let text: String
    public init(_ code: Code) { self.init(code, "Error \(code.rawValue)") }
    init(_ code: Code, _ text: String) { self.code = code; self.text = text }
    public static var errorDomain: String { MLModelErrorDomain }
    public var errorCode: Int { code.rawValue }
    public var errorUserInfo: [String: Any] { [NSLocalizedDescriptionKey: text] }
    public var errorDescription: String? { text }
    public static var generic: Code { .generic }
    public static var featureType: Code { .featureType }
    public static var io: Code { .io }
}

public enum MLComputeUnits: Int, Sendable { case cpuOnly, cpuAndGPU, all, cpuAndNeuralEngine }
open class MLModelConfiguration: NSObject, NSCopying, @unchecked Sendable {
    open var computeUnits = MLComputeUnits.all, allowLowPrecisionAccumulationOnGPU = false, modelDisplayName: String?, functionName: String?, parameters: [MLParameterKey: Any]?, preferredMetalDevice: (any MTLDevice)?, optimizationHints = MLOptimizationHints()
    open func copy(with zone: NSZone? = nil) -> Any {
        let new = MLModelConfiguration()
        new.computeUnits = computeUnits; new.allowLowPrecisionAccumulationOnGPU = allowLowPrecisionAccumulationOnGPU; new.modelDisplayName = modelDisplayName; new.functionName = functionName; new.parameters = parameters; new.preferredMetalDevice = preferredMetalDevice; new.optimizationHints = optimizationHints
        return new
    }
}
open class MLPredictionOptions: NSObject, @unchecked Sendable { open var usesCPUOnly = false, outputBackings: [String: Any] = [:] }

// MARK: Values
public enum MLFeatureType: Int, Sendable { case invalid, int64, double, string, image, multiArray, dictionary, sequence, state }
public enum MLMultiArrayDataType: Int, Sendable {
    case double = 65600, float32 = 65568, float16 = 65552, int32 = 131104, int8 = 131080
    public static var float: Self { .float32 }
    public static var float64: Self { .double }
    var size: Int { switch self { case .double: 8; case .float32, .int32: 4; case .float16: 2; case .int8: 1 } }
}

/// Numbers in rows, columns and more. The last dimension is the one whose numbers stand side by side.
open class MLMultiArray: NSObject, NSSecureCoding, @unchecked Sendable {
    public let dataPointer: UnsafeMutableRawPointer, dataType: MLMultiArrayDataType, shape: [NSNumber], strides: [NSNumber]
    private let steps: [Int], free: () -> Void
    var picture: CVPixelBuffer?
    public var count: Int { shape.reduce(1) { $0 * $1.intValue } }

    /// Holds no numbers.
    public override init() {
        shape = [0]; dataType = .double; strides = [1]; steps = [1]
        let pointer = UnsafeMutableRawPointer.allocate(byteCount: 8, alignment: 16); dataPointer = pointer; free = { pointer.deallocate() }
    }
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
    /// Arrays put one behind the other along one dimension. Their other dimensions have to be the same.
    public convenience init(concatenating arrays: [MLMultiArray], axis: Int, dataType: MLMultiArrayDataType) {
        precondition(!arrays.isEmpty, "There are no arrays to put together")
        let first = arrays[0].shape.map(\.intValue), axis = axis < 0 ? axis + first.count : axis
        precondition(first.indices.contains(axis), "There is no dimension \(axis) in \(first)")
        for a in arrays { precondition(a.shape.count == first.count && a.shape.indices.allSatisfy { $0 == axis || a.shape[$0].intValue == first[$0] }, "\(a.shape) doesn't fit \(first) along dimension \(axis)") }
        var whole = first; whole[axis] = arrays.reduce(0) { $0 + $1.shape[axis].intValue }
        try! self.init(shape: whole.map { NSNumber(value: $0) }, dataType: dataType)
        // Everything after the dimension is one block, and there are as many rounds as numbers before it.
        let rounds = first[..<axis].reduce(1, *), after = first[(axis + 1)...].reduce(1, *); var at = 0
        for round in 0..<rounds {
            for a in arrays {
                let block = a.shape[axis].intValue * after
                for i in 0..<block { put(a.number(a.offset(round * block + i)).doubleValue, at); at += 1 }
            }
        }
    }
    deinit { free() }

    // Archives hold the numbers side by side, whatever the strides were.
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) {
        let plain = (try? MLMultiArray(shape: shape, dataType: dataType)) ?? MLMultiArray()
        for i in 0..<count where !shape.contains(0) { plain.put(number(offset(i)).doubleValue, plain.offset(i)) }
        coder.encode(shape.map(\.stringValue).joined(separator: ",") as NSString, forKey: "shape"); coder.encode(dataType.rawValue, forKey: "dataType")
        coder.encode(NSData(bytes: plain.dataPointer, length: count * dataType.size), forKey: "data")
    }
    public required convenience init?(coder: NSCoder) {
        guard let text = coder.decodeObject(of: NSString.self, forKey: "shape") as String?, let type = MLMultiArrayDataType(rawValue: coder.decodeInteger(forKey: "dataType")),
              let data = coder.decodeObject(of: NSData.self, forKey: "data") as Data? else { return nil }
        let shape = text.split(separator: ",").compactMap { Int($0) }
        guard let size = shape.reduce(type.size as Int?, { n, m in n.flatMap { m < 0 || $0.multipliedReportingOverflow(by: m).overflow ? nil : $0 * m } }), data.count == size else { return nil }
        if size == 0 { self.init(); return }
        do { try self.init(shape: shape.map { NSNumber(value: $0) }, dataType: type) } catch { return nil }
        data.withUnsafeBytes { dataPointer.copyMemory(from: $0.baseAddress!, byteCount: size) }
    }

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
    public convenience init(sequence value: MLSequence) { self.init(.sequence, value) }
    convenience init(copyOf other: MLFeatureValue) { self.init(other.type, other.value) }
    open var isUndefined: Bool { value == nil }
    open var int64Value: Int64 { value as? Int64 ?? 0 }
    open var doubleValue: Double { value as? Double ?? 0 }
    open var stringValue: String { value as? String ?? "" }
    public convenience init(pixelBuffer value: CVPixelBuffer) { self.init(.image, value) }
    /// The picture stretched to the size that a model asks for
    public convenience init(cgImage: CGImage, pixelsWide w: Int, pixelsHigh h: Int, pixelFormatType: OSType, options: [ImageOption: Any]? = nil) throws {
        var b: CVPixelBuffer?, picture = cgImage
        guard CVPixelBufferCreate(nil, w, h, pixelFormatType == 0 ? kCVPixelFormatType_32BGRA : pixelFormatType, nil, &b) == 0, let b, b._simReadable else { throw MLModelError(.generic) }
        if let turn = options?[.cropAndScale] as? NSNumber, turn == 0 { let k = min(Double(cgImage.width) / Double(w), Double(cgImage.height) / Double(h)), size = CGSize(width: Double(w) * k, height: Double(h) * k); picture = cgImage.cropping(to: CGRect(x: (CGFloat(cgImage.width) - size.width) / 2, y: (CGFloat(cgImage.height) - size.height) / 2, width: size.width, height: size.height)) ?? cgImage }
        var bytes = [UInt8](repeating: 0, count: w * h * 4)
        bytes.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)?.draw(picture, in: CGRect(x: 0, y: 0, width: w, height: h)) }
        b._simFill(rgba: bytes, rowBytes: w * 4); self.init(.image, b)
    }
    public convenience init(imageAt url: URL, pixelsWide: Int, pixelsHigh: Int, pixelFormatType: OSType, options: [ImageOption: Any]? = nil) throws {
        guard let s = CGImageSourceCreateWithURL(url as NSURL, nil), let picture = CGImageSourceCreateImageAtIndex(s, 0, nil) else { throw MLModelError(.io) }
        try self.init(cgImage: picture, pixelsWide: pixelsWide, pixelsHigh: pixelsHigh, pixelFormatType: pixelFormatType, options: options)
    }
    public convenience init(cgImage: CGImage, constraint: MLImageConstraint, options: [ImageOption: Any]? = nil) throws {
        try self.init(cgImage: cgImage, pixelsWide: constraint.pixelsWide, pixelsHigh: constraint.pixelsHigh, pixelFormatType: constraint.pixelFormatType, options: options)
    }
    public convenience init(cgImage: CGImage, orientation: CGImagePropertyOrientation, constraint: MLImageConstraint, options: [ImageOption: Any]? = nil) throws {
        try self.init(cgImage: Self.upright(cgImage, orientation), constraint: constraint, options: options)
    }
    public convenience init(cgImage: CGImage, orientation: CGImagePropertyOrientation, pixelsWide: Int, pixelsHigh: Int, pixelFormatType: OSType, options: [ImageOption: Any]? = nil) throws {
        try self.init(cgImage: Self.upright(cgImage, orientation), pixelsWide: pixelsWide, pixelsHigh: pixelsHigh, pixelFormatType: pixelFormatType, options: options)
    }
    public convenience init(imageAt url: URL, constraint: MLImageConstraint, options: [ImageOption: Any]? = nil) throws {
        try self.init(imageAt: url, pixelsWide: constraint.pixelsWide, pixelsHigh: constraint.pixelsHigh, pixelFormatType: constraint.pixelFormatType, options: options)
    }
    public convenience init(imageAt url: URL, orientation: CGImagePropertyOrientation, constraint: MLImageConstraint, options: [ImageOption: Any]? = nil) throws {
        try self.init(imageAt: url, orientation: orientation, pixelsWide: constraint.pixelsWide, pixelsHigh: constraint.pixelsHigh, pixelFormatType: constraint.pixelFormatType, options: options)
    }
    public convenience init(imageAt url: URL, orientation: CGImagePropertyOrientation, pixelsWide: Int, pixelsHigh: Int, pixelFormatType: OSType, options: [ImageOption: Any]? = nil) throws {
        guard let s = CGImageSourceCreateWithURL(url as NSURL, nil), let picture = CGImageSourceCreateImageAtIndex(s, 0, nil) else { throw MLModelError(.io) }
        try self.init(cgImage: Self.upright(picture, orientation), pixelsWide: pixelsWide, pixelsHigh: pixelsHigh, pixelFormatType: pixelFormatType, options: options)
    }
    /// The picture as a person sees it, from pixels that lie the way a camera wrote them
    private static func upright(_ picture: CGImage, _ way: CGImagePropertyOrientation) -> CGImage {
        let w = CGFloat(picture.width), h = CGFloat(picture.height), isTurned = way.rawValue > 4, size = isTurned ? CGSize(width: h, height: w) : CGSize(width: w, height: h)
        guard way != .up, let space = CGColorSpace(name: CGColorSpace.sRGB),
            let c = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return picture }
        c.concatenate(way._upright(picture.width, picture.height))
        c.draw(picture, in: CGRect(x: 0, y: 0, width: w, height: h)); return c.makeImage() ?? picture
    }
    public struct ImageOption: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let cropRect = Self(rawValue: "MLFeatureValueImageOptionCropRect"), cropAndScale = Self(rawValue: "MLFeatureValueImageOptionCropAndScale") }
    open var imageBufferValue: CVPixelBuffer? { value as? CVPixelBuffer }
    open var sequenceValue: MLSequence? { value as? MLSequence }
    open var multiArrayValue: MLMultiArray? { value as? MLMultiArray }
    open var dictionaryValue: [AnyHashable: NSNumber] { value as? [AnyHashable: NSNumber] ?? [:] }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? MLFeatureValue, other.type == type, other.isUndefined == isUndefined else { return false }
        return other.int64Value == int64Value && other.doubleValue == doubleValue && other.stringValue == stringValue && other.multiArrayValue == multiArrayValue && other.imageBufferValue == imageBufferValue && other.dictionaryValue == dictionaryValue && other.sequenceValue == sequenceValue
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
            case let value as MLSequence: MLFeatureValue(sequence: value)
            case let value as [String]: MLFeatureValue(sequence: MLSequence(strings: value))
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
    var rule: Message?
    init(name: String, type: MLFeatureType, isOptional: Bool) { self.name = name; self.type = type; self.isOptional = isOptional }
}
open class MLModelDescription: NSObject, @unchecked Sendable {
    let runner: Runner?, source: [UInt8]?
    init(_ runner: Runner?, _ source: [UInt8]? = nil) { self.runner = runner; self.source = source }
    private func named(_ all: [MLFeatureDescription]?) -> [String: MLFeatureDescription] { Dictionary((all ?? []).map { ($0.name, $0) }) { $1 } }
    open var inputDescriptionsByName: [String: MLFeatureDescription] { named(runner?.inputs) }
    open var outputDescriptionsByName: [String: MLFeatureDescription] { named(runner?.outputs) }
    open var stateDescriptionsByName: [String: MLFeatureDescription] { named(runner?.states) }
    open var predictedFeatureName: String? { runner.flatMap { $0.predicted.isEmpty ? nil : $0.predicted } }
    open var predictedProbabilitiesName: String? { runner.flatMap { $0.probabilities.isEmpty ? nil : $0.probabilities } }
    open var classLabels: [Any]? { runner?.labels }
    open var metadata: [MLModelMetadataKey: Any] {
        guard let m = runner?.metadata else { return [:] }
        let own = Dictionary((try? m.messages(100).map { ($0.text(1), $0.text(2)) }) ?? []) { $1 }
        return [.description: m.text(1), .versionString: m.text(2), .author: m.text(3), .license: m.text(4), .creatorDefinedKey: own]
    }
}
public struct MLModelMetadataKey: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let description = Self(rawValue: "MLModelDescriptionKey"), versionString = Self(rawValue: "MLModelVersionStringKey"), author = Self(rawValue: "MLModelAuthorKey")
    public static let license = Self(rawValue: "MLModelLicenseKey"), creatorDefinedKey = Self(rawValue: "MLModelCreatorDefinedKey")
}
open class MLModel: NSObject, @unchecked Sendable {
    public let configuration: MLModelConfiguration
    let runner: Runner
    /// The file, if it is one that says more than how to run the model
    let source: [UInt8]?
    open var modelDescription: MLModelDescription { MLModelDescription(runner, source) }

    /// `url` is a compiled model. Here that is a folder with the model file as it was, or what Xcode has made of an ML Program.
    public init(contentsOf url: URL, configuration: MLModelConfiguration) throws {
        _ = Self.filter
        self.configuration = configuration
        if let data = Self.specification(in: url), case let bytes = try applied(configuration.parameters ?? [:], to: [UInt8](data)) {
            let m = try Message(bytes[...]); source = m.has(502) ? nil : bytes; runner = try Runner(m, weights: weights(in: url), function: configuration.functionName)
        } else { source = nil; runner = try Self.runner(url, configuration.functionName) }
    }
    static func runner(_ url: URL, _ function: String?) throws -> Runner {
        if let data = specification(in: url) { return try Runner(Message([UInt8](data)[...]), weights: weights(in: url), function: function) }
        guard FileManager.default.fileExists(atPath: url.path) else { throw MLModelError(.io, "There is no model at \(url.path)") }
        guard let model = Finished(url) else { throw MLModelError(.generic, "\(url.lastPathComponent) is not a compiled model") }
        guard let text = try? Data(contentsOf: url.appendingPathComponent("model.mil")) else { throw MLModelError(.generic, "\(url.lastPathComponent) was compiled on a Mac. On Linux, such models run if they are ML Programs; for others, use the .mlmodel file") }
        return try Runner(model.about, weights: weights(in: url), function: function, code: model.code(text, weights(in: url)))
    }
    init(_ runner: Runner, _ configuration: MLModelConfiguration, _ source: [UInt8]? = nil) { self.runner = runner; self.configuration = configuration; self.source = source }
    public convenience init(contentsOf url: URL) throws { try self.init(contentsOf: url, configuration: MLModelConfiguration()) }
    open class func load(contentsOf url: URL, configuration: MLModelConfiguration = MLModelConfiguration()) async throws -> MLModel { try MLModel(contentsOf: url, configuration: configuration) }
    @preconcurrency open class func load(contentsOf url: URL, configuration: MLModelConfiguration = MLModelConfiguration(), completionHandler handler: @escaping @Sendable (Result<MLModel, any Error>) -> Void) {
        DispatchQueue.global().async { handler(Result { try MLModel(contentsOf: url, configuration: configuration) }) }
    }

    static let file = "model.mlmodel"
    static func specification(in url: URL) -> Data? { try? Data(contentsOf: url.appendingPathComponent(file)) }
    private static func compile(_ url: URL) throws -> URL {
        let files = FileManager.default, isPackage = url.pathExtension == "mlpackage", inside = isPackage ? try root(of: url) : url
        guard files.fileExists(atPath: url.path) else { throw MLModelError(.io, "There is no model at \(url.path)") }
        let folder = files.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathComponent(url.deletingPathExtension().lastPathComponent + ".mlmodelc")
        let data = try Data(contentsOf: inside)
        _ = try Message([UInt8](data)[...])
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        try data.write(to: folder.appendingPathComponent(file))
        let weights = inside.deletingLastPathComponent().appendingPathComponent("weights")
        if isPackage, files.fileExists(atPath: weights.path) { try files.copyItem(at: weights, to: folder.appendingPathComponent("weights")) }
        return folder
    }
    /// The model file in a package, which Manifest.json names
    private static func root(of package: URL) throws -> URL {
        struct Manifest: Decodable { struct Item: Decodable { let path: String }; let itemInfoEntries: [String: Item], rootModelIdentifier: String }
        let data = package.appendingPathComponent("Data"), manifest = (try? Data(contentsOf: package.appendingPathComponent("Manifest.json"))).flatMap { try? JSONDecoder().decode(Manifest.self, from: $0) }
        return data.appendingPathComponent(manifest.flatMap { $0.itemInfoEntries[$0.rootModelIdentifier]?.path } ?? "com.apple.CoreML/model.mlmodel")
    }
    open class func compileModel(at modelURL: URL) throws -> URL { try compile(modelURL) }
    open class func compileModel(at modelURL: URL, completionHandler: @escaping (Result<URL, any Error>) -> Void) {
        nonisolated(unsafe) let handler = completionHandler; DispatchQueue.global().async { handler(Result { try compile(modelURL) }) }
    }
    open class func compileModel(at modelURL: URL) async throws -> URL { try compile(modelURL) }

    open func prediction(from input: any MLFeatureProvider) throws -> any MLFeatureProvider { try run(input, [:]) }
    func run(_ input: any MLFeatureProvider, _ memories: Runner.Memories) throws -> any MLFeatureProvider {
        var given: [String: MLFeatureValue] = [:]
        for wanted in runner.inputs {
            guard let value = input.featureValue(for: wanted.name) else {
                if wanted.isOptional { continue }
                throw MLModelError(.featureType, "The input has no \(wanted.name)")
            }
            // A whole number may stand for another one, as on Apple.
            given[wanted.name] = wanted.type == .double && value.type == .int64 ? MLFeatureValue(double: Double(value.int64Value)) : value
        }
        return try MLDictionaryFeatureProvider(dictionary: runner(given, memories))
    }
    open func prediction(from input: any MLFeatureProvider, options: MLPredictionOptions) throws -> any MLFeatureProvider { try prediction(from: input) }
    open func prediction(from input: any MLFeatureProvider, options: MLPredictionOptions = MLPredictionOptions()) async throws -> any MLFeatureProvider {
        let once: (any MLFeatureProvider) throws -> any MLFeatureProvider = prediction(from:); return try once(input)
    }
    open func predictions(fromBatch batch: any MLBatchProvider) throws -> any MLBatchProvider {
        MLArrayBatchProvider(array: try (0..<batch.count).map { try prediction(from: batch.features(at: $0)) })
    }
    open func predictions(from batch: any MLBatchProvider, options: MLPredictionOptions) throws -> any MLBatchProvider { try predictions(fromBatch: batch) }
}
