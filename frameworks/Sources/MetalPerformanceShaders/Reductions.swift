import Foundation
import Metal

// Kernels that fold a direction of a picture into one number, and the ones that only move numbers around

public struct MPSImageCoordinate: Sendable { public var x = 0, y = 0, channel = 0; public init() {}; public init(x: Int, y: Int, channel: Int) { self.x = x; self.y = y; self.channel = channel } }

enum Fold: Sendable { case min, max, sum, mean, whereMin, whereMax }
enum Direction: Sendable { case row, column, channels }
extension Fold {
  /// `value` gives number `i` of `n`.
  func callAsFunction(_ n: Int, _ value: (Int) -> Float) -> Float {
    guard n > 0 else { return 0 }
    var r = value(0), at = 0
    for i in 1..<Swift.max(1, n) {
      let v = value(i)
      switch self {
      case .min: r = Swift.min(r, v)
      case .max: r = Swift.max(r, v)
      case .sum, .mean: r += v
      case .whereMin: if v < r { r = v; at = i }
      case .whereMax: if v > r { r = v; at = i }
      }
    }
    switch self { case .whereMin, .whereMax: return Float(at); case .mean: return r / Float(n); default: return r }
  }
}
open class MPSNNReduceUnary: MPSCNNKernel {
  /// The part of the source that counts. Results begin at the first pixel, and the picture made for them is as large as without this.
  open var clipRectSource = MPSRectNoClip
  var way: (Fold, Direction) { (.sum, .row) }
  var factor: Float { 1 }
  override func resultChannels(_ source: Int) -> Int { way.1 == .channels ? 1 : source }
  override open func destinationImageDescriptor(sourceImages all: [MPSImage], sourceStates: [MPSState]?) -> MPSImageDescriptor {
    let d = super.destinationImageDescriptor(sourceImages: all, sourceStates: sourceStates)
    d.width = way.1 == .row ? 1 : all[0].width; d.height = way.1 == .column ? 1 : all[0].height; return d
  }
  override var layer: Layer {
    let (fold, direction) = way, factor = factor; let r = clipRectSource
    return { s, f in
      let x0 = min(max(0, r.origin.x), s.width), y0 = min(max(0, r.origin.y), s.height), w = min(r.size.width, s.width - x0), h = min(r.size.height, s.height - y0), n = s.channels
      return switch direction {
      case .row: Tensor(1, min(h, f.height), n, cost: w) { y, to in for c in 0..<n { to[c] = factor * fold(w) { s[x0 + $0, y0 + y, c] } } }
      case .column: Tensor(min(w, f.width), 1, n, cost: h) { _, to in for x in 0..<min(w, f.width) { for c in 0..<n { to[x * n + c] = factor * fold(h) { s[x0 + x, y0 + $0, c] } } } }
      case .channels: Tensor(min(w, f.width), min(h, f.height), 1, cost: n) { y, to in for x in 0..<min(w, f.width) { to[x] = factor * fold(n) { s[x0 + x, y0 + y, $0] } } }
      }
    }
  }
}
public final class MPSNNReduceRowMin: MPSNNReduceUnary { override var way: (Fold, Direction) { (.min, .row) } }
public final class MPSNNReduceRowMax: MPSNNReduceUnary { override var way: (Fold, Direction) { (.max, .row) } }
public final class MPSNNReduceRowMean: MPSNNReduceUnary { override var way: (Fold, Direction) { (.mean, .row) } }
public final class MPSNNReduceRowSum: MPSNNReduceUnary { override var way: (Fold, Direction) { (.sum, .row) } }
public final class MPSNNReduceColumnMin: MPSNNReduceUnary { override var way: (Fold, Direction) { (.min, .column) } }
public final class MPSNNReduceColumnMax: MPSNNReduceUnary { override var way: (Fold, Direction) { (.max, .column) } }
public final class MPSNNReduceColumnMean: MPSNNReduceUnary { override var way: (Fold, Direction) { (.mean, .column) } }
public final class MPSNNReduceColumnSum: MPSNNReduceUnary { override var way: (Fold, Direction) { (.sum, .column) } }
public final class MPSNNReduceFeatureChannelsMin: MPSNNReduceUnary { override var way: (Fold, Direction) { (.min, .channels) } }
public final class MPSNNReduceFeatureChannelsMax: MPSNNReduceUnary { override var way: (Fold, Direction) { (.max, .channels) } }
public final class MPSNNReduceFeatureChannelsMean: MPSNNReduceUnary { override var way: (Fold, Direction) { (.mean, .channels) } }
public final class MPSNNReduceFeatureChannelsArgumentMin: MPSNNReduceUnary { override var way: (Fold, Direction) { (.whereMin, .channels) } }
public final class MPSNNReduceFeatureChannelsArgumentMax: MPSNNReduceUnary { override var way: (Fold, Direction) { (.whereMax, .channels) } }
public final class MPSNNReduceFeatureChannelsSum: MPSNNReduceUnary {
  public var weight: Float = 1
  override var way: (Fold, Direction) { (.sum, .channels) }
  override var factor: Float { weight }
}

