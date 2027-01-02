import Foundation

public typealias BNNSFilter = UnsafeMutableRawPointer

/// What a filter does with one batch: its inputs, its output, and which batch it is.
final class _BNNSRun {
  let inputs: [BNNSNDArrayDescriptor], output: BNNSNDArrayDescriptor, body: ([BNNSNDArrayDescriptor], BNNSNDArrayDescriptor, Int) throws -> Void
  init(_ inputs: [BNNSNDArrayDescriptor], _ output: BNNSNDArrayDescriptor, _ body: @escaping ([BNNSNDArrayDescriptor], BNNSNDArrayDescriptor, Int) throws -> Void) { self.inputs = inputs; self.output = output; self.body = body }
  var filter: BNNSFilter { Unmanaged.passRetained(self).toOpaque() }
  static func of(_ filter: BNNSFilter?) -> _BNNSRun? { filter.map { Unmanaged<_BNNSRun>.fromOpaque($0).takeUnretainedValue() } }

  static func activation(_ f: BNNSActivation, _ axes: [Int]?, _ i: BNNSNDArrayDescriptor, _ o: BNNSNDArrayDescriptor) -> _BNNSRun? {
    guard i.sizes == o.sizes else { return nil }
    return .init([i], o) { try BNNS._activate(f, axes ?? [i.grid.innermost], $0[0], $1, $2..<$2 + 1) }
  }
  static func arithmetic(_ f: BNNSArithmeticFunction, _ activation: BNNSActivation, _ inputs: [BNNSNDArrayDescriptor], _ o: BNNSNDArrayDescriptor) -> _BNNSRun? {
    guard inputs.allSatisfy({ $0.rank == o.rank && zip($0.sizes, o.sizes).allSatisfy { $0 == $1 || $0 == 1 } }) else { return nil }
    return .init(inputs, o) { given, out, batch in
      let x = try given.map { try _BNNSMath.spread($0.read(batch), to: out.sizes) }
      var r = _BNNSValues(size: out.sizes, values: try x[0].indices.map { i in try f.apply(x[0][i], x.count > 1 ? x[1][i] : 0, x.count > 2 ? x[2][i] : 0) })
      try _BNNSMath.activate(activation, &r, axes: [out.grid.innermost]); try out.write(r.values, batch)
    }
  }
}

