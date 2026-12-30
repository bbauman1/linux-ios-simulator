import Foundation
import Metal

// The way back through the layers of a network, for training. Every kernel here takes the gradient of a layer's result
// and gives the gradient of its source. The state that the layer left behind says where its result lay.

open class MPSNNGradientState: MPSState {
  var frame: Frame?, source = (0, 0, 0), images: [MPSImage] = [], offsets: [MPSOffset] = [], shift = (0, 0), aligned = false
}
open class MPSNNBinaryGradientState: MPSNNGradientState {}
open class MPSNNMultiaryGradientState: MPSNNGradientState {}
public final class MPSCNNArithmeticGradientState: MPSNNBinaryGradientState {}

public func MPSStateBatchIncrementReadCount(_ batch: [MPSState]?, _ amount: Int) -> Int {
  var seen: Set<ObjectIdentifier> = []; for s in batch ?? [] where seen.insert(ObjectIdentifier(s)).inserted { s.readCount += amount }; return batch?.count ?? 0
}
public func MPSStateBatchSynchronize(_ batch: [MPSState], _ b: any MTLCommandBuffer) { batch.forEach { $0.synchronize(on: b) } }
public func MPSStateBatchResourceSize(_ batch: [MPSState]?) -> Int { var seen: Set<ObjectIdentifier> = []; return (batch ?? []).reduce(0) { seen.insert(ObjectIdentifier($1)).inserted ? $0 + $1.resourceSize() : $0 } }

/// One Float for each number, in a buffer
func floats(_ b: any MTLBuffer) -> UnsafeMutableBufferPointer<Float> { UnsafeMutableBufferPointer(start: b.contents().assumingMemoryBound(to: Float.self), count: b.length / 4) }
func fresh(_ d: any MTLDevice, _ n: Int) -> any MTLBuffer { d.makeBuffer(length: max(4, n * 4), options: [])! }

// MARK: Weights and biases in buffers

/// The weights, one Float each, ordered by result channel, row, column and source channel
open class MPSCNNConvolutionWeightsAndBiasesState: MPSState {
  public private(set) var weightsOffset = 0, biasesOffset = 0
  open var weights: any MTLBuffer { all[0] as! any MTLBuffer }
  open var biases: (any MTLBuffer)? { all.count > 1 ? all[1] as? any MTLBuffer : nil }
  public convenience init(weights: any MTLBuffer, biases: (any MTLBuffer)?) { self.init(resources: [weights] + (biases.map { [$0] } ?? [])) }
  public convenience init(weights: any MTLBuffer, weightsOffset: Int, biases: (any MTLBuffer)?, biasesOffset: Int, cnnConvolutionDescriptor: MPSCNNConvolutionDescriptor) { self.init(weights: weights, biases: biases); self.weightsOffset = weightsOffset; self.biasesOffset = biasesOffset }
  public convenience init(device: any MTLDevice, cnnConvolutionDescriptor d: MPSCNNConvolutionDescriptor) { self.init(weights: fresh(device, Weights.count(d)), biases: fresh(device, d.outputFeatureChannels)) }
  open class func temporaryCNNConvolutionWeightsAndBiasesState(with b: any MTLCommandBuffer, cnnConvolutionDescriptor d: MPSCNNConvolutionDescriptor) -> Self { let s = Self(resources: [fresh(b.device, Weights.count(d)), fresh(b.device, d.outputFeatureChannels)]); s.isTemporary = true; return s }
  override public required init(resources: [any MTLResource]?) { super.init(resources: resources) }
  /// What a layer's weights are when the buffer runs
  convenience init(_ b: any MTLCommandBuffer, _ box: WeightBox, _ d: MPSCNNConvolutionDescriptor) {
    self.init(device: b.device, cnnConvolutionDescriptor: d); nonisolated(unsafe) let me = self // which keeps the buffers until they are used
    _simRun(b) { let to = floats(me.weights), side = floats(me.biases!); let w = box.now; for i in w.kernel.indices { to[i] = w.kernel[i] }; for i in 0..<side.count { side[i] = w.bias?[i] ?? 0 } }
  }
  func load(into box: WeightBox, _ d: MPSCNNConvolutionDescriptor) {
    let p = (weights.contents() + weightsOffset).assumingMemoryBound(to: Float.self); box.now = Weights(p, biases.map { ($0.contents() + biasesOffset).assumingMemoryBound(to: Float.self) }, d)
  }
  func load(_ b: any MTLCommandBuffer, _ box: WeightBox, _ d: MPSCNNConvolutionDescriptor) { nonisolated(unsafe) let me = self, d = d; _simRun(b) { me.load(into: box, d) } }
}
open class MPSCNNNormalizationGammaAndBetaState: MPSState {
  open var gamma: any MTLBuffer { all[0] as! any MTLBuffer }
  open var beta: any MTLBuffer { all[1] as! any MTLBuffer }
  public convenience init(gamma: any MTLBuffer, beta: any MTLBuffer) { self.init(resources: [gamma, beta]) }
  override public required init(resources: [any MTLResource]?) { super.init(resources: resources) }
  open class func temporaryState(with b: any MTLCommandBuffer, numberOfFeatureChannels n: Int) -> Self { let s = Self(resources: [fresh(b.device, n), fresh(b.device, n)]); s.isTemporary = true; return s }
  func load(_ b: any MTLCommandBuffer, _ box: NormalBox) { nonisolated(unsafe) let me = self; _simRun(b) { let g = floats(me.gamma), s = floats(me.beta); box.gamma = Array(g.prefix(box.gamma.count)); box.beta = Array(s.prefix(box.beta.count)) } }
}
open class MPSCNNNormalizationMeanAndVarianceState: MPSState {
  open var mean: any MTLBuffer { all[0] as! any MTLBuffer }
  open var variance: any MTLBuffer { all[1] as! any MTLBuffer }
  public convenience init(mean: any MTLBuffer, variance: any MTLBuffer) { self.init(resources: [mean, variance]) }
  override public required init(resources: [any MTLResource]?) { super.init(resources: resources) }
  open class func temporaryState(with b: any MTLCommandBuffer, numberOfFeatureChannels n: Int) -> Self { let s = Self(resources: [fresh(b.device, n), fresh(b.device, n)]); s.isTemporary = true; return s }
  func load(_ b: any MTLCommandBuffer, _ box: NormalBox) { nonisolated(unsafe) let me = self; _simRun(b) { let m = floats(me.mean), v = floats(me.variance); box.mean = Array(m.prefix(box.mean.count)); box.variance = Array(v.prefix(box.variance.count)) } }
}

// MARK: The common part

/// Gradient of the result, source of the layer and place of the result, to gradient of the source
typealias Back = @Sendable (_ gradient: Tensor, _ source: Tensor, Frame) -> Tensor

open class MPSCNNGradientKernel: MPSCNNBinaryKernel {
  open var kernelOffsetX = 0, kernelOffsetY = 0
  override public init(device: any MTLDevice) { super.init(device: device) }
  override open var isBackwards: Bool { true }
  func back(_ t: MPSState) -> Back { { g, _, _ in g } }
  /// Runs before the first picture of a batch.
  func begin(_ t: MPSState) -> (@Sendable () -> Void)? { nil }
  func sourceSize(_ s: MPSImage, _ t: MPSState) -> (Int, Int, Int) { (s.width, s.height, s.featureChannels) }

