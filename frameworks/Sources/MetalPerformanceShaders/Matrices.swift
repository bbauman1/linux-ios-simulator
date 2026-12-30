import Foundation
import Metal

public enum MPSDataType: UInt32, Sendable {
  case invalid = 0, floatBit = 0x1000_0000, signedBit = 0x2000_0000, normalizedBit = 0x4000_0000, alternateEncodingBit = 0x8000_0000, complexBit = 0x0100_0000
  case float32 = 0x1000_0020, float16 = 0x1000_0010, bFloat16 = 0x9000_0010, complexFloat32 = 0x1100_0040, complexFloat16 = 0x1100_0020
  case int2 = 0x2000_0002, int4 = 0x2000_0004, int8 = 0x2000_0008, int16 = 0x2000_0010, int32 = 0x2000_0020, int64 = 0x2000_0040
  case uInt2 = 2, uInt4 = 4, uInt8 = 8, uInt16 = 16, uInt32 = 32, uInt64 = 64, bool = 0x8000_0008, unorm1 = 0x4000_0001, unorm8 = 0x4000_0008
  public static let intBit = MPSDataType.signedBit, signedInt = MPSDataType.int32
  var bytes: Int { Int(rawValue & 0xff) / 8 }
}
func loaded(_ p: UnsafeRawPointer, _ t: MPSDataType) -> Float {
  switch t {
  case .float32: return p.loadUnaligned(as: Float.self)
  case .float16: let h = p.loadUnaligned(as: UInt16.self), e = Int(h >> 10 & 31), m = Float(h & 1023), v = e == 0 ? m * 0x1p-24 : e == 31 ? (m == 0 ? .infinity : .nan) : (1 + m / 1024) * Float(sign: .plus, exponent: e - 15, significand: 1); return h >> 15 == 1 ? -v : v
  case .int8: return Float(p.loadUnaligned(as: Int8.self))
  case .uInt8: return Float(p.loadUnaligned(as: UInt8.self))
  case .int16: return Float(p.loadUnaligned(as: Int16.self))
  case .uInt16: return Float(p.loadUnaligned(as: UInt16.self))
  case .int32: return Float(p.loadUnaligned(as: Int32.self))
  case .uInt32: return Float(p.loadUnaligned(as: UInt32.self))
  case .int64: return Float(p.loadUnaligned(as: Int64.self))
  case .uInt64: return Float(p.loadUnaligned(as: UInt64.self))
  case .unorm8: return Float(p.loadUnaligned(as: UInt8.self)) / 255
  case .bool: return p.loadUnaligned(as: UInt8.self) == 0 ? 0 : 1
  case .bFloat16: return Float(bitPattern: UInt32(p.loadUnaligned(as: UInt16.self)) << 16)
  default: return 0
  }
}
private func half(_ v: Float) -> UInt16 {
  let sign: UInt16 = v.sign == .minus ? 0x8000 : 0, a = abs(v)
  if v.isNaN { return 0x7e00 }; if a >= 65520 { return sign | 0x7c00 }
  if a < 0x1p-14 { return sign | UInt16((a * 0x1p24).rounded(.toNearestOrEven)) }
  let e = Int(a.exponent); return sign | (UInt16(e + 14) << 10 &+ UInt16((a / Float(sign: .plus, exponent: e, significand: 1) * 1024).rounded(.toNearestOrEven)))
}
func store(_ p: UnsafeMutableRawPointer, _ t: MPSDataType, _ v: Float) {
  func whole<T: FixedWidthInteger>(_: T.Type) { p.storeBytes(of: v.isNaN ? 0 : v >= Float(T.max) ? .max : v <= Float(T.min) ? .min : T(v), as: T.self) }
  switch t {
  case .float32: p.storeBytes(of: v, as: Float.self)
  case .float16: p.storeBytes(of: half(v), as: UInt16.self)
  case .bFloat16: p.storeBytes(of: UInt16(v.bitPattern >> 16), as: UInt16.self)
  case .int8: whole(Int8.self)
  case .uInt8: whole(UInt8.self)
  case .int16: whole(Int16.self)
  case .uInt16: whole(UInt16.self)
  case .int32: whole(Int32.self)
  case .uInt32: whole(UInt32.self)
  case .int64: whole(Int64.self)
  case .uInt64: whole(UInt64.self)
  case .unorm8: p.storeBytes(of: UInt8((max(0, min(1, v.isNaN ? 0 : v)) * 255).rounded()), as: UInt8.self)
  case .bool: p.storeBytes(of: v == 0 ? 0 : 1, as: UInt8.self)
  default: break
  }
}

