import Foundation
import Metal

// Arrays with up to 16 dimensions. Dimension 0 is the one whose numbers lie next to each other; a shape lists it last.

public struct MPSDimensionSlice: Sendable { public var start = 0, length = 0; public init() {}; public init(start: Int, length: Int) { self.start = start; self.length = length } }
public struct MPSAliasingStrategy: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let shallAlias = Self(rawValue: 1), shallNotAlias = Self(rawValue: 2), aliasingReserved: Self = [.shallAlias, .shallNotAlias], preferTemporaryMemory = Self(rawValue: 4), preferNonTemporaryMemory = Self(rawValue: 8)
}

open class MPSNDArrayDescriptor: NSObject, NSCopying {
  open var dataType: MPSDataType
  open var preferPackedRows = false
  /// The lengths before cutting and turning; what is left of each dimension; which one of `whole` a dimension is.
  fileprivate(set) var whole: [Int], cuts: [Range<Int>], order: [Int]
  init(_ t: MPSDataType, _ sizes: [Int]) { dataType = t; whole = sizes; cuts = sizes.map { 0..<$0 }; order = Array(sizes.indices) }
  public convenience init(dataType: MPSDataType, dimensionCount n: Int, dimensionSizes: UnsafeMutablePointer<Int>) { self.init(dataType, Array(UnsafeBufferPointer(start: dimensionSizes, count: n))) }
  public convenience init(dataType: MPSDataType, shape: [NSNumber]) { self.init(dataType, shape.reversed().map(\.intValue)) }
  open func copy(with zone: NSZone? = nil) -> Any { let d = MPSNDArrayDescriptor(dataType, whole); d.cuts = cuts; d.order = order; d.preferPackedRows = preferPackedRows; return d }
  var sizes: [Int] { cuts.map(\.count) }
  open var numberOfDimensions: Int {
    get { cuts.count }
    set { while cuts.count < newValue { order.append(whole.count); whole.append(1); cuts.append(0..<1) }; if newValue < cuts.count { let s = Array(sizes.prefix(newValue)); start(s) } }
  }
  private func start(_ s: [Int]) { whole = s; cuts = s.map { 0..<$0 }; order = Array(s.indices) }
  open func length(ofDimension i: Int) -> Int { cuts.indices.contains(i) ? cuts[i].count : 1 }
  open func sliceRange(forDimension i: Int) -> MPSDimensionSlice { cuts.indices.contains(i) ? MPSDimensionSlice(start: cuts[i].lowerBound, length: cuts[i].count) : MPSDimensionSlice(start: 0, length: 1) }
  /// Counts in the dimension as it was: a second cut takes the place of the first.
  open func sliceDimension(_ i: Int, withSubrange r: MPSDimensionSlice) { cuts[i] = r.start..<max(r.start, min(whole[order[i]], r.start + r.length)) }
  open func transposeDimension(_ i: Int, withDimension k: Int) { numberOfDimensions = max(numberOfDimensions, i + 1, k + 1); cuts.swapAt(i, k); order.swapAt(i, k) }
  open func permute(withDimensionOrder p: UnsafeMutablePointer<Int>) { let c = cuts, o = order; for i in c.indices { cuts[i] = c[p[i]]; order[i] = o[p[i]] } }
  open func dimensionOrder() -> SIMD16<UInt8> { var v = SIMD16<UInt8>(); for i in 0..<16 { v[i] = UInt8(i < order.count ? order[i] : i) }; return v }
  open func getShape() -> [NSNumber] { sizes.reversed().map { NSNumber(value: $0) } }
  open func reshape(withDimensionCount n: Int, dimensionSizes: UnsafeMutablePointer<Int>) { start(Array(UnsafeBufferPointer(start: dimensionSizes, count: n))) }
  open func reshape(withShape shape: [NSNumber]) { start(shape.reversed().map(\.intValue)) }
}

