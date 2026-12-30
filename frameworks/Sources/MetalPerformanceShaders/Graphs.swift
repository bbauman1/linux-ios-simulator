import Foundation
import Metal

// A whole network, described by nodes and run in one call

public protocol MPSHandle: NSObjectProtocol { func label() -> String? }
extension MPSHandle { public func label() -> String? { nil } }
open class MPSNNImageNode: NSObject {
  /// The settings belong to the filter, so that `filter.resultImage.stopGradient = true` lasts although nobody holds the image.
  final class Look { var handle: (any MPSHandle)?, format = MPSImageFeatureChannelFormat.none, allocator: any MPSImageAllocator = MPSTemporaryImage.defaultAllocator(), export = false, synchronize = false, stop = false }
  var look = Look()
  open var handle: (any MPSHandle)? { get { look.handle } set { look.handle = newValue } }
  open var format: MPSImageFeatureChannelFormat { get { look.format } set { look.format = newValue } }
  open var imageAllocator: any MPSImageAllocator { get { look.allocator } set { look.allocator = newValue } }
  open var exportFromGraph: Bool { get { look.export } set { look.export = newValue } }
  open var synchronizeResource: Bool { get { look.synchronize } set { look.synchronize = newValue } }
  open var stopGradient: Bool { get { look.stop } set { look.stop = newValue } }
  /// Keeps the filter that makes this image, as long as someone holds the image.
  var maker: MPSNNFilterNode?
  public init(handle: (any MPSHandle)?) { super.init(); self.handle = handle }
  open class func exportedNode(with handle: (any MPSHandle)?) -> MPSNNImageNode { let n = MPSNNImageNode(handle: handle); n.exportFromGraph = true; return n }
}
open class MPSNNFilterNode: NSObject {
  open var label: String?, paddingPolicy: any MPSNNPadding = MPSNNDefaultPadding(method: .sizeSame)
  let sources: [MPSNNImageNode]
  private weak var made: MPSNNImageNode?
  private let look = MPSNNImageNode.Look(), mark = MPSNNStateNode.Mark()
  /// States that others make and this one reads
  var needs: [MPSNNStateNode] { [] }
  /// The state for the way back, which only comes into being when someone asks for it
  weak var left: MPSNNStateNode?
  func newState() -> MPSNNStateNode { MPSNNGradientStateNode() }
  init(sources: [MPSNNImageNode]) { self.sources = sources }
  open var resultState: MPSNNStateNode? { if let left { return left }; let t = newState(); t.maker = self; t.mark = mark; left = t; return t }
  /// A state that the app wants to see
  var exported: MPSNNStateNode? { mark.export ? resultState : nil }
  open var resultStates: [MPSNNStateNode]? { resultState.map { [$0] } }
  open func gradientFilter(withSource g: MPSNNImageNode) -> MPSNNGradientFilterNode { gradientFilters(withSource: g)[0] }
  open func gradientFilter(withSources g: [MPSNNImageNode]) -> MPSNNGradientFilterNode { gradientFilters(withSources: g)[0] }
  open func gradientFilters(withSource g: MPSNNImageNode) -> [MPSNNGradientFilterNode] { gradientFilters(withSources: [g]) }
  /// One filter for each source
  open func gradientFilters(withSources g: [MPSNNImageNode]) -> [MPSNNGradientFilterNode] { let all = way(back: g[0]); precondition(!all.isEmpty, "\(type(of: self)) has no gradient"); return all }
  func way(back g: MPSNNImageNode) -> [MPSNNGradientFilterNode] { [] }
  open var resultImage: MPSNNImageNode { if let made { return made }; let n = MPSNNImageNode(handle: nil); n.maker = self; n.look = look; made = n; return n }
  /// What runs, with the node's settings
  func step(_ device: any MTLDevice) -> Step { fatalError() }
  /// The state, if something in this network reads it
  func asked(_ r: Run) -> MPSNNStateNode? { left.flatMap { r.kit.wanted.contains(ObjectIdentifier($0)) ? $0 : nil } }
  var gradientState: MPSNNGradientStateNode { resultState as! MPSNNGradientStateNode }
  func kernel(_ k: MPSCNNKernel) -> Step {
    k.padding = paddingPolicy; k.label = label
    return { [unowned self] r, s, a in
      k.destinationImageAllocator = a; r.kit.kernels[ObjectIdentifier(self)] = k; guard let left = asked(r) else { return k.encodeBatch(commandBuffer: r.buffer, sourceImages: s[0]) }
      var t: NSArray?; let d = k.encodeBatch(commandBuffer: r.buffer, sourceImages: s[0], destinationStates: &t, destinationStateIsTemporary: !left.exportFromGraph); r.states[ObjectIdentifier(left)] = t as? [MPSState]; return d
    }
  }
}
/// Runs a part for a whole batch. The sources come one batch after the other.
typealias Step = (Run, [[MPSImage]], any MPSImageAllocator) -> [MPSImage]
/// For parts that treat each picture alone
func each(_ f: @escaping (any MTLCommandBuffer, [MPSImage], any MPSImageAllocator, MPSImageFeatureChannelFormat) -> MPSImage) -> Step { { r, s, a in s[0].indices.map { i in f(r.buffer, s.map { $0[i] }, a, r.format) } } }
/// The kernels of a network, which the way back shares with the way there
final class Kit { var kernels: [ObjectIdentifier: MPSKernel] = [:], wanted: Set<ObjectIdentifier> = [] }
/// Makes the pictures of a network in the format that it wants, whatever its sources have
final class Formatted: NSObject, MPSImageAllocator {
  let from: any MPSImageAllocator, format: MPSImageFeatureChannelFormat
  init(_ a: any MPSImageAllocator, _ f: MPSImageFeatureChannelFormat) { from = a; format = f }
  private func turned(_ d: MPSImageDescriptor) -> MPSImageDescriptor { guard format != .none, d.channelFormat != format else { return d }; let d = d.copy() as! MPSImageDescriptor; d.channelFormat = format; return d }
  func image(for b: any MTLCommandBuffer, imageDescriptor d: MPSImageDescriptor, kernel: MPSKernel) -> MPSImage { from.image(for: b, imageDescriptor: turned(d), kernel: kernel) }
  func imageBatch(for b: any MTLCommandBuffer, imageDescriptor d: MPSImageDescriptor, kernel: MPSKernel, count: Int) -> [MPSImage] { from.imageBatch(for: b, imageDescriptor: turned(d), kernel: kernel, count: count) }
}
/// One run of a network, with the states that its parts leave for each other
final class Run {
  let buffer: any MTLCommandBuffer, kit: Kit; var format: MPSImageFeatureChannelFormat, states: [ObjectIdentifier: [MPSState]] = [:]
  init(_ b: any MTLCommandBuffer, _ f: MPSImageFeatureChannelFormat, _ k: Kit) { buffer = b; format = f; kit = k }
}