// MARK: Moving numbers

/// Copies a part: `offset` says where it starts, `sourceFeatureChannelOffset` with which channel.
public final class MPSNNSlice: MPSCNNKernel { override var layer: Layer { { s, f in Tensor(f.width, f.height, s.channels) { y, to in for x in 0..<f.width where s.inside(x + f.x, y + f.y) { for c in 0..<s.channels { to[x * s.channels + c] = s[x + f.x, y + f.y, c] } } } } } }
extension Tensor { func inside(_ x: Int, _ y: Int) -> Bool { x >= 0 && y >= 0 && x < width && y < height } }

/// Adds pixels and channels around the source, as `edgeMode` says.
public final class MPSNNPad: MPSCNNKernel {
  public var paddingSizeBefore: MPSImageCoordinate, paddingSizeAfter: MPSImageCoordinate, fillValue: Float = 0
  override func note(_ t: MPSNNGradientState, _ s: MPSImage, _ d: MPSImage) { super.note(t, s, d); let a = paddingSizeBefore; t.offsets = [MPSOffset(x: a.x, y: a.y, z: a.channel)] }
  private let fills: [Float]
  public init(device: any MTLDevice, paddingSizeBefore: MPSImageCoordinate, paddingSizeAfter: MPSImageCoordinate, fillValueArray d: Data?) {
    self.paddingSizeBefore = paddingSizeBefore; self.paddingSizeAfter = paddingSizeAfter
    fills = d.map { d in (0..<d.count / 4).map { i in d.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: i * 4, as: Float.self) } } } ?? []
    super.init(device: device)
  }
  public convenience init(device: any MTLDevice, paddingSizeBefore: MPSImageCoordinate, paddingSizeAfter: MPSImageCoordinate) { self.init(device: device, paddingSizeBefore: paddingSizeBefore, paddingSizeAfter: paddingSizeAfter, fillValueArray: nil) }
  override public convenience init(device: any MTLDevice) { self.init(device: device, paddingSizeBefore: .init(), paddingSizeAfter: .init()) }
  override public func destinationImageDescriptor(sourceImages all: [MPSImage], sourceStates: [MPSState]?) -> MPSImageDescriptor {
    let d = super.destinationImageDescriptor(sourceImages: all, sourceStates: sourceStates), a = paddingSizeBefore, b = paddingSizeAfter
    d.width += a.x + b.x; d.height += a.y + b.y; d.featureChannels += a.channel + b.channel; return d
  }
  override var layer: Layer {
    let a = paddingSizeBefore, b = paddingSizeAfter, fill = fillValue, fills = fills
    return { s, f in let n = s.channels + a.channel + b.channel
      return Tensor(f.width, f.height, n) { y, to in for x in 0..<f.width { for c in 0..<n {
        var u = x - a.x + f.x, v = y - a.y + f.y, k = c - a.channel
        if !s.inside(u, v) || k < 0 || k >= s.channels {
          if f.edge == .zero { continue }
          if f.edge == .constant { to[x * n + c] = fills.isEmpty ? fill : fills[c % fills.count]; continue }
          u = place(u, s.width, f.edge); v = place(v, s.height, f.edge); k = place(k, s.channels, f.edge)
        }
        to[x * n + c] = s[u, v, k]
      } } }
    }
  }
}
/// The same numbers in another shape. Channels count first, then pixels in a row, then rows.
public final class MPSNNReshape: MPSCNNKernel {
  override public func encode(commandBuffer b: any MTLCommandBuffer, sourceImage s: MPSImage, destinationImage d: MPSImage) {
    nonisolated(unsafe) let s = s, d = d
    _simRun(b) { for i in 0..<min(s.numberOfImages, d.numberOfImages) { let t = Tensor(s, i), n = d.width * d.featureChannels; Tensor(d.width, d.height, d.featureChannels) { y, to in for k in 0..<n where y * n + k < t.data.count { to[k] = t.data[y * n + k] } }.write(d, i, 0, 0, 0) } }
  }
  public func encode(commandBuffer b: any MTLCommandBuffer, sourceImage s: MPSImage, reshapedWidth: Int, reshapedHeight: Int, reshapedFeatureChannels: Int) -> MPSImage {
    let d = destinationImageDescriptor(sourceImages: [s], sourceStates: nil); (d.width, d.height, d.featureChannels) = (reshapedWidth, reshapedHeight, reshapedFeatureChannels)
    let to = destinationImageAllocator.image(for: b, imageDescriptor: d, kernel: self); encode(commandBuffer: b, sourceImage: s, destinationImage: to); return to
  }
  public func encodeBatch(commandBuffer: any MTLCommandBuffer, sourceImages: [MPSImage], reshapedWidth: Int, reshapedHeight: Int, reshapedFeatureChannels: Int) -> [MPSImage] {
    sourceImages.map { encode(commandBuffer: commandBuffer, sourceImage: $0, reshapedWidth: reshapedWidth, reshapedHeight: reshapedHeight, reshapedFeatureChannels: reshapedFeatureChannels) }
  }
}

