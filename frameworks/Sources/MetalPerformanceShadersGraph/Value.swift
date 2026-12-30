import Dispatch
import Foundation
import MetalPerformanceShaders

extension MPSDataType {
  var isFloat: Bool { rawValue & 0x1000_0000 != 0 }
  var isComplex: Bool { self == .complexFloat32 || self == .complexFloat16 }
  var isSigned: Bool { rawValue & 0x2000_0000 != 0 }
  var bits: Int { Int(rawValue & 0xffff) }
  /// What the parts of a complex number are, and the other way around
  var part: MPSDataType { self == .complexFloat32 ? .float32 : self == .complexFloat16 ? .float16 : self }
  var paired: MPSDataType { self == .float16 ? .complexFloat16 : self == .float32 ? .complexFloat32 : self }
}

/// Numbers in a shape, the first dimension the slowest. Floats of all sizes are Float here, whole numbers and truths Int, complex numbers two Floats.
/// A ghost has a shape and a type but no numbers: operations on ghosts tell what comes out, before there is anything to work on.
struct Value: @unchecked Sendable {
  var shape: [Int], type: MPSDataType, f: [Float] = [], i: [Int] = [], ghost = false
  var count: Int { shape.product }
  init(ghost shape: [Int], _ t: MPSDataType) { self.shape = shape; type = t; ghost = true }
  init(_ shape: [Int], _ t: MPSDataType, floats: [Float]) { self.shape = shape; type = t; f = floats }
  init(_ shape: [Int], _ t: MPSDataType, ints: [Int]) { self.shape = shape; type = t; i = t.bits >= 64 || t == .int32 && ints.allSatisfy { Int(Int32(truncatingIfNeeded: $0)) == $0 } ? ints : ints.map { wrapped($0, t) } }
  /// One number everywhere
  init(_ v: Double, _ shape: [Int] = [1], _ t: MPSDataType) {
    self.shape = shape; type = t; let n = shape.product
    if t.isComplex { f = (0..<n * 2).map { $0 & 1 == 0 ? Float(v) : 0 } } else if t.isFloat { f = .init(repeating: Float(v), count: n) } else { i = .init(repeating: wrapped(Int(v), t), count: n) }
  }
  var floats: [Float] { type.isFloat ? f : i.map { Float($0) } }
  var ints: [Int] { type.isFloat ? f.map { whole($0) } : i }
  func reshaped(_ s: [Int]) -> Value { var v = self; v.shape = s; return v }
  func axis(_ a: Int) -> Int { a < 0 ? a + shape.count : a }
  func cast(_ t: MPSDataType) -> Value {
    if t == type { return self }; if ghost { return Value(ghost: shape, t) }
    if t.isComplex { if type.isComplex { return Value(shape, t, floats: f) }; let v = floats; return Value(shape, t, floats: v.flatMap { [$0, 0] }) }
    if type.isComplex { return Value(shape, .float32, floats: stride(from: 0, to: f.count, by: 2).map { f[$0] }).cast(t) }
    if t == .bool { return Value(shape, t, ints: type.isFloat ? f.map { $0 != 0 ? 1 : 0 } : i.map { $0 != 0 ? 1 : 0 }) }
    if t == .float16, type.isFloat { return Value(shape, t, floats: rounded16(f)) }
    return t.isFloat ? Value(shape, t, floats: floats) : Value(shape, t, ints: ints)
  }
}
/// Toward zero, and never a crash
func whole(_ v: Float) -> Int { v.isNaN ? 0 : v >= 9.2e18 ? .max : v <= -9.2e18 ? .min : Int(v) }
func wrapped(_ v: Int, _ t: MPSDataType) -> Int {
  if t == .bool { return v != 0 ? 1 : 0 }
  let n = t.bits; if n >= 64 || n == 0 { return v }
  let low = v & (1 << n - 1); return t.isSigned && low >> (n - 1) != 0 ? low - 1 << n : low
}
private func rounded16(_ v: [Float]) -> [Float] {
  v.map { x in
    let a = abs(x); if a >= 65520 { return x.sign == .minus ? -.infinity : .infinity }; if a.isNaN || a == 0 { return x }
    let step: Float = a < 0x1p-14 ? 0x1p-24 : Float(sign: .plus, exponent: Int(a.exponent) - 10, significand: 1); return (x / step).rounded(.toNearestOrEven) * step
  }
}
extension [Int] {
  var product: Int { reduce(1, *) }
  /// How far apart neighbours are along each dimension
  var steps: [Int] { var s = [Int](repeating: 1, count: count); for i in indices.dropLast().reversed() { s[i] = s[i + 1] * self[i + 1] }; return s }
}

