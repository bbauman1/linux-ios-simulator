import Foundation
import Metal

// What MPS does with matrices besides multiplying: solving equations, copying, the layers of a network, random numbers.

extension MPSMatrix { func value(_ m: Int, _ r: Int, _ c: Int) -> Float { loaded(place(m, r, c), dataType) } }
extension MPSVector {
  func value(_ i: Int, _ v: Int = 0) -> Float { loaded(data.contents() + offset + v * vectorBytes + i * dataType.bytes, dataType) }
  func index(_ i: Int) -> Int { let p = data.contents() + offset + i * dataType.bytes; return dataType == .uInt16 ? Int(p.loadUnaligned(as: UInt16.self)) : Int(p.loadUnaligned(as: UInt32.self)) }
}
public final class MPSTemporaryMatrix: MPSMatrix, @unchecked Sendable {
  public var readCount = 1
  public convenience init(commandBuffer: any MTLCommandBuffer, matrixDescriptor d: MPSMatrixDescriptor) { self.init(buffer: commandBuffer.device.makeBuffer(length: max(16, d.matrices * d.matrixBytes), options: [])!, offset: 0, descriptor: d) }
  public class func prefetchStorage(with commandBuffer: any MTLCommandBuffer, matrixDescriptorList: [MPSMatrixDescriptor]) {}
}
public final class MPSTemporaryVector: MPSVector, @unchecked Sendable {
  public var readCount = 1
  public convenience init(commandBuffer: any MTLCommandBuffer, descriptor d: MPSVectorDescriptor) { self.init(buffer: commandBuffer.device.makeBuffer(length: max(16, d.vectors * d.vectorBytes), options: [])!, offset: 0, descriptor: d) }
  public class func prefetchStorage(with commandBuffer: any MTLCommandBuffer, descriptorList: [MPSVectorDescriptor]) {}
}

private func batch(_ first: Int, _ size: Int, _ count: Int) -> Range<Int> { let last = size == .max ? count : min(count, first + size); return first..<max(first, last) }
/// An origin's x is the row, its y the column.
open class MPSMatrixUnaryKernel: MPSKernel {
  open var sourceMatrixOrigin = MTLOriginMake(0, 0, 0), resultMatrixOrigin = MTLOriginMake(0, 0, 0), batchStart = 0, batchSize = Int.max
  func parts(_ count: Int) -> Range<Int> { batch(batchStart, batchSize, count) }
  func same<T: MPSMatrixUnaryKernel>(_ k: T) -> T { k.sourceMatrixOrigin = sourceMatrixOrigin; k.resultMatrixOrigin = resultMatrixOrigin; k.batchStart = batchStart; k.batchSize = batchSize; k.label = label; k.options = options; return k }
}
open class MPSMatrixBinaryKernel: MPSKernel {
  open var primarySourceMatrixOrigin = MTLOriginMake(0, 0, 0), secondarySourceMatrixOrigin = MTLOriginMake(0, 0, 0), resultMatrixOrigin = MTLOriginMake(0, 0, 0), batchStart = 0, batchSize = Int.max
  func parts(_ count: Int) -> Range<Int> { batch(batchStart, batchSize, count) }
  func same<T: MPSMatrixBinaryKernel>(_ k: T) -> T { k.primarySourceMatrixOrigin = primarySourceMatrixOrigin; k.secondarySourceMatrixOrigin = secondarySourceMatrixOrigin; k.resultMatrixOrigin = resultMatrixOrigin; k.batchStart = batchStart; k.batchSize = batchSize; k.label = label; k.options = options; return k }
}

// MARK: Equations

