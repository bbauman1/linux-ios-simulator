import Foundation
import Metal

// The way back through a network of nodes, and the nodes that say how wrong its results are

public struct MPSNNTrainingStyle: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let UpdateDeviceNone = Self([]), updateDeviceCPU = Self(rawValue: 1), updateDeviceGPU = Self(rawValue: 2)
}
public struct MPSCNNBatchNormalizationFlags: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let Default = Self([]), CalculateStatisticsAutomatic = Self([]), calculateStatisticsAlways = Self(rawValue: 1), calculateStatisticsNever = Self(rawValue: 2), calculateStatisticsMask = Self(rawValue: 3)
}

// MARK: States

open class MPSNNStateNode: NSObject {
  /// Like an image's settings, these belong to the filter.
  final class Mark { var handle: (any MPSHandle)?, export = false, synchronize = false }
  var mark = Mark()
  open var handle: (any MPSHandle)? { get { mark.handle } set { mark.handle = newValue } }
  open var exportFromGraph: Bool { get { mark.export } set { mark.export = newValue } }
  open var synchronizeResource: Bool { get { mark.synchronize } set { mark.synchronize = newValue } }
  /// The filter that leaves this state behind, or nil if the app hands it in
  var maker: MPSNNFilterNode?
  override init() {}
}
/// What the results should be. The app gives one `MPSCNNLossLabels` for each picture.
public final class MPSNNLabelsNode: MPSNNStateNode {}
open class MPSNNGradientStateNode: MPSNNStateNode {}
open class MPSNNBinaryGradientStateNode: MPSNNGradientStateNode {}
open class MPSNNMultiaryGradientStateNode: MPSNNGradientStateNode {}
public final class MPSNNArithmeticGradientStateNode: MPSNNBinaryGradientStateNode {}
open class MPSCNNConvolutionGradientStateNode: MPSNNGradientStateNode {}
public final class MPSCNNConvolutionTransposeGradientStateNode: MPSCNNConvolutionGradientStateNode {}
/// Filters that can train their weights
public protocol MPSNNTrainableNode: NSObjectProtocol { var trainingStyle: MPSNNTrainingStyle { get set } }
extension MPSCNNConvolutionNode: MPSNNTrainableNode {}
extension MPSCNNBatchNormalizationNode: MPSNNTrainableNode {}
extension MPSCNNInstanceNormalizationNode: MPSNNTrainableNode {}
extension MPSCNNGroupNormalizationNode: MPSNNTrainableNode {}

// MARK: The common part

/// Turns the gradient of a filter's result into that of its source. The first source is the gradient, the second the filter's source.
open class MPSNNGradientFilterNode: MPSNNFilterNode {
  let state: MPSNNStateNode?
  init(_ g: MPSNNImageNode, _ s: MPSNNImageNode, _ t: MPSNNStateNode?) { state = t; super.init(sources: [g, s]) }
  init(sources: [MPSNNImageNode], _ t: MPSNNStateNode?) { state = t; super.init(sources: sources) }
  override var needs: [MPSNNStateNode] { state.map { [$0] } ?? [] }
  override open var resultState: MPSNNStateNode? { nil }
  func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { fatalError() }
  func states(_ r: Run, _ n: Int) -> [MPSState] { state.flatMap { r.states[ObjectIdentifier($0)] } ?? (0..<n).map { _ in MPSNNGradientState(resources: nil) } }
  /// Runs after the gradients are known, to train weights.
  func learn(_ r: Run, _ t: [MPSState], _ k: MPSCNNGradientKernel) {}
  override func step(_ d: any MTLDevice) -> Step {
    let k = back(d); k.label = label
    return { [unowned self] r, s, a in k.destinationImageAllocator = a; let t = states(r, s[0].count), o = k.encodeBatch(commandBuffer: r.buffer, sourceGradients: s[0], sourceImages: s[1], gradientStates: t); learn(r, t, k); return o }
  }
  /// The filter whose way back this is, and its kernel in this run
  func forward<K: MPSKernel>(_ r: Run, _: K.Type) -> K? { state?.maker.flatMap { r.kit.kernels[ObjectIdentifier($0)] as? K } }
}
/// Trains with the command buffer or after it has run, as the app chose. If it didn't, whichever way the data source knows
private func train(_ r: Run, _ style: MPSNNTrainingStyle?, inside: () -> Bool, after: @escaping () -> Void) {
  if style.map({ $0.contains(.updateDeviceGPU) }) ?? true, inside() { return }
  if style.map({ $0.contains(.updateDeviceCPU) }) ?? true { nonisolated(unsafe) let after = after; r.buffer.addCompletedHandler { _ in after() } }
}

