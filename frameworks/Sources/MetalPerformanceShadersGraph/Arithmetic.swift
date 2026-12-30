import Foundation
import MetalPerformanceShaders

private typealias T = MPSGraphTensor
private func signed(_ x: Float) -> Float { x > 0 ? 1 : x < 0 ? -1 : 0 }
private func e10(_ x: Float) -> Float { powf(10, x) }
/// The gradient of a broadcast input is what comes back to all its copies
extension MPSGraph { func back(_ d: MPSGraphTensor, to x: MPSGraphTensor) -> MPSGraphTensor { if let a = d.sizes, let b = x.sizes, a == b, !a.contains(-1) { return d }; return one("sumTo", [d, x], nil, { g, _, _, dy in [g.broadcastLike(dy, d), nil] }) { v in v[0].ghost ? Value(ghost: v[1].shape, v[0].type) : v[0].summed(like: v[1].shape) } }
  func broadcastLike(_ t: MPSGraphTensor, _ x: MPSGraphTensor) -> MPSGraphTensor { one("broadcastTo", [t, x], nil, { g, x, _, dy in [g.back(dy, to: x[0]), nil] }) { $0[0].broadcast($0[1].shape) } }
  func scaled(_ t: MPSGraphTensor, _ by: Double) -> MPSGraphTensor { multiplication(t, constant(by, dataType: t.dataType), name: nil) }
  func plus(_ t: MPSGraphTensor, _ c: Double) -> MPSGraphTensor { addition(t, constant(c, dataType: t.dataType), name: nil) }
}

// MARK: One tensor

