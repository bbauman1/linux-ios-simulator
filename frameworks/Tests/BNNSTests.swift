import Accelerate
import Foundation

@main struct BNNSTests {
  static func floats(_ d: BNNSNDArrayDescriptor) -> [Float] { d.makeArray(of: Float.self)! }
  static func near(_ a: [Float], _ b: [Float], _ name: String) { check(a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) < 1e-4 || $0 == $1 }, "\(name): \(a), not \(b)") }
  static func main() throws {
    typealias D = BNNSNDArrayDescriptor
    // What an app does that picks the next word a model says.
    var logits: [Float] = [1, 3, 2, -.infinity]
    try logits.withUnsafeMutableBufferPointer { p in
      let input = D(data: p, shape: .vector(4))!, soft = D.allocateUninitialized(scalarType: Float.self, shape: .vector(4))
      let layer = BNNS.ActivationLayer(function: .softmax, input: input, output: soft)!
      try layer.apply(batchSize: 1, input: input, output: soft)
      near(floats(soft), [0.09003, 0.66524, 0.24473, 0], "softmax")
      let best = D.allocateUninitialized(scalarType: Int32.self, shape: .vector(1)), value = D.allocateUninitialized(scalarType: Float.self, shape: .vector(1))
      try BNNS.applyReduction(.argMax, input: input, output: best, weights: nil); same(best.makeArray(of: Int32.self)!, [1], "argMax")
      try BNNS.applyReduction(.logSumExp, input: input, output: value, weights: nil); near(floats(value), [3.40760596], "logSumExp")
      let k = D.allocateUninitialized(scalarType: Float.self, shape: .vector(2)), i = D.allocateUninitialized(scalarType: Int32.self, shape: .vector(2))
      try BNNS.applyTopK(k: 2, input: soft, bestValues: k, bestIndices: i, axis: 0, batchSize: 1)
      near(floats(k), [0.66524, 0.24473], "top 2"); same(i.makeArray(of: Int32.self)!, [1, 2], "their places")
      let hit = D.allocateUninitialized(scalarType: Float.self, shape: .vector(1)), test = D.allocate(repeating: Int32(2), shape: .vector(1))
      try BNNS.applyInTopK(k: 2, input: soft, testIndices: test, output: hit, axis: 0, batchSize: 1); same(floats(hit), [1], "in the top 2")
      check(D(data: UnsafeMutableRawBufferPointer(p), scalarType: Float.self, shape: .vector(5)) == nil, "memory too small for the shape")
      for d in [soft, best, value, k, i, hit, test] { d.deallocate() }
    }

    // Layouts and distances.
    let six = D.allocate(initializingFrom: (1...6).map(Float.init), shape: .matrixFirstMajor(2, 3))
    same(six.shape.rank, 2, "rank"); same(six.dataSize, 24, "bytes"); same(BNNS.Shape.vector(3, stride: 2).batchStride, 6, "distance between batches"); same(BNNS.Shape([2, 3, 4]).layout, BNNSDataLayout3DFirstMajor, "the usual layout")
    let turned = D.allocateUninitialized(scalarType: Float.self, shape: [3, 2])
    try BNNS.transpose(input: six, output: turned, firstTransposeAxis: 0, secondTransposeAxis: 1); same(floats(turned), [1, 4, 2, 5, 3, 6], "transposed")
    let last = D.allocateUninitialized(scalarType: Float.self, shape: .matrixLastMajor(2, 3))
    try BNNS.copy(six, to: last); same(floats(last), [1, 4, 2, 5, 3, 6], "copied into another layout")
    let whole = D.allocateUninitialized(scalarType: Int16.self, shape: [2, 3])
    try BNNS.copy(six, to: whole); same(whole.makeArray(of: Int16.self)!, [1, 2, 3, 4, 5, 6], "copied into another type")
    check(whole.makeArray(of: Float.self) == nil, "the wrong type")
    let rows = D.allocateUninitialized(scalarType: Float.self, shape: [2, 1]), cols = D.allocateUninitialized(scalarType: Float.self, shape: [1, 3])
    try BNNS.applyReduction(.sum, input: six, output: rows, weights: nil); same(floats(rows), [6, 15], "sums of rows")
    try BNNS.applyReduction(.mean, input: six, output: cols, weights: nil); same(floats(cols), [2.5, 3.5, 4.5], "means of columns")
    try BNNS.computeNorm(input: six, output: rows, axes: [1]); near(floats(rows), [3.741657, 8.774964], "norms of rows")
    let soft = D.allocateUninitialized(scalarType: Float.self, shape: [2, 3])
    try BNNS.applyActivation(activation: .softmax, input: six, output: soft, batchSize: 1); near(floats(soft), [0.09003, 0.24473, 0.66524, 0.09003, 0.24473, 0.66524], "softmax of rows")
    try BNNS.applyActivation(activation: .logSoftmax, axes: [0], input: six, output: soft, batchSize: 1); near(floats(soft), [-3.048587, -3.048587, -3.048587, -0.048587, -0.048587, -0.048587], "logarithms, by column")

    // Matrices.
    let square = D.allocateUninitialized(scalarType: Float.self, shape: [2, 2])
    try BNNS.applyMatrixMultiplication(inputA: six, transposed: false, inputB: six, transposed: true, output: square, alpha: 1, workspace: nil); same(floats(square), [14, 32, 32, 77], "a matrix times itself")
    let rowMajor = D.allocate(initializingFrom: (1...6).map(Float.init), shape: .matrixRowMajor(3, 2)), rowOut = D.allocateUninitialized(scalarType: Float.self, shape: .matrixRowMajor(2, 2))
    try BNNS.applyMatrixMultiplication(inputA: rowMajor, transposed: false, inputB: rowMajor, transposed: true, output: rowOut, alpha: 2, workspace: nil); same(floats(rowOut), [28, 64, 64, 154], "row major matrices")
    let one = D(dataType: .float, shape: .vector(3)), two = D(dataType: .float, shape: .vector(2)), shift = D.allocate(initializingFrom: [10, 20] as [Float], shape: .vector(2))
    let dense = BNNS.FullyConnectedLayer(input: one, output: two, weights: rowMajor, bias: shift, activation: .rectifiedLinear)!
    let twice = D.allocate(initializingFrom: [1, 0, 0, 0, 0, -10] as [Float], shape: .vector(3), batchSize: 2), answers = D.allocateUninitialized(scalarType: Float.self, shape: .vector(2), batchSize: 2)
    try dense.apply(batchSize: 2, input: twice, output: answers); same(answers.makeArray(of: Float.self, batchSize: 2)!, [11, 24, 0, 0], "a dense layer, two batches")
    check(BNNS.FullyConnectedLayer(input: two, output: one, weights: rowMajor, bias: nil, activation: .identity) == nil, "weights that don't fit")

    // Number by number.
    let a = D.allocate(initializingFrom: [1, 2, 3, 4] as [Float], shape: [2, 2]), b = D.allocate(initializingFrom: [10, 20] as [Float], shape: [1, 2])
    let add = BNNS.BinaryArithmeticLayer(inputA: a, inputADescriptorType: .sample, inputB: b, inputBDescriptorType: .constant, output: square, outputDescriptorType: .sample, function: .add)!
    try add.apply(batchSize: 1, inputA: a, inputB: b, output: square); same(floats(square), [11, 22, 13, 24], "a row added to each")
    let root = BNNS.UnaryArithmeticLayer(input: a, inputDescriptorType: .sample, output: square, outputDescriptorType: .sample, function: .square)!
    try root.apply(batchSize: 1, input: a, output: square); same(floats(square), [1, 4, 9, 16], "squares")
    try BNNS.compare(a, b, using: .less, output: square); same(floats(square), [1, 1, 1, 1], "compared")
    try BNNS.clip(to: 2...3, input: a, output: square); same(floats(square), [2, 2, 3, 3], "clipped")
    try BNNS.copyBandPart(a, to: square, lowerBandCount: 0, upperBandCount: nil); same(floats(square), [1, 2, 0, 4], "upper triangle")
    let tiled = D.allocateUninitialized(scalarType: Float.self, shape: [2, 4]); try BNNS.tile(input: a, output: tiled); same(floats(tiled), [1, 2, 1, 2, 3, 4, 3, 4], "tiled")
    let which = D.allocate(initializingFrom: [2, 0] as [Int32], shape: .vector(2)), some = D.allocateUninitialized(scalarType: Float.self, shape: [2, 2])
    try BNNS.gather(input: six, indices: which, output: some, axis: 1); same(floats(some), [3, 1, 6, 4], "gathered")
    let into = D.allocate(repeating: Float(1), shape: [2, 3]); try BNNS.scatter(input: some, indices: which, output: into, axis: 1, reductionFunction: .sum); same(floats(into), [2, 1, 4, 5, 1, 7], "scattered")
    let place = D.allocate(initializingFrom: [1, 2, 0, 1] as [Int32], shape: [2, 2]), found = D.allocateUninitialized(scalarType: Float.self, shape: .vector(2))
    try BNNS.gatherND(input: six, indices: place, output: found); same(floats(found), [6, 2], "gathered by place")
    do { try BNNS.copy(a, to: six); check(false, "sizes that don't fit") } catch { same(error as? BNNS.Error, .layerApplyFail, "sizes that don't fit") }

    // Half numbers, and whole ones with a scale.
    let half = D(flags: BNNSNDArrayFlags(0), layout: BNNSDataLayoutVector, size: (6, 0, 0, 0, 0, 0, 0, 0), stride: (0, 0, 0, 0, 0, 0, 0, 0), data: .allocate(byteCount: 12, alignment: 8), data_type: .float16, table_data: nil, table_data_type: .float, data_scale: 1, data_bias: 0)
    let odd = D.allocate(initializingFrom: [1.5, -65504, 1e-7, 1e9, 0.333251953125, 2047.9999] as [Float], shape: .vector(6)), back = D.allocateUninitialized(scalarType: Float.self, shape: .vector(6))
    try BNNS.copy(odd, to: half); try BNNS.copy(half, to: back); same(floats(back), [1.5, -65504, 1.1920929e-07, .infinity, 0.333251953125, 2048], "float16 and back")
    var scaled = D.allocate(initializingFrom: [0, 128, 255] as [UInt8], shape: .vector(3)); scaled.data_scale = 1 / 255; scaled.data_bias = -0.5
    let real = D.allocateUninitialized(scalarType: Float.self, shape: .vector(3)); try BNNS.copy(scaled, to: real); near(floats(real), [-0.5, 0.0019608, 0.5], "bytes with a scale")

    // C.
    var p = BNNSLayerParametersActivation(i_desc: one, o_desc: one, activation: BNNSActivation(function: BNNSActivationFunctionTanh), axis_flags: 0)
    let filter = BNNSFilterCreateLayerActivation(&p, nil); var out: [Float] = [0, 0, 0, 0, 0, 0]
    same(BNNSFilterApplyBatch(filter, 2, [0, 1, -1, 2, 0, 0] as [Float], 3, &out, 3), 0, "a filter runs"); near(out, [0, 0.761594, -0.761594, 0.964028, 0, 0], "tanh"); BNNSFilterDestroy(filter)
    var from = a, to = square; same(BNNSCopy(&to, &from, nil), 0, "BNNSCopy"); from = six; same(BNNSCopy(&to, &from, nil), -1, "a copy that doesn't fit")

    // Random numbers.
    let g = BNNS.RandomGenerator(method: .aesCtr, seed: 7)!, state = g.state
    let r1 = D.allocate(randomUniformUsing: g, range: Float(-1)...1, shape: .vector(1000))!; g.state = state
    let r2 = D.allocate(randomUniformUsing: g, range: Float(-1)...1, shape: .vector(1000))!; same(floats(r1), floats(r2), "the same again from the same state"); check(floats(r1).allSatisfy { abs($0) <= 1 }, "in the range")
    let n = floats(D.allocate(randomNormalUsing: g, mean: Float(5), standardDeviation: 2, shape: .vector(20000))!), mean = n.reduce(0, +) / 20000
    check(abs(mean - 5) < 0.1, "their mean"); check(abs((n.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / 20000).squareRoot() - 2) < 0.1, "their spread")
    let clock = Date(), long = D.allocate(repeating: Float(0.5), shape: .vector(51865)), much = D.allocateUninitialized(scalarType: Float.self, shape: .vector(51865))
    for _ in 0..<10 { try BNNS.applyActivation(activation: .softmax, input: long, output: much, batchSize: 1) }
    print("softmax of 51,865 numbers: \(Int(-clock.timeIntervalSinceNow * 100_000) / 1000) ms")
    finish("BNNS")
  }
}
