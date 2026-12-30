import Foundation
import Metal

// Arrays whose numbers are stored small, and layers with weights of one bit. The documentation names all of this without
// saying how it works. The order of the sources is a guess, taken from the names and from what MPSGraph does.

public struct MPSNDArrayQuantizationScheme: RawRepresentable, Hashable, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let none = Self(rawValue: 0), typeAffine = Self(rawValue: 1), typeLUT = Self(rawValue: 2) }
open class MPSNDArrayQuantizationDescriptor: NSObject, NSCopying {
  public internal(set) var quantizationDataType: MPSDataType, quantizationScheme: MPSNDArrayQuantizationScheme
  init(_ t: MPSDataType, _ s: MPSNDArrayQuantizationScheme) { quantizationDataType = t; quantizationScheme = s }
  open func copy(with zone: NSZone? = nil) -> Any { MPSNDArrayQuantizationDescriptor(quantizationDataType, quantizationScheme) }
  /// How many sources follow the numbers
  var more: Int { 0 }
  func open(_ s: [MPSNDArray]) -> (sizes: [Int], numbers: [Float]) { (s[0].sizes, s[0].numbers()) }
}
/// scale · (number - zero point) + smallest value. Each source has one number for the whole array, or for a block of it.
public final class MPSNDArrayAffineQuantizationDescriptor: MPSNDArrayQuantizationDescriptor {
  public var hasZeroPoint: Bool, hasMinValue: Bool
  /// The zero point is the middle of what the type can hold.
  public var implicitZeroPoint = false
  public init(dataType: MPSDataType, hasZeroPoint: Bool, hasMinValue: Bool) { self.hasZeroPoint = hasZeroPoint; self.hasMinValue = hasMinValue; super.init(dataType, .typeAffine) }
  public convenience init() { self.init(dataType: .uInt4, hasZeroPoint: false, hasMinValue: false) }
  override public func copy(with zone: NSZone? = nil) -> Any { let d = MPSNDArrayAffineQuantizationDescriptor(dataType: quantizationDataType, hasZeroPoint: hasZeroPoint, hasMinValue: hasMinValue); d.implicitZeroPoint = implicitZeroPoint; return d }
  override var more: Int { 1 + (hasZeroPoint ? 1 : 0) + (hasMinValue ? 1 : 0) }
  override func open(_ s: [MPSNDArray]) -> (sizes: [Int], numbers: [Float]) {
    let q = s[0], sizes = q.sizes, v = q.numbers(), scale = s[1], zero = hasZeroPoint ? s[2] : nil, low = hasMinValue ? s[hasZeroPoint ? 3 : 2] : nil
    let middle: Float = implicitZeroPoint && q.dataType.rawValue & MPSDataType.signedBit.rawValue == 0 ? Float(1 << (q.dataType.bits - 1)) : 0, k = scale.numbers(), z = zero?.numbers(), m = low?.numbers()
    return (sizes, v.indices.map { i in k[block(i, sizes, scale.sizes)] * (v[i] - (z.map { $0[block(i, sizes, zero!.sizes)] } ?? middle)) + (m.map { $0[block(i, sizes, low!.sizes)] } ?? 0) })
  }
}
/// Numbers are places in a table. Its dimensions, the innermost first: the numbers of one entry, the entries, then the blocks of the array.
public final class MPSNDArrayLUTQuantizationDescriptor: MPSNDArrayQuantizationDescriptor {
  let axis: Int?
  public init(dataType: MPSDataType) { axis = nil; super.init(dataType, .typeLUT) }
  /// Entries hold several numbers, which lie along this axis of the result.
  public init(dataType: MPSDataType, vectorAxis: Int) { axis = vectorAxis; super.init(dataType, .typeLUT) }
  override public func copy(with zone: NSZone? = nil) -> Any { axis.map { MPSNDArrayLUTQuantizationDescriptor(dataType: quantizationDataType, vectorAxis: $0) } ?? MPSNDArrayLUTQuantizationDescriptor(dataType: quantizationDataType) }
  override var more: Int { 1 }
  override func open(_ s: [MPSNDArray]) -> (sizes: [Int], numbers: [Float]) { looked(s[0], s[1], axis) }
}
/// The place in an array of blocks that belongs to a place in the whole array
private func block(_ i: Int, _ sizes: [Int], _ blocks: [Int]) -> Int {
  var rest = i, at = 0, step = 1; for d in sizes.indices { let k = rest % sizes[d]; rest /= sizes[d]; let n = d < blocks.count ? blocks[d] : 1; at += min(n - 1, k * n / sizes[d]) * step; step *= n }; return at
}
private func looked(_ q: MPSNDArray, _ table: MPSNDArray, _ axis: Int?) -> (sizes: [Int], numbers: [Float]) {
  let entries = 1 << min(16, q.dataType.bits), t = table.numbers(), v = q.numbers(); var shape = table.sizes; if axis == nil, shape[0] == entries, shape.count == 1 || shape[1] != entries { shape.insert(1, at: 0) }
  let each = shape[0], blocks = Array(shape.dropFirst(2)); var sizes = q.sizes
  func entry(_ i: Int) -> Int { (block(i, q.sizes, blocks) * entries + Int(v[i])) * each }
  guard let axis, each > 1 else { return (sizes, v.indices.map { let k = entry($0); return k < t.count ? t[k] : 0 }) }
  while sizes.count <= axis { sizes.append(1) }; let before = sizes[..<axis].reduce(1, *), n = sizes[axis], after = sizes[(axis + 1)...].reduce(1, *); sizes[axis] = n * each; var r: [Float] = []; r.reserveCapacity(v.count * each)
  for a in 0..<after { for k in 0..<n { for e in 0..<each { for b in 0..<before { let from = entry((a * n + k) * before + b) + e; r.append(from < t.count ? t[from] : 0) } } } }
  return (sizes, r)
}
public class _MPSNDArrayDequantize: MPSNDArrayMultiaryKernel {
  var rule: MPSNDArrayQuantizationDescriptor { fatalError() }
  override func resultSizes(_ s: [MPSNDArray]) -> [Int] { s[0].sizes }
  override public func destinationArrayDescriptor(forSourceArrays s: [MPSNDArray], sourceState: MPSState?) -> MPSNDArrayDescriptor { MPSNDArrayDescriptor(s[1].dataType, resultSizes(s)) }
  override var work: @Sendable ([MPSNDArray], MPSNDArray) -> Void { nonisolated(unsafe) let rule = rule; return { s, d in d.fill(rule.open(s).numbers) } }
}
/// Sources: the numbers, their scale, then a zero point and a smallest value if the descriptor says so
public final class MPSNDArrayAffineInt4Dequantize: _MPSNDArrayDequantize {
  private let d: MPSNDArrayAffineQuantizationDescriptor
  public init(device: any MTLDevice, quantizationDescriptor: MPSNDArrayAffineQuantizationDescriptor) { d = quantizationDescriptor.copy() as! MPSNDArrayAffineQuantizationDescriptor; super.init(device: device, sourceCount: 1 + d.more) }
  override var rule: MPSNDArrayQuantizationDescriptor { d }
}
/// Sources: places and the table
public final class MPSNDArrayLUTDequantize: _MPSNDArrayDequantize {
  public init(device: any MTLDevice) { super.init(device: device, sourceCount: 2) }
  override var rule: MPSNDArrayQuantizationDescriptor { MPSNDArrayLUTQuantizationDescriptor(dataType: .uInt4) }
}
public final class MPSNDArrayVectorLUTDequantize: _MPSNDArrayDequantize {
  public var vectorAxis: Int
  public init(device: any MTLDevice, axis: Int) { vectorAxis = axis; super.init(device: device, sourceCount: 2) }
  override var rule: MPSNDArrayQuantizationDescriptor { MPSNDArrayLUTQuantizationDescriptor(dataType: .uInt4, vectorAxis: vectorAxis) }
  override func resultSizes(_ s: [MPSNDArray]) -> [Int] { var r = s[0].sizes; while r.count <= vectorAxis { r.append(1) }; r[vectorAxis] *= s[1].sizes[0]; return r }
}
/// Sources: left, right, what the left side needs, then what the right side needs. A side without a descriptor holds plain numbers.
public final class MPSNDArrayQuantizedMatrixMultiplication: MPSNDArrayMatrixMultiplication {
  private let left: MPSNDArrayQuantizationDescriptor?, right: MPSNDArrayQuantizationDescriptor?
  public init(device: any MTLDevice, leftQuantizationDescriptor l: MPSNDArrayQuantizationDescriptor?, rightQuantizationDescriptor r: MPSNDArrayQuantizationDescriptor?) { left = l.map { $0.copy() as! MPSNDArrayQuantizationDescriptor }; right = r.map { $0.copy() as! MPSNDArrayQuantizationDescriptor }; super.init(device: device, sourceCount: 2 + (l?.more ?? 0) + (r?.more ?? 0)) }
  override public func destinationArrayDescriptor(forSourceArrays s: [MPSNDArray], sourceState: MPSState?) -> MPSNDArrayDescriptor { MPSNDArrayDescriptor(left == nil ? s[0].dataType : right == nil ? s[1].dataType : s[2].dataType, resultSizes(s)) }
  override var work: @Sendable ([MPSNDArray], MPSNDArray) -> Void {
    nonisolated(unsafe) let left = left, right = right; let device = device, multiply = super.work, n = left?.more ?? 0
    return { s, d in
      func open(_ a: MPSNDArray, _ q: MPSNDArrayQuantizationDescriptor?, _ from: Int) -> MPSNDArray {
        guard let q else { return a }; let o = q.open([a] + s[from..<from + q.more]), r = MPSNDArray(device: device, descriptor: MPSNDArrayDescriptor(.float32, o.sizes)); r.fill(o.numbers); return r
      }
      multiply([open(s[0], left, 2), open(s[1], right, 2 + n)], d)
    }
  }
}

