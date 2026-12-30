import Foundation
import Metal

// The layers of a network. Training.swift has the way back.

/// What a layer knows when it runs. `x` and `y` are the place in the source that belongs to the first pixel of the result.
struct Frame: Sendable {
  var x = 0, y = 0, width = 0, height = 0, stepX = 1, stepY = 1, windowX = 1, windowY = 1, spreadX = 1, spreadY = 1, edge = MPSImageEdgeMode.zero, wholeWidth = 0, wholeHeight = 0
  /// Where the window of a pixel starts
  func left(_ i: Int) -> Int { x + i * stepX - ((windowX - 1) * spreadX + 1) / 2 }
  func top(_ i: Int) -> Int { y + i * stepY - ((windowY - 1) * spreadY + 1) / 2 }
}
typealias Layer = @Sendable (Tensor, Frame) -> Tensor

open class MPSCNNKernel: MPSKernel {
  open var offset = MPSOffset(), clipRect = MPSRectNoClip, edgeMode = MPSImageEdgeMode.zero, destinationFeatureChannelOffset = 0, sourceFeatureChannelOffset = 0, sourceFeatureChannelMaxCount = Int.max
  open var padding: any MPSNNPadding = MPSNNDefaultPadding(method: .sizeSame), destinationImageAllocator: any MPSImageAllocator = MPSTemporaryImage.defaultAllocator()
  open internal(set) var kernelWidth = 1, kernelHeight = 1, strideInPixelsX = 1, strideInPixelsY = 1, dilationRateX = 1, dilationRateY = 1
  open var isBackwards: Bool { false }
  open var isStateModified: Bool { false }
  /// The layer with today's settings
  var layer: Layer { { s, _ in s } }
  func resultChannels(_ source: Int) -> Int { source }
  /// A layer that makes its picture larger
  var growth: (Int, Int) { (1, 1) }

  open func destinationImageDescriptor(sourceImages all: [MPSImage], sourceStates: [MPSState]?) -> MPSImageDescriptor {
    let s = all[0], m = padding.paddingMethod(), step = (strideInPixelsX, strideInPixelsY), window = ((kernelWidth - 1) * dilationRateX + 1, (kernelHeight - 1) * dilationRateY + 1)
    func size(_ n: Int, _ step: Int, _ k: Int) -> Int {
      if m.contains(.sizeFull) { return (n + k - 2) / step + 1 }
      return m.contains(.sizeSame) ? (n + step - 1) / step : max(0, n - k) / step + 1
    }
    // A layer that makes its picture larger does so after its windows.
    let across = size(s.width, step.0, window.0), down = size(s.height, step.1, window.1), w = across * growth.0, h = down * growth.1
    do {
      func start(_ n: Int, _ out: Int, _ step: Int, _ k: Int, extraFirst: Bool) -> Int {
        let missing = (out - 1) * step + k - n, before = m.contains(.alignTopLeft) ? 0 : m.contains(.alignBottomRight) ? missing : Int((Double(missing) / 2).rounded(extraFirst ? .up : .down))
        return k / 2 - before
      }
      let rest = m.rawValue >> 2 & 3
      offset = MPSOffset(x: start(s.width, across, step.0, window.0, extraFirst: rest & 1 == 0), y: start(s.height, down, step.1, window.1, extraFirst: rest & 2 == 0), z: 0)
    }
    if m.contains(.excludeEdges) { edgeMode = .clamp }
    let format = s.featureChannelFormat == .none ? .float16 : s.featureChannelFormat, d = MPSImageDescriptor(channelFormat: format, width: w, height: h, featureChannels: resultChannels(min(sourceFeatureChannelMaxCount, s.featureChannels - sourceFeatureChannelOffset)), numberOfImages: s.numberOfImages, usage: [.shaderRead, .shaderWrite])
    return m.contains(.custom) || type(of: padding) != MPSNNDefaultPadding.self ? padding.destinationImageDescriptor(forSourceImages: all, sourceStates: sourceStates, for: self, suggestedDescriptor: d) : d
  }
  /// Makes the image for the result, and moves `offset` to where the padding wants it.
  open func encode(commandBuffer b: any MTLCommandBuffer, sourceImage s: MPSImage) -> MPSImage {
    let to = destinationImageAllocator.image(for: b, imageDescriptor: destinationImageDescriptor(sourceImages: [s], sourceStates: nil), kernel: self)
    encode(commandBuffer: b, sourceImage: s, destinationImage: to); return to
  }
  open func encode(commandBuffer b: any MTLCommandBuffer, sourceImage s: MPSImage, destinationImage d: MPSImage) {
    let x = max(0, clipRect.origin.x), y = max(0, clipRect.origin.y), w = min(clipRect.size.width, d.width - x), h = min(clipRect.size.height, d.height - y), first = clipRect.origin.z; guard w > 0, h > 0 else { return }
    let count = min(clipRect.size.depth, d.numberOfImages - first, s.numberOfImages - offset.z), z = offset.z, to = destinationFeatureChannelOffset, from = sourceFeatureChannelOffset, most = min(sourceFeatureChannelMaxCount, s.featureChannels - from)
    let frame = frame(d), layer = layer
    nonisolated(unsafe) let source = s, result = d
    _simRun(b) { for i in 0..<max(0, count) { layer(Tensor(source, z + i).channels(from, most), frame).write(result, first + i, x, y, to) } }
  }
  func frame(_ d: MPSImage) -> Frame {
    Frame(x: offset.x, y: offset.y, width: min(clipRect.size.width, d.width - max(0, clipRect.origin.x)), height: min(clipRect.size.height, d.height - max(0, clipRect.origin.y)), stepX: strideInPixelsX, stepY: strideInPixelsY, windowX: kernelWidth, windowY: kernelHeight, spreadX: dilationRateX, spreadY: dilationRateY, edge: edgeMode, wholeWidth: d.width, wholeHeight: d.height)
  }
  /// What the way back needs to know about a run: where the result lay in the source, and how large the source was
  open func resultState(sourceImage s: MPSImage, sourceStates: [MPSState]?, destinationImage d: MPSImage) -> MPSState? { let t = newState(); note(t, s, d); return t }
  open func resultStateBatch(sourceImage s: [MPSImage], sourceStates: [[MPSState]]?, destinationImage d: [MPSImage]) -> [MPSState]? { stateBatch(s, sourceStates, d) }
  open func temporaryResultState(commandBuffer: any MTLCommandBuffer, sourceImage s: MPSImage, sourceStates: [MPSState]?, destinationImage d: MPSImage) -> MPSState? { let t = resultState(sourceImage: s, sourceStates: sourceStates, destinationImage: d); t?.isTemporary = true; return t }
  open func temporaryResultStateBatch(commandBuffer: any MTLCommandBuffer, sourceImage s: [MPSImage], sourceStates: [[MPSState]]?, destinationImage d: [MPSImage]) -> [MPSState]? { let t = stateBatch(s, sourceStates, d); t?.forEach { $0.isTemporary = true }; return t }
  open func isResultStateReusedAcrossBatch() -> Bool { false }
  open func appendBatchBarrier() -> Bool { false }
  open func encodingStorageSize(sourceImage: MPSImage, sourceStates: [MPSState]?, destinationImage: MPSImage?) -> Int { 0 }
  open func batchEncodingStorageSize(sourceImage: [MPSImage], sourceStates: [[MPSState]]?, destinationImage: [MPSImage]?) -> Int { 0 }
  func newState() -> MPSNNGradientState { MPSNNGradientState(resources: nil) }
  func note(_ t: MPSNNGradientState, _ s: MPSImage, _ d: MPSImage) { t.frame = frame(d); t.source = (s.width, s.height, s.featureChannels); t.images = [s] }
  final func stateBatch(_ s: [MPSImage], _ from: [[MPSState]]?, _ d: [MPSImage]) -> [MPSState]? {
    if isResultStateReusedAcrossBatch(), let s0 = s.first, let d0 = d.first { return resultState(sourceImage: s0, sourceStates: from?.compactMap(\.first), destinationImage: d0).map { t in s.map { _ in t } } }
    let all = zip(s, d).enumerated().compactMap { i, p in resultState(sourceImage: p.0, sourceStates: from?.compactMap { $0.indices.contains(i) ? $0[i] : nil }, destinationImage: p.1) }; return all.isEmpty ? nil : all
  }
  open func encode(commandBuffer b: any MTLCommandBuffer, sourceImage s: MPSImage, destinationState t: MPSState, destinationImage d: MPSImage) { encode(commandBuffer: b, sourceImage: s, destinationImage: d); if let t = t as? MPSNNGradientState { note(t, s, d) } }
  open func encode(commandBuffer b: any MTLCommandBuffer, sourceImage s: MPSImage, destinationState out: UnsafeMutablePointer<MPSState?>, destinationStateIsTemporary temporary: Bool) -> MPSImage { let d = encode(commandBuffer: b, sourceImage: s); out.pointee = resultState(sourceImage: s, sourceStates: nil, destinationImage: d); out.pointee?.isTemporary = temporary; return d }
  open func encodeBatch(commandBuffer b: any MTLCommandBuffer, sourceImages s: [MPSImage], destinationStates t: [MPSState]?, destinationImages d: [MPSImage]) { for i in s.indices { if let t { encode(commandBuffer: b, sourceImage: s[i], destinationState: t[i], destinationImage: d[i]) } else { encode(commandBuffer: b, sourceImage: s[i], destinationImage: d[i]) } } }
  open func encodeBatch(commandBuffer b: any MTLCommandBuffer, sourceImages s: [MPSImage], destinationStates out: UnsafeMutablePointer<NSArray?>, destinationStateIsTemporary temporary: Bool) -> [MPSImage] {
    let d = encodeBatch(commandBuffer: b, sourceImages: s), t = resultStateBatch(sourceImage: s, sourceStates: nil, destinationImage: d); t?.forEach { $0.isTemporary = temporary }; out.pointee = t.map { NSArray(array: $0) }; return d
  }
  open func encodeBatch(commandBuffer b: any MTLCommandBuffer, sourceImages: [MPSImage]) -> [MPSImage] { sourceImages.map { encode(commandBuffer: b, sourceImage: $0) } }
  open func encodeBatch(commandBuffer b: any MTLCommandBuffer, sourceImages: [MPSImage], destinationImages: [MPSImage]) { for (s, d) in zip(sourceImages, destinationImages) { encode(commandBuffer: b, sourceImage: s, destinationImage: d) } }
}
extension Tensor {
  func channels(_ from: Int, _ count: Int) -> Tensor {
    if from == 0, count == channels { return self }
    return Tensor(width, height, count) { y, to in for x in 0..<width { for c in 0..<count { to[x * count + c] = self[x, y, from + c] } } }
  }
  func map(_ f: @Sendable (Float, _ channel: Int) -> Float) -> Tensor {
    data.withUnsafeBufferPointer { nonisolated(unsafe) let p = $0; return Tensor(width, height, channels) { y, to in for x in 0..<width { for c in 0..<channels { to[x * channels + c] = f(p[(y * width + x) * channels + c], c) } } } }
  }
}
/// A layer that looks at one pixel at a time: `offset` moves the picture.
func moved(_ s: Tensor, _ f: Frame) -> Tensor {
  if f.x == 0, f.y == 0, f.stepX == 1, f.stepY == 1, s.width == f.width, s.height == f.height { return s }
  return Tensor(f.width, f.height, s.channels) { y, to in
    for x in 0..<f.width {
      var u = f.x + x * f.stepX, v = f.y + y * f.stepY
      if u < 0 || v < 0 || u >= s.width || v >= s.height { if f.edge == .zero || f.edge == .constant { continue }; u = place(u, s.width, f.edge); v = place(v, s.height, f.edge) }
      for c in 0..<s.channels { to[x * s.channels + c] = s[u, v, c] }
    }
  }
}