open class MPSCNNConvolutionNode: MPSNNFilterNode {
  let weights: any MPSCNNConvolutionDataSource
  open var accumulatorPrecision = MPSNNConvolutionAccumulatorPrecisionOption.float
  open var trainingStyle = MPSNNTrainingStyle.updateDeviceGPU { didSet { styled = true } }
  /// Whether the app chose how to train
  var styled = false
  open var convolutionGradientState: MPSCNNConvolutionGradientStateNode? { resultState as? MPSCNNConvolutionGradientStateNode }
  override func newState() -> MPSNNStateNode { MPSCNNConvolutionGradientStateNode() }
  override func way(back g: MPSNNImageNode) -> [MPSNNGradientFilterNode] { [MPSCNNConvolutionGradientNode(sourceGradient: g, sourceImage: sources[0], convolutionGradientState: convolutionGradientState!, weights: weights)] }
  public init(source: MPSNNImageNode, weights: any MPSCNNConvolutionDataSource) { self.weights = weights; super.init(sources: [source]) }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNConvolution(device: d, weights: weights)) }
}
public final class MPSCNNConvolutionTransposeNode: MPSCNNConvolutionNode {
  public init(source: MPSNNImageNode, convolutionGradientState: MPSCNNConvolutionGradientStateNode?, weights: any MPSCNNConvolutionDataSource) { super.init(source: source, weights: weights) }
  override func newState() -> MPSNNStateNode { MPSCNNConvolutionTransposeGradientStateNode() }
  override func way(back g: MPSNNImageNode) -> [MPSNNGradientFilterNode] { [MPSCNNConvolutionTransposeGradientNode(sourceGradient: g, sourceImage: sources[0], convolutionTransposeGradientState: resultState as! MPSCNNConvolutionTransposeGradientStateNode, weights: weights)] }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNConvolutionTranspose(device: d, weights: weights)) }
}
public final class MPSCNNFullyConnectedNode: MPSCNNConvolutionNode {
  override public init(source: MPSNNImageNode, weights: any MPSCNNConvolutionDataSource) { super.init(source: source, weights: weights); paddingPolicy = MPSNNDefaultPadding(method: .validOnly) }
  override func way(back g: MPSNNImageNode) -> [MPSNNGradientFilterNode] { [MPSCNNFullyConnectedGradientNode(sourceGradient: g, sourceImage: sources[0], convolutionGradientState: convolutionGradientState!, weights: weights)] }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNFullyConnected(device: d, weights: weights)) }
}
open class MPSCNNPoolingNode: MPSNNFilterNode {
  public let kernelWidth: Int, kernelHeight: Int, strideInPixelsX: Int, strideInPixelsY: Int
  public init(source: MPSNNImageNode, kernelWidth: Int, kernelHeight: Int, strideInPixelsX: Int, strideInPixelsY: Int) { self.kernelWidth = kernelWidth; self.kernelHeight = kernelHeight; self.strideInPixelsX = strideInPixelsX; self.strideInPixelsY = strideInPixelsY; super.init(sources: [source]) }
  public convenience init(source: MPSNNImageNode, filterSize n: Int, stride: Int) { self.init(source: source, kernelWidth: n, kernelHeight: n, strideInPixelsX: stride, strideInPixelsY: stride) }
  public convenience init(source: MPSNNImageNode, filterSize n: Int) { self.init(source: source, filterSize: n, stride: n) }
}
public final class MPSCNNPoolingMaxNode: MPSCNNPoolingNode {
  override func way(back g: MPSNNImageNode) -> [MPSNNGradientFilterNode] { [MPSCNNPoolingMaxGradientNode(sourceGradient: g, sourceImage: sources[0], gradientState: gradientState, kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInPixelsX: strideInPixelsX, strideInPixelsY: strideInPixelsY, paddingPolicy: paddingPolicy)] }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNPoolingMax(device: d, kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInPixelsX: strideInPixelsX, strideInPixelsY: strideInPixelsY)) } }
