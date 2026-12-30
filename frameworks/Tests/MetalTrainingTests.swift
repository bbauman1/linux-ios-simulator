import Foundation
import Metal
import MetalPerformanceShaders

// Training with Metal Performance Shaders. Each gradient is compared with what really happens when a number changes a little.

nonisolated(unsafe) let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!
func run(_ f: (any MTLCommandBuffer) -> Void) { let b = queue.makeCommandBuffer()!; f(b); b.commit(); b.waitUntilCompleted() }
func image(_ v: [Float], _ w: Int, _ h: Int, _ c: Int) -> MPSImage { let i = MPSImage(device: device, imageDescriptor: MPSImageDescriptor(channelFormat: .float32, width: w, height: h, featureChannels: c)); v.withUnsafeBytes { i.writeBytes($0.baseAddress!, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0) }; return i }
func numbers(_ i: MPSImage) -> [Float] { var v = [Float](repeating: 0, count: i.width * i.height * i.featureChannels); v.withUnsafeMutableBytes { i.readBytes($0.baseAddress!, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0) }; return v }
func numbers(_ b: any MTLBuffer, _ n: Int) -> [Float] { Array(UnsafeBufferPointer(start: b.contents().assumingMemoryBound(to: Float.self), count: n)) }
/// Numbers without an order, from -1 to 1. No two are alike, so that the largest of a window is clear.
func wild(_ n: Int, _ seed: Int = 0) -> [Float] { (0..<n).map { Float((($0 + seed) * 7919 + 13) % 997) / 498.5 - 1 } }
func near(_ a: [Float], _ b: [Float], _ gap: Float = 0.02) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) <= gap * max(1, abs($1)) } }
func dot(_ a: [Float], _ b: [Float]) -> Float { Float(zip(a, b).reduce(0.0) { $0 + Double($1.0) * Double($1.1) }) }
/// How the sum of `f`, weighted with `g`, changes with each number
func slopes(_ v: [Float], _ g: [Float], _ f: ([Float]) -> [Float]) -> [Float] {
  v.indices.map { i in var a = v, b = v; a[i] += 0.01; b[i] -= 0.01; let p = f(a), q = f(b); return dot(zip(p, q).map { $0 - $1 }, g) / 0.02 }
}
final class Weights: NSObject, MPSCNNConvolutionDataSource {
  let d: MPSCNNConvolutionDescriptor, w: UnsafeMutableBufferPointer<Float>, b: UnsafeMutableBufferPointer<Float>
  var momentum: [MPSVector] = [], updates = 0; let rate: MPSNNOptimizerStochasticGradientDescent?
  init(_ d: MPSCNNConvolutionDescriptor, _ v: [Float], _ bias: [Float], rate: Float? = nil) { self.d = d; w = .allocate(capacity: v.count); b = .allocate(capacity: bias.count); _ = w.initialize(from: v); _ = b.initialize(from: bias); self.rate = rate.map { MPSNNOptimizerStochasticGradientDescent(device: device, learningRate: $0) } }
  func dataType() -> MPSDataType { .float32 }
  func descriptor() -> MPSCNNConvolutionDescriptor { d }
  func weights() -> UnsafeMutableRawPointer { UnsafeMutableRawPointer(w.baseAddress!) }
  func biasTerms() -> UnsafeMutablePointer<Float>? { b.baseAddress }
  func load() -> Bool { true }
  func purge() {}
  func label() -> String? { "weights" }
  func copy(with zone: NSZone? = nil) -> Any { self }
  func update(with b: any MTLCommandBuffer, gradientState: MPSCNNConvolutionGradientState, sourceState: MPSCNNConvolutionWeightsAndBiasesState) -> MPSCNNConvolutionWeightsAndBiasesState? {
    updates += 1; guard let rate else { return nil }
    rate.encode(commandBuffer: b, convolutionGradientState: gradientState, convolutionSourceState: sourceState, inputMomentumVectors: nil, resultState: sourceState); return sourceState
  }
}
class Scale: NSObject, MPSCNNInstanceNormalizationDataSource, MPSCNNGroupNormalizationDataSource {
  let g: UnsafeMutableBufferPointer<Float>, b: UnsafeMutableBufferPointer<Float>; var numberOfGroups = 2
  init(_ gamma: [Float], _ beta: [Float]) { g = .allocate(capacity: gamma.count); b = .allocate(capacity: beta.count); _ = g.initialize(from: gamma); _ = b.initialize(from: beta) }
  var numberOfFeatureChannels: Int { g.count }
  func gamma() -> UnsafeMutablePointer<Float>? { g.baseAddress }
  func beta() -> UnsafeMutablePointer<Float>? { b.baseAddress }
  func load() -> Bool { true }
  func purge() {}
  func label() -> String? { nil }
  func epsilon() -> Float { 0.001 }
}