/// Copies numbers between two places. Strides are in bytes.
private func move(_ sizes: [Int], _ from: UnsafeRawPointer, _ a: [Int], _ t: MPSDataType, _ to: UnsafeMutableRawPointer, _ b: [Int], _ u: MPSDataType) {
  guard let row = sizes.first, !sizes.contains(0) else { return }
  let n = t.bytes, tight = t == u && a[0] == n && b[0] == n; nonisolated(unsafe) let from = from, to = to
  parallel(sizes.dropFirst().reduce(1, *), row) { k in
    var p = from, q = to, rest = k; for i in sizes.indices.dropFirst() { p += rest % sizes[i] * a[i]; q += rest % sizes[i] * b[i]; rest /= sizes[i] }
    if n == 0 || u.bytes == 0 { for i in 0..<row { let v = n == 0 ? small(p, i, t) : loaded(p + i * a[0], t); if u.bytes == 0 { small(q, i, u, v) } else { store(q + i * b[0], u, v) } }; return }
    if tight { memcpy(q, p, row * n) } else if t == u { for i in 0..<row { memcpy(q + i * b[0], p + i * a[0], n) } } else { for i in 0..<row { store(q + i * b[0], u, loaded(p + i * a[0], t)) } }
  }
}
/// Numbers of 2 or 4 bits have no stride of their own: 0 stands for it.
private func packed(_ sizes: [Int], _ t: MPSDataType, rows: Int = 1) -> [Int] {
  var all = [t.bytes]; for i in sizes.indices.dropLast() { all.append(i == 0 ? (t.line(sizes[0]) + rows - 1) / rows * rows : all[i] * sizes[i]) }
  return all
}
extension MPSDataType {
  var bits: Int { Int(rawValue & 0xff) }
  /// The bytes that some numbers in a row take
  func line(_ n: Int) -> Int { (n * bits + 7) / 8 }
}
/// The number at an index of a row whose numbers are smaller than a byte, the first one in the lowest bits
private func small(_ p: UnsafeRawPointer, _ i: Int, _ t: MPSDataType) -> Float {
  let n = t.bits, v = Int(p.load(fromByteOffset: i * n / 8, as: UInt8.self)) >> (i * n % 8) & ((1 << n) - 1); return Float(t.rawValue & MPSDataType.signedBit.rawValue != 0 && v >> (n - 1) == 1 ? v - (1 << n) : v)
}
private func small(_ p: UnsafeMutableRawPointer, _ i: Int, _ t: MPSDataType, _ v: Float) {
  let n = t.bits, low = t.rawValue & MPSDataType.signedBit.rawValue != 0 ? -(1 << (n - 1)) : 0, k = Int(min(max(v.isNaN ? 0 : v, Float(low)), Float(low + (1 << n) - 1))) & ((1 << n) - 1), q = p + i * n / 8, move = i * n % 8, old = Int(q.load(as: UInt8.self))
  q.storeBytes(of: UInt8(old & ~(((1 << n) - 1) << move) | k << move), as: UInt8.self)
}