public final class MPSCNNPoolingAverageNode: MPSCNNPoolingNode {
  override func way(back g: MPSNNImageNode) -> [MPSNNGradientFilterNode] { [MPSCNNPoolingAverageGradientNode(sourceGradient: g, sourceImage: sources[0], gradientState: gradientState, kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInPixelsX: strideInPixelsX, strideInPixelsY: strideInPixelsY, paddingPolicy: paddingPolicy)] }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNPoolingAverage(device: d, kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInPixelsX: strideInPixelsX, strideInPixelsY: strideInPixelsY)) } }
public final class MPSCNNPoolingL2NormNode: MPSCNNPoolingNode {
  override func way(back g: MPSNNImageNode) -> [MPSNNGradientFilterNode] { [MPSCNNPoolingL2NormGradientNode(sourceGradient: g, sourceImage: sources[0], gradientState: gradientState, kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInPixelsX: strideInPixelsX, strideInPixelsY: strideInPixelsY, paddingPolicy: paddingPolicy)] }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNPoolingL2Norm(device: d, kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInPixelsX: strideInPixelsX, strideInPixelsY: strideInPixelsY)) } }

open class MPSCNNNeuronNode: MPSNNFilterNode {
  let descriptor: MPSNNNeuronDescriptor
  open var a: Float { descriptor.a }
  open var b: Float { descriptor.b }
  open var c: Float { descriptor.c }
  public init(source: MPSNNImageNode, descriptor: MPSNNNeuronDescriptor) { self.descriptor = descriptor; super.init(sources: [source]) }
  override func way(back g: MPSNNImageNode) -> [MPSNNGradientFilterNode] { [MPSCNNNeuronGradientNode(sourceGradient: g, sourceImage: sources[0], gradientState: gradientState, descriptor: descriptor)] }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNNeuron(device: d, neuronDescriptor: descriptor)) }
}
public final class MPSCNNNeuronReLUNode: MPSCNNNeuronNode { public init(source: MPSNNImageNode, a: Float = 0) { super.init(source: source, descriptor: .init(.reLU, a)) } }
public final class MPSCNNNeuronReLUNNode: MPSCNNNeuronNode { public init(source: MPSNNImageNode, a: Float = 1, b: Float = 6) { super.init(source: source, descriptor: .init(.reLUN, a, b)) } }
public final class MPSCNNNeuronLinearNode: MPSCNNNeuronNode { public init(source: MPSNNImageNode, a: Float = 1, b: Float = 0) { super.init(source: source, descriptor: .init(.linear, a, b)) } }
public final class MPSCNNNeuronSigmoidNode: MPSCNNNeuronNode { public init(source: MPSNNImageNode) { super.init(source: source, descriptor: .init(.sigmoid)) } }
public final class MPSCNNNeuronHardSigmoidNode: MPSCNNNeuronNode { public init(source: MPSNNImageNode, a: Float, b: Float) { super.init(source: source, descriptor: .init(.hardSigmoid, a, b)) } }
public final class MPSCNNNeuronTanHNode: MPSCNNNeuronNode { public init(source: MPSNNImageNode, a: Float = 1, b: Float = 1) { super.init(source: source, descriptor: .init(.tanH, a, b)) } }
public final class MPSCNNNeuronAbsoluteNode: MPSCNNNeuronNode { public init(source: MPSNNImageNode) { super.init(source: source, descriptor: .init(.absolute)) } }
public final class MPSCNNNeuronSoftPlusNode: MPSCNNNeuronNode { public init(source: MPSNNImageNode, a: Float = 1, b: Float = 1) { super.init(source: source, descriptor: .init(.softPlus, a, b)) } }
public final class MPSCNNNeuronSoftSignNode: MPSCNNNeuronNode { public init(source: MPSNNImageNode) { super.init(source: source, descriptor: .init(.softSign)) } }
public final class MPSCNNNeuronELUNode: MPSCNNNeuronNode { public init(source: MPSNNImageNode, a: Float = 1) { super.init(source: source, descriptor: .init(.ELU, a)) } }
public final class MPSCNNNeuronPReLUNode: MPSCNNNeuronNode { public init(source: MPSNNImageNode, aData: Data) { super.init(source: source, descriptor: .init(.pReLU, 0, 0, 0, aData)) } }