public enum MPSMatrixDecompositionStatus: Int32, Sendable { case success = 0, failure = -1, singular = -2, nonPositiveDefinite = -3 }
/// Part of a matrix, worked on in double precision
private struct Table {
  var rows: Int, columns: Int, data: [Double]
  init(_ m: MPSMatrix, _ part: Int, _ o: MTLOrigin, _ rows: Int, _ columns: Int, turned: Bool = false) {
    self.rows = rows; self.columns = columns; data = (0..<rows * columns).map { let r = $0 / columns, c = $0 % columns; return Double(turned ? m.value(part, c + o.x, r + o.y) : m.value(part, r + o.x, c + o.y)) }
  }
  subscript(r: Int, c: Int) -> Double { get { data[r * columns + c] } set { data[r * columns + c] = newValue } }
  func write(_ m: MPSMatrix, _ part: Int, _ o: MTLOrigin, where ok: (Int, Int) -> Bool = { _, _ in true }) { for r in 0..<rows { for c in 0..<columns where ok(r, c) { store(m.place(part, r + o.x, c + o.y), m.dataType, Float(self[r, c])) } } }
  /// Solves T x = b for all columns of b, in place.
  func solve(_ b: inout Table, upper: Bool, unit: Bool) {
    for i in upper ? Array((0..<rows).reversed()) : Array(0..<rows) {
      for k in upper ? i + 1..<rows : 0..<i { let f = self[i, k]; if f != 0 { for c in 0..<b.columns { b[i, c] -= f * b[k, c] } } }
      if !unit { let d = self[i, i]; for c in 0..<b.columns { b[i, c] /= d } }
    }
  }
}
/// P A = L U, with ones on the diagonal of L, which aren't written. Row i was exchanged with row pivot[i].
public final class MPSMatrixDecompositionLU: MPSMatrixUnaryKernel {
  private let rows: Int, columns: Int
  public init(device: any MTLDevice, rows: Int, columns: Int) { self.rows = rows; self.columns = columns; super.init(device: device) }
  public func encode(commandBuffer: any MTLCommandBuffer, sourceMatrix s: MPSMatrix, resultMatrix o: MPSMatrix, pivotIndices p: MPSMatrix, info: (any MTLBuffer)?) {
    let rows = rows, columns = columns, from = sourceMatrixOrigin, to = resultMatrixOrigin, all = parts(s.matrices); nonisolated(unsafe) let info = info
    _simRun(commandBuffer) {
      for m in all {
        var a = Table(s, m, from, rows, columns), state = MPSMatrixDecompositionStatus.success
        for k in 0..<min(rows, columns) {
          var best = k; for r in k..<rows where abs(a[r, k]) > abs(a[best, k]) { best = r }
          p.place(m, 0, k).storeBytes(of: UInt32(best), as: UInt32.self)
          if a[best, k] == 0 { state = .singular; continue }
          if best != k { for c in 0..<columns { let v = a[k, c]; a[k, c] = a[best, c]; a[best, c] = v } }
          for r in k + 1..<max(k + 1, rows) { let f = a[r, k] / a[k, k]; a[r, k] = f; if f != 0 { for c in k + 1..<max(k + 1, columns) { a[r, c] -= f * a[k, c] } } }
        }
        a.write(o, m, to); info?.contents().storeBytes(of: state.rawValue, toByteOffset: (m - all.lowerBound) * 4, as: Int32.self)
      }
    }
  }
}
/// A = L Lᵀ, or Uᵀ U. The other triangle of the result holds what the source had there.
public final class MPSMatrixDecompositionCholesky: MPSMatrixUnaryKernel {
  private let lower: Bool, order: Int
  public init(device: any MTLDevice, lower: Bool, order: Int) { self.lower = lower; self.order = order; super.init(device: device) }
  public func encode(commandBuffer: any MTLCommandBuffer, sourceMatrix s: MPSMatrix, resultMatrix o: MPSMatrix, status: (any MTLBuffer)?) {
    let lower = lower, n = order, from = sourceMatrixOrigin, to = resultMatrixOrigin, all = parts(s.matrices); nonisolated(unsafe) let status = status
    _simRun(commandBuffer) {
      for m in all {
        var a = Table(s, m, from, n, n, turned: !lower), state = MPSMatrixDecompositionStatus.success
        work: for j in 0..<n {
          var d = a[j, j]; for k in 0..<j { d -= a[j, k] * a[j, k] }
          guard d > 0 else { state = .nonPositiveDefinite; break work }
          a[j, j] = d.squareRoot(); for r in j + 1..<max(j + 1, n) { var v = a[r, j]; for k in 0..<j { v -= a[r, k] * a[j, k] }; a[r, j] = v / a[j, j] }
        }
        for r in 0..<n { for c in r + 1..<max(r + 1, n) { store(lower ? o.place(m, r + to.x, c + to.y) : o.place(m, c + to.x, r + to.y), o.dataType, Float(a[r, c])) } }
        for r in 0..<n { for c in 0...r { store(lower ? o.place(m, r + to.x, c + to.y) : o.place(m, c + to.x, r + to.y), o.dataType, Float(a[r, c])) } }
        status?.contents().storeBytes(of: state.rawValue, toByteOffset: (m - all.lowerBound) * 4, as: Int32.self)
      }
    }
  }
}
/// op(A) X = alpha B, or X op(A) = alpha B, where only one triangle of A counts
public final class MPSMatrixSolveTriangular: MPSMatrixBinaryKernel {
  private let right: Bool, upper: Bool, turn: Bool, unit: Bool, order: Int, count: Int, alpha: Double
  public init(device: any MTLDevice, right: Bool, upper: Bool, transpose: Bool, unit: Bool, order: Int, numberOfRightHandSides: Int, alpha: Double) { self.right = right; self.upper = upper; turn = transpose; self.unit = unit; self.order = order; count = numberOfRightHandSides; self.alpha = alpha; super.init(device: device) }
  public func encode(commandBuffer: any MTLCommandBuffer, sourceMatrix s: MPSMatrix, rightHandSideMatrix b: MPSMatrix, solutionMatrix x: MPSMatrix) {
    let right = right, upper = upper, turn = turn, unit = unit, n = order, count = count, alpha = alpha, from = primarySourceMatrixOrigin, side = secondarySourceMatrixOrigin, to = resultMatrixOrigin, all = parts(x.matrices)
    _simRun(commandBuffer) {
      for m in all {
        // From the right, everything is turned: op(A)ᵀ Xᵀ = alpha Bᵀ.
        let flip = turn != right, a = Table(s, m, from, n, n, turned: flip); var v = Table(b, m, side, n, count, turned: right); for i in v.data.indices { v.data[i] *= alpha }
        a.solve(&v, upper: upper != flip, unit: unit)
        for r in 0..<n { for c in 0..<count { store(right ? x.place(m, c + to.x, r + to.y) : x.place(m, r + to.x, c + to.y), x.dataType, Float(v[r, c])) } }
      }
    }
  }
}
/// Solves by what MPSMatrixDecompositionLU worked out.
public final class MPSMatrixSolveLU: MPSMatrixBinaryKernel {
  private let turn: Bool, order: Int, count: Int
  public init(device: any MTLDevice, transpose: Bool, order: Int, numberOfRightHandSides: Int) { turn = transpose; self.order = order; count = numberOfRightHandSides; super.init(device: device) }
  public func encode(commandBuffer: any MTLCommandBuffer, sourceMatrix s: MPSMatrix, rightHandSideMatrix b: MPSMatrix, pivotIndices p: MPSMatrix, solutionMatrix x: MPSMatrix) {
    let turn = turn, n = order, count = count, from = primarySourceMatrixOrigin, side = secondarySourceMatrixOrigin, to = resultMatrixOrigin, all = parts(x.matrices)
    _simRun(commandBuffer) {
      for m in all {
        let a = Table(s, m, from, n, n, turned: turn); var v = Table(b, m, side, n, count)
        func swap(_ k: Int) { let r = Int(p.place(m, 0, k).loadUnaligned(as: UInt32.self)); guard r != k, r < n else { return }; for c in 0..<count { let t = v[k, c]; v[k, c] = v[r, c]; v[r, c] = t } }
        if turn { a.solve(&v, upper: false, unit: false); a.solve(&v, upper: true, unit: true); for k in (0..<n).reversed() { swap(k) } }
        else { for k in 0..<n { swap(k) }; a.solve(&v, upper: false, unit: true); a.solve(&v, upper: true, unit: false) }
        v.write(x, m, to)
      }
    }
  }
}
/// Solves by what MPSMatrixDecompositionCholesky worked out.
public final class MPSMatrixSolveCholesky: MPSMatrixBinaryKernel {
  private let upper: Bool, order: Int, count: Int
  public init(device: any MTLDevice, upper: Bool, order: Int, numberOfRightHandSides: Int) { self.upper = upper; self.order = order; count = numberOfRightHandSides; super.init(device: device) }
  public func encode(commandBuffer: any MTLCommandBuffer, sourceMatrix s: MPSMatrix, rightHandSideMatrix b: MPSMatrix, solutionMatrix x: MPSMatrix) {
    let upper = upper, n = order, count = count, from = primarySourceMatrixOrigin, side = secondarySourceMatrixOrigin, to = resultMatrixOrigin, all = parts(x.matrices)
    _simRun(commandBuffer) {
      for m in all { var v = Table(b, m, side, n, count); Table(s, m, from, n, n, turned: upper).solve(&v, upper: false, unit: false); Table(s, m, from, n, n, turned: !upper).solve(&v, upper: true, unit: false); v.write(x, m, to) }
    }
  }
}

