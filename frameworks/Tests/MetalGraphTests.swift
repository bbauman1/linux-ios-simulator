import Foundation
import Metal
import MetalPerformanceShadersGraph

private typealias T = MPSGraphTensor
nonisolated(unsafe) private let device = MTLCreateSystemDefaultDevice()!

private func data(_ v: [Float], _ s: [Int]) -> MPSGraphTensorData { MPSGraphTensorData(device: MPSGraphDevice(mtlDevice: device), data: v.withUnsafeBytes { Data($0) }, shape: s.map { NSNumber(value: $0) }, dataType: .float32) }
private func n(_ s: [Int]) -> [NSNumber] { s.map { NSNumber(value: $0) } }
private func floats(_ d: MPSGraphTensorData) -> [Float] {
  let count = d.shape.reduce(1) { $0 * $1.intValue }
  switch d.dataType {
  case .float32: var o = [Float](repeating: 0, count: count); d.mpsndarray().readBytes(&o, strideBytes: nil); return o
  case .int32: var o = [Int32](repeating: 0, count: count); d.mpsndarray().readBytes(&o, strideBytes: nil); return o.map(Float.init)
  case .complexFloat32: var o = [Float](repeating: 0, count: count * 2); d.mpsndarray().readBytes(&o, strideBytes: nil); return o
  default: var o = [UInt8](repeating: 0, count: count); d.mpsndarray().readBytes(&o, strideBytes: nil); return d.dataType == .int8 ? o.map { Float(Int8(bitPattern: $0)) } : o.map(Float.init)
  }
}
/// A few numbers that look random but never change
private func some(_ count: Int, _ seed: Int = 1) -> [Float] { (0..<count).map { k in let x = sin(Double((k + 1) * 7919 + seed * 104729)) * 43758.5453; return Float((x - x.rounded(.down)) * 2 - 1) } }
private func near(_ a: [Float], _ b: [Float], _ by: Float = 1e-4) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) <= by * max(1, abs($1)) || $0 == $1 || $0.isNaN && $1.isNaN } }

/// Builds a graph on inputs with the given shapes and runs it
private func run(_ inputs: [([Float], [Int])], unknown: Bool = false, _ go: (MPSGraph, [T]) -> T) -> (v: [Float], shape: [Int]) {
  let g = MPSGraph(), x = inputs.map { g.placeholder(shape: unknown ? n($0.1.map { _ in -1 }) : n($0.1), name: nil) }, y = go(g, x)
  let r = g.run(feeds: Dictionary(uniqueKeysWithValues: zip(x, inputs.map { data($0.0, $0.1) })), targetTensors: [y], targetOperations: nil)[y]!, s = r.shape.map(\.intValue)
  if !unknown, let told = y.shape, told.map(\.intValue) != s { check(false, "the shape \(told) told before is \(s)") }; return (floats(r), s)
}
/// Compares the gradients with what small changes of every input do
private func slope(_ name: String, _ shapes: [[Int]], by step: Float = 1e-2, _ tolerance: Float = 0.02, shift: Float = 0, _ go: (MPSGraph, [T]) -> T) {
  let g = MPSGraph(), x = shapes.map { g.placeholder(shape: n($0), name: nil) }, y = go(g, x), s = y.shape!.map(\.intValue)
  let much = g.constant(some(s.reduce(1, *), 9).withUnsafeBytes { Data($0) }, shape: y.shape!, dataType: .float32), sum = g.reductionSum(with: g.multiplication(y, much, name: nil), axes: nil, name: nil), d = g.gradients(of: sum, with: x, name: nil)
  var v = shapes.enumerated().map { k, s in some(s.reduce(1, *), k + 2).map { $0 + shift } }
  func feeds() -> [T: MPSGraphTensorData] { Dictionary(uniqueKeysWithValues: x.indices.map { (x[$0], data(v[$0], shapes[$0])) }) }
  let all = g.run(feeds: feeds(), targetTensors: x.map { d[$0]! }, targetOperations: nil)
  for k in x.indices {
    let told = floats(all[d[x[k]]!]!); if told.count != v[k].count { check(false, "\(name): the gradient of input \(k) has \(told.count) numbers"); return }; var bad = [String]()
    for j in stride(from: 0, to: v[k].count, by: max(1, v[k].count / 12)) {
      let old = v[k][j]; v[k][j] = old + step; let a = floats(g.run(feeds: feeds(), targetTensors: [sum], targetOperations: nil)[sum]!)[0]; v[k][j] = old - step; let b = floats(g.run(feeds: feeds(), targetTensors: [sum], targetOperations: nil)[sum]!)[0]; v[k][j] = old
      let real = (a - b) / (2 * step); if abs(real - told[j]) > tolerance * max(1, abs(real)) { bad.append("\(j): \(told[j]), really \(real)") }
    }
    check(bad.isEmpty, "\(name): gradient of input \(k)" + (bad.isEmpty ? "" : " at " + bad.prefix(4).joined(separator: "; ")))
  }
}

@main struct MetalGraphTests {
  static func main() {
    basics(); shapes(); images(); control(); layers(); transforms(); training(); inOrder(); measured(); finish("MPSGraph")
  }