public protocol MPSNDArrayAllocator: NSObjectProtocol { func array(for cmdBuf: any MTLCommandBuffer, arrayDescriptor descriptor: MPSNDArrayDescriptor, kernel: MPSKernel) -> MPSNDArray }
private final class Allocator: NSObject, MPSNDArrayAllocator, Sendable {
  let temporary: Bool
  init(_ t: Bool) { temporary = t }
  func array(for b: any MTLCommandBuffer, arrayDescriptor d: MPSNDArrayDescriptor, kernel: MPSKernel) -> MPSNDArray { temporary ? MPSTemporaryNDArray(commandBuffer: b, descriptor: d) : MPSNDArray(device: b.device, descriptor: d) }
  static let lasting = Allocator(false), short = Allocator(true)
}
open class MPSNDArray: NSObject, @unchecked Sendable {
  open var label: String?
  public let device: any MTLDevice, dataType: MPSDataType
  public private(set) var parent: MPSNDArray?
  let data: any MTLBuffer, offset: Int, sizes: [Int], strides: [Int]
  private let own: Bool
  /// How a view was cut and turned. As Apple's, a view gives the lengths of the array it belongs to; its descriptor knows its own.
  private var view: (base: MPSNDArray, d: MPSNDArrayDescriptor)?
  init(_ b: any MTLBuffer, _ offset: Int, _ t: MPSDataType, _ sizes: [Int], _ strides: [Int], _ parent: MPSNDArray?, own: Bool) { device = b.device; data = b; self.offset = offset; dataType = t; self.sizes = sizes; self.strides = strides; self.parent = parent; self.own = own }
  /// Rows start at multiples of 16 bytes, unless the descriptor asks for packed ones.
  public init(device: any MTLDevice, descriptor d: MPSNDArrayDescriptor) {
    self.device = device; dataType = d.dataType; sizes = d.sizes.isEmpty ? [1] : d.sizes; strides = packed(sizes, dataType, rows: d.preferPackedRows ? 1 : 16); offset = 0; own = true; tight = d.preferPackedRows
    data = device.makeBuffer(length: max(16, dataType.line(sizes[0]), zip(sizes, strides).map(*).max()!), options: [])!
  }
  public convenience init(device: any MTLDevice, scalar: Double) { self.init(device: device, descriptor: MPSNDArrayDescriptor(.float32, [1])); store(start, .float32, Float(scalar)) }
  public convenience init(buffer: any MTLBuffer, offset: Int, descriptor d: MPSNDArrayDescriptor) { let s = d.sizes.isEmpty ? [1] : d.sizes; self.init(buffer, offset, d.dataType, s, packed(s, d.dataType, rows: d.preferPackedRows ? 1 : 16), nil, own: false) }
  open class func defaultAllocator() -> any MPSNDArrayAllocator { Allocator.lasting }
  var start: UnsafeMutableRawPointer { data.contents() + offset }
  open var dataTypeSize: Int { dataType.bytes }
  open var numberOfDimensions: Int { sizes.count }
  open func length(ofDimension i: Int) -> Int { if let view { return view.d.whole.indices.contains(i) ? view.d.whole[i] : 1 }; return size(i) }
  func size(_ i: Int) -> Int { sizes.indices.contains(i) ? sizes[i] : 1 }
  open func descriptor() -> MPSNDArrayDescriptor { (view?.d.copy() as? MPSNDArrayDescriptor) ?? MPSNDArrayDescriptor(dataType, sizes) }
  open func resourceSize() -> Int { let n = max(dataType.line(sizes[0]), zip(sizes, strides).map(*).max()!); return tight ? n : (n + 15) / 16 * 16 }
  private var tight = false
  open func userBuffer() -> (any MTLBuffer)? { own ? nil : data }
  open func synchronize(on commandBuffer: any MTLCommandBuffer) {}