public struct BNNSArithmeticFunction: _BNNSConstant { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }
  func apply(_ a: Double, _ b: Double, _ c: Double) throws -> Double {
    switch self {
    case BNNSArithmeticAdd: a + b
    case BNNSArithmeticSubtract: a - b
    case BNNSArithmeticMultiply: a * b
    case BNNSArithmeticDivide: a / b
    case BNNSArithmeticSquareRoot: a.squareRoot()
    case BNNSArithmeticReciprocalSquareRoot: 1 / a.squareRoot()
    case BNNSArithmeticCeil: a.rounded(.up)
    case BNNSArithmeticFloor: a.rounded(.down)
    case BNNSArithmeticRound: a.rounded(.toNearestOrEven)
    case BNNSArithmeticSin: sin(a)
    case BNNSArithmeticCos: cos(a)
    case BNNSArithmeticTan: tan(a)
    case BNNSArithmeticAsin: asin(a)
    case BNNSArithmeticAcos: acos(a)
    case BNNSArithmeticAtan: atan(a)
    case BNNSArithmeticSinh: sinh(a)
    case BNNSArithmeticCosh: cosh(a)
    case BNNSArithmeticTanh: tanh(a)
    case BNNSArithmeticAsinh: asinh(a)
    case BNNSArithmeticAcosh: acosh(a)
    case BNNSArithmeticAtanh: atanh(a)
    case BNNSArithmeticPow: pow(a, b)
    case BNNSArithmeticExp: exp(a)
    case BNNSArithmeticExp2: exp2(a)
    case BNNSArithmeticLog: log(a)
    case BNNSArithmeticLog2: log2(a)
    case BNNSArithmeticMultiplyNoNaN: a == 0 || b == 0 ? 0 : a * b
    case BNNSArithmeticDivideNoNaN: b == 0 ? 0 : a / b
    case BNNSArithmeticMultiplyAdd: a * b + c
    case BNNSArithmeticMinimum: min(a, b)
    case BNNSArithmeticMaximum: max(a, b)
    case BNNSArithmeticSelect: a != 0 ? b : c
    case BNNSArithmeticAbs: abs(a)
    case BNNSArithmeticSign: a > 0 ? 1 : a < 0 ? -1 : a
    case BNNSArithmeticNegate: -a
    case BNNSArithmeticReciprocal: 1 / a
    case BNNSArithmeticSquare: a * a
    case BNNSArithmeticFloorDivide: (a / b).rounded(.down)
    case BNNSArithmeticTruncDivide: (a / b).rounded(.towardZero)
    case BNNSArithmeticTruncRemainder: fmod(a, b)
    case BNNSArithmeticErf: erf(a)
    default: throw _BNNSFail()
    }
  }
}
public var BNNSArithmeticAdd: BNNSArithmeticFunction { .init(rawValue: 0) }
public var BNNSArithmeticSubtract: BNNSArithmeticFunction { .init(rawValue: 1) }
public var BNNSArithmeticMultiply: BNNSArithmeticFunction { .init(rawValue: 2) }
public var BNNSArithmeticDivide: BNNSArithmeticFunction { .init(rawValue: 3) }
public var BNNSArithmeticSquareRoot: BNNSArithmeticFunction { .init(rawValue: 4) }
public var BNNSArithmeticReciprocalSquareRoot: BNNSArithmeticFunction { .init(rawValue: 5) }
public var BNNSArithmeticCeil: BNNSArithmeticFunction { .init(rawValue: 6) }
public var BNNSArithmeticFloor: BNNSArithmeticFunction { .init(rawValue: 7) }
public var BNNSArithmeticRound: BNNSArithmeticFunction { .init(rawValue: 8) }
public var BNNSArithmeticSin: BNNSArithmeticFunction { .init(rawValue: 9) }
public var BNNSArithmeticCos: BNNSArithmeticFunction { .init(rawValue: 10) }
public var BNNSArithmeticTan: BNNSArithmeticFunction { .init(rawValue: 11) }
public var BNNSArithmeticAsin: BNNSArithmeticFunction { .init(rawValue: 12) }
public var BNNSArithmeticAcos: BNNSArithmeticFunction { .init(rawValue: 13) }
public var BNNSArithmeticAtan: BNNSArithmeticFunction { .init(rawValue: 14) }
public var BNNSArithmeticSinh: BNNSArithmeticFunction { .init(rawValue: 15) }
public var BNNSArithmeticCosh: BNNSArithmeticFunction { .init(rawValue: 16) }
public var BNNSArithmeticTanh: BNNSArithmeticFunction { .init(rawValue: 17) }
public var BNNSArithmeticAsinh: BNNSArithmeticFunction { .init(rawValue: 18) }
public var BNNSArithmeticAcosh: BNNSArithmeticFunction { .init(rawValue: 19) }
public var BNNSArithmeticAtanh: BNNSArithmeticFunction { .init(rawValue: 20) }
public var BNNSArithmeticPow: BNNSArithmeticFunction { .init(rawValue: 21) }
public var BNNSArithmeticExp: BNNSArithmeticFunction { .init(rawValue: 22) }
public var BNNSArithmeticExp2: BNNSArithmeticFunction { .init(rawValue: 23) }
public var BNNSArithmeticLog: BNNSArithmeticFunction { .init(rawValue: 24) }
public var BNNSArithmeticLog2: BNNSArithmeticFunction { .init(rawValue: 25) }
public var BNNSArithmeticMultiplyNoNaN: BNNSArithmeticFunction { .init(rawValue: 26) }
public var BNNSArithmeticDivideNoNaN: BNNSArithmeticFunction { .init(rawValue: 27) }
public var BNNSArithmeticMultiplyAdd: BNNSArithmeticFunction { .init(rawValue: 28) }
public var BNNSArithmeticMinimum: BNNSArithmeticFunction { .init(rawValue: 29) }
public var BNNSArithmeticMaximum: BNNSArithmeticFunction { .init(rawValue: 30) }
public var BNNSArithmeticSelect: BNNSArithmeticFunction { .init(rawValue: 31) }
public var BNNSArithmeticAbs: BNNSArithmeticFunction { .init(rawValue: 32) }
public var BNNSArithmeticSign: BNNSArithmeticFunction { .init(rawValue: 33) }
public var BNNSArithmeticNegate: BNNSArithmeticFunction { .init(rawValue: 34) }
public var BNNSArithmeticReciprocal: BNNSArithmeticFunction { .init(rawValue: 35) }
public var BNNSArithmeticSquare: BNNSArithmeticFunction { .init(rawValue: 36) }
public var BNNSArithmeticFloorDivide: BNNSArithmeticFunction { .init(rawValue: 37) }
public var BNNSArithmeticTruncDivide: BNNSArithmeticFunction { .init(rawValue: 38) }
public var BNNSArithmeticTruncRemainder: BNNSArithmeticFunction { .init(rawValue: 39) }
public var BNNSArithmeticErf: BNNSArithmeticFunction { .init(rawValue: 40) }