public final class MPSCNNSoftMaxNode: MPSNNFilterNode {
  override func way(back g: MPSNNImageNode) -> [MPSNNGradientFilterNode] { [MPSCNNSoftMaxGradientNode(sourceGradient: g, sourceImage: sources[0], gradientState: gradientState)] }
  public init(source: MPSNNImageNode) { super.init(sources: [source]) }; override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNSoftMax(device: d)) } }
public final class MPSCNNLogSoftMaxNode: MPSNNFilterNode {
  override func way(back g: MPSNNImageNode) -> [MPSNNGradientFilterNode] { [MPSCNNLogSoftMaxGradientNode(sourceGradient: g, sourceImage: sources[0], gradientState: gradientState)] }
  public init(source: MPSNNImageNode) { super.init(sources: [source]) }; override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNLogSoftMax(device: d)) } }
public final class MPSCNNBatchNormalizationNode: MPSNNFilterNode {
  let data: any MPSCNNBatchNormalizationDataSource
  public init(source: MPSNNImageNode, dataSource: any MPSCNNBatchNormalizationDataSource) { data = dataSource; super.init(sources: [source]) }
  /// By default, a network that is being trained uses the mean and variance of each batch.
  public var flags = MPSCNNBatchNormalizationFlags.Default
  public var trainingStyle = MPSNNTrainingStyle.updateDeviceGPU { didSet { styled = true } }
  var styled = false
  override func way(back g: MPSNNImageNode) -> [MPSNNGradientFilterNode] { [MPSCNNBatchNormalizationGradientNode(sourceGradient: g, sourceImage: sources[0], gradientState: gradientState)] }
  override func step(_ d: any MTLDevice) -> Step {
    let k = MPSCNNBatchNormalization(device: d, dataSource: data), stats = MPSCNNBatchNormalizationStatistics(device: d), plain = kernel(k)
    return { [unowned self] r, s, a in
      let how = flags.intersection(.calculateStatisticsMask); guard how == .calculateStatisticsAlways || how != .calculateStatisticsNever && asked(r) != nil else { return plain(r, s, a) }
      r.kit.kernels[ObjectIdentifier(self)] = k; let t = MPSCNNBatchNormalizationState(k); stats.encodeBatch(to: r.buffer, sourceImages: s[0], batchNormalizationState: t); if let left = asked(r) { r.states[ObjectIdentifier(left)] = s[0].map { _ in t } }
      let d = s[0].map { a.image(for: r.buffer, imageDescriptor: k.destinationImageDescriptor(sourceImages: [$0], sourceStates: nil), kernel: k) }; k.encodeBatch(to: r.buffer, sourceImages: s[0], batchNormalizationState: t, destinationImages: d); return d
    }
  }
}
public final class MPSCNNInstanceNormalizationNode: MPSNNFilterNode {
  let data: any MPSCNNInstanceNormalizationDataSource
  public init(source: MPSNNImageNode, dataSource: any MPSCNNInstanceNormalizationDataSource) { data = dataSource; super.init(sources: [source]) }
  public var trainingStyle = MPSNNTrainingStyle.updateDeviceGPU { didSet { styled = true } }
  var styled = false
  override func way(back g: MPSNNImageNode) -> [MPSNNGradientFilterNode] { [MPSCNNInstanceNormalizationGradientNode(sourceGradient: g, sourceImage: sources[0], gradientState: gradientState)] }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNInstanceNormalization(device: d, dataSource: data)) }
}
open class MPSCNNNormalizationNode: MPSNNFilterNode { open var alpha: Float = 1, beta: Float = 5, delta: Float = 1; public init(source: MPSNNImageNode) { super.init(sources: [source]) } }
public final class MPSCNNCrossChannelNormalizationNode: MPSCNNNormalizationNode {
  public var kernelSizeInFeatureChannels = 5
  override public init(source: MPSNNImageNode) { super.init(source: source) }
  public init(source: MPSNNImageNode, kernelSize: Int) { super.init(source: source); kernelSizeInFeatureChannels = kernelSize }
  override func way(back g: MPSNNImageNode) -> [MPSNNGradientFilterNode] { let n = MPSCNNCrossChannelNormalizationGradientNode(sourceGradient: g, sourceImage: sources[0], gradientState: gradientState, kernelSize: kernelSizeInFeatureChannels); (n.alpha, n.beta, n.delta) = (alpha, beta, delta); return [n] }
  override func step(_ d: any MTLDevice) -> Step { let k = MPSCNNCrossChannelNormalization(device: d, kernelSize: kernelSizeInFeatureChannels); (k.alpha, k.beta, k.delta) = (alpha, beta, delta); return kernel(k) }
}
public final class MPSCNNUpsamplingNearestNode: MPSNNFilterNode {
  public let scaleFactorX: Double, scaleFactorY: Double
  public init(source: MPSNNImageNode, integerScaleFactorX x: Int, integerScaleFactorY y: Int) { scaleFactorX = Double(x); scaleFactorY = Double(y); super.init(sources: [source]) }
  override func way(back g: MPSNNImageNode) -> [MPSNNGradientFilterNode] { [MPSCNNUpsamplingNearestGradientNode(sourceGradient: g, sourceImage: sources[0], gradientState: gradientState, scaleFactorX: scaleFactorX, scaleFactorY: scaleFactorY)] }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNUpsamplingNearest(device: d, integerScaleFactorX: Int(scaleFactorX), integerScaleFactorY: Int(scaleFactorY))) }
}
public final class MPSCNNUpsamplingBilinearNode: MPSNNFilterNode {
  public let scaleFactorX: Double, scaleFactorY: Double, alignCorners: Bool
  public init(source: MPSNNImageNode, integerScaleFactorX x: Int, integerScaleFactorY y: Int, alignCorners: Bool = false) { scaleFactorX = Double(x); scaleFactorY = Double(y); self.alignCorners = alignCorners; super.init(sources: [source]) }
  override func way(back g: MPSNNImageNode) -> [MPSNNGradientFilterNode] { [MPSCNNUpsamplingBilinearGradientNode(sourceGradient: g, sourceImage: sources[0], gradientState: gradientState, scaleFactorX: scaleFactorX, scaleFactorY: scaleFactorY)] }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNUpsamplingBilinear(device: d, integerScaleFactorX: Int(scaleFactorX), integerScaleFactorY: Int(scaleFactorY), alignCorners: alignCorners)) }
}
/// Puts the channels of its sources behind each other.
public final class MPSNNConcatenationNode: MPSNNFilterNode {
  override public init(sources: [MPSNNImageNode]) { super.init(sources: sources) }
  override func newState() -> MPSNNStateNode { MPSNNMultiaryGradientStateNode() }
  override func way(back g: MPSNNImageNode) -> [MPSNNGradientFilterNode] { sources.enumerated().map { let n = MPSNNConcatenationGradientNode(g, $1, resultState); n.index = $0; return n } }
  override func step(_ d: any MTLDevice) -> Step {
    { [unowned self] r, all, a in let made = all[0].indices.map { i in join(d, r.buffer, all.map { $0[i] }, a, r.format) }; if let left = asked(r) { r.states[ObjectIdentifier(left)] = all[0].indices.map { i in let t = MPSNNMultiaryGradientState(resources: nil); t.images = all.map { $0[i] }; return t } }; return made }
  }
  private func join(_ d: any MTLDevice, _ b: any MTLCommandBuffer, _ s: [MPSImage], _ a: any MPSImageAllocator, _ format: MPSImageFeatureChannelFormat) -> MPSImage {
      let to = a.image(for: b, imageDescriptor: MPSImageDescriptor(channelFormat: format, width: s.map(\.width).max()!, height: s.map(\.height).max()!, featureChannels: s.reduce(0) { $0 + $1.featureChannels }, numberOfImages: s[0].numberOfImages, usage: [.shaderRead, .shaderWrite]), kernel: MPSKernel(device: d))
      nonisolated(unsafe) let s = s, to0 = to
      _simRun(b) { for i in 0..<to0.numberOfImages {
        var all = Tensor(to0.width, to0.height, to0.featureChannels), at = 0
        for one in s { let t = Tensor(one, i), dx = (all.width - t.width) / 2, dy = (all.height - t.height) / 2; for y in 0..<t.height { for x in 0..<t.width { for c in 0..<t.channels { all[x + dx, y + dy, at + c] = t[x, y, c] } } }; at += t.channels }
        all.write(to0, i, 0, 0, 0)
      } }
      return to
  }
}
open class MPSNNBinaryArithmeticNode: MPSNNFilterNode {
  open var primaryScale: Float = 1, secondaryScale: Float = 1, bias: Float = 0, minimumValue = -Float.greatestFiniteMagnitude, maximumValue = Float.greatestFiniteMagnitude
  open var primaryStrideInPixelsX = 1, primaryStrideInPixelsY = 1, primaryStrideInFeatureChannels = 1, secondaryStrideInPixelsX = 1, secondaryStrideInPixelsY = 1, secondaryStrideInFeatureChannels = 1
  override public init(sources: [MPSNNImageNode]) { super.init(sources: sources) }
  public init(leftSource: MPSNNImageNode, rightSource: MPSNNImageNode) { super.init(sources: [leftSource, rightSource]) }
  func make(_ d: any MTLDevice) -> MPSCNNArithmetic { fatalError() }
  override func newState() -> MPSNNStateNode { MPSNNArithmeticGradientStateNode() }
  open func gradientClass() -> AnyClass { MPSNNArithmeticGradientNode.self }
  override func way(back g: MPSNNImageNode) -> [MPSNNGradientFilterNode] {
    guard let type = gradientClass() as? MPSNNArithmeticGradientNode.Type, type != MPSNNArithmeticGradientNode.self else { return [] }
    return sources.indices.map { let n = type.init(gradientImages: [g], forwardFilter: self, isSecondarySourceFilter: $0 > 0); n.index = $0; return n }
  }
  override func step(_ d: any MTLDevice) -> Step {
    let k = make(d); (k.primaryScale, k.secondaryScale, k.bias, k.minimumValue, k.maximumValue) = (primaryScale, secondaryScale, bias, minimumValue, maximumValue)
    (k.primaryStrideInPixelsX, k.primaryStrideInPixelsY, k.primaryStrideInFeatureChannels) = (primaryStrideInPixelsX, primaryStrideInPixelsY, primaryStrideInFeatureChannels); (k.secondaryStrideInPixelsX, k.secondaryStrideInPixelsY, k.secondaryStrideInFeatureChannels) = (secondaryStrideInPixelsX, secondaryStrideInPixelsY, secondaryStrideInFeatureChannels)
    k.padding = paddingPolicy; k.label = label
    return { [unowned self] r, s, a in
      k.destinationImageAllocator = a; r.kit.kernels[ObjectIdentifier(self)] = k; var now = s[0], states: [MPSState] = []
      // More than two sources go in one after the other. The states of all rounds follow each other.
      for next in s.dropFirst() { guard asked(r) != nil else { now = k.encodeBatch(commandBuffer: r.buffer, primaryImages: now, secondaryImages: next); continue }
        var t: NSArray?; now = k.encodeBatch(commandBuffer: r.buffer, primaryImages: now, secondaryImages: next, destinationStates: &t, destinationStateIsTemporary: true); states += t as? [MPSState] ?? [] }
      if let left = asked(r) { r.states[ObjectIdentifier(left)] = states }; return now
    }
  }
}
public final class MPSNNAdditionNode: MPSNNBinaryArithmeticNode { override public func gradientClass() -> AnyClass { MPSNNAdditionGradientNode.self }; override func make(_ d: any MTLDevice) -> MPSCNNArithmetic { MPSCNNAdd(device: d) } }
public final class MPSNNSubtractionNode: MPSNNBinaryArithmeticNode { override public func gradientClass() -> AnyClass { MPSNNSubtractionGradientNode.self }; override func make(_ d: any MTLDevice) -> MPSCNNArithmetic { MPSCNNSubtract(device: d) } }
public final class MPSNNMultiplicationNode: MPSNNBinaryArithmeticNode { override public func gradientClass() -> AnyClass { MPSNNMultiplicationGradientNode.self }; override func make(_ d: any MTLDevice) -> MPSCNNArithmetic { MPSCNNMultiply(device: d) } }
public final class MPSNNDivisionNode: MPSNNBinaryArithmeticNode { override func make(_ d: any MTLDevice) -> MPSCNNArithmetic { MPSCNNDivide(device: d) } }
public protocol MPSImageTransformProvider: NSObjectProtocol { func transform(forSourceImage: MPSImage, handle: (any MPSHandle)?) -> MPSScaleTransform }
/// Scales pictures with up to four channels.
open class MPSNNScaleNode: MPSNNFilterNode {
  let size: MTLSize, provider: (any MPSImageTransformProvider)?
  public init(source: MPSNNImageNode, transformProvider: (any MPSImageTransformProvider)?, outputSize: MTLSize) { size = outputSize; provider = transformProvider; super.init(sources: [source]) }
  public convenience init(source: MPSNNImageNode, outputSize: MTLSize) { self.init(source: source, transformProvider: nil, outputSize: outputSize) }
  func make(_ d: any MTLDevice) -> MPSImageScale { MPSImageBilinearScale(device: d) }
  override func step(_ d: any MTLDevice) -> Step {
    let k = make(d), size = size, provider = provider, handle = sources[0].handle
    return each { b, s, a, format in
      let to = a.image(for: b, imageDescriptor: MPSImageDescriptor(channelFormat: format, width: size.width, height: size.height, featureChannels: s[0].featureChannels), kernel: k)
      if let provider { withUnsafePointer(to: provider.transform(forSourceImage: s[0], handle: handle)) { k.scaleTransform = $0; k.encode(commandBuffer: b, sourceTexture: s[0].texture, destinationTexture: to.texture); k.scaleTransform = nil } }
      else { k.encode(commandBuffer: b, sourceTexture: s[0].texture, destinationTexture: to.texture) }
      return to
    }
  }
}
public final class MPSNNBilinearScaleNode: MPSNNScaleNode {}
public final class MPSNNLanczosScaleNode: MPSNNScaleNode { override func make(_ d: any MTLDevice) -> MPSImageScale { MPSImageLanczosScale(device: d) } }

