import CoreML

private func field(_ n: Int, _ bytes: [UInt8]) -> [UInt8] { whole(n << 3 | 2) + whole(bytes.count) + bytes }
private func field(_ n: Int, _ text: String) -> [UInt8] { field(n, Array(text.utf8)) }
private func field(_ n: Int, _ value: Int) -> [UInt8] { whole(n << 3) + whole(value) }
private func field(_ n: Int, _ value: Double) -> [UInt8] { whole(n << 3 | 1) + withUnsafeBytes(of: value.bitPattern) { Array($0) } }
private func floats(_ n: Int, _ values: [Float]) -> [UInt8] { field(n, values.flatMap { v in withUnsafeBytes(of: v.bitPattern) { Array($0) } }) }
private func whole(_ n: Int) -> [UInt8] { n < 128 ? [UInt8(n)] : [UInt8(n & 127 | 128)] + whole(n >> 7) }
private func array(_ name: String, _ shape: [Int]) -> [UInt8] { field(1, name) + field(3, field(5, field(1, shape.flatMap(whole)) + field(2, 65568))) }
private func layer(_ name: String, _ from: String, _ to: String, _ kind: Int, _ body: [UInt8]) -> [UInt8] { field(1, field(1, name) + field(2, from) + field(3, to) + field(kind, body)) }
private func compiled(_ bytes: [UInt8]) throws -> URL {
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("Own.mlmodel"); try Data(bytes).write(to: file); return try MLModel.compileModel(at: file)
}

/// Multiplies with its weight and adds what the file says.
final class TimesAndPlus: NSObject, MLCustomLayer {
    let plus: Double; var times: Float = 0
    init(parameters: [String: Any]) throws { plus = parameters["plus"] as? Double ?? 0; same(parameters["name"] as? String, "mine", "a text"); same(parameters["size"] as? Int, 7, "a whole number"); same(parameters["on"] as? Bool, true, "yes or no"); super.init() }
    func setWeightData(_ weights: [Data]) throws { same(weights.map(\.count), [4], "its weights"); times = weights[0].withUnsafeBytes { $0.loadUnaligned(as: Float.self) } }
    func outputShapes(forInputShapes inputShapes: [[NSNumber]]) throws -> [[NSNumber]] { inputShapes }
    func evaluate(inputs: [MLMultiArray], outputs: [MLMultiArray]) throws { same(inputs[0].dataType, .float32, "numbers"); for i in 0..<inputs[0].count { outputs[0][i] = NSNumber(value: inputs[0][i].doubleValue * Double(times) + plus) } }
}
/// Works with Metal only.
final class CopiesWithMetal: NSObject, MLCustomLayer {
    struct NotHere: Error {}
    init(parameters: [String: Any]) throws {}
    func setWeightData(_ weights: [Data]) throws {}
    func outputShapes(forInputShapes inputShapes: [[NSNumber]]) throws -> [[NSNumber]] { inputShapes }
    func evaluate(inputs: [MLMultiArray], outputs: [MLMultiArray]) throws { throw NotHere() }
    func encode(commandBuffer: any MTLCommandBuffer, inputs: [any MTLTexture], outputs: [any MTLTexture]) throws {
        same([inputs[0].width, inputs[0].height, inputs[0].arrayLength], [3, 2, 2], "five channels in two slices"); same(inputs[0].pixelFormat, .rgba16Float, "half floats")
        let blit = commandBuffer.makeBlitCommandEncoder()!
        for i in 0..<2 { blit.copy(from: inputs[0], sourceSlice: i, sourceLevel: 0, sourceOrigin: MTLOrigin(x: 0, y: 0, z: 0), sourceSize: MTLSize(width: 3, height: 2, depth: 1), to: outputs[0], destinationSlice: i, destinationLevel: 0, destinationOrigin: MTLOrigin(x: 0, y: 0, z: 0)) }
        blit.endEncoding()
    }
}
final class Counter: NSObject, MLCustomModel {
    let start: Int
    init(modelDescription: MLModelDescription, parameters: [String: Any]) throws { start = parameters["start"] as? Int ?? 0; same(Array(modelDescription.inputDescriptionsByName.keys), ["x"], "what it is given") }
    func prediction(from input: any MLFeatureProvider, options: MLPredictionOptions) throws -> any MLFeatureProvider { let x = input.featureValue(for: "x")!.multiArrayValue!; return try MLDictionaryFeatureProvider(dictionary: ["y": MLMultiArray([Double(start + x.count)])]) }
}

private func check() throws -> URL {
    let shape = [5, 2, 3], x = try MLMultiArray(shape: shape.map { NSNumber(value: $0) }, dataType: .float32); for i in 0..<30 { x[i] = NSNumber(value: Double(i) / 2) }
    let given = try MLDictionaryFeatureProvider(dictionary: ["x": x]), about = field(1, array("x", shape)) + field(10, array("y", shape))
    func entry(_ name: String, _ value: [UInt8]) -> [UInt8] { field(30, field(1, name) + field(2, value)) }
    let own = field(10, "TimesAndPlus") + field(20, floats(1, [3])) + entry("plus", field(10, 0.5)) + entry("name", field(20, "mine")) + entry("size", field(30, 7)) + entry("on", field(50, 1))
    let url = try compiled(field(1, 4) + field(2, about) + field(500, layer("first", "x", "1", 500, own) + layer("copy", "1", "2", 500, field(10, "CopiesWithMetal")) + layer("last", "2", "y", 130, field(10, [UInt8]()))))
    let y = try MLModel(contentsOf: url).prediction(from: given).featureValue(for: "y")!.multiArrayValue!
    same((0..<30).map { y[$0].doubleValue }, (0..<30).map { Double($0) * 1.5 + 0.5 }, "both of the app's layers")
    do { _ = try MLModel(contentsOf: compiled(field(1, 4) + field(2, about) + field(500, layer("first", "x", "y", 500, field(10, "Nobody"))))); check(false, "no such class") } catch { same((error as? MLModelError)?.code, .customLayer, "no such class"); check(error.localizedDescription.contains("Nobody"), "names it: \(error.localizedDescription)") }
    let counter = try MLModel(contentsOf: compiled(field(1, 4) + field(2, field(1, array("x", shape)) + field(10, array("y", [1]))) + field(555, field(10, "Counter") + entry("start", field(30, 12)))))
    same(try counter.prediction(from: given).featureValue(for: "y")?.multiArrayValue?[0].intValue, 42, "the app's own model")
    return url
}

@main struct Main {
    static func main() async throws {
        let url = try check()
        guard case .neuralNetwork(let network) = try await MLModelStructure.load(contentsOf: url) else { check(false, "a network"); finish("Core ML with an app's own layers"); return }
        same(network.layers.map(\.type), ["custom", "custom", "activation"], "kinds of layers"); same(network.layers.map(\.name), ["first", "copy", "last"], "their names"); same(network.layers[1].inputNames, ["1"], "what they read")
        let plan = try await MLComputePlan.load(contentsOf: url, configuration: MLModelConfiguration())
        if case .cpu? = plan.deviceUsage(for: network.layers[0])?.preferred {} else { check(false, "runs on the processor") }
        finish("Core ML with an app's own layers")
    }
}
