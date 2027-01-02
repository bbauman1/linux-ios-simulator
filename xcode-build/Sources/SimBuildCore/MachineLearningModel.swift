import Foundation

/// A Core ML model file: what it takes and gives, and the Swift class that Xcode writes for it.
struct MachineLearningModel {
    enum Kind: Int { case int64 = 1, double, string, image, multiArray, dictionary, sequence, state }
    /// `numbers` is the Swift type in an array. `picture` has the width, the height and the pixel format of pictures.
    struct Feature { var name: String, kind: Kind, isOptional: Bool, textKeys: Bool, numbers = "Float", picture = (wide: 0, high: 0, format: "") }
    var inputs: [Feature] = [], outputs: [Feature] = [], hasState = false
    /// What a model that can learn on the device is given for it
    var training: [Feature] = []

    /// Other forms in which an app can give pictures and arrays
    fileprivate enum Kindred: CaseIterable { case drawn, file, shaped; var feature: Kind { self == .shaped ? .multiArray : .image } }

    /// The model itself: a file, or a file inside a package.
    static func file(_ path: String) -> String {
        guard path.pathExtension == "mlpackage" else { return path }
        struct Manifest: Decodable { struct Item: Decodable { var path: String }; var itemInfoEntries: [String: Item], rootModelIdentifier: String }
        let root = FileManager.default.contents(atPath: path.appending(path: "Manifest.json")).flatMap { try? JSONDecoder().decode(Manifest.self, from: $0) }.flatMap { $0.itemInfoEntries[$0.rootModelIdentifier]?.path }
        return path.appending(path: "Data/" + (root ?? "com.apple.CoreML/model.mlmodel"))
    }
    /// What has to be in the app, and where: the model and, from a package, the weights beside it, which the model names by their place in that folder.
    static func copies(_ path: String) -> [(source: String, destination: String)] {
        let model = file(path), weights = model.deletingLastPathComponent.appending(path: "weights")
        let more = path.pathExtension == "mlpackage" && Files.exists(weights) ? Files.allFiles(weights) : []
        return [(model, destination(path))] + more.map { ($0, destination(path).deletingLastPathComponent.appending(path: "weights" + $0.dropFirst(weights.count))) }
    }
    /// Where the CoreML module looks for it in the app.
    static func destination(_ path: String) -> String { path.lastPathComponent.deletingPathExtension + ".mlmodelc/model.mlmodel" }

