import Foundation
import MetalPerformanceShaders

// Fourier transforms, random numbers, quantized and sparse numbers, and boxes

// MARK: Fourier transforms

/// Transforms lines of any length: halves and halves again, or by way of a longer power of two
private final class Fourier {
  let n: Int, sign: Double; private var turns: [SIMD2<Double>] = [], chirp: [SIMD2<Double>] = [], filter: [SIMD2<Double>] = [], inner: Fourier?, outer: Fourier?
  init(_ n: Int, _ sign: Double) {
    self.n = n; self.sign = sign
    if n & (n - 1) == 0 { turns = (0..<n / 2).map { let a = sign * 2 * .pi * Double($0) / Double(n); return SIMD2(cos(a), sin(a)) }; return }
    var m = 1; while m < 2 * n { m *= 2 }; chirp = (0..<n).map { let a = sign * .pi * Double($0 * $0 % (2 * n)) / Double(n); return SIMD2(cos(a), sin(a)) }
    inner = Fourier(m, -1); outer = Fourier(m, 1); filter = .init(repeating: .zero, count: m); for k in 0..<n { let c = SIMD2(chirp[k].x, -chirp[k].y); filter[k] = c; if k > 0 { filter[m - k] = c } }; inner!.run(&filter)
  }
  static func times(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> SIMD2<Double> { SIMD2(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x) }
  func run(_ v: inout [SIMD2<Double>]) {
    if n < 2 { return }
    if let inner, let outer {
      var w = [SIMD2<Double>](repeating: .zero, count: inner.n); for k in 0..<n { w[k] = Self.times(v[k], chirp[k]) }
      inner.run(&w); for k in w.indices { w[k] = Self.times(w[k], filter[k]) }; outer.run(&w); for k in 0..<n { v[k] = Self.times(w[k], chirp[k]) / Double(inner.n) }; return
    }
    var j = 0; for k in 1..<n { var bit = n >> 1; while j & bit != 0 { j ^= bit; bit >>= 1 }; j |= bit; if k < j { v.swapAt(k, j) } }
    var len = 2; while len <= n { let half = len / 2, step = n / len; var s = 0; while s < n { for k in 0..<half { let a = v[s + k], b = Self.times(v[s + k + half], turns[k * step]); v[s + k] = a + b; v[s + k + half] = a - b }; s += len }; len *= 2 }
  }
}
private enum Kind { case full, half, real }
extension Value {
  fileprivate func fourier(_ axes: [Int], inverse: Bool, scale: MPSGraphFFTScalingMode, kind: Kind, odd: Bool) -> Value {
    let axes = axes.map(axis), last = axes.last ?? shape.count - 1, t = type.paired, long = kind == .real ? (shape[last] - 1) * 2 + (odd ? 1 : 0) : shape[last]
    var to = shape; if kind == .half { to[last] = shape[last] / 2 + 1 } else if kind == .real { to[last] = long }; if ghost { return Value(ghost: to, kind == .real ? type.part : t) }
    var v = cast(t); let sign = inverse ? 1.0 : -1, all = axes.reduce(1) { $0 * ($1 == last ? long : shape[$1]) }, by = scale == .none ? 1 : scale == .size ? 1 / Double(all) : 1 / Double(all).squareRoot()
    // The shortened dimension comes last, when the others are done.
    for a in axes.filter({ $0 != last }) + (axes.isEmpty ? [] : [last]) {
      let l = v.lines(a), n = a == last ? long : l.n, plan = Fourier(n, sign), much = a == last ? by : 1; var s = v.shape; s[a] = n; let own = s.steps[a], outer = own * n; let f = v.f
      let out: [Float] = made(s.product * 2) { o in each(l.starts.count, n * 24) { k in
        var w = [SIMD2<Double>](repeating: .zero, count: n); for j in 0..<l.n { let p = (l.starts[k] + j * l.step) * 2; w[j] = SIMD2(Double(f[p]), Double(f[p + 1])) }
        if kind == .real && a == last { for j in l.n..<max(n, l.n) { w[j] = SIMD2(w[n - j].x, -w[n - j].y) } }
        plan.run(&w); let start = k / own * outer + k % own; for j in 0..<n { let p = (start + j * own) * 2; o[p] = Float(w[j].x * much); o[p + 1] = Float(w[j].y * much) }
      } }
      v = Value(s, t, floats: out)
    }
    return kind == .real ? v.component(0) : kind == .half ? v.cut(to.map { _ in 0 }, to, to.map { _ in 1 }) : v
  }
}
extension MPSGraph {
  private func fourier(_ title: String, _ x: MPSGraphTensor, _ axes: MPSGraphTensor, _ kind: Kind, inverse: Bool, _ scale: MPSGraphFFTScalingMode, odd: Bool, _ name: String?) -> MPSGraphTensor {
    let real = !x.dataType.isComplex
    return one(title, [x, axes], name, needs: [1], type: kind == .real ? x.dataType.part : x.dataType.paired, { g, x, _, dy in
      var d = dy
      switch kind {
      case .full: d = g.fourier(title, dy, axes, .full, inverse: !inverse, scale, odd: false, nil)
      case .half: d = g.one("fourierHalfGradient", [dy, x[0], axes], nil, type: dy.dataType) { v in
        if v.contains(where: \.ghost) { return Value(ghost: v[1].shape, v[0].type) }; let s = v[1].shape, a = v[1].axis(v[2].ints.last!); var gap = v[0].shape; gap[a] = s[a] - gap[a]; return Value.joined([v[0], Value(0, gap, v[0].type)], a).fourier(v[2].ints, inverse: !inverse, scale: scale, kind: .full, odd: false)
      }
      case .real: d = g.one("fourierRealGradient", [dy, axes], nil, type: dy.dataType.paired) { v in
        let y = v[0].fourier(v[1].ints, inverse: !inverse, scale: scale, kind: .half, odd: false); if y.ghost { return y }; let a = y.axis(v[1].ints.last!), n = v[0].shape[a], m = y.shape[a], step = y.shape.steps[a]
        return Value(y.shape, y.type, floats: y.f.enumerated().map { let k = $0 / 2 / step % m; return k == 0 || 2 * k == n ? $1 : $1 * 2 })
      }
      }
      return [real ? g.realPartOfTensor(tensor: d, name: nil) : d, nil]
    }) { $0[0].fourier($0[1].ghost ? [-1] : $0[1].ints, inverse: inverse, scale: scale, kind: kind, odd: odd) }
  }
  open func fastFourierTransform(_ t: MPSGraphTensor, axesTensor: MPSGraphTensor, descriptor d: MPSGraphFFTDescriptor, name: String?) -> MPSGraphTensor { fourier("fastFourierTransform", t, axesTensor, .full, inverse: d.inverse, d.scalingMode, odd: false, name) }
  open func fastFourierTransform(_ t: MPSGraphTensor, axes: [NSNumber], descriptor: MPSGraphFFTDescriptor, name: String?) -> MPSGraphTensor { fastFourierTransform(t, axesTensor: list(axes), descriptor: descriptor, name: name) }
  open func realToHermiteanFFT(_ t: MPSGraphTensor, axesTensor: MPSGraphTensor, descriptor d: MPSGraphFFTDescriptor, name: String?) -> MPSGraphTensor { fourier("realToHermiteanFFT", t, axesTensor, .half, inverse: d.inverse, d.scalingMode, odd: false, name) }
  open func realToHermiteanFFT(_ t: MPSGraphTensor, axes: [NSNumber], descriptor: MPSGraphFFTDescriptor, name: String?) -> MPSGraphTensor { realToHermiteanFFT(t, axesTensor: list(axes), descriptor: descriptor, name: name) }
  open func HermiteanToRealFFT(_ t: MPSGraphTensor, axesTensor: MPSGraphTensor, descriptor d: MPSGraphFFTDescriptor, name: String?) -> MPSGraphTensor { fourier("HermiteanToRealFFT", t, axesTensor, .real, inverse: d.inverse, d.scalingMode, odd: d.roundToOddHermitean, name) }
  open func HermiteanToRealFFT(_ t: MPSGraphTensor, axes: [NSNumber], descriptor: MPSGraphFFTDescriptor, name: String?) -> MPSGraphTensor { HermiteanToRealFFT(t, axesTensor: list(axes), descriptor: descriptor, name: name) }
}

// MARK: Random numbers

/// Philox 4x32 with ten rounds, from "Parallel Random Numbers: As Easy as 1, 2, 3"
struct Philox {
  var counter: SIMD4<UInt32>, key: SIMD2<UInt32>, unused: UInt32 = 0
  /// One word that nothing reads, four of counter and two of key, as on Apple's simulator
  var state: [Int] { [unused, counter.x, counter.y, counter.z, counter.w, key.x, key.y].map { Int(Int32(bitPattern: $0)) } }
  init(_ s: [Int]) { let w = s.map { UInt32(truncatingIfNeeded: $0) }; unused = w[0]; counter = SIMD4(w[1], w[2], w[3], w[4]); key = SIMD2(w[5], w[6]) }
  init(low: Int, high: Int, key: Int) { self.init([0, low, low >> 32, high, high >> 32, key, key >> 32]) }
  init(seed: Int) { var z = UInt64(bitPattern: Int64(seed)); func next() -> Int { z &+= 0x9e37_79b9_7f4a_7c15; var x = z; x = (x ^ x >> 30) &* 0xbf58_476d_1ce4_e5b9; x = (x ^ x >> 27) &* 0x94d0_49bb_1331_11eb; return Int(truncatingIfNeeded: x ^ x >> 31) }; self.init(low: next(), high: next(), key: next()) }
  func block(_ k: Int) -> SIMD4<UInt32> {
    var c = counter, key = key; let low = (UInt64(c.y) << 32 | UInt64(c.x)).addingReportingOverflow(UInt64(k)); c.x = UInt32(truncatingIfNeeded: low.partialValue); c.y = UInt32(low.partialValue >> 32); if low.overflow { c.z &+= 1; if c.z == 0 { c.w &+= 1 } }
    for _ in 0..<10 { let a = UInt64(c.x) * 0xD251_1F53, b = UInt64(c.z) * 0xCD9E_8D57; c = SIMD4(UInt32(b >> 32) ^ c.y ^ key.x, UInt32(truncatingIfNeeded: b), UInt32(a >> 32) ^ c.w ^ key.y, UInt32(truncatingIfNeeded: a)); key.x &+= 0x9E37_79B9; key.y &+= 0xBB67_AE85 }; return c
  }
  mutating func skip(_ n: Int) { let low = (UInt64(counter.y) << 32 | UInt64(counter.x)).addingReportingOverflow(UInt64(n)); counter.x = UInt32(truncatingIfNeeded: low.partialValue); counter.y = UInt32(low.partialValue >> 32); if low.overflow { counter.z &+= 1; if counter.z == 0 { counter.w &+= 1 } } }
  mutating func words(_ n: Int, for count: Int? = nil) -> [UInt32] {
    let me = self, blocks = (n + 3) / 4; skip(256 * (count ?? n)); return made(n) { o in each((blocks + 255) / 256, 40_000) { p in for k in p * 256..<min(blocks, p * 256 + 256) { let b = me.block(k); for j in 0..<4 where k * 4 + j < n { o[k * 4 + j] = b[j] } } } }
  }
  /// `n` numbers in groups of four. Each group has 256 blocks of its own, and takes the next one while `keep` turns numbers down
  mutating func groups(_ n: Int, _ keep: @escaping (SIMD4<UInt32>) -> [Float], _ last: @escaping (Float) -> Float) -> [Float] {
    let me = self; skip(256 * n); return made(n) { o in each((n + 1023) / 1024, 40_000) { p in for g in p * 256..<min((n + 3) / 4, p * 256 + 256) {
      var at = g * 4, end = min(n, at + 4), t = 0, spare: Float = 0
      while at < end { let kept = keep(me.block(g * 256 + t)); t += 1; for x in kept where at < end { o[at] = x; at += 1 }; if t == 256 { spare = last(0); while at < end { o[at] = spare; at += 1 } } }
    } } }
  }
}
/// The inverse of the normal distribution, after Peter Acklam
private func quantile(_ p: Double) -> Double {
  let a = [-39.69683028665376, 220.9460984245205, -275.9285104469687, 138.357751867269, -30.66479806614716, 2.506628277459239], b = [-54.47609879822406, 161.5858368580409, -155.6989798598866, 66.80131188771972, -13.28068155288572]
  let c = [-0.007784894002430293, -0.3223964580411365, -2.400758277161838, -2.549732539343734, 4.374664141464968, 2.938163982698783], d = [0.007784695709041462, 0.3224671290700398, 2.445134137142996, 3.754408661907416]
  func tail(_ q: Double) -> Double { (((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q + c[5]) / ((((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1) }
  if p < 0.02425 { return tail((-2 * log(p)).squareRoot()) }; if p > 1 - 0.02425 { return -tail((-2 * log(1 - p)).squareRoot()) }
  let q = p - 0.5, r = q * q; return (((((a[0] * r + a[1]) * r + a[2]) * r + a[3]) * r + a[4]) * r + a[5]) * q / (((((b[0] * r + b[1]) * r + b[2]) * r + b[3]) * r + b[4]) * r + 1)
}
extension MPSGraphRandomOpDescriptor {
  fileprivate func numbers(_ s: [Int], _ from: inout Philox) -> Value {
    let n = s.product; func unit(_ w: UInt32) -> Float { Float(w & 0x7f_ffff) * 0x1p-23 }
    if distribution == .uniform {
      let w = from.words(n), low = minInteger, span = UInt64(Swift.max(1, maxInteger - minInteger + 1))
      if !dataType.isFloat { return Value(s, dataType, ints: w.map { low + Int(UInt64($0) % span) }) } // the largest number can come up too
      return Value(s, .float32, floats: w.map { min + unit($0) * (max - min) }).cast(dataType)
    }
    func below(_ x: Double) -> Double { 0.5 * erfc(-x / 2.0.squareRoot()) }; let m = mean, d = standardDeviation, least = min, most = max, cut = distribution == .truncatedNormal
    func pair(_ a: UInt32, _ b: UInt32) -> (Float, Float) { let r = (-2 * log(Swift.max(unit(a), 1e-7))).squareRoot(), v = 2 * Float.pi * unit(b); return (m + d * r * sin(v), m + d * r * cos(v)) }
    if samplingMethod == .boxMuller {
      if cut { return Value(s, .float32, floats: from.groups(n, { w in let a = pair(w.x, w.y), b = pair(w.z, w.w); return [a.0, a.1, b.0, b.1].filter { $0 >= least && $0 <= most } }, { _ in Swift.min(Swift.max(m, least), most) })).cast(dataType) }
      let w = from.words((n + 1) / 2 * 2, for: n); var o = [Float](); o.reserveCapacity(w.count); for i in stride(from: 0, to: w.count, by: 2) { let p = pair(w[i], w[i + 1]); o.append(p.0); o.append(p.1) }
      return Value(s, .float32, floats: Array(o.prefix(n))).cast(dataType)
    }
    let low = cut ? below(Double((least - m) / d)) : 0, high = cut ? below(Double((most - m) / d)) : 1
    func point(_ w: UInt32) -> Float { let x = m + d * Float(quantile(low + Swift.max(Double(unit(w)), 0x1p-24) * (high - low))); return cut ? Swift.min(Swift.max(x, least), most) : x }
    return Value(s, .float32, floats: cut ? from.groups(n, { w in [point(w.x), point(w.y), point(w.z), point(w.w)] }, { $0 }) : from.words(n).map(point)).cast(dataType)
  }
}
extension MPSGraph {
  private func random(_ shape: MPSGraphTensor, _ d: MPSGraphRandomOpDescriptor, _ state: MPSGraphTensor, _ name: String?) -> [MPSGraphTensor] {
    let d = d.copy() as! MPSGraphRandomOpDescriptor
    return add("random", [shape, state], name, needs: [0], outputs: 2, types: [d.dataType, .int32], constant: false) { x, _ in let s = x[0].ints; if x.contains(where: \.ghost) { return [Value(ghost: s, d.dataType), Value(ghost: [7], .int32)] }; var p = Philox(x[1].ints); return [d.numbers(s, &p), Value([7], .int32, ints: p.state)] }
  }
  /// Other numbers in every run
  private func random(_ shape: MPSGraphTensor, _ d: MPSGraphRandomOpDescriptor, seed: Int?, _ name: String?) -> MPSGraphTensor {
    let d = d.copy() as! MPSGraphRandomOpDescriptor
    return add("random", [shape], name, needs: [0], types: [d.dataType], constant: false) { x, frame in let s = x[0].ints; if x[0].ghost || frame == nil { return [Value(ghost: s, d.dataType)] }; var p = Philox(seed: seed ?? Int.random(in: 0...Int.max)); return [d.numbers(s, &p)] }[0]
  }
  private var even: MPSGraphRandomOpDescriptor { MPSGraphRandomOpDescriptor(distribution: .uniform, dataType: .float32)! }
  open func randomPhiloxStateTensor(withSeed seed: Int, name: String?) -> MPSGraphTensor { constant(Value([7], .int32, ints: Philox(seed: seed).state)) }
  open func randomPhiloxStateTensor(withCounterLow low: Int, counterHigh high: Int, key: Int, name: String?) -> MPSGraphTensor { constant(Value([7], .int32, ints: Philox(low: low, high: high, key: key).state)) }
  open func randomTensor(withShape s: [NSNumber], descriptor d: MPSGraphRandomOpDescriptor, name: String?) -> MPSGraphTensor { random(list(s), d, seed: nil, name) }
  open func randomTensor(withShapeTensor s: MPSGraphTensor, descriptor d: MPSGraphRandomOpDescriptor, name: String?) -> MPSGraphTensor { random(s, d, seed: nil, name) }
  open func randomTensor(withShape s: [NSNumber], descriptor d: MPSGraphRandomOpDescriptor, seed: Int, name: String?) -> MPSGraphTensor { random(list(s), d, seed: seed, name) }
  open func randomTensor(withShapeTensor s: MPSGraphTensor, descriptor d: MPSGraphRandomOpDescriptor, seed: Int, name: String?) -> MPSGraphTensor { random(s, d, seed: seed, name) }
  open func randomTensor(withShape s: [NSNumber], descriptor d: MPSGraphRandomOpDescriptor, stateTensor: MPSGraphTensor, name: String?) -> [MPSGraphTensor] { random(list(s), d, stateTensor, name) }
  open func randomTensor(withShapeTensor s: MPSGraphTensor, descriptor d: MPSGraphRandomOpDescriptor, stateTensor: MPSGraphTensor, name: String?) -> [MPSGraphTensor] { random(s, d, stateTensor, name) }
  open func randomUniformTensor(withShape s: [NSNumber], name: String?) -> MPSGraphTensor { random(list(s), even, seed: nil, name) }
  open func randomUniformTensor(withShapeTensor s: MPSGraphTensor, name: String?) -> MPSGraphTensor { random(s, even, seed: nil, name) }
  open func randomUniformTensor(withShape s: [NSNumber], seed: Int, name: String?) -> MPSGraphTensor { random(list(s), even, seed: seed, name) }
  open func randomUniformTensor(withShapeTensor s: MPSGraphTensor, seed: Int, name: String?) -> MPSGraphTensor { random(s, even, seed: seed, name) }
  open func randomUniformTensor(withShape s: [NSNumber], stateTensor: MPSGraphTensor, name: String?) -> [MPSGraphTensor] { random(list(s), even, stateTensor, name) }
  open func randomUniformTensor(withShapeTensor s: MPSGraphTensor, stateTensor: MPSGraphTensor, name: String?) -> [MPSGraphTensor] { random(s, even, stateTensor, name) }
  /// `rate` is the share that stays, as on Apple's simulator
  open func dropout(_ t: MPSGraphTensor, rate: Double, name: String?) -> MPSGraphTensor { dropout(t, rate: constant(rate, dataType: .float32), name: name) }
  open func dropout(_ t: MPSGraphTensor, rate: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    let r = cast(rate, to: .float32, name: nil), keep = cast(lessThan(randomUniformTensor(withShapeTensor: shapeOf(t, name: nil), name: nil), r, name: nil), to: t.dataType, name: nil)
    return multiplication(multiplication(t, keep, name: nil), cast(reciprocal(with: r, name: nil), to: t.dataType, name: nil), name: name)
  }

  // MARK: Quantized numbers

  /// One number for each place along an axis, as a shape that broadcasts
  private func spread(_ v: Value, _ like: Value, _ axis: Int?) -> Value {
    if v.count == 1 { return v.reshaped([1]) }; if let axis { var s = like.shape.map { _ in 1 }; s[like.axis(axis)] = v.count; return v.reshaped(s) }
    // Blocks: each number stands for several neighbours.
    if v.ghost { return Value(ghost: like.shape, v.type) }; let extra = like.shape.count - v.shape.count, s = Array(repeating: 1, count: max(0, extra)) + v.shape
    return v.picked(like.shape, crossed(zip(like.shape, s).map { n, m in (0..<n).map { $0 / max(1, n / m) } }, s))
  }
  private func dequantized(_ t: MPSGraphTensor, _ scale: MPSGraphTensor, _ zero: MPSGraphTensor?, _ type: MPSDataType, _ axis: Int?, _ name: String?) -> MPSGraphTensor {
    one("dequantize", [t, scale] + (zero.map { [$0] } ?? []), name, type: type) { [unowned self] x in
      if x.contains(where: \.ghost) { return Value(ghost: x[0].shape, type) }; let v = x[0].cast(.float32), base = x.count > 2 ? pairwise(v, spread(x[2].cast(.float32), v, axis)) { $0 - $1 } : v; return pairwise(base, spread(x[1].cast(.float32), v, axis)) { $0 * $1 }.cast(type)
    }
  }
  private func quantized(_ t: MPSGraphTensor, _ scale: MPSGraphTensor, _ zero: MPSGraphTensor, _ type: MPSDataType, _ axis: Int?, _ name: String?) -> MPSGraphTensor {
    one("quantize", [t, scale, zero], name, type: type) { [unowned self] x in
      if x.contains(where: \.ghost) { return Value(ghost: x[0].shape, type) }; let v = x[0].cast(.float32), q = pairwise(pairwise(v, spread(x[1].cast(.float32), v, axis)) { ($0 / $1).rounded(.toNearestOrEven) }, spread(x[2].cast(.float32), v, axis)) { $0 + $1 }
      let low: Float = type.isSigned ? -Float(1 << (type.bits - 1)) : 0, high = Float(1 << (type.isSigned ? type.bits - 1 : type.bits)) - 1; return mapped(q) { min(max($0, low), high) }.cast(type)
    }
  }
  open func quantize(_ t: MPSGraphTensor, scale: Double, zeroPoint: Double, dataType: MPSDataType, name: String?) -> MPSGraphTensor { quantized(t, constant(scale, dataType: .float32), constant(zeroPoint, dataType: .float32), dataType, nil, name) }
  open func quantize(_ t: MPSGraphTensor, scaleTensor: MPSGraphTensor, zeroPoint: Double, dataType: MPSDataType, axis: Int, name: String?) -> MPSGraphTensor { quantized(t, scaleTensor, constant(zeroPoint, dataType: .float32), dataType, axis, name) }
  open func quantize(_ t: MPSGraphTensor, scaleTensor: MPSGraphTensor, zeroPointTensor: MPSGraphTensor, dataType: MPSDataType, axis: Int, name: String?) -> MPSGraphTensor { quantized(t, scaleTensor, zeroPointTensor, dataType, axis, name) }
  open func dequantize(_ t: MPSGraphTensor, scale: Double, zeroPoint: Double, dataType: MPSDataType, name: String?) -> MPSGraphTensor { dequantized(t, constant(scale, dataType: .float32), constant(zeroPoint, dataType: .float32), dataType, nil, name) }
  open func dequantize(_ t: MPSGraphTensor, scaleTensor: MPSGraphTensor, zeroPoint: Double, dataType: MPSDataType, axis: Int, name: String?) -> MPSGraphTensor { dequantized(t, scaleTensor, constant(zeroPoint, dataType: .float32), dataType, axis, name) }
  open func dequantize(_ t: MPSGraphTensor, scaleTensor: MPSGraphTensor, zeroPointTensor: MPSGraphTensor, dataType: MPSDataType, axis: Int, name: String?) -> MPSGraphTensor { dequantized(t, scaleTensor, zeroPointTensor, dataType, axis, name) }
  open func dequantize(_ t: MPSGraphTensor, scaleTensor: MPSGraphTensor, zeroPointTensor: MPSGraphTensor, dataType: MPSDataType, name: String?) -> MPSGraphTensor { dequantized(t, scaleTensor, zeroPointTensor, dataType, nil, name) }
  open func dequantize(_ t: MPSGraphTensor, scaleTensor: MPSGraphTensor, dataType: MPSDataType, name: String?) -> MPSGraphTensor { dequantized(t, scaleTensor, nil, dataType, nil, name) }
  /// Tables may differ between blocks of the tensor; `length` numbers come out for each index.
  private func looked(_ v: Value, _ table: Value, _ length: Int) -> Value {
    let to = v.shape + (length > 1 ? [length] : []); if v.ghost || table.ghost { return Value(ghost: to, table.type) }; let entries = table.shape[table.shape.count - (length > 1 ? 2 : 1)], many = table.count / max(1, entries * length)
    let which = many == 1 ? [Int](repeating: 0, count: v.count) : { let s = Array(table.shape.dropLast(length > 1 ? 2 : 1)); return spread(Value.places(s), v, nil).i }(), own = v.i
    return table.picked(to, own.indices.flatMap { k in (0..<length).map { (which[k] * entries + own[k]) * length + $0 } })
  }
  open func dequantize(_ t: MPSGraphTensor, LUTTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { one("dequantize", [t, LUTTensor], name, type: LUTTensor.dataType) { [unowned self] in looked($0[0], $0[1], 1) } }
  open func dequantize(_ t: MPSGraphTensor, LUTTensor: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor {
    one("dequantize", [t, LUTTensor], name, type: LUTTensor.dataType) { [unowned self] x in
      let n = x[1].shape.last!, a = x[0].axis(axis); var v = looked(x[0], x[1], n), s = x[0].shape; s[a] *= n; if n == 1 { return v.reshaped(s) }; var order = Array(x[0].shape.indices); order.insert(x[0].shape.count, at: a + 1); v = v.transposed(order); return v.reshaped(s)
    }
  }

  // MARK: Sparse numbers

  /// The zeros are filled in, so everything can work with it.
  open func sparseTensor(sparseTensorWithType type: MPSGraphSparseStorageType, tensors t: [MPSGraphTensor], shape: [NSNumber], dataType: MPSDataType, name: String?) -> MPSGraphTensor {
    let s = shape.map(\.intValue); return one("sparse", t, name, type: dataType) { x in
      if x.contains(where: \.ghost) { return Value(ghost: s, dataType) }; let a = x[1].ints, b = x[2].ints, w = s[s.count - 1]; var at = [Int]()
      switch type { case .COO: at = zip(a, b).map { $0 * w + $1 }; case .CSR: for r in 0..<b.count - 1 { for k in b[r]..<b[r + 1] { at.append(r * w + a[k]) } }; case .CSC: for c in 0..<b.count - 1 { for k in b[c]..<b[c + 1] { at.append(a[k] * w + c) } } }
      return x[0].cast(dataType).gathered(at: at, in: s)
    }
  }
  open func sparseTensor(sparseTensorWithDescriptor d: MPSGraphCreateSparseOpDescriptor, tensors: [MPSGraphTensor], shape: [NSNumber], name: String?) -> MPSGraphTensor { sparseTensor(sparseTensorWithType: d.sparseStorageType, tensors: tensors, shape: shape, dataType: d.dataType, name: name) }

  // MARK: Boxes

  /// Which boxes stay, best first: [boxes, 3] with batch, class and box
  private func suppress(_ x: [Value], _ overlap: Float, _ least: Float, _ perClass: Bool, _ mode: MPSGraphNonMaximumSuppressionCoordinateMode) -> Value {
    let boxes = x[0].floats, scores = x[1].floats, (n, b, k) = (x[1].shape[0], x[1].shape[1], x[1].shape[2]); var out = [Int]()
    func box(_ p: Int) -> (Float, Float, Float, Float) {
      let (a, c, d, e) = (boxes[p * 4], boxes[p * 4 + 1], boxes[p * 4 + 2], boxes[p * 4 + 3])
      switch mode { case .cornersWidthFirst: return (c, a, e, d); case .centersHeightFirst: return (a - d / 2, c - e / 2, a + d / 2, c + e / 2); case .centersWidthFirst: return (c - e / 2, a - d / 2, c + e / 2, a + d / 2); default: return (a, c, d, e) }
    }
    func shared(_ p: Int, _ q: Int) -> Float { let a = box(p), c = box(q), h = min(a.2, c.2) - max(a.0, c.0), w = min(a.3, c.3) - max(a.1, c.1); if h <= 0 || w <= 0 { return 0 }; return h * w / ((a.2 - a.0) * (a.3 - a.1) + (c.2 - c.0) * (c.3 - c.1) - h * w) }
    for m in 0..<n {
      let all = (0..<b * k).filter { scores[m * b * k + $0] > least }.sorted { let p = scores[m * b * k + $0], q = scores[m * b * k + $1]; return p == q ? $0 < $1 : p > q }; var kept = [(Int, Int)]()
      for c in all { let i = c / k, kind = x.count > 2 ? x[2].ints[m * b + i] : c % k; if !kept.contains(where: { (!perClass || $0.1 == kind) && shared(m * b + $0.0, m * b + i) > overlap }) { kept.append((i, kind)); out += [m, kind, i] } }
    }
    return Value([out.count / 3, 3], .int32, ints: out)
  }
  open func nonMaximumSuppression(withBoxesTensor boxes: MPSGraphTensor, scoresTensor: MPSGraphTensor, iouThreshold: Float, scoreThreshold: Float, perClassSuppression: Bool, coordinateMode: MPSGraphNonMaximumSuppressionCoordinateMode, name: String?) -> MPSGraphTensor { one("nonMaximumSuppression", [boxes, scoresTensor], name, needs: [0, 1], type: .int32) { [unowned self] in suppress($0, iouThreshold, scoreThreshold, perClassSuppression, coordinateMode) } }
  open func nonMaximumSuppression(withBoxesTensor boxes: MPSGraphTensor, scoresTensor: MPSGraphTensor, classIndicesTensor: MPSGraphTensor, iouThreshold: Float, scoreThreshold: Float, perClassSuppression: Bool, coordinateMode: MPSGraphNonMaximumSuppressionCoordinateMode, name: String?) -> MPSGraphTensor { one("nonMaximumSuppression", [boxes, scoresTensor, classIndicesTensor], name, needs: [0, 1, 2], type: .int32) { [unowned self] in suppress($0, iouThreshold, scoreThreshold, perClassSuppression, coordinateMode) } }
}