  open func encode(commandBuffer b: any MTLCommandBuffer, sourceGradient g: MPSImage, sourceImage s: MPSImage, gradientState t: MPSState) -> MPSImage { let d = target(b, g, s, t); encode(commandBuffer: b, sourceGradient: g, sourceImage: s, gradientState: t, destinationGradient: d); return d }
  open func encode(commandBuffer b: any MTLCommandBuffer, sourceGradient g: MPSImage, sourceImage s: MPSImage, gradientState t: MPSState, destinationGradient d: MPSImage) { start(b, t); go(b, g, s, t, d) }
  open func encodeBatch(commandBuffer b: any MTLCommandBuffer, sourceGradients g: [MPSImage], sourceImages s: [MPSImage], gradientStates t: [MPSState]) -> [MPSImage] {
    let d = g.indices.map { target(b, g[$0], s[$0], t[$0]) }; encodeBatch(commandBuffer: b, sourceGradients: g, sourceImages: s, gradientStates: t, destinationGradients: d); return d
  }
  /// Pictures that share a state add up what they find for the weights.
  open func encodeBatch(commandBuffer b: any MTLCommandBuffer, sourceGradients g: [MPSImage], sourceImages s: [MPSImage], gradientStates t: [MPSState], destinationGradients d: [MPSImage]) {
    var seen: Set<ObjectIdentifier> = []; for i in g.indices { if seen.insert(ObjectIdentifier(t[i])).inserted { start(b, t[i]) }; go(b, g[i], s[i], t[i], d[i]) }
  }
  override open func encode(commandBuffer b: any MTLCommandBuffer, primaryImage g: MPSImage, secondaryImage s: MPSImage) -> MPSImage { encode(commandBuffer: b, sourceGradient: g, sourceImage: s, gradientState: MPSNNGradientState(resources: nil)) }
  override open func encode(commandBuffer b: any MTLCommandBuffer, primaryImage g: MPSImage, secondaryImage s: MPSImage, destinationImage d: MPSImage) { encode(commandBuffer: b, sourceGradient: g, sourceImage: s, gradientState: MPSNNGradientState(resources: nil), destinationGradient: d) }

  private func start(_ b: any MTLCommandBuffer, _ t: MPSState) { if let f = begin(t) { nonisolated(unsafe) let t = t; _simRun(b) { withExtendedLifetime(t) { f() } } } }
  private func target(_ b: any MTLCommandBuffer, _ g: MPSImage, _ s: MPSImage, _ t: MPSState) -> MPSImage {
    let n = sourceSize(s, t); return destinationImageAllocator.image(for: b, imageDescriptor: MPSImageDescriptor(channelFormat: g.featureChannelFormat == .none ? .float16 : g.featureChannelFormat, width: n.0, height: n.1, featureChannels: n.2, numberOfImages: g.numberOfImages, usage: [.shaderRead, .shaderWrite]), kernel: self)
  }
  private func go(_ b: any MTLCommandBuffer, _ g: MPSImage, _ s: MPSImage, _ t: MPSState, _ d: MPSImage) {
    var f = shape; f.x = secondaryOffset.x; f.y = secondaryOffset.y; f.width = g.width; f.height = g.height; f.wholeWidth = g.width; f.wholeHeight = g.height; f.edge = secondaryEdgeMode
    if let known = (t as? MPSNNGradientState)?.frame { f.x = known.x; f.y = known.y; f.edge = known.edge }
    let frame = f, back = back(t), to = destinationFeatureChannelOffset; nonisolated(unsafe) let g = g, s = s, d = d, t = t
    _simRun(b) { withExtendedLifetime(t) { for i in 0..<min(g.numberOfImages, d.numberOfImages) { back(Tensor(g, i), Tensor(s, min(i, s.numberOfImages - 1)), frame).write(d, i, 0, 0, to) } } }
  }
}
extension Tensor {
  /// Adds up tables that several cores fill. The number of parts stays the same on every machine, so the sums do too.
  static func sum(_ parts: Int, _ sizes: [Int], cost: Int, _ body: @Sendable (Int, [UnsafeMutablePointer<Float>]) -> Void) -> [[Float]] {
    let all = sizes.reduce(0, +); var table = [Float](repeating: 0, count: all * max(1, parts))
    table.withUnsafeMutableBufferPointer { nonisolated(unsafe) let p = $0.baseAddress!; parallel(parts, cost) { i in var at = p + i * all; body(i, sizes.map { n in defer { at += n }; return at }) } }
    for i in 1..<max(1, parts) { for k in 0..<all { table[k] += table[i * all + k] } }
    var at = 0; return sizes.map { n in defer { at += n }; return Array(table[at..<at + n]) }
  }
  init(_ w: Int, _ h: Int, _ c: Int, data: [Float]) { width = w; height = h; channels = c; self.data = data }
  static func like(_ s: Tensor) -> Tensor { Tensor(s.width, s.height, s.channels) }
}
/// The way back of `moved`
func unmoved(_ g: Tensor, _ s: Tensor, _ f: Frame) -> Tensor {
  if f.x == 0, f.y == 0, f.stepX == 1, f.stepY == 1, s.width == g.width, s.height == g.height { return g }
  var o = Tensor(s.width, s.height, g.channels)
  for y in 0..<g.height { for x in 0..<g.width {
    var u = f.x + x * f.stepX, v = f.y + y * f.stepY
    if u < 0 || v < 0 || u >= s.width || v >= s.height { if f.edge == .zero || f.edge == .constant { continue }; u = place(u, s.width, f.edge); v = place(v, s.height, f.edge) }
    for c in 0..<g.channels { o[u, v, c] += g[x, y, c] }
  } }
  return o
}
/// Combines tables of the same size, number by number.
private func zipped(_ a: Tensor, _ b: Tensor, _ f: @Sendable (Float, Float, _ channel: Int) -> Float) -> Tensor {
  Tensor(a.width, a.height, a.channels) { y, to in let n = a.width * a.channels; for i in 0..<n { to[i] = f(a.data[y * n + i], b.data[y * n + i], i % a.channels) } }
}

// MARK: Neurons

extension MPSNNNeuronDescriptor {
  /// How steep the function is at a place
  var slope: @Sendable (Float, Int) -> Float {
    let a = a, b = b, c = c
    switch neuronType {
    case .none, .count: return { _, _ in 1 }
    case .reLU: return { x, _ in x >= 0 ? 1 : a }
    case .linear: return { _, _ in a }
    case .sigmoid: return { x, _ in let y = 1 / (1 + exp(-x)); return y * (1 - y) }
    case .hardSigmoid: return { x, _ in let y = a * x + b; return y > 0 && y < 1 ? a : 0 }
    case .tanH: return { x, _ in let y = tanh(b * x); return a * b * (1 - y * y) }
    case .absolute: return { x, _ in x > 0 ? 1 : x < 0 ? -1 : 0 }
    case .softPlus: return { x, _ in a * b / (1 + exp(-b * x)) }
    case .softSign: return { x, _ in let y = 1 + abs(x); return 1 / (y * y) }
    case .ELU: return { x, _ in x >= 0 ? 1 : a * exp(x) }
    case .pReLU:
      let d = data ?? Data(), v = (0..<d.count / 4).map { i in d.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: i * 4, as: Float.self) } }
      return { x, k in x >= 0 || k >= v.count ? 1 : v[k] }
    case .reLUN: return { x, _ in x < 0 ? a : x <= b ? 1 : 0 }
    case .power: return { x, _ in a * c * pow(a * x + b, c - 1) }
    case .exponential: return { x, _ in c > 0 && c != 1 ? a * log(c) * pow(c, a * x + b) : a * exp(a * x + b) }
    case .logarithm: return { x, _ in a / ((a * x + b) * (c > 0 && c != 1 ? log(c) : 1)) }
    case .geLU: return { x, _ in 0.5 * (1 + erf(x * Float(0.5).squareRoot())) + x * exp(-x * x / 2) * 0.398_942_28 }
    }
  }
}
open class MPSCNNNeuronGradient: MPSCNNGradientKernel {
  let descriptor: MPSNNNeuronDescriptor
  public init(device: any MTLDevice, neuronDescriptor d: MPSNNNeuronDescriptor) { descriptor = d.copy() as! MPSNNNeuronDescriptor; super.init(device: device) }
  open var neuronType: MPSCNNNeuronType { descriptor.neuronType }
  open var a: Float { descriptor.a }
  open var b: Float { descriptor.b }
  open var c: Float { descriptor.c }
  open var data: Data? { descriptor.data }
  override func back(_ t: MPSState) -> Back { let f = descriptor.slope; return { g, s, frame in unmoved(zipped(g, moved(s, frame)) { $0 * f($1, $2) }, s, frame) } }
}

