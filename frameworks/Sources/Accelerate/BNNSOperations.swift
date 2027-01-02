import Foundation

/// Why something can't be computed: memory is missing, or sizes or types don't fit.
struct _BNNSFail: Swift.Error {}

/// The numbers of an array, the last dimension running fastest.
struct _BNNSValues {
  var size: [Int], values: [Double]
  var count: Int { values.count }
  /// How far the numbers of each dimension are apart here.
  var steps: [Int] { var s = [Int](repeating: 1, count: size.count); for i in size.indices.dropLast().reversed() { s[i] = s[i + 1] * size[i + 1] }; return s }
  /// Calls `body` for each row in the direction of `axis`, with the place of its first number and the distance between them.
  func rows(_ axis: Int, _ body: (Int, Int, Int) -> Void) { let step = steps[axis], n = size[axis]; for i in 0..<count where i / step % n == 0 { body(i, step, n) } }
}

extension BNNSNDArrayDescriptor {
  static func one(_ type: BNNSDataType, _ p: UnsafeRawPointer, _ i: Int) throws -> Double {
    switch type {
    case BNNSDataTypeFloat32: Double(p.load(fromByteOffset: i * 4, as: Float.self))
    case BNNSDataTypeFloat16: Double(Self.half(p.load(fromByteOffset: i * 2, as: UInt16.self)))
    case BNNSDataTypeBFloat16: Double(Float(bitPattern: UInt32(p.load(fromByteOffset: i * 2, as: UInt16.self)) << 16))
    case BNNSDataTypeInt8: Double(p.load(fromByteOffset: i, as: Int8.self))
    case BNNSDataTypeUInt8: Double(p.load(fromByteOffset: i, as: UInt8.self))
    case BNNSDataTypeInt16: Double(p.load(fromByteOffset: i * 2, as: Int16.self))
    case BNNSDataTypeUInt16: Double(p.load(fromByteOffset: i * 2, as: UInt16.self))
    case BNNSDataTypeInt32: Double(p.load(fromByteOffset: i * 4, as: Int32.self))
    case BNNSDataTypeUInt32: Double(p.load(fromByteOffset: i * 4, as: UInt32.self))
    case BNNSDataTypeInt64: Double(p.load(fromByteOffset: i * 8, as: Int64.self))
    case BNNSDataTypeUInt64: Double(p.load(fromByteOffset: i * 8, as: UInt64.self))
    case BNNSDataTypeBoolean: p.load(fromByteOffset: i, as: UInt8.self) == 0 ? 0 : 1
    default: throw _BNNSFail()
    }
  }
  // Written out, because Swift has no Float16 on Intel Macs, and so apps built for them can't pass one either.
  static func half(_ h: UInt16) -> Float {
    let sign: Float = h & 0x8000 == 0 ? 1 : -1, e = Int(h >> 10 & 31), m = Float(h & 1023)
    return e == 31 ? (m == 0 ? sign * .infinity : .nan) : e == 0 ? sign * m * 0x1p-24 : sign * (1024 + m) * Float(sign: .plus, exponent: e - 25, significand: 1)
  }
  static func half(_ d: Double) -> UInt16 {
    if d.isNaN { return 0x7e00 }
    let sign: UInt16 = d.sign == .minus ? 0x8000 : 0, a = abs(d)
    if a >= 65520 { return sign | 0x7c00 }
    if a < 0x1p-14 { return sign | UInt16((a * 0x1p24).rounded(.toNearestOrEven)) }
    // A mantissa that is rounded up to 2048 moves on to the next exponent by itself.
    return sign + UInt16((Int(a.exponent) + 14) << 10) + UInt16((a * Double(sign: .plus, exponent: 10 - Int(a.exponent), significand: 1)).rounded(.toNearestOrEven))
  }

