import Compression
import CoreGraphics
import CoreML
import CoreVideo
import Foundation
import Vision

/// The models in Fixtures/networks.bin: a layer or two each, made by networks/make.sh, with what ONNX Runtime or NumPy says they give
struct Case {
    struct Numbers { var name: String, shape: [Int], values: [Float] }
    var name: String, folder: URL, given: [Numbers], wanted: [Numbers]

    static func all() throws -> [Case] {
        let packed = [UInt8](try Data(contentsOf: URL(fileURLWithPath: "Fixtures/networks.bin"))); var all = [UInt8](repeating: 0, count: 8 << 20)
        let count = all.count, size = all.withUnsafeMutableBufferPointer { o in packed.withUnsafeBufferPointer { compression_decode_buffer(o.baseAddress!, count, $0.baseAddress!, packed.count, nil, COMPRESSION_ZLIB) } }
        check(size > 500_000 && size < count, "the fixtures unpack: \(size)"); var at = 0
        func number() -> Int { defer { at += 4 }; return (0..<4).reduce(0) { $0 | Int(all[at + $1]) << (8 * $1) } }
        func bytes() -> ArraySlice<UInt8> { let n = number(); defer { at += n }; return all[at..<(at + n)] }
        func numbers() -> [Numbers] {
            (0..<number()).map { _ in
                let name = String(decoding: bytes(), as: UTF8.self), shape = (0..<number()).map { _ in number() }, b = Array(bytes())
                return Numbers(name: name, shape: shape, values: b.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) })
            }
        }
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        return try (0..<number()).map { i in
            let name = String(decoding: bytes(), as: UTF8.self), folder = root.appendingPathComponent("\(i).mlmodelc"), weights = folder.appendingPathComponent("weights")
            try FileManager.default.createDirectory(at: weights, withIntermediateDirectories: true)
            try Data(bytes()).write(to: folder.appendingPathComponent("model.mlmodel")); try Data(bytes()).write(to: weights.appendingPathComponent("weight.bin"))
            return Case(name: name, folder: folder, given: numbers(), wanted: numbers())
        }
    }
    /// What is wrong, if anything
    func run() -> String? {
        do {
            let model = try MLModel(contentsOf: folder)
            let input = try given.map { n in let a = try MLMultiArray(shape: n.shape.map { NSNumber(value: $0) }, dataType: .float32); for i in 0..<n.values.count { a[i] = NSNumber(value: n.values[i]) }; return (n.name, a) }
            let out = try model.prediction(from: MLDictionaryFeatureProvider(dictionary: Dictionary(uniqueKeysWithValues: input)))
            for w in wanted {
                guard let a = out.featureValue(for: w.name)?.multiArrayValue, a.count == w.values.count, w.shape.isEmpty || a.shape.map(\.intValue) == w.shape else { return "\(w.name) is \(out.featureValue(for: w.name).map { "\($0)" } ?? "missing"), not \(w.shape)" }
                for i in 0..<a.count { let x = a[i].floatValue, y = w.values[i]; if !(abs(x - y) <= 2e-3 * max(1, abs(y))), x != y { return "\(w.name)[\(i)] is \(x), not \(y)" } }
            }
            return nil
        } catch { return "\(error)" }
    }
}