extension MPSGraph {
  @inline(__always) private func each(_ title: String, _ t: MPSGraphTensor, _ name: String?, to type: MPSDataType? = nil, d slope: ((MPSGraph, MPSGraphTensor, MPSGraphTensor) -> MPSGraphTensor)? = nil, _ f: @escaping (Float) -> Float, _ i: ((Int) -> Int)? = nil) -> MPSGraphTensor {
    one(title, [t], name, type: type ?? t.dataType, slope.map { s in { g, x, y, dy in [g.multiplication(dy, s(g, x[0], y), name: nil)] } }) { mapped($0[0], to: type, f, i) }
  }
  open func identity(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { one("identity", [t], name, { _, _, _, dy in [dy] }) { $0[0] } }
  open func exponent(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("exponent", t, name, d: { _, _, y in y }) { expf($0) } }
  open func exponentBase2(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("exponentBase2", t, name, d: { g, _, y in g.scaled(y, M_LN2) }) { exp2f($0) } }
  open func exponentBase10(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("exponentBase10", t, name, d: { g, _, y in g.scaled(y, M_LN10) }) { e10($0) } }
  open func logarithm(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("logarithm", t, name, d: { g, x, _ in g.reciprocal(with: x, name: nil) }) { logf($0) } }
  open func logarithmBase2(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("logarithmBase2", t, name, d: { g, x, _ in g.scaled(g.reciprocal(with: x, name: nil), 1 / M_LN2) }) { log2f($0) } }
  open func logarithmBase10(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("logarithmBase10", t, name, d: { g, x, _ in g.scaled(g.reciprocal(with: x, name: nil), 1 / M_LN10) }) { log10f($0) } }
  open func square(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("square", t, name, d: { g, x, _ in g.scaled(x, 2) }, { $0 * $0 }, { $0 &* $0 }) }
  open func squareRoot(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("squareRoot", t, name, d: { g, _, y in g.scaled(g.reciprocal(with: y, name: nil), 0.5) }) { $0.squareRoot() } }
  open func reverseSquareRoot(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("reverseSquareRoot", t, name, d: { g, x, y in g.scaled(g.division(y, x, name: nil), -0.5) }) { 1 / $0.squareRoot() } }
  open func reciprocalSquareRoot(_ t: MPSGraphTensor, name: String?) -> MPSGraphTensor { reverseSquareRoot(with: t, name: name) }
  open func reciprocal(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("reciprocal", t, name, d: { g, _, y in g.negative(with: g.square(with: y, name: nil), name: nil) }) { 1 / $0 } }
  open func absolute(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    if t.dataType.isComplex { return squareRoot(with: absoluteSquare(tensor: t, name: nil), name: name) }; return each("absolute", t, name, d: { g, x, _ in g.sign(with: x, name: nil) }, { abs($0) }, { abs($0) })
  }
  open func absoluteSquare(tensor t: MPSGraphTensor, name: String?) -> MPSGraphTensor { t.dataType.isComplex ? addition(square(with: realPartOfTensor(tensor: t, name: nil), name: nil), square(with: imaginaryPartOfTensor(tensor: t, name: nil), name: nil), name: name) : square(with: t, name: name) }
  open func negative(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { one("negative", [t], name, { g, _, _, dy in [g.negative(with: dy, name: nil)] }) { mapped($0[0], { -$0 }, { 0 &- $0 }) } }
  open func sign(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("sign", t, name, { signed($0) }, { $0.signum() }) }
  open func signbit(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("signbit", t, name, to: .bool, { $0.sign == .minus ? 1 : 0 }, { $0 < 0 ? 1 : 0 }) }
  open func ceil(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("ceil", t, name, { $0.rounded(.up) }, { $0 }) }
  open func floor(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("floor", t, name, { $0.rounded(.down) }, { $0 }) }
  open func round(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("round", t, name, { $0.rounded() }, { $0 }) }
  open func rint(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("rint", t, name, { $0.rounded(.toNearestOrEven) }, { $0 }) }
  open func truncate(_ t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("truncate", t, name, { $0.rounded(.towardZero) }, { $0 }) }
  open func sin(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("sin", t, name, d: { g, x, _ in g.cos(with: x, name: nil) }) { sinf($0) } }
  open func cos(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("cos", t, name, d: { g, x, _ in g.negative(with: g.sin(with: x, name: nil), name: nil) }) { cosf($0) } }
  open func tan(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("tan", t, name, d: { g, _, y in g.plus(g.square(with: y, name: nil), 1) }) { tanf($0) } }
  open func sinh(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("sinh", t, name, d: { g, x, _ in g.cosh(with: x, name: nil) }) { sinhf($0) } }
  open func cosh(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("cosh", t, name, d: { g, x, _ in g.sinh(with: x, name: nil) }) { coshf($0) } }
  open func tanh(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("tanh", t, name, d: { g, _, y in g.rest(g.square(with: y, name: nil)) }) { tanhf($0) } }
  /// 1 - t
  func rest(_ t: MPSGraphTensor) -> MPSGraphTensor { subtraction(constant(1, dataType: t.dataType), t, name: nil) }
  open func asin(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("asin", t, name, d: { g, x, _ in g.reverseSquareRoot(with: g.rest(g.square(with: x, name: nil)), name: nil) }) { asinf($0) } }
  open func acos(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("acos", t, name, d: { g, x, _ in g.negative(with: g.reverseSquareRoot(with: g.rest(g.square(with: x, name: nil)), name: nil), name: nil) }) { acosf($0) } }
  open func atan(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("atan", t, name, d: { g, x, _ in g.reciprocal(with: g.plus(g.square(with: x, name: nil), 1), name: nil) }) { atanf($0) } }
  open func asinh(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("asinh", t, name, d: { g, x, _ in g.reverseSquareRoot(with: g.plus(g.square(with: x, name: nil), 1), name: nil) }) { asinhf($0) } }
  open func acosh(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("acosh", t, name, d: { g, x, _ in g.reverseSquareRoot(with: g.plus(g.square(with: x, name: nil), -1), name: nil) }) { acoshf($0) } }
  open func atanh(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("atanh", t, name, d: { g, x, _ in g.reciprocal(with: g.rest(g.square(with: x, name: nil)), name: nil) }) { atanhf($0) } }
  open func erf(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("erf", t, name, d: { g, x, _ in g.scaled(g.exponent(with: g.negative(with: g.square(with: x, name: nil), name: nil), name: nil), 2 / Double.pi.squareRoot()) }) { erff($0) } }
  open func not(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("logicalNot", t, name, to: .bool, { $0 == 0 ? 1 : 0 }, { $0 == 0 ? 1 : 0 }) }
  open func isInfinite(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("isInfinite", t, name, to: .bool, { $0.isInfinite ? 1 : 0 }, { _ in 0 }) }
  open func isFinite(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("isFinite", t, name, to: .bool, { $0.isFinite ? 1 : 0 }, { _ in 1 }) }
  open func isNaN(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("isNaN", t, name, to: .bool, { $0.isNaN ? 1 : 0 }, { _ in 0 }) }
  open func bitwiseNOT(_ t: MPSGraphTensor, name: String?) -> MPSGraphTensor { one("bitwiseNOT", [t], name) { mapped($0[0], { $0 }, { ~$0 }) } }
  open func bitwisePopulationCount(_ t: MPSGraphTensor, name: String?) -> MPSGraphTensor { let m = t.dataType.bits; return one("bitwisePopulationCount", [t], name) { mapped($0[0], { $0 }, { m >= 64 ? $0.nonzeroBitCount : ($0 & (1 << m - 1)).nonzeroBitCount }) } }

  // MARK: Neurons

  open func sigmoid(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { each("sigmoid", t, name, d: { g, _, y in g.multiplication(y, g.rest(y), name: nil) }) { 1 / (1 + expf(-$0)) } }
  open func sigmoidGradient(withIncomingGradient d: MPSGraphTensor, sourceTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { let y = sigmoid(with: sourceTensor, name: nil); return multiplication(d, multiplication(y, rest(y), name: nil), name: name) }
  open func reLU(with t: MPSGraphTensor, name: String?) -> MPSGraphTensor { one("reLU", [t], name, { g, x, _, dy in [g.reLUGradient(withIncomingGradient: dy, sourceTensor: x[0], name: nil)] }) { mapped($0[0], { $0 > 0 ? $0 : 0 }, { max($0, 0) }) } }
  open func reLUGradient(withIncomingGradient d: MPSGraphTensor, sourceTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { one("reLUGradient", [d, sourceTensor], name, { g, x, _, dy in [g.reLUGradient(withIncomingGradient: dy, sourceTensor: x[1], name: nil), nil] }) { pairwise($0[0], $0[1], { $1 > 0 ? $0 : 0 }) } }
  open func leakyReLU(with t: MPSGraphTensor, alpha: Double, name: String?) -> MPSGraphTensor { leakyReLU(with: t, alphaTensor: constant(alpha, dataType: t.dataType), name: name) }
  open func leakyReLU(with t: MPSGraphTensor, alphaTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    one("leakyReLU", [t, alphaTensor], name, { g, x, _, dy in [g.leakyReLUGradient(withIncomingGradient: dy, sourceTensor: x[0], alphaTensor: x[1], name: nil), g.back(g.multiplication(dy, g.minimum(x[0], g.constant(0, dataType: x[0].dataType), name: nil), name: nil), to: x[1])] }) { pairwise($0[0], $0[1], { $0 > 0 ? $0 : $0 * $1 }) }
  }
  open func leakyReLUGradient(withIncomingGradient d: MPSGraphTensor, sourceTensor: MPSGraphTensor, alphaTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { multiplication(d, one("leakyReLUSlope", [sourceTensor, alphaTensor], nil) { pairwise($0[0], $0[1], { $0 > 0 ? 1 : $1 }) }, name: name) }
  open func softMax(with t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor {
    one("softMax", [t], name, { g, x, y, dy in [g.softMaxBack(dy, y, axis)] }) { x in
      let v = x[0]; if v.ghost { return v }; let a = [axis], most = v.folded(a, -.infinity, { max($0, $1) }, 0, max), e = pairwise(v, most, { expf($0 - $1) }), s = e.sum(a); return pairwise(e, s, { $0 / $1 })
    }
  }
  private func softMaxBack(_ d: MPSGraphTensor, _ y: MPSGraphTensor, _ axis: Int) -> MPSGraphTensor { let p = multiplication(d, y, name: nil); return subtraction(p, multiplication(y, reductionSum(with: p, axis: axis, name: nil), name: nil), name: nil) }
  open func softMaxGradient(withIncomingGradient d: MPSGraphTensor, sourceTensor: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { identity(with: softMaxBack(d, softMax(with: sourceTensor, axis: axis, name: nil), axis), name: name) }
  private func logSoftMax(_ t: MPSGraphTensor, _ axis: Int) -> MPSGraphTensor {
    one("logSoftMax", [t], nil, { g, x, y, dy in [g.subtraction(dy, g.multiplication(g.exponent(with: y, name: nil), g.reductionSum(with: dy, axis: axis, name: nil), name: nil), name: nil)] }) { x in
      let v = x[0]; if v.ghost { return v }; let most = v.folded([axis], -.infinity, { max($0, $1) }, 0, max), s = mapped(pairwise(v, most, { expf($0 - $1) }).sum([axis]), { logf($0) }); return pairwise(pairwise(v, most, { $0 - $1 }), s, { $0 - $1 })
    }
  }
  open func softMaxCrossEntropy(_ source: MPSGraphTensor, labels: MPSGraphTensor, axis: Int, reuctionType: MPSGraphLossReductionType, name: String?) -> MPSGraphTensor {
    let each = negative(with: reductionSum(with: multiplication(labels, logSoftMax(source, axis), name: nil), axis: axis, name: nil), name: reuctionType == .none ? name : nil)
    if reuctionType == .none { return each }
    let all = one("sumAll", [each], nil, { g, x, _, dy in [g.broadcastLike(dy, x[0])] }) { $0[0].sum(nil) }
    return reuctionType == .sum ? identity(with: all, name: name) : division(all, one("likeCount", [each], nil) { let ones = [Int](repeating: 1, count: $0[0].shape.count); return $0[0].ghost ? Value(ghost: ones, $0[0].type) : Value(Double($0[0].count), ones, $0[0].type) }, name: name)
  }
  open func softMaxCrossEntropyGradient(_ gradient: MPSGraphTensor, source: MPSGraphTensor, labels: MPSGraphTensor, axis: Int, reuctionType: MPSGraphLossReductionType, name: String?) -> MPSGraphTensor {
    let y = softMaxCrossEntropy(source, labels: labels, axis: axis, reuctionType: reuctionType, name: nil); return identity(with: gradients(of: [y: broadcastLike(gradient, y)], with: [source])[source]!, name: name)
  }

  // MARK: Types and complex numbers

  open func cast(_ t: MPSGraphTensor, to type: MPSDataType, name: String?) -> MPSGraphTensor { one("cast", [t], name, type: type, { g, x, _, dy in [x[0].dataType.isFloat ? g.cast(dy, to: x[0].dataType, name: nil) : nil] }) { $0[0].cast(type) } }
  open func cast(_ t: MPSGraphTensor, to type: MPSDataType) -> MPSGraphTensor { cast(t, to: type, name: nil) }
  open func reinterpretCast(_ t: MPSGraphTensor, to type: MPSDataType, name: String?) -> MPSGraphTensor {
    one("reinterpretCast", [t], name, type: type) { x in
      var s = x[0].shape; if !s.isEmpty { s[s.count - 1] = s[s.count - 1] * x[0].type.bits / type.bits }; if x[0].ghost { return Value(ghost: s, type) }; return x[0].bytes.withUnsafeBytes { Value(raw: $0, s, type) }
    }
  }
  open func realPartOfTensor(tensor t: MPSGraphTensor, name: String?) -> MPSGraphTensor { one("realPart", [t], name, type: t.dataType.part, { g, _, _, dy in [g.complexTensor(realTensor: dy, imaginaryTensor: g.like(dy, 0), name: nil)] }) { $0[0].component(0) } }
  open func imaginaryPartOfTensor(tensor t: MPSGraphTensor, name: String?) -> MPSGraphTensor { one("imaginaryPart", [t], name, type: t.dataType.part, { g, _, _, dy in [g.complexTensor(realTensor: g.like(dy, 0), imaginaryTensor: dy, name: nil)] }) { $0[0].component(1) } }
  open func complexTensor(realTensor r: MPSGraphTensor, imaginaryTensor i: MPSGraphTensor, name: String?) -> MPSGraphTensor { one("complex", [r, i], name, type: r.dataType.paired, { g, x, _, dy in [g.back(g.realPartOfTensor(tensor: dy, name: nil), to: x[0]), g.back(g.imaginaryPartOfTensor(tensor: dy, name: nil), to: x[1])] }) { Value.complex($0[0], $0[1]) } }
  open func conjugate(tensor t: MPSGraphTensor, name: String?) -> MPSGraphTensor { t.dataType.isComplex ? complexTensor(realTensor: realPartOfTensor(tensor: t, name: nil), imaginaryTensor: negative(with: imaginaryPartOfTensor(tensor: t, name: nil), name: nil), name: name) : identity(with: t, name: name) }
  /// The parts along a new last dimension
  open func planarTensor(tensor t: MPSGraphTensor, name: String?) -> MPSGraphTensor { stack([realPartOfTensor(tensor: t, name: nil), imaginaryPartOfTensor(tensor: t, name: nil)], axis: -1, name: name) }
}

// MARK: Two tensors

/// Complex products and quotients; sums go through the numbers one by one
private func complexPair(_ a: Value, _ b: Value, _ f: (SIMD2<Float>, SIMD2<Float>) -> SIMD2<Float>) -> Value {
  let t = a.type.isComplex ? a.type : b.type, s = common(a.shape, b.shape); if a.ghost || b.ghost { return Value(ghost: s, t) }
  let x = a.cast(t).broadcast(s).f, y = b.cast(t).broadcast(s).f; var out = [Float](); out.reserveCapacity(x.count)
  for k in stride(from: 0, to: x.count, by: 2) { let r = f(SIMD2(x[k], x[k + 1]), SIMD2(y[k], y[k + 1])); out.append(r.x); out.append(r.y) }
  return Value(s, t, floats: out)
}
private func product(_ a: SIMD2<Float>, _ b: SIMD2<Float>) -> SIMD2<Float> { SIMD2(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x) }
private func quotient(_ a: Int, _ b: Int) -> Int { b == 0 ? 0 : a.dividedReportingOverflow(by: b).partialValue }
private func below(_ a: Int, _ b: Int) -> Int { if b == 0 { return 0 }; let r = a.remainderReportingOverflow(dividingBy: b).partialValue; return r != 0 && (r < 0) != (b < 0) ? r + b : r }
private func below(_ a: Float, _ b: Float) -> Float { let r = fmodf(a, b); return r != 0 && (r < 0) != (b < 0) ? r + b : r }
private func raised(_ a: Int, _ b: Int) -> Int { if b < 0 { return a == 1 ? 1 : a == -1 ? (b & 1 == 0 ? 1 : -1) : 0 }; var r = 1, x = a, n = b; while n > 0 { if n & 1 == 1 { r = r &* x }; x = x &* x; n >>= 1 }; return r }

extension MPSGraph {
  @inline(__always) private func two(_ title: String, _ a: MPSGraphTensor, _ b: MPSGraphTensor, _ name: String?, d slopes: ((MPSGraph, MPSGraphTensor, MPSGraphTensor, MPSGraphTensor, MPSGraphTensor) -> (MPSGraphTensor?, MPSGraphTensor?))? = nil, complex: ((SIMD2<Float>, SIMD2<Float>) -> SIMD2<Float>)? = nil, quick: Quick? = nil, _ f: @escaping (Float, Float) -> Float, _ i: @escaping (Int, Int) -> Int) -> MPSGraphTensor {
    let mixed = a.dataType.isComplex || b.dataType.isComplex
    return one(title, [a, b], name, slopes.map { s in { g, x, y, dy in let (p, q) = s(g, x[0], x[1], y, dy); return [p.map { g.back($0, to: x[0]) }, q.map { g.back($0, to: x[1]) }] } }) { v in mixed && complex != nil ? complexPair(v[0], v[1], complex!) : quick.flatMap { q in quickly(q, v[0], v[1]) } ?? pairwise(v[0], v[1], f, i) }
  }
  @inline(__always) private func test(_ title: String, _ a: MPSGraphTensor, _ b: MPSGraphTensor, _ name: String?, _ f: @escaping (Float, Float) -> Bool, _ i: @escaping (Int, Int) -> Bool) -> MPSGraphTensor {
    one(title, [a, b], name, type: .bool) { pairwise($0[0], $0[1], to: .bool, { f($0, $1) ? 1 : 0 }, { i($0, $1) ? 1 : 0 }) }
  }
  open func addition(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { two("addition", a, b, name, d: { _, _, _, _, dy in (dy, dy) }, complex: { $0 + $1 }, quick: .add, { $0 + $1 }, { $0 &+ $1 }) }
  open func subtraction(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { two("subtraction", a, b, name, d: { g, _, _, _, dy in (dy, g.negative(with: dy, name: nil)) }, complex: { $0 - $1 }, quick: .subtract, { $0 - $1 }, { $0 &- $1 }) }
  open func multiplication(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    two("multiplication", a, b, name, d: { g, a, b, _, dy in (g.multiplication(dy, g.conjugateIfComplex(b), name: nil), g.multiplication(dy, g.conjugateIfComplex(a), name: nil)) }, complex: product, quick: .multiply, { $0 * $1 }, { $0 &* $1 })
  }
  private func conjugateIfComplex(_ t: MPSGraphTensor) -> MPSGraphTensor { t.dataType.isComplex ? conjugate(tensor: t, name: nil) : t }
  open func division(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    two("division", a, b, name, d: { g, _, b, y, dy in let d = g.division(dy, b, name: nil); return (d, g.negative(with: g.multiplication(d, y, name: nil), name: nil)) }, complex: { product($0, SIMD2($1.x, -$1.y)) / ($1.x * $1.x + $1.y * $1.y) }, quick: .divide, { $0 / $1 }, { quotient($0, $1) })
  }
  open func divisionNoNaN(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { two("divisionNoNaN", a, b, name, d: { g, _, b, y, dy in let d = g.divisionNoNaN(dy, b, name: nil); return (d, g.negative(with: g.multiplication(d, y, name: nil), name: nil)) }, { $1 == 0 ? 0 : $0 / $1 }, { quotient($0, $1) }) }
  open func modulo(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { two("modulo", a, b, name, d: { _, _, _, _, dy in (dy, nil) }, { fmodf($0, $1) }, { $1 == 0 ? 0 : $0.remainderReportingOverflow(dividingBy: $1).partialValue }) }
  open func floorModulo(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { two("floorModulo", a, b, name, d: { _, _, _, _, dy in (dy, nil) }, { below($0, $1) }, { $1 == 0 ? 0 : $0 % $1 }) }
  open func power(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    two("power", a, b, name, d: { g, a, b, y, dy in (g.multiplication(dy, g.multiplication(b, g.power(a, g.plus(b, -1), name: nil), name: nil), name: nil), g.multiplication(dy, g.multiplication(y, g.logarithm(with: a, name: nil), name: nil), name: nil)) }, { powf($0, $1) }, { raised($0, $1) })
  }
  open func atan2(withPrimaryTensor a: MPSGraphTensor, secondaryTensor b: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    two("atan2", a, b, name, d: { g, a, b, _, dy in let d = g.division(dy, g.addition(g.square(with: a, name: nil), g.square(with: b, name: nil), name: nil), name: nil); return (g.multiplication(d, b, name: nil), g.negative(with: g.multiplication(d, a, name: nil), name: nil)) }, { atan2f($0, $1) }, { Int(atan2f(Float($0), Float($1))) })
  }
  /// The gradient of a choice goes to what was chosen.
  private func chosen(_ first: @escaping (MPSGraph, MPSGraphTensor, MPSGraphTensor) -> MPSGraphTensor) -> (MPSGraph, MPSGraphTensor, MPSGraphTensor, MPSGraphTensor, MPSGraphTensor) -> (MPSGraphTensor?, MPSGraphTensor?) {
    { g, a, b, _, dy in let p = first(g, a, b), o = g.constant(0, dataType: dy.dataType); return (g.select(predicate: p, trueTensor: dy, falseTensor: o, name: nil), g.select(predicate: p, trueTensor: o, falseTensor: dy, name: nil)) }
  }
  open func maximum(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { two("maximum", a, b, name, d: chosen { $0.greaterThanOrEqualTo($1, $2, name: nil) }, { $0 > $1 || $1.isNaN ? $0 : $1 }, { max($0, $1) }) }
  open func minimum(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { two("minimum", a, b, name, d: chosen { $0.lessThanOrEqualTo($1, $2, name: nil) }, { $0 < $1 || $1.isNaN ? $0 : $1 }, { min($0, $1) }) }
  open func maximumWithNaNPropagation(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { two("maximum", a, b, name, d: chosen { $0.greaterThanOrEqualTo($1, $2, name: nil) }, { $0 > $1 || $0.isNaN ? $0 : $1 }, { max($0, $1) }) }
  open func minimumWithNaNPropagation(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { two("minimum", a, b, name, d: chosen { $0.lessThanOrEqualTo($1, $2, name: nil) }, { $0 < $1 || $0.isNaN ? $0 : $1 }, { min($0, $1) }) }
  open func equal(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { test("equal", a, b, name, { $0 == $1 }, { $0 == $1 }) }
  open func notEqual(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { test("notEqual", a, b, name, { $0 != $1 }, { $0 != $1 }) }
  open func lessThan(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { test("lessThan", a, b, name, { $0 < $1 }, { $0 < $1 }) }
  open func lessThanOrEqualTo(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { test("lessThanOrEqualTo", a, b, name, { $0 <= $1 }, { $0 <= $1 }) }
  open func greaterThan(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { test("greaterThan", a, b, name, { $0 > $1 }, { $0 > $1 }) }
  open func greaterThanOrEqualTo(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { test("greaterThanOrEqualTo", a, b, name, { $0 >= $1 }, { $0 >= $1 }) }
  open func logicalAND(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { test("logicalAND", a, b, name, { $0 != 0 && $1 != 0 }, { $0 != 0 && $1 != 0 }) }
  open func logicalOR(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { test("logicalOR", a, b, name, { $0 != 0 || $1 != 0 }, { $0 != 0 || $1 != 0 }) }
  open func logicalNAND(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { test("logicalNAND", a, b, name, { !($0 != 0 && $1 != 0) }, { !($0 != 0 && $1 != 0) }) }
  open func logicalNOR(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { test("logicalNOR", a, b, name, { $0 == 0 && $1 == 0 }, { $0 == 0 && $1 == 0 }) }
  open func logicalXOR(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { test("logicalXOR", a, b, name, { ($0 != 0) != ($1 != 0) }, { ($0 != 0) != ($1 != 0) }) }
  open func logicalXNOR(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { test("logicalXNOR", a, b, name, { ($0 != 0) == ($1 != 0) }, { ($0 != 0) == ($1 != 0) }) }
  open func bitwiseAND(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { two("bitwiseAND", a, b, name, { $1 * $0 }, { $0 & $1 }) }
  open func bitwiseOR(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { two("bitwiseOR", a, b, name, { $1 + $0 }, { $0 | $1 }) }
  open func bitwiseXOR(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { two("bitwiseXOR", a, b, name, { $1 - $0 }, { $0 ^ $1 }) }
  open func bitwiseLeftShift(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { two("bitwiseLeftShift", a, b, name, { $1 * $0 }, { $0 << $1 }) }
  open func bitwiseRightShift(_ a: MPSGraphTensor, _ b: MPSGraphTensor, name: String?) -> MPSGraphTensor { two("bitwiseRightShift", a, b, name, { $1 / $0 }, { $0 >> $1 }) }
  open func HammingDistance(primary a: MPSGraphTensor, secondary b: MPSGraphTensor, resultDataType t: MPSDataType, name: String?) -> MPSGraphTensor { cast(reductionSum(with: cast(bitwisePopulationCount(bitwiseXOR(a, b, name: nil), name: nil), to: .int32, name: nil), axis: -1, name: nil), to: t, name: name) }

  open func select(predicate p: MPSGraphTensor, trueTensor a: MPSGraphTensor, falseTensor b: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    one("select", [p, a, b], name, type: a.dataType, { g, x, _, dy in let o = g.constant(0, dataType: dy.dataType); return [nil, g.back(g.select(predicate: x[0], trueTensor: dy, falseTensor: o, name: nil), to: x[1]), g.back(g.select(predicate: x[0], trueTensor: o, falseTensor: dy, name: nil), to: x[2])] }) { x in
      let s = common(x[0].shape, common(x[1].shape, x[2].shape)), t = x[1].type; if x.contains(where: \.ghost) { return Value(ghost: s, t) }
      let p = x[0].cast(.bool).broadcast(s).i, a = x[1].broadcast(s), b = x[2].cast(t).broadcast(s)
      if t.isComplex { return Value(s, t, floats: a.f.indices.map { p[$0 / 2] != 0 ? a.f[$0] : b.f[$0] }) }
      return t.isFloat ? Value(s, t, floats: made(p.count) { o in for k in 0..<p.count { o[k] = p[k] != 0 ? a.f[k] : b.f[k] } }) : Value(s, t, ints: p.indices.map { p[$0] != 0 ? a.i[$0] : b.i[$0] })
    }
  }
  open func clamp(_ t: MPSGraphTensor, min low: MPSGraphTensor, max high: MPSGraphTensor, name: String?) -> MPSGraphTensor { minimum(maximum(t, low, name: nil), high, name: name) }

  // MARK: Matrices

  open func matrixMultiplication(primary a: MPSGraphTensor, secondary b: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    one("matrixMultiplication", [a, b], name, { g, x, _, dy in
      func turned(_ t: MPSGraphTensor) -> MPSGraphTensor { g.transposeTensor(g.conjugateIfComplex(t), dimension: -1, withDimension: -2, name: nil) }
      return [g.back(g.matrixMultiplication(primary: dy, secondary: turned(x[1]), name: nil), to: x[0]), g.back(g.matrixMultiplication(primary: turned(x[0]), secondary: dy, name: nil), to: x[1])]
    }) { matrixProduct($0[0], $0[1]) }
  }
  open func inverse(input t: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    one("inverse", [t], name, { g, _, y, dy in let u = g.transposeTensor(y, dimension: -1, withDimension: -2, name: nil); return [g.negative(with: g.matrixMultiplication(primary: g.matrixMultiplication(primary: u, secondary: dy, name: nil), secondary: u, name: nil), name: nil)] }) { x in
      if x[0].ghost { return x[0] }; let n = x[0].shape.last!; var out = x[0]
      for b in 0..<x[0].count / max(1, n * n) {
        var a = x[0].f[b * n * n..<(b + 1) * n * n].map(Double.init), r = (0..<n * n).map { $0 / n == $0 % n ? 1.0 : 0 }
        for c in 0..<n {
          let p = (c..<n).max { abs(a[$0 * n + c]) < abs(a[$1 * n + c]) }!; if p != c { for k in 0..<n { a.swapAt(c * n + k, p * n + k); r.swapAt(c * n + k, p * n + k) } }
          let d = 1 / a[c * n + c]; for k in 0..<n { a[c * n + k] *= d; r[c * n + k] *= d }
          for q in 0..<n where q != c { let m = a[q * n + c]; if m != 0 { for k in 0..<n { a[q * n + k] -= m * a[c * n + k]; r[q * n + k] -= m * r[c * n + k] } } }
        }
        for k in 0..<n * n { out.f[b * n * n + k] = Float(r[k]) }
      }
      return out
    }
  }
  open func bandPart(_ t: MPSGraphTensor, numLower: Int, numUpper: Int, name: String?) -> MPSGraphTensor { bandPart(t, numLowerTensor: constant(Double(numLower), dataType: .int32), numUpperTensor: constant(Double(numUpper), dataType: .int32), name: name) }
  open func bandPart(_ t: MPSGraphTensor, numLowerTensor: MPSGraphTensor, numUpperTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    one("bandPart", [t, numLowerTensor, numUpperTensor], name, { g, x, _, dy in [g.bandPart(dy, numLowerTensor: x[1], numUpperTensor: x[2], name: nil), nil, nil] }) { x in
      if x[0].ghost { return x[0] }; let w = x[0].shape.last!, h = x[0].shape[x[0].shape.count - 2], low = x[1].ints[0], up = x[2].ints[0]
      return x[0].picked(x[0].shape, (0..<x[0].count).map { let i = $0 / w % h, j = $0 % w; return (low < 0 || i - j <= low) && (up < 0 || j - i <= up) ? $0 : -1 })
    }
  }
  open func scaledDotProductAttention(query: MPSGraphTensor, key: MPSGraphTensor, value: MPSGraphTensor, mask: MPSGraphTensor?, scale: Float, name: String?) -> MPSGraphTensor {
    var w = scaled(matrixMultiplication(primary: query, secondary: transposeTensor(key, dimension: -1, withDimension: -2, name: nil), name: nil), Double(scale))
    if let mask { w = mask.dataType == .bool ? select(predicate: mask, trueTensor: w, falseTensor: constant(-.infinity, dataType: w.dataType), name: nil) : addition(w, mask, name: nil) }
    return matrixMultiplication(primary: softMax(with: w, axis: -1, name: nil), secondary: value, name: name)
  }
  open func scaledDotProductAttention(query: MPSGraphTensor, key: MPSGraphTensor, value: MPSGraphTensor, scale: Float, name: String?) -> MPSGraphTensor { scaledDotProductAttention(query: query, key: key, value: value, mask: nil, scale: scale, name: name) }
  open func scaledDotProductAttention(query: MPSGraphTensor, key: MPSGraphTensor, value: MPSGraphTensor, descriptor d: MPSGraphSDPADescriptor, name: String?) -> MPSGraphTensor {
    var mask = d.maskTensor
    if d.isCausal {
      let lower = one("causal", [query, key], nil, type: .bool) { x in
        let n = x[0].shape[x[0].shape.count - 2], m = x[1].shape[x[1].shape.count - 2]; return x[0].ghost || x[1].ghost ? Value(ghost: [n, m], .bool) : Value([n, m], .bool, ints: (0..<n * m).map { $0 % m <= $0 / m ? 1 : 0 })
      }
      mask = mask.map { $0.dataType == .bool ? logicalAND($0, lower, name: nil) : select(predicate: lower, trueTensor: $0, falseTensor: constant(-.infinity, dataType: $0.dataType), name: nil) } ?? lower
    }
    return scaledDotProductAttention(query: query, key: key, value: value, mask: mask, scale: d.scale, name: name)
  }

  // MARK: Many into one

  private func axes(_ a: [NSNumber]?) -> [Int]? { a?.map(\.intValue) }
  private func most(_ title: String, _ t: MPSGraphTensor, _ a: [Int]?, _ name: String?, _ work: @escaping (Value) -> Value) -> MPSGraphTensor {
    one(title, [t], name, { g, x, y, dy in
      let hit = g.cast(g.equal(x[0], y, name: nil), to: x[0].dataType, name: nil), n = g.one("likeSum", [hit], nil) { $0[0].sum(a) }; return [g.division(g.multiplication(hit, dy, name: nil), n, name: nil)]
    }) { work($0[0]) }
  }
  private func sum(_ t: MPSGraphTensor, _ a: [Int]?, _ name: String?) -> MPSGraphTensor { one("reductionSum", [t], name, { g, x, _, dy in [g.broadcastLike(dy, x[0])] }) { $0[0].sum(a) } }
  private func times(_ t: MPSGraphTensor, _ a: [Int]?, _ name: String?) -> MPSGraphTensor { one("reductionProduct", [t], name, { g, x, _, dy in
      // The product of the others. Where one number is 0, only that one has a slope; with two there is none.
      let none = g.constant(0, dataType: x[0].dataType), one = g.constant(1, dataType: x[0].dataType), zero = g.equal(x[0], none, name: nil)
      let count = g.sum(g.select(predicate: zero, trueTensor: one, falseTensor: none, name: nil), a, nil), rest = g.times(g.select(predicate: zero, trueTensor: one, falseTensor: x[0], name: nil), a, nil)
      let others = g.select(predicate: zero, trueTensor: g.select(predicate: g.equal(count, one, name: nil), trueTensor: rest, falseTensor: none, name: nil), falseTensor: g.select(predicate: g.equal(count, none, name: nil), trueTensor: g.divisionNoNaN(rest, x[0], name: nil), falseTensor: none, name: nil), name: nil)
      return [g.multiplication(dy, others, name: nil)]
    }) { $0[0].folded(a, 1, { $0 * $1 }, 1, &*) } }
  private func high(_ t: MPSGraphTensor, _ a: [Int]?, _ name: String?) -> MPSGraphTensor { most("reductionMaximum", t, a, name) { $0.folded(a, -.infinity, { $1 > $0 ? $1 : $0 }, .min, max) } }
  private func low(_ t: MPSGraphTensor, _ a: [Int]?, _ name: String?) -> MPSGraphTensor { most("reductionMinimum", t, a, name) { $0.folded(a, .infinity, { $1 < $0 ? $1 : $0 }, .max, min) } }
  private func highNaN(_ t: MPSGraphTensor, _ a: [Int]?, _ name: String?) -> MPSGraphTensor { most("reductionMaximum", t, a, name) { $0.folded(a, -.infinity, { $1 > $0 || $1.isNaN ? $1 : $0 }, .min, max) } }
  private func lowNaN(_ t: MPSGraphTensor, _ a: [Int]?, _ name: String?) -> MPSGraphTensor { most("reductionMinimum", t, a, name) { $0.folded(a, .infinity, { $1 < $0 || $1.isNaN ? $1 : $0 }, .max, min) } }
  private func all(_ t: MPSGraphTensor, _ a: [Int]?, _ name: String?) -> MPSGraphTensor { one("logicalReductionAnd", [t], name, type: .bool) { $0[0].cast(.bool).folded(a, 1, { $0 * $1 }, 1, &) } }
  private func any(_ t: MPSGraphTensor, _ a: [Int]?, _ name: String?) -> MPSGraphTensor { one("logicalReductionOr", [t], name, type: .bool) { $0[0].cast(.bool).folded(a, 0, { $0 + $1 }, 0, |) } }
  open func reductionSum(with t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { sum(t, [axis], name) }
  open func reductionSum(with t: MPSGraphTensor, axes a: [NSNumber]?, name: String?) -> MPSGraphTensor { sum(t, axes(a), name) }
  open func reductionProduct(with t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { times(t, [axis], name) }
  open func reductionProduct(with t: MPSGraphTensor, axes a: [NSNumber]?, name: String?) -> MPSGraphTensor { times(t, axes(a), name) }
  open func reductionMaximum(with t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { high(t, [axis], name) }
  open func reductionMaximum(with t: MPSGraphTensor, axes a: [NSNumber]?, name: String?) -> MPSGraphTensor { high(t, axes(a), name) }
  open func reductionMinimum(with t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { low(t, [axis], name) }
  open func reductionMinimum(with t: MPSGraphTensor, axes a: [NSNumber]?, name: String?) -> MPSGraphTensor { low(t, axes(a), name) }
  open func reductionMaximumPropagateNaN(with t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { highNaN(t, [axis], name) }
  open func reductionMaximumPropagateNaN(with t: MPSGraphTensor, axes a: [NSNumber]?, name: String?) -> MPSGraphTensor { highNaN(t, axes(a), name) }
  open func reductionMinimumPropagateNaN(with t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { lowNaN(t, [axis], name) }
  open func reductionMinimumPropagateNaN(with t: MPSGraphTensor, axes a: [NSNumber]?, name: String?) -> MPSGraphTensor { lowNaN(t, axes(a), name) }
  open func reductionAnd(with t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { all(t, [axis], name) }
  open func reductionAnd(with t: MPSGraphTensor, axes a: [NSNumber]?, name: String?) -> MPSGraphTensor { all(t, axes(a), name) }
  open func reductionOr(with t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { any(t, [axis], name) }
  open func reductionOr(with t: MPSGraphTensor, axes a: [NSNumber]?, name: String?) -> MPSGraphTensor { any(t, axes(a), name) }
  private func place(_ title: String, _ t: MPSGraphTensor, _ axis: Int, _ name: String?, _ better: @escaping (Float, Float) -> Bool) -> MPSGraphTensor {
    one(title, [t], name, type: .int32) { x in
      let v = x[0], a = v.axis(axis); var to = v.shape; to[a] = 1; if v.ghost { return Value(ghost: to, .int32) }
      let f = v.floats, l = v.lines(a); return Value(to, .int32, ints: l.starts.map { s in var b = 0; for k in 1..<max(1, l.n) where better(f[s + k * l.step], f[s + b * l.step]) { b = k }; return b })
    }
  }
  open func reductionArgMaximum(with t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { place("reductionArgMaximum", t, axis, name) { $0 > $1 } }
  open func reductionArgMinimum(with t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { place("reductionArgMinimum", t, axis, name) { $0 < $1 } }
  open func mean(of t: MPSGraphTensor, axes a: [NSNumber], name: String?) -> MPSGraphTensor {
    let a = axes(a); return one("mean", [t], name, { g, x, _, dy in [g.division(g.broadcastLike(dy, x[0]), g.one("likeCount", [x[0], dy], nil) { v in v[0].ghost || v[1].ghost ? Value(ghost: [1], v[0].type) : Value(Double(v[0].count / max(1, v[1].count)), [1], v[0].type) }, name: nil)] }) { x in
      let s = x[0].sum(a); let n = Float(x[0].count / max(1, s.count)); return mapped(s, { $0 / n }, { $0 / Int(n) })
    }
  }
  open func variance(of t: MPSGraphTensor, mean m: MPSGraphTensor, axes a: [NSNumber], name: String?) -> MPSGraphTensor { mean(of: square(with: subtraction(t, m, name: nil), name: nil), axes: a, name: name) }
  open func variance(of t: MPSGraphTensor, axes a: [NSNumber], name: String?) -> MPSGraphTensor { variance(of: t, mean: mean(of: t, axes: a, name: nil), axes: a, name: name) }

  // MARK: Along a line

  private func running(_ title: String, _ t: MPSGraphTensor, _ axis: MPSGraphTensor, _ exclusive: Bool, _ reverse: Bool, _ name: String?, _ start: Float, _ gradient: ((MPSGraph, [MPSGraphTensor], MPSGraphTensor, MPSGraphTensor) -> [MPSGraphTensor?])? = nil, _ f: @escaping (Float, Float) -> Float) -> MPSGraphTensor {
    one(title, [t, axis], name, type: t.dataType, gradient) { x in
      let v = x[0]; if v.ghost { return v }; let l = v.lines(v.axis(x[1].ints[0])), from = v.floats; var out = from
      for s in l.starts { var r = start; for k in 0..<l.n { let at = s + (reverse ? l.n - 1 - k : k) * l.step, next = f(r, from[at]); out[at] = exclusive ? r : next; r = next } }
      return v.type.isFloat ? Value(v.shape, v.type, floats: out) : Value(v.shape, v.type, ints: out.map { whole($0) })
    }
  }
  private func at(_ axis: Int) -> MPSGraphTensor { constant(Double(axis), dataType: .int32) }
  open func cumulativeSum(_ t: MPSGraphTensor, axisTensor a: MPSGraphTensor, exclusive: Bool, reverse: Bool, name: String?) -> MPSGraphTensor { running("cumulativeSum", t, a, exclusive, reverse, name, 0, { g, x, _, dy in [g.cumulativeSum(dy, axisTensor: x[1], exclusive: exclusive, reverse: !reverse, name: nil), nil] }) { $0 + $1 } }
  open func cumulativeSum(_ t: MPSGraphTensor, axis: Int, exclusive: Bool, reverse: Bool, name: String?) -> MPSGraphTensor { cumulativeSum(t, axisTensor: at(axis), exclusive: exclusive, reverse: reverse, name: name) }
  open func cumulativeSum(_ t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { cumulativeSum(t, axis: axis, exclusive: false, reverse: false, name: name) }
  open func cumulativeSum(_ t: MPSGraphTensor, axisTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { cumulativeSum(t, axisTensor: axisTensor, exclusive: false, reverse: false, name: name) }
  open func cumulativeProduct(_ t: MPSGraphTensor, axisTensor a: MPSGraphTensor, exclusive: Bool, reverse: Bool, name: String?) -> MPSGraphTensor {
    running("cumulativeProduct", t, a, exclusive, reverse, name, 1, { g, x, y, dy in [g.divisionNoNaN(g.cumulativeSum(g.multiplication(dy, y, name: nil), axisTensor: x[1], exclusive: exclusive, reverse: !reverse, name: nil), x[0], name: nil), nil] }) { $0 * $1 }
  }
  open func cumulativeProduct(_ t: MPSGraphTensor, axis: Int, exclusive: Bool, reverse: Bool, name: String?) -> MPSGraphTensor { cumulativeProduct(t, axisTensor: at(axis), exclusive: exclusive, reverse: reverse, name: name) }
  open func cumulativeProduct(_ t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { cumulativeProduct(t, axis: axis, exclusive: false, reverse: false, name: name) }
  open func cumulativeProduct(_ t: MPSGraphTensor, axisTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { cumulativeProduct(t, axisTensor: axisTensor, exclusive: false, reverse: false, name: name) }
  open func cumulativeMaximum(_ t: MPSGraphTensor, axisTensor a: MPSGraphTensor, exclusive: Bool, reverse: Bool, name: String?) -> MPSGraphTensor { running("cumulativeMaximum", t, a, exclusive, reverse, name, -.infinity) { max($0, $1) } }
  open func cumulativeMaximum(_ t: MPSGraphTensor, axis: Int, exclusive: Bool, reverse: Bool, name: String?) -> MPSGraphTensor { cumulativeMaximum(t, axisTensor: at(axis), exclusive: exclusive, reverse: reverse, name: name) }
  open func cumulativeMaximum(_ t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { cumulativeMaximum(t, axis: axis, exclusive: false, reverse: false, name: name) }
  open func cumulativeMaximum(_ t: MPSGraphTensor, axisTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { cumulativeMaximum(t, axisTensor: axisTensor, exclusive: false, reverse: false, name: name) }
  open func cumulativeMinimum(_ t: MPSGraphTensor, axisTensor a: MPSGraphTensor, exclusive: Bool, reverse: Bool, name: String?) -> MPSGraphTensor { running("cumulativeMinimum", t, a, exclusive, reverse, name, .infinity) { min($0, $1) } }
  open func cumulativeMinimum(_ t: MPSGraphTensor, axis: Int, exclusive: Bool, reverse: Bool, name: String?) -> MPSGraphTensor { cumulativeMinimum(t, axisTensor: at(axis), exclusive: exclusive, reverse: reverse, name: name) }
  open func cumulativeMinimum(_ t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { cumulativeMinimum(t, axis: axis, exclusive: false, reverse: false, name: name) }
  open func cumulativeMinimum(_ t: MPSGraphTensor, axisTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { cumulativeMinimum(t, axisTensor: axisTensor, exclusive: false, reverse: false, name: name) }

  private func order(_ v: Value, _ a: Int, _ descending: Bool) -> [Int] {
    let l = v.lines(a), f = v.floats, i = v.i, whole = !v.type.isFloat; var out = [Int](repeating: 0, count: v.count)
    for s in l.starts {
      let sorted = (0..<l.n).sorted { p, q in
        if whole { let x = i[s + p * l.step], y = i[s + q * l.step]; return x == y ? p < q : descending ? x > y : x < y }
        let x = f[s + p * l.step], y = f[s + q * l.step]; return x == y ? p < q : descending ? x > y : x < y
      }
      for (k, o) in sorted.enumerated() { out[s + k * l.step] = o }
    }
    return out
  }
  open func argSort(_ t: MPSGraphTensor, axisTensor: MPSGraphTensor, descending: Bool, name: String?) -> MPSGraphTensor { one("argSort", [t, axisTensor], name, type: .int32) { [self] x in x[0].ghost ? Value(ghost: x[0].shape, .int32) : Value(x[0].shape, .int32, ints: order(x[0], x[0].axis(x[1].ints[0]), descending)) } }
  open func argSort(_ t: MPSGraphTensor, axisTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { argSort(t, axisTensor: axisTensor, descending: false, name: name) }
  open func argSort(_ t: MPSGraphTensor, axis: Int, descending: Bool, name: String?) -> MPSGraphTensor { argSort(t, axisTensor: at(axis), descending: descending, name: name) }
  open func argSort(_ t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { argSort(t, axis: axis, descending: false, name: name) }
  open func sort(_ t: MPSGraphTensor, axisTensor a: MPSGraphTensor, descending: Bool, name: String?) -> MPSGraphTensor { gatherAlongAxisTensor(a, updates: t, indices: argSort(t, axisTensor: a, descending: descending, name: nil), name: name) }
  open func sort(_ t: MPSGraphTensor, axisTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { sort(t, axisTensor: axisTensor, descending: false, name: name) }
  open func sort(_ t: MPSGraphTensor, axis: Int, descending: Bool, name: String?) -> MPSGraphTensor { sort(t, axisTensor: at(axis), descending: descending, name: name) }
  open func sort(_ t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { sort(t, axis: axis, descending: false, name: name) }
  private func best(_ title: String, _ t: MPSGraphTensor, _ a: MPSGraphTensor, _ k: MPSGraphTensor, _ name: String?, _ descending: Bool) -> [MPSGraphTensor] {
    let places = one("argSortBest", [t, a, k], nil, needs: [1, 2], type: .int32) { [self] x in
      let v = x[0], a = v.axis(x[1].ints[0]), n = x[2].ints[0]; var to = v.shape; to[a] = n; if v.ghost { return Value(ghost: to, .int32) }
      return Value(v.shape, .int32, ints: order(v, a, descending)).cut(.init(repeating: 0, count: to.count), to, .init(repeating: 1, count: to.count))
    }
    return [gatherAlongAxisTensor(a, updates: t, indices: places, name: name), places]
  }
  open func topK(_ t: MPSGraphTensor, axisTensor: MPSGraphTensor, kTensor: MPSGraphTensor, name: String?) -> [MPSGraphTensor] { best("topK", t, axisTensor, kTensor, name, true) }
  open func topK(_ t: MPSGraphTensor, axis: Int, k: Int, name: String?) -> [MPSGraphTensor] { topK(t, axisTensor: at(axis), kTensor: at(k), name: name) }
  open func topK(_ t: MPSGraphTensor, k: Int, name: String?) -> [MPSGraphTensor] { topK(t, axis: -1, k: k, name: name) }
  open func topK(_ t: MPSGraphTensor, kTensor: MPSGraphTensor, name: String?) -> [MPSGraphTensor] { topK(t, axisTensor: at(-1), kTensor: kTensor, name: name) }
  open func bottomK(_ t: MPSGraphTensor, axisTensor: MPSGraphTensor, kTensor: MPSGraphTensor, name: String?) -> [MPSGraphTensor] { best("bottomK", t, axisTensor, kTensor, name, false) }
  open func bottomK(_ t: MPSGraphTensor, axis: Int, k: Int, name: String?) -> [MPSGraphTensor] { bottomK(t, axisTensor: at(axis), kTensor: at(k), name: name) }
  private func through(_ d: MPSGraphTensor, _ y: MPSGraphTensor, _ x: MPSGraphTensor, _ name: String?) -> MPSGraphTensor { identity(with: gradients(of: [y: d], with: [x])[x]!, name: name) }
  open func topKGradient(_ d: MPSGraphTensor, source: MPSGraphTensor, axisTensor: MPSGraphTensor, kTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { through(d, topK(source, axisTensor: axisTensor, kTensor: kTensor, name: nil)[0], source, name) }
  open func topKGradient(_ d: MPSGraphTensor, source: MPSGraphTensor, axis: Int, k: Int, name: String?) -> MPSGraphTensor { topKGradient(d, source: source, axisTensor: at(axis), kTensor: at(k), name: name) }
  open func topKGradient(_ d: MPSGraphTensor, input: MPSGraphTensor, k: Int, name: String?) -> MPSGraphTensor { topKGradient(d, source: input, axis: -1, k: k, name: name) }
  open func topKGradient(_ d: MPSGraphTensor, input: MPSGraphTensor, kTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { topKGradient(d, source: input, axisTensor: at(-1), kTensor: kTensor, name: name) }
  open func bottomKGradient(_ d: MPSGraphTensor, source: MPSGraphTensor, axisTensor: MPSGraphTensor, kTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { through(d, bottomK(source, axisTensor: axisTensor, kTensor: kTensor, name: nil)[0], source, name) }
  open func bottomKGradient(_ d: MPSGraphTensor, source: MPSGraphTensor, axis: Int, k: Int, name: String?) -> MPSGraphTensor { bottomKGradient(d, source: source, axisTensor: at(axis), kTensor: at(k), name: name) }

  // MARK: Training

  open func stochasticGradientDescent(learningRate: MPSGraphTensor, values: MPSGraphTensor, gradient: MPSGraphTensor, name: String?) -> MPSGraphTensor { subtraction(values, multiplication(learningRate, gradient, name: nil), name: name) }
  open func adam(currentLearningRate rate: MPSGraphTensor, beta1: MPSGraphTensor, beta2: MPSGraphTensor, epsilon: MPSGraphTensor, values: MPSGraphTensor, momentum: MPSGraphTensor, velocity: MPSGraphTensor, maximumVelocity: MPSGraphTensor?, gradient: MPSGraphTensor, name: String?) -> [MPSGraphTensor] {
    let m = addition(multiplication(beta1, momentum, name: nil), multiplication(rest(beta1), gradient, name: nil), name: nil)
    let v = addition(multiplication(beta2, velocity, name: nil), multiplication(rest(beta2), square(with: gradient, name: nil), name: nil), name: nil), most = maximumVelocity.map { maximum($0, v, name: nil) }
    let new = subtraction(values, division(multiplication(rate, m, name: nil), addition(squareRoot(with: most ?? v, name: nil), epsilon, name: nil), name: nil), name: name); return [new, m, v] + (most.map { [$0] } ?? [])
  }
  open func adam(learningRate: MPSGraphTensor, beta1: MPSGraphTensor, beta2: MPSGraphTensor, epsilon: MPSGraphTensor, beta1Power: MPSGraphTensor, beta2Power: MPSGraphTensor, values: MPSGraphTensor, momentum: MPSGraphTensor, velocity: MPSGraphTensor, maximumVelocity: MPSGraphTensor?, gradient: MPSGraphTensor, name: String?) -> [MPSGraphTensor] {
    adam(currentLearningRate: multiplication(learningRate, division(squareRoot(with: rest(beta2Power), name: nil), rest(beta1Power), name: nil), name: nil), beta1: beta1, beta2: beta2, epsilon: epsilon, values: values, momentum: momentum, velocity: velocity, maximumVelocity: maximumVelocity, gradient: gradient, name: name)
  }
  open func normalize(_ t: MPSGraphTensor, mean: MPSGraphTensor, variance: MPSGraphTensor, gamma: MPSGraphTensor?, beta: MPSGraphTensor?, epsilon: Float, name: String?) -> MPSGraphTensor {
    var y = multiplication(subtraction(t, mean, name: nil), reverseSquareRoot(with: plus(variance, Double(epsilon)), name: nil), name: nil)
    if let gamma { y = multiplication(y, gamma, name: nil) }; if let beta { y = addition(y, beta, name: nil) }; return identity(with: y, name: name)
  }
  open func normalizationGammaGradient(withIncomingGradientTensor d: MPSGraphTensor, sourceTensor: MPSGraphTensor, mean: MPSGraphTensor, varianceTensor: MPSGraphTensor, reductionAxes a: [NSNumber], epsilon: Float, name: String?) -> MPSGraphTensor { reductionSum(with: multiplication(d, normalize(sourceTensor, mean: mean, variance: varianceTensor, gamma: nil, beta: nil, epsilon: epsilon, name: nil), name: nil), axes: a, name: name) }
  open func normalizationBetaGradient(withIncomingGradientTensor d: MPSGraphTensor, sourceTensor: MPSGraphTensor, reductionAxes a: [NSNumber], name: String?) -> MPSGraphTensor { reductionSum(with: d, axes: a, name: name) }
  /// The mean and the variance come from the source, so its gradient also goes through them.
  open func normalizationGradient(withIncomingGradientTensor d: MPSGraphTensor, sourceTensor x: MPSGraphTensor, mean m: MPSGraphTensor, varianceTensor: MPSGraphTensor, gammaTensor: MPSGraphTensor?, gammaGradientTensor: MPSGraphTensor?, betaGradientTensor: MPSGraphTensor?, reductionAxes a: [NSNumber], epsilon: Float, name: String?) -> MPSGraphTensor {
    let r = reverseSquareRoot(with: plus(varianceTensor, Double(epsilon)), name: nil), e = gammaTensor.map { multiplication(d, $0, name: nil) } ?? d, z = multiplication(subtraction(x, m, name: nil), r, name: nil)
    let flat = subtraction(e, mean(of: e, axes: a, name: nil), name: nil); return multiplication(r, subtraction(flat, multiplication(z, mean(of: multiplication(e, z, name: nil), axes: a, name: nil), name: nil), name: nil), name: name)
  }
}