// MARK: Copying

public struct MPSMatrixCopyOffsets: Sendable {
  public var sourceRowOffset: UInt32 = 0, sourceColumnOffset: UInt32 = 0, destinationRowOffset: UInt32 = 0, destinationColumnOffset: UInt32 = 0
  public init() {}
  public init(sourceRowOffset: UInt32, sourceColumnOffset: UInt32, destinationRowOffset: UInt32, destinationColumnOffset: UInt32) { self.sourceRowOffset = sourceRowOffset; self.sourceColumnOffset = sourceColumnOffset; self.destinationRowOffset = destinationRowOffset; self.destinationColumnOffset = destinationColumnOffset }
}
public struct MPSMatrixOffset: Sendable { public var rowOffset: UInt32 = 0, columnOffset: UInt32 = 0; public init() {}; public init(rowOffset: UInt32, columnOffset: UInt32) { self.rowOffset = rowOffset; self.columnOffset = columnOffset } }
public final class MPSMatrixCopyDescriptor: NSObject {
  fileprivate var list: [(MPSMatrix, MPSMatrix, MPSMatrixCopyOffsets)?], offsets: MPSVector?, start = 0
  public init(device: any MTLDevice, count: Int) { list = .init(repeating: nil, count: count) }
  public init(sourceMatrices: [MPSMatrix], destinationMatrices: [MPSMatrix], offsetVector: MPSVector?, offset: Int) { list = zip(sourceMatrices, destinationMatrices).map { ($0, $1, .init()) }; offsets = offsetVector; start = offset }
  public convenience init(sourceMatrix: MPSMatrix, destinationMatrix: MPSMatrix, offsets: MPSMatrixCopyOffsets) { self.init(device: sourceMatrix.device, count: 1); list[0] = (sourceMatrix, destinationMatrix, offsets) }
  public func setCopyOperationAt(_ i: Int, sourceMatrix: MPSMatrix, destinationMatrix: MPSMatrix, offsets: MPSMatrixCopyOffsets) { list[i] = (sourceMatrix, destinationMatrix, offsets) }
}
public final class MPSMatrixCopy: MPSKernel {
  public let copyRows: Int, copyColumns: Int, sourcesAreTransposed: Bool, destinationsAreTransposed: Bool
  public init(device: any MTLDevice, copyRows: Int, copyColumns: Int, sourcesAreTransposed: Bool, destinationsAreTransposed: Bool) { self.copyRows = copyRows; self.copyColumns = copyColumns; self.sourcesAreTransposed = sourcesAreTransposed; self.destinationsAreTransposed = destinationsAreTransposed; super.init(device: device) }
  public func encode(commandBuffer: any MTLCommandBuffer, copyDescriptor: MPSMatrixCopyDescriptor) { encode(commandBuffer: commandBuffer, copyDescriptor: copyDescriptor, rowPermuteIndices: nil, rowPermuteOffset: 0, columnPermuteIndices: nil, columnPermuteOffset: 0) }
  /// Row i of the result comes from row rowPermuteIndices[i].
  public func encode(commandBuffer: any MTLCommandBuffer, copyDescriptor d: MPSMatrixCopyDescriptor, rowPermuteIndices: MPSVector?, rowPermuteOffset: Int, columnPermuteIndices: MPSVector?, columnPermuteOffset: Int) {
    let rows = copyRows, columns = copyColumns, turnS = sourcesAreTransposed, turnD = destinationsAreTransposed; nonisolated(unsafe) let list = d.list; let offsets = d.offsets, start = d.start
    _simRun(commandBuffer) {
      for (i, e) in list.enumerated() {
        guard let (s, t, fixed) = e else { continue }
        let o = offsets.map { ($0.data.contents() + $0.offset + (start + i) * 16).loadUnaligned(as: MPSMatrixCopyOffsets.self) } ?? fixed
        let values = (0..<rows * columns).map { k -> Float in
          let r = rowPermuteIndices?.index(rowPermuteOffset + k / columns) ?? k / columns, c = columnPermuteIndices?.index(columnPermuteOffset + k % columns) ?? k % columns
          return s.value(0, Int(o.sourceRowOffset) + (turnS ? c : r), Int(o.sourceColumnOffset) + (turnS ? r : c))
        }
        for r in 0..<rows { for c in 0..<columns { store(t.place(0, Int(o.destinationRowOffset) + (turnD ? c : r), Int(o.destinationColumnOffset) + (turnD ? r : c)), t.dataType, values[r * columns + c]) } }
      }
    }
  }
}
private func at(_ l: MPSDataLayout, _ x: Int, _ y: Int, _ c: Int, _ w: Int, _ h: Int, _ n: Int) -> Int { l == .HeightxWidthxFeatureChannels ? (y * w + x) * n + c : (c * h + y) * w + x }
/// A row for each picture
public final class MPSMatrixCopyToImage: MPSKernel {
  public let dataLayout: MPSDataLayout
  public var sourceMatrixOrigin = MTLOriginMake(0, 0, 0), sourceMatrixBatchIndex = 0
  public init(device: any MTLDevice, dataLayout: MPSDataLayout) { self.dataLayout = dataLayout; super.init(device: device) }
  public func encode(commandBuffer: any MTLCommandBuffer, sourceMatrix: MPSMatrix, destinationImage: MPSImage) { put(commandBuffer, sourceMatrix, (0..<destinationImage.numberOfImages).map { (destinationImage, $0) }) }
  public func encodeBatch(commandBuffer: any MTLCommandBuffer, sourceMatrix: MPSMatrix, destinationImages: [MPSImage]) { put(commandBuffer, sourceMatrix, destinationImages.map { ($0, 0) }) }
  private func put(_ b: any MTLCommandBuffer, _ s: MPSMatrix, _ images: [(MPSImage, Int)]) {
    let o = sourceMatrixOrigin, m = sourceMatrixBatchIndex, l = dataLayout; nonisolated(unsafe) let images = images
    _simRun(b) { for (r, (i, k)) in images.enumerated() { let w = i.width, h = i.height, n = i.featureChannels; var t = Tensor(w, h, n); for y in 0..<h { for x in 0..<w { for c in 0..<n { t[x, y, c] = s.value(m, o.x + r, o.y + at(l, x, y, c, w, h, n)) } } }; t.write(i, k, 0, 0, 0) } }
  }
}
public final class MPSImageCopyToMatrix: MPSKernel {
  public let dataLayout: MPSDataLayout
  public var destinationMatrixOrigin = MTLOriginMake(0, 0, 0), destinationMatrixBatchIndex = 0
  public init(device: any MTLDevice, dataLayout: MPSDataLayout) { self.dataLayout = dataLayout; super.init(device: device) }
  public func encode(commandBuffer: any MTLCommandBuffer, sourceImage: MPSImage, destinationMatrix: MPSMatrix) { put(commandBuffer, (0..<sourceImage.numberOfImages).map { (sourceImage, $0) }, destinationMatrix) }
  public func encodeBatch(commandBuffer: any MTLCommandBuffer, sourceImages: [MPSImage], destinationMatrix: MPSMatrix) { put(commandBuffer, sourceImages.map { ($0, 0) }, destinationMatrix) }
  private func put(_ b: any MTLCommandBuffer, _ images: [(MPSImage, Int)], _ t: MPSMatrix) {
    let o = destinationMatrixOrigin, m = destinationMatrixBatchIndex, l = dataLayout; nonisolated(unsafe) let images = images
    _simRun(b) { for (r, (i, k)) in images.enumerated() { let s = Tensor(i, k), w = s.width, h = s.height, n = s.channels; for y in 0..<h { for x in 0..<w { for c in 0..<n { store(t.place(m, o.x + r, o.y + at(l, x, y, c, w, h, n)), t.dataType, s[x, y, c]) } } } } }
  }
}