  func start(_ batch: Int) throws -> UnsafeMutableRawPointer { guard let data else { throw _BNNSFail() }; return data + batch * dataSize }
  func read(_ batch: Int = 0) throws -> _BNNSValues {
    let p = UnsafeRawPointer(try start(batch)), grid = grid, whole = data_type.rawValue & 0x60000 != 0, scale = data_scale == 0 ? 1 : Double(data_scale), bias = Double(data_bias)
    if data_type == .float { return .init(size: grid.size, values: grid.places.map { Double(p.load(fromByteOffset: $0 * 4, as: Float.self)) }) }
    if data_type == .indexed8 { guard let table_data else { throw _BNNSFail() }; return .init(size: grid.size, values: try grid.places.map { try Self.one(table_data_type, table_data, Int(p.load(fromByteOffset: $0, as: UInt8.self))) }) }
    return .init(size: grid.size, values: try grid.places.map { let v = try Self.one(data_type, p, $0); return whole ? v * scale + bias : v })
  }
  func write(_ values: [Double], _ batch: Int = 0) throws {
    let p = try start(batch), places = grid.places
    guard places.count == values.count else { throw _BNNSFail() }
    func put<T: FixedWidthInteger>(_: T.Type) {
      let scale = data_scale == 0 ? 1 : Double(data_scale), bias = Double(data_bias)
      for (i, v) in zip(places, values) {
        let r = ((v - bias) / scale).rounded(.toNearestOrEven)
        p.storeBytes(of: r.isNaN ? 0 : T(exactly: r) ?? (r < 0 ? T.min : T.max), toByteOffset: i * MemoryLayout<T>.size, as: T.self)
      }
    }
    switch data_type {
    case BNNSDataTypeFloat32: for (i, v) in zip(places, values) { p.storeBytes(of: Float(v), toByteOffset: i * 4, as: Float.self) }
    case BNNSDataTypeFloat16: for (i, v) in zip(places, values) { p.storeBytes(of: Self.half(v), toByteOffset: i * 2, as: UInt16.self) }
    case BNNSDataTypeBFloat16: for (i, v) in zip(places, values) { p.storeBytes(of: UInt16(truncatingIfNeeded: Float(v).bitPattern >> 16), toByteOffset: i * 2, as: UInt16.self) }
    case BNNSDataTypeInt8: put(Int8.self)
    case BNNSDataTypeUInt8: put(UInt8.self)
    case BNNSDataTypeInt16: put(Int16.self)
    case BNNSDataTypeUInt16: put(UInt16.self)
    case BNNSDataTypeInt32: put(Int32.self)
    case BNNSDataTypeUInt32: put(UInt32.self)
    case BNNSDataTypeInt64: put(Int64.self)
    case BNNSDataTypeUInt64: put(UInt64.self)
    case BNNSDataTypeBoolean: for (i, v) in zip(places, values) { p.storeBytes(of: v == 0 ? 0 : 1, toByteOffset: i, as: UInt8.self) }
    default: throw _BNNSFail()
    }
  }
  /// Row major matrices, pictures and the like give their sizes from the columns on. As matrices they are read the other way round, rows before columns.
  var columnsFirst: Bool { layout.rawValue & 0x8000 == 0 && rank > 1 && layout != BNNSDataLayoutColumnMajorMatrix }
  var rowSizes: [Int] { columnsFirst ? sizes.reversed() : sizes }
  private static func turned(_ v: _BNNSValues) -> _BNNSValues {
    var at = [0]; let steps = v.steps
    for i in v.size.indices.reversed() { at = at.flatMap { p in (0..<v.size[i]).map { p + $0 * steps[i] } } }
    return .init(size: v.size.reversed(), values: at.map { v.values[$0] })
  }
  func readRows(_ batch: Int = 0) throws -> _BNNSValues { let v = try read(batch); return columnsFirst ? Self.turned(v) : v }
  func writeRows(_ values: [Double], _ batch: Int = 0) throws {
    guard values.count == grid.count else { throw _BNNSFail() }
    try write(columnsFirst ? Self.turned(.init(size: rowSizes, values: values)).values : values, batch)
  }
  var sizes: [Int] { _list(size, rank) }
  func axis(_ a: Int) throws -> Int { guard (0..<rank).contains(a) else { throw _BNNSFail() }; return a }
}