/// Between the four pixels around a place, all channels. Beyond the edge there are zeros, or what the edge mode says.
private func between(_ s: Tensor, _ u: Float, _ v: Float, _ edge: MPSImageEdgeMode, _ to: UnsafeMutablePointer<Float>) {
  guard abs(u) < 1e6, abs(v) < 1e6 else { return }
  let x = u.rounded(.down), y = v.rounded(.down), i = Int(x), j = Int(y), p = u - x, q = v - y, n = s.channels
  for (a, b, w) in [(i, j, (1 - p) * (1 - q)), (i + 1, j, p * (1 - q)), (i, j + 1, (1 - p) * q), (i + 1, j + 1, p * q)] where w > 0 {
    var a = a, b = b
    if !s.inside(a, b) { if edge == .zero || edge == .constant { continue }; a = place(a, s.width, edge); b = place(b, s.height, edge) }
    for c in 0..<n { to[c] += w * s[a, b, c] }
  }
}
public final class MPSNNResizeBilinear: MPSCNNKernel {
  public let resizeWidth: Int, resizeHeight: Int, alignCorners: Bool
  public init(device: any MTLDevice, resizeWidth: Int, resizeHeight: Int, alignCorners: Bool) { self.resizeWidth = resizeWidth; self.resizeHeight = resizeHeight; self.alignCorners = alignCorners; super.init(device: device) }
  override public func destinationImageDescriptor(sourceImages all: [MPSImage], sourceStates: [MPSState]?) -> MPSImageDescriptor { let d = super.destinationImageDescriptor(sourceImages: all, sourceStates: sourceStates); d.width = resizeWidth; d.height = resizeHeight; return d }
  override var layer: Layer {
    let w = resizeWidth, h = resizeHeight, align = alignCorners
    return { s, f in
      func step(_ from: Int, _ to: Int) -> Float { align && to > 1 ? Float(from - 1) / Float(to - 1) : Float(from) / Float(to) }
      let a = step(s.width, w), b = step(s.height, h)
      return Tensor(f.width, f.height, s.channels, cost: 4) { y, to in for x in 0..<f.width { between(s, Float(x + f.x) * a, Float(y + f.y) * b, f.edge, to + x * s.channels) } }
    }
  }
}
/// Every region becomes a picture of its own. Regions count from 0 to 1 over the source, from the middle of its first pixel to the middle of its last.
public final class MPSNNCropAndResizeBilinear: MPSCNNKernel {
  public let resizeWidth: Int, resizeHeight: Int, numberOfRegions: Int, regions: UnsafePointer<MPSRegion>
  public init(device: any MTLDevice, resizeWidth: Int, resizeHeight: Int, numberOfRegions n: Int, regions r: UnsafePointer<MPSRegion>) {
    self.resizeWidth = resizeWidth; self.resizeHeight = resizeHeight; numberOfRegions = n
    let p = UnsafeMutablePointer<MPSRegion>.allocate(capacity: max(1, n)); p.initialize(from: r, count: n); regions = UnsafePointer(p); super.init(device: device)
  }
  deinit { regions.deallocate() }
  override public func destinationImageDescriptor(sourceImages all: [MPSImage], sourceStates: [MPSState]?) -> MPSImageDescriptor { let d = super.destinationImageDescriptor(sourceImages: all, sourceStates: sourceStates); d.width = resizeWidth; d.height = resizeHeight; d.numberOfImages = numberOfRegions; return d }
  override public func encode(commandBuffer b: any MTLCommandBuffer, sourceImage s: MPSImage, destinationImage d: MPSImage) {
    let all = Array(UnsafeBufferPointer(start: regions, count: numberOfRegions)), w = resizeWidth, h = resizeHeight, z = offset.z, edge = edgeMode; nonisolated(unsafe) let s = s, d = d
    _simRun(b) {
      let t = Tensor(s, z)
      for (i, r) in all.enumerated() where i < d.numberOfImages {
        @Sendable func at(_ k: Int, _ n: Int, _ start: Double, _ size: Double, _ whole: Int) -> Float { Float((start + (n > 1 ? size * Double(k) / Double(n - 1) : size / 2)) * Double(whole - 1)) }
        Tensor(w, h, t.channels, cost: 4) { y, to in for x in 0..<w { between(t, at(x, w, r.origin.x, r.size.width, t.width), at(y, h, r.origin.y, r.size.height, t.height), edge, to + x * t.channels) } }.write(d, i, 0, 0, 0)
      }
    }
  }
}

