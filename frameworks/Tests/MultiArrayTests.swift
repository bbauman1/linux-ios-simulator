import Accelerate
import CoreML
import Foundation
import FoundationAdditions

@main struct MultiArrayTests {
  static func main() throws {
    func made(_ shape: [Int], _ first: Int) throws -> MLMultiArray { let a = try MLMultiArray(shape: shape.map { NSNumber(value: $0) }, dataType: .float32); for i in 0..<a.count { a[i] = NSNumber(value: first + i) }; return a }
    func list(_ a: MLMultiArray) -> [Int] { (0..<a.count).map { a[$0].intValue } }
    let a = try made([2, 2], 0), b = try made([2, 1], 10)
    let side = MLMultiArray(concatenating: [a, b], axis: 1, dataType: .int32); same(side.shape, [2, 3], "side by side"); same(list(side), [0, 1, 10, 2, 3, 11], "its numbers"); same(side.dataType, .int32, "its type")
    let below = MLMultiArray(concatenating: [a, try made([1, 2], 10)], axis: 0, dataType: .double); same(list(below), [0, 1, 2, 3, 10, 11], "one below the other")
    let deep = MLMultiArray(concatenating: [try made([2, 1, 2], 0), try made([2, 1, 2], 10)], axis: -2, dataType: .float32); same(deep.shape, [2, 2, 2], "counted from the end"); same(list(deep), [0, 1, 10, 11, 2, 3, 12, 13], "in the middle")
    let row = try UnsafeMutableBufferPointer<Int32>(side); row[0] = 7; same(Array(row), [7, 1, 10, 2, 3, 11], "as a buffer"); same(side[0].intValue, 7, "the same memory"); same((try? UnsafeMutableBufferPointer<Double>(side))?.count, nil, "not as another type")
    // Apple's BLAS takes pointers that may be nil
    let x: [Float] = [1, 2, 3, 4], y: [Float] = [5, 6, 7, 8]; var z = [Float](repeating: 0, count: 4)
    x.withUnsafeBufferPointer { x in y.withUnsafeBufferPointer { y in z.withUnsafeMutableBufferPointer { z in cblas_sgemm(CblasRowMajor, CblasNoTrans, CblasNoTrans, 2, 2, 2, 1, x.baseAddress, 2, y.baseAddress, 2, 0, z.baseAddress, 2) } } }
    same(z, [19, 22, 43, 50], "a product"); same(cblas_sdot(4, x, 1, y, 1), 70, "arrays still work"); check(simulatorStream(1) == simulatorStream(1) && fputs("", simulatorStream(1)) >= 0, "a stream")
    finish("Arrays of Core ML")
  }
}