final class BatchScale: NSObject, MPSCNNBatchNormalizationDataSource {
  let s: Scale
  init(_ gamma: [Float], _ beta: [Float]) { s = Scale(gamma, beta) }
  func numberOfFeatureChannels() -> Int { s.g.count }
  func gamma() -> UnsafeMutablePointer<Float>? { s.gamma() }
  func beta() -> UnsafeMutablePointer<Float>? { s.beta() }
  func mean() -> UnsafeMutablePointer<Float>? { nil }
  func variance() -> UnsafeMutablePointer<Float>? { nil }
  func load() -> Bool { true }
  func purge() {}
  func label() -> String? { nil }
  func epsilon() -> Float { 0.001 }
}

@main struct Main {
  static func main() { layers(); convolutions(); normalizations(); arithmetic(); finish("training") }
  typealias Size = (w: Int, h: Int, c: Int)
  /// Compares the way back of a layer with small changes of its source.
  static func way(_ name: String, _ s: Size, _ make: () -> MPSCNNKernel, _ back: MPSCNNGradientKernel, padding: MPSNNPaddingMethod = .sizeSame, gap: Float = 0.02) {
    // Steps of 0.04, so that a small change passes no bend and no other number of its channel
    let x = (0..<s.w * s.h * s.c).map { Float(($0 / s.c * 29 + $0 % s.c * 7) % 43) * 0.04 - 0.86 }; let k = make(); k.padding = MPSNNDefaultPadding(method: padding); k.destinationImageAllocator = MPSImage.defaultAllocator(); back.destinationImageAllocator = MPSImage.defaultAllocator()
    func ahead(_ v: [Float]) -> MPSImage { var d: MPSImage!; run { d = k.encode(commandBuffer: $0, sourceImage: image(v, s.w, s.h, s.c)) }; return d }
    let source = image(x, s.w, s.h, s.c), made = ahead(x), g = wild(made.width * made.height * made.featureChannels, 11), state = k.resultState(sourceImage: source, sourceStates: nil, destinationImage: made)!; var r: MPSImage!
    run { r = back.encode(commandBuffer: $0, sourceGradient: image(g, made.width, made.height, made.featureChannels), sourceImage: back is MPSCNNSoftMaxGradient || back is MPSCNNLogSoftMaxGradient ? made : source, gradientState: state) }
    let ours = numbers(r), real = slopes(x, g) { numbers(ahead($0)) }, worst = zip(ours, real).map { abs($0 - $1) }.max() ?? 0
    check(r.width == s.w && r.height == s.h && r.featureChannels == s.c && near(ours, real, gap), "the way back of \(name): \(worst)")
  }
  static func layers() {
    let d = device
    for (n, k) in [("reLU", MPSNNNeuronDescriptor.cnnNeuronDescriptor(with: .reLU, a: 0.25)), ("linear", .cnnNeuronDescriptor(with: .linear, a: 2, b: 1)), ("sigmoid", .cnnNeuronDescriptor(with: .sigmoid)), ("hard sigmoid", .cnnNeuronDescriptor(with: .hardSigmoid, a: 1, b: 0.52)), ("tanh", .cnnNeuronDescriptor(with: .tanH, a: 2, b: 1.5)),
      ("absolute", .cnnNeuronDescriptor(with: .absolute)), ("softplus", .cnnNeuronDescriptor(with: .softPlus, a: 2, b: 1.5)), ("softsign", .cnnNeuronDescriptor(with: .softSign)), ("ELU", .cnnNeuronDescriptor(with: .ELU, a: 1.5)), ("reLUN", .cnnNeuronDescriptor(with: .reLUN, a: 0.1, b: 0.52)), ("power", .cnnNeuronDescriptor(with: .power, a: 1, b: 2, c: 3)),
      ("exponential", .cnnNeuronDescriptor(with: .exponential, a: 1, b: 0, c: 2)), ("logarithm", .cnnNeuronDescriptor(with: .logarithm, a: 1, b: 3, c: -1)), ("geLU", .cnnNeuronDescriptor(with: .geLU))] {
      way(n, (4, 3, 5), { MPSCNNNeuron(device: d, neuronDescriptor: k) }, MPSCNNNeuronGradient(device: d, neuronDescriptor: k), gap: 0.05)
    }
    for m in [MPSNNPaddingMethod.sizeSame, .validOnly] {
      way("largest", (7, 6, 5), { MPSCNNPoolingMax(device: d, kernelWidth: 3, kernelHeight: 2, strideInPixelsX: 2, strideInPixelsY: 2) }, MPSCNNPoolingMaxGradient(device: d, kernelWidth: 3, kernelHeight: 2, strideInPixelsX: 2, strideInPixelsY: 2), padding: m)
      way("mean", (7, 6, 5), { MPSCNNPoolingAverage(device: d, kernelWidth: 3, kernelHeight: 2, strideInPixelsX: 2, strideInPixelsY: 2) }, MPSCNNPoolingAverageGradient(device: d, kernelWidth: 3, kernelHeight: 2, strideInPixelsX: 2, strideInPixelsY: 2), padding: m)
      way("length", (7, 6, 5), { MPSCNNPoolingL2Norm(device: d, kernelWidth: 3, kernelHeight: 2, strideInPixelsX: 2, strideInPixelsY: 2) }, MPSCNNPoolingL2NormGradient(device: d, kernelWidth: 3, kernelHeight: 2, strideInPixelsX: 2, strideInPixelsY: 2), padding: m)
    }
    way("largest, spread out", (7, 6, 2), { MPSCNNDilatedPoolingMax(device: d, kernelWidth: 2, kernelHeight: 2, dilationRateX: 2, dilationRateY: 2, strideInPixelsX: 1, strideInPixelsY: 1) }, MPSCNNDilatedPoolingMaxGradient(device: d, kernelWidth: 2, kernelHeight: 2, dilationRateX: 2, dilationRateY: 2, strideInPixelsX: 1, strideInPixelsY: 1))
    way("soft maximum", (3, 2, 6), { MPSCNNSoftMax(device: d) }, MPSCNNSoftMaxGradient(device: d)); way("its logarithm", (3, 2, 6), { MPSCNNLogSoftMax(device: d) }, MPSCNNLogSoftMaxGradient(device: d))
    let across = MPSCNNCrossChannelNormalizationGradient(device: d, kernelSize: 3); (across.alpha, across.beta, across.delta) = (0.5, 0.75, 1.5)
    way("normalizing across channels", (3, 2, 6), { let k = MPSCNNCrossChannelNormalization(device: d, kernelSize: 3); (k.alpha, k.beta, k.delta) = (0.5, 0.75, 1.5); return k }, across)
    let around = MPSCNNSpatialNormalizationGradient(device: d, kernelWidth: 3, kernelHeight: 3); (around.alpha, around.beta, around.delta) = (0.5, 0.75, 1.5)
    way("normalizing around a pixel", (5, 4, 3), { let k = MPSCNNSpatialNormalization(device: d, kernelWidth: 3, kernelHeight: 3); (k.alpha, k.beta, k.delta) = (0.5, 0.75, 1.5); return k }, around)
    let contrast = MPSCNNLocalContrastNormalizationGradient(device: d, kernelWidth: 3, kernelHeight: 3); (contrast.alpha, contrast.delta, contrast.p0, contrast.pm, contrast.ps) = (1, 1, 0.5, 0.25, 2)
    way("normalizing contrast", (5, 4, 3), { let k = MPSCNNLocalContrastNormalization(device: d, kernelWidth: 3, kernelHeight: 3); (k.alpha, k.delta, k.p0, k.pm, k.ps) = (1, 1, 0.5, 0.25, 2); return k }, contrast)
    way("making larger", (4, 3, 5), { MPSCNNUpsamplingNearest(device: d, integerScaleFactorX: 2, integerScaleFactorY: 3) }, MPSCNNUpsamplingNearestGradient(device: d, integerScaleFactorX: 2, integerScaleFactorY: 3))
    way("making larger, smooth", (4, 3, 5), { MPSCNNUpsamplingBilinear(device: d, integerScaleFactorX: 2, integerScaleFactorY: 3) }, MPSCNNUpsamplingBilinearGradient(device: d, integerScaleFactorX: 2, integerScaleFactorY: 3))
    way("a margin", (4, 3, 3), { let k = MPSNNPad(device: d, paddingSizeBefore: MPSImageCoordinate(x: 1, y: 2, channel: 0), paddingSizeAfter: MPSImageCoordinate(x: 2, y: 0, channel: 0)); k.edgeMode = .clamp; return k }, MPSNNPadGradient(device: d))
    way("products of channels", (4, 3, 5), { MPSNNGramMatrixCalculation(device: d, alpha: 0.5) }, MPSNNGramMatrixCalculationGradient(device: d, alpha: 0.5))
    // Leaving out: what comes back passes the same mask.
    let drop = MPSCNNDropout(device: d, keepProbability: 0.5, seed: 3, maskStrideInPixels: MTLSize(width: 1, height: 1, depth: 1)); drop.destinationImageAllocator = MPSImage.defaultAllocator(); let ones = image([Float](repeating: 1, count: 240), 8, 6, 5); var made: MPSImage!, state: MPSState?, r: MPSImage!
    run { made = drop.encode(commandBuffer: $0, sourceImage: ones, destinationState: &state, destinationStateIsTemporary: false) }; let back = MPSCNNDropoutGradient(device: d, keepProbability: 0.5, seed: 3, maskStrideInPixels: MTLSize(width: 1, height: 1, depth: 1)); back.destinationImageAllocator = MPSImage.defaultAllocator()
    run { r = back.encode(commandBuffer: $0, sourceGradient: ones, sourceImage: ones, gradientState: state!) }; let kept = numbers(made); check(numbers(r) == kept && kept.contains(0) && kept.contains(2), "leaving out numbers")
    check((state as! MPSCNNDropoutGradientState).maskData().withUnsafeBytes { Array($0.bindMemory(to: Float.self)) } == kept.map { $0 / 2 }, "the mask of what was left out")
  }
  static func convolutions() {
    func descriptor(_ w: Int, _ h: Int, _ i: Int, _ o: Int) -> MPSCNNConvolutionDescriptor { MPSCNNConvolutionDescriptor(kernelWidth: w, kernelHeight: h, inputFeatureChannels: i, outputFeatureChannels: o) }
    let plain = descriptor(3, 2, 3, 5), steps = descriptor(3, 3, 4, 6); steps.strideInPixelsX = 2; steps.strideInPixelsY = 2; steps.groups = 2; steps.fusedNeuronDescriptor = .cnnNeuronDescriptor(with: .tanH, a: 1, b: 1)
    let wide = descriptor(3, 3, 2, 3); wide.dilationRateX = 2; wide.dilationRateY = 2
    let deep = MPSCNNDepthWiseConvolutionDescriptor(kernelWidth: 3, kernelHeight: 3, inputFeatureChannels: 4, outputFeatureChannels: 8), blocks = MPSCNNSubPixelConvolutionDescriptor(kernelWidth: 3, kernelHeight: 3, inputFeatureChannels: 2, outputFeatureChannels: 8); blocks.subPixelScaleFactor = 2
    for (name, c, each) in [("a convolution", plain, 3), ("with steps, groups and a neuron", steps, 2), ("spread out", wide, 2), ("for each channel", deep, 1), ("into blocks", blocks, 2)] {
      let n = c.outputFeatureChannels * c.kernelWidth * c.kernelHeight * each, w = wild(n, 21).map { $0 / 2 }, b = wild(c.outputFeatureChannels, 5), s: Size = (6, 5, c.inputFeatureChannels), x = wild(s.w * s.h * s.c, 2)
      way(name, s, { MPSCNNConvolution(device: device, weights: Weights(c, w, b)) }, MPSCNNConvolutionGradient(device: device, weights: Weights(c, w, b)))
      weights(name, s, x, w, b) { MPSCNNConvolution(device: device, weights: Weights(c, $0, $1)) } _: { MPSCNNConvolutionGradient(device: device, weights: Weights(c, w, b)) }
    }
    let full = descriptor(4, 3, 3, 5), n = 180, w = wild(n, 8).map { $0 / 4 }, b = wild(5, 5), x = wild(36, 2)
    way("a fully connected layer", (4, 3, 3), { MPSCNNFullyConnected(device: device, weights: Weights(full, w, b)) }, MPSCNNFullyConnectedGradient(device: device, weights: Weights(full, w, b)), padding: .validOnly)
    weights("a fully connected layer", (4, 3, 3), x, w, b, padding: .validOnly) { MPSCNNFullyConnected(device: device, weights: Weights(full, $0, $1)) } _: { MPSCNNFullyConnectedGradient(device: device, weights: Weights(full, w, b)) }
    for m in [MPSNNPaddingMethod.sizeSame, .validOnly, .sizeFull] {
      let c = descriptor(3, 3, 3, 4); c.strideInPixelsX = 2; c.strideInPixelsY = 2; let w = wild(108, 4).map { $0 / 2 }, b = wild(4, 6), x = wild(48, 2)
      way("a transposed convolution, \(m.rawValue)", (4, 4, 3), { MPSCNNConvolutionTranspose(device: device, weights: Weights(c, w, b)) }, MPSCNNConvolutionTransposeGradient(device: device, weights: Weights(c, w, b)), padding: m)
      weights("a transposed convolution, \(m.rawValue)", (4, 4, 3), x, w, b, padding: m) { MPSCNNConvolutionTranspose(device: device, weights: Weights(c, $0, $1)) } _: { MPSCNNConvolutionTransposeGradient(device: device, weights: Weights(c, w, b)) }
    }
  }
  /// The gradients of weights and biases, for a batch of two pictures that share a state
  static func weights(_ name: String, _ s: Size, _ x: [Float], _ w: [Float], _ b: [Float], padding: MPSNNPaddingMethod = .sizeSame, _ make: ([Float], [Float]) -> MPSCNNKernel, _ back: () -> MPSCNNGradientKernel) {
    let pictures = [image(x, s.w, s.h, s.c), image(x.reversed(), s.w, s.h, s.c)]
    func ahead(_ w: [Float], _ b: [Float]) -> (MPSCNNKernel, [MPSImage]) { let k = make(w, b); k.padding = MPSNNDefaultPadding(method: padding); k.destinationImageAllocator = MPSImage.defaultAllocator(); var d: [MPSImage] = []; run { d = k.encodeBatch(commandBuffer: $0, sourceImages: pictures) }; return (k, d) }
    let (k, d) = ahead(w, b), n = d[0].width * d[0].height * d[0].featureChannels, g = [wild(n, 11), wild(n, 40)], states = k.resultStateBatch(sourceImage: pictures, sourceStates: nil, destinationImage: d)!, kernel = back(); kernel.destinationImageAllocator = MPSImage.defaultAllocator()
    run { b in _ = kernel.encodeBatch(commandBuffer: b, sourceGradients: g.map { image($0, d[0].width, d[0].height, d[0].featureChannels) }, sourceImages: pictures, gradientStates: states) }
    let state = states[0] as! MPSCNNConvolutionGradientState, all = g[0] + g[1]
    let realW = slopes(w, all) { ahead($0, b).1.flatMap { numbers($0) } }, realB = slopes(b, all) { ahead(w, $0).1.flatMap { numbers($0) } }
    check(states[0] === states[1] && near(numbers(state.gradientForWeights, w.count), realW, 0.03), "the weights of \(name)"); check(near(numbers(state.gradientForBiases, b.count), realB, 0.03), "the biases of \(name)")
  }
  static func normalizations() {
    let g: [Float] = [1.5, 0.5, -1, 2], b: [Float] = [0.1, 0.2, 0.3, 0.4], s: Size = (4, 3, 4), x = [wild(48, 3), wild(48, 77)]
    func batch(_ x: [[Float]], _ gamma: [Float], _ beta: [Float]) -> (MPSCNNBatchNormalizationState, [MPSImage], [MPSImage]) {
      let k = MPSCNNBatchNormalization(device: device, dataSource: BatchScale(gamma, beta)), from = x.map { image($0, 4, 3, 4) }, to = x.map { _ in image(wild(48), 4, 3, 4) }, t = k.resultState(sourceImage: from[0], sourceStates: nil, destinationImage: to[0])!
      run { MPSCNNBatchNormalizationStatistics(device: device).encodeBatch(to: $0, sourceImages: from, batchNormalizationState: t); k.encodeBatch(to: $0, sourceImages: from, batchNormalizationState: t, destinationImages: to) }; return (t, from, to)
    }
    let (t, from, to) = batch(x, g, b), out = to.flatMap { numbers($0) }; let mean = stride(from: 0, to: 96, by: 4).reduce(Float(0)) { $0 + out[$1] } / 24; check(abs(mean - 0.1) < 0.001, "a batch gets the mean beta: \(mean)")
    let up = [wild(48, 5), wild(48, 500)]; var r: [MPSImage] = []; let back = MPSCNNBatchNormalizationGradient(device: device, fusedNeuronDescriptor: nil); back.destinationImageAllocator = MPSImage.defaultAllocator()
    run { let u = up.map { image($0, 4, 3, 4) }; MPSCNNBatchNormalizationStatisticsGradient(device: device, fusedNeuronDescriptor: nil).encodeBatch(to: $0, sourceGradients: u, sourceImages: from, batchNormalizationState: t); r = back.encodeBatch(to: $0, sourceGradients: u, sourceImages: from, batchNormalizationState: t) }
    let all = up[0] + up[1]; check(near(r.flatMap { numbers($0) }, slopes(x[0] + x[1], all) { batch([Array($0[..<48]), Array($0[48...])], g, b).2.flatMap { numbers($0) } }, 0.03), "the way back of normalizing a batch")
    check(near(numbers(t.gradientForGamma()!, 4), slopes(g, all) { batch(x, $0, b).2.flatMap { numbers($0) } }, 0.03) && near(numbers(t.gradientForBeta()!, 4), slopes(b, all) { batch(x, g, $0).2.flatMap { numbers($0) } }, 0.03), "gamma and beta of a batch")
    way("normalizing a picture", s, { MPSCNNInstanceNormalization(device: device, dataSource: Scale(g, b)) }, MPSCNNInstanceNormalizationGradient(device: device), gap: 0.04); way("normalizing groups", s, { MPSCNNGroupNormalization(device: device, dataSource: Scale(g, b)) }, MPSCNNGroupNormalizationGradient(device: device), gap: 0.04)
  }
  static func arithmetic() {
    let a = wild(60, 1), b = wild(60, 90), one = wild(5, 33)
    for (name, k, make) in [("a sum", MPSCNNAdd(device: device) as MPSCNNArithmetic, { MPSCNNAddGradient(device: device, isSecondarySourceFilter: $0) as MPSCNNArithmeticGradient }), ("a difference", MPSCNNSubtract(device: device), { MPSCNNSubtractGradient(device: device, isSecondarySourceFilter: $0) }), ("a product", MPSCNNMultiply(device: device), { MPSCNNMultiplyGradient(device: device, isSecondarySourceFilter: $0) })] {
      (k.primaryScale, k.secondaryScale, k.bias) = (2, 0.5, 1); k.destinationImageAllocator = MPSImage.defaultAllocator()
      for (what, other, size) in [("", b, (4, 3, 5)), (" with one pixel", one, (1, 1, 5))] {
        func ahead(_ p: [Float], _ s: [Float]) -> MPSImage { var d: MPSImage!; run { d = k.encode(commandBuffer: $0, primaryImage: image(p, 4, 3, 5), secondaryImage: image(s, size.0, size.1, size.2)) }; return d }
        let g = wild(60, 17), p = image(a, 4, 3, 5), s = image(other, size.0, size.1, size.2), t = k.resultState(primaryImage: p, secondaryImage: s, sourceStates: nil, destinationImage: ahead(a, other))!
        for second in [false, true] {
          let back = make(second); (back.primaryScale, back.secondaryScale, back.bias) = (2, 0.5, 1); back.destinationImageAllocator = MPSImage.defaultAllocator(); var r: MPSImage!; run { r = back.encode(commandBuffer: $0, sourceGradient: image(g, 4, 3, 5), sourceImage: second ? p : s, gradientState: t) }
          check(near(numbers(r), second ? slopes(other, g) { numbers(ahead(a, $0)) } : slopes(a, g) { numbers(ahead($0, other)) }), "the way back of \(name)\(what), side \(second ? 2 : 1)")
        }
      }
    }
  }
}