// MARK: Convolutions

public struct MPSCNNConvolutionGradientOption: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let gradientWithData = Self(rawValue: 1), gradientWithWeightsAndBias = Self(rawValue: 2), all = Self(rawValue: 3)
}
/// Holds the gradients of the weights and biases, one Float each, in the order of the weights.
open class MPSCNNConvolutionGradientState: MPSNNGradientState {
  public private(set) var convolution: MPSCNNConvolution!
  var layer: MPSCNNConvolutionDescriptor { convolution.descriptor }
  init(_ c: MPSCNNConvolution) { convolution = c; super.init(resources: [fresh(c.device, Weights.count(c.descriptor)), fresh(c.device, c.outputFeatureChannels)]) }
  override fileprivate init(resources: [any MTLResource]?) { super.init(resources: resources) }
  open var gradientForWeights: any MTLBuffer { all[0] as! any MTLBuffer }
  open var gradientForBiases: any MTLBuffer { all[1] as! any MTLBuffer }
  open var gradientForWeightsLayout: MPSCNNConvolutionWeightsLayout { .OHWI }
  open var sourceWidth: Int { source.0 }
  open var sourceHeight: Int { source.1 }
}
public final class MPSCNNConvolutionTransposeGradientState: MPSCNNConvolutionGradientState {
  public private(set) var convolutionTranspose: MPSCNNConvolutionTranspose!
  override var layer: MPSCNNConvolutionDescriptor { convolutionTranspose.descriptor }
  init(_ c: MPSCNNConvolutionTranspose) { convolutionTranspose = c; super.init(resources: [fresh(c.device, Weights.count(c.descriptor)), fresh(c.device, c.outputFeatureChannels)]) }
}
private func clear(_ t: MPSState) -> (@Sendable () -> Void)? {
  guard let t = t as? MPSCNNConvolutionGradientState else { return nil }
  nonisolated(unsafe) let state = t; return { let a = floats(state.gradientForWeights), b = floats(state.gradientForBiases); a.update(repeating: 0); b.update(repeating: 0) }
}
open class MPSCNNConvolutionGradient: MPSCNNGradientKernel {
  let descriptor: MPSCNNConvolutionDescriptor
  var weights: WeightBox
  public private(set) var dataSource: any MPSCNNConvolutionDataSource
  open var gradientOption = MPSCNNConvolutionGradientOption.all
  open var sourceGradientFeatureChannels: Int { descriptor.outputFeatureChannels }
  open var sourceImageFeatureChannels: Int { descriptor.inputFeatureChannels }
  open var groups: Int { descriptor.groups }
  open var channelMultiplier: Int { (descriptor as? MPSCNNDepthWiseConvolutionDescriptor)?.channelMultiplier ?? 0 }
  public init(device: any MTLDevice, weights s: any MPSCNNConvolutionDataSource) {
    descriptor = s.descriptor().copy() as! MPSCNNConvolutionDescriptor; weights = WeightBox(Weights(s, descriptor)); dataSource = s; super.init(device: device); let d = descriptor
    (shape.windowX, shape.windowY, shape.stepX, shape.stepY, shape.spreadX, shape.spreadY) = (d.kernelWidth, d.kernelHeight, d.strideInPixelsX, d.strideInPixelsY, d.dilationRateX, d.dilationRateY)
  }
  open func reloadWeightsAndBiasesFromDataSource() { weights = WeightBox(Weights(dataSource, descriptor)) }
  open func reloadWeightsAndBiases(with b: any MTLCommandBuffer, state: MPSCNNConvolutionWeightsAndBiasesState) { state.load(b, weights, descriptor) }
  override open var isStateModified: Bool { true }
  override func begin(_ t: MPSState) -> (@Sendable () -> Void)? { clear(t) }
  override func back(_ t: MPSState) -> Back {
    let box = weights, d = descriptor, out = d.outputFeatureChannels, split = d.split, each = d.inputFeatureChannels / split, made = out / split, f = d.neuronType() == .none ? nil : d.fusedNeuronDescriptor.slope, block = (d as? MPSCNNSubPixelConvolutionDescriptor)?.subPixelScaleFactor ?? 1
    let state = t as? MPSCNNConvolutionGradientState, wantData = gradientOption.contains(.gradientWithData), wantWeights = gradientOption.contains(.gradientWithWeightsAndBias) && state != nil
    nonisolated(unsafe) let toWeights = state.map { floats($0.gradientForWeights) }, toBiases = state.map { floats($0.gradientForBiases) }
    // The numbers before the neuron, which its slope depends on
    let before = f == nil ? nil : MPSCNNConvolution(device: device, weights: dataSource); before?.weights = box; let again = before?.convolve(neuron: false)
    return { g, s, frame in
      let w = box.now, n = frame.windowX * frame.windowY * each; var g = g, q = frame
      if let f, let again { g = zipped(g, again(s, frame)) { $0 * f($1, $2) } }
      if block > 1 {
        let c = g.channels, big = g; q.width = g.width / block; q.height = g.height / block
        g = Tensor(q.width, q.height, out) { y, to in for x in 0..<q.width { for o in 0..<out { let k = o % (block * block); to[x * out + o] = big[x * block + k % block, y * block + k / block, min(c - 1, o / (block * block))] } } }
      }
      let g1 = g, q1 = q, parts = min(8, max(1, g.height)), all = s.channels, sizes = [s.data.count, wantWeights ? out * n : 0, wantWeights ? out : 0]
      let sums = g1.data.withUnsafeBufferPointer { g0 in s.data.withUnsafeBufferPointer { from in w.kernel.withUnsafeBufferPointer { kernel in
        nonisolated(unsafe) let g0 = g0, from = from, kernel = kernel
        return Tensor.sum(parts, sizes, cost: g1.data.count / parts * n * 2) { part, to in
          withUnsafeTemporaryAllocation(of: Float.self, capacity: n * 2) { room in
            let window = room.baseAddress!, down = window + n; var places = [Int](repeating: -1, count: q1.windowX * q1.windowY)
            for y in part * g1.height / parts..<(part + 1) * g1.height / parts { let top = q1.top(y)
              for x in 0..<g1.width { let left = q1.left(x), row = g0.baseAddress! + (y * g1.width + x) * out
                for j in 0..<q1.windowY { for i in 0..<q1.windowX {
                  var u = left + i * q1.spreadX, v = top + j * q1.spreadY
                  if u < 0 || v < 0 || u >= s.width || v >= s.height { if q1.edge == .zero || q1.edge == .constant { places[j * q1.windowX + i] = -1; continue }; u = place(u, s.width, q1.edge); v = place(v, s.height, q1.edge) }
                  places[j * q1.windowX + i] = (v * s.width + u) * all
                } }
                for k in 0..<split {
                  if wantWeights {
                    for (i, p) in places.enumerated() { let at = window + i * each; if p < 0 { at.update(repeating: 0, count: each) } else { at.update(from: from.baseAddress! + p + k * each, count: each) } }
                    for o in k * made..<(k + 1) * made where row[o] != 0 { _simAddRows(to[1] + o * n, window, n, row + o, 1, 1, n) }
                  }
                  if wantData {
                    down.update(repeating: 0, count: n); _simAddRows(down, kernel.baseAddress! + k * made * n, n, row + k * made, 1, made, n)
                    for (i, p) in places.enumerated() where p >= 0 { let at = to[0] + p + k * each, add = down + i * each; for c in 0..<each { at[c] += add[c] } }
                  }
                }
                if wantWeights { for o in 0..<out { to[2][o] += row[o] } }
              }
            }
          }
        }
      } } }
      if wantWeights, let toWeights, let toBiases { for i in sums[1].indices { toWeights[i] += sums[1][i] }; for i in sums[2].indices { toBiases[i] += sums[2][i] } }
      return Tensor(s.width, s.height, all, data: sums[0])
    }
  }
}
public final class MPSCNNFullyConnectedGradient: MPSCNNConvolutionGradient {
  override public init(device: any MTLDevice, weights: any MPSCNNConvolutionDataSource) { super.init(device: device, weights: weights); secondaryOffset = MPSOffset(x: descriptor.kernelWidth / 2, y: descriptor.kernelHeight / 2, z: 0) }
}
open class MPSCNNConvolutionTransposeGradient: MPSCNNGradientKernel {
  let descriptor: MPSCNNConvolutionDescriptor
  var weights: WeightBox
  public private(set) var dataSource: any MPSCNNConvolutionDataSource
  open var gradientOption = MPSCNNConvolutionGradientOption.all
  open var sourceGradientFeatureChannels: Int { descriptor.outputFeatureChannels }
  open var sourceImageFeatureChannels: Int { descriptor.inputFeatureChannels }
  open var groups: Int { descriptor.groups }
  public init(device: any MTLDevice, weights s: any MPSCNNConvolutionDataSource) {
    descriptor = s.descriptor().copy() as! MPSCNNConvolutionDescriptor; weights = WeightBox(Weights(s, descriptor)); dataSource = s; super.init(device: device); let d = descriptor
    (shape.windowX, shape.windowY, shape.stepX, shape.stepY, shape.spreadX, shape.spreadY) = (d.kernelWidth, d.kernelHeight, d.strideInPixelsX, d.strideInPixelsY, d.dilationRateX, d.dilationRateY)
  }
  open func reloadWeightsAndBiasesFromDataSource() { weights = WeightBox(Weights(dataSource, descriptor)) }
  open func reloadWeightsAndBiases(with b: any MTLCommandBuffer, state: MPSCNNConvolutionWeightsAndBiasesState) { state.load(b, weights, descriptor) }
  override open var isStateModified: Bool { true }
  override func begin(_ t: MPSState) -> (@Sendable () -> Void)? { clear(t) }
  override func back(_ t: MPSState) -> Back {
    let box = weights, d = descriptor, out = d.outputFeatureChannels, split = d.split, each = d.inputFeatureChannels / split, made = out / split, f = d.neuronType() == .none ? nil : d.fusedNeuronDescriptor.slope
    let state = t as? MPSCNNConvolutionGradientState, wantData = gradientOption.contains(.gradientWithData), wantWeights = gradientOption.contains(.gradientWithWeightsAndBias) && state != nil, shift = state?.shift ?? (kernelOffsetX, kernelOffsetY)
    nonisolated(unsafe) let toWeights = state.map { floats($0.gradientForWeights) }, toBiases = state.map { floats($0.gradientForBiases) }
    let before = f == nil ? nil : MPSCNNConvolutionTranspose(device: device, weights: dataSource); before?.weights = box; before?.kernelOffsetX = shift.0; before?.kernelOffsetY = shift.1; let again = before?.convolve(neuron: false)
    let x0 = shift.0 + (d.kernelWidth - 1) * d.dilationRateX / 2, y0 = shift.1 + (d.kernelHeight - 1) * d.dilationRateY / 2
    return { g, s, q in
      let w = box.now, n = q.windowX * q.windowY * each; var g = g; if let f, let again { g = zipped(g, again(s, q)) { $0 * f($1, $2) } }
      let g1 = g, parts = min(8, max(1, g.height)), sizes = [s.data.count, wantWeights ? out * n : 0, wantWeights ? out : 0]
      let sums = g1.data.withUnsafeBufferPointer { g0 in s.data.withUnsafeBufferPointer { from in w.kernel.withUnsafeBufferPointer { kernel in
        nonisolated(unsafe) let g0 = g0, from = from, kernel = kernel
        return Tensor.sum(parts, sizes, cost: g1.data.count / parts * n) { part, to in
          for y in part * g1.height / parts..<(part + 1) * g1.height / parts { for x in 0..<g1.width {
            let row = g0.baseAddress! + (y * g1.width + x) * out; if wantWeights { for o in 0..<out { to[2][o] += row[o] } }
            for j in 0..<q.windowY {
              let v = y + q.y * q.stepY + y0 - j * q.spreadY; guard v >= 0, v % q.stepY == 0, v / q.stepY < s.height else { continue }
              for i in 0..<q.windowX {
                let u = x + q.x * q.stepX + x0 - i * q.spreadX; guard u >= 0, u % q.stepX == 0, u / q.stepX < s.width else { continue }
                let p = (v / q.stepY * s.width + u / q.stepX) * s.channels
                for o in 0..<out where row[o] != 0 { let a = p + o / made * each, k = (o + 1) * n - (j * q.windowX + i + 1) * each, m = row[o]
                  if wantData { for c in 0..<each { to[0][a + c] += m * kernel[k + c] } }
                  if wantWeights { for c in 0..<each { to[1][k + c] += m * from[a + c] } }
                }
              }
            }
          } }
        }
      } } }
      if wantWeights, let toWeights, let toBiases { for i in sums[1].indices { toWeights[i] += sums[1][i] }; for i in sums[2].indices { toBiases[i] += sums[2][i] } }
      return Tensor(s.width, s.height, s.channels, data: sums[0])
    }
  }
}