  static func basics() {
    let a: [Float] = [1, 2, 3, 4, 5, 6]
    check(run([(a, [2, 3]), ([10, 20, 30], [3])]) { $0.addition($1[0], $1[1], name: nil) }.v == [11, 22, 33, 14, 25, 36], "adding with broadcasting")
    check(run([(a, [2, 3]), ([10, 20, 30], [3])], unknown: true) { $0.addition($1[0], $1[1], name: nil) }.v == [11, 22, 33, 14, 25, 36], "the same without knowing the shapes")
    let r = run([(a, [2, 3])]) { $0.reductionSum(with: $1[0], axis: 1, name: nil) }; check(r.v == [6, 15] && r.shape == [2, 1], "a sum along an axis")
    check(run([(a, [2, 3])]) { $0.mean(of: $1[0], axes: [0], name: nil) }.v == [2.5, 3.5, 4.5], "means"); check(near(run([(a, [2, 3])]) { $0.variance(of: $1[0], axes: [1], name: nil) }.v, [2.0 / 3, 2.0 / 3]), "variances")
    check(run([([3, 9, 1, 9], [4])]) { $0.reductionArgMaximum(with: $1[0], axis: 0, name: nil) }.v == [1], "the first of the largest")
    check(near(run([([1, 2, 3], [1, 3])]) { $0.softMax(with: $1[0], axis: -1, name: nil) }.v, [0.09003057, 0.24472848, 0.66524094]), "soft max")
    check(run([(a, [2, 3]), (a, [3, 2])]) { $0.matrixMultiplication(primary: $1[0], secondary: $1[1], name: nil) }.v == [22, 28, 49, 64], "a matrix product")
    check(run([([4, 7, 2, 6], [2, 2])]) { $0.inverse(input: $1[0], name: nil) }.v.map { ($0 * 100).rounded() } == [60, -70, -20, 40], "an inverse")
    check(run([([-3.5, 3.5, -7, 7], [4])]) { $0.floorModulo($1[0], $0.constant(3, dataType: .float32), name: nil) }.v == [2.5, 0.5, 2, 1], "floor modulo")
    check(run([([-1.5, -0.5, 0.5, 1.5], [4])]) { $0.rint(with: $1[0], name: nil) }.v == [-2, 0, 0, 2] && run([([-1.5, -0.5, 0.5, 1.5], [4])]) { $0.round(with: $1[0], name: nil) }.v == [-2, -1, 1, 2], "rounding")
    check(run([([3, 1, 2, 9, 8, 7], [2, 3])]) { $0.sort($1[0], axis: 1, descending: true, name: nil) }.v == [3, 2, 1, 9, 8, 7], "sorting"); check(run([([3, 1, 2], [3])]) { $0.argSort($1[0], axis: 0, name: nil) }.v == [1, 2, 0], "sorting places")
    check(run([([3, 1, 2, 5], [4])]) { $0.topK($1[0], k: 2, name: nil)[1] }.v == [3, 0], "the largest two"); check(run([(a, [6])]) { $0.cumulativeSum($1[0], axis: 0, exclusive: true, reverse: true, name: nil) }.v == [20, 18, 15, 11, 6, 0], "sums from the end")
    check(run([([1.9, -1.9, 300, -5], [4])]) { $0.cast($1[0], to: .int8, name: nil) }.v[..<2] == [1, -1], "a cast cuts off")
    check(run([([1, 0, 1], [3])]) { $0.select(predicate: $0.cast($1[0], to: .bool, name: nil), trueTensor: $1[0], falseTensor: $0.constant(7, dataType: .float32), name: nil) }.v == [1, 7, 1], "choosing")
    check(run([([1, 2, 3, 4], [4])]) { g, x in let i = g.cast(x[0], to: .int32, name: nil); return g.bitwiseXOR(i, g.constant(6, dataType: .int32), name: nil) }.v == [7, 4, 5, 2], "exclusive or")
    check(run([([3, 4], [1]), ([3, 4], [1])].map { ([$0.0[0]], $0.1) }) { g, x in g.absolute(with: g.complexTensor(realTensor: x[0], imaginaryTensor: g.constant(4, dataType: .float32), name: nil), name: nil) }.v == [5], "a complex number's size")
    slope("sine and exponent", [[5]]) { $0.sin(with: $0.exponent(with: $1[0], name: nil), name: nil) }; slope("division with broadcasting", [[2, 3], [3]], shift: 3) { $0.division($1[0], $1[1], name: nil) }
    slope("power", [[4], [4]], shift: 2) { $0.power($1[0], $1[1], name: nil) }; slope("matrix products", [[2, 3, 4], [4, 2]]) { $0.matrixMultiplication(primary: $1[0], secondary: $1[1], name: nil) }
    slope("soft max", [[2, 5]]) { $0.softMax(with: $1[0], axis: 1, name: nil) }; slope("variance", [[3, 4]]) { $0.variance(of: $1[0], axes: [0, 1], name: nil) }; slope("an inverse", [[3, 3]], by: 1e-3, 0.05, shift: 0) { g, x in g.inverse(input: g.addition(x[0], g.bandPart(g.constant(3, shape: [3, 3], dataType: .float32), numLower: 0, numUpper: 0, name: nil), name: nil), name: nil) }
    slope("largest of two", [[6], [6]]) { $0.maximum($1[0], $1[1], name: nil) }; slope("a product along an axis", [[2, 3]], shift: 2) { $0.reductionProduct(with: $1[0], axis: 1, name: nil) }; slope("the largest", [[3, 4]]) { $0.reductionMaximum(with: $1[0], axis: 0, name: nil) }
    slope("a sorted tensor", [[8]]) { $0.sort($1[0], axis: 0, name: nil) }; slope("running products", [[5]], shift: 2) { $0.cumulativeProduct($1[0], axis: 0, name: nil) }; slope("tanh, sigmoid and erf", [[5]]) { $0.erf(with: $0.tanh(with: $0.sigmoid(with: $1[0], name: nil), name: nil), name: nil) }
    slope("leaky ReLU", [[7]]) { $0.leakyReLU(with: $1[0], alpha: 0.1, name: nil) }; slope("attention", [[1, 3, 4], [1, 5, 4], [1, 5, 2]]) { $0.scaledDotProductAttention(query: $1[0], key: $1[1], value: $1[2], scale: 0.5, name: nil) }
    slope("normalizing", [[4, 3], [3], [3]]) { g, x in g.normalize(x[0], mean: g.mean(of: x[0], axes: [0], name: nil), variance: g.variance(of: x[0], axes: [0], name: nil), gamma: x[1], beta: x[2], epsilon: 0.01, name: nil) }
  }