// MARK: Layers with weights

open class MPSCNNConvolutionGradientNode: MPSNNGradientFilterNode, MPSNNTrainableNode {
  let weights: any MPSCNNConvolutionDataSource
  private var chosen: MPSNNTrainingStyle?
  /// The style of the layer itself, unless it is set here
  open var trainingStyle: MPSNNTrainingStyle { get { chosen ?? (state?.maker as? MPSCNNConvolutionNode)?.trainingStyle ?? .updateDeviceGPU } set { chosen = newValue } }
  init(_ g: MPSNNImageNode, _ s: MPSNNImageNode, weights t: MPSNNStateNode, _ w: (any MPSCNNConvolutionDataSource)?) { weights = w ?? (t.maker as! MPSCNNConvolutionNode).weights; super.init(g, s, t) }
  public convenience init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, convolutionGradientState t: MPSCNNConvolutionGradientStateNode, weights: (any MPSCNNConvolutionDataSource)?) { self.init(g, s, weights: t, weights) }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { MPSCNNConvolutionGradient(device: d, weights: weights) }
  override func learn(_ r: Run, _ t: [MPSState], _ k: MPSCNNGradientKernel) {
    guard let state = t.first as? MPSCNNConvolutionGradientState else { return }
    let there = forward(r, MPSCNNConvolution.self), turned = forward(r, MPSCNNConvolutionTranspose.self); guard let old = there?.exportWeightsAndBiases(with: r.buffer, resultStateCanBeTemporary: true) ?? turned?.exportWeightsAndBiases(with: r.buffer, resultStateCanBeTemporary: true) else { return }
    let maker = state0?.styled == true || chosen != nil ? trainingStyle : nil, data = weights
    train(r, maker, inside: {
      guard let new = data.update(with: r.buffer, gradientState: state, sourceState: old) else { return false }
      there?.reloadWeightsAndBiases(with: r.buffer, state: new); turned?.reloadWeightsAndBiases(with: r.buffer, state: new); (k as? MPSCNNConvolutionGradient)?.reloadWeightsAndBiases(with: r.buffer, state: new); (k as? MPSCNNConvolutionTransposeGradient)?.reloadWeightsAndBiases(with: r.buffer, state: new); return true
    }, after: { _ = data.update(with: state, sourceState: old) })
  }
  private var state0: MPSCNNConvolutionNode? { state?.maker as? MPSCNNConvolutionNode }
}
public final class MPSCNNFullyConnectedGradientNode: MPSCNNConvolutionGradientNode {
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { MPSCNNFullyConnectedGradient(device: d, weights: weights) }
}
public final class MPSCNNConvolutionTransposeGradientNode: MPSCNNConvolutionGradientNode {
  public convenience init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, convolutionTransposeGradientState t: MPSCNNConvolutionTransposeGradientStateNode, weights: (any MPSCNNConvolutionDataSource)?) { self.init(g, s, weights: t, weights) }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { MPSCNNConvolutionTransposeGradient(device: d, weights: weights) }
}
open class MPSCNNBatchNormalizationGradientNode: MPSNNGradientFilterNode {
  public init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNGradientStateNode) { super.init(g, s, t) }
  override func step(_ d: any MTLDevice) -> Step {
    let sums = MPSCNNBatchNormalizationStatisticsGradient(device: d, fusedNeuronDescriptor: nil), k = MPSCNNBatchNormalizationGradient(device: d, fusedNeuronDescriptor: nil)
    return { [unowned self] r, s, a in
      k.destinationImageAllocator = a; guard let t = states(r, 0).first as? MPSCNNBatchNormalizationState else { fatalError("MPSCNNBatchNormalizationGradientNode: its state must come from a batch normalization") }
      sums.encodeBatch(to: r.buffer, sourceGradients: s[0], sourceImages: s[1], batchNormalizationState: t); let o = k.encodeBatch(to: r.buffer, sourceGradients: s[0], sourceImages: s[1], batchNormalizationState: t)
      let maker = state?.maker as? MPSCNNBatchNormalizationNode, there = forward(r, MPSCNNBatchNormalization.self); guard let data = maker?.data else { return o }
      train(r, maker?.styled == true ? maker?.trainingStyle : nil, inside: {
        let scale = data.updateGammaAndBeta(with: r.buffer, batchNormalizationState: t), spread = data.updateMeanAndVariance(with: r.buffer, batchNormalizationState: t)
        if let scale { there?.reloadGammaAndBeta(with: r.buffer, gammaAndBetaState: scale) }; if let spread { there?.reloadMeanAndVariance(with: r.buffer, meanAndVarianceState: spread) }; return scale != nil || spread != nil
      }, after: { _ = data.updateGammaAndBeta(with: t); _ = data.updateMeanAndVariance(with: t) }); return o
    }
  }
}
open class MPSCNNInstanceNormalizationGradientNode: MPSNNGradientFilterNode {
  public init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNGradientStateNode) { super.init(g, s, t) }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { MPSCNNInstanceNormalizationGradient(device: d) }
  override func learn(_ r: Run, _ t: [MPSState], _ k: MPSCNNGradientKernel) {
    guard let maker = state?.maker as? MPSCNNInstanceNormalizationNode, let t = t as? [MPSCNNInstanceNormalizationGradientState] else { return }; let data = maker.data, there = forward(r, MPSCNNInstanceNormalization.self)
    train(r, maker.styled ? maker.trainingStyle : nil, inside: { guard let new = data.updateGammaAndBeta(with: r.buffer, instanceNormalizationStateBatch: t) else { return false }; there?.reloadGammaAndBeta(with: r.buffer, gammaAndBetaState: new); return true }, after: { _ = data.updateGammaAndBeta(withInstanceNormalizationStateBatch: t) })
  }
}
public final class MPSCNNGroupNormalizationGradientNode: MPSNNGradientFilterNode {
  public init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNGradientStateNode) { super.init(g, s, t) }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { MPSCNNGroupNormalizationGradient(device: d) }
  override func learn(_ r: Run, _ t: [MPSState], _ k: MPSCNNGradientKernel) {
    guard let maker = state?.maker as? MPSCNNGroupNormalizationNode, let t = t as? [MPSCNNGroupNormalizationGradientState] else { return }; let data = maker.data, there = forward(r, MPSCNNGroupNormalization.self)
    train(r, maker.styled ? maker.trainingStyle : nil, inside: { guard let new = data.updateGammaAndBeta(with: r.buffer, groupNormalizationStateBatch: t) else { return false }; there?.reloadGammaAndBeta(with: r.buffer, gammaAndBetaState: new); return true }, after: { _ = data.updateGammaAndBeta(withGroupNormalizationStateBatch: t) })
  }
}