  /// The same numbers, cut, turned or in another shape. Nil if that needs a copy.
  open func arrayView(with d: MPSNDArrayDescriptor) -> MPSNDArray? {
    if let view, d.whole == view.d.whole { return view.base.arrayView(with: d) }
    var steps = strides
    if d.whole != sizes {
      let n = max(d.whole.count, sizes.count); func filled(_ a: [Int]) -> [Int] { a + Array(repeating: 1, count: n - a.count) }
      if filled(d.whole) == filled(sizes) { while steps.count < n { steps.append(steps.last! * (steps.count <= sizes.count ? sizes[steps.count - 1] : 1)) } } else {
        guard d.whole.reduce(1, *) == sizes.reduce(1, *), strides == packed(sizes, dataType), dataType.bits >= 8 || d.whole.first == sizes.first || (sizes[0] * dataType.bits % 8 == 0 && d.whole[0] * dataType.bits % 8 == 0) else { return nil }  // rows of small numbers end with whole bytes
        steps = packed(d.whole, dataType)
      }
    }
    guard d.dataType == dataType else { return nil }
    var at = offset; for (c, o) in zip(d.cuts, d.order) { at += c.lowerBound * steps[o] }
    let v = MPSNDArray(data, at, dataType, d.sizes, d.order.map { steps[$0] }, self, own: own); v.view = (self, d.copy() as! MPSNDArrayDescriptor); return v
  }
  open func arrayView(with b: any MTLCommandBuffer, descriptor d: MPSNDArrayDescriptor, aliasing: MPSAliasingStrategy) -> MPSNDArray? {
    if !aliasing.contains(.shallNotAlias), let v = arrayView(with: d) { return v }
    if aliasing.contains(.shallAlias) { return nil }
    guard d.whole.reduce(1, *) == sizes.reduce(1, *), d.dataType == dataType else { return nil }
    let all = MPSNDArrayDescriptor(dataType, d.whole); all.preferPackedRows = true; let tight = MPSNDArray(device: device, descriptor: all); copyInto(tight, b)
    guard let view = tight.arrayView(with: d) else { return nil }
    let result = MPSNDArray(device: device, descriptor: MPSNDArrayDescriptor(dataType, d.sizes)); view.copyInto(result, b); return result
  }
  /// Strides are in bytes, dimension 0 first.
  open func arrayView(withDimensionCount n: Int, dimensionSizes: UnsafePointer<Int>, strides s: UnsafePointer<Int>) -> MPSNDArray? {
    let sizes = Array(UnsafeBufferPointer(start: dimensionSizes, count: n)), steps = Array(UnsafeBufferPointer(start: s, count: n)); guard n > 0, steps[0] == dataTypeSize, !sizes.contains(0) else { return nil }
    guard offset + zip(sizes, steps).reduce(dataTypeSize, { $0 + ($1.0 - 1) * $1.1 }) <= data.length else { return nil }
    return MPSNDArray(data, offset, dataType, sizes, steps, self, own: own)
  }
  open func arrayView(withShape shape: [NSNumber]?, strides s: [NSNumber]) -> MPSNDArray? {
    let n = shape.map { $0.reversed().map(\.intValue) } ?? sizes, t = s.reversed().map(\.intValue); guard n.count == t.count else { return nil }
    return arrayView(withDimensionCount: n.count, dimensionSizes: n, strides: t)
  }