/// Shares out work among the processors if there is enough of it. `cost` is about how many simple steps one round takes.
func each(_ n: Int, _ cost: Int, _ work: (Int) -> Void) {
  if n < 2 || n * cost < 60_000 { for k in 0..<n { work(k) }; return }
  let parts = Swift.min(n, 32); withoutActuallyEscaping(work) { work in DispatchQueue.concurrentPerform(iterations: parts) { p in for k in n * p / parts..<n * (p + 1) / parts { work(k) } } }
}
/// A list filled in place
func made<E>(_ n: Int, _ fill: (UnsafeMutablePointer<E>) -> Void) -> [E] { n == 0 ? [] : Array(unsafeUninitializedCapacity: n) { p, k in fill(p.baseAddress!); k = n } }

// MARK: Moving numbers around

extension Value {
  /// Reads with other steps: what transposing, cutting, turning around and repeating all come down to
  func strided(_ to: [Int], from: Int, steps: [Int]) -> Value {
    if ghost { return Value(ghost: to, type) }
    func go<E>(_ v: [E]) -> [E] {
      let n = to.product; if n == 0 { return [] }
      let row = to.last ?? 1, step = steps.last ?? 1, outer = n / row
      // Turning dimensions around: small squares of the last one and of the one that lies side by side in memory
      if step > 1, n > 4096, let u = to.indices.dropLast().first(where: { steps[$0] == 1 && to[$0] > 1 }) {
        let own = to.steps, rest = to.indices.dropLast().filter { $0 != u }, across = to[u], line = own[u], squares = (across + 15) / 16, all = n / row / across
        return v.withUnsafeBufferPointer { v in made(n) { out in
          each(all * squares, row * 16) { k in
            var q = out, p = v.baseAddress! + from, left = k / squares; for d in rest.reversed() { let i = left % to[d]; left /= to[d]; q += i * own[d]; p += i * steps[d] }
            let first = k % squares * 16, last = Swift.min(across, first + 16); var x = 0
            while x < row {
              let end = Swift.min(row, x + 16)
              for c in first..<last { let q = q + c * line, p = p + c; for i in x..<end { (q + i).initialize(to: p[i * step]) } }
              x = end
            }
          }
        } }
      }
      return v.withUnsafeBufferPointer { v in made(n) { out in
        let parts = outer * row < 60_000 ? 1 : Swift.min(outer, 32)
        each(parts, 100_000) { part in
          let first = outer * part / parts, last = outer * (part + 1) / parts; var at = from, place = [Int](repeating: 0, count: to.count), rest = first
          for d in to.indices.dropLast().reversed() { place[d] = rest % to[d]; rest /= to[d]; at += place[d] * steps[d] }
          for k in first..<last {
            let q = out + k * row, p = v.baseAddress! + at
            if step == 1 { q.initialize(from: p, count: row) } else if step == 0 { q.initialize(repeating: p[0], count: row) } else { for x in 0..<row { (q + x).initialize(to: p[x * step]) } }
            var d = to.count - 2; while d >= 0 { place[d] += 1; at += steps[d]; if place[d] < to[d] { break }; at -= steps[d] * to[d]; place[d] = 0; d -= 1 }
          }
        }
      } }
    }
    if type.isComplex { return pairs { Value.unpaired(go($0)) }.with(to) }
    return type.isFloat ? Value(to, type, floats: go(f)) : with(to, ints: go(i))
  }
  /// Picks numbers by their places; where the place is negative stands `other`.
  func picked(_ to: [Int], _ places: @autoclosure () -> [Int], other: Double = 0) -> Value {
    if ghost { return Value(ghost: to, type) }; let at = places()
    if type.isComplex { return pairs { v in Value.unpaired(at.map { $0 < 0 ? SIMD2(Float(other), 0) : v[$0] }) }.with(to) }
    if type.isFloat { let o = Float(other); return Value(to, type, floats: f.withUnsafeBufferPointer { f in at.map { $0 < 0 ? o : f[$0] } }) }
    return with(to, ints: i.withUnsafeBufferPointer { i in at.map { $0 < 0 ? Int(other) : i[$0] } })
  }
  private func with(_ s: [Int], ints: [Int]? = nil) -> Value { var v = self; v.shape = s; if let ints { v.i = ints }; return v }
  private func pairs(_ go: ([SIMD2<Float>]) -> [Float]) -> Value { var v = self; v.f = go(stride(from: 0, to: f.count, by: 2).map { SIMD2(f[$0], f[$0 + 1]) }); return v }
  private static func unpaired(_ v: [SIMD2<Float>]) -> [Float] { v.flatMap { [$0.x, $0.y] } }