extension [Case] { func own(_ name: String) -> URL { first { $0.name == "own \(name)" }!.folder } }
func array(_ shape: [Int], _ v: [Float]) throws -> MLMultiArray { let a = try MLMultiArray(shape: shape.map { NSNumber(value: $0) }, dataType: .float32); for i in 0..<v.count { a[i] = NSNumber(value: v[i]) }; return a }
func list(_ v: MLFeatureValue?) -> [Float] { v?.multiArrayValue.map { a in (0..<a.count).map { a[$0].floatValue } } ?? [] }
func picture(_ w: Int, _ h: Int, _ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> CGImage {
    let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setFillColor(CGColor(red: r, green: g, blue: b, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: w, height: h)); return c.makeImage()!
}

/// A finished model as Xcode leaves it in an app: the program as text, its description in coremldata.bin and the weights in a file
func finished() throws -> URL {
    func field(_ n: UInt8, _ b: [UInt8]) -> [UInt8] { [n << 3 | 2, UInt8(b.count)] + b }
    func long(_ n: Int) -> [UInt8] { (0..<8).map { UInt8(truncatingIfNeeded: n >> (8 * $0)) } }
    func text(_ s: String) -> [UInt8] { long(s.utf8.count) + s.utf8 }
    let array = field(5, field(1, [1, 2]) + [0x10, 0xa0, 0x80, 0x04])
    let about = field(1, field(1, Array("x".utf8)) + field(3, array)) + field(10, field(1, Array("label".utf8)) + field(3, field(3, []))) + field(10, field(1, Array("odds".utf8)) + field(3, field(6, field(2, []))))
        + field(11, Array("label".utf8)) + field(12, Array("odds".utf8))
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString)/Finished.mlmodelc"); try FileManager.default.createDirectory(at: folder.appendingPathComponent("weights"), withIntermediateDirectories: true)
    try Data([0xf6, 1, 0, 0] + long(5) + [UInt8](repeating: 0, count: 12) + text("generic") + long(about.count) + about + long(403) + long(100) + long(3) + text("cat") + text("dog") + text("bird") + text("sure") + long(0))
        .write(to: folder.appendingPathComponent("coremldata.bin"))
    // The weights: a header of 64 bytes, then for each one its own of 64 with where its numbers are
    let numbers: [Float] = [1, 0, 0, 1, 1, 1]; var blob = [UInt8](repeating: 0, count: 128)
    blob[0] = 1; blob[4] = 2; blob.replaceSubrange(64..<88, with: [0xef, 0xbe, 0xad, 0xde, 1, 0, 0, 0] + long(24) + long(128)); blob += numbers.withUnsafeBytes { Array($0) }
    try Data(blob).write(to: folder.appendingPathComponent("weights/weight.bin"))
    try Data("""
    program(1.0)
    [buildInfo = dict<tensor<string, []>, tensor<string, []>>({{"coremlc-version", "3600.25.1"}})]
    {
        func main<ios16>(tensor<fp32, [1, 2]> x) {
                tensor<fp32, [3, 2]> w = const()[name = tensor<string, []>("w"), val = tensor<fp32, [3, 2]>(BLOBFILE(path = tensor<string, []>("@model_path/weights/weight.bin"), offset = tensor<uint64, []>(64)))];
                tensor<fp32, [3]> b = const()[name = tensor<string, []>("b"), val = tensor<fp32, [3]>([0x1p-1, 0.25, -0x1.8p+0])];
                tensor<fp32, [1, 3]> made = linear(bias = b, weight = w, x = x)[name = tensor<string, []>("made")];
                tensor<int32, []> axis = const()[name = tensor<string, []>("axis"), val = tensor<int32, []>(-1)];
                tensor<fp32, [1, 3]> sure = softmax(axis = axis, x = made)[name = tensor<string, []>("sure")];
            } -> (sure);
    }
    """.utf8).write(to: folder.appendingPathComponent("model.mil"))
    return folder
}

