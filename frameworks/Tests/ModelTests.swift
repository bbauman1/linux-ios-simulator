import CoreML
import CoreVideo
import ImageIO
import Vision

/// Writes the fields of a model file.
private func field(_ n: Int, _ bytes: [UInt8]) -> [UInt8] { whole(n << 3 | 2) + whole(bytes.count) + bytes }
private func field(_ n: Int, _ text: String) -> [UInt8] { field(n, Array(text.utf8)) }
private func field(_ n: Int, _ value: Int) -> [UInt8] { whole(n << 3) + whole(value) }
private func field(_ n: Int, _ value: Double) -> [UInt8] { whole(n << 3 | 1) + withUnsafeBytes(of: value.bitPattern) { Array($0) } }
private func pack(_ n: Int, _ values: [Double]) -> [UInt8] { field(n, values.flatMap { v in withUnsafeBytes(of: v.bitPattern) { Array($0) } }) }
private func whole(_ n: Int) -> [UInt8] { n < 128 ? [UInt8(n)] : [UInt8(n & 127 | 128)] + whole(n >> 7) }
/// What a model accepts: an array with its sizes, and a picture
private func rules() throws {
    func size(_ low: Int, _ high: Int) -> [UInt8] { field(1, low) + (high < 0 ? whole(2 << 3) + [255, 255, 255, 255, 255, 255, 255, 255, 255, 1] : field(2, high)) }
    let array = field(5, field(1, 1) + field(1, 80) + field(2, 65552) + field(31, field(1, size(1, 1)) + field(1, size(80, -1)))), picture = field(4, field(1, 224) + field(2, 224) + field(3, 20) + field(21, field(1, field(1, 224) + field(2, 224)) + field(1, field(1, 320) + field(2, 240))))
    let line = field(1, 1) + field(2, field(1, field(1, "x") + field(3, field(2, [UInt8]()))) + field(1, field(1, "sound") + field(3, array)) + field(1, field(1, "photo") + field(3, picture)) + field(10, feature("z", 2)) + field(11, "z")) + field(300, field(1, pack(1, [2])) + pack(2, [1.0]))
    let all = try load(line).modelDescription.inputDescriptionsByName, sound = all["sound"]!.multiArrayConstraint!, photo = all["photo"]!.imageConstraint!
    same(sound.shape, [1, 80], "its shape"); same(sound.dataType, .float16, "its numbers"); same(sound.shapeConstraint.type, .range, "a range")
    same(sound.shapeConstraint.sizeRangeForDimension[0].rangeValue, NSRange(location: 1, length: 1), "one only"); check(sound.shapeConstraint.sizeRangeForDimension[1].rangeValue.length > 1 << 40, "without an end")
    same(photo.pixelsWide, 224, "width"); same(photo.sizeConstraint.enumeratedImageSizes.map(\.pixelsWide), [224, 320], "two sizes"); same(photo.pixelFormatType, kCVPixelFormatType_32BGRA, "colors")
    check(all["x"]!.multiArrayConstraint == nil && all["sound"]!.imageConstraint == nil, "others have none")
    let long = try MLMultiArray(shape: [1, 3000], dataType: .float16), short = try MLMultiArray(shape: [1, 10], dataType: .float16)
    check(all["sound"]!.isAllowedValue(MLFeatureValue(multiArray: long)), "fits"); check(!all["sound"]!.isAllowedValue(MLFeatureValue(multiArray: short)), "too short"); check(!all["sound"]!.isAllowedValue(MLFeatureValue(double: 1)), "not an array")
    // A picture's memory as an array
    var buffer: CVPixelBuffer?; CVPixelBufferCreate(nil, 5, 6, kCVPixelFormatType_OneComponent16Half, nil, &buffer)
    let shared = MLMultiArray(pixelBuffer: buffer!, shape: [2, 3, 5]); shared[[1, 2, 4]] = 0.5; check(shared.pixelBuffer === buffer, "keeps the picture")
    CVPixelBufferLockBaseAddress(buffer!, .readOnly); let row = CVPixelBufferGetBaseAddress(buffer!)! + 5 * CVPixelBufferGetBytesPerRow(buffer!)
    same(row.load(fromByteOffset: 8, as: UInt16.self), 0x3800, "the last number of the last row"); CVPixelBufferUnlockBaseAddress(buffer!, .readOnly)
}
/// Types: 1 whole number, 2 number, 3 text, 5 array, 6 dictionary
private func feature(_ name: String, _ type: Int) -> [UInt8] { field(1, name) + field(3, field(type, [UInt8]())) }
private func model(in inputs: [(String, Int)], out outputs: [(String, Int)], _ more: [UInt8] = [], _ kind: Int, _ body: [UInt8]) -> [UInt8] {
    field(1, 1) + field(2, inputs.flatMap { field(1, feature($0.0, $0.1)) } + outputs.flatMap { field(10, feature($0.0, $0.1)) } + more) + field(kind, body)
}
private func load(_ bytes: [UInt8]) throws -> MLModel {
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("Small.mlmodel")
    try Data(bytes).write(to: file)
    let compiled: URL = try MLModel.compileModel(at: file)
    same(compiled.lastPathComponent, "Small.mlmodelc", "compiled name")
    return try MLModel(contentsOf: compiled)
}
private func ask(_ model: MLModel, _ values: [String: Any]) throws -> any MLFeatureProvider { try model.prediction(from: MLDictionaryFeatureProvider(dictionary: values)) }

