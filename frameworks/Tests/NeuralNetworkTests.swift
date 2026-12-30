import Foundation
import MetalPerformanceShaders

// The layers of networks. The expected numbers of the convolutions come from a separate program (NumPy).
final class Source: NSObject, MPSCNNConvolutionDataSource {
  let d: MPSCNNConvolutionDescriptor, w: UnsafeMutablePointer<Float>, b: UnsafeMutablePointer<Float>
  init(_ d: MPSCNNConvolutionDescriptor, _ groups: Int = 1, bias: (Int) -> Float = { _ in 0 }) {
    self.d = d; let o = d.outputFeatureChannels, h = d.kernelHeight, k = d.kernelWidth, i = d.inputFeatureChannels / groups; w = .allocate(capacity: o * h * k * i); b = .allocate(capacity: o); super.init()
    for a in 0..<o { b[a] = bias(a); for y in 0..<h { for x in 0..<k { for c in 0..<i { w[((a * h + y) * k + x) * i + c] = Float((a * 5 + y * 3 + x * 7 + c * 2) % 9) / 8 - 0.5 } } } }
  }
  func dataType() -> MPSDataType { .float32 }
  func descriptor() -> MPSCNNConvolutionDescriptor { d }
  func weights() -> UnsafeMutableRawPointer { UnsafeMutableRawPointer(w) }
  func biasTerms() -> UnsafeMutablePointer<Float>? { b }
  func load() -> Bool { true }
  func purge() {}
  func label() -> String? { "test" }
  func copy(with zone: NSZone? = nil) -> Any { self }
}
final class Normal: NSObject, MPSCNNBatchNormalizationDataSource {
  let p: (UnsafeMutablePointer<Float>, UnsafeMutablePointer<Float>) = (.allocate(capacity: 6), .allocate(capacity: 6))
  override init() { p.0.initialize(repeating: 0.5, count: 6); p.1.initialize(repeating: 4, count: 6) }
  func numberOfFeatureChannels() -> Int { 6 }
  func gamma() -> UnsafeMutablePointer<Float>? { nil }
  func beta() -> UnsafeMutablePointer<Float>? { p.0 }
  func mean() -> UnsafeMutablePointer<Float>? { p.0 }
  func variance() -> UnsafeMutablePointer<Float>? { p.1 }
  func load() -> Bool { true }
  func purge() {}
  func label() -> String? { nil }
}
final class Handle: NSObject, MPSHandle { func label() -> String? { "input" } }
final class Shifted: NSObject, MPSNNPadding {
  func paddingMethod() -> MPSNNPaddingMethod { .custom }
  func destinationImageDescriptor(forSourceImages: [MPSImage], sourceStates: [MPSState]?, for kernel: MPSKernel, suggestedDescriptor d: MPSImageDescriptor) -> MPSImageDescriptor { (kernel as! MPSCNNKernel).offset = MPSOffset(x: 2, y: 1, z: 0); d.width = 3; d.height = 2; return d }
}