enum _BNNSMath {
  static func unit() -> Double { Double.random(in: 0..<1) }
  static func activate(_ it: BNNSActivation, _ v: inout _BNNSValues, axes: [Int]) throws {
    let a = Double(it.alpha), b = Double(it.beta), f: (Double) -> Double
    func sigmoid(_ x: Double) -> Double { 1 / (1 + exp(-x)) }
    func gumbel() -> Double { -log(-log(a * unit() + b) + b) }
    switch it.function {
    case BNNSActivationFunctionIdentity: return
    case BNNSActivationFunctionRectifiedLinear: f = { $0 < 0 ? 0 : $0 }
    case BNNSActivationFunctionLeakyRectifiedLinear: f = { $0 < 0 ? a * $0 : $0 }
    case BNNSActivationFunctionSigmoid: f = sigmoid
    case BNNSActivationFunctionTanh: f = { tanh($0) }
    case BNNSActivationFunctionScaledTanh: f = { a * tanh($0 * b) }
    case BNNSActivationFunctionAbs: f = { abs($0) }
    case BNNSActivationFunctionLinear: f = { a * $0 }
    case BNNSActivationFunctionClamp: f = { min(max($0, a), b) }
    case BNNSActivationFunctionIntegerLinearSaturate: f = { ((($0 * Double(it.iscale)) + Double(it.ioffset)) * exp2(-Double(it.ishift))).rounded(.down) }
    case BNNSActivationFunctionSoftmax, BNNSActivationFunctionLogSoftmax:
      // Several axes count as one: the numbers of each are gathered under the place they have in the other directions.
      let logs = it.function == BNNSActivationFunctionLogSoftmax, group = groups(v.size, axes), n = (group.max() ?? -1) + 1
      var top = [Double](repeating: -.infinity, count: n), sum = [Double](repeating: 0, count: n)
      for (g, x) in zip(group, v.values) { top[g] = max(top[g], x) }
      for (g, x) in zip(group, v.values) { sum[g] += exp(x - top[g]) }
      for (i, g) in group.enumerated() { let x = v.values[i] - top[g]; v.values[i] = logs ? x - log(sum[g]) : exp(x) / sum[g] }
      return
    case BNNSActivationFunctionGELUApproximation: f = { 0.5 * $0 * (1 + tanh(a * ($0 + b * $0 * $0 * $0))) }
    case BNNSActivationFunctionGELUApproximation2, BNNSActivationFunctionHardSwish: f = { $0 * min(max($0 + 3, 0), 6) / 6 }
    case BNNSActivationFunctionGELUApproximationSigmoid: f = { $0 * sigmoid(1.702 * $0) }
    case BNNSActivationFunctionGELU: f = { 0.5 * $0 * (1 + erf($0 / 2.0.squareRoot())) }
    case BNNSActivationFunctionErf: f = { erf($0) }
    case BNNSActivationFunctionGumbel: f = { _ in gumbel() }
    case BNNSActivationFunctionGumbelMax: f = { $0 + gumbel() }
    case BNNSActivationFunctionHardSigmoid: f = { max(0, min(1, a * $0 + b)) }
    case BNNSActivationFunctionSoftplus: f = { let x = b * $0; return a * (x > 30 ? x : log1p(exp(x))) }
    case BNNSActivationFunctionSoftsign: f = { $0 / (1 + abs($0)) }
    case BNNSActivationFunctionELU: f = { $0 < 0 ? a * expm1($0) : $0 }
    case BNNSActivationFunctionCELU: f = { $0 < 0 ? a * expm1($0 / a) : $0 }
    case BNNSActivationFunctionSELU: f = { 1.0507009873554805 * ($0 < 0 ? 1.6732632423543772 * expm1($0) : $0) }
    case BNNSActivationFunctionClampedLeakyRectifiedLinear: f = { min($0 < 0 ? a * $0 : $0, b) }
    case BNNSActivationFunctionLinearWithBias: f = { a * $0 + b }
    case BNNSActivationFunctionLogSigmoid: f = { $0 < -30 ? $0 : -log1p(exp(-$0)) }
    case BNNSActivationFunctionHardShrink: f = { abs($0) < abs(a) ? 0 : $0 }
    case BNNSActivationFunctionSoftShrink: f = { abs($0) < abs(a) ? 0 : $0 - copysign(a, $0) }
    case BNNSActivationFunctionTanhShrink: f = { $0 - tanh($0) }
    case BNNSActivationFunctionThreshold: f = { $0 <= a ? b : $0 }
    case BNNSActivationFunctionSiLU: f = { $0 * sigmoid($0) }
    case BNNSActivationFunctionReLU6: f = { min(max($0, 0), 6) }
    default: throw _BNNSFail()
    }
    for i in v.values.indices { v.values[i] = f(v.values[i]) }
  }
  /// For each number, which group it is in when `axes` are taken together.
  static func groups(_ size: [Int], _ axes: [Int]) -> [Int] {
    var all = [0], n = 1
    for (i, s) in size.enumerated() { let one = axes.contains(i); all = all.flatMap { g in (0..<s).map { one ? g : g * s + $0 } }; if !one { n *= s } }
    return all
  }

