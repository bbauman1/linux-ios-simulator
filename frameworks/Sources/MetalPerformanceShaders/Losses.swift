import Foundation
import Metal

// How far a network's results are from what they should be, and the gradients of that. The documentation names the
// losses without their formulas; these follow what Apple's simulator gives (test-apps/metal-probe, section train-losses).

public enum MPSCNNLossType: UInt32, Sendable { case meanAbsoluteError = 0, meanSquaredError, softMaxCrossEntropy, sigmoidCrossEntropy, categoricalCrossEntropy, hinge, huber, cosineDistance, log, kullbackLeiblerDivergence, count }
public enum MPSCNNReductionType: Int32, Sendable { case none = 0, sum, mean, sumByNonZeroWeights, count }
open class MPSCNNLossDescriptor: NSObject, NSCopying {
  open var lossType: MPSCNNLossType, reductionType: MPSCNNReductionType, weight: Float = 1, labelSmoothing: Float = 0, epsilon: Float = 1e-7, delta: Float = 1, reduceAcrossBatch = false
  open var numberOfClasses = 1 { didSet { if numberOfClasses != 1, lossType != .softMaxCrossEntropy { fatalError("MPSCNNLossDescriptor: numberOfClasses is only for softMaxCrossEntropy") } } }
  public init(type lossType: MPSCNNLossType, reductionType: MPSCNNReductionType) { self.lossType = lossType; self.reductionType = reductionType }
  open func copy(with zone: NSZone? = nil) -> Any { let d = MPSCNNLossDescriptor(type: lossType, reductionType: reductionType); (d.weight, d.labelSmoothing, d.numberOfClasses, d.epsilon, d.delta, d.reduceAcrossBatch) = (weight, labelSmoothing, numberOfClasses, epsilon, delta, reduceAcrossBatch); return d }
}
/// The settings of a loss, and its formulas
struct Loss: Sendable {
  var type: MPSCNNLossType, reduction: MPSCNNReductionType, weight: Float, smoothing: Float, classes: Int, epsilon: Float, delta: Float, wholeBatch: Bool
  init(_ d: MPSCNNLossDescriptor) { (type, reduction, weight, smoothing, classes, epsilon, delta, wholeBatch) = (d.lossType, d.reductionType, d.weight, d.labelSmoothing, max(1, d.numberOfClasses), d.epsilon, d.delta, d.reduceAcrossBatch) }
  /// Labels a little away from 0 and 1
  func soft(_ t: Float) -> Float { if smoothing == 0 { return t }; return type == .sigmoidCrossEntropy ? t * (1 - smoothing) + 0.5 * smoothing : type == .softMaxCrossEntropy ? t * (1 - smoothing) + smoothing / Float(classes) : t }
  /// The loss of one number, and how it changes with the prediction and with the label
  func one(_ y: Float, _ t: Float) -> (loss: Float, prediction: Float, label: Float) {
    switch type {
    case .meanAbsoluteError: let s: Float = y > t ? 1 : y < t ? -1 : 0; return (abs(y - t), s, -s)
    case .meanSquaredError: let d = y - t; return (d * d, 2 * d, -2 * d)
    case .sigmoidCrossEntropy: return (max(y, 0) - y * t + Foundation.log(1 + exp(-abs(y))), 1 / (1 + exp(-y)) - t, -y)
    case .categoricalCrossEntropy: return (-t * Foundation.log(y), -t / y, -Foundation.log(y))
    case .hinge: let side = 2 * t - 1, far = 1 - side * y; return far > 0 ? (far, -side, -2 * y) : (0, 0, 0)
    case .huber: let d = y - t; if abs(d) <= delta { return (0.5 * d * d, d, -d) }; let s: Float = d > 0 ? delta : -delta; return (delta * abs(d) - 0.5 * delta * delta, s, -s)
    case .cosineDistance: return (y * t, -t, -y)
    case .log: let a = y + epsilon, b = 1 - y + epsilon; return (-(t * Foundation.log(a) + (1 - t) * Foundation.log(b)), (1 - t) / b - t / a, Foundation.log(b) - Foundation.log(a))
    case .kullbackLeiblerDivergence: let far = Foundation.log(t / y); return (t * far, -t / y, far + 1) // no number where the label is 0, as with Apple
    case .softMaxCrossEntropy, .count: return (0, 0, 0)
    }
  }
  struct Found { var loss: Tensor, prediction: Tensor, label: Tensor, used = 0 }
  /// All losses of a picture before anything is added up, weighted, with their gradients
  func all(_ y: Tensor, _ t: Tensor, _ w: Tensor?, _ much: Float) -> Found {
    let n = y.channels; var o = Found(loss: .like(y), prediction: .like(y), label: .like(y))
    func share(_ i: Int) -> Float { guard let w, !w.data.isEmpty else { return much }; if w.data.count == y.data.count { return w.data[i] * much }; let p = i / n; return w.data[w.data.count == y.width * y.height ? p : i % w.data.count] * much }
    for p in 0..<y.width * y.height {
      var most: Float = -.infinity, sum: Float = 0
      if type == .softMaxCrossEntropy { for c in 0..<n { most = max(most, y.data[p * n + c]) }; for c in 0..<n { sum += exp(y.data[p * n + c] - most) } }
      for c in 0..<n {
        let i = p * n + c, k = share(i), v = y.data[i], want = soft(t.data[i]); if k != 0, w != nil || type != .softMaxCrossEntropy || c == 0 { o.used += 1 }
        if type == .softMaxCrossEntropy { let l = v - most - Foundation.log(sum); (o.loss.data[i], o.prediction.data[i], o.label.data[i]) = (-want * l * k, (exp(l) - want) * k, -l * k); continue }
        let r = one(v, want); (o.loss.data[i], o.prediction.data[i], o.label.data[i]) = (r.loss * k, r.prediction * k, r.label * k)
      }
    }
    return o
  }
  /// Softmax gives one loss for a pixel, the others one for a number.
  func places(_ f: Found) -> Int { type == .softMaxCrossEntropy ? f.loss.width * f.loss.height : f.loss.data.count }
  /// What the sum of all losses is divided by
  func divisor(_ count: Int, _ used: Int) -> Float { switch reduction { case .mean: Float(max(1, count)); case .sumByNonZeroWeights: Float(max(1, used)); default: 1 } }
  /// Losses and gradients of a batch, reduced as the settings say. `write` gets the loss, both gradients and the index.
  func batch(_ y: [MPSImage], _ t: [MPSImage], _ w: [MPSImage]?, _ much: [Float], _ write: (Int, Tensor, Tensor, Tensor) -> Void) {
    reduce(y.indices.map { i in all(Tensor(y[i], 0), Tensor(t[i], 0), w.map { Tensor($0[i], 0) }, much[i]) }, write)
  }
  func reduce(_ found: [Found], _ write: (Int, Tensor, Tensor, Tensor) -> Void) {
    let count = found.reduce(0) { $0 + places($1) }, used = found.reduce(0) { $0 + $1.used }, sum = found.reduce(Float(0)) { $1.loss.data.reduce($0, +) }
    for (i, f) in found.enumerated() {
      if reduction == .none || reduction == .count { write(i, f.loss, f.prediction, f.label); continue }
      let by = 1 / (wholeBatch ? divisor(count, used) : divisor(places(f), f.used)), all = wholeBatch ? (i == 0 ? sum : 0) : f.loss.data.reduce(0, +), one = Tensor(1, 1, 1, data: [type == .cosineDistance && !(wholeBatch && i > 0) ? 1 - all * by : all * by])
      if by == 1 { write(i, one, f.prediction, f.label) } else { write(i, one, f.prediction.map { v, _ in v * by }, f.label.map { v, _ in v * by }) }
    }
  }
}