// MARK: Pooling

open class MPSCNNPoolingGradient: MPSCNNGradientKernel {
  /// The size of the source, for calls that don't have a state
  open var sourceSize = MTLSize(width: 0, height: 0, depth: 0)
  public init(device: any MTLDevice, kernelWidth: Int, kernelHeight: Int, strideInPixelsX: Int, strideInPixelsY: Int) { super.init(device: device); (shape.windowX, shape.windowY, shape.stepX, shape.stepY) = (kernelWidth, kernelHeight, strideInPixelsX, strideInPixelsY); secondaryEdgeMode = .clamp }
  public convenience init(device: any MTLDevice, kernelWidth: Int, kernelHeight: Int) { self.init(device: device, kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInPixelsX: 1, strideInPixelsY: 1) }
  /// Hands over the part of a window that lies in the picture, one channel at a time.
  func spread(_ give: @escaping @Sendable (_ gradient: Float, _ window: UnsafeBufferPointer<Float>, _ all: Int, _ to: UnsafeMutablePointer<Float>, _ edge: MPSImageEdgeMode) -> Void) -> Back {
    { g, s, f in
      let n = s.channels, size = f.windowX * f.windowY
      // Each channel by itself, so that cores don't meet
      let lines = Tensor(s.width * s.height, max(1, n), 1, cost: size) { c, to in
        guard c < n else { return }; var place = [Int](repeating: 0, count: size), value = [Float](repeating: 0, count: size), part = value
        for y in 0..<g.height { for x in 0..<g.width {
          let left = f.left(x), top = f.top(y), m = g[x, y, c]; var k = 0
          for j in 0..<f.windowY { let v = top + j * f.spreadY; if v < 0 || v >= s.height { continue }; for i in 0..<f.windowX { let u = left + i * f.spreadX; if u < 0 || u >= s.width { continue }; place[k] = v * s.width + u; value[k] = s[u, v, c]; part[k] = 0; k += 1 } }
          guard k > 0, m != 0 else { continue }
          value.withUnsafeBufferPointer { v in part.withUnsafeMutableBufferPointer { give(m, UnsafeBufferPointer(rebasing: v[0..<k]), size, $0.baseAddress!, f.edge) } }; for i in 0..<k { to[place[i]] += part[i] }
        } }
      }
      return Tensor(s.width, s.height, n) { y, to in for x in 0..<s.width { for c in 0..<n { to[x * n + c] = lines.data[c * s.width * s.height + y * s.width + x] } } }
    }
  }
}
open class MPSCNNPoolingMaxGradient: MPSCNNPoolingGradient {
  /// The first of the largest numbers gets it all.
  override func back(_ t: MPSState) -> Back { spread { g, v, all, to, edge in var k = 0; for i in 1..<max(1, v.count) where v[i] > v[k] { k = i }; if edge == .zero, v.count < all, v[k] < 0 { return }; to[k] = g } }
}
public final class MPSCNNDilatedPoolingMaxGradient: MPSCNNPoolingMaxGradient {
  public init(device: any MTLDevice, kernelWidth: Int, kernelHeight: Int, dilationRateX: Int, dilationRateY: Int, strideInPixelsX: Int, strideInPixelsY: Int) { super.init(device: device, kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInPixelsX: strideInPixelsX, strideInPixelsY: strideInPixelsY); shape.spreadX = dilationRateX; shape.spreadY = dilationRateY }
}
public final class MPSCNNPoolingAverageGradient: MPSCNNPoolingGradient {
  public var zeroPadSizeX = 0, zeroPadSizeY = 0
  override func back(_ t: MPSState) -> Back { spread { g, v, all, to, edge in let m = g / Float(edge == .clamp ? v.count : all); for i in v.indices { to[i] = m } } }
}
public final class MPSCNNPoolingL2NormGradient: MPSCNNPoolingGradient {
  override func back(_ t: MPSState) -> Back { spread { g, v, _, to, _ in var sum: Float = 0; for x in v { sum += x * x }; guard sum > 0 else { return }; let m = g / sum.squareRoot(); for i in v.indices { to[i] = m * v[i] } } }
}