extension BNNS {
  public enum ArithmeticUnaryFunction: CaseIterable { case abs, acos, acosh, asin, asinh, atan, atanh, ceil, cos, cosh, erf, exp, exp2, floor, log, log2, negate, reciprocal, reciprocalSquareRoot, round, sign, sin, sinh, square, squareRoot, tan, tanh
    public var bnnsArithmeticFunction: BNNSArithmeticFunction { switch self {
      case .abs: BNNSArithmeticAbs
      case .acos: BNNSArithmeticAcos
      case .acosh: BNNSArithmeticAcosh
      case .asin: BNNSArithmeticAsin
      case .asinh: BNNSArithmeticAsinh
      case .atan: BNNSArithmeticAtan
      case .atanh: BNNSArithmeticAtanh
      case .ceil: BNNSArithmeticCeil
      case .cos: BNNSArithmeticCos
      case .cosh: BNNSArithmeticCosh
      case .erf: BNNSArithmeticErf
      case .exp: BNNSArithmeticExp
      case .exp2: BNNSArithmeticExp2
      case .floor: BNNSArithmeticFloor
      case .log: BNNSArithmeticLog
      case .log2: BNNSArithmeticLog2
      case .negate: BNNSArithmeticNegate
      case .reciprocal: BNNSArithmeticReciprocal
      case .reciprocalSquareRoot: BNNSArithmeticReciprocalSquareRoot
      case .round: BNNSArithmeticRound
      case .sign: BNNSArithmeticSign
      case .sin: BNNSArithmeticSin
      case .sinh: BNNSArithmeticSinh
      case .square: BNNSArithmeticSquare
      case .squareRoot: BNNSArithmeticSquareRoot
      case .tan: BNNSArithmeticTan
      case .tanh: BNNSArithmeticTanh
    } }
  }
  public enum ArithmeticBinaryFunction: CaseIterable { case add, divide, divideNoNaN, flooringDivide, max, min, multiply, multiplyNoNaN, pow, subtract, truncatingDivide, truncatingRemainder
    public var bnnsArithmeticFunction: BNNSArithmeticFunction { switch self {
      case .add: BNNSArithmeticAdd
      case .divide: BNNSArithmeticDivide
      case .divideNoNaN: BNNSArithmeticDivideNoNaN
      case .flooringDivide: BNNSArithmeticFloorDivide
      case .max: BNNSArithmeticMaximum
      case .min: BNNSArithmeticMinimum
      case .multiply: BNNSArithmeticMultiply
      case .multiplyNoNaN: BNNSArithmeticMultiplyNoNaN
      case .pow: BNNSArithmeticPow
      case .subtract: BNNSArithmeticSubtract
      case .truncatingDivide: BNNSArithmeticTruncDivide
      case .truncatingRemainder: BNNSArithmeticTruncRemainder
    } }
  }
  public enum ArithmeticTernaryFunction { case multiplyAdd
    public var bnnsArithmeticFunction: BNNSArithmeticFunction { switch self {
      case .multiplyAdd: BNNSArithmeticMultiplyAdd
    } }
  }
  public enum DescriptorType { case constant, parameter, sample }