// MARK: Labels

open class MPSCNNLossDataDescriptor: NSObject, NSCopying {
  public let layout: MPSDataLayout, size: MTLSize
  open var bytesPerRow: Int, bytesPerImage: Int
  let data: Data
  public init?(data: Data, layout: MPSDataLayout, size: MTLSize) {
    self.data = data; self.layout = layout; self.size = size; bytesPerRow = (layout == .HeightxWidthxFeatureChannels ? size.width * size.depth : size.width) * 4; bytesPerImage = bytesPerRow * size.height
    super.init(); guard size.width > 0, size.height > 0, size.depth > 0, data.count >= size.width * size.height * size.depth * 4 else { return nil }
  }
  open func copy(with zone: NSZone? = nil) -> Any { let d = MPSCNNLossDataDescriptor(data: data, layout: layout, size: size)!; d.bytesPerRow = bytesPerRow; d.bytesPerImage = bytesPerImage; return d }
  func image(_ device: any MTLDevice) -> MPSImage {
    let i = MPSImage(device: device, imageDescriptor: MPSImageDescriptor(channelFormat: .float32, width: size.width, height: size.height, featureChannels: size.depth))
    data.withUnsafeBytes { i.writeBytes($0.baseAddress!, dataLayout: layout, bytesPerRow: bytesPerRow, bytesPerImage: bytesPerImage, region: MTLRegion(origin: MTLOrigin(x: 0, y: 0, z: 0), size: MTLSize(width: size.width, height: size.height, depth: 1)), featureChannelInfo: MPSImageReadWriteParams(featureChannelOffset: 0, numberOfFeatureChannelsToReadWrite: size.depth), imageIndex: 0) }
    return i
  }
}
/// What a picture's results should be, and the place where its loss ends up
open class MPSCNNLossLabels: MPSState {
  private let labels: MPSImage, weights: MPSImage?, loss: MPSImage
  public init(device: any MTLDevice, lossImageSize n: MTLSize, labelsImage: MPSImage, weightsImage: MPSImage?) {
    labels = labelsImage; weights = weightsImage; loss = MPSImage(device: device, imageDescriptor: MPSImageDescriptor(channelFormat: .float32, width: n.width, height: n.height, featureChannels: n.depth)); super.init(resources: nil)
  }
  public convenience init(device: any MTLDevice, lossImageSize: MTLSize, labelsDescriptor: MPSCNNLossDataDescriptor, weightsDescriptor: MPSCNNLossDataDescriptor?) { self.init(device: device, lossImageSize: lossImageSize, labelsImage: labelsDescriptor.image(device), weightsImage: weightsDescriptor?.image(device)) }
  public convenience init(device: any MTLDevice, labelsDescriptor: MPSCNNLossDataDescriptor) { self.init(device: device, lossImageSize: MTLSize(width: 1, height: 1, depth: 1), labelsDescriptor: labelsDescriptor, weightsDescriptor: nil) }
  open func labelsImage() -> MPSImage { labels }
  open func weightsImage() -> MPSImage! { weights }
  open func lossImage() -> MPSImage { loss }
}