  static func shapes() {
    let a = (0..<24).map(Float.init)
    check(run([(a, [2, 3, 4])]) { $0.transpose($1[0], permutation: [2, 0, 1], name: nil) }.v[..<7] == [0, 4, 8, 12, 16, 20, 1], "turning dimensions"); check(run([(a, [2, 3, 4])], unknown: true) { $0.reshape($1[0], shape: [-1, 6], name: nil) }.shape == [4, 6], "a length that follows from the rest")
    let s = run([(a, [4, 6])]) { $0.sliceTensor($1[0], starts: [-1, 1], ends: [-4, 6], strides: [-2, 2], name: nil) }; check(s.v == [19, 21, 23, 7, 9, 11] && s.shape == [2, 3], "a slice backward")
    check(run([(a, [4, 6])]) { $0.sliceTensor($1[0], starts: [2, 0], ends: [3, 0], strides: [1, 1], startMask: 0, endMask: 2, squeezeMask: 1, name: nil) }.shape == [6], "a slice with masks")
    check(run([(a, [4, 6]), ([-1, -2], [2, 1])]) { $0.sliceUpdateDataTensor($1[0], update: $1[1], starts: [1, 5], ends: [3, 6], strides: [1, 1], name: nil) }.v[11] == -1, "changing a slice")
    check(run([([1, 2, 3], [3]), ([4, 5, 6], [3])]) { $0.concatTensors($1, dimension: 0, interleave: true, name: nil) }.v == [1, 4, 2, 5, 3, 6], "taking turns"); check(run([(a, [2, 3, 4])]) { $0.split($1[0], splitSizes: [1, 3], axis: 2, name: nil)[1] }.v[..<4] == [1, 2, 3, 5], "splitting")
    check(run([([1, 2, 3], [3])]) { $0.padTensor($1[0], with: .reflect, leftPadding: [2], rightPadding: [2], constantValue: 0, name: nil) }.v == [3, 2, 1, 2, 3, 2, 1], "a mirrored edge"); check(run([([1, 2, 3], [3])]) { $0.padTensor($1[0], with: .symmetric, leftPadding: [2], rightPadding: [2], constantValue: 0, name: nil) }.v == [2, 1, 1, 2, 3, 3, 2], "an edge mirrored with itself")
    check(run([([1, 2, 3], [3])]) { $0.padTensor($1[0], with: .antiPeriodic, leftPadding: [2], rightPadding: [1], constantValue: 0, name: nil) }.v == [-2, -3, 1, 2, 3, -1], "repeating with changing signs")
    func ints(_ g: MPSGraph, _ v: [Int32], _ s: [Int]) -> T { g.constant(v.withUnsafeBytes { Data($0) }, shape: n(s), dataType: .int32) }
    check(run([(a, [4, 6])]) { $0.gather(withUpdatesTensor: $1[0], indicesTensor: ints($0, [3, 0], [2]), axis: 1, batchDimensions: 0, name: nil) }.v == [3, 0, 9, 6, 15, 12, 21, 18], "gathering columns"); check(run([(a, [4, 6])]) { $0.gatherND(withUpdatesTensor: $1[0], indicesTensor: ints($0, [3, 1, 0, 2], [2, 2]), batchDimensions: 0, name: nil) }.v == [19, 2], "gathering single numbers")
    check(run([(a, [4, 6])]) { $0.gatherND(withUpdatesTensor: $1[0], indicesTensor: ints($0, [1, 2, 3, 4], [4, 1]), batchDimensions: 1, name: nil) }.v == [1, 8, 15, 22], "one from each row"); check(run([(a, [4, 6])]) { $0.gatherAlongAxis(0, updates: $1[0], indices: ints($0, [3, 9], [1, 2]), name: nil) }.v == [18, 0], "nothing from outside")
    check(run([([0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3], [4, 3]), ([1, 2, 3, 4, 5, 6], [2, 3])]) { $0.scatterAlongAxis(0, data: $1[0], updates: $1[1], indices: ints($0, [2, 1, 0, 1, 3, 2], [2, 3]), mode: .add, name: nil) }.v == [0, 0, 3, 5, 3, 1, 3, 2, 8, 3, 8, 3], "scattering, as in Apple's example")
    check(run([([1, 2, 3], [3])]) { $0.scatterND(withUpdatesTensor: $1[0], indicesTensor: ints($0, [4, 1, 4], [3, 1]), shape: [6], batchDimensions: 0, name: nil) }.v == [0, 2, 0, 0, 4, 0], "adding up what meets"); check(run([([1, 0, 3, 0, 10, 0], [2, 3])]) { $0.nonZeroIndices($1[0], name: nil) }.v == [0, 0, 0, 2, 1, 1], "where numbers aren't zero")
    check(run([([1, 0], [2])]) { $0.oneHot(withIndicesTensor: $0.cast($1[0], to: .int32, name: nil), depth: 3, name: nil) }.v == [0, 1, 0, 1, 0, 0], "one hot"); check(run([([], [0])]) { g, _ in g.coordinate(alongAxis: 0, withShape: [3, 2], name: nil) }.v == [0, 0, 1, 1, 2, 2], "coordinates")
    let d = run([(a[..<16].map { $0 }, [1, 4, 2, 2])]) { $0.depth(toSpace2DTensor: $1[0], widthAxis: 3, heightAxis: 2, depthAxis: 1, blockSize: 2, usePixelShuffleOrder: true, name: nil) }; check(d.v == [0, 4, 1, 5, 8, 12, 9, 13, 2, 6, 3, 7, 10, 14, 11, 15] && d.shape == [1, 1, 4, 4], "pixel shuffle")
    let e = run([(some(32), [1, 4, 4, 2])]) { g, x in g.depth(toSpace2DTensor: g.space(toDepth2DTensor: x[0], widthAxis: 2, heightAxis: 1, depthAxis: 3, blockSize: 2, usePixelShuffleOrder: false, name: nil), widthAxis: 2, heightAxis: 1, depthAxis: 3, blockSize: 2, usePixelShuffleOrder: false, name: nil) }; check(e.v == some(32), "blocks to depth and back")
    slope("slices", [[4, 5]]) { $0.sliceTensor($1[0], starts: [3, 1], ends: [0, 5], strides: [-1, 2], name: nil) }; slope("joining", [[2, 3], [2, 1]]) { $0.concatTensors($1, dimension: -1, name: nil) }; slope("splitting", [[2, 5]]) { g, x in let s = g.split(x[0], splitSizes: [2, 3], axis: 1, name: nil); return g.multiplication(g.reductionSum(with: s[0], axis: 1, name: nil), s[1], name: nil) }
    slope("mirrored edges", [[3, 4]]) { $0.padTensor($1[0], with: .reflect, leftPadding: [1, 2], rightPadding: [2, 0], constantValue: 0, name: nil) }; slope("gathering", [[3, 4]]) { $0.gather(withUpdatesTensor: $1[0], indicesTensor: ints($0, [1, 1, 3], [3]), axis: 1, batchDimensions: 0, name: nil) }
    slope("scattering onto data", [[4], [3]]) { $0.scatterWithData($1[0], updates: $1[1], indices: ints($0, [1, 1, 3], [3]), axis: 0, mode: .add, name: nil) }; slope("changing a slice", [[3, 4], [1, 4]]) { $0.sliceUpdateDataTensor($1[0], update: $1[1], starts: [1, 0], ends: [2, 4], strides: [1, 1], name: nil) }
    slope("tiles", [[2, 3]]) { $0.tileTensor($1[0], withMultiplier: [2, 3], name: nil) }; slope("space to batch", [[1, 4, 4, 1]]) { $0.spaceToBatch($1[0], spatialAxes: [1, 2], batchAxis: 0, blockDimensions: [2, 2], usePixelShuffleOrder: false, name: nil) }
  }