private func models() throws {
    // As Create ML writes a regression: a step that puts the columns side by side, and a linear one
    let columns = model(in: [("wake", 2), ("coffee", 2)], out: [("all", 5)], [], 602, field(1, field(1, "wake") + field(2, 1)) + field(1, field(1, "coffee") + field(2, 1)))
    let line = model(in: [("all", 5)], out: [("sleep", 2)], field(11, "sleep"), 300, field(1, pack(1, [2, -3])) + pack(2, [10.0]))
    let sleep = try load(model(in: [("wake", 2), ("coffee", 2)], out: [("sleep", 2)], field(11, "sleep") + field(100, field(3, "Someone") + field(100, field(1, "names") + field(2, "a, b")) + field(100, field(1, "task") + field(2, "detect"))), 201, field(1, field(1, columns) + field(1, line))))
    same(try ask(sleep, ["wake": 4.5, "coffee": 1]).featureValue(for: "sleep")?.doubleValue, 16, "a line")
    same(sleep.modelDescription.predictedFeatureName, "sleep", "its result"); same(sleep.modelDescription.inputDescriptionsByName["coffee"]?.type, .double, "its input")
    same(sleep.modelDescription.metadata[.author] as? String, "Someone", "its author")
    same(sleep.modelDescription.metadata[.creatorDefinedKey] as? [String: String], ["names": "a, b", "task": "detect"], "what its author noted")
    check((try? ask(sleep, ["wake": 1.0])) == nil, "an input is missing")
    let batch = try sleep.predictions(fromBatch: MLArrayBatchProvider(array: [MLDictionaryFeatureProvider(dictionary: ["wake": 0.0, "coffee": 0.0]), MLDictionaryFeatureProvider(dictionary: ["wake": 1.0, "coffee": 0.0])]))
    same((0..<batch.count).map { batch.features(at: $0).featureValue(for: "sleep")?.doubleValue }, [10, 12], "a batch")

    let both = field(100, field(1, "cat") + field(1, "dog"))
    let pet = try load(model(in: [("x", 2)], out: [("kind", 3), ("odds", 6)], field(11, "kind") + field(12, "odds"), 400, field(1, pack(1, [1.0])) + pack(2, [0.0]) + both))
    same(try ask(pet, ["x": 2.0]).featureValue(for: "kind")?.stringValue, "dog", "a class"); same(try ask(pet, ["x": -2.0]).featureValue(for: "kind")?.stringValue, "cat", "the other class")
    let odds = try ask(pet, ["x": 2.0]).featureValue(for: "odds")?.dictionaryValue["dog"]?.doubleValue ?? 0
    check(abs(odds - 0.880797) < 1e-6, "its probability, \(odds)"); same(pet.modelDescription.classLabels as? [String], ["cat", "dog"], "labels")

    // As scikit-learn's converter writes two classes: one against the rest, with one row
    let rest = try load(model(in: [("x", 2)], out: [("kind", 3), ("odds", 6)], field(11, "kind") + field(12, "odds"), 400, field(1, pack(1, [1.0])) + pack(2, [0.0]) + field(4, 1) + both))
    check(abs((try ask(rest, ["x": -2.0]).featureValue(for: "odds")?.dictionaryValue["cat"]?.doubleValue ?? 0) - 0.880797) < 1e-6, "two classes from one row")
    // A place in a list of words, as a dictionary, and back to a row
    let words = field(1, field(1, "red") + field(1, "blue")), place = model(in: [("color", 3)], out: [("place", 6)], [], 600, words + field(10, 1))
    same(try ask(load(place), ["color": "blue"]).featureValue(for: "place")?.dictionaryValue, [Int64(1): 1.0], "sparse")
    let row = model(in: [("place", 6)], out: [("row", 5)], [], 603, field(2, field(1, [0, 1])))
    let turned = try ask(load(model(in: [("color", 3)], out: [("row", 5)], [], 202, field(1, place) + field(1, row))), ["color": "blue"]).featureValue(for: "row")?.multiArrayValue
    same([turned?[0].doubleValue, turned?[1].doubleValue], [0, 1], "a row from it")

    // x <= 1 ? 5 : (y > 3 ? 7 : 9), on top of 100
    func leaf(_ id: Int, _ v: Double) -> [UInt8] { field(1, field(1, 0) + field(2, id) + field(3, 6) + field(20, field(1, 0) + field(2, v))) }
    let tree = field(1, field(2, 0) + field(3, 0) + field(10, 0) + field(11, 1.0) + field(12, 1) + field(13, 2)) + leaf(1, 5)
        + field(1, field(2, 2) + field(3, 3) + field(10, 1) + field(11, 3.0) + field(12, 3) + field(13, 4)) + leaf(3, 7) + leaf(4, 9) + field(2, 1) + pack(3, [100.0])
    let grown = try load(model(in: [("x", 2), ("y", 2)], out: [("z", 2)], field(11, "z"), 302, field(1, tree)))
    same(try [(1.0, 0.0), (2, 4), (2, 3)].map { try ask(grown, ["x": $0.0, "y": $0.1]).featureValue(for: "z")?.doubleValue }, [105, 107, 109], "a tree")

    do { _ = try load(model(in: [("x", 2)], out: [("z", 2)], [], 2002, [])); check(false, "a gazetteer ran") } catch { same((error as? MLModelError)?.code, .generic, "no gazetteers") }
    check((try? load([0x0a, 0xff, 1])) == nil, "a broken file")
}