// MARK: Comparing, channels with each other, chance

public enum MPSNNComparisonType: UInt, Sendable { case equal, notEqual, less, lessOrEqual, greater, greaterOrEqual }
/// 1 where the comparison is true, 0 elsewhere
public final class MPSNNCompare: MPSCNNArithmetic {
  /// Numbers closer than this count as equal.
  public var comparisonType = MPSNNComparisonType.equal, threshold: Float = 0
  override var combine: @Sendable (Float, Float) -> Float {
    let t = comparisonType, near = threshold
    return scaled { a, b in
      let same = abs(a - b) <= near
      let yes = switch t { case .equal: same; case .notEqual: !same; case .less: a < b; case .lessOrEqual: a <= b; case .greater: a > b; case .greaterOrEqual: a >= b }
      return yes ? 1 : 0
    }
  }
}
/// How much each channel is like each other one: the picture is one pixel high, with a column for each channel.
public final class MPSNNGramMatrixCalculation: MPSCNNKernel {
  public var alpha: Float
  public init(device: any MTLDevice, alpha: Float) { self.alpha = alpha; super.init(device: device) }
  override public convenience init(device: any MTLDevice) { self.init(device: device, alpha: 1) }
  override public func destinationImageDescriptor(sourceImages all: [MPSImage], sourceStates: [MPSState]?) -> MPSImageDescriptor { let d = super.destinationImageDescriptor(sourceImages: all, sourceStates: sourceStates); d.width = all[0].featureChannels; d.height = 1; d.featureChannels = all[0].featureChannels; return d }
  override var layer: Layer {
    let alpha = alpha
    return { s, _ in let n = s.channels, count = s.width * s.height; return Tensor(n, 1, n, cost: count * n) { _, to in for a in 0..<n { for b in 0..<n { var sum: Float = 0; for i in 0..<count { sum += s.data[i * n + a] * s.data[i * n + b] }; to[a * n + b] = alpha * sum } } } }
  }
}
/// Leaves out numbers by chance, and makes the others larger to match. Every run leaves out others; which ones differs from Apple's.
public final class MPSCNNDropout: MPSCNNKernel {
  public let keepProbability: Float, seed: Int, maskStrideInPixels: MTLSize
  private var runs: UInt64 = 0
  override func newState() -> MPSNNGradientState { MPSCNNDropoutGradientState(resources: nil) }
  override func note(_ t: MPSNNGradientState, _ s: MPSImage, _ d: MPSImage) { super.note(t, s, d); (t as? MPSCNNDropoutGradientState)?.chance = chance(max(1, d.dropped)) }
  override public func encode(commandBuffer b: any MTLCommandBuffer, sourceImage s: MPSImage, destinationImage d: MPSImage) { super.encode(commandBuffer: b, sourceImage: s, destinationImage: d); d.dropped = runs }
  /// Says which numbers stay in a run.
  private func chance(_ run: UInt64) -> @Sendable (Int, Int, Int) -> Bool {
    let start = UInt64(bitPattern: Int64(seed)) &* 0x9e37_79b9_7f4a_7c15 &+ run, keep = keepProbability, step = (max(1, maskStrideInPixels.width), max(1, maskStrideInPixels.height), max(1, maskStrideInPixels.depth))
    return { x, y, c in
      var h = start; for k in [x / step.0, y / step.1, c / step.2] { h = (h ^ UInt64(k)) &* 0xbf58_476d_1ce4_e5b9; h ^= h >> 29 }; h = h &* 0x94d0_49bb_1331_11eb; h ^= h >> 32
      return Float(h & 0xff_ffff) / 0x1p24 < keep
    }
  }
  public init(device: any MTLDevice, keepProbability: Float, seed: Int, maskStrideInPixels: MTLSize) { self.keepProbability = keepProbability; self.seed = seed; self.maskStrideInPixels = maskStrideInPixels; super.init(device: device) }
  override var layer: Layer {
    runs += 1; let stays = chance(runs), keep = keepProbability
    return { s, f in Tensor(f.width, f.height, s.channels) { y, to in for x in 0..<f.width where s.inside(x + f.x, y + f.y) { for c in 0..<s.channels where stays(x, y, c) { to[x * s.channels + c] = s[x + f.x, y + f.y, c] / keep } } } }
  }
}
public protocol MPSCNNGroupNormalizationDataSource: NSObjectProtocol {
  var numberOfFeatureChannels: Int { get }
  var numberOfGroups: Int { get set }
  func gamma() -> UnsafeMutablePointer<Float>?
  func beta() -> UnsafeMutablePointer<Float>?
  func label() -> String?
  func epsilon() -> Float
  func updateGammaAndBeta(withGroupNormalizationStateBatch groupNormalizationStateBatch: [MPSCNNGroupNormalizationGradientState]) -> Bool
  func updateGammaAndBeta(with commandBuffer: any MTLCommandBuffer, groupNormalizationStateBatch: [MPSCNNGroupNormalizationGradientState]) -> MPSCNNNormalizationGammaAndBetaState?
}
extension MPSCNNGroupNormalizationDataSource {
  public func epsilon() -> Float { .ulpOfOne }
  public func updateGammaAndBeta(withGroupNormalizationStateBatch groupNormalizationStateBatch: [MPSCNNGroupNormalizationGradientState]) -> Bool { false }
  public func updateGammaAndBeta(with commandBuffer: any MTLCommandBuffer, groupNormalizationStateBatch: [MPSCNNGroupNormalizationGradientState]) -> MPSCNNNormalizationGammaAndBetaState? { nil }
}
/// Every group of channels gets the mean 0 and the spread 1, in each picture by itself.
public final class MPSCNNGroupNormalization: MPSCNNKernel {
  public private(set) var dataSource: any MPSCNNGroupNormalizationDataSource
  public var epsilon: Float
  let box = NormalBox()
  public func reloadGammaAndBeta(with b: any MTLCommandBuffer, gammaAndBetaState t: MPSCNNNormalizationGammaAndBetaState) { t.load(b, box) }
  override func newState() -> MPSNNGradientState { MPSCNNGroupNormalizationGradientState(self) }
  override public func resultState(sourceImage s: MPSImage, sourceStates: [MPSState]?, destinationImage d: MPSImage) -> MPSCNNGroupNormalizationGradientState? { super.resultState(sourceImage: s, sourceStates: sourceStates, destinationImage: d) as? MPSCNNGroupNormalizationGradientState }
  override public func temporaryResultState(commandBuffer: any MTLCommandBuffer, sourceImage s: MPSImage, sourceStates: [MPSState]?, destinationImage d: MPSImage) -> MPSCNNGroupNormalizationGradientState? { super.temporaryResultState(commandBuffer: commandBuffer, sourceImage: s, sourceStates: sourceStates, destinationImage: d) as? MPSCNNGroupNormalizationGradientState }
  public init(device: any MTLDevice, dataSource s: any MPSCNNGroupNormalizationDataSource) { dataSource = s; epsilon = s.epsilon(); super.init(device: device); reloadGammaAndBetaFromDataSource() }
  public func reloadGammaAndBetaFromDataSource() {
    let n = dataSource.numberOfFeatureChannels; func all(_ p: UnsafeMutablePointer<Float>?, _ other: Float) -> [Float] { p.map { Array(UnsafeBufferPointer(start: $0, count: n)) } ?? Array(repeating: other, count: n) }
    box.gamma = all(dataSource.gamma(), 1); box.beta = all(dataSource.beta(), 0)
  }
  override var layer: Layer {
    let box = box, e = epsilon, groups = max(1, dataSource.numberOfGroups)
    return { s, f in let g = box.gamma, b = box.beta
      let n = s.channels, size = max(1, n / groups), all = (n + size - 1) / size; var mean = [Float](repeating: 0, count: all), spread = mean, count = mean
      for i in 0..<s.data.count { mean[i % n / size] += s.data[i]; count[i % n / size] += 1 }
      for k in 0..<all { mean[k] /= max(1, count[k]) }
      for i in 0..<s.data.count { let d = s.data[i] - mean[i % n / size]; spread[i % n / size] += d * d }
      let m = mean, scale = zip(spread, count).map { 1 / ($0 / max(1, $1) + e).squareRoot() }
      return Tensor(f.width, f.height, n) { y, to in for x in 0..<f.width where s.inside(x + f.x, y + f.y) { for c in 0..<n { to[x * n + c] = (s[x + f.x, y + f.y, c] - m[c / size]) * scale[c / size] * g[c] + b[c] } } }
    }
  }
}