// MARK: Layers without weights

open class MPSCNNNeuronGradientNode: MPSNNGradientFilterNode {
  public let descriptor: MPSNNNeuronDescriptor
  public init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNGradientStateNode, descriptor: MPSNNNeuronDescriptor) { self.descriptor = descriptor; super.init(g, s, t) }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { MPSCNNNeuronGradient(device: d, neuronDescriptor: descriptor) }
}
open class MPSCNNPoolingGradientNode: MPSNNGradientFilterNode {
  public let kernelWidth: Int, kernelHeight: Int, strideInPixelsX: Int, strideInPixelsY: Int
  public init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNGradientStateNode, kernelWidth: Int, kernelHeight: Int, strideInPixelsX: Int, strideInPixelsY: Int, paddingPolicy: (any MPSNNPadding)?) {
    self.kernelWidth = kernelWidth; self.kernelHeight = kernelHeight; self.strideInPixelsX = strideInPixelsX; self.strideInPixelsY = strideInPixelsY; super.init(g, s, t); if let paddingPolicy { self.paddingPolicy = paddingPolicy }
  }
}
public final class MPSCNNPoolingMaxGradientNode: MPSCNNPoolingGradientNode { override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { MPSCNNPoolingMaxGradient(device: d, kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInPixelsX: strideInPixelsX, strideInPixelsY: strideInPixelsY) } }
public final class MPSCNNPoolingAverageGradientNode: MPSCNNPoolingGradientNode { override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { MPSCNNPoolingAverageGradient(device: d, kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInPixelsX: strideInPixelsX, strideInPixelsY: strideInPixelsY) } }
public final class MPSCNNPoolingL2NormGradientNode: MPSCNNPoolingGradientNode { override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { MPSCNNPoolingL2NormGradient(device: d, kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInPixelsX: strideInPixelsX, strideInPixelsY: strideInPixelsY) } }
public final class MPSCNNDilatedPoolingMaxGradientNode: MPSCNNPoolingGradientNode {
  public let dilationRateX: Int, dilationRateY: Int
  public init(sourceGradient: MPSNNImageNode, sourceImage: MPSNNImageNode, gradientState: MPSNNGradientStateNode, kernelWidth: Int, kernelHeight: Int, strideInPixelsX: Int, strideInPixelsY: Int, dilationRateX: Int, dilationRateY: Int) {
    self.dilationRateX = dilationRateX; self.dilationRateY = dilationRateY; super.init(sourceGradient: sourceGradient, sourceImage: sourceImage, gradientState: gradientState, kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInPixelsX: strideInPixelsX, strideInPixelsY: strideInPixelsY, paddingPolicy: nil)
  }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { MPSCNNDilatedPoolingMaxGradient(device: d, kernelWidth: kernelWidth, kernelHeight: kernelHeight, dilationRateX: dilationRateX, dilationRateY: dilationRateY, strideInPixelsX: strideInPixelsX, strideInPixelsY: strideInPixelsY) }
}
public final class MPSCNNSoftMaxGradientNode: MPSNNGradientFilterNode {
  public init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNGradientStateNode) { super.init(g, s, t) }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { let k = MPSCNNSoftMaxGradient(device: d); k.fromSource = true; return k }
}
public final class MPSCNNLogSoftMaxGradientNode: MPSNNGradientFilterNode {
  public init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNGradientStateNode) { super.init(g, s, t) }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { let k = MPSCNNLogSoftMaxGradient(device: d); k.fromSource = true; return k }
}
public final class MPSCNNCrossChannelNormalizationGradientNode: MPSNNGradientFilterNode {
  public let kernelSize: Int
  public var alpha: Float = 1, beta: Float = 5, delta: Float = 1
  public init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNGradientStateNode, kernelSize: Int) { self.kernelSize = kernelSize; super.init(g, s, t) }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { let k = MPSCNNCrossChannelNormalizationGradient(device: d, kernelSize: kernelSize); (k.alpha, k.beta, k.delta) = (alpha, beta, delta); return k }
}
public final class MPSCNNSpatialNormalizationGradientNode: MPSNNGradientFilterNode {
  public var kernelWidth: Int, kernelHeight: Int, alpha: Float = 1, beta: Float = 5, delta: Float = 1
  public init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNGradientStateNode, kernelSize: Int) { kernelWidth = kernelSize; kernelHeight = kernelSize; super.init(g, s, t) }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { let k = MPSCNNSpatialNormalizationGradient(device: d, kernelWidth: kernelWidth, kernelHeight: kernelHeight); (k.alpha, k.beta, k.delta) = (alpha, beta, delta); return k }
}
public final class MPSCNNLocalContrastNormalizationGradientNode: MPSNNGradientFilterNode {
  public let kernelWidth: Int, kernelHeight: Int
  public var alpha: Float = 1, beta: Float = 0.5, delta: Float = 1 / 1024, p0: Float = 1, pm: Float = 0, ps: Float = 1
  public init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNGradientStateNode, kernelWidth: Int, kernelHeight: Int) { self.kernelWidth = kernelWidth; self.kernelHeight = kernelHeight; super.init(g, s, t) }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { let k = MPSCNNLocalContrastNormalizationGradient(device: d, kernelWidth: kernelWidth, kernelHeight: kernelHeight); (k.alpha, k.beta, k.delta, k.p0, k.pm, k.ps) = (alpha, beta, delta, p0, pm, ps); return k }
}
public final class MPSCNNDropoutGradientNode: MPSNNGradientFilterNode {
  public let keepProbability: Float, seed: Int, maskStrideInPixels: MTLSize
  public init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNGradientStateNode, keepProbability: Float, seed: Int, maskStrideInPixels: MTLSize) { self.keepProbability = keepProbability; self.seed = seed; self.maskStrideInPixels = maskStrideInPixels; super.init(g, s, t) }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { MPSCNNDropoutGradient(device: d, keepProbability: keepProbability, seed: seed, maskStrideInPixels: maskStrideInPixels) }
}
public final class MPSCNNUpsamplingNearestGradientNode: MPSNNGradientFilterNode {
  public let scaleFactorX: Double, scaleFactorY: Double
  public init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNGradientStateNode, scaleFactorX: Double, scaleFactorY: Double) { self.scaleFactorX = scaleFactorX; self.scaleFactorY = scaleFactorY; super.init(g, s, t) }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { MPSCNNUpsamplingNearestGradient(device: d, integerScaleFactorX: Int(scaleFactorX), integerScaleFactorY: Int(scaleFactorY)) }
}
public final class MPSCNNUpsamplingBilinearGradientNode: MPSNNGradientFilterNode {
  public let scaleFactorX: Double, scaleFactorY: Double
  public init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNGradientStateNode, scaleFactorX: Double, scaleFactorY: Double) { self.scaleFactorX = scaleFactorX; self.scaleFactorY = scaleFactorY; super.init(g, s, t) }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { MPSCNNUpsamplingBilinearGradient(device: d, integerScaleFactorX: Int(scaleFactorX), integerScaleFactorY: Int(scaleFactorY)) }
}
public final class MPSNNReshapeGradientNode: MPSNNGradientFilterNode {
  public init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNGradientStateNode) { super.init(g, s, t) }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { MPSNNReshapeGradient(device: d) }
}
public final class MPSNNPadGradientNode: MPSNNGradientFilterNode {
  public init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNGradientStateNode) { super.init(g, s, t) }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { MPSNNPadGradient(device: d) }
}
public final class MPSNNGramMatrixCalculationGradientNode: MPSNNGradientFilterNode {
  public let alpha: Float
  public init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNGradientStateNode, alpha: Float) { self.alpha = alpha; super.init(g, s, t) }
  public convenience init(sourceGradient: MPSNNImageNode, sourceImage: MPSNNImageNode, gradientState: MPSNNGradientStateNode) { self.init(sourceGradient: sourceGradient, sourceImage: sourceImage, gradientState: gradientState, alpha: 1) }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { MPSNNGramMatrixCalculationGradient(device: d, alpha: alpha) }
}
private final class MeanGradient: MPSCNNGradientKernel { override func back(_ t: MPSState) -> Back { { g, s, _ in let k = 1 / Float(max(1, s.width * s.height)); return Tensor(s.width, s.height, s.channels) { _, to in for i in 0..<s.width * s.channels { to[i] = g.data[i % s.channels] * k } } } } }
public final class MPSNNReductionSpatialMeanGradientNode: MPSNNGradientFilterNode {
  public init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNGradientStateNode) { super.init(g, s, t) }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { MeanGradient(device: d) }
}
/// Cuts one source's channels out of the gradient.
private final class PartGradient: MPSCNNGradientKernel {
  override func back(_ t: MPSState) -> Back {
    let from = (t as? MPSNNGradientState)?.offsets.first?.z ?? 0
    return { g, s, _ in let dx = (g.width - s.width) / 2, dy = (g.height - s.height) / 2; return Tensor(s.width, s.height, s.channels) { y, to in for x in 0..<s.width { for c in 0..<s.channels { to[x * s.channels + c] = g[x + dx, y + dy, from + c] } } } }
  }
}
public final class MPSNNConcatenationGradientNode: MPSNNGradientFilterNode {
  var index: Int?
  public convenience init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNGradientStateNode) { self.init(g, s, t) }
  override func back(_ d: any MTLDevice) -> MPSCNNGradientKernel { PartGradient(device: d) }
  override func states(_ r: Run, _ n: Int) -> [MPSState] {
    // Which of the joined pictures this is about
    let at = index ?? state?.maker?.sources.firstIndex { $0 === sources[1] } ?? 0
    return super.states(r, n).map { let all = ($0 as? MPSNNGradientState)?.images ?? [], t = MPSNNGradientState(resources: nil); t.offsets = [MPSOffset(x: 0, y: 0, z: all.prefix(at).reduce(0) { $0 + $1.featureChannels })]; return t }
  }
}
open class MPSNNArithmeticGradientNode: MPSNNGradientFilterNode {
  open var primaryScale: Float = 1, secondaryScale: Float = 1, bias: Float = 0, minimumValue = -Float.greatestFiniteMagnitude, maximumValue = Float.greatestFiniteMagnitude, secondaryStrideInPixelsX = 1, secondaryStrideInPixelsY = 1, secondaryStrideInFeatureChannels = 1
  public let isSecondarySourceFilter: Bool
  var index: Int
  public init(sourceGradient g: MPSNNImageNode, sourceImage s: MPSNNImageNode, gradientState t: MPSNNBinaryGradientStateNode, isSecondarySourceFilter: Bool) { self.isSecondarySourceFilter = isSecondarySourceFilter; index = isSecondarySourceFilter ? 1 : 0; super.init(g, s, t) }
  public required init(gradientImages g: [MPSNNImageNode], forwardFilter f: MPSNNFilterNode, isSecondarySourceFilter second: Bool) {
    isSecondarySourceFilter = second; index = second ? 1 : 0; super.init(g[0], f.sources[second ? 1 : 0], f.resultState)
    if let f = f as? MPSNNBinaryArithmeticNode { (primaryScale, secondaryScale, bias, minimumValue, maximumValue) = (f.primaryScale, f.secondaryScale, f.bias, f.minimumValue, f.maximumValue); (secondaryStrideInPixelsX, secondaryStrideInPixelsY, secondaryStrideInFeatureChannels) = (f.secondaryStrideInPixelsX, f.secondaryStrideInPixelsY, f.secondaryStrideInFeatureChannels) }
  }
  func make(_ d: any MTLDevice, _ second: Bool) -> MPSCNNArithmeticGradient { fatalError() }
  override func step(_ d: any MTLDevice) -> Step {
    let sides = [false, true].map { let k = make(d, $0); (k.primaryScale, k.secondaryScale, k.bias, k.minimumValue, k.maximumValue) = (primaryScale, secondaryScale, bias, minimumValue, maximumValue); (k.secondaryStrideInPixelsX, k.secondaryStrideInPixelsY, k.secondaryStrideInFeatureChannels) = (secondaryStrideInPixelsX, secondaryStrideInPixelsY, secondaryStrideInFeatureChannels); return k }
    return { [unowned self] r, s, a in
      // Back through the rounds in which the sources went in. All but the round of this source pass on what came before them.
      let n = s[0].count, all = states(r, n); var g = s[0]
      for round in (max(1, index)...max(1, max(index, all.count / max(1, n)))).reversed() {
        let k = sides[round == index ? 1 : 0], t = Array(all[(round - 1) * n..<round * n]); k.destinationImageAllocator = a; g = k.encodeBatch(commandBuffer: r.buffer, sourceGradients: g, sourceImages: s[1], gradientStates: t)
      }
      return g
    }
  }
}
public final class MPSNNAdditionGradientNode: MPSNNArithmeticGradientNode { override func make(_ d: any MTLDevice, _ second: Bool) -> MPSCNNArithmeticGradient { MPSCNNAddGradient(device: d, isSecondarySourceFilter: second) } }
public final class MPSNNSubtractionGradientNode: MPSNNArithmeticGradientNode { override func make(_ d: any MTLDevice, _ second: Bool) -> MPSCNNArithmeticGradient { MPSCNNSubtractGradient(device: d, isSecondarySourceFilter: second) } }
public final class MPSNNMultiplicationGradientNode: MPSNNArithmeticGradientNode { override func make(_ d: any MTLDevice, _ second: Bool) -> MPSCNNArithmeticGradient { MPSCNNMultiplyGradient(device: d, isSecondarySourceFilter: second) } }