@main struct Tests {
    static func main() async throws {
        let table = try MLMultiArray(shape: [2, 3], dataType: .double)
        for i in 0..<table.count { table[i] = NSNumber(value: Double(i) + 0.5) }
        same(table[[1, 0]].doubleValue, 3.5, "by row and column"); same(table.strides, [3, 1], "strides"); same(table.count, 6, "count")
        same(table.withUnsafeBytes { $0.bindMemory(to: Double.self)[5] }, 5.5, "memory")
        // Columns side by side, in memory of the app's
        let memory = UnsafeMutableRawPointer.allocate(byteCount: 24, alignment: 16); memory.bindMemory(to: Int32.self, capacity: 6).update(from: [1, 2, 3, 4, 5, 6], count: 6)
        nonisolated(unsafe) var freed = false
        do {
            let turned = try MLMultiArray(dataPointer: memory, shape: [2, 3], dataType: .int32, strides: [1, 2]) { $0.deallocate(); freed = true }
            same((0..<6).map { turned[$0].intValue }, [1, 3, 5, 2, 4, 6], "strides of the app's")
        }
        same(freed, true, "freed")
        for type in [MLMultiArrayDataType.float16, .float32, .int8, .int32] { let one = try MLMultiArray(shape: [4], dataType: type); one[2] = -7; same(one[2].intValue, -7, "\(type)"); same(one[1].intValue, 0, "zero") }
        same(try MLMultiArray([1.5, 2.5])[1].doubleValue, 2.5, "from a list")
        check((try? MLMultiArray(shape: [0], dataType: .double)) == nil, "no size")
        let features = try MLDictionaryFeatureProvider(dictionary: ["a": 1, "b": 2.5, "c": "x", "d": table])
        same(features.featureNames, ["a", "b", "c", "d"], "names"); same(features["a"]?.int64Value, 1, "integer"); same(features["b"]?.doubleValue, 2.5, "number")
        same(features["c"]?.type, .string, "text"); check(features["d"]?.multiArrayValue === table && features["e"] == nil, "array")
        check((try? MLDictionaryFeatureProvider(dictionary: ["a": Date()])) == nil, "no feature")
        do { _ = try MLModel(contentsOf: URL(fileURLWithPath: "/nowhere.mlmodelc")); check(false, "loaded") } catch { same((error as? MLModelError)?.code, .io, "no file") }
        do { _ = try await MLModel.load(contentsOf: URL(fileURLWithPath: "/proc/self/exe")); check(false, "loaded") } catch { same((error as? MLModelError)?.code, .generic, "can't run") }
        try rules(); try models()
        // A picture that lies on its side: red at the left, as written, is on top for a person
        let c = CGContext(data: nil, width: 40, height: 20, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.setFillColor(CGColor(red: 0, green: 0, blue: 1, alpha: 1)); c.fill([CGRect(x: 0, y: 0, width: 40, height: 20)]); c.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1)); c.fill([CGRect(x: 0, y: 0, width: 20, height: 20)])
        let rule = MLImageConstraint(); rule.pixelsWide = 4; rule.pixelsHigh = 8; rule.pixelFormatType = kCVPixelFormatType_32BGRA
        for (way, top) in [(CGImagePropertyOrientation.right, 255), (.left, 0)] as [(CGImagePropertyOrientation, UInt8)] {
            let b = try MLFeatureValue(cgImage: c.makeImage()!, orientation: way, constraint: rule).imageBufferValue!; CVPixelBufferLockBaseAddress(b, .readOnly)
            same([CVPixelBufferGetWidth(b), CVPixelBufferGetHeight(b)], [4, 8], "the size that the model asks for")
            same(CVPixelBufferGetBaseAddress(b)!.load(fromByteOffset: 2, as: UInt8.self), top, "turned upright")
        }
        finish("CoreML")
    }
}