  private func steps(_ given: UnsafeMutablePointer<Int>?, _ t: MPSDataType) -> [Int] { given.map { Array(UnsafeBufferPointer(start: $0, count: sizes.count)) } ?? packed(sizes, t) }
  /// Numbers of 2 or 4 bits without strides follow each other without a gap, also from one row to the next.
  private func loose(_ given: UnsafeMutablePointer<Int>?) -> Bool { given == nil && dataType.bytes == 0 && sizes[0] * dataType.bits % 8 != 0 }
  open func readBytes(_ p: UnsafeMutableRawPointer, strideBytes: UnsafeMutablePointer<Int>?) { if loose(strideBytes) { for (i, v) in numbers().enumerated() { small(p, i, dataType, v) }; return }; move(sizes, start, strides, dataType, p, steps(strideBytes, dataType), dataType) }
  open func writeBytes(_ p: UnsafeMutableRawPointer, strideBytes: UnsafeMutablePointer<Int>?) { if loose(strideBytes) { fill((0..<sizes.reduce(1, *)).map { small(p, $0, dataType) }); return }; move(sizes, p, steps(strideBytes, dataType), dataType, start, strides, dataType) }
  open func exportData(with b: any MTLCommandBuffer, to buffer: any MTLBuffer, destinationDataType t: MPSDataType, offset: Int, rowStrides: UnsafeMutablePointer<Int>?) { let s = steps(rowStrides, t); _simRun(b) { [self] in move(sizes, start, strides, dataType, buffer.contents() + offset, s, t) } }
  open func importData(with b: any MTLCommandBuffer, from buffer: any MTLBuffer, sourceDataType t: MPSDataType, offset: Int, rowStrides: UnsafeMutablePointer<Int>?) { let s = steps(rowStrides, t); _simRun(b) { [self] in move(sizes, buffer.contents() + offset, s, t, start, strides, dataType) } }
  /// Between images and an array of [images, height, width, channels]
  open func exportData(with b: any MTLCommandBuffer, to images: [MPSImage], offset: MPSImageCoordinate) {
    _simRun(b) { [self] in
      let v = numbers(), n = sizes + Array(repeating: 1, count: max(0, 4 - sizes.count)), each = n[0] * n[1] * n[2]
      for (k, i) in images.enumerated() where (k + 1) * each <= v.count { var t = Tensor(n[1], n[2], n[0]); t.data = Array(v[k * each..<(k + 1) * each]); t.write(i, 0, offset.x, offset.y, offset.channel) }
    }
  }
  open func importData(with b: any MTLCommandBuffer, from images: [MPSImage], offset: MPSImageCoordinate) {
    _simRun(b) { [self] in
      let n = sizes + Array(repeating: 1, count: max(0, 4 - sizes.count)); var v: [Float] = []
      for i in images.prefix(n[3]) {
        let t = Tensor(i, 0)
        for y in 0..<n[2] { for x in 0..<n[1] { for c in 0..<n[0] { let a = x + offset.x, b = y + offset.y, k = c + offset.channel; v.append(a < t.width && b < t.height && k < t.channels ? t[a, b, k] : 0) } } }
      }
      let all = sizes.reduce(1, *); if v.count < all { v += Array(repeating: 0, count: all - v.count) }; fill(v)
    }
  }
  /// Copies in the order of the numbers. The shapes can differ if one of them lies packed in memory.
  func copyInto(_ d: MPSNDArray, _ b: any MTLCommandBuffer) { _simRun(b) { [self] in moveInto(d) } }
  func moveInto(_ d: MPSNDArray) {
    if d.sizes == sizes { move(sizes, start, strides, dataType, d.start, d.strides, d.dataType); return }
    let line = packed(sizes, dataType), bytes = UnsafeMutableRawPointer.allocate(byteCount: max(16, sizes.reduce(max(1, dataTypeSize), *)), alignment: 16); defer { bytes.deallocate() }
    move(sizes, start, strides, dataType, bytes, line, dataType); move(d.sizes, bytes, packed(d.sizes, dataType), dataType, d.start, d.strides, d.dataType)
  }
  /// All numbers without gaps, dimension 0 first
  func numbers() -> [Float] { Array(unsafeUninitializedCapacity: sizes.reduce(1, *)) { p, n in move(sizes, start, strides, dataType, p.baseAddress!, packed(sizes, .float32), .float32); n = sizes.reduce(1, *) } }
  func fill(_ v: [Float]) { v.withUnsafeBytes { move(sizes, $0.baseAddress!, packed(sizes, .float32), .float32, start, strides, dataType) } }
}
public final class MPSTemporaryNDArray: MPSNDArray, @unchecked Sendable {
  public var readCount = 1
  public convenience init(commandBuffer: any MTLCommandBuffer, descriptor: MPSNDArrayDescriptor) { self.init(device: commandBuffer.device, descriptor: descriptor) }
  override public class func defaultAllocator() -> any MPSNDArrayAllocator { Allocator.short }
}

// MARK: Kernels

public struct MPSNDArrayOffsets: Sendable { public var dimensions: (Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0); public init() {}; public init(dimensions: (Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int)) { self.dimensions = dimensions } }
public struct MPSNDArraySizes: Sendable { public var dimensions: (Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0); public init() {}; public init(dimensions: (Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int)) { self.dimensions = dimensions } }

