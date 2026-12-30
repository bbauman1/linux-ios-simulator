import Foundation

public typealias __CLPK_integer = Int32
public typealias __CLPK_real = Float
public typealias __CLPK_doublereal = Double
public typealias __LAPACK_int = Int32
public struct CBLAS_ORDER: RawRepresentable, Equatable, Sendable { public var rawValue: UInt32; public init(_ rawValue: UInt32) { self.rawValue = rawValue }; public init(rawValue: UInt32) { self.rawValue = rawValue } }
public struct CBLAS_TRANSPOSE: RawRepresentable, Equatable, Sendable { public var rawValue: UInt32; public init(_ rawValue: UInt32) { self.rawValue = rawValue }; public init(rawValue: UInt32) { self.rawValue = rawValue } }
public struct CBLAS_UPLO: RawRepresentable, Equatable, Sendable { public var rawValue: UInt32; public init(_ rawValue: UInt32) { self.rawValue = rawValue }; public init(rawValue: UInt32) { self.rawValue = rawValue } }
public struct CBLAS_DIAG: RawRepresentable, Equatable, Sendable { public var rawValue: UInt32; public init(_ rawValue: UInt32) { self.rawValue = rawValue }; public init(rawValue: UInt32) { self.rawValue = rawValue } }
public struct CBLAS_SIDE: RawRepresentable, Equatable, Sendable { public var rawValue: UInt32; public init(_ rawValue: UInt32) { self.rawValue = rawValue }; public init(rawValue: UInt32) { self.rawValue = rawValue } }
public let CblasRowMajor = CBLAS_ORDER(101), CblasColMajor = CBLAS_ORDER(102), CblasNoTrans = CBLAS_TRANSPOSE(111), CblasTrans = CBLAS_TRANSPOSE(112), CblasConjTrans = CBLAS_TRANSPOSE(113), AtlasConj = CBLAS_TRANSPOSE(114)
public let CblasUpper = CBLAS_UPLO(121), CblasLower = CBLAS_UPLO(122), CblasNonUnit = CBLAS_DIAG(131), CblasUnit = CBLAS_DIAG(132), CblasLeft = CBLAS_SIDE(141), CblasRight = CBLAS_SIDE(142)