open class MPSMatrixDescriptor: NSObject {
  open var rows: Int, columns: Int, matrices: Int, rowBytes: Int, dataType: MPSDataType
  public private(set) var matrixBytes: Int
  public init(rows: Int, columns: Int, matrices: Int, rowBytes: Int, matrixBytes: Int, dataType: MPSDataType) { self.rows = rows; self.columns = columns; self.matrices = matrices; self.rowBytes = rowBytes; self.matrixBytes = matrixBytes; self.dataType = dataType }
  public convenience init(rows: Int, columns: Int, rowBytes: Int, dataType: MPSDataType) { self.init(rows: rows, columns: columns, matrices: 1, rowBytes: rowBytes, matrixBytes: rows * rowBytes, dataType: dataType) }
  public convenience init(dimensions: Int, columns: Int, rowBytes: Int, dataType: MPSDataType) { self.init(rows: dimensions, columns: columns, rowBytes: rowBytes, dataType: dataType) }
  public class func rowBytes(fromColumns c: Int, dataType: MPSDataType) -> Int { (c * dataType.bytes + 15) / 16 * 16 }
  public class func rowBytes(forColumns c: Int, dataType: MPSDataType) -> Int { rowBytes(fromColumns: c, dataType: dataType) }
}
open class MPSMatrix: NSObject, @unchecked Sendable {
  public let data: any MTLBuffer, offset: Int, rows: Int, columns: Int, matrices: Int, rowBytes: Int, matrixBytes: Int, dataType: MPSDataType
  public var device: any MTLDevice { data.device }
  public init(buffer: any MTLBuffer, offset: Int, descriptor d: MPSMatrixDescriptor) { data = buffer; self.offset = offset; rows = d.rows; columns = d.columns; matrices = d.matrices; rowBytes = d.rowBytes; matrixBytes = d.matrixBytes; dataType = d.dataType }
  public convenience init(buffer: any MTLBuffer, descriptor: MPSMatrixDescriptor) { self.init(buffer: buffer, offset: 0, descriptor: descriptor) }
  public convenience init(device: any MTLDevice, descriptor d: MPSMatrixDescriptor) { self.init(buffer: device.makeBuffer(length: max(16, d.matrices * d.matrixBytes), options: [])!, descriptor: d) }
  open func resourceSize() -> Int { matrices * matrixBytes }
  open func synchronize(on commandBuffer: any MTLCommandBuffer) {}
  func place(_ m: Int, _ r: Int, _ c: Int) -> UnsafeMutableRawPointer { data.contents() + offset + m * matrixBytes + r * rowBytes + c * dataType.bytes }
}
open class MPSVectorDescriptor: NSObject {
  open var length: Int, vectors: Int, dataType: MPSDataType
  public private(set) var vectorBytes: Int
  public init(length: Int, vectors: Int, vectorBytes: Int, dataType: MPSDataType) { self.length = length; self.vectors = vectors; self.vectorBytes = vectorBytes; self.dataType = dataType }
  public convenience init(length: Int, dataType: MPSDataType) { self.init(length: length, vectors: 1, vectorBytes: Self.vectorBytes(forLength: length, dataType: dataType), dataType: dataType) }
  public class func vectorBytes(forLength n: Int, dataType: MPSDataType) -> Int { (n * dataType.bytes + 15) / 16 * 16 }
}
open class MPSVector: NSObject, @unchecked Sendable {
  public let data: any MTLBuffer, offset: Int, length: Int, vectors: Int, vectorBytes: Int, dataType: MPSDataType
  public var device: any MTLDevice { data.device }
  public init(buffer: any MTLBuffer, offset: Int, descriptor d: MPSVectorDescriptor) { data = buffer; self.offset = offset; length = d.length; vectors = d.vectors; vectorBytes = d.vectorBytes; dataType = d.dataType }
  public convenience init(buffer: any MTLBuffer, descriptor: MPSVectorDescriptor) { self.init(buffer: buffer, offset: 0, descriptor: descriptor) }
  public convenience init(device: any MTLDevice, descriptor d: MPSVectorDescriptor) { self.init(buffer: device.makeBuffer(length: max(16, d.vectors * d.vectorBytes), options: [])!, descriptor: d) }
  open func resourceSize() -> Int { vectors * vectorBytes }
  open func synchronize(on commandBuffer: any MTLCommandBuffer) {}
}
/// result = alpha * left * right + beta * result
open class MPSMatrixMultiplication: MPSKernel {
  open var leftMatrixOrigin = MTLOriginMake(0, 0, 0), rightMatrixOrigin = MTLOriginMake(0, 0, 0), resultMatrixOrigin = MTLOriginMake(0, 0, 0), batchStart = 0, batchSize = Int.max
  private let turnLeft: Bool, turnRight: Bool, rows: Int, columns: Int, inner: Int, alpha: Float, beta: Float
  public init(device: any MTLDevice, transposeLeft: Bool, transposeRight: Bool, resultRows: Int, resultColumns: Int, interiorColumns: Int, alpha: Double, beta: Double) {
    turnLeft = transposeLeft; turnRight = transposeRight; rows = resultRows; columns = resultColumns; inner = interiorColumns; self.alpha = Float(alpha); self.beta = Float(beta); super.init(device: device)
  }
  public convenience init(device: any MTLDevice, resultRows: Int, resultColumns: Int, interiorColumns: Int) { self.init(device: device, transposeLeft: false, transposeRight: false, resultRows: resultRows, resultColumns: resultColumns, interiorColumns: interiorColumns, alpha: 1, beta: 0) }
  open func encode(commandBuffer: any MTLCommandBuffer, leftMatrix l: MPSMatrix, rightMatrix r: MPSMatrix, resultMatrix o: MPSMatrix) {
    let (lo, ro, oo) = (leftMatrixOrigin, rightMatrixOrigin, resultMatrixOrigin), first = batchStart, last = min(o.matrices, batchSize == .max ? .max : batchStart + batchSize)
    let turnLeft = turnLeft, turnRight = turnRight, rows = rows, columns = columns, inner = inner, alpha = alpha, beta = beta
    _simRun(commandBuffer) {
      for m in first..<max(first, last) {
        // An origin's x is the row, its y the column.
        let a = (0..<rows * inner).map { i in let y = i / inner, x = i % inner; return loaded(turnLeft ? l.place(m, x + lo.x, y + lo.y) : l.place(m, y + lo.x, x + lo.y), l.dataType) }
        let b = (0..<inner * columns).map { i in let y = i / columns, x = i % columns; return loaded(turnRight ? r.place(m, x + ro.x, y + ro.y) : r.place(m, y + ro.x, x + ro.y), r.dataType) }
        parallel(rows, inner * columns) { y in
          var sum = [Float](repeating: 0, count: columns)
          sum.withUnsafeMutableBufferPointer { s in b.withUnsafeBufferPointer { b in a.withUnsafeBufferPointer { a in if columns > 0, inner > 0 { _simAddRows(s.baseAddress!, b.baseAddress!, columns, a.baseAddress! + y * inner, 1, inner, columns) } } } }
          for x in 0..<columns { let p = o.place(m, y + oo.x, x + oo.y); store(p, o.dataType, alpha * sum[x] + (beta == 0 ? 0 : beta * loaded(p, o.dataType))) }
        }
      }
    }
  }
}
open class MPSMatrixVectorMultiplication: MPSKernel {
  private let turn: Bool, rows: Int, columns: Int, alpha: Float, beta: Float
  public init(device: any MTLDevice, transpose: Bool, rows: Int, columns: Int, alpha: Double, beta: Double) { turn = transpose; self.rows = rows; self.columns = columns; self.alpha = Float(alpha); self.beta = Float(beta); super.init(device: device) }
  public convenience init(device: any MTLDevice, rows: Int, columns: Int) { self.init(device: device, transpose: false, rows: rows, columns: columns, alpha: 1, beta: 0) }
  open func encode(commandBuffer: any MTLCommandBuffer, inputMatrix m: MPSMatrix, inputVector v: MPSVector, resultVector o: MPSVector) {
    let turn = turn, rows = rows, columns = columns, alpha = alpha, beta = beta
    _simRun(commandBuffer) {
      let x = (0..<columns).map { loaded(v.data.contents() + v.offset + $0 * v.dataType.bytes, v.dataType) }
      parallel(rows, columns) { r in
        var sum: Float = 0; for c in 0..<columns { sum += loaded(turn ? m.place(0, c, r) : m.place(0, r, c), m.dataType) * x[c] }
        let p = o.data.contents() + o.offset + r * o.dataType.bytes; store(p, o.dataType, alpha * sum + (beta == 0 ? 0 : beta * loaded(p, o.dataType)))
      }
    }
  }
}