  static func images() {
    let one = MPSGraphConvolution2DOpDescriptor(strideInX: 1, strideInY: 1, dilationRateInX: 1, dilationRateInY: 1, groups: 1, paddingStyle: .TF_VALID, dataLayout: .NCHW, weightsLayout: .OIHW)!
    let a = (1...9).map(Float.init); check(run([(a, [1, 1, 3, 3]), ([1, 2, 3, 4], [1, 1, 2, 2])]) { $0.convolution2D($1[0], weights: $1[1], descriptor: one, name: nil) }.v == [37, 47, 67, 77], "a convolution")
    let two = one.copy() as! MPSGraphConvolution2DOpDescriptor; two.strideInX = 2; two.strideInY = 2; two.paddingStyle = .TF_SAME; let r = run([(a, [1, 1, 3, 3]), ([1, 1, 1, 1], [1, 1, 2, 2])]) { $0.convolution2D($1[0], weights: $1[1], descriptor: two, name: nil) }; check(r.v == [12, 9, 15, 9] && r.shape == [1, 1, 2, 2], "same size with steps of two")
    check(run([([1, 2, 3, 4], [1, 1, 2, 2]), ([1, 1, 1, 1], [1, 1, 2, 2])]) { $0.convolutionTranspose2D($1[0], weights: $1[1], outputShape: [1, 1, 3, 3], descriptor: one, name: nil) }.v == [1, 3, 2, 4, 10, 6, 3, 7, 4], "a transposed convolution")
    // The same numbers in the other layout
    let x = some(2 * 4 * 5 * 6), w = some(6 * 2 * 3 * 3, 3), g = MPSGraphConvolution2DOpDescriptor(strideInX: 2, strideInY: 1, dilationRateInX: 1, dilationRateInY: 2, groups: 2, paddingLeft: 1, paddingRight: 2, paddingTop: 1, paddingBottom: 0, paddingStyle: .explicit, dataLayout: .NCHW, weightsLayout: .OIHW)!, h = g.copy() as! MPSGraphConvolution2DOpDescriptor; h.dataLayout = .NHWC; h.weightsLayout = .HWIO
    let p = run([(x, [2, 4, 5, 6]), (w, [6, 2, 3, 3])]) { $0.convolution2D($1[0], weights: $1[1], descriptor: g, name: nil) }, q = run([(x, [2, 4, 5, 6]), (w, [6, 2, 3, 3])]) { m, t in m.transpose(m.convolution2D(m.transpose(t[0], permutation: [0, 2, 3, 1], name: nil), weights: m.transpose(t[1], permutation: [2, 3, 1, 0], name: nil), descriptor: h, name: nil), permutation: [0, 3, 1, 2], name: nil) }
    var by = [Float](); for b in 0..<2 { for c in 0..<6 { for i in 0..<2 { for j in 0..<4 { var s: Float = 0; for k in 0..<2 { for u in 0..<3 { for v in 0..<3 { let y = i + u * 2 - 1, z = j * 2 + v - 1; if y >= 0, y < 5, z >= 0, z < 6 { s += x[((b * 4 + c / 3 * 2 + k) * 5 + y) * 6 + z] * w[((c * 2 + k) * 3 + u) * 3 + v] } } } }; by.append(s) } } } }
    check(near(p.v, by), "groups, steps, gaps and edges"); check(near(q.v, by), "the same in the other layout")
    slope("a convolution with groups", [[1, 4, 5, 6], [6, 2, 3, 3]]) { $0.convolution2D($1[0], weights: $1[1], descriptor: g, name: nil) }; slope("a transposed convolution", [[1, 2, 2, 2], [2, 3, 3, 3]]) { $0.convolutionTranspose2D($1[0], weights: $1[1], outputShape: [1, 3, 4, 3], descriptor: two, name: nil) }
    let deep = MPSGraphDepthwiseConvolution2DOpDescriptor(dataLayout: .NHWC, weightsLayout: .HWIO)!; deep.paddingStyle = .TF_SAME; slope("each channel on its own", [[1, 4, 3, 2], [3, 3, 2, 2]]) { $0.depthwiseConvolution2D($1[0], weights: $1[1], descriptor: deep, name: nil) }
    let solid = MPSGraphConvolution3DOpDescriptor(strideInX: 1, strideInY: 2, strideInZ: 1, dilationRateInX: 1, dilationRateInY: 1, dilationRateInZ: 1, groups: 1, paddingStyle: .TF_SAME, dataLayout: .NCDHW, weightsLayout: .OIDHW)!; slope("three dimensions", [[1, 2, 3, 4, 3], [2, 2, 2, 3, 2]]) { $0.convolution3D($1[0], weights: $1[1], descriptor: solid, name: nil) }
    slope("three dimensions, each channel on its own", [[2, 3, 3, 3], [2, 2, 2, 2]]) { $0.depthwiseConvolution3D($1[0], weights: $1[1], descriptor: MPSGraphDepthwiseConvolution3DOpDescriptor(paddingStyle: .TF_SAME)!, name: nil) }

    let pool = MPSGraphPooling2DOpDescriptor(kernelWidth: 2, kernelHeight: 2, strideInX: 1, strideInY: 1, paddingStyle: .TF_VALID, dataLayout: .NCHW)!; pool.returnIndicesMode = .globalFlatten2D
    check(run([(a, [1, 1, 3, 3])]) { $0.maxPooling2D(withSourceTensor: $1[0], descriptor: pool, name: nil) }.v == [5, 6, 8, 9], "the largest of four"); check(run([(a, [1, 1, 3, 3])]) { $0.maxPooling2DReturnIndices($1[0], descriptor: pool, name: nil)[1] }.v == [4, 5, 7, 8], "and where they are")
    let local = pool.copy() as! MPSGraphPooling2DOpDescriptor; local.returnIndicesMode = .localFlatten2D; for d in [pool, local] { check(run([(a, [1, 1, 3, 3])]) { g, x in let y = g.maxPooling2DReturnIndices(x[0], descriptor: d, name: nil); return g.maxPooling2DGradient(withGradientTensor: y[0], indicesTensor: y[1], outputShape: [1, 1, 3, 3], descriptor: d, name: nil) }.v == [0, 0, 0, 0, 5, 6, 0, 8, 9], "back by their places, \(d.returnIndicesMode)") }
    let same = pool.copy() as! MPSGraphPooling2DOpDescriptor; same.paddingStyle = .TF_SAME; check(run([(a, [1, 1, 3, 3])]) { $0.avgPooling2D(withSourceTensor: $1[0], descriptor: same, name: nil) }.v == [3, 4, 4.5, 6, 7, 7.5, 7.5, 8.5, 9], "means at the edge"); same.includeZeroPadToAverage = true; check(run([(a, [1, 1, 3, 3])]) { $0.avgPooling2D(withSourceTensor: $1[0], descriptor: same, name: nil) }.v[8] == 2.25, "means with the edge as zeros")
    slope("largest", [[1, 2, 4, 4]], by: 1e-3, 0.05) { $0.maxPooling2D(withSourceTensor: $1[0], descriptor: pool, name: nil) }; slope("means", [[1, 2, 4, 4]]) { $0.avgPooling2D(withSourceTensor: $1[0], descriptor: same, name: nil) }; let four = MPSGraphPooling4DOpDescriptor(kernelSizes: [1, 2, 2, 1], paddingStyle: .TF_VALID)!; slope("lengths", [[1, 3, 3, 2]], shift: 2) { $0.L2NormPooling4D($1[0], descriptor: four, name: nil) }

    let small: [Float] = [1, 2, 3, 4]; func grow(_ mode: MPSGraphResizeMode, _ c: Bool, _ k: Bool) -> [Float] { run([(small, [1, 1, 2, 2])]) { $0.resize($1[0], size: [2, 4], mode: mode, centerResult: c, alignCorners: k, layout: .NCHW, name: nil) }.v }
    check(near(grow(.bilinear, true, false), [1, 1.25, 1.75, 2, 3, 3.25, 3.75, 4]), "larger, centered"); check(near(grow(.bilinear, false, true), [1, 4.0 / 3, 5.0 / 3, 2, 3, 10.0 / 3, 11.0 / 3, 4]), "larger, corner to corner"); check(near(grow(.bilinear, false, false), [1, 1.5, 2, 2, 3, 3.5, 4, 4]), "larger, from the corner"); check(grow(.nearest, true, false) == [1, 1, 2, 2, 3, 3, 4, 4], "larger without mixing")
    slope("resizing", [[1, 2, 3, 3]]) { $0.resize($1[0], size: [5, 2], mode: .bilinear, centerResult: true, alignCorners: false, layout: .NCHW, name: nil) }
    check(near(run([(small, [1, 1, 2, 2]), ([0, 0, -1, -1, 1, -1, 3, 0], [1, 2, 2, 2])]) { $0.sampleGrid(withSourceTensor: $1[0], coordinateTensor: $1[1], layout: .NCHW, normalizeCoordinates: true, relativeCoordinates: false, alignCorners: true, paddingMode: .constant, samplingMode: .bilinear, constantValue: 0, name: nil) }.v, [2.5, 1, 2, 0]), "reading at coordinates")
    let cross = MPSGraphStencilOpDescriptor(explicitPadding: [0, 0, 0, 0, 1, 1, 1, 1])!; check(run([(a, [1, 1, 3, 3]), ([0, 1, 0, 1, -4, 1, 0, 1, 0], [1, 1, 3, 3])]) { $0.stencil(withSourceTensor: $1[0], weightsTensor: $1[1], descriptor: cross, name: nil) }.v[4] == 0, "a stencil"); slope("a stencil", [[1, 1, 3, 3], [1, 1, 3, 3]]) { $0.stencil(withSourceTensor: $1[0], weightsTensor: $1[1], descriptor: cross, name: nil) }
    let columns = MPSGraphImToColOpDescriptor(kernelWidth: 2, kernelHeight: 2, strideInX: 1, strideInY: 1, dilationRateInX: 1, dilationRateInY: 1, dataLayout: .NCHW)!; check(run([(a, [1, 1, 3, 3])]) { g, x in g.colToIm(g.imToCol(x[0], descriptor: columns, name: nil), outputShape: [1, 1, 3, 3], descriptor: columns, name: nil) }.v == [1, 4, 3, 8, 20, 12, 7, 16, 9], "to columns and back")
  }

