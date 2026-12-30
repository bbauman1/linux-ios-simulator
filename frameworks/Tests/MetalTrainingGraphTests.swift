import Foundation
import Metal
import MetalPerformanceShaders

// Networks of nodes that are trained. Gradients are compared with what really happens when a number changes a little.

nonisolated(unsafe) private let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!
private func run(_ f: (any MTLCommandBuffer) -> Void) { let b = queue.makeCommandBuffer()!; f(b); b.commit(); b.waitUntilCompleted() }
private func image(_ v: [Float], _ w: Int, _ h: Int, _ c: Int) -> MPSImage { let i = MPSImage(device: device, imageDescriptor: MPSImageDescriptor(channelFormat: .float32, width: w, height: h, featureChannels: c)); v.withUnsafeBytes { i.writeBytes($0.baseAddress!, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0) }; return i }
private func numbers(_ i: MPSImage) -> [Float] { var v = [Float](repeating: 0, count: i.width * i.height * i.featureChannels); v.withUnsafeMutableBytes { i.readBytes($0.baseAddress!, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0) }; return v }
private func wild(_ n: Int, _ seed: Int = 0) -> [Float] { (0..<n).map { Float((($0 + seed) * 7919 + 13) % 997) / 498.5 - 1 } }
private func near(_ a: [Float], _ b: [Float], _ gap: Float = 0.02) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) <= gap * max(1, abs($1)) } }
private func data(_ v: [Float]) -> Data { v.withUnsafeBytes { Data($0) } }

private final class Weights: NSObject, MPSCNNConvolutionDataSource {
  let d: MPSCNNConvolutionDescriptor, w: UnsafeMutableBufferPointer<Float>, b: UnsafeMutableBufferPointer<Float>, rate: Float, inside: Bool; var updates = 0, seen: [Float] = []
  init(_ kernel: Int, _ from: Int, _ to: Int, seed: Int, rate: Float = 0, inside: Bool = true) {
    d = MPSCNNConvolutionDescriptor(kernelWidth: kernel, kernelHeight: kernel, inputFeatureChannels: from, outputFeatureChannels: to); let n = kernel * kernel * from * to; self.rate = rate; self.inside = inside
    w = .allocate(capacity: n); b = .allocate(capacity: to); _ = w.initialize(from: wild(n, seed).map { $0 * 0.5 }); b.initialize(repeating: 0)
  }
  func dataType() -> MPSDataType { .float32 }
  func descriptor() -> MPSCNNConvolutionDescriptor { d }
  func weights() -> UnsafeMutableRawPointer { UnsafeMutableRawPointer(w.baseAddress!) }
  func biasTerms() -> UnsafeMutablePointer<Float>? { b.baseAddress }
  func load() -> Bool { true }
  func purge() {}
  func label() -> String? { "weights" }
  func copy(with zone: NSZone? = nil) -> Any { self }
  func update(with c: any MTLCommandBuffer, gradientState g: MPSCNNConvolutionGradientState, sourceState s: MPSCNNConvolutionWeightsAndBiasesState) -> MPSCNNConvolutionWeightsAndBiasesState? {
    guard inside else { return nil }; updates += 1; nonisolated(unsafe) let me = self, g0 = g; c.addCompletedHandler { _ in me.seen = me.slope(g0) }; guard rate > 0 else { return s }
    MPSNNOptimizerStochasticGradientDescent(device: device, learningRate: rate).encode(commandBuffer: c, convolutionGradientState: g, convolutionSourceState: s, inputMomentumVectors: nil, resultState: s); return s
  }
  func update(with g: MPSCNNConvolutionGradientState, sourceState: MPSCNNConvolutionWeightsAndBiasesState) -> Bool { updates += 1; seen = slope(g); for i in 0..<w.count { w[i] -= rate * seen[i] }; return true }
  func slope(_ g: MPSCNNConvolutionGradientState) -> [Float] { Array(UnsafeBufferPointer(start: g.gradientForWeights.contents().assumingMemoryBound(to: Float.self), count: w.count)) }
}
private final class Normal: NSObject, MPSCNNBatchNormalizationDataSource {
  let n: Int, g: UnsafeMutablePointer<Float>, b: UnsafeMutablePointer<Float>, m: UnsafeMutablePointer<Float>, v: UnsafeMutablePointer<Float>; var updates = 0
  init(_ n: Int) { self.n = n; func fill(_ x: Float) -> UnsafeMutablePointer<Float> { let p = UnsafeMutablePointer<Float>.allocate(capacity: n); p.initialize(repeating: x, count: n); return p }; g = fill(1); b = fill(0); m = fill(0); v = fill(1) }
  func numberOfFeatureChannels() -> Int { n }
  func gamma() -> UnsafeMutablePointer<Float>? { g }
  func beta() -> UnsafeMutablePointer<Float>? { b }
  func mean() -> UnsafeMutablePointer<Float>? { m }
  func variance() -> UnsafeMutablePointer<Float>? { v }
  func epsilon() -> Float { 1e-3 }
  func load() -> Bool { true }
  func purge() {}
  func label() -> String? { "normal" }
  func updateGammaAndBeta(with t: MPSCNNBatchNormalizationState) -> Bool { updates += 1; return true }
}