// MARK: Neurons

public enum MPSCNNNeuronType: Int32, Sendable { case none, reLU, linear, sigmoid, hardSigmoid, tanH, absolute, softPlus, softSign, ELU, pReLU, reLUN, power, exponential, logarithm, geLU, count }
open class MPSNNNeuronDescriptor: NSObject, NSCopying {
  open var neuronType: MPSCNNNeuronType, a: Float, b: Float, c: Float, data: Data?
  init(_ t: MPSCNNNeuronType, _ a: Float = 0, _ b: Float = 0, _ c: Float = 0, _ d: Data? = nil) { neuronType = t; self.a = a; self.b = b; self.c = c; data = d }
  open class func cnnNeuronDescriptor(with t: MPSCNNNeuronType) -> MPSNNNeuronDescriptor { .init(t) }
  open class func cnnNeuronDescriptor(with t: MPSCNNNeuronType, a: Float) -> MPSNNNeuronDescriptor { .init(t, a) }
  open class func cnnNeuronDescriptor(with t: MPSCNNNeuronType, a: Float, b: Float) -> MPSNNNeuronDescriptor { .init(t, a, b) }
  open class func cnnNeuronDescriptor(with t: MPSCNNNeuronType, a: Float, b: Float, c: Float) -> MPSNNNeuronDescriptor { .init(t, a, b, c) }
  /// One Float for each channel
  open class func cnnNeuronPReLUDescriptor(with d: Data, noCopy: Bool) -> MPSNNNeuronDescriptor { .init(.pReLU, 0, 0, 0, d) }
  open func copy(with zone: NSZone? = nil) -> Any { MPSNNNeuronDescriptor(neuronType, a, b, c, data) }
  var function: @Sendable (Float, Int) -> Float {
    let a = a, b = b, c = c
    switch neuronType {
    case .none, .count: return { x, _ in x }
    case .reLU: return { x, _ in x >= 0 ? x : a * x }
    case .linear: return { x, _ in a * x + b }
    case .sigmoid: return { x, _ in 1 / (1 + exp(-x)) }
    case .hardSigmoid: return { x, _ in min(max(a * x + b, 0), 1) }
    case .tanH: return { x, _ in a * tanh(b * x) }
    case .absolute: return { x, _ in abs(x) }
    case .softPlus: return { x, _ in b * x > 60 ? a * b * x : a * log1p(exp(b * x)) }
    case .softSign: return { x, _ in x / (1 + abs(x)) }
    case .ELU: return { x, _ in x >= 0 ? x : a * expm1(x) }
    case .pReLU:
      let d = data ?? Data(), v = (0..<d.count / 4).map { i in d.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: i * 4, as: Float.self) } }
      return { x, k in x >= 0 || k >= v.count ? x : v[k] * x }
    case .reLUN: return { x, _ in min(x >= 0 ? x : a * x, b) }
    case .power: return { x, _ in pow(a * x + b, c) }
    case .exponential: return { x, _ in c > 0 && c != 1 ? pow(c, a * x + b) : exp(a * x + b) }
    case .logarithm: return { x, _ in c > 0 && c != 1 ? log(a * x + b) / log(c) : log(a * x + b) }
    case .geLU: return { x, _ in x * 0.5 * (1 + erf(x * Float(0.5).squareRoot())) }
    }
  }
}
open class MPSCNNNeuron: MPSCNNKernel {
  let descriptor: MPSNNNeuronDescriptor
  public init(device: any MTLDevice, neuronDescriptor d: MPSNNNeuronDescriptor) { descriptor = d.copy() as! MPSNNNeuronDescriptor; super.init(device: device) }
  open var neuronType: MPSCNNNeuronType { descriptor.neuronType }
  open var a: Float { descriptor.a }
  open var b: Float { descriptor.b }
  open var c: Float { descriptor.c }
  open var data: Data? { descriptor.data }
  override var layer: Layer { let f = descriptor.function; return { moved($0, $1).map(f) } }
}
public final class MPSCNNNeuronReLU: MPSCNNNeuron { public init(device: any MTLDevice, a: Float) { super.init(device: device, neuronDescriptor: .init(.reLU, a)) } }
public final class MPSCNNNeuronLinear: MPSCNNNeuron { public init(device: any MTLDevice, a: Float, b: Float) { super.init(device: device, neuronDescriptor: .init(.linear, a, b)) } }
public final class MPSCNNNeuronSigmoid: MPSCNNNeuron { public init(device: any MTLDevice) { super.init(device: device, neuronDescriptor: .init(.sigmoid)) } }
public final class MPSCNNNeuronHardSigmoid: MPSCNNNeuron { public init(device: any MTLDevice, a: Float, b: Float) { super.init(device: device, neuronDescriptor: .init(.hardSigmoid, a, b)) } }
public final class MPSCNNNeuronTanH: MPSCNNNeuron { public init(device: any MTLDevice, a: Float, b: Float) { super.init(device: device, neuronDescriptor: .init(.tanH, a, b)) } }
public final class MPSCNNNeuronAbsolute: MPSCNNNeuron { public init(device: any MTLDevice) { super.init(device: device, neuronDescriptor: .init(.absolute)) } }
public final class MPSCNNNeuronSoftPlus: MPSCNNNeuron { public init(device: any MTLDevice, a: Float, b: Float) { super.init(device: device, neuronDescriptor: .init(.softPlus, a, b)) } }
public final class MPSCNNNeuronSoftSign: MPSCNNNeuron { public init(device: any MTLDevice) { super.init(device: device, neuronDescriptor: .init(.softSign)) } }
public final class MPSCNNNeuronELU: MPSCNNNeuron { public init(device: any MTLDevice, a: Float) { super.init(device: device, neuronDescriptor: .init(.ELU, a)) } }
public final class MPSCNNNeuronReLUN: MPSCNNNeuron { public init(device: any MTLDevice, a: Float, b: Float) { super.init(device: device, neuronDescriptor: .init(.reLUN, a, b)) } }
public final class MPSCNNNeuronPReLU: MPSCNNNeuron { public init(device: any MTLDevice, a: UnsafePointer<Float>, count: Int) { super.init(device: device, neuronDescriptor: .init(.pReLU, 0, 0, 0, Data(bytes: a, count: count * 4))) } }

// MARK: Convolutions