  /// Holds what a layer computes. Only the direction forwards exists here: nothing is trained.
  public class Layer {
    public final let bnnsFilter: BNNSFilter
    init?(_ run: _BNNSRun?) { guard let run else { return nil }; bnnsFilter = run.filter }
    deinit { BNNSFilterDestroy(bnnsFilter) }
    final func run(_ batchSize: Int, _ inputs: [BNNSNDArrayDescriptor], _ output: BNNSNDArrayDescriptor) throws { try BNNS.sure { for b in 0..<batchSize { try _BNNSRun.of(bnnsFilter)!.body(inputs, output, b) } } }
  }
  public class UnaryLayer: Layer { public func apply(batchSize: Int, input: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor) throws { try run(batchSize, [input], output) } }
  public class BinaryLayer: Layer { public func apply(batchSize: Int, inputA: BNNSNDArrayDescriptor, inputB: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor) throws { try run(batchSize, [inputA, inputB], output) } }
  public class ActivationLayer: UnaryLayer {
    public convenience init?(function activationFunction: ActivationFunction, input: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, filterParameters: BNNSFilterParameters? = nil) { self.init(_BNNSRun.activation(activationFunction.bnnsActivation, nil, input, output)) }
    public convenience init?(function activationFunction: ActivationFunction, axes: [Int], input: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, filterParameters: BNNSFilterParameters? = nil) { self.init(_BNNSRun.activation(activationFunction.bnnsActivation, axes, input, output)) }
  }
  public class ReductionLayer: UnaryLayer {
    public convenience init?(function reductionFunction: ReductionFunction, input: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, weights: BNNSNDArrayDescriptor?, filterParameters: BNNSFilterParameters? = nil) { self.init(_BNNSRun.reduction(reductionFunction.bnnsReduceFunction, reductionFunction.epsilon, input, output, weights)) }
  }
  public class UnaryArithmeticLayer: UnaryLayer {
    public convenience init?(input: BNNSNDArrayDescriptor, inputDescriptorType: DescriptorType, output: BNNSNDArrayDescriptor, outputDescriptorType: DescriptorType, function: ArithmeticUnaryFunction, activation: ActivationFunction = .identity, filterParameters: BNNSFilterParameters? = nil) { self.init(_BNNSRun.arithmetic(function.bnnsArithmeticFunction, activation.bnnsActivation, [input], output)) }
  }
  public class BinaryArithmeticLayer: BinaryLayer {
    public convenience init?(inputA: BNNSNDArrayDescriptor, inputADescriptorType: DescriptorType, inputB: BNNSNDArrayDescriptor, inputBDescriptorType: DescriptorType, output: BNNSNDArrayDescriptor, outputDescriptorType: DescriptorType, function: ArithmeticBinaryFunction, activation: ActivationFunction = .identity, filterParameters: BNNSFilterParameters? = nil) { self.init(_BNNSRun.arithmetic(function.bnnsArithmeticFunction, activation.bnnsActivation, [inputA, inputB], output)) }
  }
  public class TernaryArithmeticLayer: Layer {
    public convenience init?(inputA: BNNSNDArrayDescriptor, inputADescriptorType: DescriptorType, inputB: BNNSNDArrayDescriptor, inputBDescriptorType: DescriptorType, inputC: BNNSNDArrayDescriptor, inputCDescriptorType: DescriptorType, output: BNNSNDArrayDescriptor, outputDescriptorType: DescriptorType, function: ArithmeticTernaryFunction, activation: ActivationFunction = .identity, filterParameters: BNNSFilterParameters? = nil) { self.init(_BNNSRun.arithmetic(function.bnnsArithmeticFunction, activation.bnnsActivation, [inputA, inputB, inputC], output)) }
    public func apply(batchSize: Int, inputA: BNNSNDArrayDescriptor, inputB: BNNSNDArrayDescriptor, inputC: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor) throws { try run(batchSize, [inputA, inputB, inputC], output) }
  }
  public class BroadcastMatrixMultiplyLayer: BinaryLayer {
    public convenience init?(inputA: BNNSNDArrayDescriptor, transposed transposeA: Bool, isWeights aIsWeights: Bool, inputB: BNNSNDArrayDescriptor, transposed transposeB: Bool, isWeights bIsWeights: Bool, output: BNNSNDArrayDescriptor, alpha: Float, accumulatesToOutput: Bool, isQuadratic: Bool, filterParameters: BNNSFilterParameters? = nil) {
      self.init(_BNNSRun.product(alpha, accumulatesToOutput ? 1 : 0, transposeA, transposeB, isQuadratic, aIsWeights ? inputA : nil, bIsWeights ? inputB : nil, [inputA, inputB], output))
    }
    /// For a layer that has one of its two inputs from the start.
    public func apply(batchSize: Int, input: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor) throws { try run(batchSize, [input], output) }
  }
  public class FullyConnectedLayer: UnaryLayer {
    public convenience init?(input: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, weights: BNNSNDArrayDescriptor, bias: BNNSNDArrayDescriptor?, activation: ActivationFunction, filterParameters: BNNSFilterParameters? = nil) { self.init(_BNNSRun.fullyConnected(input, output, weights, bias, activation.bnnsActivation)) }
  }
  public class PermuteLayer: UnaryLayer {
    public convenience init?(input: BNNSNDArrayDescriptor, output: BNNSNDArrayDescriptor, permutation: [Int], filterParameters: BNNSFilterParameters? = nil) {
      guard permutation.sorted() == Array(0..<input.rank), output.sizes == permutation.map({ input.sizes[$0] }) else { return nil }
      self.init(_BNNSRun([input], output) { try BNNS._permute($0[0], $1, permutation, $2) })
    }
  }