/// With a negative stride, a vector starts at its far end.
func from<T>(_ x: UnsafePointer<T>, _ n: Int32, _ step: Int32) -> (UnsafePointer<T>, Int) { (step < 0 ? x + Int(1 - n) * Int(step) : x, Int(step)) }
func from<T>(_ x: UnsafeMutablePointer<T>, _ n: Int32, _ step: Int32) -> (UnsafeMutablePointer<T>, Int) { (step < 0 ? x + Int(1 - n) * Int(step) : x, Int(step)) }
/// How far apart rows and columns are
func steps(_ order: CBLAS_ORDER, _ ld: Int32, _ flip: Bool) -> (Int, Int) { (order == CblasRowMajor) != flip ? (Int(ld), 1) : (1, Int(ld)) }
func letter(_ c: UnsafeMutablePointer<CChar>, _ wanted: Character) -> Bool { Character(UnicodeScalar(UInt8(bitPattern: c.pointee))).uppercased() == String(wanted) }
/// Both halves of a symmetric matrix of which one is given
func whole<T: BinaryFloatingPoint>(_ order: CBLAS_ORDER, _ uplo: CBLAS_UPLO, _ n: Int32, _ a: UnsafePointer<T>, _ lda: Int32) -> [T] {
  let N = Int(n), (down, right) = steps(order, lda, false); var out = [T](repeating: 0, count: N * N)
  for i in 0..<N { for j in i..<N { let one = uplo == CblasUpper ? a[i * down + j * right] : a[j * down + i * right]; out[i * N + j] = one; out[j * N + i] = one } }; return out
}
// No @_specialize here: with a closure among the arguments, the compiler built for Objective-C (../../../compiler) stops at an assertion. The callers in this module get their own copies anyway.
func triangle<T: BinaryFloatingPoint>(_ order: CBLAS_ORDER, _ uplo: CBLAS_UPLO, _ trans: CBLAS_TRANSPOSE, _ diag: CBLAS_DIAG, _ a: UnsafePointer<T>, _ lda: Int32, _ n: Int, solve: Bool, _ x: (Int) -> UnsafeMutablePointer<T>) {
  let flip = trans != CblasNoTrans, (down, right) = steps(order, lda, flip), upper = (uplo == CblasUpper) != flip, unit = diag == CblasUnit
  // Upwards when each element depends on those after it
  for step in 0..<n {
    let i = upper == solve ? n - 1 - step : step; var sum = x(i).pointee
    if !solve, !unit { sum *= a[i * down + i * right] }
    for j in upper ? i + 1..<n : 0..<i { let one = a[i * down + j * right] * x(j).pointee; if solve { sum -= one } else { sum += one } }
    if solve, !unit { sum /= a[i * down + i * right] }
    x(i).pointee = sum
  }
}
@_specialize(where T == Float) @_specialize(where T == Double)
func sides<T: BinaryFloatingPoint>(_ order: CBLAS_ORDER, _ side: CBLAS_SIDE, _ uplo: CBLAS_UPLO, _ trans: CBLAS_TRANSPOSE, _ diag: CBLAS_DIAG, _ m: Int32, _ n: Int32, _ k: T, _ a: UnsafePointer<T>, _ lda: Int32, _ b: UnsafeMutablePointer<T>, _ ldb: Int32, solve: Bool) {
  let (down, right) = steps(order, ldb, false); for i in 0..<Int(m) { for j in 0..<Int(n) { b[i * down + j * right] *= k } }
  if side == CblasLeft { for j in 0..<Int(n) { triangle(order, uplo, trans, diag, a, lda, Int(m), solve: solve) { b + $0 * down + j * right } } }
  // From the right, it is the transposed matrix on every row.
  else { for i in 0..<Int(m) { triangle(order, uplo, trans == CblasNoTrans ? CblasTrans : CblasNoTrans, diag, a, lda, Int(n), solve: solve) { b + i * down + $0 * right } } }
}
/// Gauss with pivots, in place
@_specialize(where T == Float) @_specialize(where T == Double)
func factor<T: BinaryFloatingPoint>(_ m: Int, _ n: Int, _ a: UnsafeMutablePointer<T>, _ ld: Int, _ pivots: UnsafeMutablePointer<Int32>) -> Int32 {
  var info: Int32 = 0
  for k in 0..<min(m, n) {
    var best = k; for r in k..<m where abs(a[k * ld + r]) > abs(a[k * ld + best]) { best = r }
    pivots[k] = Int32(best + 1); if a[k * ld + best] == 0 { if info == 0 { info = Int32(k + 1) }; continue }
    if best != k { for c in 0..<n { let t = a[c * ld + k]; a[c * ld + k] = a[c * ld + best]; a[c * ld + best] = t } }
    let by = 1 / a[k * ld + k]; for r in k + 1..<max(m, k + 1) { a[k * ld + r] *= by }
    for c in k + 1..<max(n, k + 1) { let one = a[c * ld + k]; if one != 0 { let to = a + c * ld, from = a + k * ld; for r in k + 1..<max(m, k + 1) { to[r] -= one * from[r] } } }
  }
  return info
}
/// Cholesky. `step` leads down and right in the lower triangle, or the other way around in the upper one.
func root<T: BinaryFloatingPoint>(_ n: Int, _ a: UnsafeMutablePointer<T>, _ step: (Int, Int)) -> Int32 {
  func at(_ r: Int, _ c: Int) -> Int { r * step.0 + c * step.1 }
  for j in 0..<n {
    var sum = a[at(j, j)]; for k in 0..<j { sum -= a[at(j, k)] * a[at(j, k)] }; guard sum > 0 else { return Int32(j + 1) }; let d = sum.squareRoot(); a[at(j, j)] = d
    for i in j + 1..<max(n, j + 1) { var sum = a[at(i, j)]; for k in 0..<j { sum -= a[at(i, k)] * a[at(j, k)] }; a[at(i, j)] = sum / d }
  }
  return 0
}
/// Least squares by Householder's reflections, in double precision
func squares<T: BinaryFloatingPoint>(_ m: Int, _ n: Int, _ many: Int, _ a: UnsafeMutablePointer<T>, _ lda: Int, _ b: UnsafeMutablePointer<T>, _ ldb: Int, flip: Bool) -> Int32 {
  let rows = flip ? n : m, columns = flip ? m : n, tall = rows >= columns, p = max(rows, columns), q = min(rows, columns)
  // The matrix, or its transpose if it is wide, column by column
  var x = [Double](repeating: 0, count: p * q); for r in 0..<rows { for c in 0..<columns { x[tall ? c * p + r : r * p + c] = Double(flip ? a[r * lda + c] : a[c * lda + r]) } }
  var diagonal = [Double](repeating: 0, count: q)
  for k in 0..<q {
    var size = 0.0; for r in k..<p { size += x[k * p + r] * x[k * p + r] }; size = size.squareRoot(); if size == 0 { return Int32(k + 1) }
    if x[k * p + k] > 0 { size = -size }; diagonal[k] = size; x[k * p + k] -= size; var length = 0.0; for r in k..<p { length += x[k * p + r] * x[k * p + r] }
    for c in k + 1..<max(q, k + 1) { var sum = 0.0; for r in k..<p { sum += x[k * p + r] * x[c * p + r] }; sum *= 2 / length; for r in k..<p { x[c * p + r] -= sum * x[k * p + r] } }
    for r in k..<p { x[k * p + r] /= (length / 2).squareRoot() }
  }
  let largest = diagonal.map(abs).max() ?? 0; for k in 0..<q where abs(diagonal[k]) <= largest * 1e-14 { return Int32(k + 1) }
  for one in 0..<many {
    var y = (0..<p).map { $0 < rows ? Double(b[one * ldb + $0]) : 0 }
    func reflect(_ k: Int) { var sum = 0.0; for r in k..<p { sum += x[k * p + r] * y[r] }; for r in k..<p { y[r] -= sum * x[k * p + r] } }
    if tall { for k in 0..<q { reflect(k) }; for k in (0..<q).reversed() { for c in k + 1..<max(q, k + 1) { y[k] -= x[c * p + k] * y[c] }; y[k] /= diagonal[k] } }
    else { for k in 0..<q { for c in 0..<k { y[k] -= x[k * p + c] * y[c] }; y[k] /= diagonal[k] }; for k in q..<p { y[k] = 0 }; for k in (0..<q).reversed() { reflect(k) } }
    for r in 0..<p { b[one * ldb + r] = T(y[r]) }
  }
  return 0
}
/// Jacobi's method: turns pairs of rows and columns until nothing is left beside the diagonal.
func symmetric<T: BinaryFloatingPoint>(_ n: Int, _ a: UnsafeMutablePointer<T>, _ ld: Int, upper: Bool, _ values: UnsafeMutablePointer<T>, vectors: Bool) {
  var x = [Double](repeating: 0, count: n * n), v = x; for i in 0..<n { v[i * n + i] = 1; for j in i..<n { let one = Double(upper ? a[j * ld + i] : a[i * ld + j]); x[i * n + j] = one; x[j * n + i] = one } }
  let all = x.reduce(0) { $0 + $1 * $1 }
  for _ in 0..<60 {
    var rest = 0.0; for i in 0..<n { for j in i + 1..<max(n, i + 1) { rest += x[i * n + j] * x[i * n + j] } }; if rest <= all * 1e-32 { break }
    for p in 0..<n { for q in p + 1..<max(n, p + 1) where x[p * n + q] != 0 {
      let theta = (x[q * n + q] - x[p * n + p]) / (2 * x[p * n + q]), t = (theta < 0 ? -1 : 1) / (abs(theta) + (theta * theta + 1).squareRoot()), c = 1 / (t * t + 1).squareRoot(), s = t * c
      for k in 0..<n { let g = x[k * n + p], h = x[k * n + q]; x[k * n + p] = c * g - s * h; x[k * n + q] = s * g + c * h }
      for k in 0..<n { let g = x[p * n + k], h = x[q * n + k]; x[p * n + k] = c * g - s * h; x[q * n + k] = s * g + c * h }
      if vectors { for k in 0..<n { let g = v[p * n + k], h = v[q * n + k]; v[p * n + k] = c * g - s * h; v[q * n + k] = s * g + c * h } }
    } }
  }
  let order = (0..<n).sorted { x[$0 * n + $0] < x[$1 * n + $1] }
  for (to, i) in order.enumerated() { values[to] = T(x[i * n + i]); if vectors { for k in 0..<n { a[to * ld + k] = T(v[i * n + k]) } } }
}
/// One-sided Jacobi: turns columns until each is perpendicular to all others. Their lengths are the singular values.
func singular<T: BinaryFloatingPoint>(_ wantU: UInt8, _ wantV: UInt8, _ m: Int, _ n: Int, _ a: UnsafeMutablePointer<T>, _ lda: Int, _ s: UnsafeMutablePointer<T>, _ u: UnsafeMutablePointer<T>?, _ ldu: Int, _ vt: UnsafeMutablePointer<T>?, _ ldvt: Int) {
  let tall = m >= n, p = max(m, n), q = min(m, n); var x = [Double](repeating: 0, count: p * q), v = [Double](repeating: 0, count: q * q)
  for r in 0..<m { for c in 0..<n { x[tall ? c * p + r : r * p + c] = Double(a[c * lda + r]) } }; for i in 0..<q { v[i * q + i] = 1 }
  for _ in 0..<60 {
    var turned = false
    for i in 0..<q { for j in i + 1..<max(q, i + 1) {
      var g = 0.0, h = 0.0, k = 0.0; for r in 0..<p { let y = x[i * p + r], z = x[j * p + r]; g += y * y; h += z * z; k += y * z }
      if abs(k) <= 1e-15 * (g * h).squareRoot() || k == 0 { continue }; turned = true
      let theta = (h - g) / (2 * k), t = (theta < 0 ? -1 : 1) / (abs(theta) + (theta * theta + 1).squareRoot()), c = 1 / (t * t + 1).squareRoot(), d = t * c
      for r in 0..<p { let y = x[i * p + r], z = x[j * p + r]; x[i * p + r] = c * y - d * z; x[j * p + r] = d * y + c * z }
      for r in 0..<q { let y = v[i * q + r], z = v[j * q + r]; v[i * q + r] = c * y - d * z; v[j * q + r] = d * y + c * z }
    } }
    if !turned { break }
  }
  let sizes = (0..<q).map { i -> Double in var sum = 0.0; for r in 0..<p { sum += x[i * p + r] * x[i * p + r] }; return sum.squareRoot() }, order = (0..<q).sorted { sizes[$0] > sizes[$1] }, least = (sizes.max() ?? 0) * 1e-15
  for (to, i) in order.enumerated() { s[to] = T(sizes[i]) }
  // The long side's vectors: the columns by their lengths, then any that are perpendicular to them
  var long = [[Double]](), short = [[Double]]()
  for i in order { short.append(Array(v[i * q..<i * q + q])); long.append(sizes[i] > least ? x[i * p..<i * p + p].map { $0 / sizes[i] } : []) }
  func missing() -> [Double] {
    for axis in 0..<p { var one = [Double](repeating: 0, count: p); one[axis] = 1; for _ in 0..<2 { for other in long where !other.isEmpty { let d = zip(one, other).reduce(0) { $0 + $1.0 * $1.1 }; for r in 0..<p { one[r] -= d * other[r] } } }; let size = one.reduce(0) { $0 + $1 * $1 }.squareRoot(); if size > 0.5 / Double(p).squareRoot() { return one.map { $0 / size } } }
    return [Double](repeating: 0, count: p)
  }
  let wantLong = tall ? wantU : wantV; if wantLong != 78 { for i in long.indices where long[i].isEmpty { long[i] = missing() }; if wantLong == 65 { while long.count < p { long.append(missing()) } } }
  let left = tall ? long : short, right = tall ? short : long
  if wantU != 78 { for (c, one) in left.enumerated() where wantU != 79 || c < q { for r in 0..<m { if wantU == 79 { a[c * lda + r] = T(one[r]) } else { u?[c * ldu + r] = T(one[r]) } } } }
  if wantV != 78 { for (r, one) in right.enumerated() where wantV != 79 || r < q { for c in 0..<n { if wantV == 79 { a[c * lda + r] = T(one[c]) } else { vt?[c * ldvt + r] = T(one[c]) } } } }
}
/// QR steps with double shifts on a Hessenberg matrix
func eigenvalues(_ matrix: [Double], _ n: Int) -> ([Double], [Double])? {
  var a = matrix, re = [Double](repeating: 0, count: n), im = re; func i(_ r: Int, _ c: Int) -> Int { r * n + c }
  for m in 1..<max(n - 1, 1) {
    var p = m; for r in m..<n where abs(a[i(r, m - 1)]) > abs(a[i(p, m - 1)]) { p = r }; let x = a[i(p, m - 1)]; if x == 0 { continue }
    if p != m { for c in 0..<n { a.swapAt(i(p, c), i(m, c)) }; for r in 0..<n { a.swapAt(i(r, p), i(r, m)) } }
    for r in m + 1..<max(n, m + 1) { let y = a[i(r, m - 1)] / x; if y != 0 { for c in 0..<n { a[i(r, c)] -= y * a[i(m, c)] }; for k in 0..<n { a[i(k, m)] += y * a[i(k, r)] } } }
  }
  var end = n - 1, shift = 0.0, tries = 0; let size = max(a.reduce(0) { $0 + abs($1) }, .leastNormalMagnitude)
  while end >= 0 {
    var l = end; while l > 0 { let s = abs(a[i(l - 1, l - 1)]) + abs(a[i(l, l)]); if abs(a[i(l, l - 1)]) <= 2.3e-16 * (s == 0 ? size : s) { a[i(l, l - 1)] = 0; break }; l -= 1 }
    let x = a[i(end, end)]
    if l == end { re[end] = x + shift; im[end] = 0; end -= 1; tries = 0; continue }
    let y = a[i(end - 1, end - 1)], w = a[i(end, end - 1)] * a[i(end - 1, end)]
    if l == end - 1 {
      let p = (y - x) / 2, q = p * p + w, z = abs(q).squareRoot(), base = x + shift
      if q >= 0 { let s = p + (p < 0 ? -z : z); re[end - 1] = base + s; re[end] = s == 0 ? base + s : base - w / s } else { re[end - 1] = base + p; re[end] = base + p; im[end - 1] = z; im[end] = -z }
      end -= 2; tries = 0; continue
    }
    if tries > 60 { return nil }; tries += 1
    var X = x, Y = y, W = w; if tries % 10 == 0 { shift += x; for k in 0...end { a[i(k, k)] -= x }; let s = abs(a[i(end, end - 1)]) + abs(a[i(end - 1, end - 2)]); X = 0.75 * s; Y = X; W = -0.4375 * s * s }
    var m = end - 2, p = 0.0, q = 0.0, r = 0.0
    while true {
      let z = a[i(m, m)], g = X - z, h = Y - z; p = (g * h - W) / a[i(m + 1, m)] + a[i(m, m + 1)]; q = a[i(m + 1, m + 1)] - z - g - h; r = a[i(m + 2, m + 1)]; let s = abs(p) + abs(q) + abs(r); p /= s; q /= s; r /= s; if m == l { break }
      let u = abs(a[i(m, m - 1)]) * (abs(q) + abs(r)), v = abs(p) * (abs(a[i(m - 1, m - 1)]) + abs(z) + abs(a[i(m + 1, m + 1)])); if u <= 2.3e-16 * v { break }; m -= 1
    }
    for k in m + 2...end { a[i(k, k - 2)] = 0; if k > m + 2 { a[i(k, k - 3)] = 0 } }
    for k in m..<end {
      var scale = 1.0; if k != m { p = a[i(k, k - 1)]; q = a[i(k + 1, k - 1)]; r = k + 1 < end ? a[i(k + 2, k - 1)] : 0; scale = abs(p) + abs(q) + abs(r); if scale == 0 { continue }; p /= scale; q /= scale; r /= scale }
      let length = (p * p + q * q + r * r).squareRoot(), s = p < 0 ? -length : length; if s == 0 { continue }
      if k == m { if l != m { a[i(k, k - 1)] = -a[i(k, k - 1)] } } else { a[i(k, k - 1)] = -s * scale }
      p += s; let x = p / s, y = q / s, z = r / s; q /= p; r /= p
      for j in k...end { var t = a[i(k, j)] + q * a[i(k + 1, j)]; if k + 1 < end { t += r * a[i(k + 2, j)]; a[i(k + 2, j)] -= t * z }; a[i(k + 1, j)] -= t * y; a[i(k, j)] -= t * x }
      for j in l...min(end, k + 3) { var t = x * a[i(j, k)] + y * a[i(j, k + 1)]; if k + 1 < end { t += z * a[i(j, k + 2)]; a[i(j, k + 2)] -= t * r }; a[i(j, k + 1)] -= t * q; a[i(j, k)] -= t }
    }
  }
  return (re, im)
}
/// Inverse iteration: solves with the matrix minus the value, a little beside it, a few times. The length is 1.
func eigenvector(_ a: [Double], _ n: Int, _ re: Double, _ im: Double, _ seed: Int) -> ([Double], [Double]) {
  let size = max(a.map(abs).max() ?? 0, 1e-300), near = re + size * 1e-14 * Double(seed + 1); var mr = a, mi = [Double](repeating: 0, count: n * n); for i in 0..<n { mr[i * n + i] -= near; mi[i * n + i] = -im }
  var order = Array(0..<n)
  for k in 0..<n {
    var best = k; for r in k..<n where hypot(mr[r * n + k], mi[r * n + k]) > hypot(mr[best * n + k], mi[best * n + k]) { best = r }
    if best != k { for c in 0..<n { mr.swapAt(k * n + c, best * n + c); mi.swapAt(k * n + c, best * n + c) }; order.swapAt(k, best) }
    if hypot(mr[k * n + k], mi[k * n + k]) < size * 1e-16 { mr[k * n + k] = size * 1e-16; mi[k * n + k] = 0 }
    let pr = mr[k * n + k], pi = mi[k * n + k], d = pr * pr + pi * pi
    for r in k + 1..<max(n, k + 1) { let x = mr[r * n + k], y = mi[r * n + k], fr = (x * pr + y * pi) / d, fi = (y * pr - x * pi) / d; mr[r * n + k] = fr; mi[r * n + k] = fi; for c in k + 1..<n { let u = mr[k * n + c], v = mi[k * n + c]; mr[r * n + c] -= fr * u - fi * v; mi[r * n + c] -= fr * v + fi * u } }
  }
  var x = (0..<n).map { 1 + Double(($0 * 7 + seed * 3) % 5) / 10 }, y = [Double](repeating: 0, count: n)
  for _ in 0..<4 {
    var u = order.map { x[$0] }, v = order.map { y[$0] }
    for r in 0..<n { for c in 0..<r { let f = mr[r * n + c], g = mi[r * n + c]; u[r] -= f * u[c] - g * v[c]; v[r] -= f * v[c] + g * u[c] } }
    for r in (0..<n).reversed() { for c in r + 1..<max(n, r + 1) { let f = mr[r * n + c], g = mi[r * n + c]; u[r] -= f * u[c] - g * v[c]; v[r] -= f * v[c] + g * u[c] }; let pr = mr[r * n + r], pi = mi[r * n + r], d = pr * pr + pi * pi, s = u[r], t = v[r]; u[r] = (s * pr + t * pi) / d; v[r] = (t * pr - s * pi) / d }
    var top = 0; for r in 0..<n where hypot(u[r], v[r]) > hypot(u[top], v[top]) { top = r }; let scale = hypot(u[top], v[top]); for r in 0..<n { u[r] /= scale; v[r] /= scale }
    let length = zip(u, v).reduce(0) { $0 + $1.0 * $1.0 + $1.1 * $1.1 }.squareRoot(), c = u[top] / hypot(u[top], v[top]), s = v[top] / hypot(u[top], v[top]); x = (0..<n).map { (u[$0] * c + v[$0] * s) / length }; y = im == 0 ? y : (0..<n).map { (v[$0] * c - u[$0] * s) / length }
  }
  return (x, y)
}