  static func control() {
    let g = MPSGraph(), x = g.placeholder(shape: [1], name: "x"), zero = g.constant(0, dataType: .float32)
    let r = g.if(g.greaterThan(x, zero, name: nil), then: { [g.scaledForTest(x, 2)] }, else: { [g.scaledForTest(x, -3)] }, name: nil)[0]
    func at(_ v: Float, _ t: T) -> Float { floats(g.run(feeds: [x: data([v], [1])], targetTensors: [t], targetOperations: nil)[t]!)[0] }; check(at(5, r) == 10 && at(-5, r) == 15, "one of two ways")
    let loop = g.for(numberOfIterations: g.constant(5, dataType: .int32), initialBodyArguments: [x], body: { i, a in [g.addition(a[0], g.cast(i, to: .float32, name: nil), name: nil)] }, name: nil)[0]; check(at(1, loop) == 11, "a loop that counts")
    let until = g.while(initialInputs: [x], before: { i, out in out.add(i[0]); return g.lessThan(i[0], g.constant(100, dataType: .float32), name: nil) }, after: { [g.scaledForTest($0[0], 3)] }, name: nil)[0]; check(at(2, until) == 162, "a loop until something holds")
    let v = g.variable(with: [Float(1)].withUnsafeBytes { Data($0) }, shape: [1], dataType: .float32, name: nil), add = g.assign(v, tensor: g.addition(v, x, name: nil), name: nil)
    for _ in 0..<3 { _ = g.run(feeds: [x: data([4], [1])], targetTensors: [], targetOperations: [add]) }; check(at(0, v) == 13, "a variable that grows")
    let after = g.controlDependency(with: [add], dependentBlock: { [g.read(v, name: nil)] }, name: nil)[0]; check(at(7, after) == 20, "reading after assigning")

    // Through a queue, a command buffer and a compiled graph
    let queue = device.makeCommandQueue()!, buffer = MPSCommandBuffer(commandBuffer: queue.makeCommandBuffer()!), out = g.encode(to: buffer, feeds: [x: data([2], [1])], targetTensors: [loop], targetOperations: nil, executionDescriptor: nil)
    check(floats(out[loop]!) == [0], "nothing yet before the commit"); buffer.commit(); buffer.waitUntilCompleted(); check(floats(out[loop]!) == [12], "a graph in a command buffer")
    let ready = g.compile(with: nil, feeds: [x: MPSGraphShapedType(shape: [1], dataType: .float32)], targetTensors: [loop, r], targetOperations: nil, compilationDescriptor: nil), results = ready.run(with: queue, inputs: [data([1], [1])], results: nil, executionDescriptor: nil); check(results.map { floats($0)[0] } == [11, 2] && ready.feedTensors == [x], "a compiled graph")
    let told = MPSGraphExecutionDescriptor(), event = device.makeSharedEvent()!; nonisolated(unsafe) var seen: Float = 0; let done = DispatchSemaphore(value: 0); told.wait(for: event, value: 3); told.signal(event, atExecutionEvent: .completed, value: 4); told.completionHandler = { r, _ in seen = floats(r[loop]!)[0]; done.signal() }
    _ = g.runAsync(with: queue, feeds: [x: data([1], [1])], targetTensors: [loop], targetOperations: nil, executionDescriptor: told); check(seen == 0, "waiting for an event"); event.signaledValue = 3; done.wait(); check(seen == 11 && event.wait(untilSignaledValue: 4, timeoutMS: 1000), "done after the event")
    let bytes = device.makeBuffer(length: 32)!, d = MPSGraphTensorData(bytes, shape: [2, 2], dataType: .float32, rowBytes: 16); bytes.contents().storeBytes(of: 7, toByteOffset: 16, as: Float.self); check(floats(d) == [0, 0, 7, 0], "a buffer with gaps between rows")
    g.run(with: queue, feeds: [:], targetOperations: nil, resultsDictionary: [g.constant(3, shape: [2, 2], dataType: .float32): d]); check(bytes.contents().load(fromByteOffset: 20, as: Float.self) == 3, "results into a buffer")
  }