  public enum RandomGeneratorMethod { case aesCtr; public var bnnsRandomGeneratorMethod: BNNSRandomGeneratorMethod { BNNSRandomGeneratorMethodAES_CTR } }
  /// Remembers how far a generator had come.
  public class RandomGeneratorState { let seed: UInt64; init(_ seed: UInt64) { self.seed = seed } }
  /// Random numbers that a seed repeats. They aren't the same as Apple's for that seed.
  public class RandomGenerator {
    struct Numbers: RandomNumberGenerator { var seed: UInt64; mutating func next() -> UInt64 { seed &+= 0x9E3779B97F4A7C15; var z = seed; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) } }
    private var numbers: Numbers, lock = NSLock()
    public init?(method: RandomGeneratorMethod, seed: UInt64? = nil, filterParameters: BNNSFilterParameters? = nil) { numbers = .init(seed: seed ?? .random(in: 0 ... .max)) }
    public var state: RandomGeneratorState { get { with { .init($0.seed) } } set { with { $0.seed = newValue.seed } } }
    func with<R>(_ body: (inout Numbers) -> R) -> R { lock.lock(); defer { lock.unlock() }; return body(&numbers) }
    func unit() -> Double { with { Double.random(in: 0..<1, using: &$0) } }
    func normal() -> Double { (-2 * log(1 - unit())).squareRoot() * cos(2 * .pi * unit()) }
  }
}

extension _BNNSRun {
  static func reduction(_ f: BNNSReduceFunction, _ epsilon: Float, _ i: BNNSNDArrayDescriptor, _ o: BNNSNDArrayDescriptor, _ weights: BNNSNDArrayDescriptor?) -> _BNNSRun? {
    guard i.rank == o.rank, zip(o.sizes, i.sizes).allSatisfy({ $0 == $1 || $0 == 1 }) else { return nil }
    return .init([i], o) { try BNNS._reduce(f, epsilon, $0[0], $1, weights, $2) }
  }
  static func product(_ alpha: Float, _ beta: Float, _ ta: Bool, _ tb: Bool, _ quadratic: Bool, _ a: BNNSNDArrayDescriptor?, _ b: BNNSNDArrayDescriptor?, _ inputs: [BNNSNDArrayDescriptor], _ o: BNNSNDArrayDescriptor) -> _BNNSRun? {
    .init(a == nil && b == nil && !quadratic ? inputs : [a == nil ? inputs[0] : inputs[1]], o) { given, out, batch in
      let first = try given[0].readRows(batch), x = try a?.readRows() ?? first, y = try b?.readRows() ?? (given.count > 1 ? given[1].readRows(batch) : first)
      var r = try _BNNSMath.multiply(x, ta, y, tb, to: out.rowSizes, alpha: Double(alpha))
      if beta != 0 { for (i, v) in try out.readRows(batch).values.enumerated() { r[i] += Double(beta) * v } }
      try out.writeRows(r, batch)
    }
  }
  static func fullyConnected(_ i: BNNSNDArrayDescriptor, _ o: BNNSNDArrayDescriptor, _ weights: BNNSNDArrayDescriptor, _ bias: BNNSNDArrayDescriptor?, _ activation: BNNSActivation) -> _BNNSRun? {
    // The weights have a row for each number of the output.
    let n = i.grid.count, m = o.grid.count
    guard let values = try? weights.readRows(), values.size == [m, n] else { return nil }
    let shift = bias?.data == nil ? nil : try? bias!.read().values
    return .init([i], o) { given, out, batch in
      let x = try given[0].read(batch).values
      guard x.count == n, out.grid.count == m else { throw _BNNSFail() }
      var sums = [Double](repeating: 0, count: m)
      for row in 0..<m { var sum = shift?[row] ?? 0; for i in 0..<n { sum += x[i] * values.values[row * n + i] }; sums[row] = sum }
      var r = _BNNSValues(size: out.sizes, values: sums)
      try _BNNSMath.activate(activation, &r, axes: [out.grid.innermost]); try out.write(r.values, batch)
    }
  }
}

// MARK: The names of C

