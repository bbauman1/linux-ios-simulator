import Foundation

/// Words or whole numbers in a row, of any length
open class MLSequence: NSObject, NSSecureCoding, @unchecked Sendable {
    public let type: MLFeatureType, stringValues: [String], int64Values: [NSNumber]
    private init(_ type: MLFeatureType, _ texts: [String], _ whole: [NSNumber]) { self.type = type; stringValues = texts; int64Values = whole }
    public convenience init(strings: [String]) { self.init(.string, strings, []) }
    public convenience init(int64s: [NSNumber]) { self.init(.int64, [], int64s) }
    public convenience init(stringArray: [String]) { self.init(strings: stringArray) }
    public convenience init(int64Array: [NSNumber]) { self.init(int64s: int64Array) }
    public convenience init(empty type: MLFeatureType) { self.init(type, [], []) }
    public static var supportsSecureCoding: Bool { true }
    public required convenience init?(coder: NSCoder) {
        guard let type = MLFeatureType(rawValue: coder.decodeInteger(forKey: "type")) else { return nil }
        self.init(type, (coder.decodeObject(of: [NSArray.self, NSString.self], forKey: "strings") as? [String]) ?? [], (coder.decodeObject(of: [NSArray.self, NSNumber.self], forKey: "int64s") as? [NSNumber]) ?? [])
    }
    open func encode(with coder: NSCoder) { coder.encode(type.rawValue, forKey: "type"); coder.encode(stringValues as NSArray, forKey: "strings"); coder.encode(int64Values as NSArray, forKey: "int64s") }
    open override func isEqual(_ object: Any?) -> Bool { guard let other = object as? MLSequence else { return false }; return other.type == type && other.stringValues == stringValues && other.int64Values == int64Values }
    open override var hash: Int { var h = Hasher(); h.combine(stringValues); h.combine(int64Values); return h.finalize() }
    open override var description: String { type == .string ? "\(stringValues)" : "\(int64Values)" }
}
extension MLFeatureValue {
    public convenience init(_ value: MLSendableFeatureValue) { self.init(copyOf: value.value) }
}

/// A feature value that can go to another task
public struct MLSendableFeatureValue: Equatable, CustomDebugStringConvertible, @unchecked Sendable {
    let value: MLFeatureValue
    public init?(_ value: MLFeatureValue) { if value.type == .image || value.type == .state || value.type == .invalid { return nil }; self.value = value }
    public init(undefined type: MLFeatureType) { value = MLFeatureValue(undefined: type) }
    public init(_ value: Int) { self.value = MLFeatureValue(int64: Int64(value)) }
    public init(_ value: Float16) { self.value = MLFeatureValue(double: Double(value)) }
    public init(_ value: Float) { self.value = MLFeatureValue(double: Double(value)) }
    public init(_ value: Double) { self.value = MLFeatureValue(double: value) }
    public init(_ value: String) { self.value = MLFeatureValue(string: value) }
    public init(_ value: [Int]) { self.value = MLFeatureValue(sequence: MLSequence(int64s: value.map { NSNumber(value: $0) })) }
    public init(_ value: [String]) { self.value = MLFeatureValue(sequence: MLSequence(strings: value)) }
    public init(_ value: [Int: Double]) { self.value = try! MLFeatureValue(dictionary: Dictionary(uniqueKeysWithValues: value.map { (AnyHashable(Int64($0)), NSNumber(value: $1)) })) }
    public init(_ value: [String: Double]) { self.value = try! MLFeatureValue(dictionary: value.mapValues { NSNumber(value: $0) }) }
    public init<Scalar>(_ value: MLShapedArray<Scalar>) where Scalar: MLShapedArrayScalar { self.value = MLFeatureValue(shapedArray: value) }

