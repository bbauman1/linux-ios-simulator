import Foundation
import Metal

// The nodes of a network for the kernels in Reductions.swift, and a few more

open class MPSNNUnaryReductionNode: MPSNNFilterNode {
  open var clipRectSource = MPSRectNoClip
  public init(source: MPSNNImageNode) { super.init(sources: [source]) }
  func make(_ d: any MTLDevice) -> MPSNNReduceUnary { fatalError() }
  override func step(_ d: any MTLDevice) -> Step { let k = make(d); k.clipRectSource = clipRectSource; return kernel(k) }
}
public final class MPSNNReductionRowMinNode: MPSNNUnaryReductionNode { override func make(_ d: any MTLDevice) -> MPSNNReduceUnary { MPSNNReduceRowMin(device: d) } }
public final class MPSNNReductionRowMaxNode: MPSNNUnaryReductionNode { override func make(_ d: any MTLDevice) -> MPSNNReduceUnary { MPSNNReduceRowMax(device: d) } }
public final class MPSNNReductionRowMeanNode: MPSNNUnaryReductionNode { override func make(_ d: any MTLDevice) -> MPSNNReduceUnary { MPSNNReduceRowMean(device: d) } }
public final class MPSNNReductionRowSumNode: MPSNNUnaryReductionNode { override func make(_ d: any MTLDevice) -> MPSNNReduceUnary { MPSNNReduceRowSum(device: d) } }
public final class MPSNNReductionColumnMinNode: MPSNNUnaryReductionNode { override func make(_ d: any MTLDevice) -> MPSNNReduceUnary { MPSNNReduceColumnMin(device: d) } }
public final class MPSNNReductionColumnMaxNode: MPSNNUnaryReductionNode { override func make(_ d: any MTLDevice) -> MPSNNReduceUnary { MPSNNReduceColumnMax(device: d) } }
public final class MPSNNReductionColumnMeanNode: MPSNNUnaryReductionNode { override func make(_ d: any MTLDevice) -> MPSNNReduceUnary { MPSNNReduceColumnMean(device: d) } }
public final class MPSNNReductionColumnSumNode: MPSNNUnaryReductionNode { override func make(_ d: any MTLDevice) -> MPSNNReduceUnary { MPSNNReduceColumnSum(device: d) } }
public final class MPSNNReductionFeatureChannelsMinNode: MPSNNUnaryReductionNode { override func make(_ d: any MTLDevice) -> MPSNNReduceUnary { MPSNNReduceFeatureChannelsMin(device: d) } }
public final class MPSNNReductionFeatureChannelsMaxNode: MPSNNUnaryReductionNode { override func make(_ d: any MTLDevice) -> MPSNNReduceUnary { MPSNNReduceFeatureChannelsMax(device: d) } }
public final class MPSNNReductionFeatureChannelsMeanNode: MPSNNUnaryReductionNode { override func make(_ d: any MTLDevice) -> MPSNNReduceUnary { MPSNNReduceFeatureChannelsMean(device: d) } }
public final class MPSNNReductionFeatureChannelsArgumentMinNode: MPSNNUnaryReductionNode { override func make(_ d: any MTLDevice) -> MPSNNReduceUnary { MPSNNReduceFeatureChannelsArgumentMin(device: d) } }
public final class MPSNNReductionFeatureChannelsArgumentMaxNode: MPSNNUnaryReductionNode { override func make(_ d: any MTLDevice) -> MPSNNReduceUnary { MPSNNReduceFeatureChannelsArgumentMax(device: d) } }
public final class MPSNNReductionFeatureChannelsSumNode: MPSNNUnaryReductionNode {
  public var weight: Float = 1
  override func make(_ d: any MTLDevice) -> MPSNNReduceUnary { let k = MPSNNReduceFeatureChannelsSum(device: d); k.weight = weight; return k }
}
/// One pixel with the mean of each channel
public final class MPSNNReductionSpatialMeanNode: MPSNNUnaryReductionNode {
  override func step(_ d: any MTLDevice) -> Step {
    let rows = MPSNNReduceRowMean(device: d), columns = MPSNNReduceColumnMean(device: d); rows.clipRectSource = clipRectSource; let first = kernel(rows), second = kernel(columns)
    return { b, s, a, format in second(b, [first(b, s, a, format)], a, format) }
  }
}