  func broadcast(_ to: [Int]) -> Value {
    if to == shape { return self }
    let own = shape.steps, extra = to.count - shape.count
    return strided(to, from: 0, steps: to.indices.map { $0 < extra || shape[$0 - extra] == 1 ? 0 : own[$0 - extra] })
  }
  func transposed(_ p: [Int]) -> Value { p == Array(p.indices) ? self : strided(p.map { shape[$0] }, from: 0, steps: p.map { shape.steps[$0] }) }
  func reversed(_ axes: [Int]) -> Value {
    var s = shape.steps, from = 0; for a in Set(axes.map(axis)) { from += (shape[a] - 1) * s[a]; s[a] = -s[a] }; return strided(shape, from: from, steps: s)
  }
  /// From start to before the end, in steps
  func cut(_ start: [Int], _ size: [Int], _ step: [Int]) -> Value { let s = shape.steps; return strided(size, from: size.contains(0) ? 0 : zip(start, s).map(*).reduce(0, +), steps: zip(step, s).map(*)) }
  static func joined(_ v: [Value], _ axis: Int) -> Value {
    let first = v[0], a = first.axis(axis); var to = first.shape; to[a] = v.reduce(0) { $0 + $1.shape[a] }
    let type = first.type; if v.contains(where: \.ghost) { return Value(ghost: to, type) }
    let outer = to[..<a].reduce(1, *), wide = type.isComplex ? 2 : 1, sizes = v.map { $0.shape[a...].reduce(1, *) * wide }
    if type.isFloat { var out = [Float](); out.reserveCapacity(to.product * wide); for o in 0..<outer { for (x, n) in zip(v, sizes) { out += x.f[o * n..<(o + 1) * n] } }; return Value(to, type, floats: out) }
    var out = [Int](); out.reserveCapacity(to.product); for o in 0..<outer { for (x, n) in zip(v, sizes) { out += x.i[o * n..<(o + 1) * n] } }; return Value(to, type, ints: out)
  }
  /// Every line along an axis: where it starts, how far its numbers are apart, and how many there are
  func lines(_ a: Int) -> (starts: [Int], step: Int, n: Int) {
    let step = shape.steps[a], n = shape[a], outer = shape[..<a].reduce(1, *)
    return ((0..<outer).flatMap { o in (0..<step).map { o * step * n + $0 } }, step, n)
  }
}

// MARK: Two at a time, one at a time, all together

func common(_ a: [Int], _ b: [Int]) -> [Int] {
  let n = max(a.count, b.count); func full(_ s: [Int]) -> [Int] { Array(repeating: 1, count: n - s.count) + s }
  return zip(full(a), full(b)).map { x, y in
    // A length that stands for an unknown one gives way to a known one.
    if x != y, y != 1, MPSGraph.unknown.contains(x) { return y }; if x != y, x != 1, MPSGraph.unknown.contains(y) { return x }
    precondition(x == y || x == 1 || y == 1, "MPSGraph: shapes \(a) and \(b) don't fit together"); return x == 1 ? y : x
  }
}
/// The type that both sides are worked out in. Mixed sides don't occur in graphs that Apple accepts.
private func shared(_ a: Value, _ b: Value) -> MPSDataType { a.type.isComplex ? a.type : b.type.isComplex ? b.type : a.type.isFloat ? a.type : b.type.isFloat ? b.type : a.type }