// MARK: Numbers in matrices

/// The largest values of each row and where they are, largest first
public final class MPSMatrixFindTopK: MPSMatrixUnaryKernel {
  public var sourceRows = Int.max, sourceColumns = Int.max, indexOffset = 0, numberOfTopKValues: Int
  public init(device: any MTLDevice, numberOfTopKValues: Int) { self.numberOfTopKValues = numberOfTopKValues; super.init(device: device) }
  public func copy(with zone: NSZone? = nil, device: (any MTLDevice)?) -> Self { let k = MPSMatrixFindTopK(device: device ?? self.device, numberOfTopKValues: numberOfTopKValues); k.sourceRows = sourceRows; k.sourceColumns = sourceColumns; k.indexOffset = indexOffset; return same(k) as! Self }
  public func encode(commandBuffer: any MTLCommandBuffer, inputMatrix s: MPSMatrix, resultIndexMatrix: MPSMatrix, resultValueMatrix: MPSMatrix) {
    let from = sourceMatrixOrigin, to = resultMatrixOrigin, rows = min(sourceRows, s.rows - from.x), columns = min(sourceColumns, s.columns - from.y), k = min(numberOfTopKValues, columns), more = indexOffset, all = parts(s.matrices)
    _simRun(commandBuffer) {
      for m in all { for r in 0..<rows {
        let v = (0..<columns).map { s.value(m, r + from.x, $0 + from.y) }, best = v.indices.sorted { v[$0] == v[$1] ? $0 < $1 : v[$0] > v[$1] }
        for i in 0..<k { resultIndexMatrix.place(m, r + to.x, i + to.y).storeBytes(of: UInt32(best[i] + more), as: UInt32.self); store(resultValueMatrix.place(m, r + to.x, i + to.y), resultValueMatrix.dataType, v[best[i]]) }
      } }
    }
  }
}
/// neuron(sum of scale * matrix + bias), where the bias has a number for each column
public final class MPSMatrixSum: MPSKernel {
  public let count: Int, rows: Int, columns: Int, transpose: Bool
  public var resultMatrixOrigin = MTLOriginMake(0, 0, 0)
  private var neuron = MPSNNNeuronDescriptor(.none)
  public init(device: any MTLDevice, count: Int, rows: Int, columns: Int, transpose: Bool) { self.count = count; self.rows = rows; self.columns = columns; self.transpose = transpose; super.init(device: device) }
  public func setNeuronType(_ t: MPSCNNNeuronType, parameterA: Float, parameterB: Float, parameterC: Float) { neuron = .init(t, parameterA, parameterB, parameterC) }
  public func neuronType() -> MPSCNNNeuronType { neuron.neuronType }
  public var neuronParameterA: Float { neuron.a }
  public var neuronParameterB: Float { neuron.b }
  public var neuronParameterC: Float { neuron.c }
  public func encode(to b: any MTLCommandBuffer, sourceMatrices: [MPSMatrix], resultMatrix o: MPSMatrix, scale: MPSVector?, offsetVector: MPSVector?, biasVector: MPSVector?, start: Int) {
    let list = Array(sourceMatrices.prefix(count)), rows = rows, columns = columns, turn = transpose, to = resultMatrixOrigin, f = neuron.function
    _simRun(b) {
      let offsets = list.indices.map { i in offsetVector.map { ($0.data.contents() + $0.offset + (start + i) * 8).loadUnaligned(as: MPSMatrixOffset.self) } ?? .init() }, scales = list.indices.map { scale?.value(start + $0) ?? 1 }
      parallel(rows, columns * list.count * 4) { r in for c in 0..<columns {
        var v = biasVector?.value(c) ?? 0; for (i, m) in list.enumerated() { v += scales[i] * m.value(0, Int(offsets[i].rowOffset) + (turn ? c : r), Int(offsets[i].columnOffset) + (turn ? r : c)) }
        store(o.place(0, r + to.x, c + to.y), o.dataType, f(v, c))
      } }
    }
  }
}
/// Every row is one input of a network.
public class MPSMatrixSoftMax: MPSMatrixUnaryKernel {
  public final var sourceRows = Int.max, sourceColumns = Int.max
  public override init(device: any MTLDevice) { super.init(device: device) }
  var logarithm: Bool { false }
  var another: MPSMatrixSoftMax { .init(device: device) }
  public final func copy(with zone: NSZone? = nil, device: (any MTLDevice)?) -> Self { let k = another; k.sourceRows = sourceRows; k.sourceColumns = sourceColumns; return same(k) as! Self }
  public final func encode(commandBuffer: any MTLCommandBuffer, inputMatrix s: MPSMatrix, resultMatrix o: MPSMatrix) {
    let from = sourceMatrixOrigin, to = resultMatrixOrigin, rows = min(sourceRows, s.rows - from.x), columns = min(sourceColumns, s.columns - from.y), log = logarithm, all = parts(s.matrices)
    _simRun(commandBuffer) {
      for m in all { parallel(rows, columns * 16) { r in
        let v = (0..<columns).map { s.value(m, r + from.x, $0 + from.y) }, top = v.max() ?? 0, sum = v.reduce(Float(0)) { $0 + exp($1 - top) }, less = Foundation.log(sum)
        for c in 0..<columns { store(o.place(m, r + to.x, c + to.y), o.dataType, log ? v[c] - top - less : exp(v[c] - top) / sum) }
      } }
    }
  }
}
public final class MPSMatrixLogSoftMax: MPSMatrixSoftMax { public override init(device: any MTLDevice) { super.init(device: device) }; override var logarithm: Bool { true }; override var another: MPSMatrixSoftMax { MPSMatrixLogSoftMax(device: device) } }
/// neuron(alpha * input + bias)
public final class MPSMatrixNeuron: MPSMatrixUnaryKernel {
  public var sourceNumberOfFeatureVectors = Int.max, sourceInputFeatureChannels = Int.max, alpha = 1.0
  private var neuron = MPSNNNeuronDescriptor(.none)
  public override init(device: any MTLDevice) { super.init(device: device) }
  public func setNeuronType(_ t: MPSCNNNeuronType, parameterA: Float, parameterB: Float, parameterC: Float) { neuron = .init(t, parameterA, parameterB, parameterC) }
  public func setNeuronToPReLUWithParametersA(_ a: Data) { neuron = .init(.pReLU, 0, 0, 0, a) }
  public func neuronType() -> MPSCNNNeuronType { neuron.neuronType }
  public func neuronParameterA() -> Float { neuron.a }
  public func neuronParameterB() -> Float { neuron.b }
  public func neuronParameterC() -> Float { neuron.c }
  public func copy(with zone: NSZone? = nil, device: (any MTLDevice)?) -> Self { let k = MPSMatrixNeuron(device: device ?? self.device); k.sourceNumberOfFeatureVectors = sourceNumberOfFeatureVectors; k.sourceInputFeatureChannels = sourceInputFeatureChannels; k.alpha = alpha; k.neuron = neuron.copy() as! MPSNNNeuronDescriptor; return same(k) as! Self }
  public func encode(commandBuffer: any MTLCommandBuffer, inputMatrix s: MPSMatrix, biasVector: MPSVector?, resultMatrix o: MPSMatrix) {
    let from = sourceMatrixOrigin, to = resultMatrixOrigin, rows = min(sourceNumberOfFeatureVectors, s.rows - from.x), columns = min(sourceInputFeatureChannels, s.columns - from.y), alpha = Float(alpha), f = neuron.function, all = parts(s.matrices)
    _simRun(commandBuffer) { for m in all { parallel(rows, columns * 8) { r in for c in 0..<columns { store(o.place(m, r + to.x, c + to.y), o.dataType, f(alpha * s.value(m, r + from.x, c + from.y) + (biasVector?.value(c) ?? 0), c)) } } } }
  }
}
/// neuron(alpha * input * weights + bias)
public final class MPSMatrixFullyConnected: MPSMatrixBinaryKernel {
  public var sourceNumberOfFeatureVectors = Int.max, sourceInputFeatureChannels = Int.max, sourceOutputFeatureChannels = Int.max, alpha = 1.0
  private var neuron = MPSNNNeuronDescriptor(.none)
  public override init(device: any MTLDevice) { super.init(device: device) }
  public func setNeuronType(_ t: MPSCNNNeuronType, parameterA: Float, parameterB: Float, parameterC: Float) { neuron = .init(t, parameterA, parameterB, parameterC) }
  public func neuronType() -> MPSCNNNeuronType { neuron.neuronType }
  public func neuronParameterA() -> Float { neuron.a }
  public func neuronParameterB() -> Float { neuron.b }
  public func neuronParameterC() -> Float { neuron.c }
  public func copy(with zone: NSZone? = nil, device: (any MTLDevice)?) -> Self { let k = MPSMatrixFullyConnected(device: device ?? self.device); k.sourceNumberOfFeatureVectors = sourceNumberOfFeatureVectors; k.sourceInputFeatureChannels = sourceInputFeatureChannels; k.sourceOutputFeatureChannels = sourceOutputFeatureChannels; k.alpha = alpha; k.neuron = neuron.copy() as! MPSNNNeuronDescriptor; return same(k) as! Self }
  public func encode(commandBuffer: any MTLCommandBuffer, inputMatrix s: MPSMatrix, weightMatrix w: MPSMatrix, biasVector: MPSVector?, resultMatrix o: MPSMatrix) {
    let from = primarySourceMatrixOrigin, side = secondarySourceMatrixOrigin, to = resultMatrixOrigin, rows = min(sourceNumberOfFeatureVectors, s.rows - from.x), inner = min(sourceInputFeatureChannels, s.columns - from.y, w.rows - side.x), columns = min(sourceOutputFeatureChannels, w.columns - side.y), alpha = Float(alpha), f = neuron.function, all = parts(o.matrices)
    _simRun(commandBuffer) {
      for m in all {
        let k = (0..<inner * columns).map { w.value(m, $0 / columns + side.x, $0 % columns + side.y) }
        parallel(rows, inner * columns) { r in
          var sum = [Float](repeating: 0, count: columns); for i in 0..<inner { let v = s.value(m, r + from.x, i + from.y); for c in 0..<columns { sum[c] += v * k[i * columns + c] } }
          for c in 0..<columns { store(o.place(m, r + to.x, c + to.y), o.dataType, f(alpha * sum[c] + (biasVector?.value(c) ?? 0), c)) }
        }
      }
    }
  }
}
/// neuron(gamma * (input - mean) / sqrt(variance + epsilon) + beta). With computeStatistics, mean and variance are worked out and written first.
public final class MPSMatrixBatchNormalization: MPSMatrixUnaryKernel {
  public var sourceNumberOfFeatureVectors = Int.max, sourceInputFeatureChannels = Int.max, epsilon = Float.leastNormalMagnitude, computeStatistics = false
  private var neuron = MPSNNNeuronDescriptor(.none)
  public override init(device: any MTLDevice) { super.init(device: device) }
  public func setNeuronType(_ t: MPSCNNNeuronType, parameterA: Float, parameterB: Float, parameterC: Float) { neuron = .init(t, parameterA, parameterB, parameterC) }
  public func neuronType() -> MPSCNNNeuronType { neuron.neuronType }
  public func neuronParameterA() -> Float { neuron.a }
  public func neuronParameterB() -> Float { neuron.b }
  public func neuronParameterC() -> Float { neuron.c }
  public func copy(with zone: NSZone? = nil, device: (any MTLDevice)?) -> Self { let k = MPSMatrixBatchNormalization(device: device ?? self.device); k.sourceNumberOfFeatureVectors = sourceNumberOfFeatureVectors; k.sourceInputFeatureChannels = sourceInputFeatureChannels; k.epsilon = epsilon; k.computeStatistics = computeStatistics; k.neuron = neuron.copy() as! MPSNNNeuronDescriptor; return same(k) as! Self }
  public func encode(commandBuffer: any MTLCommandBuffer, inputMatrix s: MPSMatrix, meanVector: MPSVector, varianceVector: MPSVector, gammaVector: MPSVector?, betaVector: MPSVector?, resultMatrix o: MPSMatrix) {
    let from = sourceMatrixOrigin, to = resultMatrixOrigin, rows = min(sourceNumberOfFeatureVectors, s.rows - from.x), columns = min(sourceInputFeatureChannels, s.columns - from.y), e = epsilon, find = computeStatistics, f = neuron.function, all = parts(s.matrices)
    _simRun(commandBuffer) {
      for m in all { for c in 0..<columns {
        let v = (0..<rows).map { s.value(m, $0 + from.x, c + from.y) }; var mean = meanVector.value(c, m), wide = varianceVector.value(c, m)
        if find {
          mean = v.reduce(0, +) / Float(max(1, rows)); wide = v.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Float(max(1, rows))
          for (t, x) in [(meanVector, mean), (varianceVector, wide)] { store(t.data.contents() + t.offset + m * t.vectorBytes + c * t.dataType.bytes, t.dataType, x) }
        }
        let k = (gammaVector?.value(c, m) ?? 1) / (wide + e).squareRoot(), b = betaVector?.value(c, m) ?? 0
        for r in 0..<rows { store(o.place(m, r + to.x, c + to.y), o.dataType, f((v[r] - mean) * k + b, c)) }
      } }
    }
  }
}