// MARK: Weights of one bit

public enum MPSCNNBinaryConvolutionFlags: UInt, Sendable { case none = 0, useBetaScaling }
public enum MPSCNNBinaryConvolutionType: UInt, Sendable { case binaryWeights = 0, XNOR, AND }
/// `scaleValue` changes nothing, as measured on Apple's simulator, and `useBetaScaling` only counts where the source turns into bits.
/// Weights are bits: the source channels of a pixel fill whole 32-bit words, the first channel in the lowest bit. A bit stands
/// for 1 or -1, and with `AND` for 1 or 0. `XNOR` and `AND` turn the source into bits too, after its scale and bias.
open class MPSCNNBinaryConvolution: MPSCNNKernel {
  let descriptor: MPSCNNConvolutionDescriptor, type: MPSCNNBinaryConvolutionType, bits: [Float], outBias: [Float]?, outScale: [Float]?, inBias: [Float]?, inScale: [Float]?, scale: Float, beta: Bool
  open var inputFeatureChannels: Int { descriptor.inputFeatureChannels }
  open var outputFeatureChannels: Int { descriptor.outputFeatureChannels }
  init(_ device: any MTLDevice, _ s: any MPSCNNConvolutionDataSource, _ ob: UnsafePointer<Float>?, _ os: UnsafePointer<Float>?, _ ib: UnsafePointer<Float>?, _ i: UnsafePointer<Float>?, _ scale: Float, _ t: MPSCNNBinaryConvolutionType, _ f: MPSCNNBinaryConvolutionFlags) {
    let d = s.descriptor().copy() as! MPSCNNConvolutionDescriptor, ins = d.inputFeatureChannels, words = (ins + 31) / 32; descriptor = d; type = t; self.scale = scale; beta = f == .useBetaScaling && t != .binaryWeights
    guard s.load() else { fatalError("the weights of \(s.label() ?? "\(Swift.type(of: s))") can't be loaded") }
    let p = UnsafeRawPointer(s.weights()), pixels = d.outputFeatureChannels * d.kernelHeight * d.kernelWidth, no: Float = t == .AND ? 0 : -1
    bits = (0..<pixels * ins).map { k in p.loadUnaligned(fromByteOffset: (k / ins * words + k % ins / 32) * 4, as: UInt32.self) >> UInt32(k % ins % 32) & 1 == 1 ? 1 : no }
    func all(_ p: UnsafePointer<Float>?, _ n: Int) -> [Float]? { p.map { Array(UnsafeBufferPointer(start: $0, count: n)) } }
    outBias = all(ob, d.outputFeatureChannels) ?? all(s.biasTerms().map { UnsafePointer($0) }, d.outputFeatureChannels); outScale = all(os, d.outputFeatureChannels); inBias = all(ib, ins); inScale = all(i, ins); s.purge()
    super.init(device: device); (kernelWidth, kernelHeight, strideInPixelsX, strideInPixelsY, dilationRateX, dilationRateY) = (d.kernelWidth, d.kernelHeight, d.strideInPixelsX, d.strideInPixelsY, d.dilationRateX, d.dilationRateY)
  }
  public convenience init(device: any MTLDevice, convolutionData: any MPSCNNConvolutionDataSource, scaleValue: Float, type: MPSCNNBinaryConvolutionType, flags: MPSCNNBinaryConvolutionFlags) { self.init(device, convolutionData, nil, nil, nil, nil, scaleValue, type, flags) }
  public convenience init(device: any MTLDevice, convolutionData: any MPSCNNConvolutionDataSource, outputBiasTerms: UnsafePointer<Float>?, outputScaleTerms: UnsafePointer<Float>?, inputBiasTerms: UnsafePointer<Float>?, inputScaleTerms: UnsafePointer<Float>?, type: MPSCNNBinaryConvolutionType, flags: MPSCNNBinaryConvolutionFlags) { self.init(device, convolutionData, outputBiasTerms, outputScaleTerms, inputBiasTerms, inputScaleTerms, 1, type, flags) }
  override func resultChannels(_ source: Int) -> Int { outputFeatureChannels }
  override var layer: Layer {
    let d = descriptor.copy() as! MPSCNNConvolutionDescriptor; d.fusedNeuronDescriptor = .init(.none)
    let sum = bits.withUnsafeBufferPointer { MPSCNNConvolution(device: device, convolutionDescriptor: d, kernelWeights: $0.baseAddress!, biasTerms: nil, flags: .none).convolve(neuron: false) }
    let ones = [Float](repeating: 1 / Float(bits.count / d.outputFeatureChannels), count: bits.count / d.outputFeatureChannels), one = d.copy() as! MPSCNNConvolutionDescriptor; one.outputFeatureChannels = 1
    let mean = ones.withUnsafeBufferPointer { MPSCNNConvolution(device: device, convolutionDescriptor: one, kernelWeights: $0.baseAddress!, biasTerms: nil, flags: .none).convolve(neuron: false) }
    let bend = descriptor.neuronType() == .none ? nil : descriptor.fusedNeuronDescriptor.function, bias = outBias, times = outScale, ib = inBias, i = inScale, sign = type != .binaryWeights, no: Float = type == .AND ? 0 : -1, beta = beta
    return { s, f in
      let moved = ib == nil && i == nil ? s : s.map { v, c in v * (i?[c] ?? 1) + (ib?[c] ?? 0) }, r = sum(sign ? moved.map { v, _ in v >= 0 ? 1 : no } : moved, f), size = beta ? mean(moved.map { v, _ in abs(v) }, f) : nil, n = r.channels
      return Tensor(r.width, r.height, n) { y, to in for x in 0..<r.width { for c in 0..<n { let v = r[x, y, c] * (times?[c] ?? 1) * (size?[x, y, 0] ?? 1) + (bias?[c] ?? 0); to[x * n + c] = bend.map { $0(v, c) } ?? v } } }
    }
  }
}
open class MPSCNNBinaryFullyConnected: MPSCNNBinaryConvolution {
  override init(_ device: any MTLDevice, _ s: any MPSCNNConvolutionDataSource, _ ob: UnsafePointer<Float>?, _ os: UnsafePointer<Float>?, _ ib: UnsafePointer<Float>?, _ i: UnsafePointer<Float>?, _ scale: Float, _ t: MPSCNNBinaryConvolutionType, _ f: MPSCNNBinaryConvolutionFlags) {
    super.init(device, s, ob, os, ib, i, scale, t, f); offset = MPSOffset(x: kernelWidth / 2, y: kernelHeight / 2, z: 0); padding = MPSNNDefaultPadding(method: .validOnly)
  }
}
open class MPSCNNBinaryConvolutionNode: MPSNNFilterNode {
  let make: (any MTLDevice) -> MPSCNNBinaryConvolution
  init(_ s: MPSNNImageNode, _ make: @escaping (any MTLDevice) -> MPSCNNBinaryConvolution) { self.make = make; super.init(sources: [s]) }
  public convenience init(source: MPSNNImageNode, weights w: any MPSCNNConvolutionDataSource, scaleValue: Float, type: MPSCNNBinaryConvolutionType, flags: MPSCNNBinaryConvolutionFlags) { self.init(source) { MPSCNNBinaryConvolution($0, w, nil, nil, nil, nil, scaleValue, type, flags) } }
  public convenience init(source: MPSNNImageNode, weights w: any MPSCNNConvolutionDataSource, outputBiasTerms ob: UnsafePointer<Float>?, outputScaleTerms os: UnsafePointer<Float>?, inputBiasTerms ib: UnsafePointer<Float>?, inputScaleTerms i: UnsafePointer<Float>?, type: MPSCNNBinaryConvolutionType, flags: MPSCNNBinaryConvolutionFlags) { self.init(source) { MPSCNNBinaryConvolution($0, w, ob, os, ib, i, 1, type, flags) } }
  override func step(_ d: any MTLDevice) -> Step { kernel(make(d)) }
}
public final class MPSCNNBinaryFullyConnectedNode: MPSCNNBinaryConvolutionNode {
  override init(_ s: MPSNNImageNode, _ make: @escaping (any MTLDevice) -> MPSCNNBinaryConvolution) { super.init(s, make); paddingPolicy = MPSNNDefaultPadding(method: .validOnly) }
  public convenience init(source: MPSNNImageNode, weights w: any MPSCNNConvolutionDataSource, scaleValue: Float, type: MPSCNNBinaryConvolutionType, flags: MPSCNNBinaryConvolutionFlags) { self.init(source) { MPSCNNBinaryFullyConnected($0, w, nil, nil, nil, nil, scaleValue, type, flags) } }
  public convenience init(source: MPSNNImageNode, weights w: any MPSCNNConvolutionDataSource, outputBiasTerms ob: UnsafePointer<Float>?, outputScaleTerms os: UnsafePointer<Float>?, inputBiasTerms ib: UnsafePointer<Float>?, inputScaleTerms i: UnsafePointer<Float>?, type: MPSCNNBinaryConvolutionType, flags: MPSCNNBinaryConvolutionFlags) { self.init(source) { MPSCNNBinaryFullyConnected($0, w, ob, os, ib, i, 1, type, flags) } }
}