@inline(__always) func pairwise(_ a: Value, _ b: Value, to t: MPSDataType? = nil, _ f: (Float, Float) -> Float, _ i: ((Int, Int) -> Int)? = nil) -> Value {
  let type = shared(a, b), s = common(a.shape, b.shape), out = t ?? type; if a.ghost || b.ghost { return Value(ghost: s, out) }
  if type.isFloat || i == nil {
    let r: [Float] = through(a.cast(type.isFloat ? type : .float32), b.cast(type.isFloat ? type : .float32), s, \.f, f); return out.isFloat ? Value(s, out, floats: r) : Value(s, out, ints: r.map { whole($0) })
  }
  let r: [Int] = through(a, b, s, \.i, i!); return out.isFloat ? Value(s, out, floats: r.map { Float($0) }) : Value(s, out, ints: r)
}
@inline(__always) private func through<E>(_ a: Value, _ b: Value, _ s: [Int], _ list: KeyPath<Value, [E]>, _ f: (E, E) -> E) -> [E] {
  let n = s.product
  let one = b.count == 1 && n != 1, first = a.count == 1 && n != 1, x = one || first || a.shape == s || a.count == n ? a : a.broadcast(s), y = one || first || b.shape == s || b.count == n ? b : b.broadcast(s)
  let p = first ? a[keyPath: list] : (a.count == n ? a : x.broadcast(s))[keyPath: list], q = one ? b[keyPath: list] : (b.count == n ? b : y.broadcast(s))[keyPath: list]
  return p.withUnsafeBufferPointer { p in q.withUnsafeBufferPointer { q in made(n) { out in
    let block = 4096; each((n + block - 1) / block, block) { k in
      let from = k * block, to = Swift.min(n, from + block)
      if one { let c = q[0]; for j in from..<to { out[j] = f(p[j], c) } } else if first { let c = p[0]; for j in from..<to { out[j] = f(c, q[j]) } } else { for j in from..<to { out[j] = f(p[j], q[j]) } }
    }
  } } }
}
/// The commonest of these in one go, without a call for each number
enum Quick: Int { case add, subtract, multiply, divide }
func quickly(_ q: Quick, _ a: Value, _ b: Value) -> Value? {
  guard !a.ghost, !b.ghost, a.type.isFloat, a.type == b.type, !a.type.isComplex else { return nil }
  let s = common(a.shape, b.shape), n = s.product, one = b.count == 1 && n != 1 ? 2 : a.count == 1 && n != 1 ? 1 : 0, x = one == 1 || a.count == n ? a.f : a.broadcast(s).f, y = one == 2 || b.count == n ? b.f : b.broadcast(s).f
  let r: [Float] = x.withUnsafeBufferPointer { x in y.withUnsafeBufferPointer { y in made(n) { out in
    let block = 16384; each((n + block - 1) / block, block / 4) { k in let from = k * block; _simPairs(out + from, x.baseAddress! + (one == 1 ? 0 : from), y.baseAddress! + (one == 2 ? 0 : from), q.rawValue, one, Swift.min(n - from, block)) }
  } } }
  return Value(s, a.type, floats: r)
}
@inline(__always) func mapped(_ a: Value, to t: MPSDataType? = nil, _ f: (Float) -> Float, _ i: ((Int) -> Int)? = nil) -> Value {
  let out = t ?? a.type; if a.ghost { return Value(ghost: a.shape, out) }
  if !a.type.isFloat, let i { return Value(a.shape, out, ints: a.i.map(i)) }
  let from = a.floats, n = from.count, block = 2048
  let r: [Float] = from.withUnsafeBufferPointer { p in made(n) { o in each((n + block - 1) / block, block * 4) { k in for j in k * block..<Swift.min(n, (k + 1) * block) { o[j] = f(p[j]) } } } }
  return out.isFloat ? Value(a.shape, out, floats: r) : Value(a.shape, out, ints: r.map { whole($0) })
}