/// One loss for made-up results and labels, both ways of asking for it
private func losses() {
  let y: [Float] = [0.3, 0.9, 0.55, 0.12, 0.7, 0.45], some: [Float] = [0, 1, 0.5, 0.25, 0.6, 0.15], shares: [Float] = [0.2, 0.5, 0.3, 0.25, 0.6, 0.15], size = MTLSize(width: 2, height: 1, depth: 3)
  // Softmax wants labels that add up to 1, and the divergence none that are 0.
  func labels(_ type: MPSCNNLossType) -> [Float] { type == .softMaxCrossEntropy || type == .kullbackLeiblerDivergence ? shares : some }
  func loss(_ type: MPSCNNLossType, _ y: [Float], _ how: MPSCNNReductionType = .sum) -> (loss: Float, slope: [Float]) {
    let d = MPSCNNLossDescriptor(type: type, reductionType: how); d.weight = 1.5; d.delta = 0.2; if type == .softMaxCrossEntropy { d.numberOfClasses = 3 }
    let l = MPSCNNLossLabels(device: device, labelsDescriptor: MPSCNNLossDataDescriptor(data: data(labels(type)), layout: .HeightxWidthxFeatureChannels, size: size)!), k = MPSCNNLoss(device: device, lossDescriptor: d); k.destinationImageAllocator = MPSImage.defaultAllocator()
    var o: MPSImage!; run { o = k.encode(commandBuffer: $0, sourceImage: image(y, 2, 1, 3), labels: l) }; return (numbers(l.lossImage())[0], numbers(o))
  }
  for (type, name) in [(MPSCNNLossType.meanAbsoluteError, "absolute"), (.meanSquaredError, "squared"), (.softMaxCrossEntropy, "softmax"), (.sigmoidCrossEntropy, "sigmoid"), (.categoricalCrossEntropy, "categories"), (.hinge, "hinge"), (.huber, "huber"), (.cosineDistance, "cosine"), (.log, "log"), (.kullbackLeiblerDivergence, "divergence")] {
    let real = y.indices.map { i in var a = y, b = y; a[i] += 0.004; b[i] -= 0.004; return (loss(type, a).loss - loss(type, b).loss) / 0.008 }; check(near(loss(type, y).slope, real, 0.02), "loss: \(name): \(loss(type, y).slope) \(real)")
    let d = MPSCNNLossDescriptor(type: type, reductionType: .sum); d.weight = 1.5; d.delta = 0.2; if type == .softMaxCrossEntropy { d.numberOfClasses = 3 }
    let there = MPSNNForwardLoss(device: device, lossDescriptor: d), back = MPSNNLossGradient(device: device, lossDescriptor: d); there.destinationImageAllocator = MPSImage.defaultAllocator(); back.destinationImageAllocator = MPSImage.defaultAllocator(); var o: [MPSImage] = [], g: [MPSImage] = []
    run { o = there.encodeBatch(commandBuffer: $0, sourceImages: [image(y, 2, 1, 3)], labels: [image(labels(type), 2, 1, 3)], weights: nil, outStates: nil, isTemporary: false); g = back.encodeBatch(commandBuffer: $0, sourceGradients: [image([2], 1, 1, 1)], sourceImages: [image(y, 2, 1, 3)], labels: [image(labels(type), 2, 1, 3)], weights: nil, sourceStates: nil) }
    check(near(numbers(o[0]), [loss(type, y).loss]) && near(numbers(g[0]), loss(type, y).slope.map { $0 * 2 }), "loss as two kernels: \(name)")
  }
  check(abs(loss(.meanSquaredError, y, .mean).loss * 6 - loss(.meanSquaredError, y).loss) < 1e-4, "the mean of a loss")
}