open class MPSNDArrayMultiaryBase: MPSKernel {
  open var destinationArrayAllocator: any MPSNDArrayAllocator = MPSTemporaryNDArray.defaultAllocator()
  let sourceCount: Int
  public init(device: any MTLDevice, sourceCount count: Int) { sourceCount = count; super.init(device: device) }
  open func destinationArrayDescriptor(forSourceArrays sources: [MPSNDArray], sourceState state: MPSState?) -> MPSNDArrayDescriptor { MPSNDArrayDescriptor(sources[0].dataType, resultSizes(sources)) }
  open func resultState(forSourceArrays sourceArrays: [MPSNDArray], sourceStates: [MPSState]?, destinationArray: MPSNDArray) -> MPSState? { let t = newState(); t.sizes = sourceArrays.map(\.sizes); return t }
  func newState() -> MPSNDArrayGradientState { MPSNDArrayGradientState(resources: nil) }
  /// Runs, and gives the state that the way back needs.
  func run(_ b: any MTLCommandBuffer, _ s: [MPSNDArray], _ out: UnsafeMutablePointer<MPSState?>?, _ temporary: Bool) -> MPSNDArray { let d = run(b, s); if let out { out.pointee = resultState(forSourceArrays: s, sourceStates: nil, destinationArray: d); out.pointee?.isTemporary = temporary }; return d }
  func resultSizes(_ s: [MPSNDArray]) -> [Int] { s[0].sizes }
  /// The work, with today's settings
  var work: @Sendable ([MPSNDArray], MPSNDArray) -> Void { { s, d in s[0].moveInto(d) } }
  func run(_ b: any MTLCommandBuffer, _ s: [MPSNDArray], _ d: MPSNDArray) { let work = work; _simRun(b) { work(s, d) } }
  func run(_ b: any MTLCommandBuffer, _ s: [MPSNDArray]) -> MPSNDArray { let d = destinationArrayAllocator.array(for: b, arrayDescriptor: destinationArrayDescriptor(forSourceArrays: s, sourceState: nil), kernel: self); run(b, s, d); return d }
}
open class MPSNDArrayMultiaryKernel: MPSNDArrayMultiaryBase {
  open func encode(to b: any MTLCommandBuffer, sourceArrays: [MPSNDArray]) -> MPSNDArray { run(b, sourceArrays) }
  open func encode(to b: any MTLCommandBuffer, sourceArrays: [MPSNDArray], destinationArray: MPSNDArray) { run(b, sourceArrays, destinationArray) }
  open func encode(to b: any MTLCommandBuffer, sourceArrays: [MPSNDArray], resultState out: UnsafeMutablePointer<MPSState?>?, outputStateIsTemporary: Bool) -> MPSNDArray { run(b, sourceArrays, out, outputStateIsTemporary) }
  open func encode(to b: any MTLCommandBuffer, sourceArrays: [MPSNDArray], resultState: MPSState?, destinationArray: MPSNDArray) { run(b, sourceArrays, destinationArray) }
  open func encode(to encoder: (any MTLComputeCommandEncoder)?, commandBuffer: any MTLCommandBuffer, sourceArrays: [MPSNDArray], destinationArray: MPSNDArray) { run(commandBuffer, sourceArrays, destinationArray) }
}
open class MPSNDArrayUnaryKernel: MPSNDArrayMultiaryBase {
  public init(device: any MTLDevice) { super.init(device: device, sourceCount: 1) }
  open func encode(to b: any MTLCommandBuffer, sourceArray: MPSNDArray) -> MPSNDArray { run(b, [sourceArray]) }
  open func encode(to b: any MTLCommandBuffer, sourceArray: MPSNDArray, destinationArray: MPSNDArray) { run(b, [sourceArray], destinationArray) }
  open func encode(to b: any MTLCommandBuffer, sourceArray: MPSNDArray, resultState out: UnsafeMutablePointer<MPSState?>?, outputStateIsTemporary: Bool) -> MPSNDArray { run(b, [sourceArray], out, outputStateIsTemporary) }
  open func encode(to b: any MTLCommandBuffer, sourceArray: MPSNDArray, resultState: MPSState?, destinationArray: MPSNDArray) { run(b, [sourceArray], destinationArray) }
}
open class MPSNDArrayBinaryKernel: MPSNDArrayMultiaryBase {
  public init(device: any MTLDevice) { super.init(device: device, sourceCount: 2) }
  open func encode(to b: any MTLCommandBuffer, primarySourceArray p: MPSNDArray, secondarySourceArray s: MPSNDArray) -> MPSNDArray { run(b, [p, s]) }
  open func encode(to b: any MTLCommandBuffer, primarySourceArray p: MPSNDArray, secondarySourceArray s: MPSNDArray, destinationArray: MPSNDArray) { run(b, [p, s], destinationArray) }
  open func encode(to b: any MTLCommandBuffer, primarySourceArray p: MPSNDArray, secondarySourceArray s: MPSNDArray, resultState out: UnsafeMutablePointer<MPSState?>?, outputStateIsTemporary: Bool) -> MPSNDArray { run(b, [p, s], out, outputStateIsTemporary) }
  open func encode(to b: any MTLCommandBuffer, primarySourceArray p: MPSNDArray, secondarySourceArray s: MPSNDArray, resultState: MPSState?, destinationArray: MPSNDArray) { run(b, [p, s], destinationArray) }
}