public final class MPSNNReshapeNode: MPSNNFilterNode {
  let shape: (Int, Int, Int)
  public init(source: MPSNNImageNode, resultWidth: Int, resultHeight: Int, resultFeatureChannels: Int) { shape = (resultWidth, resultHeight, resultFeatureChannels); super.init(sources: [source]) }
  override func step(_ d: any MTLDevice) -> Step { let k = MPSNNReshape(device: d), n = shape; k.label = label; return { b, s, a, _ in k.destinationImageAllocator = a; return k.encode(commandBuffer: b, sourceImage: s[0], reshapedWidth: n.0, reshapedHeight: n.1, reshapedFeatureChannels: n.2) } }
}
public final class MPSNNPadNode: MPSNNFilterNode {
  public var fillValue: Float = 0
  let before: MPSImageCoordinate, after: MPSImageCoordinate, edge: MPSImageEdgeMode
  public init(source: MPSNNImageNode, paddingSizeBefore: MPSImageCoordinate, paddingSizeAfter: MPSImageCoordinate, edgeMode: MPSImageEdgeMode) { before = paddingSizeBefore; after = paddingSizeAfter; edge = edgeMode; super.init(sources: [source]) }
  override func step(_ d: any MTLDevice) -> Step { let k = MPSNNPad(device: d, paddingSizeBefore: before, paddingSizeAfter: after); k.edgeMode = edge; k.fillValue = fillValue; return kernel(k) }
}
public final class MPSNNComparisonNode: MPSNNBinaryArithmeticNode {
  public var comparisonType = MPSNNComparisonType.equal
  override func make(_ d: any MTLDevice) -> MPSCNNArithmetic { let k = MPSNNCompare(device: d); k.comparisonType = comparisonType; return k }
}
public protocol MPSNNGramMatrixCallback: NSObjectProtocol { func alpha(forSourceImage sourceImage: MPSImage, destinationImage: MPSImage) -> Float }
public final class MPSNNGramMatrixCalculationNode: MPSNNFilterNode {
  public let alpha: Float
  public var propertyCallBack: (any MPSNNGramMatrixCallback)?
  public init(source: MPSNNImageNode, alpha: Float) { self.alpha = alpha; super.init(sources: [source]) }
  public convenience init(source: MPSNNImageNode) { self.init(source: source, alpha: 1) }
  override func step(_ d: any MTLDevice) -> Step {
    let k = MPSNNGramMatrixCalculation(device: d, alpha: alpha), ask = propertyCallBack; k.label = label
    return { b, s, a, _ in
      let to = a.image(for: b, imageDescriptor: k.destinationImageDescriptor(sourceImages: s, sourceStates: nil), kernel: k)
      if let ask { k.alpha = ask.alpha(forSourceImage: s[0], destinationImage: to) }; k.encode(commandBuffer: b, sourceImage: s[0], destinationImage: to); return to
    }
  }
}
/// Only training leaves numbers out, so a network that is used passes everything on.
public final class MPSCNNDropoutNode: MPSNNFilterNode {
  public let keepProbability: Float, seed: Int, maskStrideInPixels: MTLSize
  public init(source: MPSNNImageNode, keepProbability: Float, seed: Int, maskStrideInPixels: MTLSize) { self.keepProbability = keepProbability; self.seed = seed; self.maskStrideInPixels = maskStrideInPixels; super.init(sources: [source]) }
  public convenience init(source: MPSNNImageNode, keepProbability: Float) { self.init(source: source, keepProbability: keepProbability, seed: Int(UInt32.random(in: 0...(.max))), maskStrideInPixels: MTLSize(width: 1, height: 1, depth: 1)) }
  public convenience init(source: MPSNNImageNode) { self.init(source: source, keepProbability: 0.5) }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSNNSlice(device: d)) }
}
public final class MPSCNNGroupNormalizationNode: MPSNNFilterNode {
  let data: any MPSCNNGroupNormalizationDataSource
  public init(source: MPSNNImageNode, dataSource: any MPSCNNGroupNormalizationDataSource) { data = dataSource; super.init(sources: [source]) }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNGroupNormalization(device: d, dataSource: data)) }
}
public final class MPSCNNSpatialNormalizationNode: MPSCNNNormalizationNode {
  public var kernelWidth: Int, kernelHeight: Int
  public init(source: MPSNNImageNode, kernelSize: Int) { kernelWidth = kernelSize; kernelHeight = kernelSize; super.init(source: source) }
  override public convenience init(source: MPSNNImageNode) { self.init(source: source, kernelSize: 3) }
  override func step(_ d: any MTLDevice) -> Step { let k = MPSCNNSpatialNormalization(device: d, kernelWidth: kernelWidth, kernelHeight: kernelHeight); (k.alpha, k.beta, k.delta) = (alpha, beta, delta); return kernel(k) }
}
public final class MPSCNNLocalContrastNormalizationNode: MPSCNNNormalizationNode {
  public var kernelWidth: Int, kernelHeight: Int, p0: Float = 1, pm: Float = 0, ps: Float = 1
  public init(source: MPSNNImageNode, kernelSize: Int) { kernelWidth = kernelSize; kernelHeight = kernelSize; super.init(source: source); (alpha, beta, delta) = (1, 0.5, 1 / 1024) }
  override public convenience init(source: MPSNNImageNode) { self.init(source: source, kernelSize: 3) }
  override func step(_ d: any MTLDevice) -> Step { let k = MPSCNNLocalContrastNormalization(device: d, kernelWidth: kernelWidth, kernelHeight: kernelHeight); (k.alpha, k.beta, k.delta, k.p0, k.pm, k.ps) = (alpha, beta, delta, p0, pm, ps); return kernel(k) }
}
public final class MPSCNNDilatedPoolingMaxNode: MPSNNFilterNode {
  public let dilationRateX: Int, dilationRateY: Int
  let size: (Int, Int, Int, Int)
  public init(source: MPSNNImageNode, kernelWidth: Int, kernelHeight: Int, strideInPixelsX: Int, strideInPixelsY: Int, dilationRateX: Int, dilationRateY: Int) { self.dilationRateX = dilationRateX; self.dilationRateY = dilationRateY; size = (kernelWidth, kernelHeight, strideInPixelsX, strideInPixelsY); super.init(sources: [source]) }
  public convenience init(source: MPSNNImageNode, filterSize n: Int, stride: Int, dilationRate r: Int) { self.init(source: source, kernelWidth: n, kernelHeight: n, strideInPixelsX: stride, strideInPixelsY: stride, dilationRateX: r, dilationRateY: r) }
  public convenience init(source: MPSNNImageNode, filterSize n: Int) { self.init(source: source, filterSize: n, stride: n, dilationRate: n) }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNDilatedPoolingMax(device: d, kernelWidth: size.0, kernelHeight: size.1, dilationRateX: dilationRateX, dilationRateY: dilationRateY, strideInPixelsX: size.2, strideInPixelsY: size.3)) }
}
public final class MPSCNNNeuronExponentialNode: MPSCNNNeuronNode { public init(source: MPSNNImageNode, a: Float = 1, b: Float = 0, c: Float = -1) { super.init(source: source, descriptor: .init(.exponential, a, b, c)) } }
public final class MPSCNNNeuronLogarithmNode: MPSCNNNeuronNode { public init(source: MPSNNImageNode, a: Float = 1, b: Float = 0, c: Float = -1) { super.init(source: source, descriptor: .init(.logarithm, a, b, c)) } }
public final class MPSCNNNeuronPowerNode: MPSCNNNeuronNode { public init(source: MPSNNImageNode, a: Float = 1, b: Float = 0, c: Float = 1) { super.init(source: source, descriptor: .init(.power, a, b, c)) } }
public final class MPSCNNNeuronGeLUNode: MPSCNNNeuronNode { public init(source: MPSNNImageNode) { super.init(source: source, descriptor: .init(.geLU)) } }
public final class MPSCNNNeuronExponential: MPSCNNNeuron { public init(device: any MTLDevice, a: Float, b: Float, c: Float) { super.init(device: device, neuronDescriptor: .init(.exponential, a, b, c)) } }
public final class MPSCNNNeuronLogarithm: MPSCNNNeuron { public init(device: any MTLDevice, a: Float, b: Float, c: Float) { super.init(device: device, neuronDescriptor: .init(.logarithm, a, b, c)) } }
public final class MPSCNNNeuronPower: MPSCNNNeuron { public init(device: any MTLDevice, a: Float, b: Float, c: Float) { super.init(device: device, neuronDescriptor: .init(.power, a, b, c)) } }