// MARK: Kernels

/// Gives the gradient of the loss, and writes the loss itself into the labels.
open class MPSCNNLoss: MPSCNNKernel {
  let loss: Loss
  open var lossType: MPSCNNLossType { loss.type }
  open var reductionType: MPSCNNReductionType { loss.reduction }
  open var weight: Float { loss.weight }
  open var labelSmoothing: Float { loss.smoothing }
  open var numberOfClasses: Int { loss.classes }
  open var epsilon: Float { loss.epsilon }
  open var delta: Float { loss.delta }
  open var reduceAcrossBatch: Bool { loss.wholeBatch }
  public init(device: any MTLDevice, lossDescriptor: MPSCNNLossDescriptor) { loss = Loss(lossDescriptor); super.init(device: device) }
  open func encode(commandBuffer b: any MTLCommandBuffer, sourceImage s: MPSImage, labels: MPSCNNLossLabels) -> MPSImage { encode(commandBuffer: b, sourceImages: [s], labels: [labels])[0] }
  open func encode(commandBuffer b: any MTLCommandBuffer, sourceImage s: MPSImage, labels: MPSCNNLossLabels, destinationImage d: MPSImage) { encode(commandBuffer: b, sourceImages: [s], labels: [labels], destinationImages: [d]) }
  open func encode(commandBuffer b: any MTLCommandBuffer, sourceImages s: [MPSImage], labels: [MPSCNNLossLabels]) -> [MPSImage] {
    let d = s.map { destinationImageAllocator.image(for: b, imageDescriptor: MPSImageDescriptor(channelFormat: $0.featureChannelFormat == .none ? .float16 : $0.featureChannelFormat, width: $0.width, height: $0.height, featureChannels: $0.featureChannels, numberOfImages: 1, usage: [.shaderRead, .shaderWrite]), kernel: self) }
    encode(commandBuffer: b, sourceImages: s, labels: labels, destinationImages: d); return d
  }
  open func encode(commandBuffer b: any MTLCommandBuffer, sourceImages s: [MPSImage], labels: [MPSCNNLossLabels], destinationImages d: [MPSImage]) {
    nonisolated(unsafe) let s = s, l = labels, d = d; let loss = loss, weighted = !l.isEmpty && l.allSatisfy { ($0.weightsImage() as MPSImage?) != nil }
    _simRun(b) { loss.batch(s, l.map { $0.labelsImage() }, weighted ? l.map { $0.weightsImage()! } : nil, s.map { _ in loss.weight }) { i, all, slope, _ in
      slope.write(d[i], 0, 0, 0, 0); let to = l[i].lossImage(); (all.data.count > 1 && to.width * to.height * to.featureChannels == 1 ? Tensor(1, 1, 1, data: [all.data.reduce(0, +)]) : all).write(to, 0, 0, 0, 0)
    } }
  }
}
/// Gives the loss. Its gradient is `MPSNNLossGradient`.
open class MPSNNForwardLoss: MPSCNNKernel {
  var loss: Loss
  open var lossType: MPSCNNLossType { loss.type }
  open var reductionType: MPSCNNReductionType { loss.reduction }
  open var numberOfClasses: Int { loss.classes }
  open var reduceAcrossBatch: Bool { loss.wholeBatch }
  open var weight: Float { get { loss.weight } set { loss.weight = newValue } }
  open var labelSmoothing: Float { get { loss.smoothing } set { loss.smoothing = newValue } }
  open var epsilon: Float { get { loss.epsilon } set { loss.epsilon = newValue } }
  open var delta: Float { get { loss.delta } set { loss.delta = newValue } }
  public init(device: any MTLDevice, lossDescriptor: MPSCNNLossDescriptor) { loss = Loss(lossDescriptor); super.init(device: device) }
  open func encodeBatch(commandBuffer b: any MTLCommandBuffer, sourceImages s: [MPSImage], labels t: [MPSImage], weights w: [MPSImage]?, destinationStates: [MPSState]?, destinationImages d: [MPSImage]) { run(b, s, t, w, d, s.map { _ in loss.weight }) }
  open func encodeBatch(commandBuffer b: any MTLCommandBuffer, sourceImages s: [MPSImage], labels: [MPSImage], weights: [MPSImage]?, outStates: UnsafeMutablePointer<NSArray?>?, isTemporary: Bool) -> [MPSImage] {
    let d = results(b, s); encodeBatch(commandBuffer: b, sourceImages: s, labels: labels, weights: weights, destinationStates: nil, destinationImages: d); outStates?.pointee = resultStateBatch(sourceImage: s, sourceStates: nil, destinationImage: d).map { NSArray(array: $0) }; return d
  }
  func results(_ b: any MTLCommandBuffer, _ s: [MPSImage]) -> [MPSImage] {
    s.map { let one = loss.reduction != .none; return destinationImageAllocator.image(for: b, imageDescriptor: MPSImageDescriptor(channelFormat: $0.featureChannelFormat == .none ? .float16 : $0.featureChannelFormat, width: one ? 1 : $0.width, height: one ? 1 : $0.height, featureChannels: one ? 1 : $0.featureChannels, numberOfImages: 1, usage: [.shaderRead, .shaderWrite]), kernel: self) }
  }
  func run(_ b: any MTLCommandBuffer, _ s: [MPSImage], _ t: [MPSImage], _ w: [MPSImage]?, _ d: [MPSImage], _ much: [Float]) { nonisolated(unsafe) let s = s, t = t, w = w, d = d; let loss = loss; _simRun(b) { loss.batch(s, t, w, much) { i, all, _, _ in all.write(d[i], 0, 0, 0, 0) } } }
}
/// The gradient of the results, or with `computeLabelGradients` of the labels. A gradient of one number counts for the whole picture.
open class MPSNNLossGradient: MPSCNNBinaryKernel {
  var loss: Loss
  open var computeLabelGradients = false
  open var lossType: MPSCNNLossType { loss.type }
  open var reductionType: MPSCNNReductionType { loss.reduction }
  open var numberOfClasses: Int { loss.classes }
  open var reduceAcrossBatch: Bool { loss.wholeBatch }
  open var weight: Float { get { loss.weight } set { loss.weight = newValue } }
  open var labelSmoothing: Float { get { loss.smoothing } set { loss.smoothing = newValue } }
  open var epsilon: Float { get { loss.epsilon } set { loss.epsilon = newValue } }
  open var delta: Float { get { loss.delta } set { loss.delta = newValue } }
  public init(device: any MTLDevice, lossDescriptor: MPSCNNLossDescriptor) { loss = Loss(lossDescriptor); super.init(device: device) }
  open func encodeBatch(commandBuffer b: any MTLCommandBuffer, sourceGradients g: [MPSImage], sourceImages s: [MPSImage], labels: [MPSImage], weights: [MPSImage]?, sourceStates: [MPSState]?) -> [MPSImage] {
    let d = results(b, s); encodeBatch(commandBuffer: b, sourceGradients: g, sourceImages: s, labels: labels, weights: weights, sourceStates: sourceStates, destinationGradients: d); return d
  }
  open func encodeBatch(commandBuffer b: any MTLCommandBuffer, sourceGradients g: [MPSImage], sourceImages s: [MPSImage], labels: [MPSImage], weights: [MPSImage]?, sourceStates: [MPSState]?, destinationGradients d: [MPSImage]) { run(b, g, s, labels, weights, d, s.map { _ in loss.weight }) }
  func results(_ b: any MTLCommandBuffer, _ s: [MPSImage]) -> [MPSImage] { s.map { destinationImageAllocator.image(for: b, imageDescriptor: MPSImageDescriptor(channelFormat: $0.featureChannelFormat == .none ? .float16 : $0.featureChannelFormat, width: $0.width, height: $0.height, featureChannels: $0.featureChannels, numberOfImages: 1, usage: [.shaderRead, .shaderWrite]), kernel: self) } }
  func run(_ b: any MTLCommandBuffer, _ g: [MPSImage], _ s: [MPSImage], _ t: [MPSImage], _ w: [MPSImage]?, _ d: [MPSImage], _ much: [Float]) {
    nonisolated(unsafe) let g = g, s = s, t = t, w = w, d = d; let loss = loss, label = computeLabelGradients
    _simRun(b) { loss.batch(s, t, w, much) { i, _, a, c in
      let by = Tensor(g[i], 0); var o = label ? c : a; if by.data.count == o.data.count { for k in o.data.indices { o.data[k] *= by.data[k] } } else if let k = by.data.first, k != 1 { o = o.map { v, _ in v * k } }; o.write(d[i], 0, 0, 0, 0)
    } }
  }
}