public enum MPSCNNConvolutionFlags: UInt, Sendable { case none }
public enum MPSCNNConvolutionWeightsLayout: UInt32, Sendable { case OHWI }
public enum MPSCNNWeightsQuantizationType: UInt32, Sendable { case none, linear, lookupTable }
public enum MPSNNConvolutionAccumulatorPrecisionOption: UInt, Sendable { case half, float }
open class MPSCNNConvolutionDescriptor: NSObject, NSCopying {
  open var kernelWidth: Int, kernelHeight: Int, inputFeatureChannels: Int, outputFeatureChannels: Int, strideInPixelsX = 1, strideInPixelsY = 1, groups = 1, dilationRateX = 1, dilationRateY = 1
  open var fusedNeuronDescriptor = MPSNNNeuronDescriptor(.none)
  open var neuron: MPSCNNNeuron? { didSet { fusedNeuronDescriptor = neuron?.descriptor ?? .init(.none) } }
  var normal: (mean: [Float], variance: [Float], gamma: [Float]?, beta: [Float]?, epsilon: Float)?
  public required init(kernelWidth: Int, kernelHeight: Int, inputFeatureChannels: Int, outputFeatureChannels: Int) { self.kernelWidth = kernelWidth; self.kernelHeight = kernelHeight; self.inputFeatureChannels = inputFeatureChannels; self.outputFeatureChannels = outputFeatureChannels }
  public convenience init(kernelWidth: Int, kernelHeight: Int, inputFeatureChannels: Int, outputFeatureChannels: Int, neuronFilter: MPSCNNNeuron?) { self.init(kernelWidth: kernelWidth, kernelHeight: kernelHeight, inputFeatureChannels: inputFeatureChannels, outputFeatureChannels: outputFeatureChannels); neuron = neuronFilter; fusedNeuronDescriptor = neuronFilter?.descriptor ?? .init(.none) }
  open func neuronType() -> MPSCNNNeuronType { fusedNeuronDescriptor.neuronType }
  open func neuronParameterA() -> Float { fusedNeuronDescriptor.a }
  open func neuronParameterB() -> Float { fusedNeuronDescriptor.b }
  open func setNeuronType(_ t: MPSCNNNeuronType, parameterA: Float, parameterB: Float) { fusedNeuronDescriptor = .init(t, parameterA, parameterB) }
  open func setNeuronToPReLUWithParametersA(_ d: Data) { fusedNeuronDescriptor = .init(.pReLU, 0, 0, 0, d) }
  open func setBatchNormalizationParametersForInferenceWithMean(_ m: UnsafePointer<Float>?, variance v: UnsafePointer<Float>?, gamma: UnsafePointer<Float>?, beta: UnsafePointer<Float>?, epsilon: Float) {
    func all(_ p: UnsafePointer<Float>?) -> [Float]? { p.map { Array(UnsafeBufferPointer(start: $0, count: outputFeatureChannels)) } }
    normal = all(m).flatMap { m in all(v).map { (m, $0, all(gamma), all(beta), epsilon) } }
  }
  open func copy(with zone: NSZone? = nil) -> Any {
    let d = type(of: self).init(kernelWidth: kernelWidth, kernelHeight: kernelHeight, inputFeatureChannels: inputFeatureChannels, outputFeatureChannels: outputFeatureChannels)
    d.strideInPixelsX = strideInPixelsX; d.strideInPixelsY = strideInPixelsY; d.groups = groups; d.dilationRateX = dilationRateX; d.dilationRateY = dilationRateY; d.neuron = neuron; d.fusedNeuronDescriptor = fusedNeuronDescriptor; d.normal = normal; return d
  }
  /// How many groups the channels are really split into
  var split: Int { groups }
}
/// Its result's channels become blocks of pixels.
open class MPSCNNSubPixelConvolutionDescriptor: MPSCNNConvolutionDescriptor {
  open var subPixelScaleFactor = 1
  override open func copy(with zone: NSZone? = nil) -> Any { let d = super.copy(with: zone) as! MPSCNNSubPixelConvolutionDescriptor; d.subPixelScaleFactor = subPixelScaleFactor; return d }
}
/// Every channel has kernels of its own.
open class MPSCNNDepthWiseConvolutionDescriptor: MPSCNNConvolutionDescriptor {
  open var channelMultiplier: Int { outputFeatureChannels / inputFeatureChannels }
  override var split: Int { inputFeatureChannels }
}
public protocol MPSCNNConvolutionDataSource: NSCopying, NSObjectProtocol {
  func dataType() -> MPSDataType
  func descriptor() -> MPSCNNConvolutionDescriptor
  /// Ordered by result channel, row, column and source channel
  func weights() -> UnsafeMutableRawPointer
  func biasTerms() -> UnsafeMutablePointer<Float>?
  func load() -> Bool
  func purge()
  func label() -> String?
  func rangesForUInt8Kernel() -> UnsafeMutablePointer<SIMD2<Float>>
  func lookupTableForUInt8Kernel() -> UnsafeMutablePointer<Float>
  func weightsQuantizationType() -> MPSCNNWeightsQuantizationType
  func weightsLayout() -> MPSCNNConvolutionWeightsLayout
  func kernelWeightsDataType() -> MPSDataType
  func update(with gradientState: MPSCNNConvolutionGradientState, sourceState: MPSCNNConvolutionWeightsAndBiasesState) -> Bool
  func update(with commandBuffer: any MTLCommandBuffer, gradientState: MPSCNNConvolutionGradientState, sourceState: MPSCNNConvolutionWeightsAndBiasesState) -> MPSCNNConvolutionWeightsAndBiasesState?
}
extension MPSCNNConvolutionDataSource {
  public func update(with gradientState: MPSCNNConvolutionGradientState, sourceState: MPSCNNConvolutionWeightsAndBiasesState) -> Bool { false }
  public func update(with commandBuffer: any MTLCommandBuffer, gradientState: MPSCNNConvolutionGradientState, sourceState: MPSCNNConvolutionWeightsAndBiasesState) -> MPSCNNConvolutionWeightsAndBiasesState? { nil }
  public func rangesForUInt8Kernel() -> UnsafeMutablePointer<SIMD2<Float>> { fatalError("the weights are bytes, so \(Self.self) needs rangesForUInt8Kernel") }
  public func lookupTableForUInt8Kernel() -> UnsafeMutablePointer<Float> { fatalError("the weights are bytes, so \(Self.self) needs lookupTableForUInt8Kernel") }
  public func weightsQuantizationType() -> MPSCNNWeightsQuantizationType { dataType() == .uInt8 ? .linear : .none }
  public func weightsLayout() -> MPSCNNConvolutionWeightsLayout { .OHWI }
  public func kernelWeightsDataType() -> MPSDataType { dataType() }
}
/// The weights of a layer. A command buffer can change them, so a run reads them when it starts.
final class WeightBox: @unchecked Sendable { var now: Weights; init(_ w: Weights) { now = w } }
struct Weights: @unchecked Sendable {
  var kernel: [Float], bias: [Float]?
  init(_ p: UnsafePointer<Float>, _ b: UnsafePointer<Float>?, _ d: MPSCNNConvolutionDescriptor) {
    kernel = Array(UnsafeBufferPointer(start: p, count: Self.count(d))); bias = b.map { Array(UnsafeBufferPointer(start: $0, count: d.outputFeatureChannels)) }
  }
  static func count(_ d: MPSCNNConvolutionDescriptor) -> Int { d.outputFeatureChannels * d.kernelHeight * d.kernelWidth * (d.inputFeatureChannels / d.split) }
  init(_ s: any MPSCNNConvolutionDataSource, _ d: MPSCNNConvolutionDescriptor) {
    guard s.load() else { fatalError("the weights of \(s.label() ?? "\(type(of: s))") can't be loaded") }
    let p = UnsafeRawPointer(s.weights()), n = Self.count(d)
    switch s.dataType() {
    case .float16: kernel = (0..<n).map { Float(p.loadUnaligned(fromByteOffset: $0 * 2, as: Float16.self)) }
    case .uInt8:
      if s.weightsQuantizationType() == .lookupTable { let t = s.lookupTableForUInt8Kernel(); kernel = (0..<n).map { t[Int(p.load(fromByteOffset: $0, as: UInt8.self))] } }
      else { let r = s.rangesForUInt8Kernel(), each = n / d.outputFeatureChannels; kernel = (0..<n).map { let k = r[$0 / each]; return k.x + Float(p.load(fromByteOffset: $0, as: UInt8.self)) * (k.y - k.x) / 255 } }
    default: kernel = (0..<n).map { p.loadUnaligned(fromByteOffset: $0 * 4, as: Float.self) }
    }
    bias = s.biasTerms().map { Array(UnsafeBufferPointer(start: $0, count: d.outputFeatureChannels)) }; s.purge()
  }
}
@inline(__always) func dot(_ a: UnsafePointer<Float>, _ b: UnsafePointer<Float>, _ n: Int) -> Float { _simDot(a, b, n) }
open class MPSCNNConvolution: MPSCNNKernel {
  let descriptor: MPSCNNConvolutionDescriptor
  var weights: WeightBox
  public private(set) var dataSource: (any MPSCNNConvolutionDataSource)!
  open var accumulatorPrecisionOption = MPSNNConvolutionAccumulatorPrecisionOption.float
  open var inputFeatureChannels: Int { descriptor.inputFeatureChannels }
  open var outputFeatureChannels: Int { descriptor.outputFeatureChannels }
  open var groups: Int { descriptor.groups }
  open var subPixelScaleFactor: Int { (descriptor as? MPSCNNSubPixelConvolutionDescriptor)?.subPixelScaleFactor ?? 1 }
  open var channelMultiplier: Int { (descriptor as? MPSCNNDepthWiseConvolutionDescriptor)?.channelMultiplier ?? 0 }
  open var fusedNeuronDescriptor: MPSNNNeuronDescriptor? { descriptor.fusedNeuronDescriptor }
  open var neuron: MPSCNNNeuron? { descriptor.neuron }
  open var neuronType: MPSCNNNeuronType { descriptor.neuronType() }
  open var neuronParameterA: Float { descriptor.neuronParameterA() }
  open var neuronParameterB: Float { descriptor.neuronParameterB() }
  open var neuronParameterC: Float { descriptor.fusedNeuronDescriptor.c }