    init(_ path: String) throws {
        guard let data = FileManager.default.contents(atPath: Self.file(path)) else { throw SimBuildError("cannot read \(path)") }
        let about = try Fields([UInt8](data)[...]).first(2)
        func features(_ number: Int, _ function: Fields?) throws -> [Feature] {
            try (function.map { $0.all(number == 1 ? 2 : 3) } ?? about.all(number)).compactMap { bytes in
                let feature = try Fields(bytes), type = try feature.first(3)
                guard let kind = (1...8).first(where: { type.bytes[$0] != nil }).flatMap(Kind.init) else { return nil }
                let image = try type.first(4)
                return Feature(name: String(decoding: feature.all(1).last ?? [], as: UTF8.self), kind: kind, isOptional: (type.numbers[1000] ?? 0) != 0,
                               textKeys: try type.first(6).bytes[2] != nil,
                               numbers: [65600: "Double", 65552: "Float16", 131104: "Int32", 131080: "Int8"][try type.first(5).numbers[2] ?? 0] ?? "Float",
                               picture: (Int(image.numbers[1] ?? 0), Int(image.numbers[2] ?? 0), [10: "kCVPixelFormatType_OneComponent8", 40: "kCVPixelFormatType_OneComponent16Half"][image.numbers[3] ?? 0] ?? "kCVPixelFormatType_32BGRA"))
            }
        }
        // A model with several functions describes each of them in field 20, and field 21 names the usual one.
        let functions = try about.all(20).map(Fields.init), usual = about.all(21).last
        let main = functions.first { $0.all(1).last == usual } ?? functions.first
        inputs = try features(1, main); outputs = try features(10, main); hasState = !about.all(13).isEmpty || main?.all(6).isEmpty == false
        if try (Fields([UInt8](data)[...]).numbers[10] ?? 0) != 0 { training = try features(50, nil) }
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
        case .image: "CVPixelBuffer"
        case .sequence: "MLSequence"
        case .state: "MLState"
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
        case .image: "MLFeatureValue(pixelBuffer: \(value))"
        case .sequence: "MLFeatureValue(sequence: \(value))"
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
        case .image: value + "!.imageBufferValue!"
        case .sequence: value + "!.sequenceValue!"
        case .state: value + "!"
        }
    }

    /// The ways to give pictures as files or as what Core Graphics draws, and arrays as MLShapedArray
    private func other(_ kind: Kindred) -> (parameters: String, given: String)? {
        guard inputs.contains(where: { $0.kind == kind.feature }), !inputs.contains(where: { $0.kind == kind.feature && $0.isOptional }) else { return nil }
        let all = inputs.map { f -> (String, String) in
            let plain = Self.property(f.name), n = "`\(plain)`"
            guard f.kind == kind.feature else { return ("\(n): \(type(f))" + (f.isOptional ? " = nil" : ""), "\(n): \(n)") }
            let size = "pixelsWide: \(f.picture.wide), pixelsHigh: \(f.picture.high), pixelFormatType: \(f.picture.format), options: nil).imageBufferValue!"
            return switch kind {
            case .drawn: ("\(plain)With \(n): CGImage", "\(n): try MLFeatureValue(cgImage: \(n), \(size)")
            case .file: ("\(plain)At \(n): URL", "\(n): try MLFeatureValue(imageAt: \(n), \(size)")
            case .shaped: ("\(n): MLShapedArray<\(f.numbers)>", "\(n): MLMultiArray(\(n))")
            }
        }
        return (all.map(\.0).joined(separator: ", "), all.map(\.1).joined(separator: ", "))
    }
    /// The class that holds what the model takes
    private func inputClass(_ title: String) -> String {
        let names = inputs.map { "`\(Self.property($0.name))`" }
        let parameters = zip(inputs, names).map { "\($1): \(type($0))" + ($0.isOptional ? " = nil" : "") }.joined(separator: ", ")
        let values = zip(inputs, names).map { f, n in
            "        if featureName == \(swiftLiteral(f.name)) { " + (f.isOptional ? "return \(n).map { \(pack(f, "$0")) }" : "return \(pack(f, n))") + " }\n"
        }.joined()
        let more = Kindred.allCases.compactMap { kind in other(kind).map { "    convenience init(\($0.parameters))\(kind == .shaped ? "" : " throws") { \(kind == .shaped ? "" : "try ")self.init(\($0.given)) }\n" } }.joined()
        let setters = zip(inputs, names).filter { $0.0.kind == .image }.map { f, n in
            let plain = Self.property(f.name), size = "pixelsWide: \(f.picture.wide), pixelsHigh: \(f.picture.high), pixelFormatType: \(f.picture.format), options: nil).imageBufferValue!"
            return "    func set\(plain.prefix(1).uppercased() + plain.dropFirst())(with \(n): CGImage) throws { self.\(n) = try MLFeatureValue(cgImage: \(n), \(size) }\n"
                + "    func set\(plain.prefix(1).uppercased() + plain.dropFirst())(with \(n): URL) throws { self.\(n) = try MLFeatureValue(imageAt: \(n), \(size) }\n"
        }.joined()
        return """
        class \(title): MLFeatureProvider {
        \(zip(inputs, names).map { "    var \($1): \(type($0))\n" }.joined())
            var featureNames: Set<String> { [\(inputs.map { swiftLiteral($0.name) }.joined(separator: ", "))] }
            func featureValue(for featureName: String) -> MLFeatureValue? {
        \(values)        return nil
            }
            init(\(parameters)) {
        \(names.map { "        self.\($0) = \($0)\n" }.joined())    }
        \(more)\(setters)}

        """
    }
    func swiftSource(name: String, isPackage: Bool) -> String {
        let model = Self.identifier(name), names = inputs.map { "`\(Self.property($0.name))`" }
        let parameters = zip(inputs, names).map { "\($1): \(type($0))" + ($0.isOptional ? " = nil" : "") }.joined(separator: ", ")
        let given = names.map { "\($0): \($0)" }.joined(separator: ", ")
        var asked = self; asked.inputs = training
        let bundle = isPackage ? "Bundle.module" : "Bundle(for: self)"
        let shaped = other(.shaped).map { "    func prediction(\($0.parameters)) throws -> \(model)Output { try prediction(input: \(model)Input(\($0.given))) }\n" } ?? ""
        let state = !hasState ? "" : """
            func makeState() -> MLState { model.makeState() }
            func prediction(input: \(model)Input, using state: MLState) throws -> \(model)Output { \(model)Output(features: try model.prediction(from: input, using: state)) }
            func prediction(input: \(model)Input, using state: MLState, options: MLPredictionOptions = MLPredictionOptions()) async throws -> \(model)Output {
                \(model)Output(features: try await model.prediction(from: input, using: state, options: options))
            }

        """
        let predict = (inputs.isEmpty ? "" : "\n    func prediction(\(parameters)) throws -> \(model)Output { try prediction(input: \(model)Input(\(given))) }\n") + shaped + state
        return """
        // Generated by simbuild from \(name), as Xcode does.
        import CoreML
        import CoreGraphics
        import CoreVideo
        import Foundation

        \(inputClass(model + "Input"))\(training.isEmpty ? "" : "\n" + asked.inputClass(model + "TrainingInput"))
        class \(model)Output: MLFeatureProvider {
            private let provider: any MLFeatureProvider
        \(outputs.map { "    var `\(Self.property($0.name))`: \(type($0)) { \(unpack($0)) }\n" + ($0.kind == .multiArray ? "    var `\(Self.property($0.name))ShapedArray`: MLShapedArray<\($0.numbers)> { MLShapedArray<\($0.numbers)>(`\(Self.property($0.name))`) }\n" : "") }.joined())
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