  static func reduce(_ f: BNNSReduceFunction, _ v: _BNNSValues, _ weights: _BNNSValues?, to size: [Int], epsilon: Double) throws -> [Double] {
    guard size.count == v.size.count, zip(size, v.size).allSatisfy({ $0 == $1 || $0 == 1 }), v.count > 0 else { throw _BNNSFail() }
    let axes = size.indices.filter { size[$0] != v.size[$0] }, group = groups(v.size, axes)
    var x = v.values, rows = [[Double]](repeating: [], count: size.reduce(1, *))
    if let weights { for (i, w) in try spread(weights, to: v.size).enumerated() { x[i] *= w } }
    for (g, x) in zip(group, x) { rows[g].append(x) }
    return try rows.map { r in
      switch f {
      case BNNSReduceFunctionMax: r.max()!
      case BNNSReduceFunctionMin: r.min()!
      case BNNSReduceFunctionArgMax: Double(r.indices.max { r[$0] < r[$1] || r[$0] == r[$1] && $0 > $1 }!)
      case BNNSReduceFunctionArgMin: Double(r.indices.min { r[$0] < r[$1] || r[$0] == r[$1] && $0 < $1 }!)
      case BNNSReduceFunctionSum: r.reduce(0, +)
      case BNNSReduceFunctionMean: r.reduce(0, +) / Double(r.count)
      case BNNSReduceFunctionMeanNonZero: r.reduce(0, +) / Double(max(1, r.count { $0 != 0 }))
      case BNNSReduceFunctionSumSquare: r.reduce(0) { $0 + $1 * $1 }
      case BNNSReduceFunctionSumLog: r.reduce(0) { $0 + log($1 + epsilon) }
      case BNNSReduceFunctionLogSum: log(r.reduce(0, +))
      case BNNSReduceFunctionL1Norm: r.reduce(0) { $0 + abs($1) }
      case BNNSReduceFunctionL2Norm: r.reduce(0) { $0 + $1 * $1 }.squareRoot()
      case BNNSReduceFunctionLogSumExp: { let top = r.max()!; return top.isInfinite ? top : top + log(r.reduce(0) { $0 + exp($1 - top) }) }()
      case BNNSReduceFunctionProduct: r.reduce(1, *)
      case BNNSReduceFunctionLogicalOr: r.contains { $0 != 0 } ? 1 : 0
      case BNNSReduceFunctionLogicalAnd: r.allSatisfy { $0 != 0 } ? 1 : 0
      default: throw _BNNSFail()
      }
    }
  }
  /// The numbers repeated in the directions in which there is only one. Missing dimensions are the first ones.
  static func spread(_ v: _BNNSValues, to size: [Int]) throws -> [Double] {
    if v.size == size { return v.values }
    let own = Array(repeating: 1, count: max(0, size.count - v.size.count)) + v.size
    guard own.count == size.count, zip(own, size).allSatisfy({ $0 == $1 || $0 == 1 }) else { throw _BNNSFail() }
    let steps = _BNNSValues(size: own, values: []).steps
    var at = [0]
    for i in size.indices { at = at.flatMap { a in (0..<size[i]).map { a + (own[i] == 1 ? 0 : $0 * steps[i]) } } }
    return at.map { v.values[$0] }
  }
  static func multiply(_ a: _BNNSValues, _ ta: Bool, _ b: _BNNSValues, _ tb: Bool, to size: [Int], alpha: Double) throws -> [Double] {
    func whole(_ v: _BNNSValues) -> _BNNSValues { v.size.count < 2 ? .init(size: [1] + v.size, values: v.values) : v }
    let a = whole(a), b = whole(b), out = size.count < 2 ? [1] + size : size, n = out.count, rows = out[n - 2], cols = out[n - 1]
    let (aRows, inner) = ta ? (a.size[a.size.count - 1], a.size[a.size.count - 2]) : (a.size[a.size.count - 2], a.size[a.size.count - 1])
    let (bInner, bCols) = tb ? (b.size[b.size.count - 1], b.size[b.size.count - 2]) : (b.size[b.size.count - 2], b.size[b.size.count - 1])
    guard aRows == rows, bCols == cols, inner == bInner else { throw _BNNSFail() }
    let many = Array(out.dropLast(2)), x = try spread(a, to: many + a.size.suffix(2)), y = try spread(b, to: many + b.size.suffix(2))
    var r = [Double](repeating: 0, count: out.reduce(1, *))
    for m in 0..<many.reduce(1, *) { let p = m * rows * inner, q = m * inner * cols, o = m * rows * cols
      for i in 0..<rows { for k in 0..<inner { let f = alpha * x[p + (ta ? k * rows + i : i * inner + k)]
        for j in 0..<cols { r[o + i * cols + j] += f * y[q + (tb ? j * inner + k : k * cols + j)] }
      } }
    }
    return r
  }
  static func compare(_ a: Double, _ b: Double, _ how: BNNSRelationalOperator) throws -> Bool {
    let x = a != 0, y = b != 0
    return switch how {
    case BNNSRelationalOperatorEqual: a == b
    case BNNSRelationalOperatorLess: a < b
    case BNNSRelationalOperatorLessEqual: a <= b
    case BNNSRelationalOperatorGreater: a > b
    case BNNSRelationalOperatorGreaterEqual: a >= b
    case BNNSRelationalOperatorNotEqual: a != b
    case BNNSRelationalOperatorLogicalAND: x && y
    case BNNSRelationalOperatorLogicalOR: x || y
    case BNNSRelationalOperatorLogicalNOT: !x
    case BNNSRelationalOperatorLogicalNAND: !(x && y)
    case BNNSRelationalOperatorLogicalNOR: !(x || y)
    case BNNSRelationalOperatorLogicalXOR: x != y
    default: throw _BNNSFail()
    }
  }
  static func combine(_ f: BNNSReduceFunction, _ old: Double, _ new: Double) throws -> Double {
    switch f {
    case BNNSReduceFunctionNone: new
    case BNNSReduceFunctionSum: old + new
    case BNNSReduceFunctionProduct: old * new
    case BNNSReduceFunctionMax: max(old, new)
    case BNNSReduceFunctionMin: min(old, new)
    default: throw _BNNSFail()
    }
  }
}

extension BNNS {
  static func sure(_ body: () throws -> Void) throws { do { try body() } catch { throw Error.layerApplyFail } }

