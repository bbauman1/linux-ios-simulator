import CoreML
import Vision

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
        finish("CoreML")
    }
}