public struct BNNSLayerParametersActivation { public var i_desc = BNNSNDArrayDescriptor(), o_desc = BNNSNDArrayDescriptor(), activation = BNNSActivation(), axis_flags: UInt32 = 0; public init() {}
  public init(i_desc: BNNSNDArrayDescriptor, o_desc: BNNSNDArrayDescriptor, activation: BNNSActivation, axis_flags: UInt32 = 0) { self.i_desc = i_desc; self.o_desc = o_desc; self.activation = activation; self.axis_flags = axis_flags }
  var axes: [Int]? { axis_flags == 0 ? nil : (0..<8).filter { axis_flags >> $0 & 1 == 1 } }
}
public struct BNNSLayerParametersReduction { public var i_desc = BNNSNDArrayDescriptor(), o_desc = BNNSNDArrayDescriptor(), w_desc = BNNSNDArrayDescriptor(), reduce_func = BNNSReduceFunctionMax, epsilon: Float = 0; public init() {}
  public init(i_desc: BNNSNDArrayDescriptor, o_desc: BNNSNDArrayDescriptor, w_desc: BNNSNDArrayDescriptor, reduce_func: BNNSReduceFunction, epsilon: Float) { self.i_desc = i_desc; self.o_desc = o_desc; self.w_desc = w_desc; self.reduce_func = reduce_func; self.epsilon = epsilon }
}
public struct BNNSLayerParametersFullyConnected { public var i_desc = BNNSNDArrayDescriptor(), w_desc = BNNSNDArrayDescriptor(), o_desc = BNNSNDArrayDescriptor(), bias = BNNSNDArrayDescriptor(), activation = BNNSActivation(); public init() {}
  public init(i_desc: BNNSNDArrayDescriptor, w_desc: BNNSNDArrayDescriptor, o_desc: BNNSNDArrayDescriptor, bias: BNNSNDArrayDescriptor, activation: BNNSActivation) { self.i_desc = i_desc; self.w_desc = w_desc; self.o_desc = o_desc; self.bias = bias; self.activation = activation }
}
public struct BNNSLayerParametersBroadcastMatMul { public var alpha: Float = 1, beta: Float = 0, transA = false, transB = false, quadratic = false, a_is_weights = false, b_is_weights = false, iA_desc = BNNSNDArrayDescriptor(), iB_desc = BNNSNDArrayDescriptor(), o_desc = BNNSNDArrayDescriptor(); public init() {}
  public init(alpha: Float, beta: Float, transA: Bool, transB: Bool, quadratic: Bool, a_is_weights: Bool, b_is_weights: Bool, iA_desc: BNNSNDArrayDescriptor, iB_desc: BNNSNDArrayDescriptor, o_desc: BNNSNDArrayDescriptor) { self.alpha = alpha; self.beta = beta; self.transA = transA; self.transB = transB; self.quadratic = quadratic; self.a_is_weights = a_is_weights; self.b_is_weights = b_is_weights; self.iA_desc = iA_desc; self.iB_desc = iB_desc; self.o_desc = o_desc }
}

private func done(_ body: () throws -> Void) -> Int32 { do { try body(); return 0 } catch { return -1 } }
public func BNNSFilterCreateLayerActivation(_ p: UnsafePointer<BNNSLayerParametersActivation>, _ filterParameters: UnsafePointer<BNNSFilterParameters>?) -> BNNSFilter? { let p = p.pointee; return _BNNSRun.activation(p.activation, p.axes, p.i_desc, p.o_desc)?.filter }
public func BNNSFilterCreateLayerReduction(_ p: UnsafePointer<BNNSLayerParametersReduction>, _ filterParameters: UnsafePointer<BNNSFilterParameters>?) -> BNNSFilter? { let p = p.pointee; return _BNNSRun.reduction(p.reduce_func, p.epsilon, p.i_desc, p.o_desc, p.w_desc)?.filter }
public func BNNSFilterCreateLayerFullyConnected(_ p: UnsafePointer<BNNSLayerParametersFullyConnected>, _ filterParameters: UnsafePointer<BNNSFilterParameters>?) -> BNNSFilter? { let p = p.pointee; return _BNNSRun.fullyConnected(p.i_desc, p.o_desc, p.w_desc, p.bias, p.activation)?.filter }
public func BNNSFilterCreateLayerBroadcastMatMul(_ p: UnsafePointer<BNNSLayerParametersBroadcastMatMul>, _ filterParameters: UnsafePointer<BNNSFilterParameters>?) -> BNNSFilter? { let p = p.pointee; return _BNNSRun.product(p.alpha, p.beta, p.transA, p.transB, p.quadratic, p.a_is_weights ? p.iA_desc : nil, p.b_is_weights ? p.iB_desc : nil, [p.iA_desc, p.iB_desc], p.o_desc)?.filter }
public func BNNSFilterDestroy(_ filter: BNNSFilter?) { if let filter { Unmanaged<_BNNSRun>.fromOpaque(filter).release() } }
/// The distances from one batch to the next are given in numbers.
private func run(_ filter: BNNSFilter?, _ batches: Int, _ inputs: [(UnsafeRawPointer, Int)], _ out: UnsafeMutableRawPointer, _ outStride: Int) -> Int32 {
  done {
    guard let it = _BNNSRun.of(filter), it.inputs.count == inputs.count else { throw _BNNSFail() }
    func at(_ d: BNNSNDArrayDescriptor, _ p: UnsafeMutableRawPointer, _ step: Int, _ b: Int) -> BNNSNDArrayDescriptor { var d = d; d.data = p + b * step * Int(d.data_type.rawValue & 0x7fff) / 8; return d }
    for b in 0..<batches { try it.body(zip(it.inputs, inputs).map { at($0, UnsafeMutableRawPointer(mutating: $1.0), $1.1, b) }, at(it.output, out, outStride, b), 0) }
  }
}
public func BNNSFilterApply(_ filter: BNNSFilter?, _ input: UnsafeRawPointer, _ output: UnsafeMutableRawPointer) -> Int32 { run(filter, 1, [(input, 0)], output, 0) }
public func BNNSFilterApplyBatch(_ filter: BNNSFilter?, _ batch_size: Int, _ input: UnsafeRawPointer, _ in_stride: Int, _ output: UnsafeMutableRawPointer, _ out_stride: Int) -> Int32 { run(filter, batch_size, [(input, in_stride)], output, out_stride) }
public func BNNSFilterApplyTwoInput(_ filter: BNNSFilter?, _ inputA: UnsafeRawPointer, _ inputB: UnsafeRawPointer, _ output: UnsafeMutableRawPointer) -> Int32 { run(filter, 1, [(inputA, 0), (inputB, 0)], output, 0) }
public func BNNSFilterApplyTwoInputBatch(_ filter: BNNSFilter?, _ batch_size: Int, _ inputA: UnsafeRawPointer, _ inA_stride: Int, _ inputB: UnsafeRawPointer, _ inB_stride: Int, _ output: UnsafeMutableRawPointer, _ out_stride: Int) -> Int32 { run(filter, batch_size, [(inputA, inA_stride), (inputB, inB_stride)], output, out_stride) }