// MARK: Losses

/// Ones, in the size of its source
public final class MPSNNInitialGradientNode: MPSNNFilterNode {
  public init(source: MPSNNImageNode) { super.init(sources: [source]) }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSNNInitialGradient(device: d)) }
}
/// Its result is the gradient of the loss. The loss itself lands in the labels.
public final class MPSCNNLossNode: MPSNNFilterNode {
  public let inputLabels = MPSNNLabelsNode()
  let descriptor: MPSCNNLossDescriptor
  public init(source: MPSNNImageNode, lossDescriptor: MPSCNNLossDescriptor) { descriptor = lossDescriptor.copy() as! MPSCNNLossDescriptor; super.init(sources: [source]) }
  override var needs: [MPSNNStateNode] { [inputLabels] }
  override func step(_ d: any MTLDevice) -> Step {
    let k = MPSCNNLoss(device: d, lossDescriptor: descriptor), id = ObjectIdentifier(inputLabels); k.label = label
    return { r, s, a in k.destinationImageAllocator = a; guard let l = r.states[id] as? [MPSCNNLossLabels], l.count == s[0].count else { fatalError("MPSCNNLossNode: it needs one MPSCNNLossLabels for each picture") }; return k.encode(commandBuffer: r.buffer, sourceImages: s[0], labels: l) }
  }
}
public protocol MPSNNLossCallback: NSObjectProtocol { func scalarWeight(forSourceImage sourceImage: MPSImage, destinationImage: MPSImage) -> Float }
/// Gives the loss. The labels, and weights if there are any, are images like the source.
open class MPSNNForwardLossNode: MPSNNFilterNode {
  let descriptor: MPSCNNLossDescriptor
  open var lossType: MPSCNNLossType { descriptor.lossType }
  open var reductionType: MPSCNNReductionType { descriptor.reductionType }
  open var numberOfClasses: Int { descriptor.numberOfClasses }
  open var reduceAcrossBatch: Bool { descriptor.reduceAcrossBatch }
  open var weight: Float { descriptor.weight }
  open var labelSmoothing: Float { descriptor.labelSmoothing }
  open var epsilon: Float { descriptor.epsilon }
  open var delta: Float { descriptor.delta }
  open var propertyCallBack: (any MPSNNLossCallback)?
  public init(sources: [MPSNNImageNode], lossDescriptor: MPSCNNLossDescriptor) { descriptor = lossDescriptor.copy() as! MPSCNNLossDescriptor; super.init(sources: sources) }
  public convenience init(source: MPSNNImageNode, labels: MPSNNImageNode, lossDescriptor: MPSCNNLossDescriptor) { self.init(sources: [source, labels], lossDescriptor: lossDescriptor) }
  public convenience init(source: MPSNNImageNode, labels: MPSNNImageNode, weights: MPSNNImageNode?, lossDescriptor: MPSCNNLossDescriptor) { self.init(sources: [source, labels] + (weights.map { [$0] } ?? []), lossDescriptor: lossDescriptor) }
  override func way(back g: MPSNNImageNode) -> [MPSNNGradientFilterNode] { let n = MPSNNLossGradientNode(sources: [g] + sources, gradientState: nil, lossDescriptor: descriptor, isLabelsGradientFilter: false); n.propertyCallBack = propertyCallBack; return [n] }
  override open func gradientFilter(withSource g: MPSNNImageNode) -> MPSNNLossGradientNode { way(back: g)[0] as! MPSNNLossGradientNode }
  override open func gradientFilter(withSources g: [MPSNNImageNode]) -> MPSNNLossGradientNode { way(back: g[0])[0] as! MPSNNLossGradientNode }
  override func step(_ d: any MTLDevice) -> Step {
    let k = MPSNNForwardLoss(device: d, lossDescriptor: descriptor), ask = propertyCallBack; k.label = label
    return { r, s, a in k.destinationImageAllocator = a; let o = k.results(r.buffer, s[0]); k.run(r.buffer, s[0], s[1], s.count > 2 ? s[2] : nil, o, o.indices.map { i in ask?.scalarWeight(forSourceImage: s[0][i], destinationImage: o[i]) ?? k.weight }); return o }
  }
}
open class MPSNNLossGradientNode: MPSNNGradientFilterNode {
  let descriptor: MPSCNNLossDescriptor
  public let isLabelsGradientFilter: Bool
  open var lossType: MPSCNNLossType { descriptor.lossType }
  open var reductionType: MPSCNNReductionType { descriptor.reductionType }
  open var numberOfClasses: Int { descriptor.numberOfClasses }
  open var reduceAcrossBatch: Bool { descriptor.reduceAcrossBatch }
  open var weight: Float { descriptor.weight }
  open var labelSmoothing: Float { descriptor.labelSmoothing }
  open var epsilon: Float { descriptor.epsilon }
  open var delta: Float { descriptor.delta }
  open var propertyCallBack: (any MPSNNLossCallback)?
  /// The gradient, the results, the labels and maybe weights
  public init(sources: [MPSNNImageNode], gradientState: MPSNNGradientStateNode?, lossDescriptor: MPSCNNLossDescriptor, isLabelsGradientFilter: Bool) { descriptor = lossDescriptor.copy() as! MPSCNNLossDescriptor; self.isLabelsGradientFilter = isLabelsGradientFilter; super.init(sources: sources, gradientState) }
  public convenience init(sourceGradient: MPSNNImageNode, sourceImage: MPSNNImageNode, labels: MPSNNImageNode, gradientState: MPSNNGradientStateNode?, lossDescriptor: MPSCNNLossDescriptor, isLabelsGradientFilter: Bool) { self.init(sources: [sourceGradient, sourceImage, labels], gradientState: gradientState, lossDescriptor: lossDescriptor, isLabelsGradientFilter: isLabelsGradientFilter) }
  public convenience init(sourceGradient: MPSNNImageNode, sourceImage: MPSNNImageNode, labels: MPSNNImageNode, weights: MPSNNImageNode?, gradientState: MPSNNGradientStateNode?, lossDescriptor: MPSCNNLossDescriptor, isLabelsGradientFilter: Bool) { self.init(sources: [sourceGradient, sourceImage, labels] + (weights.map { [$0] } ?? []), gradientState: gradientState, lossDescriptor: lossDescriptor, isLabelsGradientFilter: isLabelsGradientFilter) }
  override func step(_ d: any MTLDevice) -> Step {
    let k = MPSNNLossGradient(device: d, lossDescriptor: descriptor), ask = propertyCallBack; k.label = label; k.computeLabelGradients = isLabelsGradientFilter
    return { r, s, a in k.destinationImageAllocator = a; let o = k.results(r.buffer, s[1]); k.run(r.buffer, s[0], s[1], s[2], s.count > 3 ? s[3] : nil, o, o.indices.map { i in ask?.scalarWeight(forSourceImage: s[1][i], destinationImage: o[i]) ?? k.weight }); return o }
  }
}