// MARK: Two pictures

/// Folds all channels of the source, times the ones of a second picture, into one.
open class MPSNNReduceBinary: MPSCNNBinaryKernel {
  open var primarySourceClipRect = MPSRectNoClip, secondarySourceClipRect = MPSRectNoClip
  func finish(_ sum: Float, _ weights: Int, _ all: Int) -> Float { sum }
  override open func destinationImageDescriptor(forSourceImages all: [MPSImage], sourceStates: [MPSState]?) -> MPSImageDescriptor { let d = super.destinationImageDescriptor(forSourceImages: all, sourceStates: sourceStates); d.width = all[0].width; d.height = all[0].height; d.featureChannels = 1; return d }
  override open func encode(commandBuffer b: any MTLCommandBuffer, primaryImage p: MPSImage, secondaryImage s: MPSImage, destinationImage d: MPSImage) {
    nonisolated(unsafe) let p = p, s = s, d = d, me = self; let one = primarySourceClipRect.origin, two = secondarySourceClipRect.origin
    _simRun(b) { for i in 0..<min(p.numberOfImages, d.numberOfImages) {
      let a = Tensor(p, i), w = Tensor(s, min(i, s.numberOfImages - 1)), n = min(a.channels, w.channels)
      Tensor(d.width, d.height, 1, cost: n) { y, to in for x in 0..<d.width where a.inside(x + one.x, y + one.y) {
        let u = w.width == 1 ? 0 : x + two.x, v = w.height == 1 ? 0 : y + two.y; guard w.inside(u, v) else { continue }
        var sum: Float = 0, count = 0; for c in 0..<n { let k = w[u, v, c]; sum += a[x + one.x, y + one.y, c] * k; if k != 0 { count += 1 } }; to[x] = me.finish(sum, count, n)
      } }.write(d, i, 0, 0, 0)
    } }
  }
}
public final class MPSNNReduceFeatureChannelsAndWeightsMean: MPSNNReduceBinary { override func finish(_ sum: Float, _ weights: Int, _ all: Int) -> Float { sum / Float(max(1, all)) } }
public final class MPSNNReduceFeatureChannelsAndWeightsSum: MPSNNReduceBinary {
  public let doWeightedSumByNonZeroWeights: Bool
  public init(device: any MTLDevice, doWeightedSumByNonZeroWeights: Bool) { self.doWeightedSumByNonZeroWeights = doWeightedSumByNonZeroWeights; super.init(device: device) }
  override public convenience init(device: any MTLDevice) { self.init(device: device, doWeightedSumByNonZeroWeights: false) }
  override func finish(_ sum: Float, _ weights: Int, _ all: Int) -> Float { doWeightedSumByNonZeroWeights ? sum / Float(max(1, weights)) : sum }
}
/// Reads the primary picture where the secondary one says: channel 0 is x, 1 is y. They count in pixels from the pixel's own place, or with `useGridValueAsInputCoordinate` from -1 to 1 over the whole picture.
public final class MPSNNGridSample: MPSCNNBinaryKernel {
  public var useGridValueAsInputCoordinate = false
  override public func destinationImageDescriptor(forSourceImages all: [MPSImage], sourceStates: [MPSState]?) -> MPSImageDescriptor { let d = super.destinationImageDescriptor(forSourceImages: all, sourceStates: sourceStates); d.width = all[1].width; d.height = all[1].height; d.featureChannels = all[0].featureChannels; return d }
  override public func encode(commandBuffer b: any MTLCommandBuffer, primaryImage p: MPSImage, secondaryImage s: MPSImage, destinationImage d: MPSImage) {
    nonisolated(unsafe) let p = p, s = s, d = d; let whole = useGridValueAsInputCoordinate, edge = primaryEdgeMode
    _simRun(b) { for i in 0..<min(p.numberOfImages, d.numberOfImages) {
      let a = Tensor(p, i), g = Tensor(s, min(i, s.numberOfImages - 1)); guard g.channels > 1 else { return }
      Tensor(min(d.width, g.width), min(d.height, g.height), a.channels, cost: 4) { y, to in for x in 0..<min(d.width, g.width) { between(a, whole ? ((g[x, y, 0] + 1) * Float(a.width) - 1) / 2 : g[x, y, 0] + Float(x), whole ? ((g[x, y, 1] + 1) * Float(a.height) - 1) / 2 : g[x, y, 1] + Float(y), edge, to + x * a.channels) } }.write(d, i, 0, 0, 0)
    } }
  }
}