/// Copies, also into another shape. Without a destination, reshaping gives a view, or nil if that needs a copy.
public final class MPSNDArrayIdentity: MPSNDArrayUnaryKernel {
  private func reshaped(_ b: (any MTLCommandBuffer)?, _ s: MPSNDArray, _ sizes: [Int], _ to: MPSNDArray?) -> MPSNDArray? {
    guard sizes.reduce(1, *) == s.sizes.reduce(1, *) else { return nil }
    let d = MPSNDArrayDescriptor(s.dataType, sizes); guard let r = to else { return s.arrayView(with: d) }
    if let b { run(b, [s], r) } else { s.moveInto(r) }
    return r
  }
  public func reshape(with b: (any MTLCommandBuffer)?, sourceArray: MPSNDArray, shape: [NSNumber], destinationArray: MPSNDArray?) -> MPSNDArray? { reshaped(b, sourceArray, shape.reversed().map(\.intValue), destinationArray) }
  public func reshape(with b: (any MTLCommandBuffer)?, sourceArray: MPSNDArray, dimensionCount n: Int, dimensionSizes: UnsafeMutablePointer<Int>, destinationArray: MPSNDArray?) -> MPSNDArray? { reshaped(b, sourceArray, Array(UnsafeBufferPointer(start: dimensionSizes, count: n)), destinationArray) }
  public func reshape(with encoder: (any MTLComputeCommandEncoder)?, commandBuffer b: (any MTLCommandBuffer)?, sourceArray: MPSNDArray, shape: [NSNumber], destinationArray: MPSNDArray?) -> MPSNDArray? { reshape(with: b, sourceArray: sourceArray, shape: shape, destinationArray: destinationArray) }
  public func reshape(with encoder: (any MTLComputeCommandEncoder)?, commandBuffer b: (any MTLCommandBuffer)?, sourceArray: MPSNDArray, dimensionCount: Int, dimensionSizes: UnsafeMutablePointer<Int>, destinationArray: MPSNDArray?) -> MPSNDArray? { reshape(with: b, sourceArray: sourceArray, dimensionCount: dimensionCount, dimensionSizes: dimensionSizes, destinationArray: destinationArray) }
}
/// Takes every n-th number of each dimension.
public final class MPSNDArrayStridedSlice: MPSNDArrayUnaryKernel {
  public var strides = MPSNDArrayOffsets()
  private var steps: [Int] { withUnsafeBytes(of: strides.dimensions) { Array($0.bindMemory(to: Int.self)).map { max(1, $0) } } }
  override func newState() -> MPSNDArrayGradientState { let t = MPSNDArrayGradientState(resources: nil); t.steps = steps; return t }
  override func resultSizes(_ s: [MPSNDArray]) -> [Int] { zip(s[0].sizes, steps).map { ($0 + $1 - 1) / $1 } }
  override var work: @Sendable ([MPSNDArray], MPSNDArray) -> Void {
    let steps = steps
    return { s, d in let a = s[0]; MPSNDArray(a.data, a.offset, a.dataType, zip(a.sizes, steps).map { ($0 + $1 - 1) / $1 }, zip(a.strides, steps).map(*), nil, own: true).moveInto(d) }
  }
}
/// Picks from the primary array along `axis`, in the order that the secondary array lists.
public final class MPSNDArrayGather: MPSNDArrayBinaryKernel {
  public var axis = 0
  override func newState() -> MPSNDArrayGradientState { let t = MPSNDArrayGatherGradientState(resources: nil); t.axis = axis; return t }
  override func resultSizes(_ s: [MPSNDArray]) -> [Int] { var r = s[0].sizes; r.replaceSubrange(axis...axis, with: s[1].sizes); return r }
  override var work: @Sendable ([MPSNDArray], MPSNDArray) -> Void {
    let axis = axis
    return { s, d in
      let a = s[0], picks = s[1].numbers(), v = a.numbers(), before = a.sizes[..<axis].reduce(1, *), n = a.sizes[axis], after = a.sizes[(axis + 1)...].reduce(1, *); var r: [Float] = []; r.reserveCapacity(before * after * picks.count)
      for k in 0..<after { for p in picks { let i = Int(p), at = (k * n + i) * before; if i >= 0, i < n { r += v[at..<at + before] } else { r += repeatElement(0, count: before) } } }
      d.fill(r)
    }
  }
}
/// alpha · first · second, and beta · third if there is one. Dimension 0 counts columns, 1 rows; the others are repeated where one side has length 1.
open class MPSNDArrayMatrixMultiplication: MPSNDArrayMultiaryKernel {
  open var alpha = 1.0, beta = 1.0
  override func resultSizes(_ s: [MPSNDArray]) -> [Int] {
    let a = s[0], b = s[1], n = max(a.sizes.count, b.sizes.count, 2)
    return (0..<n).map { $0 == 0 ? b.size(0) : $0 == 1 ? a.size(1) : max(a.size($0), b.size($0)) }
  }
  override var work: @Sendable ([MPSNDArray], MPSNDArray) -> Void {
    let alpha = Float(alpha), beta = Float(beta)
    return { s, d in
      let a = s[0], b = s[1], left = a.numbers(), right = b.numbers(), rows = a.size(1), inner = a.size(0), columns = b.size(0), third = s.count > 2 ? s[2] : nil, add = third?.numbers() ?? [], n = max(d.sizes.count, 2)
      let batches = (2..<max(2, n)).reduce(1) { $0 * d.size($1) }; guard inner == b.size(1), batches * rows * columns == d.sizes.reduce(1, *) else { return }
      var r = [Float](repeating: 0, count: batches * rows * columns)
      /// Where a batch starts in an array that may repeat
      @Sendable func first(_ x: MPSNDArray, _ batch: Int) -> Int { var rest = batch, at = 0, step = x.size(0) * x.size(1); for i in 2..<max(2, n) { let k = rest % d.size(i); rest /= d.size(i); if x.size(i) > 1 { at += k * step }; step *= x.size(i) }; return at }
      r.withUnsafeMutableBufferPointer { out in left.withUnsafeBufferPointer { l in right.withUnsafeBufferPointer { m in
        nonisolated(unsafe) let out = out.baseAddress!, l = l.baseAddress!, m = m.baseAddress!
        parallel(batches * rows, inner * columns) { k in
          let batch = k / rows, y = k % rows, p = l + first(a, batch) + y * inner, q = m + first(b, batch), to = out + k * columns
          _simAddRows(to, q, columns, p, 1, inner, columns); if alpha != 1 { for x in 0..<columns { to[x] *= alpha } }
          if let third { let at = first(third, batch), w = third.size(0), h = third.size(1); for x in 0..<columns { to[x] += beta * add[at + (h == 1 ? 0 : y) * w + (w == 1 ? 0 : x)] } }
        }
      } } }
      d.fill(r)
    }
  }
}