// MARK: Two pictures against each other

/// How well the surroundings of a pixel fit those that lie a few steps away in the second picture: for each step a channel with
/// the sum of the products of all channels. The rows of the window come one after the other.
public final class MPSNNLocalCorrelation: MPSNNReduceBinary {
  public var windowInX: Int, windowInY: Int, strideInX: Int, strideInY: Int
  public init(device: any MTLDevice, windowInX: Int, windowInY: Int, strideInX: Int, strideInY: Int) { self.windowInX = windowInX; self.windowInY = windowInY; self.strideInX = strideInX; self.strideInY = strideInY; super.init(device: device) }
  override public convenience init(device: any MTLDevice) { self.init(device: device, windowInX: 1, windowInY: 1, strideInX: 1, strideInY: 1) }
  override public func destinationImageDescriptor(forSourceImages all: [MPSImage], sourceStates: [MPSState]?) -> MPSImageDescriptor { let d = super.destinationImageDescriptor(forSourceImages: all, sourceStates: sourceStates); d.featureChannels = (2 * windowInX + 1) * (2 * windowInY + 1); return d }
  override public func encode(commandBuffer b: any MTLCommandBuffer, primaryImage p: MPSImage, secondaryImage s: MPSImage, destinationImage d: MPSImage) {
    nonisolated(unsafe) let p = p, s = s, d = d; let wx = windowInX, wy = windowInY, sx = strideInX, sy = strideInY, one = primarySourceClipRect.origin, two = secondarySourceClipRect.origin
    _simRun(b) { for i in 0..<min(p.numberOfImages, d.numberOfImages) {
      let a = Tensor(p, i), w = Tensor(s, min(i, s.numberOfImages - 1)), n = min(a.channels, w.channels), out = min(d.featureChannels, (2 * wx + 1) * (2 * wy + 1))
      Tensor(d.width, d.height, out, cost: n) { y, to in for x in 0..<d.width where a.inside(x + one.x, y + one.y) { for k in 0..<out {
        let u = x + two.x + (k % (2 * wx + 1) - wx) * sx, v = y + two.y + (k / (2 * wx + 1) - wy) * sy; guard w.inside(u, v) else { continue }
        var sum: Float = 0; for c in 0..<n { sum += a[x + one.x, y + one.y, c] * w[u, v, c] }; to[x * out + k] = sum
      } } }.write(d, i, 0, 0, 0)
    } }
  }
}