@main struct Tests {
    static func models(_ all: [Case]) throws {
        let plain = all.filter { !$0.name.hasPrefix("own ") }; same(all.count, 428, "models")
        for c in plain { let wrong = c.run(); check(wrong == nil, "\(c.name): \(wrong ?? "")") }
        func own(_ name: String) -> URL { all.own(name) }

        // A model that remembers
        let memory = try MLModel(contentsOf: own("memory")), one = memory.makeState(), other = memory.makeState(), x = try MLDictionaryFeatureProvider(dictionary: ["x": array([1, 3], [1, 2, 3])])
        same(list(try memory.prediction(from: x, using: one).featureValue(for: "total")), [1, 2, 3], "the first sum"); same(list(try memory.prediction(from: x, using: one).featureValue(for: "total")), [2, 4, 6], "it remembers")
        same(list(try memory.prediction(from: x, using: other).featureValue(for: "total")), [1, 2, 3], "another state starts again")
        // Two functions in one file
        let four = try MLDictionaryFeatureProvider(dictionary: ["x": array([4], [1, 2, 3, 4])]), rule = MLModelConfiguration()
        same(list(try MLModel(contentsOf: own("functions")).prediction(from: four).featureValue(for: "y")), [2, 4, 6, 4], "the usual function")
        rule.functionName = "thrice"; same(list(try MLModel(contentsOf: own("functions"), configuration: rule).prediction(from: four).featureValue(for: "y")), [3, 6, 9, 4], "the other function")
        // The form that Xcode leaves in an app
        let done = try MLModel(contentsOf: finished()); same(done.modelDescription.classLabels as? [String], ["cat", "dog", "bird"], "classes of a finished model")
        let seen = try done.prediction(from: MLDictionaryFeatureProvider(dictionary: ["x": array([1, 2], [0, 2])])); same(seen.featureValue(for: "label")?.stringValue, "dog", "what it sees")
        check(abs((seen.featureValue(for: "odds")?.dictionaryValue["dog"]?.doubleValue ?? 0) - 0.7421) < 0.001, "how sure it is: \(seen.featureValue(for: "odds")?.dictionaryValue ?? [:])")

        // Pictures, by way of Vision
        let color = try VNCoreMLModel(for: MLModel(contentsOf: own("color"))), ask = VNCoreMLRequest(model: color)
        for (name, c) in [("red", picture(40, 30, 1, 0, 0)), ("green", picture(8, 8, 0, 1, 0)), ("blue", picture(20, 60, 0, 0, 1))] {
            try VNImageRequestHandler(cgImage: c).perform([ask]); let found = ask.results as? [VNClassificationObservation]
            same(found?.first?.identifier, name, "the color"); check((found?.first?.confidence ?? 0) > 0.99 && found?.count == 3, "sure of \(name)")
        }
        let means = VNCoreMLRequest(model: try VNCoreMLModel(for: MLModel(contentsOf: own("means")))); means.imageCropAndScaleOption = .scaleFill; try VNImageRequestHandler(cgImage: picture(16, 8, 1, 0, 0.2)).perform([means])
        let mean = list((means.results?.first as? VNCoreMLFeatureValueObservation)?.featureValue); check(mean.count == 3 && abs(mean[0] - 255) < 1 && mean[1] < 1 && abs(mean[2] - 51) < 1, "numbers of a picture \(mean)")
        let turn = VNCoreMLRequest(model: try VNCoreMLModel(for: MLModel(contentsOf: own("negative")))); turn.imageCropAndScaleOption = .scaleFill; try VNImageRequestHandler(cgImage: picture(12, 8, 1, 0, 0.2)).perform([turn])
        if let b = (turn.results?.first as? VNPixelBufferObservation)?.pixelBuffer {
            same([CVPixelBufferGetWidth(b), CVPixelBufferGetHeight(b)], [6, 4], "size of the picture it makes"); CVPixelBufferLockBaseAddress(b, .readOnly)
            let p = CVPixelBufferGetBaseAddress(b)!.assumingMemoryBound(to: UInt8.self); same([p[2], p[1]], [0, 255], "its colors"); check(abs(Int(p[0]) - 204) < 2, "its blue \(p[0])"); CVPixelBufferUnlockBaseAddress(b, .readOnly)
        } else { check(false, "a picture came out, not \(String(describing: turn.results))") }
    }
    static func main() async throws {
        let all = try Case.all(); try models(all)
        same(try await MLModelAsset(url: all.own("functions")).functionNames.sorted(), ["thrice", "twice"], "names of the functions")
        let memory = try MLModel(contentsOf: all.own("memory")), x = try MLDictionaryFeatureProvider(dictionary: ["x": array([1, 3], [1, 2, 3])])
        same(list(try await memory.prediction(from: x, using: memory.makeState()).featureValue(for: "total")), [1, 2, 3], "the async call")
        let new = try await CoreMLRequest(model: CoreMLModelContainer(model: MLModel(contentsOf: all.own("color")))).perform(on: picture(9, 9, 0, 0, 1)); same((new.first as? ClassificationObservation)?.identifier, "blue", "the newer interface")
        finish("Core ML networks")
    }
}