  public init(device: any MTLDevice, weights s: any MPSCNNConvolutionDataSource) { descriptor = s.descriptor().copy() as! MPSCNNConvolutionDescriptor; weights = WeightBox(Weights(s, descriptor)); dataSource = s; super.init(device: device); settle() }
  public init(device: any MTLDevice, convolutionDescriptor d: MPSCNNConvolutionDescriptor, kernelWeights: UnsafePointer<Float>, biasTerms: UnsafePointer<Float>?, flags: MPSCNNConvolutionFlags) { descriptor = d.copy() as! MPSCNNConvolutionDescriptor; weights = WeightBox(Weights(kernelWeights, biasTerms, descriptor)); super.init(device: device); settle() }
  func settle() { (kernelWidth, kernelHeight, strideInPixelsX, strideInPixelsY, dilationRateX, dilationRateY) = (descriptor.kernelWidth, descriptor.kernelHeight, descriptor.strideInPixelsX, descriptor.strideInPixelsY, descriptor.dilationRateX, descriptor.dilationRateY) }
  open func reloadWeightsAndBiasesFromDataSource() { if let dataSource { weights = WeightBox(Weights(dataSource, descriptor)) } }
  open func reloadWeightsAndBiases(with s: any MPSCNNConvolutionDataSource) { dataSource = s; weights = WeightBox(Weights(s, descriptor)) }
  open func reloadWeightsAndBiases(with b: any MTLCommandBuffer, state: MPSCNNConvolutionWeightsAndBiasesState) { state.load(b, weights, descriptor) }
  open func reloadWeightsAndBiases(with state: MPSCNNConvolutionWeightsAndBiasesState) { weights = WeightBox(weights.now); state.load(into: weights, descriptor) }
  open func exportWeightsAndBiases(with b: any MTLCommandBuffer, resultStateCanBeTemporary: Bool) -> MPSCNNConvolutionWeightsAndBiasesState { MPSCNNConvolutionWeightsAndBiasesState(b, weights, descriptor) }
  override open func isResultStateReusedAcrossBatch() -> Bool { true }
  override func newState() -> MPSNNGradientState { MPSCNNConvolutionGradientState(self) }
  override open func resultState(sourceImage s: MPSImage, sourceStates: [MPSState]?, destinationImage d: MPSImage) -> MPSCNNConvolutionGradientState? { super.resultState(sourceImage: s, sourceStates: sourceStates, destinationImage: d) as? MPSCNNConvolutionGradientState }
  override open func temporaryResultState(commandBuffer: any MTLCommandBuffer, sourceImage s: MPSImage, sourceStates: [MPSState]?, destinationImage d: MPSImage) -> MPSCNNConvolutionGradientState? { super.temporaryResultState(commandBuffer: commandBuffer, sourceImage: s, sourceStates: sourceStates, destinationImage: d) as? MPSCNNConvolutionGradientState }
  override func resultChannels(_ source: Int) -> Int { outputFeatureChannels / (subPixelScaleFactor * subPixelScaleFactor) }
  override var growth: (Int, Int) { (subPixelScaleFactor, subPixelScaleFactor) }

  override var layer: Layer { convolve(neuron: true) }
  final func convolve(neuron: Bool) -> Layer {
    let box = weights, out = outputFeatureChannels, split = descriptor.split, each = inputFeatureChannels / split, made = out / split, f = descriptor.neuronType() == .none || !neuron ? nil : descriptor.fusedNeuronDescriptor.function, block = subPixelScaleFactor
    nonisolated(unsafe) let normal = descriptor.normal
    return { s, frame in
      let w = box.now; var frame = frame; if block > 1 { frame.width = (frame.width + block - 1) / block; frame.height = (frame.height + block - 1) / block }
      let f0 = frame, n = f0.windowX * f0.windowY * each, all = s.channels
      let r = s.data.withUnsafeBufferPointer { from in w.kernel.withUnsafeBufferPointer { kernel in
        nonisolated(unsafe) let from = from, kernel = kernel
        return Tensor(f0.width, f0.height, out, cost: n) { y, to in
          withUnsafeTemporaryAllocation(of: Float.self, capacity: n) { window in
            let top = f0.top(y)
            for x in 0..<f0.width { let left = f0.left(x)
              for g in 0..<split {
                // The window's numbers in the order of the weights
                var at = 0
                for j in 0..<f0.windowY {
                  var v = top + j * f0.spreadY; let far = v < 0 || v >= s.height; if far, f0.edge != .zero, f0.edge != .constant { v = place(v, s.height, f0.edge) }
                  for i in 0..<f0.windowX {
                    var u = left + i * f0.spreadX
                    if far || u < 0 || u >= s.width { if f0.edge == .zero || f0.edge == .constant { for c in 0..<each { window[at + c] = 0 }; at += each; continue }; u = place(u, s.width, f0.edge) }
                    let p = from.baseAddress! + (v * s.width + u) * all + g * each; for c in 0..<each { window[at + c] = p[c] }; at += each
                  }
                }
                for o in g * made..<(g + 1) * made {
                  var v = dot(window.baseAddress!, kernel.baseAddress! + o * n, n); if let b = w.bias { v += b[o] }
                  if let m = normal { v = (v - m.mean[o]) / (m.variance[o] + m.epsilon).squareRoot() * (m.gamma?[o] ?? 1) + (m.beta?[o] ?? 0) }
                  to[x * out + o] = f.map { $0(v, o) } ?? v
                }
              }
            }
          }
        }
      } }
      guard block > 1 else { return r }
      let c = out / (block * block)
      return Tensor(f0.width * block, f0.height * block, c) { y, to in for x in 0..<f0.width * block { for k in 0..<c { to[x * c + k] = r[x / block, y / block, k * block * block + y % block * block + x % block] } } }
    }
  }
}
/// Its kernel is as large as the source, so its result is one pixel. It starts at the source's first pixel, whatever the offset's usual rule says.
open class MPSCNNFullyConnected: MPSCNNConvolution {
  override func settle() { super.settle(); offset = MPSOffset(x: kernelWidth / 2, y: kernelHeight / 2, z: 0); padding = MPSNNDefaultPadding(method: .validOnly) }
}