// MARK: Soft maximum and normalization

/// The source image has to be the layer's result, as with Apple. A network passes the layer's source and says so.
public final class MPSCNNSoftMaxGradient: MPSCNNGradientKernel {
  var fromSource = false
  override func back(_ t: MPSState) -> Back {
    let given = !fromSource; return { g, s, f in let y = given ? moved(s, f) : soft(moved(s, f), log: false), n = s.channels
      return unmoved(Tensor(g.width, g.height, n) { r, to in for x in 0..<g.width { var sum: Float = 0; for c in 0..<n { sum += g[x, r, c] * y[x, r, c] }; for c in 0..<n { to[x * n + c] = y[x, r, c] * (g[x, r, c] - sum) } } }, s, f)
    }
  }
}
public final class MPSCNNLogSoftMaxGradient: MPSCNNGradientKernel {
  var fromSource = false
  override func back(_ t: MPSState) -> Back {
    let given = !fromSource; return { g, s, f in let y = given ? moved(s, f).map { v, _ in exp(v) } : soft(moved(s, f), log: false), n = s.channels
      return unmoved(Tensor(g.width, g.height, n) { r, to in for x in 0..<g.width { var sum: Float = 0; for c in 0..<n { sum += g[x, r, c] }; for c in 0..<n { to[x * n + c] = g[x, r, c] - y[x, r, c] * sum } } }, s, f)
    }
  }
}
open class MPSCNNCrossChannelNormalizationGradient: MPSCNNGradientKernel {
  open var alpha: Float = 1, beta: Float = 5, delta: Float = 1
  public let kernelSize: Int
  public init(device: any MTLDevice, kernelSize: Int) { self.kernelSize = kernelSize; super.init(device: device) }
  override func back(_ t: MPSState) -> Back {
    let a = alpha, b = beta, d = delta, k = kernelSize
    return { g, s, f in let here = moved(s, f), n = s.channels
      return unmoved(Tensor(g.width, g.height, n, cost: k) { y, to in for x in 0..<g.width {
        for c in 0..<n {
          let window = max(0, c - (k - 1) / 2)...min(n - 1, c + k / 2); var sum: Float = 0; for i in window { let v = here[x, y, i]; sum += v * v }
          let base = d + a / Float(k) * sum, m = g[x, y, c]; to[x * n + c] += m * pow(base, -b)
          let less = m * here[x, y, c] * b * pow(base, -b - 1) * 2 * a / Float(k); for i in window { to[x * n + i] -= less * here[x, y, i] }
        }
      } }, s, f)
    }
  }
}
/// The way back of `windows`: `parts` says how a result changes with its own number, with the mean and with the mean of the squares.
private func unwindow(_ g: Tensor, _ s: Tensor, _ f: Frame, _ parts: @Sendable (Float, Float, Float) -> (Float, Float, Float)) -> Tensor {
  let n = s.channels, size = Float(f.windowX * f.windowY), here = moved(s, f)
  let lines = Tensor(s.width * s.height, n, 2, cost: f.windowX * f.windowY) { c, to in
    for y in 0..<g.height { for x in 0..<g.width {
      let rows = max(0, f.top(y))..<max(0, f.top(y), min(s.height, f.top(y) + f.windowY)), columns = max(0, f.left(x))..<max(0, f.left(x), min(s.width, f.left(x) + f.windowX))
      var sum: Float = 0, squares: Float = 0; for v in rows { for u in columns { let k = s[u, v, c]; sum += k; squares += k * k } }
      let p = parts(here[x, y, c], sum / size, squares / size), m = g[x, y, c]
      let u = f.x + x * f.stepX, v = f.y + y * f.stepY; if u >= 0, v >= 0, u < s.width, v < s.height { to[(v * s.width + u) * 2] += m * p.0 }
      let flat = m * p.1 / size, steep = m * p.2 * 2 / size; for v in rows { for u in columns { to[(v * s.width + u) * 2 + 1] += flat + steep * s[u, v, c] } }
    } }
  }
  return Tensor(s.width, s.height, n) { y, to in for x in 0..<s.width { for c in 0..<n { let i = (c * s.width * s.height + y * s.width + x) * 2; to[x * n + c] = lines.data[i] + lines.data[i + 1] } } }
}
open class MPSCNNSpatialNormalizationGradient: MPSCNNGradientKernel {
  open var alpha: Float = 1, beta: Float = 5, delta: Float = 1
  public init(device: any MTLDevice, kernelWidth: Int, kernelHeight: Int) { super.init(device: device); shape.windowX = kernelWidth; shape.windowY = kernelHeight }
  override func back(_ t: MPSState) -> Back { let a = alpha, b = beta, d = delta; return { g, s, f in unwindow(g, s, f) { v, _, squares in let base = d + a * squares; return (pow(base, -b), 0, -v * b * a * pow(base, -b - 1)) } } }
}
open class MPSCNNLocalContrastNormalizationGradient: MPSCNNGradientKernel {
  open var alpha: Float = 0, beta: Float = 0.5, delta: Float = 1 / 1024, p0: Float = 1, pm: Float = 0, ps: Float = 1
  public init(device: any MTLDevice, kernelWidth: Int, kernelHeight: Int) { super.init(device: device); shape.windowX = kernelWidth; shape.windowY = kernelHeight }
  override func back(_ t: MPSState) -> Back {
    let a = alpha, b = beta, d = delta, p0 = p0, pm = pm, ps = ps
    return { g, s, f in unwindow(g, s, f) { v, mean, squares in
      let wide = squares - mean * mean, base = d + a * max(0, wide), scale = pow(base, -b), turn = wide > 0 ? -ps * (v - p0 * mean) * b * a * pow(base, -b - 1) : 0
      return (ps * scale, pm - ps * p0 * scale - 2 * mean * turn, turn)
    } }
  }
}
/// Mean, variance, and the gradients of gamma and beta, for a batch
open class MPSCNNBatchNormalizationState: MPSNNGradientState {
  public private(set) var batchNormalization: MPSCNNBatchNormalization!
  /// Sums over the batch so far, and how many pixels they come from. Without any, the layer's own mean and variance count.
  var sums: (one: [Double], square: [Double]) = ([], []), count = 0
  init(_ b: MPSCNNBatchNormalization) { batchNormalization = b; super.init(resources: (0..<6).map { _ in fresh(b.device, b.numberOfFeatureChannels) }); note() }
  private func table(_ i: Int) -> UnsafeMutableBufferPointer<Float> { floats(all[i] as! any MTLBuffer) }
  func note() { let b = batchNormalization.box; for (i, v) in [b.gamma, b.beta, b.mean, b.variance].enumerated() { let t = table(i); for k in v.indices { t[k] = v[k] } } }
  open func gamma() -> (any MTLBuffer)? { all[0] as? any MTLBuffer }
  open func beta() -> (any MTLBuffer)? { all[1] as? any MTLBuffer }
  open func mean() -> (any MTLBuffer)? { all[2] as? any MTLBuffer }
  open func variance() -> (any MTLBuffer)? { all[3] as? any MTLBuffer }
  open func gradientForGamma() -> (any MTLBuffer)? { all[4] as? any MTLBuffer }
  open func gradientForBeta() -> (any MTLBuffer)? { all[5] as? any MTLBuffer }
  open func reset() { count = 0; sums = ([], []); table(4).update(repeating: 0); table(5).update(repeating: 0) }
  var spread: ([Float], [Float])? { count == 0 ? nil : (Array(table(2)), Array(table(3))) }
  func add(_ t: Tensor) {
    let n = t.channels; if count == 0 { note(); sums = (.init(repeating: 0, count: n), .init(repeating: 0, count: n)) }
    for i in 0..<t.data.count { let v = Double(t.data[i]); sums.one[i % n] += v; sums.square[i % n] += v * v }
    count += t.width * t.height; let m = table(2), v = table(3), k = Double(max(1, count)); for c in 0..<n { let mean = sums.one[c] / k; m[c] = Float(mean); v[c] = Float(max(0, sums.square[c] / k - mean * mean)) }
  }
}
/// Works out mean and variance of a batch, before the layer runs. Several calls with one state add up.
public final class MPSCNNBatchNormalizationStatistics: MPSCNNKernel {
  override public init(device: any MTLDevice) { super.init(device: device) }
  public func encodeBatch(to b: any MTLCommandBuffer, sourceImages: [MPSImage], batchNormalizationState t: MPSCNNBatchNormalizationState) { nonisolated(unsafe) let all = sourceImages, t = t; _simRun(b) { for s in all { for i in 0..<s.numberOfImages { t.add(Tensor(s, i)) } } } }
}
private func normal(_ t: MPSCNNBatchNormalizationState) -> (mean: [Float], scale: [Float]) { let b = t.batchNormalization!, (m, v) = t.spread ?? (b.box.mean, b.box.variance), e = b.epsilon; return (m, v.map { 1 / ($0 + e).squareRoot() }) }
/// The gradients of gamma and beta. They go into the state, and MPSCNNBatchNormalizationGradient needs them.
public final class MPSCNNBatchNormalizationStatisticsGradient: MPSCNNGradientKernel {
  let neuron: MPSNNNeuronDescriptor?
  public init(device: any MTLDevice, fusedNeuronDescriptor: MPSNNNeuronDescriptor?) { neuron = fusedNeuronDescriptor; super.init(device: device) }
  public func encodeBatch(to b: any MTLCommandBuffer, sourceGradients: [MPSImage], sourceImages: [MPSImage], batchNormalizationState t: MPSCNNBatchNormalizationState) {
    nonisolated(unsafe) let g = sourceGradients, s = sourceImages, t = t; let f = (neuron ?? t.batchNormalization.neuron)?.slope
    _simRun(b) {
      let (m, k) = normal(t), gamma = t.batchNormalization.box.gamma, beta = t.batchNormalization.box.beta, toGamma = floats(t.gradientForGamma()!), toBeta = floats(t.gradientForBeta()!)
      for i in g.indices { for j in 0..<g[i].numberOfImages {
        let a = Tensor(g[i], j), x = Tensor(s[i], j), n = a.channels; for p in 0..<min(a.data.count, x.data.count) { let c = p % n, v = (x.data[p] - m[c]) * k[c]; let d = f.map { a.data[p] * $0(v * gamma[c] + beta[c], c) } ?? a.data[p]; toBeta[c] += d; toGamma[c] += d * v }
      } }
    }
  }
}
public final class MPSCNNBatchNormalizationGradient: MPSCNNGradientKernel {
  let neuron: MPSNNNeuronDescriptor?
  public init(device: any MTLDevice, fusedNeuronDescriptor: MPSNNNeuronDescriptor?) { neuron = fusedNeuronDescriptor; super.init(device: device) }
  public func encode(to b: any MTLCommandBuffer, sourceGradient: MPSImage, sourceImage: MPSImage, batchNormalizationState: MPSCNNBatchNormalizationState) -> MPSImage { encode(commandBuffer: b, sourceGradient: sourceGradient, sourceImage: sourceImage, gradientState: batchNormalizationState) }
  public func encode(to b: any MTLCommandBuffer, sourceGradient: MPSImage, sourceImage: MPSImage, batchNormalizationState: MPSCNNBatchNormalizationState, destinationGradient: MPSImage) { encode(commandBuffer: b, sourceGradient: sourceGradient, sourceImage: sourceImage, gradientState: batchNormalizationState, destinationGradient: destinationGradient) }
  public func encodeBatch(to b: any MTLCommandBuffer, sourceGradients: [MPSImage], sourceImages: [MPSImage], batchNormalizationState t: MPSCNNBatchNormalizationState) -> [MPSImage] { encodeBatch(commandBuffer: b, sourceGradients: sourceGradients, sourceImages: sourceImages, gradientStates: sourceImages.map { _ in t }) }
  public func encodeBatch(to b: any MTLCommandBuffer, sourceGradients: [MPSImage], sourceImages: [MPSImage], batchNormalizationState t: MPSCNNBatchNormalizationState, destinationGradients: [MPSImage]) { encodeBatch(commandBuffer: b, sourceGradients: sourceGradients, sourceImages: sourceImages, gradientStates: sourceImages.map { _ in t }, destinationGradients: destinationGradients) }
  override func back(_ t: MPSState) -> Back {
    guard let t = t as? MPSCNNBatchNormalizationState else { return { g, _, _ in g } }
    nonisolated(unsafe) let state = t; let f = (neuron ?? t.batchNormalization.neuron)?.slope
    return { g, s, frame in
      let (m, k) = normal(state), box = state.batchNormalization.box, gamma = box.gamma, beta = box.beta, count = Float(state.count), toGamma = Array(floats(state.gradientForGamma()!)), toBeta = Array(floats(state.gradientForBeta()!)), e = state.batchNormalization.epsilon, wide = state.spread?.1 ?? []
      return unmoved(zipped(g, moved(s, frame)) { d, x, c in
        let v = (x - m[c]) * k[c]; var d = d; if let f { d *= f(v * gamma[c] + beta[c], c) }
        // Mean and variance move with every number of the batch.
        if count > 0 { d -= toBeta[c] / count + v * toGamma[c] / count * (wide[c] + e > 0 ? 1 : 0) }
        return d * gamma[c] * k[c]
      }, s, frame)
    }
  }
}
/// One mean and variance for each group of channels of each picture. Also adds the gradients of gamma and beta up.
private func ungroup(_ groups: Int?, _ box: NormalBox, _ e: Float, _ gamma: (any MTLBuffer)?, _ beta: (any MTLBuffer)?) -> Back {
  nonisolated(unsafe) let toGamma = gamma.map(floats), toBeta = beta.map(floats)
  return { g, s, f in
    let n = s.channels, size = groups.map { max(1, n / max(1, $0)) } ?? 1, all = (n + size - 1) / size, gammas = box.gamma, here = moved(s, f)
    var count = [Float](repeating: 0, count: all), mean = count, wide = count, one = count, turn = count
    for i in s.data.indices { let k = i % n / size; count[k] += 1; mean[k] += s.data[i] }; for k in 0..<all { mean[k] /= max(1, count[k]) }
    for i in s.data.indices { let k = i % n / size, d = s.data[i] - mean[k]; wide[k] += d * d }
    let m = mean, scale = zip(wide, count).map { 1 / ($0 / max(1, $1) + e).squareRoot() }
    for i in g.data.indices { let c = i % n, k = c / size, v = (here.data[i] - m[k]) * scale[k], d = g.data[i]; toBeta?[c] += d; toGamma?[c] += d * v; one[k] += d * gammas[c]; turn[k] += d * gammas[c] * v }
    var o = unmoved(Tensor(g.width, g.height, n) { y, to in for x in 0..<g.width { for c in 0..<n { to[x * n + c] = g[x, y, c] * gammas[c] * scale[c / size] } } }, s, f)
    for i in s.data.indices { let k = i % n / size, v = (s.data[i] - m[k]) * scale[k]; o.data[i] -= (one[k] + v * turn[k]) / count[k] * scale[k] }
    return o
  }
}
private func wipe(_ a: (any MTLBuffer)?, _ b: (any MTLBuffer)?) -> @Sendable () -> Void { nonisolated(unsafe) let all = [a, b].compactMap { $0.map(floats) }; return { for t in all { t.update(repeating: 0) } } }
open class MPSCNNInstanceNormalizationGradientState: MPSNNGradientState {
  public private(set) var instanceNormalization: MPSCNNInstanceNormalization!
  init(_ k: MPSCNNInstanceNormalization) { instanceNormalization = k; super.init(resources: buffers(k.device, k.box)) }
  open var gamma: (any MTLBuffer)? { all[0] as? any MTLBuffer }
  open var beta: (any MTLBuffer)? { all[1] as? any MTLBuffer }
  open var gradientForGamma: any MTLBuffer { all[2] as! any MTLBuffer }
  open var gradientForBeta: any MTLBuffer { all[3] as! any MTLBuffer }
}
public final class MPSCNNGroupNormalizationGradientState: MPSNNGradientState {
  public private(set) var groupNormalization: MPSCNNGroupNormalization!
  init(_ k: MPSCNNGroupNormalization) { groupNormalization = k; super.init(resources: buffers(k.device, k.box)) }
  public var gamma: (any MTLBuffer)? { all[0] as? any MTLBuffer }
  public var beta: (any MTLBuffer)? { all[1] as? any MTLBuffer }
  public var gradientForGamma: any MTLBuffer { all[2] as! any MTLBuffer }
  public var gradientForBeta: any MTLBuffer { all[3] as! any MTLBuffer }
}
private func buffers(_ d: any MTLDevice, _ box: NormalBox) -> [any MTLResource] { [box.gamma, box.beta, [Float](repeating: 0, count: box.gamma.count), [Float](repeating: 0, count: box.beta.count)].map { v in let b = fresh(d, v.count), t = floats(b); for i in v.indices { t[i] = v[i] }; return b } }
open class MPSCNNInstanceNormalizationGradient: MPSCNNGradientKernel {
  override func begin(_ t: MPSState) -> (@Sendable () -> Void)? { (t as? MPSCNNInstanceNormalizationGradientState).map { wipe($0.gradientForGamma, $0.gradientForBeta) } }
  override func back(_ t: MPSState) -> Back { guard let t = t as? MPSCNNInstanceNormalizationGradientState else { return { g, _, _ in g } }; let k = t.instanceNormalization!; return ungroup(nil, k.box, k.epsilon, t.gradientForGamma, t.gradientForBeta) }
}
public final class MPSCNNGroupNormalizationGradient: MPSCNNGradientKernel {
  override func begin(_ t: MPSState) -> (@Sendable () -> Void)? { (t as? MPSCNNGroupNormalizationGradientState).map { wipe($0.gradientForGamma, $0.gradientForBeta) } }
  override func back(_ t: MPSState) -> Back { guard let t = t as? MPSCNNGroupNormalizationGradientState else { return { g, _, _ in g } }; let k = t.groupNormalization!; return ungroup(k.dataSource.numberOfGroups, k.box, k.epsilon, t.gradientForGamma, t.gradientForBeta) }
}