// MARK: Random numbers

public struct MPSMatrixRandomDistribution: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let `default` = Self(rawValue: 1), uniform = Self(rawValue: 2), normal = Self(rawValue: 3) }
public final class MPSMatrixRandomDistributionDescriptor: NSObject, NSCopying {
  public var distributionType = MPSMatrixRandomDistribution.default, minimum: Float = 0, maximum: Float = 1, mean: Float = 0, standardDeviation: Float = 1
  public class func `default`() -> MPSMatrixRandomDistributionDescriptor { .init() }
  public class func uniformDistributionDescriptor(withMinimum a: Float, maximum b: Float) -> MPSMatrixRandomDistributionDescriptor { let d = MPSMatrixRandomDistributionDescriptor(); d.distributionType = .uniform; d.minimum = a; d.maximum = b; return d }
  public class func normalDistributionDescriptor(withMean m: Float, standardDeviation s: Float) -> MPSMatrixRandomDistributionDescriptor { normalDistributionDescriptor(withMean: m, standardDeviation: s, minimum: -.infinity, maximum: .infinity) }
  public class func normalDistributionDescriptor(withMean m: Float, standardDeviation s: Float, minimum: Float, maximum: Float) -> MPSMatrixRandomDistributionDescriptor { let d = MPSMatrixRandomDistributionDescriptor(); d.distributionType = .normal; d.mean = m; d.standardDeviation = s; d.minimum = minimum; d.maximum = maximum; return d }
  public func copy(with zone: NSZone? = nil) -> Any { let d = MPSMatrixRandomDistributionDescriptor(); d.distributionType = distributionType; d.minimum = minimum; d.maximum = maximum; d.mean = mean; d.standardDeviation = standardDeviation; return d }
}
/// Philox 4x32-10 (Salmon and others, "Parallel random numbers: as easy as 1, 2, 3"): four numbers for each count, without any other state
struct Philox {
  var key: SIMD2<UInt32>, count: UInt64 = 0
  static func block(_ c: SIMD4<UInt32>, _ key: SIMD2<UInt32>) -> SIMD4<UInt32> {
    var c = c, k = key
    for _ in 0..<10 { let a = UInt64(0xD251_1F53) * UInt64(c.x), b = UInt64(0xCD9E_8D57) * UInt64(c.z); c = .init(UInt32(b >> 32) ^ c.y ^ k.x, UInt32(truncatingIfNeeded: b), UInt32(a >> 32) ^ c.w ^ k.y, UInt32(truncatingIfNeeded: a)); k = k &+ .init(0x9E37_79B9, 0xBB67_AE85) }
    return c
  }
  mutating func next() -> SIMD4<UInt32> { defer { count += 1 }; return Self.block(.init(0, 0, UInt32(count >> 32), UInt32(truncatingIfNeeded: count)), key) }
}
/// Philox gives the numbers that Apple's does for a seed. MTGP32 stands on Philox here, so its numbers differ from Apple's.
public class MPSMatrixRandom: MPSKernel {
  private final class State: @unchecked Sendable { var random: Philox; init(_ r: Philox) { random = r } }
  public final let destinationDataType: MPSDataType
  public final var batchStart = 0, batchSize = Int.max
  public final var distributionType: MPSMatrixRandomDistribution { shape.distributionType }
  private let shape: MPSMatrixRandomDistributionDescriptor, state: State
  override init(device: any MTLDevice) { fatalError("MPSMatrixRandom: use MPSMatrixRandomPhilox or MPSMatrixRandomMTGP32") }
  init(_ device: any MTLDevice, _ t: MPSDataType, _ seed: Int, _ kind: UInt32, _ d: MPSMatrixRandomDistributionDescriptor) {
    destinationDataType = t; shape = d.copy() as! MPSMatrixRandomDistributionDescriptor; state = State(Philox(key: .init(UInt32(truncatingIfNeeded: seed), UInt32(truncatingIfNeeded: seed >> 32) ^ kind))); super.init(device: device)
  }
  /// Where a normal distribution has p of itself below: Acklam's approximation, made exact by one step of Halley's
  private static func normal(_ p: Double) -> Double {
    func tail(_ q: Double) -> Double { let n = ((((-7.784894002430293e-03 * q - 3.223964580411365e-01) * q - 2.400758277161838) * q - 2.549732539343734) * q + 4.374664141464968) * q + 2.938163982698783, d = (((7.784695709041462e-03 * q + 3.224671290700398e-01) * q + 2.445134137142996) * q + 3.754408661907416) * q + 1; return n / d }
    var x: Double
    if p < 0.02425 { x = tail((-2 * log(p)).squareRoot()) } else if p > 0.97575 { x = -tail((-2 * log(1 - p)).squareRoot()) } else {
      let q = p - 0.5, r = q * q
      let n = ((((-3.969683028665376e+01 * r + 2.209460984245205e+02) * r - 2.759285104469687e+02) * r + 1.383577518672690e+02) * r - 3.066479806614716e+01) * r + 2.506628277459239
      let d = ((((-5.447609879822406e+01 * r + 1.615858368580409e+02) * r - 1.556989798598866e+02) * r + 6.680131188771972e+01) * r - 1.328068155288572e+01) * r + 1; x = q * n / d
    }
    let e = 0.5 * erfc(-x / 2.0.squareRoot()) - p, u = e * (2 * .pi).squareRoot() * exp(x * x / 2); x -= u / (1 + x * u / 2); return x
  }
  private func fill(_ b: any MTLCommandBuffer, _ count: Int, _ place: @escaping @Sendable (Int) -> UnsafeMutableRawPointer) {
    let state = state, t = destinationDataType, kind = shape.distributionType, low = shape.minimum, high = shape.maximum, mean = shape.mean, wide = shape.standardDeviation
    _simRun(b) {
      func unit(_ v: UInt32) -> Float { Float(v >> 9) * 0x1p-23 }
      var i = 0
      while i < count {
        let r = state.random.next()
        for k in 0..<4 where i < count {
          let p = place(i)
          if t != .float32, t != .float16 { switch t.bytes { case 1: p.storeBytes(of: UInt8(truncatingIfNeeded: r[k]), as: UInt8.self); case 2: p.storeBytes(of: UInt16(truncatingIfNeeded: r[k]), as: UInt16.self); default: p.storeBytes(of: r[k], as: UInt32.self) } }
          else if kind == .normal {
            let x = mean + wide * Float(Self.normal(max(Double(unit(r[k])), 0x1p-24)))
            if low < high, x < low || x > high { continue }; store(p, t, x)
          } else { let x = kind == .uniform ? low + (high - low) * unit(r[k]) : unit(r[k]); store(p, t, x) }
          i += 1
        }
      }
    }
  }
  public final func encode(commandBuffer: any MTLCommandBuffer, destinationMatrix o: MPSMatrix) { let all = batch(batchStart, batchSize, o.matrices), rows = o.rows, columns = o.columns; fill(commandBuffer, all.count * rows * columns) { o.place(all.lowerBound + $0 / (rows * columns), $0 / columns % rows, $0 % columns) } }
  public final func encode(commandBuffer: any MTLCommandBuffer, destinationVector o: MPSVector) { let all = batch(batchStart, batchSize, o.vectors), n = o.length; fill(commandBuffer, all.count * n) { o.data.contents() + o.offset + (all.lowerBound + $0 / n) * o.vectorBytes + $0 % n * o.dataType.bytes } }
}
public final class MPSMatrixRandomPhilox: MPSMatrixRandom {
  public init(device: any MTLDevice, destinationDataType: MPSDataType, seed: Int, distributionDescriptor: MPSMatrixRandomDistributionDescriptor) { super.init(device, destinationDataType, seed, 0, distributionDescriptor) }
  public convenience init(device: any MTLDevice, destinationDataType: MPSDataType, seed: Int) { self.init(device: device, destinationDataType: destinationDataType, seed: seed, distributionDescriptor: .default()) }
  public override convenience init(device: any MTLDevice) { self.init(device: device, destinationDataType: .uInt32, seed: 0) }
}
public final class MPSMatrixRandomMTGP32: MPSMatrixRandom {
  public init(device: any MTLDevice, destinationDataType: MPSDataType, seed: Int, distributionDescriptor: MPSMatrixRandomDistributionDescriptor) { super.init(device, destinationDataType, seed, 0x4d54_4750, distributionDescriptor) }
  public convenience init(device: any MTLDevice, destinationDataType: MPSDataType, seed: Int) { self.init(device: device, destinationDataType: destinationDataType, seed: seed, distributionDescriptor: .default()) }
  public override convenience init(device: any MTLDevice) { self.init(device: device, destinationDataType: .uInt32, seed: 0) }
  public func synchronizeState(on commandBuffer: any MTLCommandBuffer) {}
}