/// The way back of a convolution: every source pixel adds its kernel, times its value, to the result. The kernels lie as in MPSCNNConvolution, but turned by half a circle.
open class MPSCNNConvolutionTranspose: MPSCNNKernel {
  let descriptor: MPSCNNConvolutionDescriptor
  var weights: WeightBox
  public let dataSource: any MPSCNNConvolutionDataSource
  open var accumulatorPrecisionOption = MPSNNConvolutionAccumulatorPrecisionOption.float
  /// 0 puts the middle of the kernel, at (width - 1) / 2, on the source pixel. More moves the result to the left.
  open var kernelOffsetX = 0, kernelOffsetY = 0
  open var inputFeatureChannels: Int { descriptor.inputFeatureChannels }
  open var outputFeatureChannels: Int { descriptor.outputFeatureChannels }
  open var groups: Int { descriptor.groups }
  public init(device: any MTLDevice, weights s: any MPSCNNConvolutionDataSource) {
    descriptor = s.descriptor().copy() as! MPSCNNConvolutionDescriptor; weights = WeightBox(Weights(s, descriptor)); dataSource = s; super.init(device: device)
    (kernelWidth, kernelHeight, strideInPixelsX, strideInPixelsY, dilationRateX, dilationRateY) = (descriptor.kernelWidth, descriptor.kernelHeight, descriptor.strideInPixelsX, descriptor.strideInPixelsY, descriptor.dilationRateX, descriptor.dilationRateY)
  }
  open func reloadWeightsAndBiasesFromDataSource() { weights = WeightBox(Weights(dataSource, descriptor)) }
  open func reloadWeightsAndBiases(with b: any MTLCommandBuffer, state: MPSCNNConvolutionWeightsAndBiasesState) { state.load(b, weights, descriptor) }
  open func exportWeightsAndBiases(with b: any MTLCommandBuffer, resultStateCanBeTemporary: Bool) -> MPSCNNConvolutionWeightsAndBiasesState { MPSCNNConvolutionWeightsAndBiasesState(b, weights, descriptor) }
  override open func isResultStateReusedAcrossBatch() -> Bool { true }
  override func newState() -> MPSNNGradientState { MPSCNNConvolutionTransposeGradientState(self) }
  /// The offset inside a pixel goes with the state too.
  override func note(_ t: MPSNNGradientState, _ s: MPSImage, _ d: MPSImage) { super.note(t, s, d); t.shift = (kernelOffsetX, kernelOffsetY) }
  override func resultChannels(_ source: Int) -> Int { outputFeatureChannels }
  override open func destinationImageDescriptor(sourceImages all: [MPSImage], sourceStates: [MPSState]?) -> MPSImageDescriptor {
    let s = all[0], m = padding.paddingMethod()
    let across = (kernelWidth - 1) * dilationRateX + 1, down = (kernelHeight - 1) * dilationRateY + 1, same = m.contains(.sizeSame), full = m.contains(.sizeFull)
    func size(_ n: Int, _ step: Int, _ k: Int) -> Int { max(1, (n - 1) * step + (same ? 1 : full ? k : 2 - k)) }
    // How far the result moves to the left: whole source pixels go into the offset, the rest into the kernel's.
    func start(_ k: Int, _ step: Int) -> (Int, Int) { let all = same ? 0 : full ? -((k - 1) / 2) : k / 2, whole = all >= 0 ? all / step : -((step - 1 - all) / step); return (whole, all - whole * step) }
    let (x, moreX) = start(across, strideInPixelsX), (y, moreY) = start(down, strideInPixelsY); offset = MPSOffset(x: x, y: y, z: 0); (kernelOffsetX, kernelOffsetY) = (moreX, moreY)
    let d = MPSImageDescriptor(channelFormat: s.featureChannelFormat == .none ? .float16 : s.featureChannelFormat, width: size(s.width, strideInPixelsX, across), height: size(s.height, strideInPixelsY, down), featureChannels: outputFeatureChannels, numberOfImages: s.numberOfImages, usage: [.shaderRead, .shaderWrite])
    return m.contains(.custom) || type(of: padding) != MPSNNDefaultPadding.self ? padding.destinationImageDescriptor(forSourceImages: all, sourceStates: sourceStates, for: self, suggestedDescriptor: d) : d
  }
  open func encode(commandBuffer b: any MTLCommandBuffer, sourceImage s: MPSImage, convolutionGradientState: MPSCNNConvolutionGradientState?) -> MPSImage { encode(commandBuffer: b, sourceImage: s) }
  open func encode(commandBuffer b: any MTLCommandBuffer, sourceImage s: MPSImage, convolutionGradientState: MPSCNNConvolutionGradientState?, destinationImage d: MPSImage) { encode(commandBuffer: b, sourceImage: s, destinationImage: d) }
  open func encodeBatch(commandBuffer b: any MTLCommandBuffer, sourceImages: [MPSImage], convolutionGradientStates: [MPSCNNConvolutionGradientState]?) -> [MPSImage] { encodeBatch(commandBuffer: b, sourceImages: sourceImages) }
  open func encodeBatch(commandBuffer b: any MTLCommandBuffer, sourceImages: [MPSImage], convolutionGradientStates: [MPSCNNConvolutionGradientState]?, destinationImages: [MPSImage]) { encodeBatch(commandBuffer: b, sourceImages: sourceImages, destinationImages: destinationImages) }

  override var layer: Layer { convolve(neuron: true) }
  final func convolve(neuron: Bool) -> Layer {
    let box = weights, out = outputFeatureChannels, split = descriptor.split, each = inputFeatureChannels / split, made = out / split, f = descriptor.neuronType() == .none || !neuron ? nil : descriptor.fusedNeuronDescriptor.function
    let across = (kernelWidth - 1) * dilationRateX + 1, down = (kernelHeight - 1) * dilationRateY + 1, x0 = kernelOffsetX + (across - 1) / 2, y0 = kernelOffsetY + (down - 1) / 2
    return { s, q in
      let w = box.now
      let n = q.windowX * q.windowY * each
      return s.data.withUnsafeBufferPointer { from in w.kernel.withUnsafeBufferPointer { kernel in
        nonisolated(unsafe) let from = from, kernel = kernel
        return Tensor(q.width, q.height, out, cost: n) { y, to in
          for x in 0..<q.width {
            let row = to + x * out
            for j in 0..<q.windowY {
              // The source pixel that this place of the kernel reaches the result from
              let v = y + q.y * q.stepY + y0 - j * q.spreadY; guard v >= 0, v % q.stepY == 0, v / q.stepY < s.height else { continue }
              for i in 0..<q.windowX {
                let u = x + q.x * q.stepX + x0 - i * q.spreadX; guard u >= 0, u % q.stepX == 0, u / q.stepX < s.width else { continue }
                let p = from.baseAddress! + (v / q.stepY * s.width + u / q.stepX) * s.channels
                for o in 0..<out { row[o] += dot(p + o / made * each, kernel.baseAddress! + (o + 1) * n - (j * q.windowX + i + 1) * each, each) }
              }
            }
            for o in 0..<out { let v = row[o] + (w.bias?[o] ?? 0); row[o] = f.map { $0(v, o) } ?? v }
          }
        }
      } }
    }
  }
}

// MARK: Pooling

open class MPSCNNPooling: MPSCNNKernel {
  public init(device: any MTLDevice, kernelWidth: Int, kernelHeight: Int, strideInPixelsX: Int, strideInPixelsY: Int) { super.init(device: device); self.kernelWidth = kernelWidth; self.kernelHeight = kernelHeight; self.strideInPixelsX = strideInPixelsX; self.strideInPixelsY = strideInPixelsY; edgeMode = .clamp }
  public convenience init(device: any MTLDevice, kernelWidth: Int, kernelHeight: Int) { self.init(device: device, kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInPixelsX: 1, strideInPixelsY: 1) }
  /// Goes over the pixels of each window that lie inside the picture.
  func pool(_ start: Float, _ add: @escaping @Sendable (Float, Float) -> Float, _ end: @escaping @Sendable (_ value: Float, _ inside: Int, _ all: Int) -> Float) -> Layer {
    { s, f in
      s.data.withUnsafeBufferPointer { nonisolated(unsafe) let p = $0; let n = s.channels
        return Tensor(f.width, f.height, n, cost: f.windowX * f.windowY) { y, to in
          for x in 0..<f.width {
            let left = f.left(x), top = f.top(y); var inside = 0; let out = to + x * n; for c in 0..<n { out[c] = start }
            for j in 0..<f.windowY { let v = top + j * f.spreadY; if v < 0 || v >= s.height { continue }
              for i in 0..<f.windowX { let u = left + i * f.spreadX; if u < 0 || u >= s.width { continue }; inside += 1; let q = (v * s.width + u) * n; for c in 0..<n { out[c] = add(out[c], p[q + c]) } } }
            for c in 0..<n { out[c] = end(out[c], inside, f.windowX * f.windowY) }
          }
        }
      }
    }
  }
}
open class MPSCNNPoolingMax: MPSCNNPooling {
  override var layer: Layer { let zero = edgeMode == .zero; return pool(-.infinity, { max($0, $1) }, { v, inside, all in inside == 0 ? 0 : zero && inside < all ? max(v, 0) : v }) }
}
public final class MPSCNNDilatedPoolingMax: MPSCNNPoolingMax {
  public init(device: any MTLDevice, kernelWidth: Int, kernelHeight: Int, dilationRateX: Int, dilationRateY: Int, strideInPixelsX: Int, strideInPixelsY: Int) { super.init(device: device, kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInPixelsX: strideInPixelsX, strideInPixelsY: strideInPixelsY); self.dilationRateX = dilationRateX; self.dilationRateY = dilationRateY }
}
public final class MPSCNNPoolingAverage: MPSCNNPooling {
  public var zeroPadSizeX = 0, zeroPadSizeY = 0
  /// With the edge mode clamp, the window shrinks to stay inside the picture.
  override var layer: Layer { let shrink = edgeMode == .clamp; return pool(0, +, { v, inside, all in inside == 0 ? 0 : v / Float(shrink ? inside : all) }) }
}
public final class MPSCNNPoolingL2Norm: MPSCNNPooling { override var layer: Layer { pool(0, { $0 + $1 * $1 }, { v, _, _ in v.squareRoot() }) } }

// MARK: Normalization

