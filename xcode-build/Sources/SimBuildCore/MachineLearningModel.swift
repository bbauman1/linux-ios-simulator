import Foundation

/// A Core ML model file: what it takes and gives, and the Swift class that Xcode writes for it.
struct MachineLearningModel {
    enum Kind: Int { case int64 = 1, double, string, image, multiArray, dictionary, sequence, state }
    struct Feature { var name: String, kind: Kind, isOptional: Bool, textKeys: Bool }
    var inputs: [Feature] = [], outputs: [Feature] = []

    /// The model itself: a file, or a file inside a package.
    static func file(_ path: String) -> String { path.pathExtension == "mlpackage" ? path.appending(path: "Data/com.apple.CoreML/model.mlmodel") : path }
    /// Where the CoreML module looks for it in the app.
    static func destination(_ path: String) -> String { path.lastPathComponent.deletingPathExtension + ".mlmodelc/model.mlmodel" }

    init(_ path: String) throws {
        guard let data = FileManager.default.contents(atPath: Self.file(path)) else { throw SimBuildError("cannot read \(path)") }
        let about = try Fields([UInt8](data)[...]).first(2)
        func features(_ number: Int) throws -> [Feature] {
            try about.all(number).compactMap { bytes in
                let feature = try Fields(bytes), type = try feature.first(3)
                guard let kind = (1...8).first(where: { type.bytes[$0] != nil }).flatMap(Kind.init) else { return nil }
                return Feature(name: String(decoding: feature.all(1).last ?? [], as: UTF8.self), kind: kind, isOptional: (type.numbers[1000] ?? 0) != 0,
                               textKeys: try type.first(6).bytes[2] != nil)
            }
        }
        inputs = try features(1); outputs = try features(10)
    }

    /// The numbered fields of a protocol buffer.
    private struct Fields {
        var numbers: [Int: UInt64] = [:], bytes: [Int: [ArraySlice<UInt8>]] = [:]
        init(_ data: ArraySlice<UInt8>) throws {
            var rest = data
            func broken() -> SimBuildError { SimBuildError("not a Core ML model") }
            func whole() throws -> UInt64 {
                var value: UInt64 = 0, shift: UInt64 = 0
                while let byte = rest.popFirst(), shift < 64 {
                    value |= UInt64(byte & 127) << shift; shift += 7
                    if byte < 128 { return value }
                }
                throw broken()
            }
            while !rest.isEmpty {
                let tag = try whole(), field = Int(truncatingIfNeeded: tag >> 3)
                switch tag & 7 {
                case 0: numbers[field] = try whole()
                case 1: rest = rest.dropFirst(8)
                case 5: rest = rest.dropFirst(4)
                case 2:
                    let count = try whole()
                    guard count <= UInt64(rest.count) else { throw broken() }
                    bytes[field, default: []].append(rest.prefix(Int(count))); rest = rest.dropFirst(Int(count))
                default: throw broken()
                }
            }
        }
        func all(_ field: Int) -> [ArraySlice<UInt8>] { bytes[field] ?? [] }
        func first(_ field: Int) throws -> Fields { try Fields(all(field).last ?? []) }
    }

    static func identifier(_ name: String) -> String {
        let text = String(name.map { $0.isLetter || $0.isNumber || $0 == "_" ? $0 : "_" })
        return text.first?.isNumber ?? true ? "_" + text : text
    }

    private static let keywords = Set("""
        auto break case char const continue default do double else enum extern float for goto if inline int long register restrict
        return short signed sizeof static struct switch typedef union unsigned void volatile while as associatedtype catch class
        defer deinit extension fallthrough false fileprivate func guard import in init inout internal is let nil open
        operator private protocol public repeat rethrows self subscript super throw throws true try typealias var where
        """.split { $0 == " " || $0 == "\n" }.map(String.init))
    /// Xcode puts an underscore after words that Swift or C keep for themselves.
    static func property(_ name: String) -> String { let text = identifier(name); return keywords.contains(text) ? text + "_" : text }

    private func type(_ f: Feature) -> String {
        let base = switch f.kind {
        case .int64: "Int64"
        case .double: "Double"
        case .string: "String"
        case .multiArray: "MLMultiArray"
        case .dictionary: f.textKeys ? "[String: Double]" : "[Int64: Double]"
        // There is no CVPixelBuffer on Linux, and models with pictures don't run there.
        case .image, .sequence, .state: "Any"
        }
        return base + (f.isOptional ? "?" : "")
    }
    private func pack(_ f: Feature, _ value: String) -> String {
        switch f.kind {
        case .int64: "MLFeatureValue(int64: \(value))"
        case .double: "MLFeatureValue(double: \(value))"
        case .string: "MLFeatureValue(string: \(value))"
        case .multiArray: "MLFeatureValue(multiArray: \(value))"
        case .dictionary: "try! MLFeatureValue(dictionary: \(value) as [AnyHashable: NSNumber])"
        case .image: "MLFeatureValue(undefined: .image)"
        case .sequence: "MLFeatureValue(undefined: .sequence)"
        case .state: "MLFeatureValue(undefined: .state)"
        }
    }
    private func unpack(_ f: Feature) -> String {
        let value = "provider.featureValue(for: \(swiftLiteral(f.name)))"
        return switch f.kind {
        case .int64: value + "!.int64Value"
        case .double: value + "!.doubleValue"
        case .string: value + "!.stringValue"
        case .multiArray: value + "!.multiArrayValue!"
        case .dictionary: "\(value)!.dictionaryValue.reduce(into: [:]) { $0[$1.key as! \(f.textKeys ? "String" : "Int64")] = $1.value.doubleValue }"
        case .image, .sequence, .state: value + "!"
        }
    }