  public enum ActivationFunction {
    case abs, celu(alpha: Float), clamp(bounds: ClosedRange<Float>), clampedLeakyRectifiedLinear(alpha: Float, beta: Float), elu(alpha: Float), geluApproximation(alpha: Float, beta: Float), geluApproximation2(alpha: Float, beta: Float), gumbel(alpha: Float, beta: Float), gumbelMax(alpha: Float, beta: Float)
    case hardShrink(alpha: Float), hardSigmoid(alpha: Float, beta: Float), hardSwish(alpha: Float, beta: Float), identity, leakyRectifiedLinear(alpha: Float), linear(alpha: Float), linearWithBias(alpha: Float, beta: Float), logSigmoid, logSoftmax, rectifiedLinear, scaledTanh(alpha: Float, beta: Float)
    case selu, sigmoid, silu, softmax, softplus(alpha: Float, beta: Float), softShrink(alpha: Float), softsign, tanh, tanhShrink, threshold(alpha: Float, beta: Float)
    public var bnnsActivation: BNNSActivation {
      func make(_ f: BNNSActivationFunction, _ a: Float = 0, _ b: Float = 0) -> BNNSActivation { .init(function: f, alpha: a, beta: b) }
      return switch self {
      case .abs: make(BNNSActivationFunctionAbs)
      case .celu(let a): make(BNNSActivationFunctionCELU, a)
      case .clamp(let r): make(BNNSActivationFunctionClamp, r.lowerBound, r.upperBound)
      case .clampedLeakyRectifiedLinear(let a, let b): make(BNNSActivationFunctionClampedLeakyRectifiedLinear, a, b)
      case .elu(let a): make(BNNSActivationFunctionELU, a)
      case .geluApproximation(let a, let b): make(BNNSActivationFunctionGELUApproximation, a, b)
      case .geluApproximation2(let a, let b): make(BNNSActivationFunctionGELUApproximation2, a, b)
      case .gumbel(let a, let b): make(BNNSActivationFunctionGumbel, a, b)
      case .gumbelMax(let a, let b): make(BNNSActivationFunctionGumbelMax, a, b)
      case .hardShrink(let a): make(BNNSActivationFunctionHardShrink, a)
      case .hardSigmoid(let a, let b): make(BNNSActivationFunctionHardSigmoid, a, b)
      case .hardSwish(let a, let b): make(BNNSActivationFunctionHardSwish, a, b)
      case .identity: make(BNNSActivationFunctionIdentity)
      case .leakyRectifiedLinear(let a): make(BNNSActivationFunctionLeakyRectifiedLinear, a)
      case .linear(let a): make(BNNSActivationFunctionLinear, a)
      case .linearWithBias(let a, let b): make(BNNSActivationFunctionLinearWithBias, a, b)
      case .logSigmoid: make(BNNSActivationFunctionLogSigmoid)
      case .logSoftmax: make(BNNSActivationFunctionLogSoftmax)
      case .rectifiedLinear: make(BNNSActivationFunctionRectifiedLinear)
      case .scaledTanh(let a, let b): make(BNNSActivationFunctionScaledTanh, a, b)
      case .selu: make(BNNSActivationFunctionSELU)
      case .sigmoid: make(BNNSActivationFunctionSigmoid)
      case .silu: make(BNNSActivationFunctionSiLU)
      case .softmax: make(BNNSActivationFunctionSoftmax)
      case .softplus(let a, let b): make(BNNSActivationFunctionSoftplus, a, b)
      case .softShrink(let a): make(BNNSActivationFunctionSoftShrink, a)
      case .softsign: make(BNNSActivationFunctionSoftsign)
      case .tanh: make(BNNSActivationFunctionTanh)
      case .tanhShrink: make(BNNSActivationFunctionTanhShrink)
      case .threshold(let a, let b): make(BNNSActivationFunctionThreshold, a, b)
      }
    }
  }
  public enum ReductionFunction {
    case max, argMax, mean, meanNonZero, min, argMin, sum, sumOfAbsolutes, sumOfLogs(epsilon: Float), sumOfSquares, logicalAnd, all, logicalOr, any, maxIndex, minIndex, l2Norm, logSumExp, product
    var epsilon: Float { if case .sumOfLogs(let e) = self { e } else { 0 } }
    public var bnnsReduceFunction: BNNSReduceFunction {
      switch self {
      case .max: BNNSReduceFunctionMax
      case .argMax, .maxIndex: BNNSReduceFunctionArgMax
      case .mean: BNNSReduceFunctionMean
      case .meanNonZero: BNNSReduceFunctionMeanNonZero
      case .min: BNNSReduceFunctionMin
      case .argMin, .minIndex: BNNSReduceFunctionArgMin
      case .sum: BNNSReduceFunctionSum
      case .sumOfAbsolutes: BNNSReduceFunctionL1Norm
      case .sumOfLogs: BNNSReduceFunctionSumLog
      case .sumOfSquares: BNNSReduceFunctionSumSquare
      case .logicalAnd, .all: BNNSReduceFunctionLogicalAnd
      case .logicalOr, .any: BNNSReduceFunctionLogicalOr
      case .l2Norm: BNNSReduceFunctionL2Norm
      case .logSumExp: BNNSReduceFunctionLogSumExp
      case .product: BNNSReduceFunctionProduct
      }
    }
  }
  @frozen public struct RelationalOperator: Hashable, Sendable {
    let how: BNNSRelationalOperator
    public static var equal: Self { .init(how: BNNSRelationalOperatorEqual) }
    public static var less: Self { .init(how: BNNSRelationalOperatorLess) }
    public static var lessEqual: Self { .init(how: BNNSRelationalOperatorLessEqual) }
    public static var greater: Self { .init(how: BNNSRelationalOperatorGreater) }
    public static var greaterEqual: Self { .init(how: BNNSRelationalOperatorGreaterEqual) }
    public static var notEqual: Self { .init(how: BNNSRelationalOperatorNotEqual) }
    public static var and: Self { .init(how: BNNSRelationalOperatorLogicalAND) }
    public static var or: Self { .init(how: BNNSRelationalOperatorLogicalOR) }
    public static var not: Self { .init(how: BNNSRelationalOperatorLogicalNOT) }
    public static var nand: Self { .init(how: BNNSRelationalOperatorLogicalNAND) }
    public static var nor: Self { .init(how: BNNSRelationalOperatorLogicalNOR) }
    public static var xor: Self { .init(how: BNNSRelationalOperatorLogicalXOR) }
  }
  @frozen public struct Norm: RawRepresentable, Hashable, Sendable {
    public var rawValue: Float
    public init(rawValue: Float) { self.rawValue = rawValue }
    public static var taxicab: Norm { .init(rawValue: 1) }
    public static var l1: Norm { taxicab }
    public static var euclidean: Norm { .init(rawValue: 2) }
    public static var l2: Norm { euclidean }
    public static var maximum: Norm { .init(rawValue: .infinity) }
    public static var lInfinity: Norm { maximum }
  }
  public enum ShuffleType { case depthToSpaceNCHW, pixelShuffleNCHW, pixelUnshuffleNCHW, spaceToDepthNCHW }