public typealias MPSNNGraphCompletionHandler = @Sendable (MPSImage?, (any Error)?) -> Void
open class MPSNNGraph: MPSKernel {
  private struct Part { var filter: MPSNNFilterNode, step: Step, result: MPSNNImageNode, uses: [ObjectIdentifier] }
  private var parts: [Part] = [], inputs: [MPSNNImageNode] = [], results: [MPSNNImageNode], exported: [MPSNNImageNode] = [], stateInputs: [MPSNNStateNode] = [], stateResults: [MPSNNStateNode] = [], kit = Kit()
  open var destinationImageAllocator: any MPSImageAllocator = MPSImage.defaultAllocator(), format = MPSImageFeatureChannelFormat.float16, outputStateIsTemporary = false
  public let resultImageIsNeeded: Bool
  open var sourceImageHandles: [any MPSHandle] { inputs.compactMap(\.handle) }
  open var sourceStateHandles: [any MPSHandle]? { stateInputs.isEmpty ? nil : stateInputs.compactMap(\.handle) }
  open var resultStateHandles: [any MPSHandle]? { stateResults.isEmpty ? nil : stateResults.compactMap(\.handle) }
  open var intermediateImageHandles: [any MPSHandle]? { exported.compactMap(\.handle) }
  open var resultHandle: (any MPSHandle)? { results[0].handle }