  static func usual(_ d: MPSGraphLSTMDescriptor) -> MPSGraphLSTMDescriptor { d.inputGateActivation = .sigmoid; d.forgetGateActivation = .sigmoid; d.outputGateActivation = .sigmoid; d.cellGateActivation = .tanh; d.activation = .tanh; return d }
  /// The results on Apple's iOS 18.0 simulator
  static func measured() {
    let count = { (n: Int) in (0..<n).map { Float($0 + 1) } }, at: [Float] = [-0.5, 0.25, 0, 0, 0.5, 0.75, 1, -1, 1.25, 2, 3, 1]
    for (normal, relative, right) in [(false, false, [1.125, 1, 5.25, 0, 12.25, 9]), (false, true, [1.125, 3, 4.375, 12, 0, 0]), (true, true, [0, 1.5, 0, 10.5, 0, 0])] as [(Bool, Bool, [Float])] {
      let r = run([(count(20), [1, 4, 5, 1]), (at, [1, 2, 3, 2])]) { $0.sampleGrid(withSourceTensor: $1[0], coordinateTensor: $1[1], layout: .NHWC, normalizeCoordinates: normal, relativeCoordinates: relative, alignCorners: false, paddingMode: .zero, samplingMode: .bilinear, constantValue: 0, name: nil) }.v
      check(near(r, right), "a sampling grid, normalized \(normal), relative \(relative): \(r)")
    }
    let d = MPSGraphImToColOpDescriptor(kernelWidth: 2, kernelHeight: 2, strideInX: 1, strideInY: 1, dilationRateInX: 1, dilationRateInY: 1, dataLayout: .NHWC)!, columns = run([(count(24), [1, 3, 4, 2])]) { $0.imToCol($1[0], descriptor: d, name: nil) }
    check(columns.shape == [1, 8, 6] && near(Array(columns.v.prefix(12)), [1, 3, 5, 9, 11, 13, 3, 5, 7, 11, 13, 15]), "channels come before places in columns: \(columns.shape)")
    let back = MPSGraphSingleGateRNNDescriptor(); back.reverse = true
    let steps = run([([1, 2, 4], [3, 1, 1]), ([1], [1, 1]), ([1], [1, 1])]) { $0.singleGateRNN($1[0], recurrentWeight: $1[1], inputWeight: $1[2], bias: nil, initState: nil, descriptor: back, name: nil)[0] }.v
    check(near(steps, [4, 6, 7]), "a layer that runs backward starts with the last step, and does nothing to its numbers unless told: \(steps)")
  }
  static func layers() {
    let s = [3, 2, 4], w = [2, 4]; let simple = MPSGraphSingleGateRNNDescriptor(); simple.activation = .tanh
    // By hand: two steps with one unit
    let one = run([([1, 2], [2, 1, 1]), ([0.5], [1, 1]), ([2], [1, 1]), ([0.1], [1])]) { $0.singleGateRNN($1[0], recurrentWeight: $1[1], inputWeight: $1[2], bias: $1[3], initState: nil, descriptor: simple, name: nil)[0] }.v, h = tanhf(2.1); check(near(one, [h, tanhf(4.1 + 0.5 * h)]), "a simple recurrent layer")
    func sig(_ x: Float) -> Float { 1 / (1 + expf(-x)) }
    let r: [Float] = [0.1, 0.2, 0.3, 0.4], i: [Float] = [1, -1, 0.5, 2], d = usual(MPSGraphLSTMDescriptor()), long = run([([1, 2], [2, 1, 1]), (r, [4, 1]), (i, [4, 1])]) { $0.LSTM($1[0], recurrentWeight: $1[1], inputWeight: $1[2], bias: nil, initState: nil, initCell: nil, descriptor: d, name: nil)[0] }.v
    var c: Float = 0, y: Float = 0; var byHand = [Float](); for x: Float in [1, 2] { let z = zip(r, i).map { $0 * y + $1 * x }; c = sig(z[1]) * c + sig(z[0]) * tanhf(z[2]); y = sig(z[3]) * tanhf(c); byHand.append(y) }; check(near(long, byHand), "an LSTM")
    slope("a simple recurrent layer", [s, [2, 2], w, [2], [2, 2]]) { $0.singleGateRNN($1[0], recurrentWeight: $1[1], inputWeight: $1[2], bias: $1[3], initState: $1[4], descriptor: simple, name: nil)[0] }
    slope("an LSTM", [s, [8, 2], [8, 4], [8], [2, 2], [2, 2]]) { $0.LSTM($1[0], recurrentWeight: $1[1], inputWeight: $1[2], bias: $1[3], initState: $1[4], initCell: $1[5], descriptor: d, name: nil)[0] }
    let both = MPSGraphGRUDescriptor(); both.updateGateActivation = .sigmoid; both.resetGateActivation = .sigmoid; both.outputGateActivation = .tanh; both.bidirectional = true; both.training = true; both.resetAfter = true; slope("a GRU in both directions", [s, [2, 6, 2], [12, 4], [12], [2, 4], [4]]) { $0.GRU($1[0], recurrentWeight: $1[1], inputWeight: $1[2], bias: $1[3], initState: $1[4], mask: nil, secondaryBias: $1[5], descriptor: both, name: nil)[0] }
    let g = MPSGraph(); d.bidirectional = true; d.training = true; let x = g.placeholder(shape: n(s), name: nil), out = g.LSTM(x, recurrentWeight: g.constant(0.1, shape: [2, 8, 2], dataType: .float32), inputWeight: g.constant(0.2, shape: [16, 4], dataType: .float32), bias: nil, initState: nil, initCell: nil, descriptor: d, name: nil)
    check(out.map { $0.shape! } == [[3, 2, 4], [3, 2, 4], [3, 2, 16]], "the shapes of an LSTM in both directions"); let back = g.LSTMGradients(x, recurrentWeight: g.constant(0.1, shape: [2, 8, 2], dataType: .float32), sourceGradient: out[0], zState: out[2], cellOutputFwd: out[1], inputWeight: g.constant(0.2, shape: [16, 4], dataType: .float32), bias: nil, initState: nil, initCell: nil, descriptor: d, name: nil); check(back.map { $0.shape! } == [[3, 2, 4], [2, 8, 2], [16, 4]], "and of its gradients")
  }

