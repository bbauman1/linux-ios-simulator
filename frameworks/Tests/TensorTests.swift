import CoreML
import Foundation

@main struct TensorTests {
    static func numbers(_ tensor: MLTensor) async -> [Float] { await tensor.shapedArray(of: Float.self).scalars }

    static func main() async {
        let a = MLTensor(shape: [2, 3], scalars: [1, 2, 3, 4, 5, 6] as [Float]), whole = MLTensor([Int32(1), 0, 1])
        same(await numbers(a.matmul(a.transposed())), [14, 32, 32, 77], "matrix product")
        same(await numbers(a.sum(alongAxes: 1)), [6, 15], "sums"); same(await numbers(1 - a), [0, -1, -2, -3, -4, -5], "difference")
        same(a.mean(alongAxes: -1, keepRank: true).shape, [2, 1], "kept rank")
        for part in await numbers(a.softmax(alongAxis: -1).sum(alongAxes: -1)) { check(abs(part - 1) < 1e-5, "softmax adds up to 1") }
        same(await numbers(a[0, 1...]), [2, 3], "part of a row"); same(await numbers(a[..., 0]), [1, 4], "a column"); same(await numbers(a[..., 0..<2]), [1, 2, 4, 5], "two columns")
        same(a[nil, .newAxis, 0..<2].shape, [2, 1, 2], "new axis")
        same(await numbers(a.gathering(atIndices: whole, alongAxis: 0)), [4, 5, 6, 1, 2, 3, 4, 5, 6], "rows by number")
        same(await numbers(a.padded(forSizes: [(0, 1), (1, 0)], with: 9)), [9, 1, 2, 3, 9, 4, 5, 6, 9, 9, 9, 9], "padding")
        same(await numbers(a.topK(2).values), [3, 2, 6, 5], "largest"); same(MLTensor(stacking: [a, a], alongAxis: 0).shape, [2, 2, 3], "stack")
        check(whole.scalarType == Int32.self, "type of whole numbers"); same(a.tiled(multiples: [1, 2]).shape, [2, 6], "tiles")

        var array = MLShapedArray<Float>(scalars: [1, 2, 3, 4], shape: [2, 2])
        same(array[1].scalars, [3, 4], "row of an array"); array[scalarAt: 0, 1] = 7; same(array.scalars, [1, 7, 3, 4], "changed number")
        same(await numbers(MLTensor(array)), [1, 7, 3, 4], "tensor of an array")
        let some = MLTensor([1, 2, 3] as [Float]).replacing(with: 0.5, where: MLTensor([1, 0, 1] as [Int32]))
        let now = await numbers(some); check(now == [0.5, 2, 0.5], "a number with a point where a mask says so \(now)")
        finish("Tensors")
    }
}
