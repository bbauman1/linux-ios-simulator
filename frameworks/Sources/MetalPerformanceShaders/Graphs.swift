import Foundation
import Metal

// A whole network, described by nodes and run in one call

public protocol MPSHandle: NSObjectProtocol { func label() -> String? }
extension MPSHandle { public func label() -> String? { nil } }
open class MPSNNImageNode: NSObject {
  open var handle: (any MPSHandle)?, format = MPSImageFeatureChannelFormat.float16, imageAllocator: any MPSImageAllocator = MPSTemporaryImage.defaultAllocator(), exportFromGraph = false, synchronizeResource = false, stopGradient = false
  /// Keeps the filter that makes this image, as long as someone holds the image.
  var maker: MPSNNFilterNode?
  public init(handle: (any MPSHandle)?) { self.handle = handle }
  open class func exportedNode(with handle: (any MPSHandle)?) -> MPSNNImageNode { let n = MPSNNImageNode(handle: handle); n.exportFromGraph = true; return n }
}
open class MPSNNFilterNode: NSObject {
  open var label: String?, paddingPolicy: any MPSNNPadding = MPSNNDefaultPadding(method: .sizeSame)
  let sources: [MPSNNImageNode]
  private weak var made: MPSNNImageNode?
  init(sources: [MPSNNImageNode]) { self.sources = sources }
  open var resultImage: MPSNNImageNode { if let made { return made }; let n = MPSNNImageNode(handle: nil); n.maker = self; made = n; return n }
  /// What runs, with the node's settings
  func step(_ device: any MTLDevice) -> Step { fatalError() }
  func kernel(_ k: MPSCNNKernel) -> Step { k.padding = paddingPolicy; k.label = label; return { b, s, a, _ in k.destinationImageAllocator = a; return k.encode(commandBuffer: b, sourceImage: s[0]) } }
}
typealias Step = (any MTLCommandBuffer, [MPSImage], any MPSImageAllocator, MPSImageFeatureChannelFormat) -> MPSImage

open class MPSCNNConvolutionNode: MPSNNFilterNode {
  let weights: any MPSCNNConvolutionDataSource
  open var accumulatorPrecision = MPSNNConvolutionAccumulatorPrecisionOption.float
  public init(source: MPSNNImageNode, weights: any MPSCNNConvolutionDataSource) { self.weights = weights; super.init(sources: [source]) }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNConvolution(device: d, weights: weights)) }
}
public final class MPSCNNConvolutionTransposeNode: MPSCNNConvolutionNode {
  public init(source: MPSNNImageNode, convolutionGradientState: MPSCNNConvolutionGradientStateNode?, weights: any MPSCNNConvolutionDataSource) { super.init(source: source, weights: weights) }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNConvolutionTranspose(device: d, weights: weights)) }
}
public final class MPSCNNConvolutionGradientStateNode: NSObject { override init() {} }
public final class MPSCNNFullyConnectedNode: MPSCNNConvolutionNode {
  override public init(source: MPSNNImageNode, weights: any MPSCNNConvolutionDataSource) { super.init(source: source, weights: weights); paddingPolicy = MPSNNDefaultPadding(method: .validOnly) }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNFullyConnected(device: d, weights: weights)) }
}
open class MPSCNNPoolingNode: MPSNNFilterNode {
  public let kernelWidth: Int, kernelHeight: Int, strideInPixelsX: Int, strideInPixelsY: Int
  public init(source: MPSNNImageNode, kernelWidth: Int, kernelHeight: Int, strideInPixelsX: Int, strideInPixelsY: Int) { self.kernelWidth = kernelWidth; self.kernelHeight = kernelHeight; self.strideInPixelsX = strideInPixelsX; self.strideInPixelsY = strideInPixelsY; super.init(sources: [source]) }
  public convenience init(source: MPSNNImageNode, filterSize n: Int, stride: Int) { self.init(source: source, kernelWidth: n, kernelHeight: n, strideInPixelsX: stride, strideInPixelsY: stride) }
  public convenience init(source: MPSNNImageNode, filterSize n: Int) { self.init(source: source, filterSize: n, stride: n) }
}
public final class MPSCNNPoolingMaxNode: MPSCNNPoolingNode { override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNPoolingMax(device: d, kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInPixelsX: strideInPixelsX, strideInPixelsY: strideInPixelsY)) } }
public final class MPSCNNPoolingAverageNode: MPSCNNPoolingNode { override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNPoolingAverage(device: d, kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInPixelsX: strideInPixelsX, strideInPixelsY: strideInPixelsY)) } }
public final class MPSCNNPoolingL2NormNode: MPSCNNPoolingNode { override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNPoolingL2Norm(device: d, kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInPixelsX: strideInPixelsX, strideInPixelsY: strideInPixelsY)) } }