@main struct Main {
  static let same3: [Float] = [-0.8125, -0.875, 1.0312, 1.5312, 3.7188, -1.375, -0.40625, 1.4062, 3.2188, 1.6562, 2.5, -0.46875, 0.5, -1.0625, 1.0312, -0.78125, 1.7812, -0.71875, 1, 0.1875, 2.1875, 1.5312, 3.125, 3.3125, -0.15625, -2.125, 2.9062, 0.625, 3.9688, 1.125]
  static let strideTL: [Float] = [0.84375, 0.4375, -1.5312, -0.15625, -0.46875, 0.96875, -0.625, -0.71875, -0.9375, 1.9062, -1.9375, -0.625, -2.1562, -0.78125, -1.0938, 1.8438, 0.3125, -1.375]
  static let strideBR: [Float] = [0.3125, -1.375, 0, -0.125, 1.0625, 0.78125, 1.5312, 1.3125, -0.84375, -2.5938, 1.5938, 1.4062, 0.0625, -0.25, 0.75, 0.21875, -0.625, 0.34375]
  static let valid: [Float] = [-1.4688, -0.78125, 1.2812, -0.09375, -0.09375, 1.2812, -0.78125, -1.4688]
  static let dilated: [Float] = [1.5, -1.75, 0.5, -2.0625, -1.1562, -0.96875, -0.78125, -0.59375, -1.75, 0.5, -2.0625, 1.2188]
  static let grouped: [Float] = [0.09375, -0.625, -1.0625, -0.90625, 0.1875, -1.125, -0.65625, 1.1875, 1.5312, -0.09375, 0.375, -1.1875, 1.1562, -1.0312, -0.46875, 1.3438, -0.53125, -0.9375, 0.34375, -0.9375, -0.1875, 1.4688, 1.0312, -1.2812, 1.4062, 0.25, -0.90625, 0.78125, -1.1875, 1.75, 0.375, -1.125, -0.125, 0, 0.03125, -0.09375]
  static let depthwise: [Float] = [0.78125, 0.84375, 0.4375, 0.9375, 0.625, 0.65625, 0.4375, -0.03125, 0.28125, 0.59375, 0.09375, 0.84375, 0.90625, 1.0938, 1.0938, 0.90625, 1, 1.1875, 0.21875, 0.0625, 0.0625, 0.90625, -0.03125, 0.15625]
  static let full: [Float] = [-1.3125, -0.9375, -4.7812]
  static let softmax: [Float] = [0.093362, 0.32587, 0.072711, 0.25379, 0.056627, 0.19765]
  static let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!
  static func image(_ h: Int, _ w: Int, _ c: Int, _ format: MPSImageFeatureChannelFormat = .float32, count: Int = 1) -> MPSImage { MPSImage(device: device, imageDescriptor: MPSImageDescriptor(channelFormat: format, width: w, height: h, featureChannels: c, numberOfImages: count, usage: [.shaderRead, .shaderWrite])) }
  static func source(_ h: Int, _ w: Int, _ c: Int) -> MPSImage {
    let i = image(h, w, c), v = (0..<h * w * c).map { n -> Float in let y = n / (w * c), x = n / c % w; return Float((y * 7 + x * 3 + n % c * 5) % 11) / 4 - 1 }
    i.writeBytes(v, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0); return i
  }
  static func read(_ i: MPSImage, _ index: Int = 0) -> [Float] { var v = [Float](repeating: 0, count: i.width * i.height * i.featureChannels); i.readBytes(&v, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: index); return v }
  static func run<T>(_ f: (any MTLCommandBuffer) -> T) -> T { let b = queue.makeCommandBuffer()!, r = f(b); b.commit(); b.waitUntilCompleted(); return r }
  static func run(_ k: MPSCNNKernel, _ s: MPSImage) -> MPSImage { run { k.encode(commandBuffer: $0, sourceImage: s) } }
  static func near(_ a: [Float], _ b: [Float], _ by: Float = 1e-3) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) <= by } }
  static func shape(_ k: Int, _ o: Int, step: Int = 1, spread: Int = 1, groups: Int = 1, _ type: MPSCNNConvolutionDescriptor.Type = MPSCNNConvolutionDescriptor.self) -> MPSCNNConvolutionDescriptor {
    let d = type.init(kernelWidth: k, kernelHeight: k, inputFeatureChannels: 6, outputFeatureChannels: o); d.strideInPixelsX = step; d.strideInPixelsY = step; d.dilationRateX = spread; d.dilationRateY = spread; d.groups = groups; return d
  }
  static func conv(_ s: Source, _ m: MPSNNPaddingMethod = .sizeSame) -> MPSCNNConvolution { let k = MPSCNNConvolution(device: device, weights: s); k.padding = MPSNNDefaultPadding(method: m); return k }

  static func main() {
    // Images
    let s = source(5, 6, 6)
    check(s.texture.arrayLength == 2 && s.pixelFormat == .rgba32Float && s.pixelSize == 32 && s.precision == 24, "six channels need two slices")
    var planes = [Float](repeating: 0, count: 180); s.readBytes(&planes, dataLayout: .featureChannelsxHeightxWidth, imageIndex: 0); let all = read(s)
    let turned = (0..<180).map { n -> Float in all[(n % 30) * 6 + n / 30] }; check(planes == turned, "planes and pixels hold the same numbers")
    let bytes = image(2, 2, 3, .unorm8, count: 2), given = (0..<12).map { UInt8($0 * 20) }; bytes.writeBytes(given, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 1); var back = [UInt8](repeating: 9, count: 12); bytes.readBytes(&back, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 1)
    check(back == given, "bytes come back"); bytes.batchRepresentation()[1].readBytes(&back, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0); check(back == given, "also from a part of the batch")
    let half = image(1, 2, 5, .float16); half.writeBytes((0..<10).map { Float16($0) / 4 }, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0); var small = [Float16](repeating: 0, count: 10); half.readBytes(&small, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0); check(small == (0..<10).map { Float16($0) / 4 }, "half precision")

    // Convolutions
    let r = run(conv(Source(shape(3, 5)) { Float($0) / 2 }), s), v = read(r)
    check(r.width == 6 && r.height == 5 && r.featureChannels == 5, "same size"); var some: [Float] = []; for y in [0, 2, 4] { for x in [0, 3] { for c in 0..<5 { some.append(v[(y * 6 + x) * 5 + c]) } } }; check(near(some, same3), "a 3 x 3 convolution with a bias")
    check(near(read(run(conv(Source(shape(2, 2, step: 2))), s)), strideTL), "steps of two, the extra row on top"); check(near(read(run(conv(Source(shape(2, 2, step: 2)), [.sizeSame, .addRemainderToBottomRight]), s)), strideBR), "the extra row at the bottom")
    check(near(read(run(conv(Source(shape(3, 2, step: 2)), .validOnly), s)), valid), "only inside the picture")
    check(near(read(run(conv(Source(shape(2, 1, spread: 2)), .validOnly), s)), dilated), "a kernel with gaps"); check(near(read(run(conv(Source(shape(3, 4, step: 2, groups: 2), 2)), s)), grouped), "two groups")
    check(near(read(run(conv(Source(shape(3, 6, step: 3, MPSCNNDepthWiseConvolutionDescriptor.self), 6)), s)), depthwise), "every channel by itself")
    let wide = MPSCNNConvolutionDescriptor(kernelWidth: 6, kernelHeight: 5, inputFeatureChannels: 6, outputFeatureChannels: 3), fully = Source(wide), one = image(1, 1, 3)
    check(near(read(run(MPSCNNFullyConnected(device: device, weights: fully), s)), full), "fully connected"); run { MPSCNNFullyConnected(device: device, convolutionDescriptor: wide, kernelWeights: fully.w, biasTerms: nil, flags: .none).encode(commandBuffer: $0, sourceImage: s, destinationImage: one) }; check(near(read(one), full), "and into an image")
    let cut = shape(3, 2, step: 2); cut.fusedNeuronDescriptor = .cnnNeuronDescriptor(with: .reLU, a: 0.5); check(near(read(run(conv(Source(cut), .validOnly), s)), valid.map { $0 < 0 ? $0 / 2 : $0 }), "with a neuron")
    let blocks = shape(1, 4, MPSCNNSubPixelConvolutionDescriptor.self) as! MPSCNNSubPixelConvolutionDescriptor, plain = read(run(conv(Source(shape(1, 4))), s)); blocks.subPixelScaleFactor = 2; let large = run(conv(Source(blocks)), s), lv = read(large)
    check(large.width == 12 && large.height == 10 && large.featureChannels == 1 && lv[0] == plain[0] && lv[1] == plain[1] && lv[12] == plain[2] && lv[13] == plain[3], "channels become blocks of pixels")
    let shift = conv(Source(shape(1, 1))); shift.padding = Shifted(); let base = read(run(conv(Source(shape(1, 1))), s)), shifted = run(shift, s); check(shifted.width == 3 && read(shifted) == [8, 9, 10, 14, 15, 16].map { base[$0] }, "an app's own padding")

    // Pooling
    func at(_ x: Int, _ y: Int, _ c: Int) -> Float { all[(y * 6 + x) * 6 + c] }
    let most = run(MPSCNNPoolingMax(device: device, kernelWidth: 2, kernelHeight: 2, strideInPixelsX: 2, strideInPixelsY: 2), s); check(most.width == 3 && most.height == 3, "pooling makes it smaller")
    let valids = MPSCNNPoolingMax(device: device, kernelWidth: 2, kernelHeight: 2, strideInPixelsX: 2, strideInPixelsY: 2); valids.padding = MPSNNDefaultPadding(method: .validOnly); let m = run(valids, s); check(m.height == 2 && read(m)[6 + 1] == max(at(2, 0, 1), at(3, 0, 1), at(2, 1, 1), at(3, 1, 1)), "the largest")
    let corner: Float = at(0, 0, 0) + at(1, 0, 0) + at(0, 1, 0) + at(1, 1, 0)
    let mean = MPSCNNPoolingAverage(device: device, kernelWidth: 3, kernelHeight: 3); check(abs(read(run(mean, s))[0] - corner / 4) < 1e-5, "the mean of what is inside"); mean.edgeMode = .zero; check(abs(read(run(mean, s))[0] - corner / 9) < 1e-5, "or with zeros around")

    // Back from a convolution, with the rules measured on Apple's simulator: 1 2 / 3 4 with the kernel 1 2 / 3 4, which is turned
    func grown(_ stride: Int) -> MPSImage {
      let source = Source({ let d = MPSCNNConvolutionDescriptor(kernelWidth: 2, kernelHeight: 2, inputFeatureChannels: 1, outputFeatureChannels: 1); d.strideInPixelsX = stride; d.strideInPixelsY = stride; return d }()); for i in 0..<4 { source.w[i] = Float(i + 1) }
      let l = MPSCNNConvolutionTranspose(device: device, weights: source)
      l.padding = MPSNNDefaultPadding(method: .sizeFull); l.destinationImageAllocator = MPSImage.defaultAllocator()
      let small = image(2, 2, 1); var v: [Float] = [1, 2, 3, 4]; small.writeBytes(&v, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0); return run { l.encode(commandBuffer: $0, sourceImage: small) }
    }
    check(near(read(grown(1)), [4, 11, 6, 14, 30, 14, 6, 11, 4]), "transposed: \(read(grown(1)))"); check(near(read(grown(2)), [4, 3, 8, 6, 2, 1, 4, 2, 12, 9, 16, 12, 6, 3, 8, 4]), "transposed, two apart: \(read(grown(2)))")

    // One pixel at a time
    check(near(Array(read(run(MPSCNNSoftMax(device: device), s))[48..<54]), softmax), "softmax"); check(near(Array(read(run(MPSCNNLogSoftMax(device: device), s))[48..<54]), softmax.map { log($0) }), "its logarithm")
    let formulas: [(MPSCNNNeuronType, (Float) -> Float)] = [(.reLU, { max($0, 0) + 0.7 * min($0, 0) }), (.linear, { 0.7 * $0 + 0.3 }), (.sigmoid, { 1 / (1 + exp(-$0)) }), (.hardSigmoid, { min(max(0.7 * $0 + 0.3, 0), 1) }), (.tanH, { 0.7 * tanh(0.3 * $0) }), (.absolute, { abs($0) }), (.softPlus, { (x: Float) -> Float in 0.7 * log(1 + exp(0.3 * x)) }), (.softSign, { $0 / (1 + abs($0)) }), (.ELU, { $0 >= 0 ? $0 : 0.7 * (exp($0) - 1) }), (.reLUN, { min(max($0, 0) + 0.7 * min($0, 0), 0.3) })]
    for (t, f) in formulas { check(near(read(run(MPSCNNNeuron(device: device, neuronDescriptor: .cnnNeuronDescriptor(with: t, a: 0.7, b: 0.3)), s)), all.map(f)), "neuron \(t)") }
    check(near(read(run(MPSCNNBatchNormalization(device: device, dataSource: Normal()), s)), all.map { ($0 - 0.5) / 2 + 0.5 }), "batch normalization")
    let near5 = MPSCNNCrossChannelNormalization(device: device, kernelSize: 5); near5.alpha = 0.5; near5.beta = 0.75; near5.delta = 1; let sum = [1, 2, 3, 4, 5].reduce(Float(0)) { $0 + at(1, 1, $1) * at(1, 1, $1) }; check(abs(read(run(near5, s))[(6 + 1) * 6 + 3] - at(1, 1, 3) / pow(1 + 0.1 * sum, 0.75)) < 1e-4, "neighbouring channels")
    let local = MPSCNNLocalContrastNormalization(device: device, kernelWidth: 3, kernelHeight: 3); local.alpha = 1; local.delta = 0; var around: [Float] = []; for y in 1...3 { for x in 1...3 { around.append(at(x, y, 2)) } }; let mid: Float = around.reduce(0, +) / 9, spread: Float = around.reduce(Float(0)) { (r: Float, k: Float) -> Float in r + (k - mid) * (k - mid) } / 9; check(abs(read(run(local, s))[(2 * 6 + 2) * 6 + 2] - (at(2, 2, 2) - mid) / spread.squareRoot()) < 1e-3, "local contrast")
    let twice = run(MPSCNNUpsamplingNearest(device: device, integerScaleFactorX: 2, integerScaleFactorY: 3), s); check(twice.width == 12 && twice.height == 15 && read(twice)[(4 * 12 + 3) * 6 + 2] == at(1, 1, 2), "larger, with sharp edges")
    let ends = read(run(MPSCNNUpsamplingBilinear(device: device, integerScaleFactorX: 3, integerScaleFactorY: 3, alignCorners: true), s)); check(abs(ends[17 * 6] - at(5, 0, 0)) < 1e-5 && abs(ends[14 * 18 * 6] - at(0, 4, 0)) < 1e-5, "larger and smooth, the corners in place")
    let sums = run { MPSCNNAdd(device: device).encode(commandBuffer: $0, primaryImage: s, secondaryImage: s) }; check(near(read(sums), all.map { $0 * 2 }), "sums")

    // A network
    let input = MPSNNImageNode(handle: Handle()), first = MPSCNNConvolutionNode(source: input, weights: Source(shape(3, 5)) { Float($0) / 2 }), left = MPSCNNNeuronReLUNode(source: first.resultImage), right = MPSCNNPoolingMaxNode(source: input, filterSize: 1), both = MPSNNConcatenationNode(sources: [left.resultImage, right.resultImage])
    let graph = MPSNNGraph(device: device, resultImage: MPSNNAdditionNode(leftSource: both.resultImage, rightSource: both.resultImage).resultImage)!; graph.format = .float32
    check(graph.sourceImageHandles.count == 1 && graph.readCountForSourceImage(at: 0) == 2, "the graph finds its input")
    let result = run { graph.encode(to: $0, sourceImages: [s])! }, g = read(result); var expected: [Float] = []; for p in 0..<30 { for c in 0..<11 { let one = c < 5 ? max(0, v[p * 5 + c]) : all[p * 6 + c - 5]; expected.append(2 * one) } }; check(result.featureChannels == 11 && near(g, expected), "a graph with two branches")
    let done = DispatchSemaphore(value: 0); graph.executeAsync(withSourceImages: [s]) { i, _ in if i != nil { done.signal() } }; check(done.wait(timeout: .now() + 5) == .success, "and by itself")

    // How long an ordinary layer takes
    let big = image(56, 56, 64, .float16), layer = Source({ let d = MPSCNNConvolutionDescriptor(kernelWidth: 3, kernelHeight: 3, inputFeatureChannels: 64, outputFeatureChannels: 64); return d }()), k = conv(layer), began = Date(); _ = run(k, big); print("56 x 56, 64 to 64 channels, 3 x 3: \(Int(Date().timeIntervalSince(began) * 1000)) ms")
    finish("Networks")
  }
}