public final class MPSCNNSoftMax: MPSCNNKernel { override var layer: Layer { { soft(moved($0, $1), log: false) } } }
public final class MPSCNNLogSoftMax: MPSCNNKernel { override var layer: Layer { { soft(moved($0, $1), log: true) } } }
func soft(_ s: Tensor, log logs: Bool) -> Tensor {
  let n = s.channels
  return Tensor(s.width, s.height, n) { y, to in
    for x in 0..<s.width {
      var most = -Float.infinity, sum: Float = 0; for c in 0..<n { most = max(most, s[x, y, c]) }
      for c in 0..<n { sum += exp(s[x, y, c] - most) }
      for c in 0..<n { let v = s[x, y, c] - most; to[x * n + c] = logs ? v - log(sum) : exp(v) / sum }
    }
  }
}
open class MPSCNNCrossChannelNormalization: MPSCNNKernel {
  open var alpha: Float = 1, beta: Float = 5, delta: Float = 1
  public let kernelSize: Int
  public init(device: any MTLDevice, kernelSize: Int) { self.kernelSize = kernelSize; super.init(device: device) }
  override var layer: Layer {
    let a = alpha, b = beta, d = delta, n = kernelSize
    return { s, f in let s = moved(s, f), all = s.channels
      return Tensor(s.width, s.height, all, cost: n) { y, to in for x in 0..<s.width { for c in 0..<all {
        var sum: Float = 0; for k in max(0, c - (n - 1) / 2)...min(all - 1, c + n / 2) { let v = s[x, y, k]; sum += v * v }
        to[x * all + c] = s[x, y, c] / pow(d + a / Float(n) * sum, b)
      } } }
    }
  }
}
open class MPSCNNSpatialNormalization: MPSCNNKernel {
  open var alpha: Float = 1, beta: Float = 5, delta: Float = 1
  public init(device: any MTLDevice, kernelWidth: Int, kernelHeight: Int) { super.init(device: device); self.kernelWidth = kernelWidth; self.kernelHeight = kernelHeight }
  override var layer: Layer {
    let a = alpha, b = beta, d = delta
    return { s, f in windows(s, f) { v, _, squares in v / pow(d + a * squares, b) } }
  }
}
open class MPSCNNLocalContrastNormalization: MPSCNNKernel {
  open var alpha: Float = 0, beta: Float = 0.5, delta: Float = 1 / 1024, p0: Float = 1, pm: Float = 0, ps: Float = 1
  public init(device: any MTLDevice, kernelWidth: Int, kernelHeight: Int) { super.init(device: device); self.kernelWidth = kernelWidth; self.kernelHeight = kernelHeight }
  override var layer: Layer {
    let a = alpha, b = beta, d = delta, p0 = p0, pm = pm, ps = ps
    return { s, f in windows(s, f) { v, mean, squares in pm * mean + ps * (v - p0 * mean) / pow(d + a * max(0, squares - mean * mean), b) } }
  }
}
/// Gives each number with the mean, and the mean of the squares, around it. Beyond the edges there are zeros.
private func windows(_ s: Tensor, _ f: Frame, _ result: @escaping @Sendable (Float, Float, Float) -> Float) -> Tensor {
  let n = s.channels, size = Float(f.windowX * f.windowY), here = moved(s, f)
  return Tensor(f.width, f.height, n, cost: f.windowX * f.windowY) { y, to in for x in 0..<f.width { for c in 0..<n {
    var sum: Float = 0, squares: Float = 0
    for v in max(0, f.top(y))..<max(0, f.top(y), min(s.height, f.top(y) + f.windowY)) { for u in max(0, f.left(x))..<max(0, f.left(x), min(s.width, f.left(x) + f.windowX)) { let k = s[u, v, c]; sum += k; squares += k * k } }
    to[x * n + c] = result(here[x, y, c], sum / size, squares / size)
  } } }
}
public protocol MPSCNNBatchNormalizationDataSource: NSObjectProtocol {
  func numberOfFeatureChannels() -> Int
  func gamma() -> UnsafeMutablePointer<Float>?
  func beta() -> UnsafeMutablePointer<Float>?
  func mean() -> UnsafeMutablePointer<Float>?
  func variance() -> UnsafeMutablePointer<Float>?
  func load() -> Bool
  func purge()
  func label() -> String?
  func epsilon() -> Float
  func updateGammaAndBeta(with batchNormalizationState: MPSCNNBatchNormalizationState) -> Bool
  func updateMeanAndVariance(with batchNormalizationState: MPSCNNBatchNormalizationState) -> Bool
  func updateGammaAndBeta(with commandBuffer: any MTLCommandBuffer, batchNormalizationState: MPSCNNBatchNormalizationState) -> MPSCNNNormalizationGammaAndBetaState?
  func updateMeanAndVariance(with commandBuffer: any MTLCommandBuffer, batchNormalizationState: MPSCNNBatchNormalizationState) -> MPSCNNNormalizationMeanAndVarianceState?
}
extension MPSCNNBatchNormalizationDataSource {
  public func epsilon() -> Float { .ulpOfOne }
  public func updateGammaAndBeta(with batchNormalizationState: MPSCNNBatchNormalizationState) -> Bool { false }
  public func updateMeanAndVariance(with batchNormalizationState: MPSCNNBatchNormalizationState) -> Bool { false }
  public func updateGammaAndBeta(with commandBuffer: any MTLCommandBuffer, batchNormalizationState: MPSCNNBatchNormalizationState) -> MPSCNNNormalizationGammaAndBetaState? { nil }
  public func updateMeanAndVariance(with commandBuffer: any MTLCommandBuffer, batchNormalizationState: MPSCNNBatchNormalizationState) -> MPSCNNNormalizationMeanAndVarianceState? { nil }
}
/// The numbers of a normalization. A command buffer can change them, so a run reads them when it starts.
final class NormalBox: @unchecked Sendable { var mean: [Float] = [], variance: [Float] = [], gamma: [Float] = [], beta: [Float] = [] }
func numbers(_ p: UnsafeMutablePointer<Float>?, _ n: Int, _ other: Float) -> [Float] { p.map { Array(UnsafeBufferPointer(start: $0, count: n)) } ?? Array(repeating: other, count: n) }
open class MPSCNNBatchNormalization: MPSCNNKernel {
  public let numberOfFeatureChannels: Int
  open var epsilon: Float
  public private(set) var dataSource: any MPSCNNBatchNormalizationDataSource
  let box = NormalBox(), neuron: MPSNNNeuronDescriptor?
  public init(device: any MTLDevice, dataSource s: any MPSCNNBatchNormalizationDataSource, fusedNeuronDescriptor: MPSNNNeuronDescriptor?) { dataSource = s; numberOfFeatureChannels = s.numberOfFeatureChannels(); epsilon = s.epsilon(); neuron = fusedNeuronDescriptor; super.init(device: device); reloadDataSource(s) }
  public convenience init(device: any MTLDevice, dataSource: any MPSCNNBatchNormalizationDataSource) { self.init(device: device, dataSource: dataSource, fusedNeuronDescriptor: nil) }
  open func reloadDataSource(_ s: any MPSCNNBatchNormalizationDataSource) { dataSource = s; reloadMeanAndVarianceFromDataSource(); reloadGammaAndBetaFromDataSource() }
  open func reloadMeanAndVarianceFromDataSource() { let s = dataSource, n = numberOfFeatureChannels; guard s.load() else { return }; box.mean = numbers(s.mean(), n, 0); box.variance = numbers(s.variance(), n, 1); s.purge() }
  open func reloadGammaAndBetaFromDataSource() { let s = dataSource, n = numberOfFeatureChannels; guard s.load() else { return }; box.gamma = numbers(s.gamma(), n, 1); box.beta = numbers(s.beta(), n, 0); s.purge() }
  open func reloadGammaAndBeta(with b: any MTLCommandBuffer, gammaAndBetaState t: MPSCNNNormalizationGammaAndBetaState) { t.load(b, box) }
  open func reloadMeanAndVariance(with b: any MTLCommandBuffer, meanAndVarianceState t: MPSCNNNormalizationMeanAndVarianceState) { t.load(b, box) }
  override open func isResultStateReusedAcrossBatch() -> Bool { true }
  override func newState() -> MPSNNGradientState { MPSCNNBatchNormalizationState(self) }
  override open func resultState(sourceImage s: MPSImage, sourceStates: [MPSState]?, destinationImage d: MPSImage) -> MPSCNNBatchNormalizationState? { super.resultState(sourceImage: s, sourceStates: sourceStates, destinationImage: d) as? MPSCNNBatchNormalizationState }
  override open func temporaryResultState(commandBuffer: any MTLCommandBuffer, sourceImage s: MPSImage, sourceStates: [MPSState]?, destinationImage d: MPSImage) -> MPSCNNBatchNormalizationState? { super.temporaryResultState(commandBuffer: commandBuffer, sourceImage: s, sourceStates: sourceStates, destinationImage: d) as? MPSCNNBatchNormalizationState }
  /// Uses the state's mean and variance, which MPSCNNBatchNormalizationStatistics worked out for a batch.
  open func encode(to b: any MTLCommandBuffer, sourceImage s: MPSImage, batchNormalizationState t: MPSCNNBatchNormalizationState, destinationImage d: MPSImage) { using = t; encode(commandBuffer: b, sourceImage: s, destinationImage: d); using = nil; note(t, s, d) }
  open func encodeBatch(to b: any MTLCommandBuffer, sourceImages s: [MPSImage], batchNormalizationState t: MPSCNNBatchNormalizationState, destinationImages d: [MPSImage]) { for i in s.indices { encode(to: b, sourceImage: s[i], batchNormalizationState: t, destinationImage: d[i]) } }
  private var using: MPSCNNBatchNormalizationState?
  override var layer: Layer {
    let box = box, f = neuron?.function, e = epsilon; nonisolated(unsafe) let using = using
    return { s, frame in let (m, v) = using?.spread ?? (box.mean, box.variance), g = box.gamma, b = box.beta, scale = v.map { 1 / ($0 + e).squareRoot() }
      return moved(s, frame).map { v, c in let r = (v - m[c]) * scale[c] * g[c] + b[c]; return f.map { $0(r, c) } ?? r } }
  }
}
public protocol MPSCNNInstanceNormalizationDataSource: NSObjectProtocol {
  var numberOfFeatureChannels: Int { get }
  func gamma() -> UnsafeMutablePointer<Float>?
  func beta() -> UnsafeMutablePointer<Float>?
  func label() -> String?
  func epsilon() -> Float
  func load() -> Bool
  func purge()
  func updateGammaAndBeta(withInstanceNormalizationStateBatch batch: [MPSCNNInstanceNormalizationGradientState]) -> Bool
  func updateGammaAndBeta(with commandBuffer: any MTLCommandBuffer, instanceNormalizationStateBatch: [MPSCNNInstanceNormalizationGradientState]) -> MPSCNNNormalizationGammaAndBetaState?
}
extension MPSCNNInstanceNormalizationDataSource {
  public func updateGammaAndBeta(withInstanceNormalizationStateBatch batch: [MPSCNNInstanceNormalizationGradientState]) -> Bool { false }
  public func updateGammaAndBeta(with commandBuffer: any MTLCommandBuffer, instanceNormalizationStateBatch: [MPSCNNInstanceNormalizationGradientState]) -> MPSCNNNormalizationGammaAndBetaState? { nil }
}
extension MPSCNNInstanceNormalizationDataSource { public func epsilon() -> Float { .ulpOfOne }; public func load() -> Bool { true }; public func purge() {} }
open class MPSCNNInstanceNormalization: MPSCNNKernel {
  public private(set) var dataSource: any MPSCNNInstanceNormalizationDataSource
  open var epsilon: Float
  let box = NormalBox()
  public init(device: any MTLDevice, dataSource s: any MPSCNNInstanceNormalizationDataSource) { dataSource = s; epsilon = s.epsilon(); super.init(device: device); reloadGammaAndBetaFromDataSource() }
  open func reloadGammaAndBetaFromDataSource() { let s = dataSource, n = s.numberOfFeatureChannels; guard s.load() else { return }; box.gamma = numbers(s.gamma(), n, 1); box.beta = numbers(s.beta(), n, 0); s.purge() }
  open func reloadGammaAndBeta(with b: any MTLCommandBuffer, gammaAndBetaState t: MPSCNNNormalizationGammaAndBetaState) { t.load(b, box) }
  override func newState() -> MPSNNGradientState { MPSCNNInstanceNormalizationGradientState(self) }
  override open func resultState(sourceImage s: MPSImage, sourceStates: [MPSState]?, destinationImage d: MPSImage) -> MPSCNNInstanceNormalizationGradientState? { super.resultState(sourceImage: s, sourceStates: sourceStates, destinationImage: d) as? MPSCNNInstanceNormalizationGradientState }
  override open func temporaryResultState(commandBuffer: any MTLCommandBuffer, sourceImage s: MPSImage, sourceStates: [MPSState]?, destinationImage d: MPSImage) -> MPSCNNInstanceNormalizationGradientState? { super.temporaryResultState(commandBuffer: commandBuffer, sourceImage: s, sourceStates: sourceStates, destinationImage: d) as? MPSCNNInstanceNormalizationGradientState }
  override var layer: Layer {
    let box = box, e = epsilon
    return { s, f in let g = box.gamma, b = box.beta
      let n = s.channels, count = Float(max(1, s.width * s.height)); var mean = [Float](repeating: 0, count: n), spread = mean
      for i in 0..<s.width * s.height { for c in 0..<n { mean[c] += s.data[i * n + c] / count } }
      for i in 0..<s.width * s.height { for c in 0..<n { let d = s.data[i * n + c] - mean[c]; spread[c] += d * d / count } }
      let m = mean, scale = spread.map { 1 / ($0 + e).squareRoot() }
      return moved(s, f).map { v, c in (v - m[c]) * scale[c] * g[c] + b[c] }
    }
  }
}