private func moved(_ d: BNNSNDArrayDescriptor, _ step: Int, _ b: Int) -> BNNSNDArrayDescriptor { var d = d; d.data = d.data.map { $0 + b * step * Int(d.data_type.rawValue & 0x7fff) / 8 }; return d }
public func BNNSDirectApplyActivationBatch(_ p: UnsafePointer<BNNSLayerParametersActivation>, _ filterParameters: UnsafePointer<BNNSFilterParameters>?, _ batch_size: Int, _ in_stride: Int, _ out_stride: Int) -> Int32 { let p = p.pointee; return done { for b in 0..<batch_size { try BNNS._activate(p.activation, p.axes ?? [p.i_desc.grid.innermost], moved(p.i_desc, in_stride, b), moved(p.o_desc, out_stride, b), 0..<1) } } }
public func BNNSDirectApplyReduction(_ p: UnsafePointer<BNNSLayerParametersReduction>, _ filterParameters: UnsafePointer<BNNSFilterParameters>?) -> Int32 { let p = p.pointee; return done { try BNNS._reduce(p.reduce_func, p.epsilon, p.i_desc, p.o_desc, p.w_desc, 0) } }
public func BNNSDirectApplyTopK(_ K: Int, _ axis: Int, _ batch_size: Int, _ input: UnsafePointer<BNNSNDArrayDescriptor>, _ input_batch_stride: Int, _ best_values: UnsafeMutablePointer<BNNSNDArrayDescriptor>, _ best_values_batch_stride: Int, _ best_indices: UnsafeMutablePointer<BNNSNDArrayDescriptor>?, _ best_indices_batch_stride: Int, _ filterParameters: UnsafePointer<BNNSFilterParameters>?) -> Int32 { done { for b in 0..<batch_size { try BNNS._topK(K, axis, moved(input.pointee, input_batch_stride, b), moved(best_values.pointee, best_values_batch_stride, b), best_indices.map { moved($0.pointee, best_indices_batch_stride, b) }, 0) } } }
public func BNNSDirectApplyInTopK(_ K: Int, _ axis: Int, _ batch_size: Int, _ input: UnsafePointer<BNNSNDArrayDescriptor>, _ input_batch_stride: Int, _ test_indices: UnsafePointer<BNNSNDArrayDescriptor>, _ test_indices_batch_stride: Int, _ output: UnsafeMutablePointer<BNNSNDArrayDescriptor>, _ output_batch_stride: Int, _ filterParameters: UnsafePointer<BNNSFilterParameters>?) -> Int32 { done { for b in 0..<batch_size { try BNNS.applyInTopK(k: K, input: moved(input.pointee, input_batch_stride, b), testIndices: moved(test_indices.pointee, test_indices_batch_stride, b), output: moved(output.pointee, output_batch_stride, b), axis: axis, batchSize: 1) } } }
public func BNNSCopy(_ dest: UnsafeMutablePointer<BNNSNDArrayDescriptor>, _ src: UnsafePointer<BNNSNDArrayDescriptor>, _ filterParameters: UnsafePointer<BNNSFilterParameters>?) -> Int32 { done { try BNNS.copy(src.pointee, to: dest.pointee) } }
public func BNNSTranspose(_ dest: UnsafeMutablePointer<BNNSNDArrayDescriptor>, _ src: UnsafePointer<BNNSNDArrayDescriptor>, _ axis0: Int, _ axis1: Int, _ filterParameters: UnsafePointer<BNNSFilterParameters>?) -> Int32 { done { try BNNS.transpose(input: src.pointee, output: dest.pointee, firstTransposeAxis: axis0, secondTransposeAxis: axis1) } }
public func BNNSClipByValue(_ dest: UnsafeMutablePointer<BNNSNDArrayDescriptor>, _ src: UnsafePointer<BNNSNDArrayDescriptor>, _ min_val: Float, _ max_val: Float) -> Int32 { done { guard min_val <= max_val else { throw _BNNSFail() }; try BNNS.clip(to: min_val...max_val, input: src.pointee, output: dest.pointee) } }
public func BNNSBandPart(_ num_lower: Int32, _ num_upper: Int32, _ input: UnsafePointer<BNNSNDArrayDescriptor>, _ output: UnsafeMutablePointer<BNNSNDArrayDescriptor>, _ filterParameters: UnsafePointer<BNNSFilterParameters>?) -> Int32 { done { try BNNS.copyBandPart(input.pointee, to: output.pointee, lowerBandCount: num_lower < 0 ? nil : Int(num_lower), upperBandCount: num_upper < 0 ? nil : Int(num_upper)) } }
public func BNNSCompareTensor(_ in0: UnsafePointer<BNNSNDArrayDescriptor>, _ in1: UnsafePointer<BNNSNDArrayDescriptor>, _ op: BNNSRelationalOperator, _ out: UnsafeMutablePointer<BNNSNDArrayDescriptor>) -> Int32 { done { try BNNS._compare(in0.pointee, in1.pointee, op, out.pointee) } }
public func BNNSTile(_ input: UnsafePointer<BNNSNDArrayDescriptor>, _ output: UnsafeMutablePointer<BNNSNDArrayDescriptor>, _ filterParameters: UnsafePointer<BNNSFilterParameters>?) -> Int32 { done { try BNNS.tile(input: input.pointee, output: output.pointee) } }
public func BNNSGather(_ axis: Int, _ input: UnsafePointer<BNNSNDArrayDescriptor>, _ indices: UnsafePointer<BNNSNDArrayDescriptor>, _ output: UnsafeMutablePointer<BNNSNDArrayDescriptor>, _ filterParameters: UnsafePointer<BNNSFilterParameters>?) -> Int32 { done { try BNNS._gather(input.pointee, indices.pointee, output.pointee, axis) } }
public func BNNSGatherND(_ input: UnsafePointer<BNNSNDArrayDescriptor>, _ indices: UnsafePointer<BNNSNDArrayDescriptor>, _ output: UnsafeMutablePointer<BNNSNDArrayDescriptor>, _ filterParameters: UnsafePointer<BNNSFilterParameters>?) -> Int32 { done { try BNNS._gather(input.pointee, indices.pointee, output.pointee, nil) } }
public func BNNSScatter(_ axis: Int, _ op: BNNSReduceFunction, _ input: UnsafePointer<BNNSNDArrayDescriptor>, _ indices: UnsafePointer<BNNSNDArrayDescriptor>, _ output: UnsafeMutablePointer<BNNSNDArrayDescriptor>, _ filterParameters: UnsafePointer<BNNSFilterParameters>?) -> Int32 { done { try BNNS._scatter(input.pointee, indices.pointee, output.pointee, axis, op) } }
public func BNNSScatterND(_ op: BNNSReduceFunction, _ input: UnsafePointer<BNNSNDArrayDescriptor>, _ indices: UnsafePointer<BNNSNDArrayDescriptor>, _ output: UnsafeMutablePointer<BNNSNDArrayDescriptor>, _ filterParameters: UnsafePointer<BNNSFilterParameters>?) -> Int32 { done { try BNNS._scatter(input.pointee, indices.pointee, output.pointee, nil, op) } }
public func BNNSMatMul(_ transA: Bool, _ transB: Bool, _ alpha: Float, _ inputA: UnsafePointer<BNNSNDArrayDescriptor>, _ inputB: UnsafePointer<BNNSNDArrayDescriptor>, _ output: UnsafePointer<BNNSNDArrayDescriptor>, _ workspace: UnsafeMutableRawPointer?, _ filterParameters: UnsafePointer<BNNSFilterParameters>?) -> Int32 { done { try BNNS.applyMatrixMultiplication(inputA: inputA.pointee, transposed: transA, inputB: inputB.pointee, transposed: transB, output: output.pointee, alpha: alpha, workspace: nil) } }
public func BNNSMatMulWorkspaceSize(_ transA: Bool, _ transB: Bool, _ alpha: Float, _ inputA: UnsafePointer<BNNSNDArrayDescriptor>, _ inputB: UnsafePointer<BNNSNDArrayDescriptor>, _ output: UnsafePointer<BNNSNDArrayDescriptor>, _ filterParameters: UnsafePointer<BNNSFilterParameters>?) -> Int { 0 }