    public var type: MLFeatureType { value.type }
    public var isUndefined: Bool { value.isUndefined }
    public var isShapedArray: Bool { type == .multiArray }
    public var isScalar: Bool { [.int64, .double, .string].contains(type) }
    private func known<T>(_ kind: MLFeatureType, _ v: @autoclosure () -> T) -> T? { type == kind && !isUndefined ? v() : nil }
    public var integerValue: Int? { known(.int64, Int(value.int64Value)) }
    public var doubleValue: Double? { known(.double, value.doubleValue) }
    public var floatValue: Float? { known(.double, Float(value.doubleValue)) }
    public var float16Value: Float16? { known(.double, Float16(value.doubleValue)) }
    public var stringValue: String? { known(.string, value.stringValue) }
    public var stringArrayValue: [String]? { value.sequenceValue.flatMap { $0.type == .string ? $0.stringValues : nil } }
    public var stringDictionaryValue: [String: Double]? { known(.dictionary, value.dictionaryValue)?.reduce(into: [:] as [String: Double]?) { all, one in if let key = one.key as? String { all?[key] = one.value.doubleValue } else { all = nil } } }
    public var integerDictionaryValue: [Int: Double]? { known(.dictionary, value.dictionaryValue)?.reduce(into: [:] as [Int: Double]?) { all, one in if let key = one.key.base as? NSNumber { all?[key.intValue] = one.value.doubleValue } else { all = nil } } }
    public func shapedArrayValue<Scalar>(of type: Scalar.Type) -> MLShapedArray<Scalar>? where Scalar: MLShapedArrayScalar { value.shapedArrayValue(of: type) }
    public var debugDescription: String { "\(value)" }
    public static func == (a: Self, b: Self) -> Bool { a.value == b.value }
}

/// A model that is still on disk, or only in memory
open class MLModelAsset: NSObject, @unchecked Sendable {
    private let make: (String?) throws -> Runner
    private init(_ make: @escaping (String?) throws -> Runner) { self.make = make }
    public convenience init(specification: Data) throws { try self.init(specification: specification, blobMapping: [:]) }
    /// `blobMapping` has the files of weights by the paths that the model names, such as `weights/weight.bin`.
    public convenience init(specification: Data, blobMapping: [URL: Data]) throws {
        let all = blobMapping.map { ($0.key.path, $0.value) }, model = try Message([UInt8](specification)[...])
        self.init { function in
            try Runner(model, weights: { path in
                guard let data = all.first(where: { $0.0 == path || $0.0.hasSuffix("/" + path) })?.1 else { throw MLModelError(.io, "The model's weights, \(path), are missing") }; return data
            }, function: function)
        }
    }
    public convenience init(url: URL) throws {
        guard FileManager.default.fileExists(atPath: url.path) else { throw MLModelError(.io, "There is no model at \(url.path)") }; self.init { try MLModel.runner(url, $0) }
    }
    public convenience init(URL url: URL) throws { try self.init(url: url) }

    func runner(_ function: String?) throws -> Runner { try make(function) }
    open var functionNames: [String] { get async throws { try runner(nil).functions } }
    open func functionNames(completionHandler: @escaping ([String]?, (any Error)?) -> Void) { answer(completionHandler) { try $0.runner(nil).functions } }
    open var modelDescription: MLModelDescription { get async throws { MLModelDescription(try runner(nil)) } }
    open func modelDescription(completionHandler: @escaping (MLModelDescription?, (any Error)?) -> Void) { answer(completionHandler) { MLModelDescription(try $0.runner(nil)) } }
    open func modelDescription(ofFunctionNamed name: String) async throws -> MLModelDescription { MLModelDescription(try runner(name)) }
    open func modelDescription(ofFunctionNamed name: String, completionHandler: @escaping (MLModelDescription?, (any Error)?) -> Void) { answer(completionHandler) { MLModelDescription(try $0.runner(name)) } }
    fileprivate func answer<T>(_ handler: @escaping (T?, (any Error)?) -> Void, _ body: @escaping @Sendable (MLModelAsset) throws -> T) {
        nonisolated(unsafe) let handler = handler
        DispatchQueue.global().async { do { handler(try body(self), nil) } catch { handler(nil, error) } }
    }
}
extension MLModel {
    public class func load(_ asset: MLModelAsset, configuration: MLModelConfiguration) async throws -> MLModel { MLModel(try asset.runner(configuration.functionName), configuration) }
    public class func load(_ asset: MLModelAsset, configuration: MLModelConfiguration, completionHandler: @escaping (MLModel?, (any Error)?) -> Void) {
        asset.answer(completionHandler) { MLModel(try $0.runner(configuration.functionName), configuration) }
    }
}