// MARK: Making pictures larger

open class MPSCNNUpsampling: MPSCNNKernel {
  public let scaleFactorX: Double, scaleFactorY: Double, alignCorners: Bool
  let smooth: Bool
  init(_ device: any MTLDevice, _ x: Int, _ y: Int, _ align: Bool, _ smooth: Bool) { scaleFactorX = Double(x); scaleFactorY = Double(y); alignCorners = align; self.smooth = smooth; super.init(device: device) }
  override var growth: (Int, Int) { (Int(scaleFactorX), Int(scaleFactorY)) }
  override func note(_ t: MPSNNGradientState, _ s: MPSImage, _ d: MPSImage) { super.note(t, s, d); t.aligned = alignCorners }
  override var layer: Layer {
    let sx = Float(scaleFactorX), sy = Float(scaleFactorY), align = alignCorners, smooth = smooth
    return { s, f in let n = s.channels
      return Tensor(f.width, f.height, n) { y, to in
        // Pixel i lies at i / scale, so the last ones reach outside. Aligned corners count, except that Apple's ignores them at twice the size.
        func from(_ i: Int, _ scale: Float, _ size: Int, _ whole: Int) -> Float { align && scale != 2 && whole > 1 ? Float(i) * Float(size - 1) / Float(whole - 1) : Float(i) / scale }
        func at(_ x: Int, _ y: Int, _ c: Int) -> Float { x < s.width && y < s.height ? s[x, y, c] : f.edge == .zero || f.edge == .constant ? 0 : s[place(x, s.width, f.edge), place(y, s.height, f.edge), c] }
        for x in 0..<f.width {
          if !smooth { let u = min(max(0, (x + f.x) / Int(sx)), s.width - 1), v = min(max(0, (y + f.y) / Int(sy)), s.height - 1); for c in 0..<n { to[x * n + c] = s[u, v, c] }; continue }
          let u = max(0, from(x + f.x, sx, s.width, f.wholeWidth)), v = max(0, from(y + f.y, sy, s.height, f.wholeHeight)), i = Int(u), j = Int(v), p = u - Float(i), q = v - Float(j)
          for c in 0..<n { let a = at(i, j, c) * (1 - p) + (p > 0 ? at(i + 1, j, c) * p : 0), b = q > 0 ? at(i, j + 1, c) * (1 - p) + (p > 0 ? at(i + 1, j + 1, c) * p : 0) : 0; to[x * n + c] = a * (1 - q) + b * q }
        }
      }
    }
  }
}
public final class MPSCNNUpsamplingNearest: MPSCNNUpsampling { public init(device: any MTLDevice, integerScaleFactorX x: Int, integerScaleFactorY y: Int) { super.init(device, x, y, false, false) } }
public final class MPSCNNUpsamplingBilinear: MPSCNNUpsampling {
  public init(device: any MTLDevice, integerScaleFactorX x: Int, integerScaleFactorY y: Int, alignCorners: Bool) { super.init(device, x, y, alignCorners, true) }
  public convenience init(device: any MTLDevice, integerScaleFactorX x: Int, integerScaleFactorY y: Int) { self.init(device: device, integerScaleFactorX: x, integerScaleFactorY: y, alignCorners: false) }
}

// MARK: Two pictures in, one out