extension Value {
  /// Folds the given dimensions into one number each; they stay, one long.
  @inline(__always) func folded(_ axes: [Int]?, _ start: Float, _ f: (Float, Float) -> Float, _ startInt: Int, _ i: (Int, Int) -> Int) -> Value {
    let gone = Set(axes?.map(axis) ?? Array(shape.indices)), to = shape.enumerated().map { gone.contains($0.offset) ? 1 : $0.element }
    if ghost { return Value(ghost: to, type) }
    return type.isFloat ? Value(to, type, floats: fold(self.f, gone, to, start, f)) : Value(to, type, ints: fold(self.i, gone, to, startInt, i))
  }
  @inline(__always) private func fold<E>(_ v: [E], _ gone: Set<Int>, _ to: [Int], _ start: E, _ f: (E, E) -> E) -> [E] {
    var out = [E](repeating: start, count: to.product); if v.isEmpty { return out }
    let own = to.steps, steps = shape.indices.map { gone.contains($0) ? 0 : own[$0] }, row = shape.last ?? 1, inside = steps.last ?? 0; var place = [Int](repeating: 0, count: shape.count), at = 0
    v.withUnsafeBufferPointer { v in out.withUnsafeMutableBufferPointer { out in
      for k in 0..<v.count / row {
        let p = v.baseAddress! + k * row
        if inside == 0 { var r = out[at]; for x in 0..<row { r = f(r, p[x]) }; out[at] = r } else { let q = out.baseAddress! + at; for x in 0..<row { q[x] = f(q[x], p[x]) } }
        var d = shape.count - 2; while d >= 0 { place[d] += 1; at += steps[d]; if place[d] < shape[d] { break }; at -= steps[d] * shape[d]; place[d] = 0; d -= 1 }
      }
    } }
    return out
  }
  func sum(_ axes: [Int]?) -> Value {
    if type.isComplex, !ghost { let v = reshaped(shape + [2]).retyped(type.part), r = v.sum(axes?.map(axis) ?? Array(shape.indices)); return Value(Array(r.shape.dropLast()), type, floats: r.f) }
    return folded(axes, 0, { $0 + $1 }, 0, &+)
  }
  /// Undoes broadcasting: adds up along whatever `like` has only one of
  func summed(like: [Int]) -> Value {
    if shape == like { return self }
    let extra = shape.count - like.count, axes = shape.indices.filter { $0 < extra || like[$0 - extra] == 1 && shape[$0] != 1 }; return (axes.isEmpty ? self : sum(axes)).reshaped(like)
  }
  func retyped(_ t: MPSDataType) -> Value { var v = self; v.type = t; return v }
}

// MARK: Products of matrices

/// y += a * x, for four a at a time
@inline(__always) func addRows(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ step: Int, _ a: UnsafePointer<Float>, _ aStep: Int, _ rows: Int, _ n: Int) { _simAddRows(y, x, step, a, aStep, rows, n) }
func matrixProduct(_ a: Value, _ b: Value) -> Value {
  let a = a.shape.count == 1 ? a.reshaped([1] + a.shape) : a, b = b.shape.count == 1 ? b.reshaped(b.shape + [1]) : b, r = a.shape.count, q = b.shape.count
  let n = a.shape[r - 2], m = a.shape[r - 1], p = b.shape[q - 1], outer = common(Array(a.shape.dropLast(2)), Array(b.shape.dropLast(2))), to = outer + [n, p]
  if a.ghost || b.ghost { return Value(ghost: to, a.type) }
  precondition(b.shape[q - 2] == m, "MPSGraph: matrices of \(a.shape) and \(b.shape) can't be multiplied")
  if a.type.isComplex {
    let (ar, ai, br, bi) = (a.component(0), a.component(1), b.component(0), b.component(1))
    func less(_ x: Value, _ y: Value) -> Value { pairwise(x, y) { $0 - $1 } }; func more(_ x: Value, _ y: Value) -> Value { pairwise(x, y) { $0 + $1 } }
    return Value.complex(less(matrixProduct(ar, br), matrixProduct(ai, bi)), more(matrixProduct(ar, bi), matrixProduct(ai, br)))
  }
  let x = a.broadcast(outer + [n, m]).floats, y = b.broadcast(outer + [m, p]).floats, batches = outer.product
  let out: [Float] = x.withUnsafeBufferPointer { x in y.withUnsafeBufferPointer { y in made(to.product) { o in
    o.initialize(repeating: 0, count: to.product); if m == 0 { return }
    each(batches * n, m * p / 4) { row in
      let batch = row / n, at = o + row * p, left = x.baseAddress! + row * m, right = y.baseAddress! + batch * m * p; var k = 0
      while k < m { let some = Swift.min(64, m - k); addRows(at, right + k * p, p, left + k, 1, some, p); k += some }
    }
  } } }
  return a.type.isFloat ? Value(to, a.type, floats: out) : Value(to, a.type, ints: out.map { whole($0) })
}
extension Value {
  func component(_ k: Int) -> Value { ghost ? Value(ghost: shape, type.part) : type.isComplex ? Value(shape, type.part, floats: stride(from: k, to: f.count, by: 2).map { f[$0] }) : k == 0 ? self : Value(0, shape, type) }
  static func complex(_ r: Value, _ i: Value) -> Value {
    let s = common(r.shape, i.shape); if r.ghost || i.ghost { return Value(ghost: s, r.type.paired) }
    let a = r.broadcast(s).floats, b = i.broadcast(s).floats; return Value(s, r.type.paired, floats: a.indices.flatMap { [a[$0], b[$0]] })
  }
}