  static func transforms() {
    let f = MPSGraphFFTDescriptor(), back = MPSGraphFFTDescriptor(); back.inverse = true; back.scalingMode = .size
    check(near(run([([1, 2, 3, 4], [4])]) { $0.fastFourierTransform($1[0], axes: [0], descriptor: f, name: nil) }.v, [10, 0, -2, 2, -2, 0, -2, -2]), "a Fourier transform")
    for l in [8, 7, 12, 1] { let x = some(3 * l); check(near(run([(x, [3, l])]) { g, v in let o = back.copy() as! MPSGraphFFTDescriptor; o.roundToOddHermitean = l & 1 == 1; return g.HermiteanToRealFFT(g.realToHermiteanFFT(v[0], axes: [0, 1], descriptor: f, name: nil), axes: [0, 1], descriptor: o, name: nil) }.v, x, 1e-5), "\(l) numbers there and back") }
    let r = run([([1, 2, 3, 4, 5, 6], [6])]) { $0.realToHermiteanFFT($1[0], axes: [0], descriptor: f, name: nil) }; check(r.shape == [4] && near(r.v, [21, 0, -3, 5.196152, -3, 1.7320508, -3, 0]), "only half of it")
    slope("a Fourier transform", [[2, 6]]) { g, x in g.absoluteSquare(tensor: g.fastFourierTransform(x[0], axes: [1], descriptor: f, name: nil), name: nil) }; slope("half a Fourier transform", [[2, 6]]) { g, x in g.absoluteSquare(tensor: g.realToHermiteanFFT(x[0], axes: [0, 1], descriptor: f, name: nil), name: nil) }
    slope("a Fourier transform to real numbers", [[2, 4], [2, 4]]) { g, x in g.HermiteanToRealFFT(g.complexTensor(realTensor: x[0], imaginaryTensor: x[1], name: nil), axes: [0, 1], descriptor: f, name: nil) }

    // The published test values of Philox 4x32-10
    let known = MPSGraph(), state = known.randomPhiloxStateTensor(withCounterLow: 0, counterHigh: 0, key: 0, name: nil), all = MPSGraphRandomOpDescriptor(distribution: .uniform, dataType: .float32)!, u = known.randomTensor(withShape: [4], descriptor: all, stateTensor: state, name: nil)
    check(near(floats(known.run(feeds: [:], targetTensors: [u[0]], targetOperations: nil)[u[0]]!), [0x6627_e8d5, 0xe169_c58d, 0xbc57_ac4c, 0x9b00_dbd8].map { Float(Double(($0 as UInt64) & 0x7f_ffff) / 8388608) }, 1e-6), "random numbers after Philox")
    // Measured on Apple's simulator, from the state 1 to 7
    func drawn(_ how: MPSGraphRandomDistribution, _ type: MPSDataType = .float32, box: Bool = false) -> (v: [Float], state: [Float]) {
      let g = MPSGraph(), d = MPSGraphRandomOpDescriptor(distribution: how, dataType: type)!, s = g.placeholder(shape: [7], dataType: .int32, name: nil); if box { d.samplingMethod = .boxMuller }; if how == .truncatedNormal { d.min = -1; d.max = 1 }; if type == .int32 { d.minInteger = 0; d.maxInteger = 1000 }
      let o = g.randomTensor(withShape: [11], descriptor: d, stateTensor: s, name: nil), f = o.map { g.cast($0, to: .float32, name: nil) }, words: [Int32] = [1, 2, 3, 4, 5, 6, 7]
      let r = g.run(feeds: [s: MPSGraphTensorData(device: MPSGraphDevice(mtlDevice: device), data: words.withUnsafeBytes { Data($0) }, shape: [7], dataType: .int32)], targetTensors: f, targetOperations: nil); return (floats(r[f[0]]!), floats(r[f[1]]!))
    }
    check(drawn(.uniform, .int32).v == [638, 988, 130, 245, 134, 587, 224, 68, 855, 307, 356] && drawn(.uniform).state == [1, 2818, 3, 4, 5, 6, 7], "whole random numbers as Apple draws them")
    check(near(Array(drawn(.normal).v.prefix(4)), [-0.66866, -0.195345, -0.617506, 0.252048], 1e-4) && near(Array(drawn(.normal, box: true).v.prefix(4)), [0.776505, -1.46794, -0.949116, -1.31505], 1e-4), "normal numbers as Apple draws them")
    check(near(Array(drawn(.truncatedNormal).v.suffix(3)), [-0.108422, -0.467168, 0.921145], 1e-4) && near(Array(drawn(.truncatedNormal, box: true).v.suffix(3)), [0.10812, 0.207227, 0.126561], 1e-4), "cut off normal numbers as Apple draws them")
    let left = run([([Float](repeating: 1, count: 1000), [1000])]) { $0.dropout($1[0], rate: 0.25, name: nil) }.v; check(Set(left) == [0, 4] && (180...320).contains(left.filter { $0 == 4 }.count), "dropout keeps the given share")
    let normal = MPSGraphRandomOpDescriptor(distribution: .normal, dataType: .float32)!; normal.mean = 3; normal.standardDeviation = 2; let v = run([([], [0])]) { g, _ in g.randomTensor(withShape: [40_000], descriptor: normal, seed: 5, name: nil) }.v, m = v.reduce(0, +) / 40_000, sd = (v.reduce(0) { $0 + ($1 - m) * ($1 - m) } / 40_000).squareRoot(); check(abs(m - 3) < 0.05 && abs(sd - 2) < 0.05, "a normal distribution")
    let cut = MPSGraphRandomOpDescriptor(distribution: .truncatedNormal, dataType: .float32)!; cut.min = -1; cut.max = 0.5; let t = run([([], [0])]) { g, _ in g.randomTensor(withShape: [1000], descriptor: cut, seed: 5, name: nil) }.v; check(t.min()! >= -1 && t.max()! <= 0.5 && t.min()! < -0.9, "a cut normal distribution")
    let dice = MPSGraphRandomOpDescriptor(distribution: .uniform, dataType: .int32)!; dice.minInteger = 1; dice.maxInteger = 6; check(Set(run([([], [0])]) { g, _ in g.randomTensor(withShape: [200], descriptor: dice, name: nil) }.v) == [1, 2, 3, 4, 5, 6], "whole random numbers")
    check(run([([1, 2.6, -200], [3])]) { $0.quantize($1[0], scale: 0.5, zeroPoint: 3, dataType: .int8, name: nil) }.v == [5, 8, -128], "quantizing"); check(run([([1, 2, 3, 4], [2, 2]), ([10, 100], [2])]) { g, x in g.dequantize(g.cast(x[0], to: .int8, name: nil), scaleTensor: x[1], zeroPoint: 1, dataType: .float32, axis: 0, name: nil) }.v == [0, 10, 200, 300], "and back")
    check(run([([5, 6, 7], [3])]) { g, x in func i(_ v: [Int32]) -> T { g.constant(v.withUnsafeBytes { Data($0) }, shape: [NSNumber(value: v.count)], dataType: .int32) }; return g.sparseTensor(sparseTensorWithType: .CSR, tensors: [x[0], i([1, 0, 2]), i([0, 1, 3])], shape: [2, 3], dataType: .float32, name: nil) }.v == [0, 5, 0, 6, 0, 7], "a sparse matrix")
    check(run([([0, 0, 10, 10, 1, 1, 10, 10, 20, 20, 30, 30], [1, 3, 4]), ([0.8, 0.9, 0.5], [1, 3, 1])]) { $0.nonMaximumSuppression(withBoxesTensor: $1[0], scoresTensor: $1[1], iouThreshold: 0.5, scoreThreshold: 0.1, perClassSuppression: false, coordinateMode: .cornersHeightFirst, name: nil) }.v == [0, 0, 1, 0, 0, 2], "boxes that overlap")
  }