  public static func applyActivation(activation: ActivationFunction, input: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, batchSize: Int, filterParameters: BNNSFilterParameters? = nil) throws { try applyActivation(activation: activation, axes: [input.grid.innermost], input: input, output: output, batchSize: batchSize) }
  public static func applyActivation(activation: ActivationFunction, axes: [Int], input: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, batchSize: Int, filterParameters: BNNSFilterParameters? = nil) throws { try sure { try _activate(activation.bnnsActivation, axes, input, output, 0..<batchSize) } }
  static func _activate(_ f: BNNSActivation, _ axes: [Int], _ input: BNNSNDArrayDescriptor, _ output: BNNSNDArrayDescriptor, _ batches: Range<Int>) throws {
    for a in axes { _ = try input.axis(a) }
    for b in batches { var v = try input.read(b); guard v.size == output.sizes else { throw _BNNSFail() }; try _BNNSMath.activate(f, &v, axes: axes); try output.write(v.values, b) }
  }
  public static func applyReduction(_ reductionFunction: ReductionFunction, input: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, weights: BNNSNDArrayDescriptor?, filterParameters: BNNSFilterParameters? = nil) throws {
    try sure { try _reduce(reductionFunction.bnnsReduceFunction, reductionFunction.epsilon, input, output, weights, 0) }
  }
  static func _reduce(_ f: BNNSReduceFunction, _ epsilon: Float, _ input: BNNSNDArrayDescriptor, _ output: BNNSNDArrayDescriptor, _ weights: BNNSNDArrayDescriptor?, _ batch: Int) throws {
    try output.write(_BNNSMath.reduce(f, input.read(batch), weights.flatMap { $0.data == nil ? nil : $0 }?.read(), to: output.sizes, epsilon: Double(epsilon)), batch)
  }
  public static func copy(_ source: BNNSNDArrayDescriptor, to destination: BNNSNDArrayDescriptor, filterParameters: BNNSFilterParameters? = nil) throws {
    try sure {
      guard source.sizes == destination.sizes else { throw _BNNSFail() }
      if source.data_type == destination.data_type, source.layout == destination.layout, source.grid.stride == destination.grid.stride, source.grid.extent == source.grid.count, source.data_scale == destination.data_scale, source.data_bias == destination.data_bias, source.data_type.rawValue & 0x80000 == 0 {
        try destination.start(0).copyMemory(from: source.start(0), byteCount: source.dataSize)
      } else { try destination.write(source.read().values) }
    }
  }
  public static func copyBandPart(_ source: BNNSNDArrayDescriptor, to destination: BNNSNDArrayDescriptor, lowerBandCount: Int?, upperBandCount: Int?, filterParameters: BNNSFilterParameters? = nil) throws {
    try sure {
      var v = try source.readRows()
      guard v.size.count >= 2, v.size == destination.rowSizes else { throw _BNNSFail() }
      let cols = v.size[v.size.count - 1], rows = v.size[v.size.count - 2]
      for i in v.values.indices { let c = i % cols, r = i / cols % rows; if r - c > lowerBandCount ?? rows || c - r > upperBandCount ?? cols { v.values[i] = 0 } }
      try destination.writeRows(v.values)
    }
  }
  public static func transpose(input: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, firstTransposeAxis: Int, secondTransposeAxis: Int, filterParameters: BNNSFilterParameters? = nil) throws {
    try sure { var order = Array(0..<input.rank); order.swapAt(try input.axis(firstTransposeAxis), try input.axis(secondTransposeAxis)); try _permute(input, output, order, 0) }
  }
  static func _permute(_ input: BNNSNDArrayDescriptor, _ output: BNNSNDArrayDescriptor, _ order: [Int], _ batch: Int) throws {
    let v = try input.read(batch), steps = v.steps
    guard order.sorted() == Array(v.size.indices), order.map({ v.size[$0] }) == output.sizes else { throw _BNNSFail() }
    var at = [0]
    for a in order { at = at.flatMap { p in (0..<v.size[a]).map { p + $0 * steps[a] } } }
    try output.write(at.map { v.values[$0] }, batch)
  }
  public static func applyTopK(k: Int, input: BNNSNDArrayDescriptor, bestValues: BNNSNDArrayDescriptor, bestIndices: BNNSNDArrayDescriptor, axis: Int, batchSize: Int, filterParameters: BNNSFilterParameters? = nil) throws { try sure { for b in 0..<batchSize { try _topK(k, axis, input, bestValues, bestIndices, b) } } }
  static func _topK(_ k: Int, _ axis: Int, _ input: BNNSNDArrayDescriptor, _ values: BNNSNDArrayDescriptor, _ indices: BNNSNDArrayDescriptor?, _ batch: Int) throws {
    let v = try input.read(batch), axis = try input.axis(axis)
    var size = v.size; size[axis] = k
    guard k > 0, k <= v.size[axis], values.sizes == size, indices == nil || indices!.sizes == size else { throw _BNNSFail() }
    var best = _BNNSValues(size: size, values: Array(repeating: 0, count: size.reduce(1, *))), at = best, rows: [[(Double, Int)]] = []
    v.rows(axis) { start, step, n in
      // Only the best are kept in order, because a list of words is long and k is small.
      var top: [(Double, Int)] = []
      for i in 0..<n { let x = v.values[start + i * step]
        if top.count == k, !(x > top[k - 1].0) { continue }
        top.insert((x, i), at: top.firstIndex { x > $0.0 } ?? top.count); if top.count > k { top.removeLast() }
      }
      rows.append(top)
    }
    var row = 0
    let empty = best; empty.rows(axis) { start, step, _ in for (i, t) in rows[row].enumerated() { best.values[start + i * step] = t.0; at.values[start + i * step] = Double(t.1) }; row += 1 }
    try values.write(best.values, batch); try indices?.write(at.values, batch)
  }
  public static func applyInTopK(k: Int, input: BNNSNDArrayDescriptor, testIndices: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, axis: Int, batchSize: Int, filterParameters: BNNSFilterParameters? = nil) throws {
    try sure {
      for b in 0..<batchSize {
        let v = try input.read(b), test = try testIndices.read(b).values, axis = try input.axis(axis)
        guard test.count == v.count / max(1, v.size[axis]), test.allSatisfy({ $0 >= 0 && Int($0) < v.size[axis] }) else { throw _BNNSFail() }
        var result: [Double] = []
        v.rows(axis) { start, step, n in let x = v.values[start + Int(test[result.count]) * step]; result.append((0..<n).count { v.values[start + $0 * step] > x } < k ? 1 : 0) }
        try output.write(result, b)
      }
    }
  }
  public static func applyMatrixMultiplication(inputA: BNNSNDArrayDescriptor, transposed transposeA: Bool, inputB: BNNSNDArrayDescriptor, transposed transposeB: Bool, output: BNNSNDArrayDescriptor, alpha: Float, workspace: UnsafeMutableRawBufferPointer?, filterParameters: BNNSFilterParameters? = nil) throws {
    try sure { try output.writeRows(_BNNSMath.multiply(inputA.readRows(), transposeA, inputB.readRows(), transposeB, to: output.rowSizes, alpha: Double(alpha))) }
  }
  /// No room is needed.
  public static func matrixMultiplicationWorkspaceSize(inputA: BNNSNDArrayDescriptor, transposed transposeA: Bool, inputB: BNNSNDArrayDescriptor, transposed transposeB: Bool, output: BNNSNDArrayDescriptor, alpha: Float, filterParameters: BNNSFilterParameters? = nil) -> Int? { 0 }
  public static func clip(to bounds: ClosedRange<Float>, input: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor) throws { try applyActivation(activation: .clamp(bounds: bounds), input: input, output: output, batchSize: 1) }
  public static func computeNorm(input: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, axes: [Int]? = nil) throws {
    try sure {
      let v = try input.read(), size = v.size.indices.map { axes?.contains($0) ?? true ? 1 : v.size[$0] }
      let r = try _BNNSMath.reduce(BNNSReduceFunctionL2Norm, v, nil, to: size, epsilon: 0); try output.write(r)
    }
  }
  public static func clipByNorm(threshold: Float, input: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, axes: [Int]? = nil) throws {
    try sure {
      var v = try input.read(); let size = v.size.indices.map { axes?.contains($0) ?? true ? 1 : v.size[$0] }, t = Double(threshold)
      let norm = try _BNNSMath.spread(.init(size: size, values: _BNNSMath.reduce(BNNSReduceFunctionL2Norm, v, nil, to: size, epsilon: 0)), to: v.size)
      for i in v.values.indices where norm[i] > t { v.values[i] *= t / norm[i] }
      try output.write(v.values)
    }
  }
  /// `globalNorm` is computed from the inputs if it is 0.
  public static func clipByGlobalNorm(threshold: Float, inputs: [BNNSNDArrayDescriptor], outputs: [BNNSNDArrayDescriptor], globalNorm: Float) throws {
    try sure {
      guard inputs.count == outputs.count else { throw _BNNSFail() }
      let all = try inputs.map { try $0.read().values }, norm = globalNorm > 0 ? Double(globalNorm) : all.joined().reduce(0) { $0 + $1 * $1 }.squareRoot(), f = norm > Double(threshold) ? Double(threshold) / norm : 1
      for (v, o) in zip(all, outputs) { try o.write(v.map { $0 * f }) }
    }
  }
  public static func compare(_ input0: BNNSNDArrayDescriptor, _ input1: BNNSNDArrayDescriptor, using relationalOperator: RelationalOperator, output: BNNSNDArrayDescriptor) throws { try sure { try _compare(input0, input1, relationalOperator.how, output) } }
  static func _compare(_ a: BNNSNDArrayDescriptor, _ b: BNNSNDArrayDescriptor, _ how: BNNSRelationalOperator, _ output: BNNSNDArrayDescriptor) throws {
    let x = try _BNNSMath.spread(a.read(), to: output.sizes), y = b.data == nil && how == BNNSRelationalOperatorLogicalNOT ? x : try _BNNSMath.spread(b.read(), to: output.sizes)
    try output.write(zip(x, y).map { try _BNNSMath.compare($0, $1, how) ? 1 : 0 })
  }
  public static func tile(input: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, filterParameters: BNNSFilterParameters? = nil) throws {
    try sure {
      let v = try input.read(), size = output.sizes, steps = v.steps
      guard size.count == v.size.count, zip(size, v.size).allSatisfy({ $1 > 0 && $0 % $1 == 0 }) else { throw _BNNSFail() }
      var at = [0]
      for i in size.indices { at = at.flatMap { a in (0..<size[i]).map { a + $0 % v.size[i] * steps[i] } } }
      try output.write(at.map { v.values[$0] })
    }
  }

