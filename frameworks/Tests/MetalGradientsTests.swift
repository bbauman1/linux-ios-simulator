import Foundation
import MetalPerformanceShaders

// Gradients of the kernels on matrices and arrays, held against small steps of the way there; kernels with many sources; the YOLO loss.
@main struct Main {
  static let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!
  static func run<T>(_ body: (any MTLCommandBuffer) -> T) -> T { let b = queue.makeCommandBuffer()!; let r = body(b); b.commit(); b.waitUntilCompleted(); return r }
  static func matrix(_ rows: Int, _ columns: Int, _ v: [Float] = []) -> MPSMatrix {
    let m = MPSMatrix(device: device, descriptor: .init(rows: rows, columns: columns, rowBytes: MPSMatrixDescriptor.rowBytes(forColumns: columns, dataType: .float32), dataType: .float32))
    for i in v.indices { (m.data.contents() + i / columns * m.rowBytes + i % columns * 4).storeBytes(of: v[i], as: Float.self) }; return m
  }
  static func vector(_ v: [Float]) -> MPSVector { let o = MPSVector(device: device, descriptor: .init(length: v.count, dataType: .float32)); for i in v.indices { o.data.contents().storeBytes(of: v[i], toByteOffset: i * 4, as: Float.self) }; return o }
  static func read(_ m: MPSMatrix) -> [Float] { (0..<m.rows * m.columns).map { (m.data.contents() + $0 / m.columns * m.rowBytes + $0 % m.columns * 4).load(as: Float.self) } }
  static func read(_ v: MPSVector) -> [Float] { (0..<v.length).map { v.data.contents().load(fromByteOffset: $0 * 4, as: Float.self) } }
  static func near(_ a: [Float], _ b: [Float], _ by: Float = 0.01) -> Bool { let ok = a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) <= by }; if !ok { print("  ", a, "instead of", b) }; return ok }
  /// How the sum of weights · f(x) changes with each number of x
  static func slopes(_ x: [Float], _ weights: [Float], _ f: ([Float]) -> [Float]) -> [Float] {
    x.indices.map { i in var a = x, b = x; a[i] += 0.01; b[i] -= 0.01; return zip(zip(f(a), f(b)), weights).reduce(Float(0)) { $0 + ($1.0.0 - $1.0.1) * $1.1 } / 0.02 }
  }
  static func array(_ sizes: [Int], _ v: [Float], _ t: MPSDataType = .float32) -> MPSNDArray {
    let a = MPSNDArray(device: device, descriptor: MPSNDArrayDescriptor(dataType: t, shape: sizes.reversed().map { NSNumber(value: $0) }))
    if t == .int32 { var w = v.map { Int32($0) }; a.writeBytes(&w, strideBytes: nil) } else { var w = v; a.writeBytes(&w, strideBytes: nil) }; return a
  }
  static func read(_ a: MPSNDArray) -> [Float] { var v = [Float](repeating: 0, count: (0..<a.numberOfDimensions).reduce(1) { $0 * a.length(ofDimension: $1) }); a.readBytes(&v, strideBytes: nil); return v }
  static func image(_ w: Int, _ h: Int, _ c: Int, _ v: [Float] = []) -> MPSImage {
    let i = MPSImage(device: device, imageDescriptor: MPSImageDescriptor(channelFormat: .float32, width: w, height: h, featureChannels: c)); if !v.isEmpty { i.writeBytes(v, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0) }; return i
  }
  static func read(_ i: MPSImage) -> [Float] { var v = [Float](repeating: 0, count: i.width * i.height * i.featureChannels); i.readBytes(&v, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0); return v }

  static func main() {
    let x: [Float] = [0.5, -1, 0.3, 1.2, 0.1, -0.4], g: [Float] = [1, -0.5, 0.25, 2, 0.7, -1], out = matrix(2, 3)
    for log in [false, true] {
      let there = log ? MPSMatrixLogSoftMax(device: device) : MPSMatrixSoftMax(device: device), back = log ? MPSMatrixLogSoftMaxGradient(device: device) : MPSMatrixSoftMaxGradient(device: device)
      func f(_ v: [Float]) -> [Float] { let o = matrix(2, 3); run { there.encode(commandBuffer: $0, inputMatrix: matrix(2, 3, v), resultMatrix: o) }; return read(o) }
      run { back.encode(to: $0, gradientMatrix: matrix(2, 3, g), forwardOutputMatrix: matrix(2, 3, f(x)), resultMatrix: out) }; check(near(read(out), slopes(x, g, f)), log ? "log softmax" : "softmax")
    }
    // A neuron with a bias and a scale
    let bias: [Float] = [0.2, -0.1, 0.4], neuron = MPSMatrixNeuron(device: device), bent = MPSMatrixNeuronGradient(device: device), sums = vector([0, 0, 0])
    neuron.setNeuronType(.sigmoid, parameterA: 0, parameterB: 0, parameterC: 0); bent.setNeuronType(.sigmoid, parameterA: 0, parameterB: 0, parameterC: 0); neuron.alpha = 1.5; bent.alpha = 1.5
    func bend(_ v: [Float], _ b: [Float]) -> [Float] { let o = matrix(2, 3); run { neuron.encode(commandBuffer: $0, inputMatrix: matrix(2, 3, v), biasVector: vector(b), resultMatrix: o) }; return read(o) }
    run { bent.encode(to: $0, gradientMatrix: matrix(2, 3, g), inputMatrix: matrix(2, 3, x), biasVector: vector(bias), resultGradientForDataMatrix: out, resultGradientForBiasVector: sums) }
    check(near(read(out), slopes(x, g) { bend($0, bias) }), "neuron, input"); check(near(read(sums), slopes(bias, g) { bend(x, $0) }), "neuron, bias")
    let twin = bent.copy(with: nil, device: nil); check(twin.alpha == 1.5 && twin.neuronType() == .sigmoid, "a copy keeps its settings")
    // Weights: three in, two out
    let w: [Float] = [0.1, -0.2, 0.5, 0.3, -0.7, 0.9], h: [Float] = [1, -2, 0.5, 0.25], full = MPSMatrixFullyConnected(device: device), turned = MPSMatrixFullyConnectedGradient(device: device), forWeights = matrix(3, 2), two = vector([0, 0]); full.alpha = 0.5; turned.alpha = 0.5
    func layer(_ v: [Float], _ w: [Float], _ b: [Float]) -> [Float] { let o = matrix(2, 2); run { full.encode(commandBuffer: $0, inputMatrix: matrix(2, 3, v), weightMatrix: matrix(3, 2, w), biasVector: vector(b), resultMatrix: o) }; return read(o) }
    run { turned.encodeForData(to: $0, gradientMatrix: matrix(2, 2, h), weightMatrix: matrix(3, 2, w), resultGradientForDataMatrix: out); turned.encodeForWeightsAndBias(to: $0, gradientMatrix: matrix(2, 2, h), inputMatrix: matrix(2, 3, x), resultGradientForWeightMatrix: forWeights, resultGradientForBiasVector: two) }
    check(near(read(out), slopes(x, h) { layer($0, w, [0.1, 0.2]) }), "fully connected, input"); check(near(read(forWeights), slopes(w, h) { layer(x, $0, [0.1, 0.2]) }), "fully connected, weights"); check(near(read(two), [1.5, -1.75]), "fully connected, bias")
    // Normalizing over four inputs
    let many: [Float] = [1, 0.5, -1, 2, 0.4, -0.3, 2, 1.1], k: [Float] = [0.3, -1, 0.8, 0.2, -0.6, 1, 0.1, 0.9], gamma: [Float] = [1.5, 0.7], beta: [Float] = [0.2, -0.4], norm = MPSMatrixBatchNormalization(device: device), unnorm = MPSMatrixBatchNormalizationGradient(device: device)
    norm.epsilon = 0.001; unnorm.epsilon = 0.001; norm.computeStatistics = true; let mean = vector([0, 0]), wide = vector([0, 0]), four = matrix(4, 2), og = vector([0, 0]), ob = vector([0, 0])
    func flat(_ v: [Float], _ a: [Float], _ b: [Float]) -> [Float] { let o = matrix(4, 2); run { norm.encode(commandBuffer: $0, inputMatrix: matrix(4, 2, v), meanVector: mean, varianceVector: wide, gammaVector: vector(a), betaVector: vector(b), resultMatrix: o) }; return read(o) }
    let s1 = slopes(many, k) { flat($0, gamma, beta) }, s2 = slopes(gamma, k) { flat(many, $0, beta) }, s3 = slopes(beta, k) { flat(many, gamma, $0) }; _ = flat(many, gamma, beta)
    run { unnorm.encode(to: $0, gradientMatrix: matrix(4, 2, k), inputMatrix: matrix(4, 2, many), mean: mean, varianceVector: wide, gammaVector: vector(gamma), betaVector: vector(beta), resultGradientForDataMatrix: four, resultGradientForGammaVector: og, resultGradientForBetaVector: ob) }
    check(near(read(four), s1), "normalization, input"); check(near(read(og), s2), "normalization, gamma"); check(near(read(ob), s3), "normalization, beta")

    // Arrays
    let count = array([3, 2], [1, 2, 3, 4, 5, 6]), slice = MPSNDArrayStridedSlice(device: device); slice.strides.dimensions.0 = 2; var state: MPSState?
    let part = run { slice.encode(to: $0, sourceArray: count, resultState: &state, outputStateIsTemporary: false) }; check(read(part) == [1, 3, 4, 6] && state is MPSNDArrayGradientState, "every second number, with a state")
    let unslice = MPSNDArrayStridedSliceGradient(device: device); check(read(run { unslice.encode(to: $0, sourceArray: count, sourceGradient: array([2, 2], [9, 8, 7, 6]), gradientState: state!) }) == [9, 0, 8, 7, 0, 6], "back to every second place")
    let gather = MPSNDArrayGather(device: device), picks = array([3], [2, 0, 2], .int32), given = run { gather.encode(to: $0, primarySourceArray: count, secondarySourceArray: picks, resultState: &state, outputStateIsTemporary: true) }
    check(read(given) == [3, 1, 3, 6, 4, 6] && state is MPSNDArrayGatherGradientState && state!.isTemporary, "picking")
    let ungather = MPSNDArrayGatherGradient(device: device); check(read(run { ungather.encode(to: $0, primarySourceArray: count, secondarySourceArray: picks, sourceGradient: array([3, 2], [1, 2, 3, 4, 5, 6]), gradientState: state!) }) == [2, 0, 4, 5, 0, 10], "added up where a column was picked twice")

    // Many sources
    final class Sum: MPSCNNMultiaryKernel {
      override func encode(commandBuffer b: any MTLCommandBuffer, sourceImages s: [MPSImage], destinationImage d: MPSImage) { let add = MPSCNNAdd(device: device); add.encode(commandBuffer: b, primaryImage: s[0], secondaryImage: s[1], destinationImage: d) }
    }
    let one = image(2, 1, 2, [1, 2, 3, 4]), other = image(2, 1, 2, [10, 20, 30, 40]), add = Sum(device: device, sourceCount: 2); add.destinationImageAllocator = MPSImage.defaultAllocator()
    check(read(run { add.encode(commandBuffer: $0, sourceImages: [one, other]) }) == [11, 22, 33, 44], "an app's own kernel with two sources")
    check(run { add.encodeBatch(commandBuffer: $0, sourceImages: [[one, one], [other, one]]) }.map(read) == [[11, 22, 33, 44], [2, 4, 6, 8]], "and with batches")
    let plain = MPSCNNMultiaryKernel(device: device, sourceCount: 3); plain.setOffset(MPSOffset(x: 1, y: 0, z: 0), at: 0); plain.setEdgeMode(.clamp, at: 0); plain.setStrideInPixelsX(2, at: 2); plain.destinationImageAllocator = MPSImage.defaultAllocator()
    check(plain.offset(at: 0).x == 1 && plain.offset(at: 1).x == 0 && plain.stride(inPixelsXatIndex: 2) == 2 && plain.sourceCount == 3, "settings of each source")
    let moved = image(2, 1, 2); run { plain.encode(commandBuffer: $0, sourceImages: [one, one, one], destinationImage: moved) }; check(read(moved) == [3, 4, 3, 4], "the first source, moved")

    // Boxes: two cells, two boxes, two classes
    let anchors: [Float] = [0.4, 0.5, 0.2, 0.2], d = MPSCNNYOLOLossDescriptor.cnnLossDescriptor(withXYLossType: .sigmoidCrossEntropy, whLossType: .huber, confidenceLossType: .sigmoidCrossEntropy, classesLossType: .softMaxCrossEntropy, reductionType: .sum, anchorBoxes: anchors.withUnsafeBytes { Data($0) }, numberOfAnchorBoxes: 2)
    d.rescore = false; d.classesLossDescriptor.numberOfClasses = 2; let yolo = MPSCNNYOLOLoss(device: device, lossDescriptor: d); yolo.destinationImageAllocator = MPSImage.defaultAllocator()
    let guess: [Float] = (0..<28).map { sin(Float($0) * 1.7) }; var truth = [Float](repeating: 0, count: 28); truth.replaceSubrange(14..<21, with: [0.6, 0.6, 0.45, 0.4, 1, 0, 1])
    func boxes(_ v: [Float]) -> (Float, [Float]) { let l = MPSCNNLossLabels(device: device, lossImageSize: MTLSize(width: 1, height: 1, depth: 1), labelsImage: image(2, 1, 14, truth), weightsImage: nil); let r = run { yolo.encode(commandBuffer: $0, sourceImage: image(2, 1, 14, v), labels: l) }; return (read(l.lossImage())[0], read(r)) }
    let found = boxes(guess); check(near(found.1, slopes(guess, [1]) { [boxes($0).0] }, 0.05), "boxes, gradient")
    check(found.1[0..<4].allSatisfy { $0 == 0 } && found.1[4] != 0 && found.1[14..<21].allSatisfy { $0 != 0 }, "where nothing is, only the confidence counts")
    var right = [Float](repeating: -20, count: 28); right.replaceSubrange(14..<21, with: [-0.3795, -0.3795, 0.1178, -0.2231, 20, -20, 20]); check(boxes(right).0 < found.0 / 4, "a right guess costs less")
    // What Apple's simulator gives for one cell with one box
    let e = d.copy() as! MPSCNNYOLOLossDescriptor; e.rescore = true; e.numberOfAnchorBoxes = 1; e.anchorBoxes = ([0.5, 0.6] as [Float]).withUnsafeBytes { Data($0) }; (e.scaleXY, e.scaleWH, e.scaleNoObject, e.scaleObject, e.scaleClass) = (1, 1, 1, 1, 1)
    let small = MPSCNNYOLOLoss(device: device, lossDescriptor: e); small.destinationImageAllocator = MPSImage.defaultAllocator(); let l = MPSCNNLossLabels(device: device, lossImageSize: MTLSize(width: 1, height: 1, depth: 1), labelsImage: image(1, 1, 7, [0.4, 0.6, 0.5, 0.4, 1, 1, 0]), weightsImage: nil)
    let theirs = run { small.encode(commandBuffer: $0, sourceImage: image(1, 1, 7, (0..<7).map { sin(Float($0 * 7 + 91) * 1.37) * 0.8 }), labels: l) }
    check(near(read(theirs), [0.0411461, 0.0127323, -0.246255, 0.393767, 0.0822512, -0.466168, 0.466168], 0.0002), "one box as on Apple's simulator"); check(near(read(l.lossImage()), [2.927364], 0.001), "and its loss")
    check(yolo.lossXY.lossType == .sigmoidCrossEntropy && yolo.numberOfAnchorBoxes == 2 && yolo.anchorBoxes.count == 16, "what the kernel tells")
    let node = MPSCNNYOLOLossNode(source: MPSNNImageNode(handle: nil), lossDescriptor: d), graph = MPSNNGraph(device: device, resultImage: node.resultImage, resultImageIsNeeded: true)!; graph.format = .float32; graph.destinationImageAllocator = MPSImage.defaultAllocator()
    let labels = MPSCNNLossLabels(device: device, lossImageSize: MTLSize(width: 1, height: 1, depth: 1), labelsImage: image(2, 1, 14, truth), weightsImage: nil)
    let result = run { graph.encodeBatch(to: $0, sourceImages: [[image(2, 1, 14, guess)]], sourceStates: [[labels]]) }; check(near(read(result![0]), found.1, 0.001) && near(read(labels.lossImage()), [found.0], 0.01), "the same as a network's last layer")
    finish("gradients")
  }
}