    func swiftSource(name: String, isPackage: Bool) -> String {
        let model = Self.identifier(name), names = inputs.map { "`\(Self.property($0.name))`" }
        let parameters = zip(inputs, names).map { "\($1): \(type($0))" + ($0.isOptional ? " = nil" : "") }.joined(separator: ", ")
        let given = names.map { "\($0): \($0)" }.joined(separator: ", ")
        let bundle = isPackage ? "Bundle.module" : "Bundle(for: self)"
        let values = zip(inputs, names).map { f, n in
            "        if featureName == \(swiftLiteral(f.name)) { " + (f.isOptional ? "return \(n).map { \(pack(f, "$0")) }" : "return \(pack(f, n))") + " }\n"
        }.joined()
        let predict = inputs.isEmpty ? "" : """

            func prediction(\(parameters)) throws -> \(model)Output { try prediction(input: \(model)Input(\(given))) }

        """
        return """
        // Generated by simbuild from \(name), as Xcode does.
        import CoreML
        import Foundation

        class \(model)Input: MLFeatureProvider {
        \(zip(inputs, names).map { "    var \($1): \(type($0))\n" }.joined())
            var featureNames: Set<String> { [\(inputs.map { swiftLiteral($0.name) }.joined(separator: ", "))] }
            func featureValue(for featureName: String) -> MLFeatureValue? {
        \(values)        return nil
            }
            init(\(parameters)) {
        \(names.map { "        self.\($0) = \($0)\n" }.joined())    }
        }

        class \(model)Output: MLFeatureProvider {
            private let provider: any MLFeatureProvider
        \(outputs.map { "    var `\(Self.property($0.name))`: \($0.kind == .image ? "Any" : type($0)) { \(unpack($0)) }\n" }.joined())
            var featureNames: Set<String> { provider.featureNames }
            func featureValue(for featureName: String) -> MLFeatureValue? { provider.featureValue(for: featureName) }
            init(features: any MLFeatureProvider) { provider = features }
        }

        class \(model): @unchecked Sendable {
            let model: MLModel

            class var urlOfModelInThisBundle: URL {
                \(bundle).url(forResource: \(swiftLiteral(name)), withExtension: "mlmodelc") ?? \(bundle).bundleURL.appendingPathComponent(\(swiftLiteral(name + ".mlmodelc")))
            }
            init(model: MLModel) { self.model = model }
            @available(*, deprecated, message: "Use init(configuration:) instead and handle errors appropriately.")
            convenience init() { try! self.init(contentsOf: type(of: self).urlOfModelInThisBundle) }
            convenience init(configuration: MLModelConfiguration = MLModelConfiguration()) throws {
                try self.init(contentsOf: type(of: self).urlOfModelInThisBundle, configuration: configuration)
            }
            convenience init(contentsOf modelURL: URL) throws { try self.init(model: MLModel(contentsOf: modelURL)) }
            convenience init(contentsOf modelURL: URL, configuration: MLModelConfiguration) throws {
                try self.init(model: MLModel(contentsOf: modelURL, configuration: configuration))
            }
            class func load(configuration: MLModelConfiguration = MLModelConfiguration(), completionHandler handler: @escaping @Sendable (Swift.Result<\(model), any Error>) -> Void) {
                load(contentsOf: urlOfModelInThisBundle, configuration: configuration, completionHandler: handler)
            }
            class func load(configuration: MLModelConfiguration = MLModelConfiguration()) async throws -> \(model) {
                try await load(contentsOf: urlOfModelInThisBundle, configuration: configuration)
            }
            class func load(contentsOf modelURL: URL, configuration: MLModelConfiguration = MLModelConfiguration(), completionHandler handler: @escaping @Sendable (Swift.Result<\(model), any Error>) -> Void) {
                MLModel.load(contentsOf: modelURL, configuration: configuration) { handler($0.map(\(model).init(model:))) }
            }
            class func load(contentsOf modelURL: URL, configuration: MLModelConfiguration = MLModelConfiguration()) async throws -> \(model) {
                \(model)(model: try await MLModel.load(contentsOf: modelURL, configuration: configuration))
            }

            func prediction(input: \(model)Input) throws -> \(model)Output { try prediction(input: input, options: MLPredictionOptions()) }
            func prediction(input: \(model)Input, options: MLPredictionOptions) throws -> \(model)Output {
                \(model)Output(features: try model.prediction(from: input, options: options))
            }
            func prediction(input: \(model)Input, options: MLPredictionOptions = MLPredictionOptions()) async throws -> \(model)Output {
                \(model)Output(features: try await model.prediction(from: input, options: options))
            }
        \(predict)
            func predictions(inputs: [\(model)Input], options: MLPredictionOptions = MLPredictionOptions()) throws -> [\(model)Output] {
                let results = try model.predictions(from: MLArrayBatchProvider(array: inputs), options: options)
                return (0..<results.count).map { \(model)Output(features: results.features(at: $0)) }
            }
        }

        """
    }
}