  public init?(device: any MTLDevice, resultImages: [MPSNNImageNode], resultsAreNeeded: UnsafeMutablePointer<ObjCBool>?) {
    guard !resultImages.isEmpty else { return nil }
    results = resultImages; resultImageIsNeeded = resultsAreNeeded.map { $0[0].boolValue } ?? true; super.init(device: device)
    var seen: Set<ObjectIdentifier> = []; for r in resultImages { visit(r, &seen) }
    for p in parts { if let t = p.filter.exported { stateResults.append(t) }; for t in p.filter.needs { kit.wanted.insert(ObjectIdentifier(t)) } }; for t in stateResults { kit.wanted.insert(ObjectIdentifier(t)) }
  }
  public convenience init?(device: any MTLDevice, resultImage: MPSNNImageNode, resultImageIsNeeded: Bool) { var need = ObjCBool(resultImageIsNeeded); self.init(device: device, resultImages: [resultImage], resultsAreNeeded: &need) }
  public convenience init?(device: any MTLDevice, resultImage: MPSNNImageNode) { self.init(device: device, resultImage: resultImage, resultImageIsNeeded: true) }
  /// Filters in the order in which they can run, and inputs in the order in which they are first used
  private func visit(_ n: MPSNNImageNode, _ seen: inout Set<ObjectIdentifier>) {
    guard seen.insert(ObjectIdentifier(n)).inserted else { return }
    guard let f = n.maker else { inputs.append(n); return }
    for s in f.sources { visit(s, &seen) }
    for t in f.needs { if let m = t.maker { visit(m.resultImage, &seen) } else if seen.insert(ObjectIdentifier(t)).inserted { stateInputs.append(t) } }
    parts.append(Part(filter: f, step: f.step(device), result: n, uses: f.sources.map { ObjectIdentifier($0) })); if n.exportFromGraph { exported.append(n) }
  }
  open func reloadFromDataSources() { kit.kernels = [:]; for i in parts.indices { parts[i].step = parts[i].filter.step(device) } }
  open func readCountForSourceImage(at i: Int) -> Int { inputs.indices.contains(i) ? parts.reduce(0) { $0 + $1.uses.filter { $0 == ObjectIdentifier(inputs[i]) }.count } : 0 }
  open func readCountForSourceState(at i: Int) -> Int { stateInputs.indices.contains(i) ? parts.reduce(0) { $0 + $1.filter.needs.filter { $0 === stateInputs[i] }.count } : 0 }
  /// Every result, not only the first
  private func go(_ b: any MTLCommandBuffer, _ s: [[MPSImage]], _ t: [[MPSState]]?, _ middle: (([MPSImage]) -> Void)?, _ out: (([MPSState]) -> Void)?) -> [MPSImage]? {
    precondition(s.count >= inputs.count, "MPSNNGraph: it needs \(inputs.count) images"); precondition(stateInputs.isEmpty || (t?.count ?? 0) >= stateInputs.count, "MPSNNGraph: it needs \(stateInputs.count) states, such as labels")
    let run = Run(b, format, kit), last = results[0]; for (n, batch) in zip(stateInputs, t ?? []) { run.states[ObjectIdentifier(n)] = batch }
    var have = Dictionary(uniqueKeysWithValues: zip(inputs.map { ObjectIdentifier($0) }, s)), known = Set((exported + results).map { ObjectIdentifier($0) }); known.remove(ObjectIdentifier(last))
    for p in parts {
      run.format = p.result.format == .none ? format : p.result.format
      let id = ObjectIdentifier(p.result), from = p.result === last ? destinationImageAllocator : known.contains(id) ? p.result.imageAllocator : MPSTemporaryImage.defaultAllocator()
      let made = p.step(run, p.uses.map { have[$0]! }, Formatted(from, run.format)); have[id] = made
      if p.result.exportFromGraph { middle?(made) }
    }
    for t in stateResults { out?(run.states[ObjectIdentifier(t)] ?? []) }
    return resultImageIsNeeded ? have[ObjectIdentifier(last)] : nil
  }
  open func encode(to b: any MTLCommandBuffer, sourceImages: [MPSImage]) -> MPSImage? { encode(to: b, sourceImages: sourceImages, sourceStates: nil, intermediateImages: nil, destinationStates: nil) }
  open func encode(to b: any MTLCommandBuffer, sourceImages: [MPSImage], sourceStates: [MPSState]?, intermediateImages: NSMutableArray?, destinationStates: NSMutableArray?) -> MPSImage? {
    go(b, sourceImages.map { [$0] }, sourceStates?.map { [$0] }, { intermediateImages?.add($0[0]) }, { $0.first.map { destinationStates?.add($0) } })?.first
  }
  open func encodeBatch(to b: any MTLCommandBuffer, sourceImages: [[MPSImage]], sourceStates: [[MPSState]]?) -> [MPSImage]? { encodeBatch(to: b, sourceImages: sourceImages, sourceStates: sourceStates, intermediateImages: nil, destinationStates: nil) }
  /// Adds one array for each exported image and state.
  open func encodeBatch(to b: any MTLCommandBuffer, sourceImages: [[MPSImage]], sourceStates: [[MPSState]]?, intermediateImages: NSMutableArray?, destinationStates: NSMutableArray?) -> [MPSImage]? {
    go(b, sourceImages, sourceStates, { intermediateImages?.add($0) }, { destinationStates?.add($0) })
  }
  /// Runs the network on a queue of its own.
  @discardableResult open func executeAsync(withSourceImages s: [MPSImage], completionHandler h: @escaping MPSNNGraphCompletionHandler) -> MPSImage {
    let b = device.makeCommandQueue()!.makeCommandBuffer()!, made = encode(to: b, sourceImages: s) ?? s[0]; nonisolated(unsafe) let result = made
    b.addCompletedHandler { h($0.error == nil ? result : nil, $0.error) }; b.commit(); return made
  }
}