// MARK: Other layers

public final class MPSCNNDropoutGradientState: MPSNNGradientState {
  var chance: @Sendable (Int, Int, Int) -> Bool = { _, _, _ in true }
  /// One Float for each number of the source: 1 where it stayed
  public func maskData() -> Data { let (w, h, n) = source; var d = Data(); for y in 0..<h { for x in 0..<w { for c in 0..<n { withUnsafeBytes(of: Float(chance(x, y, c) ? 1 : 0)) { d.append(contentsOf: $0) } } } }; return d }
}
public final class MPSCNNDropoutGradient: MPSCNNGradientKernel {
  public let keepProbability: Float, seed: Int, maskStrideInPixels: MTLSize
  public init(device: any MTLDevice, keepProbability: Float, seed: Int, maskStrideInPixels: MTLSize) { self.keepProbability = keepProbability; self.seed = seed; self.maskStrideInPixels = maskStrideInPixels; super.init(device: device) }
  override func back(_ t: MPSState) -> Back {
    let stays = (t as? MPSCNNDropoutGradientState)?.chance ?? { _, _, _ in true }, keep = keepProbability
    return { g, s, f in unmoved(Tensor(g.width, g.height, g.channels) { y, to in for x in 0..<g.width { for c in 0..<g.channels where stays(x, y, c) { to[x * g.channels + c] = g[x, y, c] / keep } } }, s, f) }
  }
}
open class MPSCNNUpsamplingGradient: MPSCNNGradientKernel {
  public let scaleFactorX: Double, scaleFactorY: Double
  let smooth: Bool
  init(_ d: any MTLDevice, _ x: Int, _ y: Int, _ smooth: Bool) { scaleFactorX = Double(x); scaleFactorY = Double(y); self.smooth = smooth; super.init(device: d) }
  override func back(_ t: MPSState) -> Back {
    let sx = Float(scaleFactorX), sy = Float(scaleFactorY), smooth = smooth, align = (t as? MPSNNGradientState)?.aligned ?? false
    return { g, s, f in
      var o = Tensor.like(s)
      func from(_ i: Int, _ scale: Float, _ size: Int, _ whole: Int) -> Float { align && scale != 2 && whole > 1 ? Float(i) * Float(size - 1) / Float(whole - 1) : Float(i) / scale }
      for y in 0..<g.height { for x in 0..<g.width {
        if !smooth { let u = min(max(0, (x + f.x) / Int(sx)), s.width - 1), v = min(max(0, (y + f.y) / Int(sy)), s.height - 1); for c in 0..<s.channels { o[u, v, c] += g[x, y, c] }; continue }
        let u = max(0, from(x + f.x, sx, s.width, f.wholeWidth)), v = max(0, from(y + f.y, sy, s.height, f.wholeHeight)), i = Int(u), j = Int(v), p = u - Float(i), q = v - Float(j)
        for (a, b, k) in [(i, j, (1 - p) * (1 - q)), (i + 1, j, p * (1 - q)), (i, j + 1, (1 - p) * q), (i + 1, j + 1, p * q)] where k > 0 {
          var a = a, b = b; if a >= s.width || b >= s.height { if f.edge == .zero || f.edge == .constant { continue }; a = place(a, s.width, f.edge); b = place(b, s.height, f.edge) }
          for c in 0..<s.channels { o[a, b, c] += k * g[x, y, c] }
        }
      } }
      return o
    }
  }
}
public final class MPSCNNUpsamplingNearestGradient: MPSCNNUpsamplingGradient { public init(device: any MTLDevice, integerScaleFactorX x: Int, integerScaleFactorY y: Int) { super.init(device, x, y, false) } }
public final class MPSCNNUpsamplingBilinearGradient: MPSCNNUpsamplingGradient { public init(device: any MTLDevice, integerScaleFactorX x: Int, integerScaleFactorY y: Int) { super.init(device, x, y, true) } }
public final class MPSNNReshapeGradient: MPSCNNGradientKernel { override func back(_ t: MPSState) -> Back { { g, s, _ in var o = Tensor.like(s); for i in 0..<min(g.data.count, o.data.count) { o.data[i] = g.data[i] }; return o } } }
public final class MPSNNPadGradient: MPSCNNGradientKernel {
  override func back(_ t: MPSState) -> Back {
    let a = (t as? MPSNNGradientState)?.offsets.first ?? MPSOffset()
    return { g, s, f in var o = Tensor.like(s)
      for y in 0..<g.height { for x in 0..<g.width { for c in 0..<g.channels {
        var u = x - a.x + f.x, v = y - a.y + f.y, k = c - a.z
        if !s.inside(u, v) || k < 0 || k >= s.channels { if f.edge == .zero || f.edge == .constant { continue }; u = place(u, s.width, f.edge); v = place(v, s.height, f.edge); k = place(k, s.channels, f.edge) }
        o[u, v, k] += g[x, y, c]
      } } }
      return o
    }
  }
}
public final class MPSNNGramMatrixCalculationGradient: MPSCNNGradientKernel {
  public var alpha: Float
  public init(device: any MTLDevice, alpha: Float) { self.alpha = alpha; super.init(device: device) }
  override public convenience init(device: any MTLDevice) { self.init(device: device, alpha: 1) }
  override func back(_ t: MPSState) -> Back {
    let alpha = alpha
    return { g, s, _ in let n = s.channels; return Tensor(s.width, s.height, n, cost: n) { y, to in for x in 0..<s.width { for a in 0..<n { var sum: Float = 0; for b in 0..<n { sum += (g.data[a * n + b] + g.data[b * n + a]) * s[x, y, b] }; to[x * n + a] = alpha * sum } } } }
  }
}
/// Ones, where training starts
public final class MPSNNInitialGradient: MPSCNNKernel {
  override public init(device: any MTLDevice) { super.init(device: device) }
  override var layer: Layer { { s, f in Tensor(f.width, f.height, s.channels) { _, to in for i in 0..<f.width * s.channels { to[i] = 1 } } } }
}