private func networks() {
  let size = 6, count = 3, sources = (0..<count).map { image(wild(size * size * 2, $0 * 100), size, size, 2) }
  /// The way there and back through `make`, with a loss at the end. Gives the loss of the batch and the gradient of the first convolution's weights.
  func go(_ weights: Weights, _ make: (MPSNNImageNode) -> MPSNNFilterNode, channels: Int, style: MPSNNTrainingStyle? = nil, old: Bool = true, rounds: Int = 1, change: ((MPSNNImageNode) -> Void)? = nil) -> [Float] {
    let first = MPSCNNConvolutionNode(source: MPSNNImageNode(handle: nil), weights: weights); if let style { first.trainingStyle = style }
    let end = make(first.resultImage), d = MPSCNNLossDescriptor(type: .meanSquaredError, reductionType: .sum), labels = (0..<count).map { wild(end is MPSCNNFullyConnectedNode ? channels : channels, $0 * 7) }
    let wants = (0..<count).map { MPSCNNLossLabels(device: device, labelsDescriptor: MPSCNNLossDataDescriptor(data: data(labels[$0]), layout: .HeightxWidthxFeatureChannels, size: MTLSize(width: 1, height: 1, depth: channels))!) }
    let last: MPSNNFilterNode = old ? MPSCNNLossNode(source: end.resultImage, lossDescriptor: d) : MPSNNForwardLossNode(source: end.resultImage, labels: MPSNNImageNode(handle: nil), lossDescriptor: d)
    if !old { last.resultImage.exportFromGraph = true; last.resultImage.imageAllocator = MPSImage.defaultAllocator() }
    let ends = last.trainingGraph(withSourceGradient: nil)!; check(ends.count == 1 && ends[0] is MPSCNNConvolutionGradientNode, "the way back ends at the first layer")
    let graph = MPSNNGraph(device: device, resultImage: ends[0].resultImage, resultImageIsNeeded: true)!; graph.format = .float32; var all: [Float] = []
    for _ in 0..<rounds {
      let middle = NSMutableArray(); run { _ = graph.encodeBatch(to: $0, sourceImages: old ? [sources] : [sources, labels.map { image($0, 1, 1, channels) }], sourceStates: old ? [wants] : nil, intermediateImages: middle, destinationStates: nil) }
      all.append(old ? wants.reduce(0) { $0 + numbers($1.lossImage())[0] } : (middle[0] as! [MPSImage]).reduce(0) { $0 + numbers($1)[0] }); if weights.inside == false { graph.reloadFromDataSources() }
    }
    return all
  }
  func test(_ name: String, channels: Int = 3, _ make: @escaping (MPSNNImageNode) -> MPSNNFilterNode) {
    let w = Weights(3, 2, 4, seed: 5); let loss = go(w, make, channels: channels)[0]; let other = Weights(3, 2, 4, seed: 5); let loss2 = go(other, make, channels: channels, old: false)[0]
    check(near(w.seen, other.seen, 0.001) && abs(loss - loss2) < 1e-3 * max(1, loss), "\(name): both kinds of loss")
    let few = stride(from: 0, to: w.w.count, by: 7).map { $0 }, real = few.map { i in let a = Weights(3, 2, 4, seed: 5), b = Weights(3, 2, 4, seed: 5); a.w[i] += 0.005; b.w[i] -= 0.005; return (go(a, make, channels: channels)[0] - go(b, make, channels: channels)[0]) / 0.01 }
    check(w.updates == 1 && near(few.map { w.seen[$0] }, real, 0.03), "\(name): \(few.map { w.seen[$0] }) \(real)")
  }
  let whole = Weights(6, 4, 3, seed: 40), third = Weights(3, 4, 3, seed: 41), wide = Weights(6, 8, 3, seed: 42), side = Weights(3, 4, 4, seed: 43), turned = Weights(3, 4, 4, seed: 44), large = Weights(12, 4, 3, seed: 45)
  func full(_ s: MPSNNFilterNode, _ w: Weights) -> MPSNNFilterNode { MPSCNNFullyConnectedNode(source: s.resultImage, weights: w) }
  test("neuron, pooling, fully connected") { full(MPSCNNPoolingMaxNode(source: MPSCNNNeuronTanHNode(source: $0).resultImage, filterSize: 2), third) }
  test("batch normalization") { full(MPSCNNNeuronSigmoidNode(source: MPSCNNBatchNormalizationNode(source: $0, dataSource: Normal(4)).resultImage), whole) }
  test("a side road that is added") { let a = MPSCNNNeuronTanHNode(source: $0), b = MPSCNNConvolutionNode(source: a.resultImage, weights: side); return full(MPSNNAdditionNode(leftSource: a.resultImage, rightSource: b.resultImage), whole) }
  test("three sources") { let a = MPSCNNNeuronTanHNode(source: $0), b = MPSCNNNeuronSigmoidNode(source: $0); return full(MPSNNAdditionNode(sources: [a.resultImage, b.resultImage, $0]), whole) }
  test("products and differences") { let a = MPSCNNNeuronTanHNode(source: $0), b = MPSCNNNeuronSigmoidNode(source: $0); return full(MPSNNSubtractionNode(leftSource: MPSNNMultiplicationNode(leftSource: a.resultImage, rightSource: b.resultImage).resultImage, rightSource: b.resultImage), whole) }
  test("joined channels") { full(MPSNNConcatenationNode(sources: [MPSCNNNeuronTanHNode(source: $0).resultImage, $0]), wide) }
  test("transposed, average, softmax") { full(MPSCNNSoftMaxNode(source: MPSCNNPoolingAverageNode(source: MPSCNNConvolutionTransposeNode(source: $0, convolutionGradientState: nil, weights: turned).resultImage, filterSize: 2, stride: 1).resultImage), whole) }
  test("larger pictures") { full(MPSCNNUpsamplingBilinearNode(source: MPSCNNUpsamplingNearestNode(source: MPSCNNPoolingAverageNode(source: $0, filterSize: 2).resultImage, integerScaleFactorX: 2, integerScaleFactorY: 2).resultImage, integerScaleFactorX: 2, integerScaleFactorY: 2), large) }
  test("the mean of the picture", channels: 4) { MPSNNReductionSpatialMeanNode(source: MPSCNNNeuronTanHNode(source: $0).resultImage) }

  // Training makes the loss smaller, whoever updates the weights.
  let head: (MPSNNImageNode) -> MPSNNFilterNode = { full(MPSCNNNeuronTanHNode(source: MPSCNNBatchNormalizationNode(source: $0, dataSource: Normal(4)).resultImage), whole) }
  let gpu = go(Weights(3, 2, 4, seed: 5, rate: 0.02), head, channels: 3, rounds: 40); check(gpu[39] < gpu[0] * 0.2, "training in the command buffer: \(gpu[0]) \(gpu[39])")
  let cpu = Weights(3, 2, 4, seed: 5, rate: 0.02, inside: false), after = go(cpu, head, channels: 3, rounds: 40); check(near(after, gpu, 0.01) && cpu.updates == 40, "training after it")
  let still = Weights(3, 2, 4, seed: 5, rate: 0.02), none = go(still, head, channels: 3, style: .UpdateDeviceNone, rounds: 3); check(still.updates == 0 && none[0] == none[2], "a layer that isn't trained")

  // The app sees each step, and nothing goes back into a filter whose result says so.
  let input = MPSNNImageNode(handle: nil), before = MPSCNNNeuronLinearNode(source: input, a: 2, b: 0), a = MPSCNNNeuronTanHNode(source: before.resultImage), b = MPSCNNSoftMaxNode(source: a.resultImage); before.resultImage.stopGradient = true
  var steps: [String] = []; let ends = MPSCNNLossNode(source: b.resultImage, lossDescriptor: MPSCNNLossDescriptor(type: .huber, reductionType: .mean)).trainingGraph(withSourceGradient: nil) { g, f, s, _ in steps.append("\(type(of: g)) \(type(of: f)) \(s === f)") }
  check(ends?.count == 1 && steps == ["MPSCNNSoftMaxGradientNode MPSCNNSoftMaxNode false", "MPSCNNNeuronGradientNode MPSCNNNeuronTanHNode false"], "steps: \(steps)")
}
@main struct Tests { static func main() { losses(); networks(); finish("training graphs") } }