  // MARK: Picking and placing

  /// Where the slices of `whole` begin that `indices` name in the direction of `axis`, in the order of an array in which the indices stand in place of that direction.
  static func picked(_ whole: _BNNSValues, _ indices: _BNNSValues, _ axis: Int) throws -> [Int] {
    let step = whole.steps[axis], n = whole.size[axis], outer = whole.size[..<axis].reduce(1, *)
    let at = try indices.values.map { i in let i = Int(i) < 0 ? Int(i) + n : Int(i); guard (0..<n).contains(i) else { throw _BNNSFail() }; return i }
    return (0..<outer).flatMap { o in at.flatMap { i in (0..<step).map { (o * n + i) * step + $0 } } }
  }
  /// The same for indices whose last dimension names a place in several directions.
  static func pickedND(_ whole: _BNNSValues, _ indices: _BNNSValues) throws -> [Int] {
    guard let depth = indices.size.last, depth > 0, depth <= whole.size.count else { throw _BNNSFail() }
    let steps = whole.steps, slice = steps[depth - 1]
    return try stride(from: 0, to: indices.count, by: depth).flatMap { s -> [Int] in
      var at = 0
      for d in 0..<depth { let n = whole.size[d], given = Int(indices.values[s + d]), i = given < 0 ? given + n : given; guard (0..<n).contains(i) else { throw _BNNSFail() }; at += i * steps[d] }
      return (0..<slice).map { at + $0 }
    }
  }
  static func _gather(_ input: BNNSNDArrayDescriptor, _ indices: BNNSNDArrayDescriptor, _ output: BNNSNDArrayDescriptor, _ axis: Int?) throws {
    let v = try input.read(), i = try indices.read(); try output.write((axis == nil ? pickedND(v, i) : picked(v, i, input.axis(axis!))).map { v.values[$0] })
  }
  static func _scatter(_ input: BNNSNDArrayDescriptor, _ indices: BNNSNDArrayDescriptor, _ output: BNNSNDArrayDescriptor, _ axis: Int?, _ f: BNNSReduceFunction) throws {
    let v = try input.read(), i = try indices.read(); var o = try output.read()
    let at = try axis == nil ? pickedND(o, i) : picked(o, i, output.axis(axis!))
    guard at.count == v.count else { throw _BNNSFail() }
    for (p, x) in zip(at, v.values) { o.values[p] = try _BNNSMath.combine(f, o.values[p], x) }
    try output.write(o.values)
  }
  public static func gather(input: BNNSNDArrayDescriptor, indices: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, axis: Int, filterParameters: BNNSFilterParameters? = nil) throws { try sure { try _gather(input, indices, output, axis) } }
  public static func gatherND(input: BNNSNDArrayDescriptor, indices: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, filterParameters: BNNSFilterParameters? = nil) throws { try sure { try _gather(input, indices, output, nil) } }
  public static func scatter(input: BNNSNDArrayDescriptor, indices: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, axis: Int, filterParameters: BNNSFilterParameters? = nil) throws { try sure { try _scatter(input, indices, output, axis, BNNSReduceFunctionNone) } }
  public static func scatter(input: BNNSNDArrayDescriptor, indices: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, axis: Int, reductionFunction: ReductionFunction, filterParameters: BNNSFilterParameters? = nil) throws { try sure { try _scatter(input, indices, output, axis, reductionFunction.bnnsReduceFunction) } }
  public static func scatterND(input: BNNSNDArrayDescriptor, indices: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, filterParameters: BNNSFilterParameters? = nil) throws { try sure { try _scatter(input, indices, output, nil, BNNSReduceFunctionNone) } }
  public static func scatterND(input: BNNSNDArrayDescriptor, indices: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, reductionFunction: ReductionFunction, filterParameters: BNNSFilterParameters? = nil) throws { try sure { try _scatter(input, indices, output, nil, reductionFunction.bnnsReduceFunction) } }
}