  /// Learns to tell inside from outside, which takes a hidden layer
  static func training() {
    let g = MPSGraph(), x = g.placeholder(shape: [-1, 2], name: nil), y = g.placeholder(shape: [-1, 2], name: nil), random = MPSGraphRandomOpDescriptor(distribution: .normal, dataType: .float32)!
    func weights(_ s: [Int], _ seed: Int) -> T { let c = g.randomTensor(withShape: n(s), descriptor: random, seed: seed, name: nil), v = floats(g.run(feeds: [:], targetTensors: [c], targetOperations: nil)[c]!); return g.variable(with: v.withUnsafeBytes { Data($0) }, shape: n(s), dataType: .float32, name: nil) }
    let w1 = weights([2, 16], 1), b1 = weights([16], 2), w2 = weights([16, 2], 3), b2 = weights([2], 4), hidden = g.reLU(with: g.addition(g.matrixMultiplication(primary: x, secondary: w1, name: nil), b1, name: nil), name: nil), out = g.addition(g.matrixMultiplication(primary: hidden, secondary: w2, name: nil), b2, name: nil)
    let loss = g.softMaxCrossEntropy(out, labels: y, axis: -1, reuctionType: .mean, name: nil), all = [w1, b1, w2, b2], d = g.gradients(of: loss, with: all, name: nil), rate = g.constant(0.3, dataType: .float32), steps = all.map { v in g.applyStochasticGradientDescent(learningRate: rate, variable: v.operation as! MPSGraphVariableOp, gradient: d[v]!, name: nil) }
    let p = some(400, 8); func inside(_ k: Int) -> Bool { let a = p[k * 2], b = p[k * 2 + 1]; return a * a + b * b < 0.6 }
    let l: [Float] = (0..<200).flatMap { k -> [Float] in inside(k) ? [1, 0] : [0, 1] }, feeds = [x: data(p, [200, 2]), y: data(l, [200, 2])]; var losses = [Float]()
    for _ in 0..<400 { losses.append(floats(g.run(feeds: feeds, targetTensors: [loss], targetOperations: steps)[loss]!)[0]) }
    let guess = floats(g.run(feeds: feeds, targetTensors: [out], targetOperations: nil)[out]!), right = (0..<200).filter { k in let yes = guess[k * 2] > guess[k * 2 + 1]; return yes == inside(k) }.count; check(right >= 190 && losses.last! < losses[0] / 3, "a network learns: \(right) of 200 right")
  }
}
extension MPSGraph { fileprivate func scaledForTest(_ t: MPSGraphTensor, _ by: Double) -> MPSGraphTensor { multiplication(t, constant(by, dataType: .float32), name: nil) } }
/// A graph in a command buffer, fed by an image that commands before it copy into an array, with lengths the graph doesn't know
@MainActor func inOrder() {
  let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!, b = MPSCommandBuffer(from: queue)
  let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: 4, height: 2, mipmapped: false), from = device.makeTexture(descriptor: d)!
  var bytes = (0..<32).map { UInt8($0 * 8) }; from.replace(region: MTLRegionMake2D(0, 0, 4, 2), mipmapLevel: 0, withBytes: &bytes, bytesPerRow: 16)
  let image = MPSImage(texture: from, featureChannels: 3), array = MPSTemporaryNDArray(commandBuffer: b, descriptor: MPSNDArrayDescriptor(dataType: .float32, shape: [1, 2, 4, 3]))
  array.importData(with: b, from: image.batchRepresentation(), offset: .init())
  let g = MPSGraph(), x = g.placeholder(shape: [1, -1, -1, 3], dataType: .float32, name: nil), y = g.reductionSum(with: x, axis: 3, name: nil)
  let whole = g.reshape(x, shape: [-1, 3], name: nil)
  let e = g.compile(with: MPSGraphDevice(mtlDevice: device), feeds: [x: MPSGraphShapedType(shape: x.shape, dataType: .float32)], targetTensors: [y, whole], targetOperations: nil, compilationDescriptor: nil)
  let r = e.encode(to: b, inputs: [MPSGraphTensorData(array)], results: nil, executionDescriptor: nil)
  let shapes: [[Int]] = r.map { d in d.shape.map { $0.intValue } }; same(shapes, [[1, 2, 4, 1], [8, 3]], "shapes of results before the commands run")
  let to = MPSImage(device: device, imageDescriptor: MPSImageDescriptor(channelFormat: .float32, width: 4, height: 2, featureChannels: 1)), small = device.makeTexture(descriptor: .texture2DDescriptor(pixelFormat: .r8Unorm, width: 4, height: 2, mipmapped: false))!
  r[0].mpsndarray().exportData(with: b, to: [to], offset: .init()); MPSImageConversion(device: device).encode(commandBuffer: b, sourceTexture: to.texture, destinationTexture: small)
  b.commit(); b.waitUntilCompleted()
  var out = [UInt8](repeating: 9, count: 8); small.getBytes(&out, bytesPerRow: 4, from: MTLRegionMake2D(0, 0, 4, 2), mipmapLevel: 0)
  let sums: [UInt8] = (0..<8).map { k in let all = 3 * k * 32 + 24; return UInt8(min(255, all)) }
  same(out, sums, "a graph runs after the commands before it")
}