// MARK: Arithmetic

/// The gradient of one side of a sum, difference or product. `sourceImage` is the other side, unless the state knows both.
open class MPSCNNArithmeticGradient: MPSCNNGradientKernel {
  open var primaryScale: Float = 1, secondaryScale: Float = 1, bias: Float = 0, minimumValue = -Float.greatestFiniteMagnitude, maximumValue = Float.greatestFiniteMagnitude, secondaryStrideInFeatureChannels = 1
  public let isSecondarySourceFilter: Bool
  init(_ d: any MTLDevice, _ second: Bool) { isSecondarySourceFilter = second; super.init(device: d) }
  /// The result, and how it changes with this side
  func slope(_ p: Float, _ s: Float) -> @Sendable (Float, Float) -> (Float, Float) { { a, b in (a * p + b * s, 1) } }
  override func sourceSize(_ s: MPSImage, _ t: MPSState) -> (Int, Int, Int) { let i = (t as? MPSNNGradientState)?.images ?? []; let side = i.count > 1 ? i[isSecondarySourceFilter ? 1 : 0] : s; return (side.width, side.height, side.featureChannels) }
  override func back(_ t: MPSState) -> Back {
    let i = (t as? MPSNNGradientState)?.images ?? [], second = isSecondarySourceFilter, f = slope(primaryScale, secondaryScale), low = minimumValue - bias, high = maximumValue - bias, at = (t as? MPSNNGradientState)?.offsets ?? [], steps = (secondaryStrideInPixelsX, secondaryStrideInPixelsY, secondaryStrideInFeatureChannels)
    nonisolated(unsafe) let first = i.count > 1 ? i[0] : nil, other = i.count > 1 ? i[1] : nil; let offsets = at.count > 1 ? (at[0], at[1]) : (MPSOffset(), MPSOffset())
    return { g, s, _ in
      let a = first.map { Tensor($0, 0) } ?? s, b = other.map { Tensor($0, 0) } ?? s
      func spot(_ t: Tensor, _ o: MPSOffset, _ step: (Int, Int, Int), _ x: Int, _ y: Int, _ c: Int) -> Int? {
        let u = t.width == 1 ? 0 : o.x + x * step.0, v = t.height == 1 ? 0 : o.y + y * step.1, k = t.channels == 1 ? 0 : c * step.2; return t.inside(u, v) && k < t.channels ? (v * t.width + u) * t.channels + k : nil
      }
      var o = Tensor.like(second ? b : a)
      for y in 0..<g.height { for x in 0..<g.width { for c in 0..<g.channels {
        let i = spot(a, offsets.0, (1, 1, 1), x, y, c), j = spot(b, offsets.1, steps, x, y, c); guard let to = second ? j : i else { continue }
        let (v, k) = f(i.map { a.data[$0] } ?? 0, j.map { b.data[$0] } ?? 0); if v < low || v > high { continue }; o.data[to] += k * g[x, y, c]
      } } }
      return o
    }
  }
}
public final class MPSCNNAddGradient: MPSCNNArithmeticGradient {
  public init(device: any MTLDevice, isSecondarySourceFilter: Bool) { super.init(device, isSecondarySourceFilter) }
  override func slope(_ p: Float, _ s: Float) -> @Sendable (Float, Float) -> (Float, Float) { let k = isSecondarySourceFilter ? s : p; return { a, b in (a * p + b * s, k) } }
}
public final class MPSCNNSubtractGradient: MPSCNNArithmeticGradient {
  public init(device: any MTLDevice, isSecondarySourceFilter: Bool) { super.init(device, isSecondarySourceFilter) }
  override func slope(_ p: Float, _ s: Float) -> @Sendable (Float, Float) -> (Float, Float) { let k = isSecondarySourceFilter ? -s : p; return { a, b in (a * p - b * s, k) } }
}
public final class MPSCNNMultiplyGradient: MPSCNNArithmeticGradient {
  public init(device: any MTLDevice, isSecondarySourceFilter: Bool) { super.init(device, isSecondarySourceFilter) }
  override func slope(_ p: Float, _ s: Float) -> @Sendable (Float, Float) -> (Float, Float) { let second = isSecondarySourceFilter; return { a, b in (a * p * b * s, (second ? a : b) * p * s) } }
}