open class MPSCNNBinaryKernel: MPSKernel {
  open var primaryOffset = MPSOffset(), secondaryOffset = MPSOffset(), clipRect = MPSRectNoClip, primaryEdgeMode = MPSImageEdgeMode.zero, secondaryEdgeMode = MPSImageEdgeMode.zero, destinationFeatureChannelOffset = 0
  open var primaryStrideInPixelsX = 1, primaryStrideInPixelsY = 1, secondaryStrideInPixelsX = 1, secondaryStrideInPixelsY = 1
  open var padding: any MPSNNPadding = MPSNNDefaultPadding(method: .sizeSame), destinationImageAllocator: any MPSImageAllocator = MPSTemporaryImage.defaultAllocator()
  var combine: @Sendable (Float, Float) -> Float { { a, _ in a } }
  var channelSteps: (Int, Int) { (1, 1) }
  open func destinationImageDescriptor(forSourceImages all: [MPSImage], sourceStates: [MPSState]?) -> MPSImageDescriptor {
    let a = all[0], b = all[1], d = MPSImageDescriptor(channelFormat: a.featureChannelFormat, width: (a.width + primaryStrideInPixelsX - 1) / max(1, primaryStrideInPixelsX), height: (a.height + primaryStrideInPixelsY - 1) / max(1, primaryStrideInPixelsY), featureChannels: max(a.featureChannels, b.featureChannels), numberOfImages: a.numberOfImages, usage: [.shaderRead, .shaderWrite])
    if primaryStrideInPixelsX == 1, secondaryStrideInPixelsX == 1 { d.width = max(a.width, b.width) }; if primaryStrideInPixelsY == 1, secondaryStrideInPixelsY == 1 { d.height = max(a.height, b.height) }
    return padding.destinationImageDescriptor(forSourceImages: all, sourceStates: sourceStates, for: self, suggestedDescriptor: d)
  }
  open var primarySourceFeatureChannelOffset = 0, secondarySourceFeatureChannelOffset = 0, primarySourceFeatureChannelMaxCount = Int.max, secondarySourceFeatureChannelMaxCount = Int.max
  var shape = Frame()
  open var primaryKernelWidth: Int { shape.windowX }
  open var primaryKernelHeight: Int { shape.windowY }
  open var secondaryKernelWidth: Int { shape.windowX }
  open var secondaryKernelHeight: Int { shape.windowY }
  open var primaryDilationRateX: Int { shape.spreadX }
  open var primaryDilationRateY: Int { shape.spreadY }
  open var secondaryDilationRateX: Int { shape.spreadX }
  open var secondaryDilationRateY: Int { shape.spreadY }
  open var isBackwards: Bool { false }
  open var isStateModified: Bool { false }
  open func isResultStateReusedAcrossBatch() -> Bool { false }
  open func appendBatchBarrier() -> Bool { false }
  open func encodingStorageSize(primaryImage: MPSImage, secondaryImage: MPSImage, sourceStates: [MPSState]?, destinationImage: MPSImage?) -> Int { 0 }
  open func batchEncodingStorageSize(primaryImage: [MPSImage], secondaryImage: [MPSImage], sourceStates: [[MPSState]]?, destinationImage: [MPSImage]?) -> Int { 0 }
  func newState() -> MPSNNGradientState { MPSNNBinaryGradientState(resources: nil) }
  open func resultState(primaryImage p: MPSImage, secondaryImage s: MPSImage, sourceStates: [MPSState]?, destinationImage d: MPSImage) -> MPSState? {
    let t = newState(); t.source = (p.width, p.height, p.featureChannels); t.images = [p, s]; t.offsets = [primaryOffset, secondaryOffset]; return t
  }
  open func resultStateBatch(primaryImage p: [MPSImage], secondaryImage s: [MPSImage], sourceStates: [[MPSState]]?, destinationImage d: [MPSImage]) -> [MPSState]? { p.indices.compactMap { resultState(primaryImage: p[$0], secondaryImage: s[$0], sourceStates: nil, destinationImage: d[$0]) } }
  open func temporaryResultState(commandBuffer: any MTLCommandBuffer, primaryImage p: MPSImage, secondaryImage s: MPSImage, sourceStates: [MPSState]?, destinationImage d: MPSImage) -> MPSState? { let t = resultState(primaryImage: p, secondaryImage: s, sourceStates: sourceStates, destinationImage: d); t?.isTemporary = true; return t }
  open func temporaryResultStateBatch(commandBuffer: any MTLCommandBuffer, primaryImage p: [MPSImage], secondaryImage s: [MPSImage], sourceStates: [[MPSState]]?, destinationImage d: [MPSImage]) -> [MPSState]? { let t = resultStateBatch(primaryImage: p, secondaryImage: s, sourceStates: sourceStates, destinationImage: d); t?.forEach { $0.isTemporary = true }; return t }
  open func encode(commandBuffer b: any MTLCommandBuffer, primaryImage p: MPSImage, secondaryImage s: MPSImage, destinationState out: UnsafeMutablePointer<MPSState?>, destinationStateIsTemporary temporary: Bool) -> MPSImage {
    let d = encode(commandBuffer: b, primaryImage: p, secondaryImage: s); out.pointee = resultState(primaryImage: p, secondaryImage: s, sourceStates: nil, destinationImage: d); out.pointee?.isTemporary = temporary; return d
  }
  open func encodeBatch(commandBuffer b: any MTLCommandBuffer, primaryImages p: [MPSImage], secondaryImages s: [MPSImage]) -> [MPSImage] { p.indices.map { encode(commandBuffer: b, primaryImage: p[$0], secondaryImage: s[$0]) } }
  open func encodeBatch(commandBuffer b: any MTLCommandBuffer, primaryImages p: [MPSImage], secondaryImages s: [MPSImage], destinationImages d: [MPSImage]) { for i in p.indices { encode(commandBuffer: b, primaryImage: p[i], secondaryImage: s[i], destinationImage: d[i]) } }
  open func encodeBatch(commandBuffer b: any MTLCommandBuffer, primaryImages p: [MPSImage], secondaryImages s: [MPSImage], destinationStates out: UnsafeMutablePointer<NSArray?>, destinationStateIsTemporary temporary: Bool) -> [MPSImage] {
    let d = encodeBatch(commandBuffer: b, primaryImages: p, secondaryImages: s), t = resultStateBatch(primaryImage: p, secondaryImage: s, sourceStates: nil, destinationImage: d); t?.forEach { $0.isTemporary = temporary }; out.pointee = t.map { NSArray(array: $0) }; return d
  }
  open func encode(commandBuffer b: any MTLCommandBuffer, primaryImage p: MPSImage, secondaryImage s: MPSImage) -> MPSImage {
    let to = destinationImageAllocator.image(for: b, imageDescriptor: destinationImageDescriptor(forSourceImages: [p, s], sourceStates: nil), kernel: self)
    encode(commandBuffer: b, primaryImage: p, secondaryImage: s, destinationImage: to); return to
  }
  /// A picture that is one pixel or channel large in some direction is repeated there.
  open func encode(commandBuffer: any MTLCommandBuffer, primaryImage p: MPSImage, secondaryImage s: MPSImage, destinationImage d: MPSImage) {
    let x0 = max(0, clipRect.origin.x), y0 = max(0, clipRect.origin.y), w = min(clipRect.size.width, d.width - x0), h = min(clipRect.size.height, d.height - y0), at = destinationFeatureChannelOffset, n = d.featureChannels - at; guard w > 0, h > 0 else { return }
    let count = d.numberOfImages, f = combine, steps = channelSteps
    let one = (primaryOffset, primaryStrideInPixelsX, primaryStrideInPixelsY, primaryEdgeMode, steps.0), two = (secondaryOffset, secondaryStrideInPixelsX, secondaryStrideInPixelsY, secondaryEdgeMode, steps.1)
    nonisolated(unsafe) let first = p, second = s, result = d
    @Sendable func value(_ t: Tensor, _ o: (MPSOffset, Int, Int, MPSImageEdgeMode, Int), _ x: Int, _ y: Int, _ c: Int) -> Float {
      var u = t.width == 1 ? 0 : o.0.x + x * o.1, v = t.height == 1 ? 0 : o.0.y + y * o.2; let k = t.channels == 1 ? 0 : c * o.4
      if u < 0 || v < 0 || u >= t.width || v >= t.height { if o.3 == .zero || o.3 == .constant { return 0 }; u = place(u, t.width, o.3); v = place(v, t.height, o.3) }
      return k < t.channels ? t[u, v, k] : 0
    }
    _simRun(commandBuffer) {
      for i in 0..<count {
        let a = Tensor(first, min(i, first.numberOfImages - 1)), b = Tensor(second, min(i, second.numberOfImages - 1))
        Tensor(w, h, n) { y, to in for x in 0..<w { for c in 0..<n { to[x * n + c] = f(value(a, one, x, y, c), value(b, two, x, y, c)) } } }.write(result, i, x0, y0, at)
      }
    }
  }
}
open class MPSCNNArithmetic: MPSCNNBinaryKernel {
  open var primaryScale: Float = 1, secondaryScale: Float = 1, bias: Float = 0, minimumValue = -Float.greatestFiniteMagnitude, maximumValue = Float.greatestFiniteMagnitude, primaryStrideInFeatureChannels = 1, secondaryStrideInFeatureChannels = 1
  override var channelSteps: (Int, Int) { (primaryStrideInFeatureChannels, secondaryStrideInFeatureChannels) }
  func scaled(_ f: @escaping @Sendable (Float, Float) -> Float) -> @Sendable (Float, Float) -> Float { let p = primaryScale, s = secondaryScale, b = bias, low = minimumValue, high = maximumValue; return { min(max(f($0 * p, $1 * s) + b, low), high) } }
}
public final class MPSCNNAdd: MPSCNNArithmetic { override var combine: @Sendable (Float, Float) -> Float { scaled { $0 + $1 } } }
public final class MPSCNNSubtract: MPSCNNArithmetic { override var combine: @Sendable (Float, Float) -> Float { scaled { $0 - $1 } } }
public final class MPSCNNMultiply: MPSCNNArithmetic { override var combine: @Sendable (Float, Float) -> Float { scaled { $0 * $1 } } }
public final class MPSCNNDivide: MPSCNNArithmetic { override var combine: @Sendable (Float, Float) -> Float { scaled { $0 / $1 } } }