// MARK: From a network to its training

public typealias MPSGradientNodeBlock = (_ gradientNode: MPSNNFilterNode, _ inferenceNode: MPSNNFilterNode, _ inferenceSource: MPSNNImageNode, _ gradientSource: MPSNNImageNode) -> Void
extension MPSNNFilterNode {
  /// Builds the way back from this node to all its sources, and gives the filters where it ends.
  public func trainingGraph(withSourceGradient start: MPSNNImageNode?, nodeHandler: MPSGradientNodeBlock? = nil) -> [MPSNNFilterNode]? {
    var order: [MPSNNFilterNode] = [], seen: Set<ObjectIdentifier> = [], found: [ObjectIdentifier: [MPSNNImageNode]] = [:], ends: [MPSNNFilterNode] = []
    func visit(_ f: MPSNNFilterNode) { guard seen.insert(ObjectIdentifier(f)).inserted else { return }; for s in f.sources where !s.stopGradient { if let m = s.maker { visit(m) } }; order.append(f) }
    visit(self); let last = resultImage
    found[ObjectIdentifier(self)] = [start ?? (self is MPSCNNLossNode ? last : MPSNNInitialGradientNode(source: last).resultImage)]
    for f in order.reversed() {
      // A result that several filters use gets the sum of their gradients.
      guard let all = found[ObjectIdentifier(f)] else { continue }; let g = all.count == 1 ? all[0] : MPSNNAdditionNode(sources: all).resultImage
      if f is MPSCNNLossNode { if let m = f.sources[0].maker, !f.sources[0].stopGradient { found[ObjectIdentifier(m), default: []].append(g) }; continue }
      for (i, n) in f.gradientFilters(withSource: g).enumerated() {
        let s = f.sources[i]; nodeHandler?(n, f, s, g); if let m = s.maker, !s.stopGradient { found[ObjectIdentifier(m), default: []].append(n.resultImage) } else { ends.append(n) }
      }
    }
    return ends.isEmpty ? nil : ends
  }
}