open class MPSCNNNeuronNode: MPSNNFilterNode {
  let descriptor: MPSNNNeuronDescriptor
  open var a: Float { descriptor.a }
  open var b: Float { descriptor.b }
  open var c: Float { descriptor.c }
  public init(source: MPSNNImageNode, descriptor: MPSNNNeuronDescriptor) { self.descriptor = descriptor; super.init(sources: [source]) }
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

public final class MPSCNNSoftMaxNode: MPSNNFilterNode { public init(source: MPSNNImageNode) { super.init(sources: [source]) }; override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNSoftMax(device: d)) } }
public final class MPSCNNLogSoftMaxNode: MPSNNFilterNode { public init(source: MPSNNImageNode) { super.init(sources: [source]) }; override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNLogSoftMax(device: d)) } }
public final class MPSCNNBatchNormalizationNode: MPSNNFilterNode {
  let data: any MPSCNNBatchNormalizationDataSource
  public init(source: MPSNNImageNode, dataSource: any MPSCNNBatchNormalizationDataSource) { data = dataSource; super.init(sources: [source]) }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNBatchNormalization(device: d, dataSource: data)) }
}
public final class MPSCNNInstanceNormalizationNode: MPSNNFilterNode {
  let data: any MPSCNNInstanceNormalizationDataSource
  public init(source: MPSNNImageNode, dataSource: any MPSCNNInstanceNormalizationDataSource) { data = dataSource; super.init(sources: [source]) }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNInstanceNormalization(device: d, dataSource: data)) }
}
open class MPSCNNNormalizationNode: MPSNNFilterNode { open var alpha: Float = 1, beta: Float = 5, delta: Float = 1; public init(source: MPSNNImageNode) { super.init(sources: [source]) } }
public final class MPSCNNCrossChannelNormalizationNode: MPSCNNNormalizationNode {
  public var kernelSizeInFeatureChannels = 5
  override public init(source: MPSNNImageNode) { super.init(source: source) }
  public init(source: MPSNNImageNode, kernelSize: Int) { super.init(source: source); kernelSizeInFeatureChannels = kernelSize }
  override func step(_ d: any MTLDevice) -> Step { let k = MPSCNNCrossChannelNormalization(device: d, kernelSize: kernelSizeInFeatureChannels); (k.alpha, k.beta, k.delta) = (alpha, beta, delta); return kernel(k) }
}
public final class MPSCNNUpsamplingNearestNode: MPSNNFilterNode {
  public let scaleFactorX: Double, scaleFactorY: Double
  public init(source: MPSNNImageNode, integerScaleFactorX x: Int, integerScaleFactorY y: Int) { scaleFactorX = Double(x); scaleFactorY = Double(y); super.init(sources: [source]) }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNUpsamplingNearest(device: d, integerScaleFactorX: Int(scaleFactorX), integerScaleFactorY: Int(scaleFactorY))) }
}
public final class MPSCNNUpsamplingBilinearNode: MPSNNFilterNode {
  public let scaleFactorX: Double, scaleFactorY: Double, alignCorners: Bool
  public init(source: MPSNNImageNode, integerScaleFactorX x: Int, integerScaleFactorY y: Int, alignCorners: Bool = false) { scaleFactorX = Double(x); scaleFactorY = Double(y); self.alignCorners = alignCorners; super.init(sources: [source]) }
  override func step(_ d: any MTLDevice) -> Step { kernel(MPSCNNUpsamplingBilinear(device: d, integerScaleFactorX: Int(scaleFactorX), integerScaleFactorY: Int(scaleFactorY), alignCorners: alignCorners)) }
}
/// Puts the channels of its sources behind each other.
public final class MPSNNConcatenationNode: MPSNNFilterNode {
  override public init(sources: [MPSNNImageNode]) { super.init(sources: sources) }
  override func step(_ d: any MTLDevice) -> Step {
    { b, s, a, format in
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
}
open class MPSNNBinaryArithmeticNode: MPSNNFilterNode {
  open var primaryScale: Float = 1, secondaryScale: Float = 1, bias: Float = 0, minimumValue = -Float.greatestFiniteMagnitude, maximumValue = Float.greatestFiniteMagnitude
  open var primaryStrideInPixelsX = 1, primaryStrideInPixelsY = 1, primaryStrideInFeatureChannels = 1, secondaryStrideInPixelsX = 1, secondaryStrideInPixelsY = 1, secondaryStrideInFeatureChannels = 1
  override public init(sources: [MPSNNImageNode]) { super.init(sources: sources) }
  public init(leftSource: MPSNNImageNode, rightSource: MPSNNImageNode) { super.init(sources: [leftSource, rightSource]) }
  func make(_ d: any MTLDevice) -> MPSCNNArithmetic { fatalError() }
  override func step(_ d: any MTLDevice) -> Step {
    let k = make(d); (k.primaryScale, k.secondaryScale, k.bias, k.minimumValue, k.maximumValue) = (primaryScale, secondaryScale, bias, minimumValue, maximumValue)
    (k.primaryStrideInPixelsX, k.primaryStrideInPixelsY, k.primaryStrideInFeatureChannels) = (primaryStrideInPixelsX, primaryStrideInPixelsY, primaryStrideInFeatureChannels); (k.secondaryStrideInPixelsX, k.secondaryStrideInPixelsY, k.secondaryStrideInFeatureChannels) = (secondaryStrideInPixelsX, secondaryStrideInPixelsY, secondaryStrideInFeatureChannels)
    k.padding = paddingPolicy; k.label = label
    return { b, s, a, _ in k.destinationImageAllocator = a; return s.dropFirst().reduce(s[0]) { k.encode(commandBuffer: b, primaryImage: $0, secondaryImage: $1) } }
  }
}
public final class MPSNNAdditionNode: MPSNNBinaryArithmeticNode { override func make(_ d: any MTLDevice) -> MPSCNNArithmetic { MPSCNNAdd(device: d) } }
public final class MPSNNSubtractionNode: MPSNNBinaryArithmeticNode { override func make(_ d: any MTLDevice) -> MPSCNNArithmetic { MPSCNNSubtract(device: d) } }
public final class MPSNNMultiplicationNode: MPSNNBinaryArithmeticNode { override func make(_ d: any MTLDevice) -> MPSCNNArithmetic { MPSCNNMultiply(device: d) } }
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
    return { b, s, a, format in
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
  private struct Part { var filter: MPSNNFilterNode, step: Step, result: ObjectIdentifier, uses: [ObjectIdentifier] }
  private var parts: [Part] = [], inputs: [MPSNNImageNode] = [], results: [MPSNNImageNode], exported: [MPSNNImageNode] = []
  open var destinationImageAllocator: any MPSImageAllocator = MPSImage.defaultAllocator(), format = MPSImageFeatureChannelFormat.float16, outputStateIsTemporary = false
  public let resultImageIsNeeded: Bool
  open var sourceImageHandles: [any MPSHandle] { inputs.compactMap(\.handle) }
  open var sourceStateHandles: [any MPSHandle]? { nil }
  open var resultStateHandles: [any MPSHandle]? { nil }
  open var intermediateImageHandles: [any MPSHandle]? { exported.compactMap(\.handle) }
  open var resultHandle: (any MPSHandle)? { results[0].handle }

  public init?(device: any MTLDevice, resultImages: [MPSNNImageNode], resultsAreNeeded: UnsafeMutablePointer<ObjCBool>?) {
    guard !resultImages.isEmpty else { return nil }
    results = resultImages; resultImageIsNeeded = resultsAreNeeded.map { $0[0].boolValue } ?? true; super.init(device: device)
    var seen: Set<ObjectIdentifier> = []; for r in resultImages { visit(r, &seen) }
  }
  public convenience init?(device: any MTLDevice, resultImage: MPSNNImageNode, resultImageIsNeeded: Bool) { var need = ObjCBool(resultImageIsNeeded); self.init(device: device, resultImages: [resultImage], resultsAreNeeded: &need) }
  public convenience init?(device: any MTLDevice, resultImage: MPSNNImageNode) { self.init(device: device, resultImage: resultImage, resultImageIsNeeded: true) }
  /// Filters in the order in which they can run, and inputs in the order in which they are first used
  private func visit(_ n: MPSNNImageNode, _ seen: inout Set<ObjectIdentifier>) {
    guard seen.insert(ObjectIdentifier(n)).inserted else { return }
    guard let f = n.maker else { inputs.append(n); return }
    for s in f.sources { visit(s, &seen) }
    parts.append(Part(filter: f, step: f.step(device), result: ObjectIdentifier(n), uses: f.sources.map { ObjectIdentifier($0) })); if n.exportFromGraph { exported.append(n) }
  }
  open func reloadFromDataSources() { for i in parts.indices { parts[i].step = parts[i].filter.step(device) } }
  open func readCountForSourceImage(at i: Int) -> Int { inputs.indices.contains(i) ? parts.reduce(0) { $0 + $1.uses.filter { $0 == ObjectIdentifier(inputs[i]) }.count } : 0 }
  open func encode(to b: any MTLCommandBuffer, sourceImages: [MPSImage]) -> MPSImage? { encode(to: b, sourceImages: sourceImages, sourceStates: nil, intermediateImages: nil, destinationStates: nil) }
  open func encode(to b: any MTLCommandBuffer, sourceImages: [MPSImage], sourceStates: [MPSState]?, intermediateImages: NSMutableArray?, destinationStates: NSMutableArray?) -> MPSImage? {
    precondition(sourceImages.count >= inputs.count, "MPSNNGraph: it needs \(inputs.count) images")
    var have = Dictionary(uniqueKeysWithValues: zip(inputs.map { ObjectIdentifier($0) }, sourceImages)); let last = ObjectIdentifier(results[0]), images = Dictionary(uniqueKeysWithValues: (exported + results).map { (ObjectIdentifier($0), $0) })
    for p in parts {
      let node = images[p.result], made = p.step(b, p.uses.map { have[$0]! }, p.result == last ? destinationImageAllocator : node?.imageAllocator ?? MPSTemporaryImage.defaultAllocator(), format); have[p.result] = made
      if node?.exportFromGraph == true { intermediateImages?.add(made) }
    }
    return resultImageIsNeeded ? have[last] : nil
  }
  open func encodeBatch(to b: any MTLCommandBuffer, sourceImages: [[MPSImage]], sourceStates: [[MPSState]]?) -> [MPSImage]? {
    guard let count = sourceImages.first?.count else { return nil }
    return (0..<count).compactMap { i in encode(to: b, sourceImages: sourceImages.map { $0[i] }) }
  }
  /// Runs the network on a queue of its own.
  @discardableResult open func executeAsync(withSourceImages s: [MPSImage], completionHandler h: @escaping MPSNNGraphCompletionHandler) -> MPSImage {
    let b = device.makeCommandQueue()!.makeCommandBuffer()!, made = encode(to: b, sourceImages: s) ?? s[0]; nonisolated(unsafe) let result = made
    b.addCompletedHandler { h($0.error == nil ? result : nil, $0.error) }; b.commit(); return made
  }
}
